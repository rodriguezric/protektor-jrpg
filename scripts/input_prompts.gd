extends Node
## Control prompts that match how you're playing (autoload "Prompts").
##
## Tracks the active control scheme from the last real input: keyboard (and
## mouse), touch, or a gamepad (Xbox, PlayStation, Switch, Steam Deck, or a
## generic pad, which gets Xbox-style letters). Text asks for actions, never
## keys: "{accept} select   {cancel} back" comes out with the right keycaps or
## pad buttons, read from the InputMap so rebinding shows up by itself.
## Touch wording is different in kind ("Tap a world, tap again"), so callers
## pass a separate touch line.
##
## Tokens: {accept} {cancel} {pause} {run} {up} {down} {left} {right}
## {move} (all four directions) {leftright} {updown} {click} (keyboard
## scheme only; nothing on a pad).
##
## Labels made once can be registered with watch(): they are rewritten (and
## re-centred) when the scheme changes.

signal changed(scheme: String)

## "keys", "touch" or "pad".
var scheme := "keys"
## Pad family for glyphs: "xbox", "ps", "switch", "deck" or "generic".
var pad := "generic"

var _watched: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		scheme = "touch"
	elif Build.on_deck():
		pad = "deck"
		scheme = "pad"
	else:
		for d in Input.get_connected_joypads():
			if _family(Input.get_joy_name(d)) == "deck":
				pad = "deck"
				scheme = "pad"


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed:
		_set_scheme("touch")
	elif e is InputEventKey and e.pressed and not e.echo:
		_set_scheme("keys")
	elif e is InputEventMouseButton and e.pressed:
		# a Deck's trackpad is a mouse too; its buttons are still at hand
		if not Build.on_deck():
			_set_scheme("keys")
	elif e is InputEventJoypadButton and e.pressed:
		_use_pad(e.device)
	elif e is InputEventJoypadMotion and absf(e.axis_value) > 0.5:
		_use_pad(e.device)


func _use_pad(device: int) -> void:
	var fam := _family(Input.get_joy_name(device))
	if fam != pad:
		pad = fam
		if scheme == "pad":
			_emit()
	_set_scheme("pad")


func _family(joy_name: String) -> String:
	var n := joy_name.to_lower()
	if n.contains("steam deck"):
		return "deck"
	# Steam shows a Deck's own controls to games as an Xbox 360 pad
	var deck := Build.on_deck()
	for k in ["playstation", "dualshock", "dualsense", "ps3", "ps4", "ps5", "sony"]:
		if n.contains(k):
			return "ps"
	for k in ["nintendo", "switch", "pro controller", "joy-con", "joycon"]:
		if n.contains(k):
			return "switch"
	for k in ["xbox", "xinput", "microsoft", "x-box"]:
		if n.contains(k):
			return "deck" if deck else "xbox"
	return "deck" if deck else "generic"


func _set_scheme(s: String) -> void:
	if s != scheme:
		scheme = s
		_emit()


func _emit() -> void:
	changed.emit(scheme)
	_refresh_watched()


func is_touch() -> bool:
	return scheme == "touch"


func set_scheme_for_test(s: String, family: String = "xbox") -> void:
	## Autotests: pretend the last input came from this scheme.
	pad = family
	scheme = s
	_emit()


# ------------------------------------------------------------------- text ---

func text(keys_text: String, touch_text: String = "") -> String:
	## The prompt for the current scheme: touch_text when playing by touch (if
	## given), otherwise keys_text with its {tokens} filled in for the keyboard
	## or the pad in use. Both are English and translated here, before the
	## glyphs go in (a translation keeps the {tokens}).
	if scheme == "touch" and touch_text != "":
		return tr(touch_text)
	var out := tr(keys_text)
	var i := out.find("{")
	while i >= 0:
		var j := out.find("}", i)
		if j < 0:
			break
		var tok := out.substr(i + 1, j - i - 1)
		var rep := token(tok)
		out = out.substr(0, i) + rep + out.substr(j + 1)
		i = out.find("{", i + rep.length())
	return out


func press(rest: String = "") -> String:
	## "Press [Z] ...", "Press (A) ...", or "Tap ..." by touch. rest is an
	## English phrase such as "to skip", translated on its own.
	if scheme == "touch":
		return tr("Tap to continue") if rest == "" else tr("Tap %s") % tr(rest)
	if rest == "":
		return text(tr("Press {accept}"))
	return text(tr("Press {accept} %s") % tr(rest))


func token(tok: String) -> String:
	match tok:
		"move":
			return _g("dpad") if scheme == "pad" else _g("key_up") + _g("key_left") + _g("key_down") + _g("key_right")
		"leftright":
			return _g("dpad_leftright") if scheme == "pad" else _g("key_left") + _g("key_right")
		"updown":
			return _g("dpad_updown") if scheme == "pad" else _g("key_up") + _g("key_down")
		"stick":
			return _g("stick")
		"click":
			return _g("mouse_left") if scheme != "pad" else ""
	return action_glyph(tok)


