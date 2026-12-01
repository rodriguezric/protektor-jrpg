class_name TitleScreen
extends Control
## Title: Terra Virex turning inside its shield ring under a glowing nebula,
## and a chrome PROTEKTOR logo that fades in and catches a passing shine.

const PLANET_D := 100
const PLANET_POS := Vector2(196, 34)
const RING_TILT := -0.22
const LOGO_X := 16.0
const LOGO_Y := 20.0

## Logo letters as 8x11 grids, drawn at 2x: chunky two-pixel strokes.
const LOGO_GLYPHS := {
	"P": ["######..", "#######.", "##...###", "##....##", "##...###", "#######.", "######..", "##......", "##......", "##......", "##......"],
	"R": ["######..", "#######.", "##...###", "##....##", "##...###", "#######.", "######..", "##.###..", "##..###.", "##...###", "##....##"],
	"O": [".######.", "########", "##....##", "##....##", "##....##", "##....##", "##....##", "##....##", "##....##", "########", ".######."],
	"T": ["########", "########", "...##...", "...##...", "...##...", "...##...", "...##...", "...##...", "...##...", "...##...", "...##..."],
	"E": ["########", "########", "##......", "##......", "##......", "######..", "######..", "##......", "##......", "########", "########"],
	"K": ["##....##", "##...###", "##..###.", "##.###..", "#####...", "####....", "#####...", "##.###..", "##..###.", "##...###", "##....##"],
}

static var _backdrop_tex: Texture2D
static var _planet_frames := {}
static var _cloud_frames := {}
## Images built by the worker thread, read on the main thread under _lock.
static var _planet_imgs := {}
static var _cloud_imgs := {}
static var _lock := Mutex.new()
static var _task := -1
static var _abort := false
static var _panel_tex: Texture2D

const CLOUD_FRAMES := 48

var t := 0.0
var planet: TextureRect
var back: Node2D
var front: Node2D
var letters: Array = []
var sub: Label
var press: Label
var menu: Menu
var clouds: TextureRect
var sel_bar: Control
var landed := false
var shine_t := -10.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := TextureRect.new()
	bg.texture = backdrop()
	add_child(bg)
	back = Node2D.new()
	back.draw.connect(_draw_back)
	add_child(back)
	planet = TextureRect.new()
	planet.position = PLANET_POS
	add_child(planet)
	prebuild()
	clouds = TextureRect.new()
	clouds.position = PLANET_POS
	add_child(clouds)
	front = Node2D.new()
	front.draw.connect(_draw_front)
	add_child(front)
	var word := "PROTEKTOR"
	var x := LOGO_X
	for i in word.length():
		var l := TextureRect.new()
		l.texture = ImageTexture.create_from_image(logo_letter(word[i]))
		l.position = Vector2(x, LOGO_Y)
		l.modulate.a = 0.0
		add_child(l)
		letters.append(l)
		x += 19.0
	sub = Art.shadow_label("CHILDREN OF THE VOID", Pal.LEMON.lerp(Pal.EMBER, 0.25))
	sub.position = Vector2(floorf(LOGO_X + 86.0 - Art.text_width("CHILDREN OF THE VOID") / 2.0), 52)
	sub.modulate.a = 0.0
	add_child(sub)
	var v := Art.label("v" + str(ProjectSettings.get_setting("application/config/version", "0.0.0")), Pal.TEXT_DIM)
	v.position = Vector2(22, 168)
	add_child(v)
	if Demo.on():
		var badge := Art.shadow_label("DEMO", Pal.LEMON)
		badge.position = Vector2(26 + Art.text_width(v.text), 168)
		add_child(badge)
	if Fullscreen.available():
		var fs := Fullscreen.CornerButton.new()
		fs.position = Vector2(305, 4)
		add_child(fs)


