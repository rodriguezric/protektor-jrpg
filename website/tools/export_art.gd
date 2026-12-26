extends SceneTree
## Exports the website's art and sounds from the game's own generators, so the
## site never drifts from the game. Run through website/tools/build_assets.sh.
## Writes PNGs to website/assets/ and the training room's sprite atlas and
## sounds to website/js/sim_assets.js (inlined, so the page also works when it
## is opened straight from disk).

const OUT := "res://website/assets/"
const HEADINGS := 32
const DRONES := {"drone_basic": 22.0, "drone_sine": 22.0, "drone_fast": 22.0, "drone_shifter": 22.0,
	"charger_drone": 30.0, "drone_tank": 40.0, "circle_shooter_drone": 42.0}
const SOUNDS := ["blip", "confirm", "cancel", "shoot", "block", "hurt", "enemy_hit", "enemy_die", "tell", "enemy_shoot",
	"portal", "combo", "beep", "sync", "syncdown", "heartbeat", "whoosh", "paper"]

var atlas_items := []


func save(img: Image, name: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path((OUT + name).get_base_dir()))
	img.save_png(OUT + name + ".png")


func strip(frames: Array, cols: int = 0) -> Image:
	## Same-size frames in a grid, left to right.
	var w: int = frames[0].get_width()
	var h: int = frames[0].get_height()
	if cols <= 0:
		cols = frames.size()
	var out := Image.create_empty(w * cols, h * ceili(float(frames.size()) / cols), false, Image.FORMAT_RGBA8)
	for i in frames.size():
		var f: Image = frames[i]
		f.convert(Image.FORMAT_RGBA8)
		out.blit_rect(f, Rect2i(0, 0, w, h), Vector2i((i % cols) * w, (i / cols) * h))
	return out


func _init() -> void:
	_ui()
	_hero()
	_planets()
	_people()
	_scenes()
	_props()
	_sim()
	quit()


func _ui() -> void:
	for n in ["box", "bar_box", "sys_box", "gold_box", "red_box", "cursor", "down", "cell_on", "cell_off", "lock", "sparkle"]:
		save(ArtUI.make(n).img, "ui/" + n)


func _hero() -> void:
	var word := "PROTEKTOR"
	var logo := Image.create_empty(19 * word.length() + 1, 28, false, Image.FORMAT_RGBA8)
	for i in word.length():
		var l: Image = ArtTitle.logo_letter(word[i])
		logo.blend_rect(l, Rect2i(Vector2i.ZERO, l.get_size()), Vector2i(i * 19, 0))
	save(logo, "logo")
	var fr := []
	for f in ArtMission.PLANET_FRAMES:
		fr.append(ArtTitle.planet_image(f))
	save(strip(fr, 8), "hero_planet")
	fr = []
	for f in ArtTitle.CLOUD_FRAMES:
		fr.append(ArtTitle.cloud_image(f))
	save(strip(fr, 8), "hero_clouds")
	save(load("res://tools/make_branding.gd")._bust().img, "bust")
	# the title screen's backdrop (TitleScreen.backdrop), wider
	var w := 480
	var h := 270
	var b := ArtMission.space(w, h, "green_planet")
	for y in h:
		for x in w:
			var c := b.img.get_pixel(x, y)
			var th: float = (ArtMission.BAYER[y % 4][x % 4] + 0.5) / 16.0
			var v := Pal.noise(x * 0.5, y * 0.9, 3.0) * 0.5 + 0.5 - Vector2(x - 150, (y - 90) * 1.6).length() / 270.0
			if v > th * 0.6 + 0.05:
				c = c.lerp(Pal.PURPLE.lerp(Pal.VOID, 0.25), 0.5 if v > th * 0.6 + 0.28 else 0.28)
			var g := 1.0 - Vector2(x, y).distance_to(Vector2(350, 140)) / 170.0 + Pal.noise(x * 1.1, y * 1.1, 8.0) * 0.12
			if g > th:
				c = c.lerp(Pal.TEAL.lerp(Pal.SYNC, 0.15), 0.42 if g > th + 0.3 else 0.24)
			b.img.set_pixel(x, y, c)
	save(b.img, "space")


func _planets() -> void:
	for id in Data.PLANETS:
		var fr := []
		for f in ArtMission.PLANET_FRAMES:
			fr.append(ArtMission.planet(Data.PLANET_INFO[id].tex, 48, f).img)
		save(strip(fr, 8), "planets/" + id)


func _people() -> void:
	var specs := {}
	for id in ["pala", "hiro", "midas", "instructor", "mother", "father", "okafor", "hale", "benno", "tomas", "juno", "pip", "wren"]:
		specs[id] = Data.CAST[id]
	for i in Data.LOOKS.size():
		var s: Dictionary = Data.LOOKS[i].duplicate()
		s.merge({"top": Pal.TEAL, "hood": true, "hoodc": Pal.TEAL, "jacket": Data.JACKET, "bottom": Pal.SLATE, "shoes": Pal.BARK, "badge": true})
		specs["you%d" % i] = s
	for id in specs:
		var s: Dictionary = specs[id]
		# standing: rest, breath in, blink, step, step
		save(strip([ArtPeople.render(s, 0, 0).img, ArtPeople.render(s, 0, 4).img, ArtPeople.render(s, 0, 0, "blink").img,
			ArtPeople.render(s, 0, 1).img, ArtPeople.render(s, 0, 3).img]), "people/" + id)
		# faces: one row per mood; columns are mouth shut, open, blinking
		var faces := []
		for m in ["", "smile", "sad", "angry"]:
			faces.append(ArtPortraits.from_sprite(s, m, false, false, 1).img)
			faces.append(ArtPortraits.from_sprite(s, m, false, true, 1).img)
			faces.append(ArtPortraits.from_sprite(s, m, true, false, 1).img)
		save(strip(faces, 3), "faces/" + id)


