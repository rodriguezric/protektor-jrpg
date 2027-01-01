class_name LicensesScreen
extends Control
## The notices for everything the game is built on: a list on the left, the
## chosen one's full text on the right. Left and Right move between the two;
## Up and Down scroll. Only the lines on screen have labels, so the engine's
## long notices open at once.

const LINES := 14
const LINE_H := 10
const LIST_W := 96
const TEXT_X := 108.0
const TEXT_W := 196.0

var items: Array = []     # [name, text]
var sel := 0
var list_top := 0
var reading := false
var lines: PackedStringArray = []
var top := 0
var list_box: NinePatchRect
var text_box: NinePatchRect
var list_labels: Array = []
var text_labels: Array = []
var bar: ColorRect


static func all() -> Array:
	## [name, full text] of every notice this build needs.
	var out := [["Godot Engine", "https://godotengine.org/license\n\n" + Engine.get_license_text()]]
	out.append(["Fusion Pixel Font", _font_notice()])
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/licenses.json"))
	for i in d.items:
		if not i.get("steam", false) or Build.is_store("steam"):
			out.append([i.name, i.text])
	# the engine's own libraries: who made them and under which license ...
	var parts := ""
	for c in Engine.get_copyright_info():
		parts += "%s\n" % c.name
		for p in c.parts:
			for who in p.copyright:
				parts += "  Copyright %s\n" % who
			parts += "  License: %s\n" % p.license
		parts += "\n"
	out.append(["Godot's libraries", parts])
	# ... and the licenses they name, in full
	var texts := Engine.get_license_info()
	for k in texts:
		out.append([k, texts[k]])
	return out


static func _font_notice() -> String:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/fonts/cjk_zh_hans.json"))
	if not d is Dictionary:
		return "https://github.com/TakWolf/fusion-pixel-font"
	return "%s\n\n%s\n\n%s" % [d.source, d.copyright, d.license]


static func printable(s: String) -> String:
	## In the letters the pixel font has.
	## (accents in names are dropped: better than a box or a question mark).
	var out := s.replace("Â©", "(c)").replace("©", "(c)").replace("“", "\"").replace("”", "\"").replace("’", "'").replace("`", "'").replace("‘", "'").replace("–", "-").replace("—", "-").replace("@", " at ").replace("\\", "/").replace("\t", "  ").replace("\r", "")
	for pair in ["óo", "ée", "áa", "öo", "øo", "ÅA"]:
		out = out.replace(pair[0], pair[1])
	var clean := ""
	for ch in out:
		clean += ch if ch == "\n" or RankPanel._has_glyph(ch.unicode_at(0)) else "?"
	return clean


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	items = all()
	var bg := ColorRect.new()
	bg.color = Pal.INK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	list_box = Art.make_box("box")
	list_box.position = Vector2(4, 4)
	list_box.size = Vector2(LIST_W, 156)
	add_child(list_box)
	text_box = Art.make_box("sys_box")
	text_box.position = Vector2(TEXT_X - 6, 4)
	text_box.size = Vector2(320 - TEXT_X + 2, 156)
	add_child(text_box)
	for i in LINES:
		var l := Lang.raw(Art.label("", Pal.TEXT))
		l.position = Vector2(10, 7 + i * LINE_H)
		l.size = Vector2(LIST_W - 14, LINE_H)
		l.clip_text = true
		list_box.add_child(l)
		list_labels.append(l)
		var x := Lang.raw(Art.label("", Pal.TEXT))
		x.position = Vector2(6, 7 + i * LINE_H)
		text_box.add_child(x)
		text_labels.append(x)
	bar = ColorRect.new()
	bar.color = Pal.SYNC
	text_box.add_child(bar)
	var help := Art.label("", Pal.TEXT_DIM)
	help.position = Vector2(8, 165)
	add_child(help)
	Prompts.watch(help, "{updown} scroll   {leftright} list / text   {cancel} back", "Drag to scroll   B back")
	_open(0)


func _open(i: int) -> void:
	sel = clampi(i, 0, items.size() - 1)
	list_top = clampi(list_top, sel - LINES + 1, sel)
	top = 0
	lines = []
	for para in printable(items[sel][1]).split("\n"):
		if para.strip_edges() == "":
			lines.append("")
		else:
			lines.append_array(Art.wrap(para.strip_edges(), TEXT_W))
	_draw_rows()


func _draw_rows() -> void:
	for i in LINES:
		var k := list_top + i
		var l: Label = list_labels[i]
		l.text = items[k][0] if k < items.size() else ""
		l.add_theme_color_override("font_color", (Pal.LEMON if not reading else Pal.SYNC) if k == sel else Pal.TEXT_DIM)
		text_labels[i].text = lines[top + i] if top + i < lines.size() else ""
	var all_h := 146.0
	var n := maxi(lines.size(), LINES)
	bar.size = Vector2(1, maxf(4.0, all_h * LINES / n))
	bar.position = Vector2(text_box.size.x - 4, 5 + (all_h - bar.size.y) * top / maxf(1.0, n - LINES))
	bar.color = Pal.SYNC if reading else Pal.TEXT_DIM


func _scroll(d: int) -> bool:
	var to := clampi(top + d, 0, maxi(0, lines.size() - LINES))
	if to == top:
		return false
	top = to
	_draw_rows()
	return true


var _drag_rest := 0.0


func scroll_by(px: float) -> void:
	## Touch: dragging scrolls the text (see TouchControls).
	_drag_rest += px
	var n := int(_drag_rest / LINE_H)
	_drag_rest -= n * LINE_H
	if n != 0:
		_scroll(n)


func tap(p: Vector2) -> bool:
	for i in LINES:
		if Rect2(list_labels[i].global_position - Vector2(4, 0), Vector2(LIST_W, LINE_H)).has_point(p) and list_top + i < items.size():
			Sfx.play("blip")
			_open(list_top + i)
	return true


func run() -> void:
	set_meta("tap_priority", 20)
	add_to_group("tap_targets")
	await get_tree().process_frame
	while true:
		await get_tree().process_frame
		var dir := int(Nav.pressed("down")) - int(Nav.pressed("up"))
		if Input.is_action_just_pressed("cancel"):
			if reading:
				reading = false
				_draw_rows()
				Sfx.play("blip")
				continue
			break
		elif Input.is_action_just_pressed("right") or Input.is_action_just_pressed("accept"):
			if not reading:
				reading = true
				_draw_rows()
				Sfx.play("blip")
			elif Input.is_action_just_pressed("accept"):
				_scroll(LINES - 1)
		elif Input.is_action_just_pressed("left") and reading:
			reading = false
			_draw_rows()
			Sfx.play("blip")
		elif dir != 0 and reading:
			_scroll(dir)
		elif dir != 0 and sel + dir >= 0 and sel + dir < items.size():
			Sfx.play("blip", 1.0, -12.0)
			_open(sel + dir)
	Sfx.play("cancel")
	remove_from_group("tap_targets")
