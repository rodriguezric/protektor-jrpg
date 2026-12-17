class_name OptionsScreen
extends Control
## Options: music and sound volume, text speed, (on touch devices)
## vibration and how arrow minigames are played (swipe, buttons or both), and
## fullscreen (web) or a Display page (desktop: see Display), and a Controls
## page to rebind keys and pad buttons (see Controls), and Accessibility (see
## Access), and the Language (see Lang).
## Left/Right change the selected row, Z cycles it (a second tap does the
## same by touch; tapping along a volume bar sets it), X or Back leaves.
## Changes apply at once and are saved to the settings file when the screen
## closes.

var menu: Menu
var rows: Array = []
var bars: Dictionary = {}
var help: Label
var title_box: Control
var dirty := false
## "main", "display" (desktop display page), "controls" (rebinding) or
## "access" (accessibility).
var page := "main"
## Controls page: the action waiting for a key or button, and the seconds
## left before it gives up.
var capturing := ""
var capture_left := 0.0
const CAPTURE_SECS := 5.0
## Accessibility page: one line under the list for the row you're on.
const ACCESS_HELP := {  # l10n
	"shake": "How hard the screen shakes on hits and impacts.",
	"flashes": "Reduced: dimmer flashes, no HUD glitching.",
	"run_toggle": "Toggle: press Run once to run, again to walk.",
	"auto_advance": "Text moves on by itself. Choices still wait.",
	"colour_assist": "Bright yellow enemy shots, orange armor cells.",
	"assist": "Half damage, slower threats. No combat medals.",
	"back": "",
}


