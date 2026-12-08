class_name DevPanel
extends ColorRect
## ./run_mission's debug panel: the backtick key opens it over a running
## mission, which pauses while it is up. Dev tool only: Mission only opens it
## when DevPanel.enabled() (a ./run_mission session in a debug build), so it
## never appears in normal play or release exports.
##
## Rows are a Menu (keyboard / pad / touch) plus mouse clicks. Backtick,
## Esc / cancel or "Close" shut it. Add new dev options as rows in _rows().

const KEY := KEY_QUOTELEFT   # matched on the physical key, so any layout works

var mission: Mission
var menu: Menu


static func enabled() -> bool:
	return Game.testing and OS.is_debug_build()


static func is_toggle(event: InputEvent) -> bool:
	return event is InputEventKey and event.pressed and not event.echo \
		and (event as InputEventKey).physical_keycode == KEY


static func open(m: Mission) -> void:
	## Shows the panel and returns once it is closed.
	var p := DevPanel.new()
	p.mission = m
	m.add_child(p)
	await p._run()
	p.queue_free()


func _rows() -> Array:
	return [
		{"text": "God mode", "right": "[X]" if Game.dev_god else "[ ]"},
		"Close",
	]


func _run() -> void:
	color = Color(Pal.INK, 0.6)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var title := Art.shadow_label("DEV TOOLS", Pal.SYNC, 2)
	title.position = Vector2(160 - Art.text_width("DEV TOOLS", 2) / 2.0, 50)
	add_child(title)
	# (PixFont has no backtick glyph, so the hint names Esc only)
	var hint := Art.label("Esc closes", Pal.TEXT_DIM)
	hint.position = Vector2(160 - Art.text_width("Esc closes") / 2.0, 120)
	add_child(hint)
	var rows := _rows()
	menu = Menu.make(self, rows, Vector2(100, 84), Vector2(120, rows.size() * 10 + 7))
	while true:
		var r := await menu.ask()
		if r == 0:
			Game.dev_god = not Game.dev_god
			print("[run_mission] god mode %s" % ("on" if Game.dev_god else "off"))
			mission.update_dev_tag()
			menu.set_entries(_rows())
			continue
		break


func _input(event: InputEvent) -> void:
	if menu == null or not menu.active:
		return
	if is_toggle(event):
		get_viewport().set_input_as_handled()
		Sfx.play("cancel")
		menu.done.emit(-1)
		return
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		var local := mb.position - menu.get_global_rect().position
		for i in menu.entries.size():
			if Rect2(menu._slot(i) + Vector2(-3, -1), Vector2(menu.col_w, menu.row_h)).has_point(local):
				menu.index = i
				menu._place_cursor()
				Sfx.play("confirm")
				menu.done.emit(i)
				return
