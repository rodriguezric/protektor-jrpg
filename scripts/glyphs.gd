class_name Glyphs
## Button and key glyphs for control prompts, built in code and packed into
## the pixel font (PixFont) as private-use characters, so any Label can show
## them inline: "Press  select" just works. One colour like every glyph:
## keys are outlined caps with the key inside, pad buttons are solid with the
## letter or symbol cut out.

## First private-use codepoint; each glyph id gets the next one.
const BASE := 0xE000

const H := 9   # every glyph is 9 rows tall (cap line to just under the baseline)

## Symbol bitmaps that sit inside caps and buttons.
const ARROWS := {
	"up": "..#..|.###.|#.#.#|..#..|..#..|..#..|..#..",
	"down": "..#..|..#..|..#..|..#..|#.#.#|.###.|..#..",
	"left": "...#...|..#....|.#.....|#######|.#.....|..#....|...#...",
	"right": "...#...|....#..|.....#.|#######|.....#.|....#..|...#...",
}
const PS := {
	"cross": "#...#|.#.#.|..#..|.#.#.|#...#",
	"circle": ".###.|#...#|#...#|#...#|.###.",
	"square": "#####|#...#|#...#|#...#|#####",
	"triangle": "..#..|.#.#.|.#.#.|#...#|#####",
}

static var _ids: Array = []
static var _bitmaps: Dictionary = {}


static func char_for(id: String) -> String:
	## The character that draws glyph `id`, or "" if there is none.
	_ensure()
	var i := _ids.find(id)
	return "" if i < 0 else String.chr(BASE + i)


static func has(id: String) -> bool:
	_ensure()
	return _ids.has(id)


static func all() -> Dictionary:
	## {character: "row|row|..."} for PixFont.build.
	_ensure()
	var out := {}
	for i in _ids.size():
		out[String.chr(BASE + i)] = _bitmaps[_ids[i]]
	return out


# ------------------------------------------------------------------ build ---

static func _ensure() -> void:
	if not _ids.is_empty():
		return
	# keyboard caps: letters, digits, arrows and the named keys
	for c in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789":
		_add("key_" + c, _keycap(_text_rows(c)))
	for d in ARROWS:
		_add("key_" + d, _keycap(_rows(ARROWS[d])))
	for named in ["ESC", "TAB", "ENTER", "SPACE", "SHIFT", "CTRL", "ALT", "BKSP", "DEL", "HOME", "END", "PGUP", "PGDN", "INS"]:
		_add("key_" + named, _keycap(_text_rows(named)))
	# pad face buttons: letters (Xbox / Deck / Switch) and PlayStation shapes
	for c in "ABXY":
		_add("pad_" + c, _button(_text_rows(c)))
	for s in PS:
		_add("ps_" + s, _button(_rows(PS[s]), 1))
	# shoulders, triggers and the small middle buttons
	for s in ["LB", "RB", "LT", "RT", "L1", "R1", "L2", "R2", "L", "R", "ZL", "ZR", "L3", "R3"]:
		_add("pad_" + s, _pill(_text_rows(s)))
	_add("pad_start", _button(_rows("#####|.....|#####|.....|#####"), 1))    # the three-line menu button
	_add("pad_back", _button(_rows("##.##|##.##|.....|##.##|##.##"), 1))     # the view / select button
	_add("pad_plus", _button(_rows("..#..|..#..|#####|..#..|..#.."), 1))
	_add("pad_minus", _button(_rows(".....|.....|#####|.....|....."), 1))
	# d-pad: the whole cross, and with one or two arms lit
	for arms in ["", "up", "down", "left", "right", "updown", "leftright"]:
		_add("dpad" + ("_" + arms if arms != "" else ""), _dpad(arms))
	_add("stick", _stick())
	_add("mouse_left", _mouse())


static func _add(id: String, rows: Array) -> void:
	_ids.append(id)
	_bitmaps[id] = "|".join(rows)


static func _rows(s: String) -> Array:
	return Array(s.split("|"))


