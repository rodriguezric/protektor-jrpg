extends SceneTree
## Every graphic the Steam store and library ask for, drawn by the game's own
## art code at the exact size. Run through tools/make_steam_assets.sh, or:
##   godot --headless --path . -s tools/make_steam_art.gd
## Each is drawn small and scaled up by a whole number (the last row or column
## is cropped where the size doesn't divide), so the pixels stay square.
## What goes where: docs/steam/store_assets.md.

const OUT := "res://tools/steam_assets/"

var B      # tools/make_branding.gd: the shared pieces (sky, planet, logo, bust)
var kids: Array = []


func _initialize() -> void:
	# the autoloads only exist once the tree runs
	await process_frame
	root.get_node("Nav").set_process(false)   # no controls are set up here
	B = load("res://tools/make_branding.gd")
	var cast: Dictionary = load("res://scripts/data.gd").CAST
	var game: Node = root.get_node("Game")
	for who in ["hiro", "", "pala", "midas"]:
		var spec: Dictionary = cast[who] if who != "" else game.player_spec("academy")
		kids.append(load("res://scripts/art_portraits.gd").from_sprite(spec, "", false, false, 2).img)
	DirAccess.make_dir_recursive_absolute(OUT)
	_save(_header(), 4, Vector2i(920, 430), "header_capsule")
	_save(_small(), 3, Vector2i(462, 174), "small_capsule")
	_save(_main_capsule(), 4, Vector2i(1232, 706), "main_capsule")
	_save(_tall(187, 224), 4, Vector2i(748, 896), "vertical_capsule")
	_save(_tall(200, 300), 3, Vector2i(600, 900), "library_capsule")
	_save(_hero(), 8, Vector2i(3840, 1240), "library_hero")
	_save(_logo(), 7, Vector2i(1280, 720), "library_logo")
	_save(B._space_art(240, 135, Vector2(-100, -100), 1.0, 0.35), 6, Vector2i(1438, 810), "page_background")
	_icons()
	quit()


func _save(img: Image, k: int, size: Vector2i, name: String) -> void:
	## Scale up by k and cut to size from the middle (or pad, for the logo).
	img.resize(img.get_width() * k, img.get_height() * k, Image.INTERPOLATE_NEAREST)
	var out := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var off := (img.get_size() - size) / 2
	out.blit_rect(img, Rect2i(off.max(Vector2i.ZERO), size), (-off).max(Vector2i.ZERO))
	if name != "library_logo":
		out.convert(Image.FORMAT_RGB8)
	out.save_png(OUT + name + ".png")
	print("wrote %s.png %dx%d" % [name, size.x, size.y])


# ------------------------------------------------------------------ parts ---

func _sky(w: int, h: int, planet: Vector2i, seed: int) -> Image:
	var img: Image = B._space_art(w, h, Vector2(planet), 130.0)
	for i in int(w * h / 900.0):
		img.set_pixel(int(Pal.hash2(i, seed) * w), int(Pal.hash2(i, seed + 1) * h), Pal.WHITE.lerp(Pal.LILAC, Pal.hash2(i, seed + 2) * 0.6))
	return img


func _mech(img: Image, c: Vector2i, k: int) -> void:
	## The Protektor from the chest up, its chin at c, glowing.
	var bust: Image = B._bust().img.duplicate()
	bust.resize(64 * k, 64 * k, Image.INTERPOLATE_NEAREST)
	var at := c - Vector2i(36, 40) * k
	B._halo(img, c.x, c.y - 10 * k, 28.0 * k, Pal.SYNC, 0.2)
	B._blit(img, bust, at)
	B._halo(img, c.x, c.y - 10 * k, 9.0 * k, Pal.SYNC, 0.3)
	B._halo(img, c.x, c.y + 18 * k, 7.0 * k, Pal.SYNC, 0.3)


func _row(img: Image, who: Array, x: int, step: int) -> void:
	## Children along the bottom edge, from x, `step` apart.
	for i in who.size():
		B._blit(img, kids[who[i]], Vector2i(x + i * step, img.get_height() - 48))