func action_glyph(action: String) -> String:
	## The first key (keyboard scheme) or pad button bound to `action`, as a
	## glyph; a plain name when there is no glyph for it.
	if not InputMap.has_action(action):
		return action
	if scheme == "pad":
		for e in InputMap.action_get_events(action):
			if e is InputEventJoypadButton:
				return pad_glyph(e.button_index)
		for e in InputMap.action_get_events(action):
			if e is InputEventJoypadMotion and action in ["up", "down", "left", "right"]:
				return _g("dpad_" + action)
		return action
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			return key_glyph(e)
	return action


func key_glyph(e: InputEventKey) -> String:
	var code: Key = e.physical_keycode if e.physical_keycode != KEY_NONE else e.keycode
	# show the key as printed on this keyboard layout (AZERTY's A for a QWERTY Q).
	# Only desktop display servers can say; Android (and the web) log an
	# engine error on every call, so there the key is shown as bound.
	var shown: Key = DisplayServer.keyboard_get_keycode_from_physical(code) if e.physical_keycode != KEY_NONE and OS.has_feature("pc") else code
	var named := {KEY_ESCAPE: "ESC", KEY_TAB: "TAB", KEY_ENTER: "ENTER", KEY_KP_ENTER: "ENTER", KEY_SPACE: "SPACE",
		KEY_SHIFT: "SHIFT", KEY_CTRL: "CTRL", KEY_ALT: "ALT", KEY_BACKSPACE: "BKSP", KEY_DELETE: "DEL",
		KEY_HOME: "HOME", KEY_END: "END", KEY_PAGEUP: "PGUP", KEY_PAGEDOWN: "PGDN", KEY_INSERT: "INS",
		KEY_UP: "up", KEY_DOWN: "down", KEY_LEFT: "left", KEY_RIGHT: "right"}
	if named.has(shown):
		return _g("key_" + named[shown])
	var s := OS.get_keycode_string(shown).to_upper()
	if s.length() == 1 and Glyphs.has("key_" + s):
		return _g("key_" + s)
	return "[" + s + "]"


func pad_glyph(button: JoyButton) -> String:
	## Godot names pad buttons by position (A = bottom). Each family prints
	## something different on that spot.
	var face := {JOY_BUTTON_A: "south", JOY_BUTTON_B: "east", JOY_BUTTON_X: "west", JOY_BUTTON_Y: "north"}
	if face.has(button):
		var pos: String = face[button]
		match pad:
			"ps":
				return _g("ps_" + {"south": "cross", "east": "circle", "west": "square", "north": "triangle"}[pos])
			"switch":
				return _g("pad_" + {"south": "B", "east": "A", "west": "Y", "north": "X"}[pos])
			_:
				return _g("pad_" + {"south": "A", "east": "B", "west": "X", "north": "Y"}[pos])
	var shoulder := {
		JOY_BUTTON_LEFT_SHOULDER: {"ps": "L1", "deck": "L1", "switch": "L", "_": "LB"},
		JOY_BUTTON_RIGHT_SHOULDER: {"ps": "R1", "deck": "R1", "switch": "R", "_": "RB"},
		JOY_BUTTON_LEFT_STICK: {"_": "L3"}, JOY_BUTTON_RIGHT_STICK: {"_": "R3"},
	}
	if shoulder.has(button):
		var m: Dictionary = shoulder[button]
		return _g("pad_" + str(m.get(pad, m["_"])))
	match button:
		JOY_BUTTON_START:
			return _g("pad_plus" if pad == "switch" else "pad_start")
		JOY_BUTTON_BACK:
			return _g("pad_minus" if pad == "switch" else "pad_back")
		JOY_BUTTON_DPAD_UP:
			return _g("dpad_up")
		JOY_BUTTON_DPAD_DOWN:
			return _g("dpad_down")
		JOY_BUTTON_DPAD_LEFT:
			return _g("dpad_left")
		JOY_BUTTON_DPAD_RIGHT:
			return _g("dpad_right")
	return "(%d)" % button


func _g(id: String) -> String:
	return Glyphs.char_for(id)


# ---------------------------------------------------------------- watching ---

func watch(label: Label, keys_text: String, touch_text: String = "", center_x: float = NAN) -> void:
	## Set the label now and keep it right when the scheme changes. With
	## center_x the label is re-centred on that x after each rewrite.
	## The text is English and is translated on each rewrite, so the label
	## also follows a change of language.
	_watched.append([weakref(label), keys_text, touch_text, center_x, null])
	_apply(label, keys_text, touch_text, center_x)


func watch_press(label: Label, rest: String = "", center_x: float = NAN) -> void:
	## A "Press [accept] ..." / "Tap ..." line (see press()) that follows the
	## scheme and the language.
	_watched.append([weakref(label), "", "", center_x, rest])
	_apply(label, "", "", center_x, rest)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_refresh_watched()


func _refresh_watched() -> void:
	var keep := []
	for w in _watched:
		var l = (w[0] as WeakRef).get_ref()
		if l == null or not is_instance_valid(l):
			continue
		keep.append(w)
		_apply(l, w[1], w[2], w[3], w[4])
	_watched = keep


func _apply(label: Label, keys_text: String, touch_text: String, center_x: float, press_rest = null) -> void:
	label.text = press(press_rest) if press_rest != null else text(keys_text, touch_text)
	if not is_nan(center_x):
		label.position.x = floorf(center_x - Art.text_width(label.text) / 2.0)