static func _text_rows(text: String) -> Array:
	## Uppercase text in the font's own 7-row letters, one column apart.
	var out := []
	for y in 7:
		out.append("")
	for i in text.length():
		var g: Array = _rows(PixFont.GLYPHS[text[i]])
		var w := 0
		for ln in g:
			w = maxi(w, (ln as String).length())
		for y in 7:
			var ln: String = g[y] if y < g.size() else ""
			out[y] += ln.rpad(w, ".") + ("." if i < text.length() - 1 else "")
	return out


static func _blank(w: int) -> Array:
	var out := []
	for y in H:
		out.append(".".repeat(w))
	return out


static func _put(rows: Array, x: int, y: int, on: bool) -> void:
	var r: String = rows[y]
	rows[y] = r.substr(0, x) + ("#" if on else ".") + r.substr(x + 1)


static func _stamp(rows: Array, inner: Array, ox: int, oy: int, on: bool) -> void:
	for y in inner.size():
		var ln: String = inner[y]
		for x in ln.length():
			if ln[x] == "#":
				_put(rows, ox + x, oy + y, on)


static func _inner_w(inner: Array) -> int:
	var w := 0
	for ln in inner:
		w = maxi(w, (ln as String).length())
	return w


static func _keycap(inner: Array) -> Array:
	## A keyboard key: a solid cap with square top corners and rounded bottom
	## ones, the key's label cut out of it. (Pad shoulder buttons are rounded
	## top and bottom, see _pill.)
	var iw := _inner_w(inner)
	var w := iw + 4
	var rows := _blank(w)
	for y in H:
		var inset := 1 if y == H - 1 else 0
		for x in range(inset, w - inset):
			_put(rows, x, y, true)
	_stamp(rows, inner, 2, 1 if inner.size() >= 7 else (H - inner.size()) / 2, false)
	return rows


static func _button(inner: Array, pad := 0) -> Array:
	## A solid round button with its label cut out of it.
	var iw := _inner_w(inner)
	var w := maxi(9, iw + 4 + pad * 2)
	var rows := _blank(w)
	for y in H:
		var inset: int = [2, 1, 0, 0, 0, 0, 0, 1, 2][y]
		for x in range(inset, w - inset):
			_put(rows, x, y, true)
	var oy := 1 if inner.size() >= 7 else (H - inner.size()) / 2
	_stamp(rows, inner, (w - iw) / 2, oy, false)
	return rows


static func _pill(inner: Array) -> Array:
	## Shoulder buttons and triggers: a solid rounded bar, label cut out.
	var iw := _inner_w(inner)
	var w := iw + 4
	var rows := _blank(w)
	for y in H:
		var inset := 1 if y == 0 or y == H - 1 else 0
		for x in range(inset, w - inset):
			_put(rows, x, y, true)
	_stamp(rows, inner, 2, 1, false)
	return rows


static func _dpad(arms: String) -> Array:
	## A solid d-pad cross (centre hollow, like the real pivot); a direction
	## adds a small arrow after it: up, down, left, right, up-down, left-right.
	var rows := _blank(9)
	for y in 9:
		for x in 9:
			if (x >= 3 and x <= 5) or (y >= 3 and y <= 5):
				_put(rows, x, y, not (x == 4 and y == 4))
	var arrow := ""
	match arms:
		"up", "down", "left", "right":
			arrow = ARROWS[arms]
		"updown":
			arrow = "..#..|.###.|#.#.#|..#..|#.#.#|.###.|..#.."
		"leftright":
			arrow = "..#.#..|.#...#.|#######|.#...#.|..#.#.."
	if arrow == "":
		return rows
	var a := _rows(arrow)
	var aw := _inner_w(a)
	for y in 9:
		rows[y] += ".".repeat(aw + 1)
	_stamp(rows, a, 10, 1 if a.size() >= 7 else (H - a.size()) / 2, true)
	return rows


static func _stick() -> Array:
	## An analog stick: a ring with the cap in the middle.
	return _rows("..#####..|.#.....#.|#..###..#|#.#####.#|#.#####.#|#.#####.#|#..###..#|.#.....#.|..#####..")


static func _mouse() -> Array:
	## A mouse with the left button lit.
	return _rows(".#####.|####..#|####..#|#######|#.....#|#.....#|#.....#|#.....#|.#####.")