static func backdrop() -> Texture2D:
	## Star dust with a violet and teal nebula and a dark vignette, dithered.
	if _backdrop_tex:
		return _backdrop_tex
	var b := ArtMission.space(320, 180, "green_planet")
	var bayer := ArtMission.BAYER
	var pc := PLANET_POS + Vector2(PLANET_D, PLANET_D) / 2.0
	for y in 180:
		for x in 320:
			var c := b.img.get_pixel(x, y)
			var th: float = (bayer[y % 4][x % 4] + 0.5) / 16.0
			# violet cloud drifting across the upper left, behind the logo
			var v := Pal.noise(x * 0.6, y * 1.1, 3.0) * 0.5 + 0.5 - Vector2(x - 90, (y - 50) * 1.8).length() / 190.0
			if v > th * 0.6 + 0.05:
				c = c.lerp(Pal.PURPLE.lerp(Pal.VOID, 0.25), 0.5 if v > th * 0.6 + 0.28 else 0.28)
			# teal glow around the planet
			var g := 1.0 - Vector2(x, y).distance_to(pc) / 110.0 + Pal.noise(x * 1.3, y * 1.3, 8.0) * 0.12
			if g > th:
				c = c.lerp(Pal.TEAL.lerp(Pal.SYNC, 0.15), 0.42 if g > th + 0.3 else 0.24)
			# vignette
			var e := Vector2((x - 160.0) / 160.0, (y - 90.0) / 90.0).length()
			if e - 0.85 > th * 0.5:
				c = c.lerp(Pal.INK, 0.45 if e > 1.15 else 0.25)
			b.img.set_pixel(x, y, c)
	_backdrop_tex = ImageTexture.create_from_image(b.img)
	return _backdrop_tex


static func prebuild() -> void:
	## Builds every planet and cloud frame off the main thread (each costs
	## tens of milliseconds, which would stutter the title if done on demand).
	## The task is always waited on (finish_build), or Godot crashes on exit.
	if _task >= 0:
		return
	if not _planet_imgs.has(0):
		_store(_planet_imgs, 0, planet_image(0))
	if not _cloud_imgs.has(0):
		_store(_cloud_imgs, 0, cloud_image(0))
	_abort = false
	_task = WorkerThreadPool.add_task(func() -> void:
		for f in range(1, maxi(ArtMission.PLANET_FRAMES, CLOUD_FRAMES)):
			if _abort:
				return
			if f < ArtMission.PLANET_FRAMES and not _has(_planet_imgs, f):
				_store(_planet_imgs, f, planet_image(f))
			if f < CLOUD_FRAMES and not _has(_cloud_imgs, f):
				_store(_cloud_imgs, f, cloud_image(f)))


static func finish_build(stop: bool) -> void:
	## Collects the worker task: when it is done, or (stop) by asking it to
	## quit after the frame in hand. Unbuilt frames resume on the next title.
	if _task < 0 or (not stop and not WorkerThreadPool.is_task_completed(_task)):
		return
	_abort = stop
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_abort = false


static func _has(d: Dictionary, f: int) -> bool:
	_lock.lock()
	var r := d.has(f)
	_lock.unlock()
	return r


static func _store(d: Dictionary, f: int, img: Image) -> void:
	_lock.lock()
	d[f] = img
	_lock.unlock()


static func _frame(texs: Dictionary, imgs: Dictionary, f: int) -> Texture2D:
	if texs.has(f):
		return texs[f]
	_lock.lock()
	var img: Image = imgs.get(f)
	_lock.unlock()
	if img == null:
		return null
	texs[f] = ImageTexture.create_from_image(img)
	return texs[f]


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


static func panel() -> Texture2D:
	## The title menu's panel: dark glass with a cyan rim and bright corners.
	if _panel_tex:
		return _panel_tex
	var img := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	var rim := Pal.SYNC.lerp(Pal.TEAL, 0.35)
	for y in 16:
		for x in 16:
			var e := mini(mini(x, y), mini(15 - x, 15 - y))
			var corner := (x < 4 or x > 11) and (y < 4 or y > 11)
			var c := Color(Pal.NAVY.lerp(Pal.INK, 0.55), 0.86)
			if e == 0:
				c = Pal.INK
			elif e == 1:
				c = Pal.SYNC.lerp(Color.WHITE, 0.35) if corner else rim
			elif e == 2:
				c = Color(Pal.TEAL.lerp(Pal.INK, 0.4), 0.95)
			if (x == 0 or x == 15) and (y == 0 or y == 15):
				c = Color(0, 0, 0, 0)
			img.set_pixel(x, y, c)
	_panel_tex = ImageTexture.create_from_image(img)
	return _panel_tex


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


