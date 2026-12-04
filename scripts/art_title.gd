class_name ArtTitle
## The title screen's art that other tools draw too (tools/make_branding.gd
## for the itch.io page art): the chrome logo letters and Terra Virex with
## its cloud layer. Static and free of autoloads, so a -s tool script can
## use it without the game running.

const PLANET_D := 100
const CLOUD_FRAMES := 48

## Logo letters as 8x11 grids, drawn at 2x: chunky two-pixel strokes.
const LOGO_GLYPHS := {
	"P": ["######..", "#######.", "##...###", "##....##", "##...###", "#######.", "######..", "##......", "##......", "##......", "##......"],
	"R": ["######..", "#######.", "##...###", "##....##", "##...###", "#######.", "######..", "##.###..", "##..###.", "##...###", "##....##"],
	"O": [".######.", "########", "##....##", "##....##", "##....##", "##....##", "##....##", "##....##", "##....##", "########", ".######."],
	"T": ["########", "########", "...##...", "...##...", "...##...", "...##...", "...##...", "...##...", "...##...", "...##...", "...##..."],
	"E": ["########", "########", "##......", "##......", "##......", "######..", "######..", "##......", "##......", "########", "########"],
	"K": ["##....##", "##...###", "##..###.", "##.###..", "#####...", "####....", "#####...", "##.###..", "##..###.", "##...###", "##....##"],
}


static func planet_image(f: int) -> Image:
	## Terra Virex in richer colours than in-game, so it carries the title.
	var img: Image = ArtMission.planet("green_planet", PLANET_D, f).img
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.5:
				img.set_pixel(x, y, Color.from_hsv(c.h, minf(1.0, c.s * 1.7), minf(1.0, c.v * 1.12)))
	return img


static func cloud_image(f: int) -> Image:
	## A cloud layer turning faster than the ground: finer swirls, lit by the
	## same sun, fading out on the night side, with a soft shadow below each.
	var d := PLANET_D
	var img := Image.create_empty(d + 4, d + 4, false, Image.FORMAT_RGBA8)
	var r := d / 2.0
	var c0 := Vector2(img.get_width(), img.get_height()) / 2.0
	var rot := float(f) / CLOUD_FRAMES * TAU
	var L := Vector3(-0.6, -0.55, 0.58).normalized()
	var w := img.get_width()
	var hgt := img.get_height()
	var cover := PackedFloat32Array()
	cover.resize(w * hgt)
	var lit := PackedFloat32Array()
	lit.resize(w * hgt)
	for py in hgt:
		for px in w:
			var dx := (px + 0.5 - c0.x) / r
			var dy := (py + 0.5 - c0.y) / r
			var dd := dx * dx + dy * dy
			if dd > 0.97:
				cover[py * w + px] = -9.0
				lit[py * w + px] = -9.0
				continue
			var nz := sqrt(1.0 - dd)
			var sx := dx * cos(rot) + nz * sin(rot)
			var sz := -dx * sin(rot) + nz * cos(rot)
			# streaky bands along the latitude, broken up by finer noise
			cover[py * w + px] = ArtMission._n3(sx * 0.8, dy * 2.2, sz * 0.8, 2.4, 57.0) * 0.7 + ArtMission._n3(sx, dy, sz, 4.5, 63.0) * 0.3
			lit[py * w + px] = Vector3(dx, dy, nz).dot(L)
	for py in hgt:
		for px in w:
			var i := py * w + px
			var l := lit[i]
			if l < -0.45:
				continue
			var n := cover[i]
			if n > 0.1:
				var col := Pal.WHITE if l > 0.55 else (Pal.FROST if l > 0.0 else Pal.SKY.lerp(Pal.NAVY, 0.3))
				img.set_pixel(px, py, Color(col, 0.95 if n > 0.22 else 0.6))
			elif px + 2 < w and py + 2 < hgt and cover[i + 2 * w + 2] > 0.14 and l > -0.2:
				img.set_pixel(px, py, Color(Pal.INK, 0.28))
	return img


static func logo_letter(ch: String) -> Image:
	## Chrome letter: sky-to-white top, a dark horizon line, teal-to-cyan bottom,
	## a lit top-left edge, a three-pixel extrude and a dark outline.
	var rows: Array = LOGO_GLYPHS[ch]
	var gw := 16
	var gh := 22
	var img := Image.create_empty(gw + 4, gh + 6, false, Image.FORMAT_RGBA8)
	var mask := func(x: int, y: int) -> bool:
		if x < 0 or y < 0 or x >= gw or y >= gh:
			return false
		return (rows[y / 2] as String)[x / 2] == "#"
	var ox := 2
	var oy := 1
	# extrude
	for d in [3, 2, 1]:
		var ec := Pal.NAVY.lerp(Pal.TEAL, 0.25 * (3 - d)).lerp(Pal.PLUM, 0.3)
		for y in gh:
			for x in gw:
				if mask.call(x, y):
					img.set_pixel(ox + x + (1 if d == 3 else 0), oy + y + d, ec)
	# face
	for y in gh:
		var c: Color
		if y < 10:
			c = Pal.WHITE.lerp(Pal.SYNC.lerp(Pal.SKY, 0.3), y / 10.0)
		elif y < 12:
			c = Pal.NAVY.lerp(Pal.TEAL, 0.5 if y == 11 else 0.1)
		else:
			c = Pal.TEAL.lerp(Pal.SYNC, (y - 12) / 9.0)
		for x in gw:
			if not mask.call(x, y):
				continue
			var cc := c
			if not mask.call(x - 1, y) or not mask.call(x, y - 1):
				cc = Color.WHITE if y < 11 else cc.lerp(Color.WHITE, 0.45)
			elif not mask.call(x + 1, y) and y >= 12:
				cc = cc.lerp(Pal.NAVY, 0.25)
			img.set_pixel(ox + x, oy + y, cc)
	# outline
	var src := img.duplicate() as Image
	for y in img.get_height():
		for x in img.get_width():
			if src.get_pixel(x, y).a > 0.5:
				continue
			for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height() and src.get_pixelv(q).a > 0.5:
					img.set_pixel(x, y, Pal.INK)
					break
	return img
