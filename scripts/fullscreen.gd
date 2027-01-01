class_name Fullscreen
## Fullscreen on desktop and in browsers. One switch, used by Options, F11 /
## Alt+Enter (shell.gd), the title screen's corner button and the web
## first-input path.
##
## The choice is remembered in the settings file (per machine):
##   desktop  applied at startup;
##   web      browsers only allow fullscreen from a key press, click or tap,
##            so it is re-entered on the first input of the visit (phones
##            default to fullscreen; desktop browsers only offer it).
## The setting follows the real window mode: leaving fullscreen another way
## (Esc in the browser, the OS, an itch embed's button) turns it off too.
## Native Android/iOS apps are always full screen, so the switch is hidden.

## Web: fullscreen is wanted but waits for the first input.
static var pending := false


static func available() -> bool:
	return not (OS.has_feature("android") or OS.has_feature("ios"))


static func is_on() -> bool:
	var m := DisplayServer.window_get_mode()
	return m == DisplayServer.WINDOW_MODE_FULLSCREEN or m == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


static func default_on() -> bool:
	## First run: phones in a browser go fullscreen (they always did);
	## desktop browsers and desktop builds start in a window. A Steam Deck
	## has no use for one.
	return Build.on_deck() or OS.has_feature("web_android") or OS.has_feature("web_ios")


static func set_on(on: bool) -> void:
	## Call from an input handler: on web that is what makes it allowed.
	if not available():
		return
	pending = false
	DisplayServer.window_set_mode(Display.fullscreen_mode() if on else DisplayServer.WINDOW_MODE_WINDOWED)
	if not on:
		# back to the chosen window size (desktop)
		Display.apply_window_size.call_deferred()
	if bool(Game.settings.fullscreen) != on:
		Game.settings.fullscreen = on
		Game.save_settings()


static func toggle() -> void:
	set_on(not is_on())


static func apply_startup() -> void:
	if not available() or not bool(Game.settings.fullscreen):
		return
	if OS.has_feature("web"):
		pending = true
	else:
		DisplayServer.window_set_mode(Display.fullscreen_mode())


static func on_user_input() -> void:
	## Shell and touch controls call this on every press: the first one of a
	## web visit carries the remembered fullscreen.
	if pending:
		set_on(true)


## Enter bindings taken off "accept" while Alt is held (see guard_alt_enter).
static var _parked: Array = []


static func guard_alt_enter() -> void:
	## Every frame (shell.gd). "accept" is bound to Enter with no modifier, and
	## Godot matches that binding for Alt+Enter too, so Alt+Enter would toggle
	## fullscreen and confirm whatever menu is open. While Alt is held the
	## Enter bindings are parked; they come back as soon as Alt is up (also
	## after Alt+Tab, when the release never reaches the game).
	var alt := Input.is_key_pressed(KEY_ALT)
	if alt and _parked.is_empty():
		for e in InputMap.action_get_events("accept"):
			if e is InputEventKey and (e.physical_keycode in [KEY_ENTER, KEY_KP_ENTER] or e.keycode in [KEY_ENTER, KEY_KP_ENTER]):
				_parked.append(e)
		for e in _parked:
			InputMap.action_erase_event("accept", e)
	elif not alt and not _parked.is_empty():
		for e in _parked:
			InputMap.action_add_event("accept", e)
		_parked.clear()


static func sync() -> void:
	## The window changed size: if it left (or entered) fullscreen some other
	## way, remember what the player did.
	if pending or not available():
		return
	var on := is_on()
	if bool(Game.settings.fullscreen) != on:
		Game.settings.fullscreen = on
		Game.save_settings()


class CornerButton extends Control:
	## A small fullscreen button for mouse players (title screen, top right):
	## four corner brackets, brighter on hover, with a "Fullscreen (F11)" hint.
	var hover := false
	var hint: Label

	func _init() -> void:
		size = Vector2(11, 11)
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(func() -> void: _hover(true))
		mouse_exited.connect(func() -> void: _hover(false))

	func _ready() -> void:
		hint = Art.label("", Pal.TEXT)
		hint.visible = false
		add_child(hint)

	func _hover(on: bool) -> void:
		hover = on
		hint.text = ("Window (F11)" if Fullscreen.is_on() else "Fullscreen (F11)")
		hint.position = Vector2(-Art.text_width(hint.text) - 3, 0)
		hint.visible = on
		queue_redraw()

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			Fullscreen.toggle()
			Sfx.play("blip", 1.0, -8.0)
			accept_event()
			_hover.call_deferred(hover)

	func _process(_d: float) -> void:
		# only for mouse players: hide once touch takes over
		visible = not Game.touch_active and not Build.on_deck()

	func _draw() -> void:
		## Corner brackets: pointing out = go fullscreen, pointing in = back
		## to a window. Each is an L of two 4-pixel arms.
		var c := Pal.SYNC if hover else Pal.TEXT_DIM
		var on := Fullscreen.is_on()
		for cx in [0, 1]:
			for cy in [0, 1]:
				var corner := Vector2(cx * 10, cy * 10)
				var inward := Vector2(1 - cx * 2, 1 - cy * 2)
				# the L's elbow: on the corner, or pulled in when shrinking
				var elbow := corner + inward * (3 if on else 0)
				var arm := inward * (-1 if on else 1)   # arms point away from the elbow
				for k in 4:
					draw_rect(Rect2(elbow + Vector2(arm.x * k, 0), Vector2.ONE), c)
					draw_rect(Rect2(elbow + Vector2(0, arm.y * k), Vector2.ONE), c)
