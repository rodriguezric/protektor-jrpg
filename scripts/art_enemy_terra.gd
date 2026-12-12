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
		"virex_lancer", "virex_lancer_tell":
			_lancer(b, c, r, dir, nrm, P, f, kind.ends_with("_tell"))
		"virex_skimmer", "virex_skimmer_bank_p", "virex_skimmer_bank_n":
			_skimmer(b, c, r, dir, nrm, P, f, 1.0 if kind.ends_with("_p") else (-1.0 if kind.ends_with("_n") else 0.0))
		"virex_gun_platform", "virex_gun_platform_charge", "virex_gun_platform_recoil":
			_gun_platform(b, c, r, dir, nrm, P, f, kind.trim_prefix("virex_gun_platform").trim_prefix("_"))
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


static func _lancer(b: PixBuf, c: Vector2, r: float, dir: Vector2, nrm: Vector2, P: Callable, f: int, tell: bool) -> void:
	## Virex Lancer: a ram ship, a forked prow of two tines on a squat hull
	## with two heavy engine pods. Winding up (tell, virex_lancer_tell) the
	## tines glow white-hot and the engines flare green before it charges.
	for sg in [-1.0, 1.0]:
		# engine pod
		ArtMission.lit_poly(b, c, r, dir, nrm, [P.call(-0.2, 0.42 * sg), P.call(-1.0, 0.42 * sg), P.call(-1.0, 0.86 * sg), P.call(-0.35, 0.8 * sg)], WING, 0.64 * sg, 0.24, -1.0, -0.2)
		# a tine of the forked prow
		var tine := HULL.lerp(Pal.EMBER, 0.85) if tell else HULL
		ArtMission.lit_poly(b, c, r, dir, nrm, [P.call(0.3, 0.12 * sg), P.call(1.2, 0.3 * sg), P.call(1.1, 0.48 * sg), P.call(0.3, 0.46 * sg)], tine, 0.32 * sg, 0.2, 0.3, 1.2)
	# the hull
	ArtMission.lit_poly(b, c, r, dir, nrm, [P.call(0.45, 0.42), P.call(-0.75, 0.52), P.call(-0.92, 0.3), P.call(-0.92, -0.3), P.call(-0.75, -0.52), P.call(0.45, -0.42)], HULL, 0.0, 0.5, -0.92, 0.45)
	var ck: Vector2 = P.call(0.1, 0.0)
	b.rect(ck.x - 0.5, ck.y - 0.5, 1.5, 1.5, Pal.NAVY.lerp(Pal.FROST, 0.3))
	for sg in [-1.0, 1.0]:
		var g: Vector2 = P.call(-1.08, 0.64 * sg)
		if tell:
			# engines flared: a long green plume
			b.rect(g.x - 1, g.y - 1, 2.5, 2.5, Pal.GLOW.lerp(Pal.WHITE, 0.3))
			var pl: Vector2 = P.call(-1.38, 0.64 * sg)
			b.pset(int(round(pl.x)), int(round(pl.y)), Pal.GLOW)
			# white-hot tine tips
			var tp: Vector2 = P.call(1.08, 0.36 * sg)
			b.pset(int(round(tp.x)), int(round(tp.y)), Pal.WHITE)
			var tp2: Vector2 = P.call(0.9, 0.34 * sg)
			b.pset(int(round(tp2.x)), int(round(tp2.y)), Pal.LEMON.lerp(Pal.WHITE, 0.5))
		else:
			b.pset(int(round(g.x)), int(round(g.y)), Pal.GLOW.lerp(Pal.WHITE, 0.3 if f == 0 else 0.0))


