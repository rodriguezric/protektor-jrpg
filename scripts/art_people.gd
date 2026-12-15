class_name ArtPeople
## One renderer for every humanoid (Greywater's chibi rig). Recruits, parents and
## officers are just data: colours + a hair style + clothes + accessories.
## dir: 0 = down, 1 = up, 2 = side: a three-quarter view turned to the right
## (flipped for left). frame: 0..3 walk cycle, 4 = standing, breathing in
## (head, body and arms rise a pixel, feet stay planted).
## mood changes only the face: "", smile, sad, hollow, closed, shock, cry, angry.
## pose: walk (default), sit (legs tucked behind a seat), lie (flat, for pods),
## reach_l / reach_r (front/back views: one arm out to the side, holding hands).
## Action poses (side view, from the Sword Stories battle rig): ready, windup,
## strike, follow, with the item in spec.held ("paddle:red" / "paddle:blue")
## in the near hand at the pose's angle, the way a sword is held there.
## spec.scarf: the protagonist's red scarf (spec.scarfc to recolour it).
## spec.bracelet: the protagonist's blue ribbon bracelet, on one wrist
## (spec.braceletc to recolour it).

const W := 32
const H := 32
const HEAD_K := 1.28
## Hair cut close enough to show the head's shape from every side.
const SHORT_STYLES := ["short", "spiky", "messy", "slick", "bun"]
## Side-view action poses, as in the Sword Stories rig (_params): offsets from
## the feet centre, +x forward. lean tips the upper body forward, crouch
## lowers it, legs is the stance, near/far are the hands and wpn the held
## item's angle (radians, 0 = forward, negative = up). strike's hand is a
## little higher than a sword cut so a paddle meets a ball over a table, and
## follow ends a touch higher so the paddle stays inside the 32 px sprite.
const ACTION := {
	"ready": {"lean": 1.0, "crouch": 1.0, "legs": "stride", "near": Vector2(4.0, -5.5), "far": Vector2(5.0, -5.0), "wpn": -0.35},
	"windup": {"lean": -1.0, "crouch": 0.0, "legs": "stride", "near": Vector2(-5.5, -10.0), "far": Vector2(3.0, -6.0), "wpn": -2.5},
	"strike": {"lean": 2.0, "crouch": 1.0, "legs": "lunge", "near": Vector2(8.0, -8.5), "far": Vector2(-1.0, -5.5), "wpn": -0.25},
	"follow": {"lean": 2.0, "crouch": 1.0, "legs": "lunge", "near": Vector2(6.0, -4.0), "far": Vector2(-1.5, -6.0), "wpn": 0.7},
}
## Juno and Tomas's parade ribbon (the bracelet): brighter than Pal.BLUE.
const RIBBON := Color("4f86d9")
const PADDLE := {"red": Pal.RED, "blue": Pal.BLUE}


