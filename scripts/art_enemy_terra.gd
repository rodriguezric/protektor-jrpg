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
	var dir := Vector2.from_angle(deg_to_rad(look))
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
		"virex_corsair":
			_corsair(b, c, r, dir, nrm, P, f)
		"virex_corsair_gun", "virex_corsair_gun_charge":
			_corsair_gun(b, c, r, P, f, kind.ends_with("_charge"))
		_:
			_picket(b, c, r, dir, nrm, P, f)
	b.outline()
	return b


static func _px(b: PixBuf, p: Vector2, col: Color) -> void:
	b.pset(int(round(p.x)), int(round(p.y)), col)


static func _ln(b: PixBuf, p0: Vector2, p1: Vector2, col: Color) -> void:
	b.line(int(round(p0.x)), int(round(p0.y)), int(round(p1.x)), int(round(p1.y)), col)


static func _picket(b: PixBuf, c: Vector2, r: float, dir: Vector2, nrm: Vector2, P: Callable, f: int) -> void:
	## Virex Picket: a small interceptor, a needle hull with two swept stub
	## wings; a green running light that blinks wingtip to wingtip and an
	## engine glow at the stern. A plainer, smaller cousin of the bay ships.
	## Detail: a green fleet stripe on each wing root, a lit nose cap, a
	## two-tone canopy, a spine seam and twin nozzles around the glow.
	for sg in [-1.0, 1.0]:
		ArtMission.lit_poly(b, c, r, dir, nrm, [P.call(0.05, 0.22 * sg), P.call(-0.55, 0.95 * sg), P.call(-0.8, 0.9 * sg), P.call(-0.62, 0.22 * sg)], WING, 0.55 * sg, 0.4, -0.8, 0.05)
		# fleet stripe across the wing root
		_ln(b, P.call(-0.3, 0.36 * sg), P.call(-0.5, 0.62 * sg), Pal.GLOW.lerp(WING, 0.5))
	ArtMission.lit_poly(b, c, r, dir, nrm, [P.call(1.2, 0.0), P.call(0.35, 0.24), P.call(-0.7, 0.32), P.call(-0.9, 0.16), P.call(-0.9, -0.16), P.call(-0.7, -0.32), P.call(0.35, -0.24)], HULL, 0.0, 0.45, -0.9, 1.2)
	# spine seam behind the canopy
	_ln(b, P.call(0.05, 0.0), P.call(-0.6, 0.0), HULL.lerp(WING, 0.75))
	# lit nose cap
	_px(b, P.call(1.0, 0.0), HULL.lerp(Pal.WHITE, 0.5))
	# canopy: a glint ahead, glass behind
	_px(b, P.call(0.5, 0.0), Pal.FROST.lerp(Pal.WHITE, 0.35))
	_px(b, P.call(0.3, 0.0), Pal.NAVY.lerp(Pal.FROST, 0.35))
	# twin nozzles either side of the engine glow
	for sg in [-1.0, 1.0]:
		_px(b, P.call(-0.92, 0.2 * sg), WING.lerp(Pal.INK, 0.45))
	_px(b, P.call(-1.05, 0.0), Pal.GLOW.lerp(Pal.WHITE, 0.4 if f == 0 else 0.0))
	if f == 0:
		_px(b, P.call(-1.3, 0.0), Pal.GLOW.lerp(Pal.INK, 0.3))
	# running light, wingtip to wingtip
	for sg in [-1.0, 1.0]:
		var on: bool = (f == 0) == (sg < 0.0)
		_px(b, P.call(-0.68, 0.92 * sg), Pal.GLOW if on else WING.lerp(Pal.INK, 0.3))