func _scenes() -> void:
	var city: Image = ArtCine.make("city", 0).img
	var frame: Image = ArtCine.make("city_frame", 0).img
	city.convert(Image.FORMAT_RGBA8)
	city.blend_rect(frame, Rect2i(Vector2i.ZERO, frame.get_size()), Vector2i(160 - frame.get_width() / 2, 90 - frame.get_height() / 2))
	save(city, "scenes/city")
	var table: Image = ArtCine.make("table", 0).img
	var letter: Image = ArtCine.make("letter", 0).img
	table.convert(Image.FORMAT_RGBA8)
	table.blend_rect(letter, Rect2i(Vector2i.ZERO, letter.get_size()), Vector2i(160 - letter.get_width() / 2, 92 - letter.get_height() / 2))
	save(table, "scenes/letter")
	var bg: Image = ArtCine.make("badge_bg", 0).img
	var badge: Image = ArtCine.make("badge", 0).img
	bg.convert(Image.FORMAT_RGBA8)
	bg.blend_rect(badge, Rect2i(Vector2i.ZERO, badge.get_size()), Vector2i(160 - badge.get_width() / 2, 90 - badge.get_height() / 2))
	save(bg, "scenes/badge")
	for n in ["academy_ext", "transport_sky", "chamber", "remote", "horizon"]:
		save(ArtCine.make(n, 0).img, "scenes/" + n)


func _props() -> void:
	for n in ["noticeboard", "bin", "toy", "starbox", "mech", "vending", "tray", "tv", "simpod", "bench", "plant", "console", "locker", "bot", "cat", "streetlamp", "lamp"]:
		save(ArtProps.make(n, 0).img, "props/" + n)
	save(ArtTiles.ground(["############", "............", "............", "............"], "academy"), "floor")


# ---------------------------------------------------------- training room ---

func add(key: String, img: Image) -> void:
	img.convert(Image.FORMAT_RGBA8)
	atlas_items.append([key, img])


func _sim() -> void:
	for kind in DRONES:
		var d := ArtMission.sprite_size(kind, DRONES[kind])
		for f in 2:
			for h in HEADINGS:
				add("%s:%d:%d" % [kind, h, f], ArtMission.drone(ArtMission.NEON + kind, d, roundi(h * 360.0 / HEADINGS) % 360, f).img)
	var rd := ArtMission.sprite_size("asteroid", 18.0)
	for v in 5:
		for f in 16:
			add("rock:%d:%d" % [v, f], ArtMission.hazard(ArtMission.NEON + "asteroid", rd, v, f).img)
	for f in ArtMission.PLANET_FRAMES:
		add("globe:%d" % f, ArtMission.sim_globe(16, f).img)
	for f in 8:
		add("portal:%d" % f, ArtMission.spawn_portal(ArtMission.sprite_size("drone_fast", 22.0) + 8, f).img)
	add("tell", ArtUI.make("emote_!").img)
	add("grid", ArtMission.sim_grid(176, 176).img)
	# simple shelf packing, tallest first
	atlas_items.sort_custom(func(a, b): return a[1].get_height() > b[1].get_height())
	var W := 512
	var x := 0
	var y := 0
	var row := 0
	var rects := {}
	for it in atlas_items:
		var im: Image = it[1]
		if x + im.get_width() > W:
			x = 0
			y += row
			row = 0
		rects[it[0]] = [x, y, im.get_width(), im.get_height()]
		x += im.get_width()
		row = maxi(row, im.get_height())
	var atlas := Image.create_empty(W, y + row, false, Image.FORMAT_RGBA8)
	for it in atlas_items:
		var r: Array = rects[it[0]]
		atlas.blit_rect(it[1], Rect2i(0, 0, r[2], r[3]), Vector2i(r[0], r[1]))
	var sfx = load("res://scripts/sfx.gd").new()
	var snd := {}
	for n in SOUNDS:
		snd[n] = Marshalls.raw_to_base64(_wav_bytes(sfx._make(n)))
	sfx.free()
	var f := FileAccess.open("res://website/js/sim_assets.js", FileAccess.WRITE)
	f.store_string("// Generated by website/tools/export_art.gd from the game's art and synth. Do not edit.\n")
	f.store_string("window.SIM_ASSETS = {\nheadings: %d,\natlas: \"data:image/png;base64,%s\",\n" % [HEADINGS, Marshalls.raw_to_base64(atlas.save_png_to_buffer())])
	f.store_string("rects: %s,\nsounds: %s\n};\n" % [JSON.stringify(rects), JSON.stringify(snd)])
	print("atlas ", atlas.get_size(), " sprites ", rects.size())


func _wav_bytes(s: PackedFloat32Array) -> PackedByteArray:
	## 16-bit mono WAV at the synth's rate.
	var b := StreamPeerBuffer.new()
	b.put_data("RIFF".to_ascii_buffer())
	b.put_u32(36 + s.size() * 2)
	b.put_data("WAVEfmt ".to_ascii_buffer())
	b.put_u32(16)
	b.put_u16(1)
	b.put_u16(1)
	b.put_u32(22050)
	b.put_u32(44100)
	b.put_u16(2)
	b.put_u16(16)
	b.put_data("data".to_ascii_buffer())
	b.put_u32(s.size() * 2)
	for v in s:
		b.put_16(int(clampf(tanh(v * 1.2), -1.0, 1.0) * 32000.0))
	return b.data_array