static func render(s: Dictionary, dir: int, frame: int, mood: String = "", pose: String = "walk") -> PixBuf:
	var b := PixBuf.new(W, H)
	var cx := 16.0
	var by := 30.0
	var skin: Color = s.get("skin", Pal.SKIN)
	var hair: Color = s.get("hair", Pal.BARK)
	var top: Color = s.get("top", Pal.BLUE)
	var bottom: Color = s.get("bottom", Pal.SLATE)
	var shoes: Color = s.get("shoes", Pal.BARK)
	var style: String = s.get("style", "short")
	var jacket: Variant = s.get("jacket", null)
	var side := dir == 2
	var back := dir == 1
	var sit := pose == "sit"
	var act: Dictionary = ACTION.get(pose, {}) if side else {}
	var lean: float = act.get("lean", 0.0)

	var lstep := 0.0
	var rstep := 0.0
	var bob := 0.0
	var swing := 0.0
	if frame == 4:
		bob = -1.0
	elif not sit:
		if frame == 1:
			lstep = -1.0
			bob = -1.0
			swing = 1.0
		elif frame == 3:
			rstep = -1.0
			bob = -1.0
			swing = -1.0
	if sit:
		by = 29.0
	bob += act.get("crouch", 0.0)
	var hx := cx + lean
	var hy := by - 14.0 + bob
	var head := [hx, hy, 6.4, 5.8]

	# --- behind the body -------------------------------------------------
	b.scale_about(Vector2(hx, hy), HEAD_K)
	if style == "long":
		b.ball(hx - (1.0 if side else 0.0), hy + 3.5, 6.4, 6.0, Pal.shade(hair))
	if style == "curly":
		for i in 5:
			var a := PI * 0.1 + i * PI * 0.8 / 4.0
			b.circ(hx + cos(a) * 6.4 - (1.0 if side else 0.0), hy + sin(a) * 3.5 + 1.5, 2.4, Pal.shade(hair))
	if style == "ponytail" and not back:
		var tx := hx - 6.5 if side else hx + 6.6
		b.ball(tx, hy + 2.0, 2.6, 4.2, Pal.shade(hair))
		b.ball(tx + (-1.0 if side else 0.8), hy + 5.5, 1.8, 2.4, Pal.shade(hair))
	b.scale_about(Vector2.ZERO, 1.0)
	if s.get("hood", false) and back:
		b.ball(cx, by - 9.0 + bob, 4.6, 2.4, s.get("hoodc", top))
	if side and not act.is_empty():
		# action pose: the far arm where the pose puts it
		var fh: Vector2 = Vector2(cx, by) + act.far + Vector2(lean * 0.5, bob)
		b.cap(cx + lean * 0.6 + 2.8, by - 7 + bob, fh.x, fh.y, 1.2, Pal.shade(jacket if jacket != null else top))
		b.circ(fh.x, fh.y + 0.4, 1.2, Pal.shade(s.get("skin", Pal.SKIN)))
	elif side and not sit:
		# far arm, half hidden behind the body, swinging against the near one
		b.cap(cx + 2.8, by - 7 + bob, cx + 3.4 - swing, by - 4.5 + bob, 1.2, Pal.shade(jacket if jacket != null else top))
		b.circ(cx + 3.4 - swing, by - 3.8 + bob, 1.2, Pal.shade(s.get("skin", Pal.SKIN)))

	# --- legs --------------------------------------------------------------
	if sit:
		b.rect(cx - 3, by - 3, 2, 2, bottom)
		b.rect(cx + 1, by - 3, 2, 2, bottom)
	elif not act.is_empty():
		# a fighting stance: feet apart along the facing, the front leg
		# forward (wider in a lunge), hips over them
		var spread: float = 5.0 if act.legs == "lunge" else 3.5
		var shift: float = 1.0 if act.legs == "lunge" else 0.0
		var hip := Vector2(cx + lean * 0.4, by - 3.2)
		var front := Vector2(cx + shift + spread, by - 0.6)
		var rear := Vector2(cx + shift - spread, by - 0.6)
		b.cap(hip.x + 0.5, hip.y, rear.x, rear.y, 1.0, Pal.shade(bottom))
		b.rect(rear.x - 1.5, by - 1, 3, 1, Pal.shade(shoes))
		b.cap(hip.x - 0.5, hip.y, front.x, front.y, 1.0, bottom)
		b.rect(front.x - 1.0, by - 1, 3, 1, shoes)
	elif side:
		# both legs show; the stride reaches toward the walking direction and
		# the lifted foot rises a pixel, so the step reads with depth
		var la := 1.0 if frame == 1 else (-1.0 if frame == 3 else 0.0)
		b.rect(cx + 0.5 - la, by - 3, 2, 3 + rstep, Pal.shade(bottom))
		b.rect(cx + 0.5 - la, by - 1 + rstep, 3, 1, Pal.shade(shoes))
		b.rect(cx - 2.5 + la, by - 3, 2, 3 + lstep, bottom)
		b.rect(cx - 2.5 + la, by - 1 + lstep, 3, 1, shoes)
	else:
		b.rect(cx - 3, by - 3, 2, 3 + lstep, bottom)
		b.rect(cx - 3, by - 1 + lstep, 2, 1, shoes)
		b.rect(cx + 1, by - 3, 2, 3 + rstep, bottom)
		b.rect(cx + 1, by - 1 + rstep, 2, 1, shoes)

	# --- body --------------------------------------------------------------
	var tx := cx + lean * 0.6
	var ty := by - 5.0 + bob
	if jacket != null:
		b.ball(tx, ty, 4.0, 3.2, jacket)
		if not back:
			if side:
				b.rect(tx, ty - 3, 2, 5, top)
				b.pset(int(tx) - 1, int(ty) - 2, Pal.shade(jacket))
			else:
				b.rect(tx - 1, ty - 3, 2, 5, top)
				b.pset(int(tx) - 2, int(ty) - 2, Pal.shade(jacket))
				b.pset(int(tx) + 1, int(ty) - 2, Pal.shade(jacket))
	else:
		b.ball(tx, ty, 4.0, 3.2, top)
	if s.get("floral", false):
		for p in [Vector2(-2, -1), Vector2(2, 0), Vector2(0, 1), Vector2(-1, 2)]:
			b.pset(int(tx + p.x), int(ty + p.y), Pal.PINK)
	if s.get("skirt", false):
		b.poly([Vector2(tx - 3.5, ty + 0.5), Vector2(tx + 3.5, ty + 0.5), Vector2(tx + 5, by - 1.5), Vector2(tx - 5, by - 1.5)], bottom)
		b.rect(tx - 4.5, by - 2.5, 9.5, 1, Pal.shade(bottom))
	else:
		b.rect(tx - 3.5, ty + 1, 7, 1.5, Pal.shade(bottom))
	if s.get("belt", false):
		b.rect(tx - 3.5, ty + 0.5, 7, 1, Pal.INK2)
		b.pset(int(tx), int(ty + 0.5), Pal.LEMON)
	if s.get("sash", false) and not back:
		b.line(int(tx) - 3, int(ty) - 2, int(tx) + 2, int(ty) + 1, Pal.RED)
		b.line(int(tx) - 2, int(ty) - 2, int(tx) + 3, int(ty) + 1, Pal.RED)
	if s.get("epaulettes", false):
		b.rect(tx - 4.5, ty - 3, 2, 1.2, Pal.LEMON)
		b.rect(tx + 2.5, ty - 3, 2, 1.2, Pal.LEMON)
	if s.get("apron", false) and not back:
		b.rect(tx - 2 + (0.5 if side else 0.0), ty - 1, 4, 4.5, Pal.WHITE)
	if s.get("badge", false) and not back:
		b.pset(int(tx) - (1 if side else 2), int(ty) - 1, Pal.SYNC)
	if s.get("hood", false) and not back:
		b.rect(tx - 3.5, ty - 3.2, 7, 1.4, s.get("hoodc", top))

	# --- arms (front view) ---------------------------------------------------
	var sleeve: Color = jacket if jacket != null else top
	if not side:
		if sit:
			b.cap(cx - 3.8, by - 7, cx - 3.0, by - 4.0, 1.2, sleeve)
			b.cap(cx + 3.8, by - 7, cx + 3.0, by - 4.0, 1.2, sleeve)
			b.circ(cx - 2.6, by - 3.6, 1.2, skin)
			b.circ(cx + 2.6, by - 3.6, 1.2, skin)
		else:
			# reach_l / reach_r: that arm held out to the side, low, to take
			# the hand of someone standing a tile away
			var lx := cx - (8.0 if pose == "reach_l" else 4.8)
			var rx := cx + (8.0 if pose == "reach_r" else 4.8)
			var ly := by - 4.5 + bob + (0.5 if pose == "reach_l" else swing)
			var ry := by - 4.5 + bob - (-0.5 if pose == "reach_r" else swing)
			b.cap(cx - 3.8, by - 7 + bob, lx, ly, 1.2, sleeve)
			b.cap(cx + 3.8, by - 7 + bob, rx, ry, 1.2, sleeve)
			b.circ(lx, ly + 0.7, 1.2, skin)
			b.circ(rx, ry + 0.7, 1.2, skin)
			# your left wrist: screen right facing you, screen left from behind
			if back:
				_bracelet(b, s, lx, ly - 0.3)
			else:
				_bracelet(b, s, rx, ry - 0.3)

	if s.get("scarf", false) and pose != "lie":
		_scarf(b, s, frame, tx, ty, side, back)

	# --- head --------------------------------------------------------------
	b.scale_about(Vector2(hx, hy), HEAD_K)
	b.ball(hx, hy, 6.4, 5.8, skin)
	_hair(b, s, style, hair, dir, hx, hy, head)
	if not back:
		_face(b, s, dir, mood, hx, hy, skin, head)
		if side:
			# the near ear, where the hair stops at the back of the head
			b.ball(hx - 5.4, hy + 1.2, 1.3, 1.6, skin)
			b.rect(hx - 5.6, hy + 0.9, 0.8, 1.0, Pal.shade(skin))
	b.scale_about(Vector2(hx, hy), HEAD_K)
	_hair_front(b, s, style, hair, dir, hx, hy, head)
	if style != "curly" and style != "bald":
		_soften_hair(b, hair)
		# one small sheen on the crown instead of a broad highlight slab
		var sheen := hair.lerp(Pal.hi(hair), 0.6)
		var so := -0.6 if side else 0.0
		b.rect(hx - 3.6 + so, hy - 5.8, 3.0, 0.9, sheen)
		b.rect(hx - 5.0 + so, hy - 4.9, 1.2, 0.9, sheen)
	b.scale_about(Vector2.ZERO, 1.0)

	if side and not act.is_empty():
		# action pose: the near arm out to the pose's hand, holding the item
		var ns := Vector2(tx - 3.2 + (2.0 if act.near.x > 2.0 else 0.0), ty - 2.0)
		var nh: Vector2 = Vector2(cx, by) + act.near + Vector2(lean * 0.5, bob)
		b.cap(ns.x, ns.y, nh.x, nh.y, 1.2, sleeve)
		var wrist: Vector2 = nh + (ns - nh).normalized() * 1.4
		_bracelet(b, s, wrist.x, wrist.y)
		_held(b, s, nh, act.wpn)
		b.circ(nh.x, nh.y + 0.4, 1.2, skin)
	elif side:
		# near arm, in front of the body
		var hand_y := by - 4.5 + bob
		var hand_x := cx - 3.6 + swing
		if sit:
			hand_y = by - 4.0
			hand_x = cx - 1.5
		b.cap(cx - 3.2, by - 7 + bob, hand_x, hand_y, 1.2, sleeve)
		b.circ(hand_x, hand_y + 0.7, 1.2, skin)
		if not sit:
			_bracelet(b, s, hand_x, hand_y - 0.3)
		if sit:
			b.circ(cx + 2.6, by - 3.6, 1.2, Pal.shade(skin))

	if s.get("boxbot", false) and pose != "lie":
		# a kid's cardboard Protektor: a box chest with a marker face, and a
		# pipe-cleaner antenna
		var card := Pal.WOOD.lerp(Pal.PEACH, 0.45)
		b.rect(cx - 4.5, by - 9.5 + bob, 9, 6.5, card)
		b.rect(cx - 4.5, by - 9.5 + bob, 9, 1, Pal.hi(card))
		if not back:
			b.pset(cx - 2, by - 7.5 + bob, Pal.INK2)
			b.pset(cx + 1, by - 7.5 + bob, Pal.INK2)
			b.rect(cx - 2, by - 5.5 + bob, 4, 1, Pal.RED)
		b.line(int(hx), int(hy - 8 + bob), int(hx + 1), int(hy - 12 + bob), Pal.STEEL)
		b.circ(hx + 1, hy - 12.5 + bob, 1.2, Pal.RED)

	b.outline()
	if pose == "lie":
		b.img.rotate_90(COUNTERCLOCKWISE)
	return b