static func _lancer(b: PixBuf, c: Vector2, r: float, dir: Vector2, nrm: Vector2, P: Callable, f: int, tell: bool) -> void:
	## Virex Lancer: a ram ship, a forked prow of two tines on a squat hull
	## with two heavy engine pods. Winding up (tell, virex_lancer_tell) the
	## tines glow white-hot and the engines flare green before it charges.
	## Detail: armour seams across the hull, a green band round each pod,
	## a dark inner edge on each tine, a ram plate between them and nozzles.
	for sg in [-1.0, 1.0]:
		# engine pod
		ArtMission.lit_poly(b, c, r, dir, nrm, [P.call(-0.2, 0.42 * sg), P.call(-1.0, 0.42 * sg), P.call(-1.0, 0.86 * sg), P.call(-0.35, 0.8 * sg)], WING, 0.64 * sg, 0.24, -1.0, -0.2)
		_ln(b, P.call(-0.6, 0.46 * sg), P.call(-0.6, 0.82 * sg), Pal.GLOW.lerp(WING, 0.45))
		# a tine of the forked prow
		var tine := HULL.lerp(Pal.EMBER, 0.85) if tell else HULL
		ArtMission.lit_poly(b, c, r, dir, nrm, [P.call(0.3, 0.12 * sg), P.call(1.2, 0.3 * sg), P.call(1.1, 0.48 * sg), P.call(0.3, 0.46 * sg)], tine, 0.32 * sg, 0.2, 0.3, 1.2)
		_ln(b, P.call(0.4, 0.17 * sg), P.call(1.05, 0.31 * sg), tine.lerp(Pal.INK, 0.4))
	# the hull
	ArtMission.lit_poly(b, c, r, dir, nrm, [P.call(0.45, 0.42), P.call(-0.75, 0.52), P.call(-0.92, 0.3), P.call(-0.92, -0.3), P.call(-0.75, -0.52), P.call(0.45, -0.42)], HULL, 0.0, 0.5, -0.92, 0.45)
	# armour seams
	for u in [-0.3, -0.62]:
		_ln(b, P.call(u, -0.38), P.call(u, 0.38), HULL.lerp(WING, 0.75))
	# ram plate between the tines
	_ln(b, P.call(0.5, -0.12), P.call(0.5, 0.12), HULL.lerp(Pal.INK, 0.3))
	var ck: Vector2 = P.call(0.1, 0.0)
	b.rect(ck.x - 0.5, ck.y - 0.5, 1.5, 1.5, Pal.NAVY.lerp(Pal.FROST, 0.3))
	_px(b, P.call(0.22, -0.06), Pal.FROST.lerp(Pal.WHITE, 0.4))
	for sg in [-1.0, 1.0]:
		var g: Vector2 = P.call(-1.08, 0.64 * sg)
		_px(b, P.call(-0.98, 0.64 * sg), WING.lerp(Pal.INK, 0.45))
		if tell:
			# engines flared: a long green plume
			b.rect(g.x - 1, g.y - 1, 2.5, 2.5, Pal.GLOW.lerp(Pal.WHITE, 0.3))
			_px(b, P.call(-1.38, 0.64 * sg), Pal.GLOW)
			# white-hot tine tips
			_px(b, P.call(1.08, 0.36 * sg), Pal.WHITE)
			_px(b, P.call(0.9, 0.34 * sg), Pal.LEMON.lerp(Pal.WHITE, 0.5))
		else:
			_px(b, g, Pal.GLOW.lerp(Pal.WHITE, 0.3 if f == 0 else 0.0))


static func _skimmer(b: PixBuf, c: Vector2, r: float, dir: Vector2, nrm: Vector2, P: Callable, f: int, bank: float) -> void:
	## Virex Skimmer: a wide chevron flying wing (no fuselage, unlike the
	## Picket's needle) that weaves in. bank (+1 / -1 / 0) is the side it
	## is turning toward: that wing dips (shorter, darker) and the other
	## lifts (full span, lighter), so its next swing reads.
	## Detail: a lit leading edge, a dark elevon on each trailing edge and
	## a canopy glint at the nose.
	for sg in [-1.0, 1.0]:
		var dip: bool = bank * sg > 0.0
		var lift: bool = bank * sg < 0.0
		var span := 1.12 - (0.4 if dip else 0.0)
		var col := WING.lerp(Pal.INK, 0.25) if dip else (HULL if lift else HULL.lerp(WING, 0.5))
		ArtMission.lit_poly(b, c, r, dir, nrm, [P.call(0.95, 0.0), P.call(-0.55, span * sg), P.call(-0.8, span * 0.9 * sg), P.call(-0.3, 0.0)], col, 0.5 * sg, 0.55, -0.8, 0.95)
		# lit leading edge
		_ln(b, P.call(0.75, 0.12 * sg), P.call(-0.35, span * 0.82 * sg), col.lerp(Pal.WHITE, 0.3 if dip else 0.45))
		# elevon on the trailing edge
		_ln(b, P.call(-0.42, 0.35 * sg), P.call(-0.62, span * 0.7 * sg), col.lerp(Pal.INK, 0.4))
		# wingtip light, blinking tip to tip
		_px(b, P.call(-0.62, span * 0.92 * sg), Pal.GLOW if (f == 0) == (sg > 0.0) else col.lerp(Pal.INK, 0.3))
	# a short dark spine and the engine slot in the notch
	_ln(b, P.call(0.5, 0.0), P.call(-0.15, 0.0), WING.lerp(Pal.INK, 0.35))
	_px(b, P.call(0.62, 0.0), Pal.FROST.lerp(Pal.WHITE, 0.35))
	_px(b, P.call(-0.38, 0.0), Pal.GLOW.lerp(Pal.WHITE, 0.4 if f == 0 else 0.1))