static func _skimmer(b: PixBuf, c: Vector2, r: float, dir: Vector2, nrm: Vector2, P: Callable, f: int, bank: float) -> void:
	## Virex Skimmer: a wide chevron flying wing (no fuselage, unlike the
	## Picket's needle) that weaves in. bank (+1 / -1 / 0) is the side it
	## is turning toward: that wing dips (shorter, darker) and the other
	## lifts (full span, lighter), so its next swing reads.
	for sg in [-1.0, 1.0]:
		var dip: bool = bank * sg > 0.0
		var lift: bool = bank * sg < 0.0
		var span := 1.12 - (0.4 if dip else 0.0)
		var col := WING.lerp(Pal.INK, 0.25) if dip else (HULL if lift else HULL.lerp(WING, 0.5))
		ArtMission.lit_poly(b, c, r, dir, nrm, [P.call(0.95, 0.0), P.call(-0.55, span * sg), P.call(-0.8, span * 0.9 * sg), P.call(-0.3, 0.0)], col, 0.5 * sg, 0.55, -0.8, 0.95)
		# wingtip light, blinking tip to tip
		var t: Vector2 = P.call(-0.62, span * 0.92 * sg)
		b.pset(int(round(t.x)), int(round(t.y)), Pal.GLOW if (f == 0) == (sg > 0.0) else col.lerp(Pal.INK, 0.3))
	# a short dark spine and the engine slot in the notch
	var s0: Vector2 = P.call(0.6, 0.0)
	var s1: Vector2 = P.call(-0.15, 0.0)
	b.line(int(round(s0.x)), int(round(s0.y)), int(round(s1.x)), int(round(s1.y)), WING.lerp(Pal.INK, 0.35))
	var g: Vector2 = P.call(-0.38, 0.0)
	b.pset(int(round(g.x)), int(round(g.y)), Pal.GLOW.lerp(Pal.WHITE, 0.4 if f == 0 else 0.1))


static func _gun_platform(b: PixBuf, c: Vector2, r: float, dir: Vector2, nrm: Vector2, P: Callable, f: int, state: String) -> void:
	## Virex Gun Platform: a hexagonal weapons deck with one long barrel on
	## a squared turret, aimed at the planet. state "charge": the muzzle
	## gathers green light before it fires; "recoil": the barrel kicks back
	## with a muzzle flash.
	var hex := []
	for k in 6:
		var a := k * TAU / 6.0 + PI / 6.0
		hex.append(c + Vector2(cos(a), sin(a)) * r * 0.86)
	ArtMission.lit_poly(b, c, r, Vector2.RIGHT, Vector2.DOWN, hex, WING, 0.0, 0.9, -0.86, 0.86)
	# deck plating: a ring of panel seams and a light on every other corner
	for k in 6:
		var q: Vector2 = (hex[k] as Vector2).lerp(c, 0.42)
		var q2: Vector2 = (hex[(k + 1) % 6] as Vector2).lerp(c, 0.42)
		b.line(int(round(q.x)), int(round(q.y)), int(round(q2.x)), int(round(q2.y)), WING.lerp(Pal.INK, 0.35))
		if k % 2 == f:
			var lq: Vector2 = (hex[k] as Vector2).lerp(c, 0.1)
			b.pset(int(round(lq.x)), int(round(lq.y)), Pal.GLOW)
	var kick := 0.22 if state == "recoil" else 0.0
	# the barrel
	var b0: Vector2 = P.call(0.1 - kick, 0.0)
	var b1: Vector2 = P.call(1.32 - kick, 0.0)
	b.cap(b0.x, b0.y, b1.x, b1.y, maxf(1.0, r * 0.12), HULL.lerp(Pal.INK, 0.15))
	var hl0: Vector2 = P.call(0.3 - kick, -0.06)
	var hl1: Vector2 = P.call(1.2 - kick, -0.06)
	b.line(int(round(hl0.x)), int(round(hl0.y)), int(round(hl1.x)), int(round(hl1.y)), HULL.lerp(Pal.FROST, 0.3))
	# the turret: a squared housing
	ArtMission.lit_poly(b, c, r, dir, nrm, [P.call(0.36, 0.3), P.call(-0.34, 0.36), P.call(-0.34, -0.36), P.call(0.36, -0.3)], HULL, 0.0, 0.36, -0.34, 0.36)
	var mz: Vector2 = P.call(1.36 - kick, 0.0)
	match state:
		"charge":
			b.rect(mz.x - 1, mz.y - 1, 2.5, 2.5, Pal.GLOW.lerp(Pal.WHITE, 0.45))
			for v in [-0.2, 0.2]:
				var hz: Vector2 = P.call(1.3, v)
				b.pset(int(round(hz.x)), int(round(hz.y)), Pal.GLOW)
		"recoil":
			var fl: Vector2 = P.call(1.42 - kick, 0.0)
			b.rect(fl.x - 1, fl.y - 1, 2.5, 2.5, Pal.WHITE)
			for v in [-0.26, 0.26]:
				var sp: Vector2 = P.call(1.3 - kick, v)
				b.pset(int(round(sp.x)), int(round(sp.y)), Pal.LEMON.lerp(Pal.WHITE, 0.5))
		_:
			b.pset(int(round(mz.x)), int(round(mz.y)), HULL.lerp(Pal.INK, 0.4))