## How far the scarf's tails lift (-) or dip (+) on each walk frame.
const SCARF_FLAP := [0.0, -1.0, 0.0, 1.0, -0.5]


static func _scarf(b: PixBuf, s: Dictionary, frame: int, tx: float, ty: float, side: bool, back: bool) -> void:
	## The scarf your mother gave you the night before the parade: a thick
	## wrap at the collar, below the big chibi head, with its tails down your
	## chest (front), down your back (back) or streaming out behind you and
	## flapping with the stride (side). Nobody else wears one.
	var c: Color = s.get("scarfc", Pal.RED)
	var d := Pal.shade(c)
	var f: float = SCARF_FLAP[clampi(frame, 0, SCARF_FLAP.size() - 1)]
	if side:
		b.cap(tx - 2.5, ty - 2.6, tx - 8.0, ty - 1.5 + f, 1.0, d)
		b.cap(tx - 2.5, ty - 2.2, tx - 6.5, ty + 0.5 - f * 0.5, 0.9, c)
		b.ball(tx + 0.3, ty - 2.6, 4.6, 2.0, c)
		b.rect(tx - 3.5, ty - 2.0, 7.5, 0.8, d)
	elif back:
		b.ball(tx, ty - 2.6, 5.0, 2.0, c)
		b.rect(tx - 2.2 + f * 0.4, ty - 1.8, 2.0, 6.0, d)
		b.rect(tx + 0.4 + f * 0.4, ty - 1.8, 2.0, 4.8, c)
	else:
		b.ball(tx, ty - 2.6, 5.0, 2.0, c)
		b.rect(tx - 4.5, ty - 1.4, 9.0, 0.8, d)
		b.rect(tx + 0.8, ty - 1.8, 2.4, 5.6, c)
		b.rect(tx + 2.4, ty - 1.2, 0.8, 5.0, d)
		b.rect(tx + 0.8, ty + 3.6, 2.4, 0.8, Pal.hi(c))


