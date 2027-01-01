extends SceneTree
## The soundtrack's square cover, drawn by the game's art code: 200x200 at 6x.
##   godot --headless --path . -s tools/make_ost_cover.gd -- <out.png>


func _initialize() -> void:
	await process_frame
	root.get_node("Nav").set_process(false)
	var b = load("res://tools/make_branding.gd")
	var c := Vector2i(100, 116)
	var img: Image = b._space_art(200, 200, Vector2(c), 130.0)
	for i in 44:
		img.set_pixel(int(Pal.hash2(i, 21) * 200), int(Pal.hash2(i, 22) * 200), Pal.WHITE.lerp(Pal.LILAC, Pal.hash2(i, 23) * 0.6))
	b._planet(img, c)
	b._logo(img, 100, 10)
	var s := "ORIGINAL SOUNDTRACK"
	b.text(img, s, 100 - b.text_w(s, 1) / 2, 183, 1, Pal.TEXT)
	img.resize(1200, 1200, Image.INTERPOLATE_NEAREST)
	img.convert(Image.FORMAT_RGB8)
	img.save_png(OS.get_cmdline_user_args()[0])
	quit()
