class_name DevPanel
extends ColorRect
## ./run_mission's debug panel: the backtick key opens it over a running
## mission, which pauses while it is up. Dev tool only: Mission only opens it
## when DevPanel.enabled() (a ./run_mission session in a debug build), so it
## never appears in normal play or release exports.
##
## Rows are a Menu (keyboard / pad / touch) plus mouse clicks. Backtick,
## Esc / cancel or "Close" shut it. Add new dev options as rows in _rows().
##
##   God mode   no damage, can't die (Game.dev_god)
##   Time       pick a mission time with left/right (1 s, held 5 s) or by
##              clicking / dragging the timeline bar; closing the panel jumps
##              there (Mission.dev_jump: restart + fast replay)
##   Speed      1x / 2x / 4x play speed (Game.dev_speed)

const KEY := KEY_QUOTELEFT   # matched on the physical key, so any layout works
const SPEEDS := [1.0, 2.0, 4.0]
const ROW_GOD := 0
const ROW_TIME := 1
const ROW_SPEED := 2
const ROW_CLOSE := 3
const BOX := Rect2(80, 76, 160, 47)
## The timeline bar under the menu.
const BAR := Rect2(84, 130, 152, 14)

var mission: Mission
var menu: Menu
var bar: Control
var target := 0.0
var end_t := 1.0
var _dragging := false


static func enabled() -> bool:
	return Game.testing and OS.is_debug_build()


static func is_toggle(event: InputEvent) -> bool:
	return event is InputEventKey and event.pressed and not event.echo \
		and (event as InputEventKey).physical_keycode == KEY


static func clock(t: float) -> String:
	var s := maxi(0, int(t))
	return "%d:%02d" % [s / 60, s % 60]


static func open(m: Mission) -> float:
	## Shows the panel and returns once it is closed: the mission time to jump
	## to, or -1 to carry on where it was.
	var p := DevPanel.new()
	p.mission = m
	m.add_child(p)
	var r: float = await p._run()
	p.queue_free()
	return r


func _rows() -> Array:
	var tt := clock(mission.level_t) if not _moved() else "%s > %s" % [clock(mission.level_t), clock(target)]
	return [
		{"text": "God mode", "right": "[X]" if Game.dev_god else "[ ]"},
		{"text": "Time", "right": tt},
		{"text": "Speed", "right": "%dx" % int(Game.dev_speed)},
		"Close",
	]


func _moved() -> bool:
	return absf(target - mission.level_t) >= 0.5


func _run() -> float:
	color = Color(Pal.INK, 0.6)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	target = mission.level_t
	end_t = mission.dev_end_time()
	var title := Art.shadow_label("DEV TOOLS", Pal.SYNC, 2)
	title.position = Vector2(160 - Art.text_width("DEV TOOLS", 2) / 2.0, 46)
	add_child(title)
	# (PixFont has no backtick glyph, so the hint names Esc only)
	var hint := Art.label("Esc closes", Pal.TEXT_DIM)
	hint.position = Vector2(160 - Art.text_width("Esc closes") / 2.0, 150)
	add_child(hint)
	menu = Menu.make(self, _rows(), BOX.position, BOX.size)
	bar = Control.new()
	bar.position = BAR.position
	bar.size = BAR.size
	bar.draw.connect(_draw_bar)
	add_child(bar)
	while true:
		var r := await menu.ask()
		match r:
			ROW_GOD:
				Game.dev_god = not Game.dev_god
				print("[run_mission] god mode %s" % ("on" if Game.dev_god else "off"))
				mission.update_dev_tag()
			ROW_TIME:
				break   # accept on Time: jump now
			ROW_SPEED:
				# accept / click cycles round; left / right stop at the ends
				var i := SPEEDS.find(Game.dev_speed)
				Game.dev_speed = SPEEDS[(i + 1) % SPEEDS.size()]
				print("[run_mission] speed %dx" % int(Game.dev_speed))
			_:
				break
		_refresh()
	return target if _moved() else -1.0