static func _corsair(b: PixBuf, c: Vector2, r: float, dir: Vector2, nrm: Vector2, P: Callable, f: int) -> void:
	## Virex Corsair: a strafing gunboat, long and narrow, that flies past
	## and never noses at the planet. A raked prow, a keel fin to each side
	## well aft, and a round turret bed amidships for the gun
	## (virex_corsair_gun) that does the aiming.
	for sg in [-1.0, 1.0]:
		ArtMission.lit_poly(b, c, r, dir, nrm, [P.call(-0.35, 0.3 * sg), P.call(-0.95, 0.82 * sg), P.call(-1.2, 0.8 * sg), P.call(-0.95, 0.3 * sg)], WING, 0.5 * sg, 0.35, -1.2, -0.35)
		_px(b, P.call(-1.1, 0.76 * sg), Pal.GLOW if (f == 0) == (sg < 0.0) else WING.lerp(Pal.INK, 0.3))
	ArtMission.lit_poly(b, c, r, dir, nrm, [P.call(1.3, 0.0), P.call(0.72, 0.3), P.call(0.1, 0.42), P.call(-0.8, 0.4), P.call(-1.1, 0.24),
		P.call(-1.1, -0.24), P.call(-0.8, -0.4), P.call(0.1, -0.42), P.call(0.72, -0.3)], HULL, 0.0, 0.46, -1.1, 1.3)
	# plating seams, the bridge glint and a fleet stripe behind the prow
	for u in [0.55, -0.62]:
		_ln(b, P.call(u, -0.24), P.call(u, 0.24), HULL.lerp(Pal.INK, 0.35))
	_ln(b, P.call(0.72, -0.18), P.call(0.72, 0.18), Pal.GLOW.lerp(HULL, 0.35))
	_px(b, P.call(0.92, 0.0), Pal.FROST.lerp(Pal.WHITE, 0.35))
	# the turret bed
	b.circ(c.x, c.y, r * 0.34, WING.lerp(Pal.INK, 0.45))
	# twin engines
	for sg in [-1.0, 1.0]:
		_px(b, P.call(-1.14, 0.14 * sg), Pal.GLOW.lerp(Pal.WHITE, 0.4 if f == 0 else 0.0))
		if f == 0:
			_px(b, P.call(-1.32, 0.14 * sg), Pal.GLOW.lerp(Pal.INK, 0.3))


static func _corsair_gun(b: PixBuf, c: Vector2, r: float, P: Callable, f: int, charge: bool) -> void:
	## The Corsair's turret, turned to the planet: a domed housing and one
	## barrel; charge: green light gathers at the muzzle, a shot is coming.
	var tip: Vector2 = P.call(0.88, 0.0)
	b.cap(c.x, c.y, tip.x, tip.y, maxf(0.9, r * 0.1), HULL.lerp(Pal.INK, 0.2))
	b.circ(c.x, c.y, r * 0.24, HULL.lerp(Pal.WHITE, 0.15))
	_px(b, c + Vector2(-1, -1), HULL.lerp(Pal.WHITE, 0.6))
	if charge:
		var mz: Vector2 = P.call(1.0, 0.0)
		b.circ(mz.x, mz.y, 2.0 if f == 0 else 1.4, Pal.GLOW)
		_px(b, mz, Pal.WHITE)