static func _bracelet(b: PixBuf, s: Dictionary, x: float, y: float) -> void:
	## The bracelet Juno braided from blue parade ribbon (Tomas held the
	## string): a band round the wrist, just above the hand, a pixel wider
	## than the arm on each side so it breaks the sleeve's outline, lit on
	## top with one bright knot. A clear ribbon blue, brighter than the
	## palette's muted BLUE so it reads on every sleeve and under the
	## evening tint, and well away from the cyan SYNC badge. Nobody else
	## wears one.
	if not s.get("bracelet", false):
		return
	var c: Color = s.get("braceletc", RIBBON)
	var x0 := int(round(x)) - 2
	var y0 := int(round(y)) - 2
	b.rect(x0, y0, 4, 1, c)
	b.rect(x0, y0 + 1, 4, 1, c.lerp(Pal.INK, 0.3))
	b.pset(x0 + 2, y0, c.lerp(Color.WHITE, 0.55))


static func _held(b: PixBuf, s: Dictionary, hand: Vector2, angle: float) -> void:
	## The item in the near hand of an action pose, drawn out from the hand
	## along angle like a sword's blade (Sword Stories _weapon).
	var held: String = s.get("held", "")
	if not held.begins_with("paddle"):
		return
	var rubber: Color = PADDLE.get(held.get_slice(":", 1), Pal.RED)
	var d := Vector2(cos(angle), sin(angle))
	var n := Vector2(-d.y, d.x)
	# the wooden handle through the fist, then the round blade
	var grip := hand - d * 1.2
	var neck := hand + d * 2.0
	b.cap(grip.x, grip.y, neck.x, neck.y, 0.7, Pal.WOOD)
	var head := hand + d * 4.0
	b.circ(head.x, head.y, 2.3, Pal.shade(rubber))
	b.circ(head.x - n.x * 0.3, head.y - n.y * 0.3, 1.7, rubber)
	b.pset(int(head.x - n.x * 1.0 - d.x * 0.5), int(head.y - n.y * 1.0 - d.y * 0.5), Pal.hi(rubber))


