class_name Display
## Desktop display settings (Windows, Linux, macOS, Steam Deck): what kind of
## fullscreen, the window size, how the 320x180 picture is scaled, the border
## colour, VSync, a frame cap, and what happens when the window loses focus.
## All live in Game.settings (the per-machine settings file) and apply at
## once. The plain fullscreen on/off switch is Fullscreen's; this adds the
## rest on top. Web and phone builds don't show these (browsers and phones
## own the window).

const MODES := ["Windowed", "Borderless", "Fullscreen"]  # l10n
# Sharp: whole-number steps; Fill: fill the screen
const SCALINGS := ["Sharp", "Fill"]  # l10n
const BORDERS := ["Ink", "Black"]  # l10n
const BORDER_COLORS := [Color(0.086, 0.075, 0.122), Color.BLACK]   # Pal.INK, black
const FPS_CAPS := [0, 30, 60, 120, 144]      # 0 = no cap
const UNFOCUSED := ["Keep playing", "Pause", "Pause + mute"]  # l10n

## Defaults for settings keys this file owns.
const DEFAULTS := {"fs_kind": "borderless", "window_scale": 4, "scaling": 0, "borders": 0,
	"vsync": true, "fps_cap": 0, "unfocused": 1}

static var _focus_paused := false
static var _overlay_on := false
static var _focus_muted := false


static func available() -> bool:
	return OS.has_feature("pc")


static func clean_settings(s: Dictionary) -> void:
	## After loading the settings file (JSON numbers come back as floats).
	for k in DEFAULTS:
		if not s.has(k):
			s[k] = DEFAULTS[k]
	s.fs_kind = s.fs_kind if s.fs_kind in ["borderless", "exclusive"] else "borderless"
	s.vsync = bool(s.vsync) if s.vsync is bool else true
	s.window_scale = clampi(int(s.window_scale), 2, 6)
	s.scaling = clampi(int(s.scaling), 0, SCALINGS.size() - 1)
	s.borders = clampi(int(s.borders), 0, BORDERS.size() - 1)
	s.fps_cap = clampi(int(s.fps_cap), 0, FPS_CAPS.size() - 1)
	s.unfocused = clampi(int(s.unfocused), 0, UNFOCUSED.size() - 1)


# --------------------------------------------------------------- applying ---

static func apply_startup() -> void:
	if not available():
		return
	apply_vsync()
	apply_fps()
	if not bool(Game.settings.fullscreen):
		apply_window_size()


static func fullscreen_mode() -> DisplayServer.WindowMode:
	## The window mode "fullscreen" means here: Godot's FULLSCREEN is a
	## borderless window over the whole screen; EXCLUSIVE takes the display.
	if available() and Game.settings.fs_kind == "exclusive":
		return DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	return DisplayServer.WINDOW_MODE_FULLSCREEN


static func mode_index() -> int:
	if not Fullscreen.is_on():
		return 0
	return 2 if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN else 1


static func set_mode_index(i: int) -> void:
	if i == 0:
		Fullscreen.set_on(false)
		return
	Game.settings.fs_kind = "exclusive" if i == 2 else "borderless"
	Game.save_settings()
	if Fullscreen.is_on():
		DisplayServer.window_set_mode(fullscreen_mode())
	else:
		Fullscreen.set_on(true)


static func max_scale() -> int:
	## The biggest window that fits the screen's usable area (2x at least).
	var usable := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen()).size
	# leave room for the title bar
	return clampi(mini(usable.x / 320, (usable.y - 40) / 180), 2, 6)


static func apply_window_size() -> void:
	## Windowed: 320x180 times the chosen scale, centred on its screen.
	if not available() or Fullscreen.is_on():
		return
	var k := mini(int(Game.settings.window_scale), max_scale())
	var sz := Vector2i(320 * k, 180 * k)
	var scr := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	# through the root Window, not DisplayServer, so Godot's own idea of the
	# window size (and the shell's layout) follows
	var win := (Engine.get_main_loop() as SceneTree).root
	win.size = sz
	win.position = scr.position + (scr.size - sz) / 2


static func apply_vsync() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(Game.settings.vsync) else DisplayServer.VSYNC_DISABLED)


static func apply_fps() -> void:
	Engine.max_fps = FPS_CAPS[int(Game.settings.fps_cap)]


static func sharp() -> bool:
	return available() and int(Game.settings.scaling) == 0


static func border_color() -> Color:
	return BORDER_COLORS[int(Game.settings.borders)] if available() else BORDER_COLORS[0]


# ------------------------------------------------------------------ focus ---

static func focus_changed(focused: bool) -> void:
	## Game._notification: pause (and maybe mute) while the window is in the
	## background; on return in a running deployment, open its pause menu so
	## play resumes when the player is ready, not mid-volley.
	# autotest windows often lack focus; PK_FOCUS=1 tests this anyway
	if not available() or Build.dev_env("PK_TEST") != "" and Build.dev_env("PK_FOCUS") == "":
		return
	# nor freeze a clip being filmed (tools/clip.gd) when someone uses the computer
	if Build.dev_env("CLIP_SEC") != "":
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var how := int(Game.settings.unfocused)
	if not focused:
		if how >= 1 and not tree.paused:
			tree.paused = true
			_focus_paused = true
		if how == 2:
			AudioServer.set_bus_mute(0, true)
			_focus_muted = true
		return
	if _focus_muted:
		AudioServer.set_bus_mute(0, false)
		_focus_muted = false
	if _overlay_on:
		return   # still behind the Steam overlay
	_resume(tree)


static func overlay_changed(open: bool) -> void:
	## SteamService: the Steam overlay always pauses, whatever the setting for
	## unfocused windows, and closing it comes back the same way.
	var tree := Engine.get_main_loop() as SceneTree
	_overlay_on = open
	if open:
		if not tree.paused:
			tree.paused = true
			_focus_paused = true
	else:
		_resume(tree)


## The gap, in seconds, between the calendar clock and the running clock.
static var _clock_gap := NAN
const SLEEP_SEC := 4.0


static func watch_sleep() -> void:
	## Every frame (Shell). The running clock stands still while a Deck or a
	## laptop sleeps and the calendar doesn't, so a jump between them means
	## the machine has just woken: a running mission goes to its pause menu
	## instead of straight back into the volley.
	var gap := Time.get_unix_time_from_system() - Time.get_ticks_msec() / 1000.0
	var slept := gap - _clock_gap > SLEEP_SEC   # false on the first call (NAN)
	_clock_gap = gap
	if slept and available():
		woke()


static func woke() -> void:
	focus_changed(false)
	if not _overlay_on:
		focus_changed(true)


static func _resume(tree: SceneTree) -> void:
	if _focus_paused:
		_focus_paused = false
		tree.paused = false
		if is_instance_valid(Game.main):
			for m in Game.main.mission_layer.get_children():
				if m is Mission and m.running and m.alive and not m.paused and not m.finished:
					m._pause_menu()
