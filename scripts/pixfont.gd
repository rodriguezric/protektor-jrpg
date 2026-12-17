class_name PixFont
## The UI font is also just character grids, packed into a bitmap FontFile at startup.

const SIZE := 10
const ASCENT := 7
const CELL := Vector2i(6, 10)

const GLYPHS := {
	"A": ".##.|#..#|#..#|####|#..#|#..#|#..#",
	"B": "###.|#..#|#..#|###.|#..#|#..#|###.",
	"C": ".##.|#..#|#...|#...|#...|#..#|.##.",
	"D": "###.|#..#|#..#|#..#|#..#|#..#|###.",
	"E": "####|#...|#...|###.|#...|#...|####",
	"F": "####|#...|#...|###.|#...|#...|#...",
	"G": ".##.|#..#|#...|#.##|#..#|#..#|.###",
	"H": "#..#|#..#|#..#|####|#..#|#..#|#..#",
	"I": "###|.#.|.#.|.#.|.#.|.#.|###",
	"J": "..##|...#|...#|...#|#..#|#..#|.##.",
	"K": "#..#|#..#|#.#.|##..|#.#.|#..#|#..#",
	"L": "#...|#...|#...|#...|#...|#...|####",
	"M": "#...#|##.##|#.#.#|#.#.#|#...#|#...#|#...#",
	"N": "#..#|##.#|##.#|#.##|#.##|#..#|#..#",
	"O": ".##.|#..#|#..#|#..#|#..#|#..#|.##.",
	"P": "###.|#..#|#..#|###.|#...|#...|#...",
	"Q": ".##.|#..#|#..#|#..#|#..#|#.#.|.#.#",
	"R": "###.|#..#|#..#|###.|#.#.|#..#|#..#",
	"S": ".###|#...|#...|.##.|...#|...#|###.",
	"T": "#####|..#..|..#..|..#..|..#..|..#..|..#..",
	"U": "#..#|#..#|#..#|#..#|#..#|#..#|.##.",
	"V": "#...#|#...#|#...#|.#.#.|.#.#.|..#..|..#..",
	"W": "#...#|#...#|#...#|#.#.#|#.#.#|##.##|#...#",
	"X": "#...#|#...#|.#.#.|..#..|.#.#.|#...#|#...#",
	"Y": "#...#|#...#|.#.#.|..#..|..#..|..#..|..#..",
	"Z": "####|...#|..#.|..#.|.#..|#...|####",
	"a": "....|....|.##.|...#|.###|#..#|.###",
	"b": "#...|#...|###.|#..#|#..#|#..#|###.",
	"c": "...|...|.##|#..|#..|#..|.##",
	"d": "...#|...#|.###|#..#|#..#|#..#|.###",
	"e": "....|....|.##.|#..#|####|#...|.##.",
	"f": ".##|.#.|###|.#.|.#.|.#.|.#.",
	"g": "....|....|.###|#..#|#..#|#..#|.###|...#|.##.",
	"h": "#...|#...|###.|#..#|#..#|#..#|#..#",
	"i": "#|.|#|#|#|#|#",
	"j": "..#|...|..#|..#|..#|..#|..#|#.#|.#.",
	"k": "#...|#...|#..#|#.#.|##..|#.#.|#..#",
	"l": "#.|#.|#.|#.|#.|#.|.#",
	"m": ".....|.....|##.#.|#.#.#|#.#.#|#.#.#|#.#.#",
	"n": "....|....|###.|#..#|#..#|#..#|#..#",
	"o": "....|....|.##.|#..#|#..#|#..#|.##.",
	"p": "....|....|###.|#..#|#..#|#..#|###.|#...|#...",
	"q": "....|....|.###|#..#|#..#|#..#|.###|...#|...#",
	"r": "....|....|#.##|##..|#...|#...|#...",
	"s": "....|....|.###|#...|.##.|...#|###.",
	"t": ".#.|.#.|###|.#.|.#.|.#.|..#",
	"u": "....|....|#..#|#..#|#..#|#..#|.###",
	"v": ".....|.....|#...#|#...#|.#.#.|.#.#.|..#..",
	"w": ".....|.....|#...#|#...#|#.#.#|#.#.#|.#.#.",
	"x": "....|....|#..#|#..#|.##.|#..#|#..#",
	"y": "....|....|#..#|#..#|#..#|#..#|.###|...#|.##.",
	"z": "....|....|####|...#|.##.|#...|####",
	"0": ".##.|#..#|#.##|##.#|#..#|#..#|.##.",
	"1": ".#.|##.|.#.|.#.|.#.|.#.|###",
	"2": ".##.|#..#|...#|..#.|.#..|#...|####",
	"3": "###.|...#|...#|.##.|...#|...#|###.",
	"4": "#..#|#..#|#..#|####|...#|...#|...#",
	"5": "####|#...|###.|...#|...#|#..#|.##.",
	"6": ".##.|#...|#...|###.|#..#|#..#|.##.",
	"7": "####|...#|..#.|..#.|.#..|.#..|.#..",
	"8": ".##.|#..#|#..#|.##.|#..#|#..#|.##.",
	"9": ".##.|#..#|#..#|.###|...#|...#|.##.",
	".": ".|.|.|.|.|.|#",
	",": ".|.|.|.|.|.|#|#",
	"!": "#|#|#|#|#|.|#",
	"?": ".##.|#..#|...#|..#.|.#..|....|.#..",
	":": ".|.|#|.|.|#|.",
	"'": "#|#",
	"\"": "#.#|#.#",
	"-": "...|...|...|###",
	"+": "...|...|.#.|###|.#.",
	"=": "...|...|###|...|###",
	"/": "..#|..#|.#.|.#.|.#.|#..|#..",
	"(": ".#|#.|#.|#.|#.|#.|.#",
	")": "#.|.#|.#|.#|.#|.#|#.",
	"*": "...|#.#|.#.|#.#",
	">": "...|#..|.#.|..#|.#.|#..",
	"<": "...|..#|.#.|#..|.#.|..#",
	"%": "#...#|...#.|..#..|.#...|#...#",
	"$": "..#..|.####|#.#..|.###.|..#.#|####.|..#..",
	"#": ".#.#.|#####|.#.#.|.#.#.|#####|.#.#.",
	";": ".|.|#|.|.|#|#",
	"&": ".#..|#.#.|.#..|#.#.|#..#|#.#.|.#.#",
	"_": "....|....|....|....|....|....|####",
	"[": "##|#.|#.|#.|#.|#.|##",
	"]": "##|.#|.#|.#|.#|.#|##",
	"|": "#|#|#|#|#|#|#",
	"~": "....|....|.#.#|#.#.",
	"♥": ".....|.#.#.|#####|#####|.###.|..#..",
	"★": "..#..|..#..|#####|.###.|.#.#.",
}