static func _hair(b: PixBuf, s: Dictionary, style: String, hair: Color, dir: int, hx: float, hy: float, head: Array) -> void:
	if style == "bald":
		return
	var side := dir == 2
	if dir == 1:
		b.ball(hx, hy - 0.5, 6.7, 6.0, hair, head[0], head[1], head[2], head[3])
	elif style in SHORT_STYLES:
		# short cuts follow the head's own outline all the way down the back and
		# sides; the face is cut out of it afterwards, so the silhouette stays round
		b.ball(hx, hy, 6.4, 5.8, hair, head[0], head[1], head[2], head[3])
		b.ball(hx - (0.2 if side else 0.0), hy - 0.9, 6.6, 5.4, hair, head[0], head[1], head[2], head[3])
	elif side:
		# crown plus the back of the head wrapping round the far-left side, kept
		# inside the head's curve so nothing juts out at the back
		b.ball(hx - 0.2, hy - 1.2, 6.6, 5.2, hair, head[0], head[1], head[2], head[3])
		b.ball(hx - 4.4, hy - 0.6, 2.0, 3.2, hair, head[0], head[1], head[2], head[3])
	else:
		b.ball(hx, hy - 1.4, 6.8, 5.0, hair, head[0], head[1], head[2], head[3])
	match style:
		"bun":
			b.ball(hx - (2.0 if side else 0.0), hy - 6.5, 2.8, 2.4, hair)
		"spiky":
			if side:
				# in profile the spikes ride the crown from the forehead to the
				# back of the head, each base on the skull's curve and each tip
				# swept back (away from the face, which looks +x)
				for sp in [[2.6, -4.6, 1.0, -8.6], [-1.2, -5.0, -3.4, -9.0], [-4.4, -3.2, -7.2, -6.4]]:
					var sx: float = hx + sp[0]
					b.tri(sx - 2.4, hy + sp[1] + 0.8, sx + 2.4, hy + sp[1] + 0.8, hx + sp[2], hy + sp[3], hair)
			else:
				for i in 3:
					var sx := hx - 4.0 + i * 4.0
					b.tri(sx - 2.5, hy - 4, sx + 2.5, hy - 4, sx - 1.0, hy - 8.5, hair)
		"hiro":
			# Shock of white hair that never sits flat.
			var pts := [[-6.5, -1.0, -9.5, -3.5], [-4.5, -4.0, -6.5, -8.5], [-0.5, -5.0, -1.0, -9.5], [3.5, -4.5, 5.0, -8.5], [6.0, -1.5, 9.0, -3.0]]
			for p in pts:
				var bx: float = hx + p[0] - (1.0 if side else 0.0)
				var by_: float = hy + p[1]
				b.tri(bx - 2.2, by_ + 1.5, bx + 2.2, by_ + 1.5, hx + p[2] - (1.0 if side else 0.0), hy + p[3], hair)
			if dir == 1:
				b.tri(hx - 4, hy + 3, hx + 4, hy + 3, hx, hy + 7, hair)
		"twin":
			if not side:
				b.ball(hx - 7.2, hy + 2.5, 2.4, 3.2, hair)
				b.ball(hx + 7.2, hy + 2.5, 2.4, 3.2, hair)
			else:
				b.ball(hx - 7.4, hy + 2.5, 2.4, 3.2, hair)
				b.ball(hx + 6.8, hy + 2.5, 1.8, 3.0, Pal.shade(hair))
		"long":
			if dir == 0:
				b.rect(hx - 6.5, hy - 1, 2, 7, hair)
				b.rect(hx + 4.5, hy - 1, 2, 7, hair)
			elif side:
				b.rect(hx - 7.0, hy - 1, 3, 7, hair)
				b.rect(hx + 5.5, hy - 1, 1.5, 6, hair)
			elif dir == 1:
				b.ball(hx, hy + 3, 6.5, 6, hair)
		"ponytail":
			b.ball(hx + (-3.0 if side else 0.0), hy - 5.2, 3.0, 2.0, hair)
			if dir == 1:
				b.ball(hx, hy + 2.0, 2.6, 4.6, hair)
				b.rect(hx - 1.5, hy - 3.0, 3, 2, Pal.shade(hair))
			elif dir == 0:
				b.rect(hx - 6.6, hy - 1, 1.8, 5, hair)
				b.rect(hx + 4.8, hy - 1, 1.8, 5, hair)
			else:
				b.rect(hx - 6.8, hy - 1, 2.2, 5, hair)
				b.rect(hx + 5.6, hy - 1, 1.4, 4, hair)
		"curly":
			for i in 6:
				var a := PI + 0.1 + i * (PI - 0.2) / 5.0
				var px := hx + cos(a) * 6.4 - (0.8 if side else 0.0)
				var py := hy - 1.2 + sin(a) * 5.0
				b.circ(px, py, 2.3, hair)
				b.pset(int(px) - 1, int(py) - 1, Pal.hi(hair))
			if dir == 1:
				for i in 4:
					b.circ(hx - 4.5 + i * 3.0, hy + 3.0, 2.0, Pal.shade(hair))
		"slick":
			b.ball(hx - (1.0 if side else 0.0), hy - 2.6, 6.6, 4.4, hair, head[0], head[1], head[2], head[3])
			for k in 3:
				b.rect(hx - 4 + k * 3 - (1.0 if side else 0.0), hy - 6, 1, 3, Pal.shade(hair))
		"messy":
			b.tri(hx - 4, hy - 5, hx - 1, hy - 5, hx - 3.5, hy - 8, hair)
			b.tri(hx + 0, hy - 5.5, hx + 3, hy - 5.5, hx + 2.5, hy - 8.5, hair)


static func _soften_hair(b: PixBuf, hair: Color) -> void:
	## Hair keeps its base colour with only a gentle shade: the dome lighting's
	## bright band read as a pale slab against the forehead. Tails and buns
	## drawn in the darker tone get the same treatment.
	var dark := Pal.shade(hair)
	var swap := [[Pal.hi(hair), hair], [Pal.deep(hair), dark], [Pal.hi(dark), dark], [Pal.deep(dark), Pal.shade(dark)]]
	var same := func(a: Color, c: Color) -> bool:
		return a.a > 0.5 and absf(a.r - c.r) < 0.01 and absf(a.g - c.g) < 0.01 and absf(a.b - c.b) < 0.01
	for y in b.h:
		for x in b.w:
			var c := b.img.get_pixel(x, y)
			for sw in swap:
				if same.call(c, sw[0]):
					b.pset(x, y, sw[1])
					break


