extends SceneTree
## Trailer cards for the trailer-creator skill (~/.claude/skills/trailer-creator),
## drawn with the game's own art code (make_branding.gd's sky, logo and pixel
## font), so title and end cards match the game. Developer tool: tools/ is
## excluded from every export preset.
##
##   godot --headless --path . -s tools/trailer_cards.gd -- <cards.json> <out_dir>
##
## cards.json: [{"id": "title", "style": "title"|"text"|"end",
##               "lines": ["...", ...], "frames": 1|N}, ...]
##   title  the PROTEKTOR logo over the title sky with Terra Virex, plus lines
##   text   big centred lines on a darkened sky (a beat's caption card)
##   end    the logo, then lines (call to action, store URL) under it
## Each card is drawn at 320x180 and saved 6x nearest (1920x1080) as
## <out_dir>/<id>.png; frames > 1 also saves <id>_NN.png with the stars
## twinkling, for a card that isn't a frozen frame.

const Branding := preload("res://tools/make_branding.gd")


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("usage: -s tools/trailer_cards.gd -- <cards.json> <out_dir>")
		quit(1)
		return
	var cards = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	if typeof(cards) != TYPE_ARRAY:
		push_error("cards.json must be an array")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(args[1])
	for c in cards:
		var n := maxi(1, int(c.get("frames", 1)))
		for f in n:
			var img := card(str(c.get("style", "text")), c.get("lines", []), f)
			img.resize(320 * 6, 180 * 6, Image.INTERPOLATE_NEAREST)
			var name := str(c.id) if n == 1 else "%s_%02d" % [c.id, f]
			img.save_png("%s/%s.png" % [args[1], name])
			print("wrote %s/%s.png" % [args[1], name])
	quit()


static func card(style: String, lines: Array, frame: int) -> Image:
	var w := 320
	var h := 180
	var img: Image
	match style:
		"title":
			img = Branding._space_art(w, h, Vector2(250, 150), 150.0)
			Branding._planet(img, Vector2i(262, 168))
			_stars(img, frame)
			Branding._logo(img, w / 2, 48)
			_lines(img, lines, 112, 1, Pal.TEXT)
		"end":
			img = Branding._space_art(w, h, Vector2(160, 150), 140.0, 0.25)
			_stars(img, frame)
			Branding._logo(img, w / 2, 30)
			_lines(img, lines, 92, 1, Pal.TEXT, Pal.SYNC)
		_:
			img = Branding._space_art(w, h, Vector2(160, 90), 120.0, 0.55)
			_stars(img, frame)
			var total := lines.size() * 18
			_lines(img, lines, 90 - total / 2, 2, Pal.TEXT)
	return img


static func _lines(img: Image, lines: Array, y: int, k: int, col: Color, first_col: Color = Color(0, 0, 0, 0)) -> void:
	## Centred pixel-font lines; the first line can take an accent colour
	## (the end card's call to action).
	for i in lines.size():
		var s := str(lines[i]).to_upper()
		var c := first_col if i == 0 and first_col.a > 0.0 else col
		var kk := k + (1 if i == 0 and first_col.a > 0.0 else 0)
		Branding.text(img, s, 160 - Branding.text_w(s, kk) / 2, y, kk, c)
		y += 9 * kk + 5


static func _stars(img: Image, frame: int) -> void:
	## A few stars that twinkle from frame to frame.
	for i in 26:
		var x := int(Pal.hash2(i, 71) * 320)
		var y := int(Pal.hash2(i, 72) * 180)
		var on := Pal.hash2(i, 73 + frame) > 0.45
		if on:
			img.set_pixel(x, y, Pal.WHITE.lerp(Pal.LILAC, Pal.hash2(i, 74) * 0.6))