func _init(p_page: String = "main") -> void:
	page = p_page
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(Pal.INK, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var top := 30.0 if page != "controls" else 22.0
	var tb := Art.make_box("sys_box")
	tb.position = Vector2(80, top)
	tb.size = Vector2(160, 16)
	add_child(tb)
	title_box = tb
	var title := Art.label({"main": "OPTIONS", "display": "OPTIONS: DISPLAY", "controls": "OPTIONS: CONTROLS", "access": "OPTIONS: ACCESSIBILITY"}[page], Pal.SYNC)
	title.position = Vector2(5, 3)
	tb.add_child(title)
	if page == "display":
		rows = ["mode", "window", "scaling", "borders", "vsync", "fps", "unfocused", "back"]
	elif page == "controls":
		rows = Controls.ACTIONS + ["reset", "back"]
	elif page == "access":
		rows = ["shake", "flashes", "run_toggle", "auto_advance", "colour_assist", "assist", "back"]
	else:
		rows = ["music", "sfx", "text", "language"]
		if Game.touch_active or OS.has_feature("mobile"):
			rows.append("vibration")
			rows.append("touch_arrows")
		# a phone without a pad has nothing to rebind
		if not OS.has_feature("mobile") or not Input.get_connected_joypads().is_empty():
			rows.append("controls")
		rows.append("access")
		if Display.available():
			rows.append("display")
		elif Fullscreen.available():
			rows.append("fullscreen")
		rows.append("back")
	menu = Menu.make(self, _entries(), Vector2(80, top + 20), Vector2(160, rows.size() * 10 + 7))
	for i in rows.size():
		if rows[i] == "music" or rows[i] == "sfx":
			var bb := ColorRect.new()
			bb.color = Pal.INK
			bb.position = Vector2(76, 5 + i * 10)
			bb.size = Vector2(52, 6)
			menu.add_child(bb)
			var f := ColorRect.new()
			f.color = Pal.SYNC
			f.position = Vector2(77, 6 + i * 10)
			menu.add_child(f)
			bars[rows[i]] = f
	# volume bars take taps along their length, ahead of the menu
	set_meta("tap_priority", 11)
	add_to_group("tap_targets")
	help = Art.label("", Pal.TEXT_DIM)
	help.position = Vector2(80, top + 20 + rows.size() * 10 + 12)
	add_child(help)
	_refresh()


func _label(id: String) -> String:  # l10n
	return {"music": "Music", "sfx": "Sound", "text": "Text speed", "language": "Language", "vibration": "Vibration", "touch_arrows": "Arrow games", "fullscreen": "Fullscreen", "back": "Back",
		"display": "Display...", "mode": "Display mode", "window": "Window size", "scaling": "Scaling", "borders": "Borders",
		"vsync": "VSync", "fps": "Frame cap", "unfocused": "Unfocused",
		"controls": "Controls...", "reset": "Reset to defaults", "access": "Accessibility...",
		"shake": "Screen shake", "flashes": "Flashes", "run_toggle": "Run", "auto_advance": "Auto-advance text",
		"colour_assist": "Colour assist", "assist": "Assist mode"}.get(id, Controls.NAMES.get(id, id))


func _value(id: String) -> String:  # l10n
	## English; the menu's Labels translate it.
	match id:
		"music", "sfx":
			return str(int(Game.settings[id]))
		"text":
			return str(Game.TEXT_SPEEDS[int(Game.settings.text)][0])
		"language":
			return Lang.display_name(str(Game.settings.language))
		"vibration":
			return "On" if bool(Game.settings.vibration) else "Off"
		"touch_arrows":
			return Game.TOUCH_ARROWS[int(Game.settings.touch_arrows)]
		"fullscreen":
			# the real window mode, so it is right after Esc in a browser too
			return "On" if Fullscreen.is_on() else "Off"
		"mode":
			return Display.MODES[Display.mode_index()]
		"window":
			var k := mini(int(Game.settings.window_scale), Display.max_scale())
			return "%dx  %dx%d" % [k, 320 * k, 180 * k]
		"scaling":
			return Display.SCALINGS[int(Game.settings.scaling)]
		"borders":
			return Display.BORDERS[int(Game.settings.borders)]
		"vsync":
			return "On" if bool(Game.settings.vsync) else "Off"
		"fps":
			var cap: int = Display.FPS_CAPS[int(Game.settings.fps_cap)]
			return "Off" if cap == 0 else str(cap)
		"unfocused":
			return Display.UNFOCUSED[int(Game.settings.unfocused)]
	if id in Controls.ACTIONS:
		return _binding_text(id)
	match id:
		"shake":
			return Access.SHAKES[int(Game.settings.shake)]
		"flashes":
			return Access.FLASHES[int(Game.settings.flashes)]
		"run_toggle":
			return "Toggle" if bool(Game.settings.run_toggle) else "Hold"
		"auto_advance", "colour_assist", "assist":
			return "On" if bool(Game.settings[id]) else "Off"
	return ""


func _binding_text(action: String) -> String:
	## The action's first key and first pad button, as glyphs.
	var t := Controls.table()
	var key := "-"
	if not (t[action].keys as Array).is_empty():
		var e := InputEventKey.new()
		e.physical_keycode = t[action].keys[0]
		key = Prompts.key_glyph(e)
	var pad := "-" if (t[action].pads as Array).is_empty() else Prompts.pad_glyph(t[action].pads[0])
	return "%s   %s" % [key, pad]


func _entries() -> Array:
	var out := []
	for id in rows:
		out.append({"text": _label(id), "right": _value(id)} if id not in ["back", "display", "controls", "reset", "access"] else {"text": _label(id)})
	return out


func _refresh() -> void:
	var keep := menu.index
	menu.set_entries(_entries())
	menu.index = keep
	menu._place_cursor()
	for id in bars:
		bars[id].size = Vector2(50.0 * int(Game.settings[id]) / 10.0, 4)
	if capturing != "":
		help.text = tr("Press a key or button for %s  (%d)") % [tr(Controls.NAMES[capturing]), ceili(capture_left)]
	elif page == "controls":
		help.text = Prompts.text("{accept} rebind   {cancel} back", "Tap a row, tap again to rebind")
	elif page == "access":
		help.text = tr(ACCESS_HELP.get(rows[menu.index], ""))
		help.position.x = floorf(160 - Art.text_width(help.text) / 2.0)
	else:
		help.text = Prompts.text("{leftright} change   {cancel} back", "Tap a row, tap again to change")


func _change(id: String, step: int, wrap: bool) -> void:
	match id:
		"music", "sfx":
			var v := int(Game.settings[id]) + step
			v = (v + 11) % 11 if wrap else clampi(v, 0, 10)
			if v == int(Game.settings[id]):
				return
			Game.settings[id] = v
		"text":
			var n: int = Game.TEXT_SPEEDS.size()
			var v := int(Game.settings.text) + step
			v = (v + n) % n if wrap else clampi(v, 0, n - 1)
			if v == int(Game.settings.text):
				return
			Game.settings.text = v
		"language":
			var ls := Lang.choices()
			var n := ls.size()
			var cur := maxi(ls.find(str(Game.settings.language)), 0)
			var v := cur + step
			v = (v + n) % n if wrap else clampi(v, 0, n - 1)
			if v == cur:
				return
			Game.settings.language = ls[v]
			Lang.apply()
		"vibration":
			Game.settings.vibration = not bool(Game.settings.vibration)
			if Game.settings.vibration and Game.touch_active:
				Input.vibrate_handheld(30)
		"touch_arrows":
			var n: int = Game.TOUCH_ARROWS.size()
			var v := int(Game.settings.touch_arrows) + step
			v = (v + n) % n if wrap else clampi(v, 0, n - 1)
			if v == int(Game.settings.touch_arrows):
				return
			Game.settings.touch_arrows = v
		"fullscreen":
			Fullscreen.toggle()
			Sfx.play("blip", 1.0, -8.0)
			_refresh.call_deferred()
			return
		"mode":
			var n := Display.MODES.size()
			var v := Display.mode_index() + step
			v = (v + n) % n if wrap else clampi(v, 0, n - 1)
			if v == Display.mode_index():
				return
			Display.set_mode_index(v)
			Sfx.play("blip", 1.0 + step * 0.08, -8.0)
			# the window changes size a frame or two later
			get_tree().create_timer(0.3).timeout.connect(_refresh)
			return
		"window", "scaling", "borders", "vsync", "fps", "unfocused":
			if not _step_display(id, step, wrap):
				return
		"shake", "flashes":
			var n: int = (Access.SHAKES if id == "shake" else Access.FLASHES).size()
			var v := int(Game.settings[id]) + step
			v = (v + n) % n if wrap else clampi(v, 0, n - 1)
			if v == int(Game.settings[id]):
				return
			Game.settings[id] = v
			if id == "shake" and v > 0:
				Game.main.shake(2.0, 0.25)   # a sample of the new strength
		"run_toggle", "auto_advance", "colour_assist", "assist":
			Game.settings[id] = not bool(Game.settings[id])
			if id == "run_toggle":
				Access.running_on = false   # start out walking
		_:
			return
	dirty = true
	Sfx.apply_volumes(Game.settings.music, Game.settings.sfx)
	# the blip goes through the SFX bus, so it previews the new sound level
	Sfx.play("blip", 1.0 + step * 0.08, -8.0)
	_refresh()


func _process(d: float) -> void:
	if capturing != "":
		capture_left -= d
		if capture_left <= 0.0:
			capturing = ""
			Sfx.play("cancel")
		_refresh()
		return
	if not menu.active:
		return
	if page == "controls" and Engine.get_process_frames() % 30 == 0:
		_refresh()   # the glyphs follow the pad in use
	if (rows.has("fullscreen") or rows.has("mode")) and Engine.get_process_frames() % 15 == 0:
		_refresh_fullscreen()
	var id: String = rows[menu.index]
	# ranges repeat while held; on/off switches take one press each
	var once := id in ["vibration", "fullscreen", "vsync", "mode", "run_toggle", "auto_advance", "colour_assist", "assist"]
	if Nav.pressed("right") if not once else Input.is_action_just_pressed("right"):
		_change(id, 1, false)
	elif Nav.pressed("left") if not once else Input.is_action_just_pressed("left"):
		_change(id, -1, false)


func _step_display(id: String, step: int, wrap: bool) -> bool:
	## One of the Display page's settings; false if nothing changed.
	var key: String = {"window": "window_scale", "scaling": "scaling", "borders": "borders", "vsync": "vsync", "fps": "fps_cap", "unfocused": "unfocused"}[id]
	if id == "vsync":
		Game.settings.vsync = not bool(Game.settings.vsync)
		Display.apply_vsync()
		return true
	var lo := 2 if id == "window" else 0
	var hi: int = {"window": Display.max_scale(), "scaling": Display.SCALINGS.size() - 1, "borders": Display.BORDERS.size() - 1,
		"fps": Display.FPS_CAPS.size() - 1, "unfocused": Display.UNFOCUSED.size() - 1}[id]
	var cur := mini(int(Game.settings[key]), hi)
	var v := cur + step
	v = lo + (v - lo + (hi - lo + 1)) % (hi - lo + 1) if wrap else clampi(v, lo, hi)
	if v == cur:
		return false
	Game.settings[key] = v
	match id:
		"window":
			Display.apply_window_size()
		"scaling", "borders":
			Game.shell._layout()
		"fps":
			Display.apply_fps()
	return true


func _refresh_fullscreen() -> void:
	## F11 or the browser can change fullscreen while Options is open.
	for id in ["fullscreen", "mode"]:
		var i := rows.find(id)
		if i >= 0 and menu.entries[i].get("right", "") != _value(id):
			_refresh()
			return


func tap(p: Vector2) -> bool:
	## A tap along a volume bar sets that volume (and selects the row);
	## anything else goes on to the menu.
	if not menu.active:
		return false
	for id in bars:
		var i := rows.find(id)
		var r := Rect2(menu.global_position + Vector2(76, 5 + i * 10), Vector2(52, 6)).grow(3)
		if r.has_point(p):
			menu.index = i
			menu._place_cursor()
			# the fill starts 1 px into the bar (r is grown by 3)
			var v := clampi(roundi((p.x - r.position.x - 4.0) / 50.0 * 10.0), 0, 10)
			_change(id, v - int(Game.settings[id]), false)
			return true
	return false


func _input(e: InputEvent) -> void:
	## Controls page: the next key or pad button pressed becomes the binding.
	if capturing == "":
		return
	if e is InputEventKey and e.pressed and not e.echo:
		var code: int = e.physical_keycode
		# F11 and Alt+Enter are fullscreen; keys with no physical code can't be
		# saved reliably
		if code == KEY_NONE or code == KEY_F11 or e.alt_pressed:
			Sfx.play("miss")
		else:
			Controls.rebind(capturing, "keys", code)
			_captured()
		get_viewport().set_input_as_handled()
	elif e is InputEventJoypadButton and e.pressed:
		Controls.rebind(capturing, "pads", e.button_index)
		_captured()
		get_viewport().set_input_as_handled()


func _captured() -> void:
	capturing = ""
	Sfx.play("chime", 1.2, -6.0)
	_refresh()


func _capture(action: String) -> void:
	## Wait for a key or button (or give up after CAPTURE_SECS), then for it to
	## be released, so the press doesn't also act on the menu.
	capturing = action
	capture_left = CAPTURE_SECS
	_refresh()
	while capturing != "":
		await get_tree().process_frame
	for i in 60:
		if not Input.is_anything_pressed():
			break
		await get_tree().process_frame
	await get_tree().process_frame


func run() -> void:
	await get_tree().process_frame
	while true:
		var r := await menu.ask()
		if r < 0 or rows[r] == "back":
			break
		if page == "controls" and rows[r] in Controls.ACTIONS:
			await _capture(rows[r])
			continue
		if rows[r] == "reset":
			Controls.reset()
			Sfx.play("chime", 1.0, -6.0)
			_refresh()
			continue
		if rows[r] in ["display", "controls", "access"]:
			var d := OptionsScreen.new(rows[r])
			add_child(d)
			# the sub-page covers this one: hide its title, list and help
			for n in [menu, title_box, help]:
				n.visible = false
			await d.run()
			d.queue_free()
			for n in [menu, title_box, help]:
				n.visible = true
			continue
		_change(rows[r], 1, true)
	remove_from_group("tap_targets")
	if dirty:
		Game.save_settings()
	Sfx.play("cancel")