static func _flatten_face(b: PixBuf, skin: Color, ey: int) -> void:
	## Faces stay the bright skin colour: no shading at all above the eye line,
	## and below it only a soft shade along the jaw (never the deep band).
	var tones := [skin, Pal.shade(skin), Pal.deep(skin), Pal.hi(skin)]
	var is_skin := func(c: Color) -> bool:
		if c.a < 0.5:
			return false
		for t: Color in tones:
			if absf(c.r - t.r) < 0.01 and absf(c.g - t.g) < 0.01 and absf(c.b - t.b) < 0.01:
				return true
		return false
	var src := b.img.duplicate() as Image
	for y in b.h:
		for x in b.w:
			var c := src.get_pixel(x, y)
			if not is_skin.call(c):
				continue
			var jaw_edge: bool = y >= ey + 3 and (y + 1 >= b.h or not is_skin.call(src.get_pixel(x, y + 1)))
			b.pset(x, y, Pal.shade(skin) if jaw_edge else skin)


static func _hair_front(b: PixBuf, s: Dictionary, style: String, hair: Color, dir: int, hx: float, hy: float, head: Array) -> void:
	## Fringes and the like that fall over the face.
	if dir == 1:
		return
	var side := dir == 2
	match style:
		"hiro":
			b.ball(hx + (0.8 if side else 0.0), hy - 4.2, 5.6, 1.3, hair, head[0], head[1], head[2], head[3])
			if side:
				b.tri(hx - 5.0, hy - 3.5, hx + 2.5, hy - 4.5, hx - 2.5, hy + 0.2, hair)
				b.tri(hx + 2.0, hy - 4.5, hx + 6.5, hy - 3.5, hx + 5.5, hy - 1.8, hair)
			else:
				b.tri(hx - 6.5, hy - 3.5, hx + 1.5, hy - 4.5, hx - 4.5, hy + 0.2, hair)
				b.tri(hx + 0.5, hy - 4.5, hx + 5.5, hy - 3.5, hx + 3.5, hy - 1.8, hair)
		"ponytail":
			var o := 1.5 if side else 0.0
			b.tri(hx - 6 + o, hy - 3.5, hx - 0.5 + o, hy - 4.2, hx - 4.8 + o, hy - 0.5, hair)
		"curly":
			var o := 1.0 if side else 0.0
			b.ball(hx - 3.5 + o, hy - 3.6, 2.2, 1.6, hair)
			b.ball(hx + 1.5 + o, hy - 3.9, 2.4, 1.6, hair)
		"short", "bun", "twin", "long", "spiky", "slick":
			# a soft hairline: a band across the top of the forehead with a few
			# swept locks dipping onto it, turned with the head in the side view
			var o := 1.4 if side else 0.0
			b.ball(hx + o * 0.5, hy - 3.8, 5.8 if not side else 5.4, 1.5, hair, head[0], head[1], head[2], head[3])
			b.tri(hx - 5.8 + o, hy - 3.6, hx - 1.8 + o, hy - 3.8, hx - 4.6 + o, hy - 1.4, hair)
			b.tri(hx - 2.2 + o, hy - 3.8, hx + 2.4 + o, hy - 3.8, hx - 0.6 + o, hy - 2.0, hair)
			b.tri(hx + 2.0 + o, hy - 3.8, hx + 5.8 + o * 0.6, hy - 3.6, hx + 4.6 + o * 0.6, hy - 1.8, hair)
		"messy":
			var o := 1.0 if side else 0.0
			b.tri(hx - 2.5 + o, hy - 4.6, hx + 2.0 + o, hy - 4.6, hx - 0.5 + o, hy - 2.4, hair)


## Brow shapes: rows of the [inner, outer, tail] pixels above the eye's
## top row (ey), per brow type and mood. Every shape is one connected stroke
## (each pixel touches the next, side by side or corner to corner) and
## never lands on the eye: the tail sits one column outside the eye.
## straight keeps the tail in line; arched curves it down at the outer end.
## Moods missing here use "".
const BROW_SHAPES := {
	"straight": {
		"": [-1, -1, -1],
		"sad": [-2, -1, 0],     # worried: inner end up, the tail droops
		"angry": [0, -1, -2],   # one clean slant, inner end down on the eye
		"shock": [-2, -2, -2],  # the whole brow lifted a row off the eye
	},
	"arched": {
		"": [-1, -1, 0],
		"sad": [-2, -1, 0],
		"angry": [0, -1, -1],
		"shock": [-2, -2, -1],
	},
}


static func _brow(b: PixBuf, s: Dictionary, ex: int, ey: int, left: bool, mood: String, skin: Color) -> void:
	## One eyebrow over the eye at ex (2 px wide, eyes are 2 x 3 from ey).
	## It sits flush on the eye with a tail pixel running out past the eye's
	## outer edge, shaped by its type and the mood (BROW_SHAPES): level when
	## calm, inner end up when sad or scared, a slant down to the middle when
	## angry, lifted in shock. Coloured from the hair, darkened so light hair
	## still reads against skin.
	# glasses frames sit where the brows go and read as brows themselves;
	# only a startled lift shows above them
	# (a monocle frames only the second eye)
	var framed: bool = s.get("glasses", false) or s.get("shades", false) or (s.get("monocle", false) and not left)
	if framed and mood != "shock":
		return
	var hair: Color = s.get("hair", Pal.BARK)
	var col := hair.lerp(Pal.INK2, 0.35 if hair.get_luminance() < 0.5 else 0.55)
	if mood == "hollow":
		col = Pal.shade(skin).lerp(col, 0.35)
	var key: String = {"cry": "sad", "terrified": "sad"}.get(mood, mood)
	# a lifted brow over a glasses frame stays level, clear of the frame
	var shapes: Dictionary = BROW_SHAPES["straight" if framed else _brow_type(s)]
	var rows: Array = shapes.get(key, shapes[""])
	var xs := [ex + (1 if left else 0), ex + (0 if left else 1), ex + (-1 if left else 2)]
	for i in 3:
		b.pset(xs[i], ey + int(rows[i]), col)