static func build() -> FontFile:
	## The letters above plus the control-prompt glyphs (Glyphs), packed left
	## to right in rows of CELL.y; prompt glyphs are wider than a letter cell.
	var glyphs := GLYPHS.duplicate()
	glyphs.merge(Glyphs.all())
	var keys := glyphs.keys()
	const ATLAS_W := 512
	var place := {}
	var x := 0
	var y := 0
	for ch in keys:
		var gw := 0
		for ln in (glyphs[ch] as String).split("|"):
			gw = maxi(gw, ln.length())
		if x + gw + 1 > ATLAS_W:
			x = 0
			y += CELL.y
		place[ch] = [x, y, gw]
		x += gw + 1
	var atlas := Image.create_empty(ATLAS_W, y + CELL.y, false, Image.FORMAT_RGBA8)
	var f := FontFile.new()
	var sz := Vector2i(SIZE, 0)
	f.fixed_size = SIZE
	f.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	f.allow_system_fallback = false
	f.set_cache_ascent(0, SIZE, ASCENT)
	f.set_cache_descent(0, SIZE, SIZE - ASCENT)
	for ch in keys:
		var lines: PackedStringArray = (glyphs[ch] as String).split("|")
		var ax: int = place[ch][0]
		var ay: int = place[ch][1]
		var gw: int = place[ch][2]
		for gy in lines.size():
			for gx in lines[gy].length():
				if lines[gy][gx] == "#":
					atlas.set_pixel(ax + gx, ay + gy, Color.WHITE)
		var cp := (ch as String).unicode_at(0)
		f.set_glyph_advance(0, SIZE, cp, Vector2(gw + 1, 0))
		f.set_glyph_offset(0, sz, cp, Vector2(0, -ASCENT))
		f.set_glyph_size(0, sz, cp, Vector2(gw, CELL.y))
		f.set_glyph_uv_rect(0, sz, cp, Rect2(ax, ay, gw, CELL.y))
		f.set_glyph_texture_idx(0, sz, cp, 0)
	var sp := " ".unicode_at(0)
	f.set_glyph_advance(0, SIZE, sp, Vector2(3, 0))
	f.set_glyph_size(0, sz, sp, Vector2.ZERO)
	f.set_texture_image(0, sz, 0, atlas)
	return f