func _refresh() -> void:
	menu.set_entries(_rows())
	bar.queue_redraw()


func _step_speed(d: int) -> void:
	var i := SPEEDS.find(Game.dev_speed)
	Game.dev_speed = SPEEDS[clampi(i + d, 0, SPEEDS.size() - 1)] if i >= 0 else 1.0
	print("[run_mission] speed %dx" % int(Game.dev_speed))


func _process(_delta: float) -> void:
	if menu == null or not menu.active:
		return
	var d := 0
	if Nav.pressed("right"):
		d = 1
	elif Nav.pressed("left"):
		d = -1
	if d == 0:
		return
	if menu.index == ROW_TIME:
		var step := 5.0 if Nav.is_repeat("left") or Nav.is_repeat("right") else 1.0
		target = clampf(roundf(target) + d * step, 0.0, end_t)
	elif menu.index == ROW_SPEED:
		_step_speed(d)
	else:
		return
	Sfx.play("blip")
	_refresh()


func _bar_x(t: float) -> float:
	return 1.0 + (BAR.size.x - 3.0) * clampf(t / end_t, 0.0, 1.0)


func _draw_bar() -> void:
	var h := BAR.size.y
	var mid := 7.0
	bar.draw_rect(Rect2(0, 0, BAR.size.x, h), Pal.INK)
	bar.draw_rect(Rect2(1, mid, BAR.size.x - 2, 1), Pal.TEXT_DIM)
	bar.draw_rect(Rect2(1, mid, _bar_x(mission.level_t), 1), Pal.TEXT)
	# events: spawns grey, holds lemon, bosses red and tall
	for e in mission.timeline:
		var x := floorf(_bar_x(float(e.get("time", 0.0))))
		match str(e.get("type", "")):
			"spawn_enemy":
				bar.draw_rect(Rect2(x, mid - 2, 1, 2), Pal.STEEL)
			"wait_until_clear":
				bar.draw_rect(Rect2(x, mid + 1, 1, 3), Pal.LEMON)
			"spawn_boss", "spawn_miniboss":
				bar.draw_rect(Rect2(x, mid - 5, 1, 10), Pal.BLOOD)
	# now: white tick; target: SYNC caret
	bar.draw_rect(Rect2(floorf(_bar_x(mission.level_t)), mid - 3, 1, 7), Pal.WHITE)
	var tx := floorf(_bar_x(target))
	bar.draw_rect(Rect2(tx - 1, 0, 3, 2), Pal.SYNC)
	bar.draw_rect(Rect2(tx, 2, 1, h - 4), Pal.SYNC)
	bar.draw_rect(Rect2(tx - 1, h - 2, 3, 2), Pal.SYNC)


func _set_from_mouse(p: Vector2) -> void:
	var k := clampf((p.x - BAR.position.x - 1.0) / (BAR.size.x - 3.0), 0.0, 1.0)
	target = roundf(k * end_t)
	menu.index = ROW_TIME
	menu._place_cursor()
	_refresh()


func _input(event: InputEvent) -> void:
	if menu == null or not menu.active:
		return
	if is_toggle(event):
		get_viewport().set_input_as_handled()
		Sfx.play("cancel")
		menu.done.emit(-1)
		return
	var mm := event as InputEventMouseMotion
	if mm and _dragging:
		get_viewport().set_input_as_handled()
		_set_from_mouse(mm.position)
		return
	var mb := event as InputEventMouseButton
	if mb == null or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	get_viewport().set_input_as_handled()
	if not mb.pressed:
		_dragging = false
		return
	if BAR.grow(3).has_point(mb.position):
		_dragging = true
		_set_from_mouse(mb.position)
		return
	var local := mb.position - menu.get_global_rect().position
	for i in menu.entries.size():
		if Rect2(menu._slot(i) + Vector2(-3, -1), Vector2(menu.col_w, menu.row_h)).has_point(local):
			menu.index = i
			menu._place_cursor()
			Sfx.play("confirm")
			menu.done.emit(i)
			return