func _process(delta: float) -> void:
	t += delta
	finish_build(false)
	# frames still being built on the worker keep the previous one showing
	var pt := _frame(_planet_frames, _planet_imgs, int(t * 3.0) % ArtMission.PLANET_FRAMES)
	if pt:
		planet.texture = pt
	var ct := _frame(_cloud_frames, _cloud_imgs, int(t * 2.0) % CLOUD_FRAMES)
	if ct:
		clouds.texture = ct
	if sel_bar:
		var to := menu._slot(menu.index) + Vector2(-3, 0)
		sel_bar.position = sel_bar.position.lerp(to, minf(1.0, delta * 18.0)).round()
		sel_bar.modulate.a = 0.75 + 0.25 * sin(t * 5.0)
	# a shine sweeps across the logo every few seconds
	if landed:
		if t - shine_t > 4.5:
			shine_t = t
		for i in letters.size():
			var k := clampf(1.0 - absf((t - shine_t) * 14.0 - i) / 1.5, 0.0, 1.0)
			(letters[i] as TextureRect).modulate = Color(1.0 + k * 0.7, 1.0 + k * 0.7, 1.0 + k * 0.5)
	back.queue_redraw()
	front.queue_redraw()


func _exit_tree() -> void:
	finish_build(true)


func _ring_pt(c: Vector2, a: float, r: float) -> Vector2:
	var p := Vector2(cos(a), sin(a) * 0.36) * r
	return c + p.rotated(RING_TILT)


func _draw_ring(cv: Node2D, front_half: bool) -> void:
	## The shield: eight plates orbiting, locking in, pulsing. The half of the
	## ring behind the planet is drawn before it, the near half after.
	var c := PLANET_POS + Vector2(PLANET_D, PLANET_D) / 2.0
	var lock := clampf((t - 1.2) / 1.2, 0.0, 1.0)
	var r := lerpf(110.0, 66.0, ease(lock, 0.4))
	for k in 8:
		var a := k * TAU / 8.0 + t * 0.35
		for s in 13:
			var aa := a - 0.24 + s * 0.04
			if (sin(aa) > 0.0) != front_half:
				continue
			var p := _ring_pt(c, aa, r).round()
			if front_half:
				cv.draw_rect(Rect2(p - Vector2(1, 1), Vector2(4, 3)), Color(Pal.SYNC, 0.18))
				cv.draw_rect(Rect2(p, Vector2(2, 1)), Pal.SYNC.lerp(Color.WHITE, 0.5 if s % 6 == 3 else 0.0))
				cv.draw_rect(Rect2(p + Vector2(0, 1), Vector2(2, 1)), Color(Pal.SYNC, 0.7))
			else:
				cv.draw_rect(Rect2(p, Vector2(1, 1)), Color(Pal.SYNC, 0.45))
	if lock >= 1.0 and fmod(t, 3.0) < 0.6:
		var rr := r + fmod(t, 3.0) * 50.0
		for s in 64:
			var aa := s * TAU / 64.0
			if (sin(aa) > 0.0) == front_half:
				cv.draw_rect(Rect2(_ring_pt(c, aa, rr).round(), Vector2.ONE), Color(Pal.SYNC, 0.6 - fmod(t, 3.0)))


func _draw_back() -> void:
	# drifting star layers: far dust slow, near stars faster and twinkling
	for i in 34:
		var p := Vector2(fposmod(Pal.hash2(i, 7) * 340 - t * 2.0, 340) - 10, Pal.hash2(i, 9) * 180).round()
		back.draw_rect(Rect2(p, Vector2.ONE), Color(Pal.SKY, 0.5))
	for i in 16:
		var p := Vector2(fposmod(Pal.hash2(i, 17) * 340 - t * 6.0, 340) - 10, Pal.hash2(i, 19) * 180).round()
		var a := 0.5 + 0.5 * sin(t * (1.0 + Pal.hash2(i, 3) * 3.0) + i)
		back.draw_rect(Rect2(p, Vector2.ONE), Color(Pal.WHITE, 0.4 + a * 0.6))
		if a > 0.85 and i % 3 == 0:
			for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				back.draw_rect(Rect2(p + d, Vector2.ONE), Color(Pal.SYNC, 0.5))
	# atmosphere: stepped glow around the planet, brightest on the lit side
	var c := PLANET_POS + Vector2(PLANET_D, PLANET_D) / 2.0
	var pulse := 0.5 + 0.5 * sin(t * 1.3)
	for k in range(4, 0, -1):
		back.draw_circle(c + Vector2(-1, -1) * (4 - k) * 0.5, PLANET_D / 2.0 + k * 2.0, Color(Pal.SYNC, 0.05 + pulse * 0.02))
	back.draw_arc(c, PLANET_D / 2.0 + 1.0, PI * 0.95, PI * 1.6, 40, Color(Pal.SYNC.lerp(Color.WHITE, 0.4), 0.7), 1.0)
	_draw_ring(back, false)
	# shooting star every few seconds
	var st := fmod(t, 5.0)
	if st < 0.7:
		var n := int(t / 5.0)
		var s0 := Vector2(60 + Pal.hash2(n, 41) * 200, 4 + Pal.hash2(n, 42) * 40)
		var head := s0 + Vector2(-1.0, 0.45) * st * 160.0
		for k in 14:
			var q := head - Vector2(-1.0, 0.45) * k * 1.5
			back.draw_rect(Rect2(q.round(), Vector2.ONE), Color(Pal.WHITE.lerp(Pal.SYNC, k / 14.0), (1.0 - k / 14.0) * (1.0 - st / 0.7)))