func _word(img: Image, x: int, y: int, pitch: int) -> void:
	## Just PROTEKTOR, for sizes where a second line can't be read.
	for i in "PROTEKTOR".length():
		B._blit(img, ArtTitle.logo_letter("PROTEKTOR"[i]), Vector2i(x + i * pitch, y))


func _logo() -> Image:
	var img := Image.create_empty(182, 46, false, Image.FORMAT_RGBA8)
	B._logo(img, 91, 2)
	return img


# --------------------------------------------------------------- pictures ---

func _header() -> Image:
	## 230x108: the logo over the Protektor and the four children.
	var img := _sky(230, 108, Vector2i(115, 112), 51)
	B._planet(img, Vector2i(115, 118))
	_mech(img, Vector2i(115, 88), 1)
	_row(img, [0, 1], 12, 42)
	_row(img, [2, 3], 128, 42)
	B._logo(img, 115, 7)
	return img


func _small() -> Image:
	## 154x58: in lists it can be 120 pixels wide, so nearly all logo, with
	## the letters closed up to fill it.
	var img := _sky(154, 58, Vector2i(77, 70), 61)
	B._planet(img, Vector2i(77, 92))
	_word(img, 4, 12, 16)
	return img


func _main_capsule() -> Image:
	## 308x177: the Protektor large on the right, the children under the logo.
	var img := _sky(308, 177, Vector2i(210, 120), 71)
	B._planet(img, Vector2i(160, 122))
	_mech(img, Vector2i(246, 129), 2)
	_row(img, [0, 1, 2, 3], 8, 44)
	B._logo(img, 98, 14)
	return img


func _tall(w: int, h: int) -> Image:
	## The logo, the Protektor at twice the size, the children in front.
	var c := Vector2i(w / 2, h - 92)
	var img := _sky(w, h, c, 81)
	B._planet(img, c + Vector2i(44, -16 if h < 260 else -70))
	_mech(img, c + Vector2i(0, 10), 2)
	_row(img, [0, 1, 2, 3], w / 2 - 89, 43)
	B._logo(img, w / 2, 10 if h < 260 else 18)
	return img


func _hero() -> Image:
	## 480x155, no words: Steam puts the logo over the lower left and crops
	## the sides, so what matters sits right of the middle.
	var img := _sky(480, 155, Vector2i(250, 90), 91)
	B._planet(img, Vector2i(236, 70))
	_mech(img, Vector2i(330, 107), 2)
	_row(img, [0, 1], 222, 44)
	_row(img, [2, 3], 346, 44)
	return img


func _icons() -> void:
	## The community icon, and the client icon as an .ico of PNG pictures.
	var scene: Image = B._icon_scene().img
	scene.resize(192, 192, Image.INTERPOLATE_NEAREST)
	scene = scene.get_region(Rect2i(4, 4, 184, 184))
	scene.convert(Image.FORMAT_RGB8)
	scene.save_jpg(OUT + "community_icon.jpg", 0.97)
	print("wrote community_icon.jpg 184x184")
	var pics: Array[PackedByteArray] = []
	var sizes := [16, 32, 48, 64, 128, 256]
	for s in sizes:
		var i: Image = B._icon()
		i.resize(s, s, Image.INTERPOLATE_NEAREST if s >= 64 else Image.INTERPOLATE_LANCZOS)
		pics.append(i.save_png_to_buffer())
	var f := FileAccess.open(OUT + "client_icon.ico", FileAccess.WRITE)
	for v in [0, 1, sizes.size()]:
		f.store_16(v)
	var at := 6 + 16 * sizes.size()
	for k in sizes.size():
		for v in [sizes[k] % 256, sizes[k] % 256, 0, 0]:
			f.store_8(v)
		f.store_16(1)
		f.store_16(32)
		f.store_32(pics[k].size())
		f.store_32(at)
		at += pics[k].size()
	for p in pics:
		f.store_buffer(p)
	print("wrote client_icon.ico ", sizes)
