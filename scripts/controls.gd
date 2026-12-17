class_name Controls
## Key and button bindings, and rebinding them (Options > Controls).
##
## Each action has a list of keyboard keys (physical keycodes) and a list of
## pad buttons. The first of each is what the Controls page shows and
## rebinds; the rest are fixed alternates (WASD beside the arrows, Space and
## Enter beside Z...). The stick always moves. A changed table is saved in the
## per-machine settings (Game.settings.bindings) and applied over the
## defaults at startup.
##
## Rebinding swaps instead of duplicating: the action that held the new key
## (or button) gets your old one in its place.

const ACTIONS := ["accept", "cancel", "run", "pause", "up", "down", "left", "right"]
const NAMES := {  # l10n
	"accept": "Confirm / fire", "cancel": "Back / menu", "run": "Run", "pause": "Pause",
	"up": "Up", "down": "Down", "left": "Left", "right": "Right"}

const DEFAULT_KEYS := {
	"accept": [KEY_Z, KEY_ENTER, KEY_SPACE, KEY_KP_ENTER, KEY_J],
	"cancel": [KEY_X, KEY_ESCAPE, KEY_BACKSPACE],
	"up": [KEY_UP, KEY_W],
	"down": [KEY_DOWN, KEY_S],
	"left": [KEY_LEFT, KEY_A],
	"right": [KEY_RIGHT, KEY_D],
	"run": [KEY_SHIFT],
	"pause": [KEY_ESCAPE, KEY_P],
}
const DEFAULT_PADS := {
	"accept": [JOY_BUTTON_A, JOY_BUTTON_RIGHT_SHOULDER], "cancel": [JOY_BUTTON_B, JOY_BUTTON_START],
	"up": [JOY_BUTTON_DPAD_UP], "down": [JOY_BUTTON_DPAD_DOWN], "left": [JOY_BUTTON_DPAD_LEFT],
	"right": [JOY_BUTTON_DPAD_RIGHT], "run": [JOY_BUTTON_X], "pause": [JOY_BUTTON_START],
}
const STICK := [["left", JOY_AXIS_LEFT_X, -1.0], ["right", JOY_AXIS_LEFT_X, 1.0],
	["up", JOY_AXIS_LEFT_Y, -1.0], ["down", JOY_AXIS_LEFT_Y, 1.0]]


static func defaults() -> Dictionary:
	var t := {}
	for a in ACTIONS:
		t[a] = {"keys": (DEFAULT_KEYS[a] as Array).duplicate(), "pads": (DEFAULT_PADS[a] as Array).duplicate()}
	return t


static func table() -> Dictionary:
	## The bindings in use: the saved table if there is a valid one, else
	## the defaults.
	var saved = Game.settings.get("bindings", {})
	var t := defaults()
	if saved is Dictionary:
		for a in ACTIONS:
			var row = saved.get(a)
			if row is Dictionary and row.get("keys") is Array and row.get("pads") is Array:
				t[a] = {"keys": (row.keys as Array).map(func(v): return int(v)), "pads": (row.pads as Array).map(func(v): return int(v))}
	return t


static func apply() -> void:
	## Rebuild the InputMap from table(): keys and pad buttons, plus the stick.
	var t := table()
	for a in ACTIONS:
		if not InputMap.has_action(a):
			InputMap.add_action(a, 0.3)
		InputMap.action_erase_events(a)
		for k in t[a].keys:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
		for b in t[a].pads:
			var j := InputEventJoypadButton.new()
			j.button_index = b
			InputMap.action_add_event(a, j)
	for s in STICK:
		var m := InputEventJoypadMotion.new()
		m.axis = s[1]
		m.axis_value = s[2]
		InputMap.action_add_event(s[0], m)


static func rebind(action: String, kind: String, code: int) -> void:
	## Make `code` the first key ("keys") or button ("pads") of `action`.
	## Wherever else it was bound, it is replaced by the old first binding
	## (once); further copies are dropped.
	var t := table()
	var mine: Array = t[action][kind]
	var old: int = mine[0] if not mine.is_empty() else -1
	if old == code:
		return
	var given_old := false
	for a in ACTIONS:
		var list: Array = t[a][kind]
		for i in range(list.size() - 1, -1, -1):
			if list[i] != code or (a == action and i == 0):
				continue
			if a == action:
				# already one of this action's alternates: swap places with it
				list[i] = old
			elif not given_old and old >= 0 and not list.has(old):
				list[i] = old
				given_old = true
			else:
				list.remove_at(i)
	mine = t[action][kind]
	if mine.is_empty():
		mine.append(code)
	else:
		mine[0] = code
	_dedupe(mine)
	Game.settings.bindings = t
	Game.save_settings()
	apply()


static func reset() -> void:
	Game.settings.bindings = {}
	Game.save_settings()
	apply()


static func is_default() -> bool:
	return table() == defaults()


static func _dedupe(list: Array) -> void:
	## Keep the first of any repeated binding.
	var out := []
	for v in list:
		if not out.has(v):
			out.append(v)
	list.assign(out)
