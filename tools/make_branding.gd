extends SceneTree
## Renders the app icon, the boot splash, the Discord server icon and the
## itch.io page art with the game's own art code.
## godot --headless --path . -s tools/make_branding.gd
## tools/itch_assets/ (feature itch_store_page; tools/make_itch_assets.sh also
## captures the screenshots): cover.png 630x500 (browse grids: the logo has
## to read small), banner.png 960x240 (the page header, itch's column is
## 960 wide) and background.png 1920x1080 (behind the page). Each is drawn at
## a small pixel size and scaled up by a whole number, so the pixels stay
## square: cover 210x167 at 3x (one row cropped), banner 320x80 at 3x,
## background 320x180 at 6x.
## branding/discord_icon.png is 512x512 and full-bleed (no gold frame): Discord
## shows server icons as a circle, and as a rounded square on hover, so the
## picture runs to the edges and the helm and visor sit well inside the circle.


func _init() -> void:
	var splash := _splash()
	splash.resize(320 * 4, 180 * 4, Image.INTERPOLATE_NEAREST)
	splash.save_png("res://boot_splash.png")
	var icon := _icon()
	icon.resize(256, 256, Image.INTERPOLATE_NEAREST)
	icon.save_png("res://icon.png")
	var discord := _icon_scene().img
	discord.resize(512, 512, Image.INTERPOLATE_NEAREST)
	DirAccess.make_dir_recursive_absolute("res://branding")
	if not FileAccess.file_exists("res://branding/.gdignore"):
		FileAccess.open("res://branding/.gdignore", FileAccess.WRITE).store_string("")
	discord.save_png("res://branding/discord_icon.png")
	print("wrote icon.png, boot_splash.png and branding/discord_icon.png")
	DirAccess.make_dir_recursive_absolute("res://tools/itch_assets")
	var cover := _cover()
	cover.resize(210 * 3, 167 * 3, Image.INTERPOLATE_NEAREST)
	cover.crop(630, 500)
	cover.save_png("res://tools/itch_assets/cover.png")
	var banner := _banner()
	banner.resize(320 * 3, 80 * 3, Image.INTERPOLATE_NEAREST)
	banner.save_png("res://tools/itch_assets/banner.png")
	var bg := _space_art(320, 180, Vector2(-100, -100), 1.0, 0.35)
	bg.resize(320 * 6, 180 * 6, Image.INTERPOLATE_NEAREST)
	bg.save_png("res://tools/itch_assets/background.png")
	print("wrote tools/itch_assets/cover.png, banner.png and background.png")
	quit()


static func text(img: Image, s: String, x: int, y: int, k: int, c: Color, shadow: bool = true) -> void:
	## Pixel-font text straight into an image (PixFont's glyph grids).
	if shadow:
		text(img, s, x + k, y + k, k, Pal.INK, false)
	var cx := x
	for ch in s:
		if ch == " ":
			cx += 3 * k
			continue
		var rows: PackedStringArray = (PixFont.GLYPHS.get(ch, "") as String).split("|")
		var w := 0
		for r in rows.size():
			w = maxi(w, rows[r].length())
			for col in rows[r].length():
				if rows[r][col] == "#":
					img.fill_rect(Rect2i(cx + col * k, y + r * k, k, k), c)
		cx += (w + 1) * k


static func text_w(s: String, k: int) -> int:
	var w := 0
	for ch in s:
		if ch == " ":
			w += 3 * k
			continue
		var rows: PackedStringArray = (PixFont.GLYPHS.get(ch, "") as String).split("|")
		var gw := 0
		for r in rows:
			gw = maxi(gw, r.length())
		w += (gw + 1) * k
	return w


static func _shield(img: Image, c: Vector2, r: float, from: float, to: float, col: Color) -> void:
	## Segmented crescent of light, like the shield in a deployment.
	var n := int(r * 7.0)
	for i in n:
		var a := lerpf(from, to, float(i) / n)
		var seg := fmod((a - from) / (PI / 6.0), 1.0)
		if seg > 0.82:
			continue
		for dr in [0.0, 1.0]:
			var p: Vector2 = c + Vector2(cos(a), sin(a)) * (r + dr)
			var px := Vector2i(roundi(p.x), roundi(p.y))
			if Rect2i(Vector2i.ZERO, img.get_size()).has_point(px):
				img.set_pixelv(px, col if dr == 0.0 else Color(col, 0.55).blend(img.get_pixelv(px)))


