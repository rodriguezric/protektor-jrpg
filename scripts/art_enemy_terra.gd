class_name ArtEnemyTerra
## Terra Virex's enemies (data/enemy_rosters.json terra_virex): the Virex
## fleet, gunmetal patrol craft built like the Aegis Relay and its bay ships.
## Gunmetal hulls, slate wings, Virex green kept to running lights and
## engines. No eyes: each one noses at the planet. ArtMission.drone() sends
## every "virex_*" art kind here.

const HULL := Color("8c95a8")
const WING := Color("666c84")


static func drone(kind: String, d: int, look: int, frame: int) -> PixBuf:
	var pad := 4
	var b := PixBuf.new(d + pad * 2, d + pad * 2)
	var c := Vector2(b.w / 2.0, b.h / 2.0)
	var r := d / 2.0
	var dir := Vector2.from_angle(look * TAU / 8.0)
	var nrm := Vector2(-dir.y, dir.x)
	var f := frame % 2
	var P := func(u: float, v: float) -> Vector2: return c + dir * (u * r) + nrm * (v * r)
	match kind:
		_:
			_picket(b, c, r, dir, nrm, P, f)
	b.outline()
	return b


static func _picket(b: PixBuf, c: Vector2, r: float, dir: Vector2, nrm: Vector2, P: Callable, f: int) -> void:
	## Virex Picket: a small interceptor, a needle hull with two swept stub
	## wings; a green running light that blinks wingtip to wingtip and an
	## engine glow at the stern. A plainer, smaller cousin of the bay ships.
	for sg in [-1.0, 1.0]:
		ArtMission.lit_poly(b, c, r, dir, nrm, [P.call(0.05, 0.22 * sg), P.call(-0.55, 0.95 * sg), P.call(-0.8, 0.9 * sg), P.call(-0.62, 0.22 * sg)], WING, 0.55 * sg, 0.4, -0.8, 0.05)
	ArtMission.lit_poly(b, c, r, dir, nrm, [P.call(1.2, 0.0), P.call(0.35, 0.24), P.call(-0.7, 0.32), P.call(-0.9, 0.16), P.call(-0.9, -0.16), P.call(-0.7, -0.32), P.call(0.35, -0.24)], HULL, 0.0, 0.45, -0.9, 1.2)
	# canopy
	var ck: Vector2 = P.call(0.35, 0.0)
	b.pset(int(round(ck.x)), int(round(ck.y)), Pal.NAVY.lerp(Pal.FROST, 0.35))
	# engine
	var g: Vector2 = P.call(-1.05, 0.0)
	b.pset(int(round(g.x)), int(round(g.y)), Pal.GLOW.lerp(Pal.WHITE, 0.4 if f == 0 else 0.0))
	# running light, wingtip to wingtip
	for sg in [-1.0, 1.0]:
		var t: Vector2 = P.call(-0.68, 0.92 * sg)
		var on: bool = (f == 0) == (sg < 0.0)
		b.pset(int(round(t.x)), int(round(t.y)), Pal.GLOW if on else WING.lerp(Pal.INK, 0.3))