## CJK text falls back to Fusion Pixel Font 10px (SIL OFL 1.1), subset to the
## characters the game uses by tools/subset_fonts.py into
## data/fonts/cjk_<variant>.json. Its hanzi are 9x9 on PixFont's 10px line, so
## every layout keeps its line pitch: the fallback reports PixFont's ascent
## and descent, and a glyph's top row may sit 1px above the cap height.
const CJK_PATH := "res://data/fonts/cjk_%s.json"
## locale -> glyph variant (tools/subset_fonts.py LOCALE_VARIANT)
const CJK_VARIANT := {"zh_CN": "zh_hans", "zh_TW": "zh_hant", "zh_HK": "zh_hk", "ja": "ja", "ko": "ko"}
static var _cjk := {}


static func cjk_data(variant: String = "zh_hans") -> Dictionary:
	if not _cjk.has(variant):
		var path := CJK_PATH % variant
		_cjk[variant] = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}
	return _cjk[variant]


static func build_cjk(variant: String = "zh_hans") -> FontFile:
	## A bitmap FontFile like build(): no antialiasing, integer scaling only.
	## null if the variant's file isn't there.
	var data := cjk_data(variant)
	if data.is_empty():
		return null
	var glyphs: Dictionary = data.glyphs
	const ATLAS_W := 512
	const ROW := 12
	var place := {}
	var x := 0
	var y := 0
	for key in glyphs:
		var w: int = glyphs[key][1]
		if x + w + 1 > ATLAS_W:
			x = 0
			y += ROW
		place[key] = Vector2i(x, y)
		x += w + 1
	var atlas := Image.create_empty(ATLAS_W, y + ROW, false, Image.FORMAT_RGBA8)
	var f := FontFile.new()
	var sz := Vector2i(SIZE, 0)
	f.fixed_size = SIZE
	f.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	f.allow_system_fallback = false
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.set_cache_ascent(0, SIZE, ASCENT)
	f.set_cache_descent(0, SIZE, SIZE - ASCENT)
	for key in glyphs:
		var g: Array = glyphs[key]
		var w: int = g[1]
		var h: int = g[2]
		var hexs: String = g[5]
		var row_len := ceili(w / 8.0) * 2
		var at: Vector2i = place[key]
		for gy in h:
			var bits := hexs.substr(gy * row_len, row_len).hex_to_int()
			for gx in w:
				if bits & (1 << (row_len * 4 - 1 - gx)):
					atlas.set_pixel(at.x + gx, at.y + gy, Color.WHITE)
		var cp := int(key)
		f.set_glyph_advance(0, SIZE, cp, Vector2(int(g[0]), 0))
		f.set_glyph_offset(0, sz, cp, Vector2(int(g[3]), -(int(g[4]) + h)))
		f.set_glyph_size(0, sz, cp, Vector2(w, h))
		f.set_glyph_uv_rect(0, sz, cp, Rect2(at.x, at.y, w, h))
		f.set_glyph_texture_idx(0, sz, cp, 0)
	# the ideographic space
	f.set_glyph_advance(0, SIZE, 0x3000, Vector2(SIZE, 0))
	f.set_glyph_size(0, sz, 0x3000, Vector2.ZERO)
	f.set_texture_image(0, sz, 0, atlas)
	return f


static func cjk_fallbacks(locale: String) -> Array[Font]:
	## The fallback fonts for a locale: its own variant first, then zh_hans
	## (which also carries the hangul of the test languages).
	var out: Array[Font] = []
	for v in [CJK_VARIANT.get(locale, ""), "zh_hans"]:
		if v != "" and not out.any(func(o): return o.get_meta("variant", "") == v):
			var f: FontFile = build_cjk(v) if not _cjk.has("font_" + v) else _cjk["font_" + v]
			_cjk["font_" + v] = f
			if f:
				f.set_meta("variant", v)
				out.append(f)
	return out