static func _splash() -> Image:
	## The loading screen: the studio card's own backdrop with LOADING in the
	## middle, so the BAYERIAN card takes over from it without a seam.
	var img: Image = ArtCine.studio().img
	var k := 2
	var word := "LOADING"
	var x := 160 - text_w(word, k) / 2
	var y := 90 - PixFont.ASCENT * k / 2
	text(img, word, x, y, k, Pal.TEXT_DIM.lerp(Pal.TEXT, 0.4))
	return img


static func _add(img: Image, x: int, y: int, c: Color, k: float) -> void:
	## Additive light: brightens what is already there.
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	var o := img.get_pixel(x, y)
	if o.a < 0.5:
		return
	img.set_pixel(x, y, Color(minf(1.0, o.r + c.r * k), minf(1.0, o.g + c.g * k), minf(1.0, o.b + c.b * k), o.a))


static func _halo(img: Image, cx: float, cy: float, r: float, c: Color, k: float) -> void:
	## Stepped (banded, not smooth) glow so it still reads as pixel art.
	for y in range(floori(cy - r), ceili(cy + r) + 1):
		for x in range(floori(cx - r), ceili(cx + r) + 1):
			var d := Vector2(x + 0.5 - cx, y + 0.5 - cy).length() / r
			if d < 1.0:
				_add(img, x, y, c, k * (ceilf((1.0 - d) * 3.0) / 3.0))


static func _twinkle(b: PixBuf, x: int, y: int, n: int, c: Color) -> void:
	## Four-point star sparkle.
	for i in range(1, n + 1):
		var cc := c if i < n else c.lerp(Pal.SYNC, 0.5)
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			b.pset(x + d.x * i, y + d.y * i, cc)
	b.pset(x, y, Color.WHITE)


static func _bust() -> PixBuf:
	## A Protektor from the chest up: smooth faceless helm with a blazing
	## V visor, gold crest and ear fins, heavy pauldrons and the neural core.
	var b := PixBuf.new(64, 64)
	var plate := Pal.FROST.lerp(Pal.STEEL, 0.15)
	var dark := Pal.NAVY.lerp(Pal.STEEL, 0.3)
	var gold := Pal.HONEY.lerp(Pal.LEMON, 0.35)
	# torso and collar
	b.poly([Vector2(22, 64), Vector2(25, 46), Vector2(47, 46), Vector2(50, 64)], dark)
	b.ball(36, 60, 12, 10, plate)
	# neck
	b.rect(31, 38, 10, 9, Pal.INK2)
	b.rect(32, 41, 8, 1, Pal.SYNC.lerp(Pal.NAVY, 0.3))
	b.rect(32, 44, 8, 1, Pal.SYNC.lerp(Pal.NAVY, 0.3))
	# pauldrons
	b.ball(21, 52, 9, 8, plate)
	b.ball(51, 52, 9, 8, Pal.shade(plate))
	b.rect(13, 55, 15, 2, gold)
	b.rect(44, 55, 15, 2, Pal.shade(gold))
	# ear fins, swept back
	b.poly([Vector2(25, 26), Vector2(19, 18), Vector2(25, 31)], gold)
	b.poly([Vector2(47, 26), Vector2(53, 18), Vector2(47, 31)], Pal.shade(gold))
	# helm: dome plus a tapering jaw
	b.ball(36, 28, 12, 12, plate)
	b.poly([Vector2(25, 31), Vector2(47, 31), Vector2(43, 41), Vector2(29, 41)], Pal.shade(plate))
	b.poly([Vector2(25, 31), Vector2(36, 31), Vector2(36, 41), Vector2(29, 41)], plate)
	# crest fin
	b.poly([Vector2(36, 9), Vector2(33, 19), Vector2(39, 19)], gold)
	b.poly([Vector2(36, 9), Vector2(36, 19), Vector2(39, 19)], Pal.shade(gold))
	# V visor
	b.poly([Vector2(25, 26), Vector2(47, 26), Vector2(46, 31), Vector2(36, 35), Vector2(26, 31)], Pal.INK2)
	b.poly([Vector2(27, 28), Vector2(45, 28), Vector2(44.5, 30.5), Vector2(36, 33.5), Vector2(27.5, 30.5)], Pal.SYNC)
	b.rect(29, 29, 14, 1, Color.WHITE)
	b.rect(34, 30, 4, 2, Color.WHITE)
	# jaw vents
	for k in 3:
		b.rect(32 + k * 3, 37, 2, 1, Pal.deep(plate))
	b.outline()
	# core
	b.circ(36, 58, 5, Pal.INK2)
	b.circ(36, 58, 4, Pal.SYNC)
	b.circ(36, 58, 2, Color.WHITE)
	for s in [-1, 1]:
		b.line(36 + s * 5, 58, 36 + s * 11, 53, Pal.SYNC.lerp(plate, 0.2))
	return b