static func _frame_col(s: Dictionary, skin: Color) -> Color:
	## Glasses frame colour: the spec's "frame", else a dark frame on light
	## skin and a light steel one on dark skin, kept off the eyes' INK so the
	## rim reads apart from the eye it surrounds.
	if s.has("frame"):
		return s.frame
	return Pal.INK2.lerp(Pal.SLATE, 0.35) if skin.get_luminance() > 0.45 else Pal.STEEL.lerp(Pal.FROST, 0.2)


## Eyebrow types: straight, or arched (the outer tail a pixel lower).
const BROW_TYPES := ["straight", "arched"]


static func _brow_type(s: Dictionary) -> String:
	## A spec's brows: its "brows" (the player picks theirs at name entry),
	## else arched on feminine faces (an explicit "fem", a girl's or woman's
	## voice, or a skirt) and straight on everyone else.
	if BROW_TYPES.has(str(s.get("brows", ""))):
		return str(s.brows)
	var fem: bool = bool(s.fem) if s.has("fem") else (str(s.get("voice", "")) in ["girl", "woman"] or bool(s.get("skirt", false)))
	return "arched" if fem else "straight"


static func _face(b: PixBuf, s: Dictionary, dir: int, mood: String, hx: float, hy: float, skin: Color, head: Array) -> void:
	var side := dir == 2
	var fx := hx + (1.2 if side else 0.0)
	var fy := hy + 1.4
	# Light the face as a taller form centred above it, so shadow only reaches
	# the chin and jaw line instead of crossing the cheeks and mouth.
	b.ball(fx, fy, 5.0 if side else 5.3, 4.2, skin, fx - 0.6, fy - 2.6, 7.2, 7.4)
	# Big chibi eyes, drawn at 1:1 so every eye pixel stays crisp.
	b.scale_about(Vector2.ZERO, 1.0)
	var ix := int(hx)
	var ey := int(hy) + 1
	_flatten_face(b, skin, ey)
	var iris: Color = s.get("eye", Pal.INK2.lerp(Pal.SKY, 0.5))
	# Talking variants ride along on the mood: "sad+blink", "+open", ...
	var flags := mood.split("+")
	mood = flags[0]
	var blink := flags.has("blink")
	var open := flags.has("open")
	if s.get("hollow", false) and mood == "":
		mood = "hollow"
	# three-quarter: both eyes, the face's centre line turned toward the right
	var eyes: Array = [ix - 1, ix + 4] if side else [ix - 4, ix + 2]
	for i in eyes.size():
		var ex: int = eyes[i]
		var patched: bool = s.get("patch", false) and i == 0
		if patched:
			b.rect(ex, ey, 2, 3, Pal.INK2)
			b.pset(ex - 1, ey + 1, Pal.INK2)
			b.pset(ex + 1, ey, Pal.SLATE)
			continue
		var glasses: bool = s.get("glasses", false)
		match "closed" if blink else mood:
			"closed":
				b.rect(ex, ey + 2, 2, 1, Pal.INK)
			"hollow":
				b.rect(ex, ey + 1, 2, 2, Pal.INK2)
				b.pset(ex + 1, ey + 2, Pal.SYNC.lerp(Pal.INK2, 0.3))
			"shock":
				b.rect(ex, ey, 2, 3, Pal.WHITE)
				b.pset(ex + (1 if i == 0 else 0), ey + 1, Pal.INK)
			"terrified":
				# wide whites, pinprick pupils sunk low, brows pulled up in the middle
				b.rect(ex, ey, 2, 3, Pal.WHITE)
				var inner := ex + (1 if i == 0 else 0)
				b.pset(inner, ey + 2, Pal.INK)
				b.pset(ex + (0 if i == 0 else 1), ey + 3, Pal.shade(skin))
			"sad", "cry":
				b.rect(ex, ey + 1, 2, 2, Pal.INK)
				b.pset(ex, ey + 1, Pal.WHITE)
				if mood == "cry":
					b.pset(ex + 1, ey + 3, Pal.SKY)
					b.pset(ex + 1, ey + 4, Pal.hi(Pal.SKY))
			"angry":
				b.rect(ex, ey + 1, 2, 2, Pal.INK)
				b.pset(ex + (1 if i == 0 else 0), ey + 1, Pal.WHITE)
			_:
				b.rect(ex, ey, 2, 3, Pal.INK)
				b.pset(ex, ey, Pal.WHITE)
				b.pset(ex + 1, ey + 2, iris)
		_brow(b, s, ex, ey, i == 0, "closed" if blink and mood == "" else mood, skin)
		if glasses:
			# opaque white glass over the eye, in a square frame
			var fr := _frame_col(s, skin)
			b.rect(ex, ey, 2, 3, Pal.WHITE)
			b.rect(ex - 1, ey - 1, 4, 1, fr)
			b.rect(ex - 1, ey + 3, 4, 1, fr)
			b.rect(ex - 1, ey, 1, 3, fr)
			b.rect(ex + 2, ey, 1, 3, fr)
		if s.get("monocle", false) and i == 1:
			# a monocle: a round gold rim (corners left off) round white glass
			var rim := Pal.HONEY.lerp(Pal.LEMON, 0.35)
			b.rect(ex, ey, 2, 3, Pal.WHITE)
			b.rect(ex, ey - 1, 2, 1, rim)
			b.rect(ex, ey + 3, 2, 1, rim)
			b.rect(ex - 1, ey, 1, 3, rim)
			b.rect(ex + 2, ey, 1, 3, rim)
		if s.get("shades", false):
			# dark sunglasses: lenses over the eyes with a glint
			b.rect(ex - 1, ey, 4, 3, Pal.INK)
			b.pset(ex, ey, Pal.SLATE)
	if s.get("glasses", false) and dir != 1:
		# the bridge over the nose, and the arms running from the outer
		# corners back to the ears: both from the front, the far one only
		# in three-quarter
		var fr := _frame_col(s, skin)
		b.rect(eyes[0] + 3, ey, eyes[1] - eyes[0] - 4, 1, fr)
		if side:
			b.rect(eyes[0] - 4, ey, 3, 1, fr)
		else:
			b.rect(eyes[0] - 3, ey, 2, 1, fr)
			b.rect(eyes[1] + 3, ey, 2, 1, fr)
	if s.get("monocle", false) and dir != 1:
		# the chain hangs from the rim's lower outer edge down the cheek
		var chain := Pal.HONEY.lerp(Pal.INK2, 0.2)
		var cx: int = eyes[1] + 2
		b.pset(cx, ey + 4, chain)
		b.pset(cx + 1, ey + 5, chain)
		b.pset(cx + 1, ey + 6, chain)
	if s.get("shades", false) and dir != 1:
		b.rect(eyes[0] + 3, ey, eyes[1] - eyes[0] - 3, 1, Pal.INK)
	if s.get("patch", false):
		# the strap is tied to the patch: back from its outer edge to the side
		# of the head, and up from its top corner into the hair
		var px: int = eyes[0]
		var po := 3 if side else 0
		b.line(px - 1, ey + 1, ix - 7 + po, ey, Pal.INK2)
		b.line(px + 1, ey - 1, ix + 4 + po, ey - 4, Pal.INK2)
		b.pset(px + 1, ey, Pal.SLATE)
	var blush := Pal.PINK.lerp(Pal.ROSE, 0.3)
	var mouth := Pal.shade(skin).lerp(Pal.INK2, 0.4)
	# the mouth sits on the face's centre line, which turns with the head
	var mx := ix + 2 if side else ix - 1
	if mood == "terrified":
		# a bead of sweat at the temple instead of the blush
		var sx := ix + (6 if side else 6)
		b.pset(sx, ey - 1, Pal.hi(Pal.SKY))
		b.pset(sx, ey, Pal.SKY)
	elif mood != "hollow" and not s.get("adult", false):
		if side:
			b.rect(ix - 3, ey + 3, 2, 1, blush)
			b.pset(ix + 6, ey + 3, blush)
		else:
			b.rect(ix - 6, ey + 3, 2, 1, blush)
			b.rect(ix + 4, ey + 3, 2, 1, blush)
	if s.get("mustache", false):
		b.rect(mx - 1, ey + 4, 4, 1, Pal.deep(s.get("hair", Pal.BARK)))
	elif mood == "smile" or (mood == "" and s.get("smile", false)):
		b.pset(mx, ey + 4, Pal.INK2)
		b.pset(mx + 1, ey + 4, Pal.INK2)
	elif mood == "sad" or mood == "cry":
		b.pset(mx, ey + 5, Pal.INK2)
		b.pset(mx + 1, ey + 4, mouth)
	elif mood == "shock":
		b.rect(mx, ey + 4, 2, 2, Pal.INK2)
	elif mood == "terrified":
		# clenched, trembling grimace: a wide dark mouth over gritted teeth
		b.rect(mx - 1, ey + 4, 4, 2, Pal.INK2)
		b.rect(mx, ey + 4, 2, 1, Pal.WHITE)
	else:
		b.pset(mx + 1, ey + 4, mouth)
	if open:
		var my := ey + (5 if s.get("mustache", false) else 4)
		b.rect(mx, my, 2, 2, Pal.INK2)
		b.pset(mx, my + 1, Pal.ROSE)
	if s.get("flour", false):
		# a dab of flour on one cheek
		var fc := Pal.WHITE
		if side:
			b.rect(ix + 5, ey + 2, 2, 2, fc)
		else:
			b.rect(ix + 4, ey + 2, 2, 2, fc)
			b.pset(ix + 6, ey + 3, Pal.CREAM)
	if s.get("scar", false):
		var so := -4 if side else 0
		b.pset(ix + 4 + so, ey + 1, Pal.ROSE.lerp(skin, 0.4))
		b.pset(ix + 5 + so, ey + 2, Pal.ROSE.lerp(skin, 0.4))