static func _gun_platform(b: PixBuf, c: Vector2, r: float, dir: Vector2, nrm: Vector2, P: Callable, f: int, state: String) -> void:
	## Virex Gun Platform: a hexagonal weapons deck with one long barrel on
	## a squared turret, aimed at the planet. state "charge": the muzzle
	## gathers green light before it fires; "recoil": the barrel kicks back
	## with a muzzle flash.
	## Detail: a lit rim on the deck's top-left edges, struts from the
	## corners, vents behind the turret, a hatch on it, barrel bands and a
	## muzzle brake.
	var hex := []
	for k in 6:
		var a := k * TAU / 6.0 + PI / 6.0
		hex.append(c + Vector2(cos(a), sin(a)) * r * 0.86)
	ArtMission.lit_poly(b, c, r, Vector2.RIGHT, Vector2.DOWN, hex, WING, 0.0, 0.9, -0.86, 0.86)
	for k in 6:
		var h0: Vector2 = hex[k]
		var h1: Vector2 = hex[(k + 1) % 6]
		var mid := (h0 + h1) * 0.5 - c
		# the rim catches the light on its top-left edges
		if mid.x + mid.y < -r * 0.3:
			_ln(b, h0.lerp(c, 0.08), h1.lerp(c, 0.08), WING.lerp(Pal.WHITE, 0.3))
		# deck plating: a ring of panel seams, struts out to the corners
		var q: Vector2 = h0.lerp(c, 0.42)
		var q2: Vector2 = h1.lerp(c, 0.42)
		_ln(b, q, q2, WING.lerp(Pal.INK, 0.35))
		_ln(b, q, h0.lerp(c, 0.2), WING.lerp(Pal.INK, 0.2))
		# a light on every other corner
		if k % 2 == f:
			_px(b, h0.lerp(c, 0.1), Pal.GLOW)
	# vents behind the turret
	for v in [-0.22, 0.0, 0.22]:
		_px(b, P.call(-0.55, v), WING.lerp(Pal.INK, 0.5))
	var kick := 0.22 if state == "recoil" else 0.0
	# the barrel
	var b0: Vector2 = P.call(0.1 - kick, 0.0)
	var b1: Vector2 = P.call(1.32 - kick, 0.0)
	b.cap(b0.x, b0.y, b1.x, b1.y, maxf(1.0, r * 0.12), HULL.lerp(Pal.INK, 0.15))
	_ln(b, P.call(0.3 - kick, -0.06), P.call(1.2 - kick, -0.06), HULL.lerp(Pal.FROST, 0.3))
	# barrel bands
	for u in [0.62, 0.92]:
		_ln(b, P.call(u - kick, -0.12), P.call(u - kick, 0.12), HULL.lerp(Pal.INK, 0.45))
	# muzzle brake
	_ln(b, P.call(1.22 - kick, -0.2), P.call(1.22 - kick, 0.2), HULL.lerp(Pal.INK, 0.3))
	# the turret: a squared housing with a hatch
	ArtMission.lit_poly(b, c, r, dir, nrm, [P.call(0.36, 0.3), P.call(-0.34, 0.36), P.call(-0.34, -0.36), P.call(0.36, -0.3)], HULL, 0.0, 0.36, -0.34, 0.36)
	var ht: Vector2 = P.call(-0.08, 0.0)
	b.rect(ht.x - 0.5, ht.y - 0.5, 1.5, 1.5, HULL.lerp(Pal.INK, 0.4))
	_px(b, P.call(-0.2, -0.14), HULL.lerp(Pal.WHITE, 0.45))
	var mz: Vector2 = P.call(1.36 - kick, 0.0)
	match state:
		"charge":
			b.rect(mz.x - 1, mz.y - 1, 2.5, 2.5, Pal.GLOW.lerp(Pal.WHITE, 0.45))
			for v in [-0.2, 0.2]:
				_px(b, P.call(1.3, v), Pal.GLOW)
		"recoil":
			var fl: Vector2 = P.call(1.42 - kick, 0.0)
			b.rect(fl.x - 1, fl.y - 1, 2.5, 2.5, Pal.WHITE)
			for v in [-0.26, 0.26]:
				_px(b, P.call(1.3 - kick, v), Pal.LEMON.lerp(Pal.WHITE, 0.5))
		_:
			_px(b, mz, HULL.lerp(Pal.INK, 0.4))


## Steps the escort's core shutters are drawn at, shut (0) to open.
const ESCORT_STEPS := 3