static func _icon() -> Image:
	var b := _icon_scene()
	# rounded tile: gold bevelled rim around everything
	for y in 64:
		for x in 64:
			var cx := clampf(x + 0.5, 7.0, 57.0)
			var cy := clampf(y + 0.5, 7.0, 57.0)
			var d := Vector2(x + 0.5 - cx, y + 0.5 - cy).length()
			var e := mini(mini(x, y), mini(63 - x, 63 - y))
			if d > 7.0:
				b.pset(x, y, PixBuf.CLEAR)
			elif d > 5.6 or e < 2:
				b.pset(x, y, Pal.hi(Pal.HONEY) if x + y < 63 else Pal.shade(Pal.HONEY))
			elif d > 4.4 or e < 3:
				b.pset(x, y, Pal.INK)
	return b.img


static func _icon_scene() -> PixBuf:
	## The icon's picture without its frame: the Protektor, its planet and
	## the shield taking a hit.
	var b := PixBuf.new(64, 64)
	var mid := Vector2(36, 28)
	# backdrop: violet night with a teal sunburst behind the planet
	for y in 64:
		for x in 64:
			var p := Vector2(x + 0.5, y + 0.5) - mid
			var d := p.length() / 46.0
			var c := Pal.TEAL.lerp(Pal.PURPLE, clampf(d * 1.3, 0.0, 1.0)).lerp(Pal.INK, clampf(d - 0.5, 0.0, 0.8))
			if fmod(p.angle() + TAU + 0.1, TAU / 16.0) < TAU / 32.0:
				c = c.lerp(Pal.SYNC, 0.22 * clampf(1.3 - d, 0.0, 1.0))
			if (x + y) % 2 == 0 and fmod(d * 8.0, 1.0) < 0.5:
				c = c.lerp(Pal.INK, 0.08)
			b.pset(x, y, c)
	for i in 26:
		var sx := 3 + int(Pal.hash2(i, 11) * 58)
		var sy := 3 + int(Pal.hash2(i, 12) * 58)
		b.pset(sx, sy, Pal.WHITE.lerp(Pal.LILAC, Pal.hash2(i, 13) * 0.6))
	# the planet it guards, huge behind it like a halo
	_halo(b.img, mid.x, mid.y, 30.0, Pal.SYNC, 0.3)
	var planet: Image = ArtMission.planet("green_planet", 46, 9).img
	# richer than in-game so it pops at launcher size
	for y in planet.get_height():
		for x in planet.get_width():
			var c := planet.get_pixel(x, y)
			if c.a > 0.5:
				planet.set_pixel(x, y, Color.from_hsv(c.h, minf(1.0, c.s * 1.7), minf(1.0, c.v * 1.15)))
	b.img.blend_rect(planet, Rect2i(Vector2i.ZERO, planet.get_size()), Vector2i(mid) - planet.get_size() / 2)
	for y in 64:
		for x in 64:
			var dd := Vector2(x + 0.5, y + 0.5).distance_to(mid)
			if absf(dd - 24.0) < 0.8:
				b.pset(x, y, Pal.SYNC.lerp(Color.WHITE, 0.3))
			elif absf(dd - 25.2) < 0.6:
				_add(b.img, x, y, Pal.SYNC, 0.35)
	var bust := _bust()
	b.img.blend_rect(bust.img, Rect2i(0, 0, 64, 64), Vector2i.ZERO)
	# visor and core bloom
	_halo(b.img, 36, 30, 9.0, Pal.SYNC, 0.28)
	_halo(b.img, 36, 58, 7.0, Pal.SYNC, 0.35)
	# the shield: a thick segmented arc of light sweeping round the left side
	var sc := Vector2(36, 34)
	var a0 := PI * 0.6
	var a1 := PI * 1.32
	for i in 260:
		var a := lerpf(a0, a1, float(i) / 260)
		if fmod((a - a0) / (PI / 8.0), 1.0) > 0.86:
			continue
		var u := Vector2(cos(a), sin(a))
		for dr: float in [-1.5, -0.5, 0.5, 1.5, 2.5]:
			var q := sc + u * (26.0 + dr)
			b.pset(int(q.x), int(q.y), Color.WHITE if dr == -0.5 else (Pal.SYNC if dr < 2.0 else Pal.SYNC.lerp(Pal.TEAL, 0.5)))
		for dr: float in [-4.0, -3.0, 4.0, 5.0]:
			var q := sc + u * (26.0 + dr)
			_add(b.img, int(q.x), int(q.y), Pal.SYNC, 0.25)
	# an enemy bolt smashing into the shield: ember streak and spark burst
	var hit := sc + Vector2.from_angle(PI * 1.2) * 26.0
	var from := hit + Vector2(-7, -11)
	for k in 10:
		var q := hit.lerp(from, float(k) / 10.0)
		var col := Color.WHITE if k < 2 else (Pal.LEMON if k < 5 else Pal.EMBER)
		var sz := 2 if k < 6 else 1
		b.img.fill_rect(Rect2i(Vector2i(q), Vector2i(sz, sz)), col)
	_halo(b.img, hit.x, hit.y, 10.0, Pal.EMBER, 0.5)
	for k in 7:
		var a := PI * 0.2 + (k - 3) * 0.45
		var l := 4.0 + Pal.hash2(k, 21) * 5.0
		for t in int(l):
			var q := hit + Vector2.from_angle(a) * (2.0 + t)
			b.pset(int(q.x), int(q.y), Pal.LEMON if t < l * 0.5 else Pal.EMBER)
	_twinkle(b, int(hit.x), int(hit.y), 3, Color.WHITE)
	_twinkle(b, 55, 9, 2, Pal.WHITE)
	_twinkle(b, 8, 54, 1, Pal.WHITE)
	_twinkle(b, 58, 38, 1, Pal.LEMON)
	return b