func _draw_front() -> void:
	_draw_ring(front, true)
	# subtitle ornaments: gold rules ending in diamonds
	var a := sub.modulate.a
	if a > 0.0:
		var y := sub.position.y + 5.0
		var gold := Color(Pal.HONEY.lerp(Pal.LEMON, 0.3), a)
		var l := sub.position.x - 4.0
		var r := sub.position.x + Art.text_width(sub.text) + 3.0
		front.draw_rect(Rect2(LOGO_X + 4, y, l - LOGO_X - 6, 1), gold)
		front.draw_rect(Rect2(r + 2, y, LOGO_X + 168 - r - 6, 1), gold)
		for px in [LOGO_X + 3, l - 2, r + 2, LOGO_X + 167]:
			front.draw_rect(Rect2(px - 1, y, 3, 1), gold)
			front.draw_rect(Rect2(px, y - 1, 1, 3), gold)


func _style_menu() -> void:
	## Swap in the title panel and put a glowing bar behind the chosen row.
	menu.texture = panel()
	var bar := PixBuf.new(menu.col_w + 2, menu.row_h)
	for x in bar.w:
		var k := 1.0 - float(x) / bar.w
		bar.rect(x, 0, 1, bar.h, Color(Pal.SYNC, 0.18 + 0.5 * k))
	bar.rect(0, 0, 1, bar.h, Pal.SYNC.lerp(Color.WHITE, 0.4))
	bar.rect(1, 0, 1, bar.h, Color(Pal.SYNC, 0.7))
	sel_bar = TextureRect.new()
	sel_bar.texture = bar.tex()
	sel_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sel_bar.position = menu._slot(menu.index) + Vector2(-3, 0)
	menu.add_child(sel_bar)
	menu.move_child(sel_bar, 0)
	# an ink shadow under every row: the dim grey of a disabled row (Continue
	# or Load Game with no saves) is about as bright as the cyan bar, so
	# without it the highlighted row read as empty
	for l in menu.labels:
		(l as Label).add_theme_color_override("font_shadow_color", Pal.INK)
		(l as Label).add_theme_constant_override("shadow_offset_x", 1)
		(l as Label).add_theme_constant_override("shadow_offset_y", 1)


func run() -> String:
	# The whole word fades in over a low hum, then a shine sweeps across it.
	Sfx.play("hum", 1.0, -4.0)
	var fade := create_tween()
	for l in letters:
		fade.parallel().tween_property(l, "modulate:a", 1.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await fade.finished
	landed = true
	shine_t = t - 0.2
	await get_tree().create_timer(0.3).timeout
	create_tween().tween_property(sub, "modulate:a", 1.0, 0.6)
	var opts := []
	var has := Game.has_save()
	opts.append({"text": "Continue", "enabled": has})
	opts.append("New Game")
	opts.append({"text": "Load Game", "enabled": Game.has_any_save()})
	opts.append("Free Missions")
	opts.append("Achievements")
	opts.append("Starbox")
	opts.append("Options")
	if CrashGuard.can_quit():
		opts.append("Quit")
	menu = Menu.make(self, opts, Vector2(22, 186), Vector2(84, opts.size() * 10 + 7))
	menu.cancellable = false
	menu.index = 0 if has else 1
	menu.set_entries(opts)
	var mt := create_tween()
	mt.tween_property(menu, "position:y", 70.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_style_menu()
	await mt.finished
	while true:
		var r := await menu.ask()
		match r:
			0:
				return "continue"
			1:
				return "new"
			2:
				return "load"
			3:
				return "arcade"
			4:
				return "achievements"
			5:
				await _starbox()
			6:
				await _options()
			7:
				get_tree().quit()
	return "new"


func _starbox() -> void:
	## The Starbox from the title: the console games outside the story.
	var c := ConsoleScreen.new()
	add_child(c)
	await c.run()
	c.queue_free()


func _options() -> void:
	## Options open over the title; the menu waits underneath.
	var o := OptionsScreen.new()
	add_child(o)
	await o.run()
	o.queue_free()