static func escort(d: int, look: int, frame: int, plates: int, charge: bool) -> PixBuf:
	## The Relay Sentinel, Terra Virex's mini-boss: a relay escort, a stout
	## little cousin of the Aegis Relay. A blunt armoured prow with a signal
	## dish across it, swept slate wings, twin green engines and a reactor
	## core amidships behind two shutters. look: whole degrees, like the
	## fleet's. plates: 0 shut (core dark) .. ESCORT_STEPS open (shutters
	## slid apart, the core blazing green). charge: the dish gathers light,
	## a shot is coming.
	var pad := 8
	var b := PixBuf.new(d + pad * 2, d + pad * 2)
	var c := Vector2(b.w / 2.0, b.h / 2.0)
	var r := d / 2.0
	var dir := Vector2.from_angle(deg_to_rad(look))
	var nrm := Vector2(-dir.y, dir.x)
	var P := func(u: float, v: float) -> Vector2: return c + dir * (u * r) + nrm * (v * r)
	var hull := HULL.lerp(Pal.SLATE, 0.2)
	var k := float(plates) / ESCORT_STEPS
	# engine flames, under the hull
	var fl: float = [0.0, 0.14, 0.05, 0.2][frame % 4]
	for sg in [-1.0, 1.0]:
		b.poly([P.call(-0.85, 0.12 * sg), P.call(-0.85, 0.46 * sg), P.call(-1.2 - fl, 0.29 * sg)], Pal.GLOW)
		_px(b, P.call(-1.0, 0.29 * sg), Pal.WHITE)
	for sg in [-1.0, 1.0]:
		# a swept wing, its fleet stripe and the running light at its tip
		ArtMission.lit_poly(b, c, r, dir, nrm, [P.call(0.35, 0.42 * sg), P.call(-0.45, 1.12 * sg), P.call(-0.85, 1.12 * sg), P.call(-0.7, 0.42 * sg)], WING, 0.75 * sg, 0.45, -0.85, 0.35)
		_ln(b, P.call(-0.08, 0.7 * sg), P.call(-0.64, 0.7 * sg), Pal.GLOW.lerp(WING, 0.45))
		_ln(b, P.call(-0.36, 0.9 * sg), P.call(-0.74, 0.9 * sg), WING.lerp(Pal.INK, 0.4))
		var on: bool = (frame % 4 < 2) == (sg < 0.0)
		_px(b, P.call(-0.62, 1.06 * sg), Pal.GLOW.lerp(Pal.WHITE, 0.3) if on else WING.lerp(Pal.INK, 0.3))
	# the hull: a blunt prow, broad amidships
	ArtMission.lit_poly(b, c, r, dir, nrm, [P.call(1.1, 0.2), P.call(0.55, 0.42), P.call(0.2, 0.56), P.call(-0.7, 0.56), P.call(-0.95, 0.4),
		P.call(-0.95, -0.4), P.call(-0.7, -0.56), P.call(0.2, -0.56), P.call(0.55, -0.42), P.call(1.1, -0.2)], hull, 0.0, 0.62, -0.95, 1.1)
	# plating seams fore and aft of the core
	for u in [0.52, -0.72]:
		_ln(b, P.call(u, -0.36), P.call(u, 0.36), hull.lerp(Pal.INK, 0.35))
	# the signal dish, a pale arc across the prow
	var dish := Pal.GLOW.lerp(Pal.WHITE, 0.6) if charge else Pal.FROST.lerp(Pal.STEEL, 0.35)
	for i in range(-5, 6):
		var v := i * 0.09
		_px(b, P.call(1.12 - v * v * 1.3, v), dish)
	_px(b, P.call(0.86, 0.0), Pal.SYNC if not charge else Pal.WHITE)
	if charge:
		var mz: Vector2 = P.call(1.28, 0.0)
		b.circ(mz.x, mz.y, 1.6, Pal.GLOW)
		_px(b, mz, Pal.WHITE)
	# the reactor well and its core
	var cc: Vector2 = P.call(-0.1, 0.0)
	b.circ(cc.x, cc.y, r * 0.5, Pal.INK2)
	if plates > 0:
		b.circ(cc.x, cc.y, r * (0.24 + 0.2 * k), Pal.GLOW)
		b.circ(cc.x, cc.y, r * (0.1 + 0.16 * k + (0.04 if frame % 2 == 0 else 0.0)), Pal.GLOW.lerp(Pal.WHITE, 0.75))
	# two shutters: meeting over the core, or slid out over the flanks
	for sg in [-1.0, 1.0]:
		var v0 := 0.03 + 0.5 * k
		var v1 := v0 + 0.44 - 0.16 * k
		ArtMission.lit_poly(b, c, r, dir, nrm, [P.call(0.36, v0 * sg), P.call(0.28, v1 * sg), P.call(-0.48, v1 * sg), P.call(-0.56, v0 * sg)], hull.lerp(Pal.STEEL, 0.5), (v0 + v1) / 2.0 * sg, 0.34, -0.56, 0.36)
	if plates == 0:
		_ln(b, P.call(0.34, 0.0), P.call(-0.54, 0.0), Pal.INK2)
	b.outline()
	return b