# ---------------------------------------------------------------- itch.io ---

static func _space_art(w: int, h: int, glow: Vector2, glow_r: float, dark: float = 0.0) -> Image:
	## The title screen's sky at any size: star dust, a violet nebula and a
	## teal glow round `glow` (radius glow_r), dithered, with a vignette.
	## `dark` sinks it toward ink (the page background sits behind text).
	var b := ArtMission.space(w, h, "green_planet")
	var bayer := ArtMission.BAYER
	for y in h:
		for x in w:
			var c := b.img.get_pixel(x, y)
			var th: float = (bayer[y % 4][x % 4] + 0.5) / 16.0
			var v := Pal.noise(x * 0.6, y * 1.1, 3.0) * 0.5 + 0.5 - Vector2(x - w * 0.28, (y - h * 0.28) * 1.8).length() / (w * 0.6)
			if v > th * 0.6 + 0.05:
				c = c.lerp(Pal.PURPLE.lerp(Pal.VOID, 0.25), 0.5 if v > th * 0.6 + 0.28 else 0.28)
			var g := 1.0 - Vector2(x, y).distance_to(glow) / glow_r + Pal.noise(x * 1.3, y * 1.3, 8.0) * 0.12
			if g > th:
				c = c.lerp(Pal.TEAL.lerp(Pal.SYNC, 0.15), 0.42 if g > th + 0.3 else 0.24)
			var e := Vector2((x - w / 2.0) / (w / 2.0), (y - h / 2.0) / (h / 2.0)).length()
			if e - 0.85 > th * 0.5:
				c = c.lerp(Pal.INK, 0.45 if e > 1.15 else 0.25)
			if dark > 0.0:
				c = c.lerp(Pal.INK, dark)
			b.img.set_pixel(x, y, c)
	return b.img


static func _blit(dst: Image, src: Image, at: Vector2i) -> void:
	dst.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), at)


static func _logo(img: Image, cx: int, y: int) -> void:
	## PROTEKTOR in the title screen's chrome letters, centred on cx, with
	## CHILDREN OF THE VOID under it in the title's ember-gold.
	var word := "PROTEKTOR"
	var lw := (word.length() - 1) * 19 + 20
	var x := cx - lw / 2
	for i in word.length():
		_blit(img, ArtTitle.logo_letter(word[i]), Vector2i(x + i * 19, y))
	var sub := "CHILDREN OF THE VOID"
	text(img, sub, cx - text_w(sub, 1) / 2, y + 32, 1, Pal.LEMON.lerp(Pal.EMBER, 0.25))


static func _planet(img: Image, c: Vector2i) -> void:
	## Terra Virex as on the title: richer ground, its cloud layer, and a
	## segmented shield ring sweeping round it.
	var p := ArtTitle.planet_image(0)
	var cl := ArtTitle.cloud_image(0)
	_halo(img, c.x, c.y, 62.0, Pal.SYNC, 0.12)
	_blit(img, p, c - p.get_size() / 2)
	_blit(img, cl, c - cl.get_size() / 2)
	_shield(img, Vector2(c), 56.0, PI * 0.95, PI * 1.75, Pal.SYNC.lerp(Color.WHITE, 0.25))
	_shield(img, Vector2(c), 56.0, PI * -0.05, PI * 0.55, Pal.SYNC)


static func _cover() -> Image:
	## itch's browse-grid cover: the logo across the top, Terra Virex behind,
	## a Protektor rising in front of it with the shield up.
	var w := 210
	var h := 167
	var pc := Vector2i(150, 104)
	var img := _space_art(w, h, Vector2(pc), 120.0)
	var b := PixBuf.new(w, h)
	b.img = img
	for i in 30:
		b.pset(int(Pal.hash2(i, 31) * w), int(Pal.hash2(i, 32) * h), Pal.WHITE.lerp(Pal.LILAC, Pal.hash2(i, 33) * 0.6))
	_planet(img, pc)
	# the Protektor, bottom left, its shield sweeping round its left side
	var at := Vector2i(30, h - 64)
	_halo(img, at.x + 36, at.y + 30, 26.0, Pal.SYNC, 0.18)
	_blit(img, _bust().img, at)
	_halo(img, at.x + 36, at.y + 30, 8.0, Pal.SYNC, 0.3)
	_halo(img, at.x + 36, at.y + 58, 6.0, Pal.SYNC, 0.35)
	_shield(img, Vector2(at.x + 36, at.y + 40), 34.0, PI * 0.62, PI * 1.38, Color.WHITE)
	_shield(img, Vector2(at.x + 36, at.y + 40), 35.0, PI * 0.62, PI * 1.38, Pal.SYNC)
	_twinkle(b, 186, 30, 2, Pal.WHITE)
	_twinkle(b, 14, 70, 1, Pal.LEMON)
	_twinkle(b, 118, 150, 1, Pal.WHITE)
	_logo(img, w / 2, 8)
	return img


static func _banner() -> Image:
	## The page header: the logo centred on a strip of the title's sky, Terra
	## Virex rising at the right edge and a Protektor at the left.
	var w := 320
	var h := 80
	var pc := Vector2i(282, 74)
	var img := _space_art(w, h, Vector2(pc), 140.0)
	var b := PixBuf.new(w, h)
	b.img = img
	for i in 40:
		b.pset(int(Pal.hash2(i, 41) * w), int(Pal.hash2(i, 42) * h), Pal.WHITE.lerp(Pal.LILAC, Pal.hash2(i, 43) * 0.6))
	_planet(img, pc)
	var at := Vector2i(4, h - 56)
	_halo(img, at.x + 36, at.y + 30, 22.0, Pal.SYNC, 0.16)
	_blit(img, _bust().img, at)
	_halo(img, at.x + 36, at.y + 30, 8.0, Pal.SYNC, 0.3)
	_twinkle(b, 96, 12, 2, Pal.WHITE)
	_twinkle(b, 232, 62, 1, Pal.LEMON)
	_logo(img, w / 2, 14)
	return img
