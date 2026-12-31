class_name ArtMission
## Planets, threats and space. Planets are lit spheres in four bands with a
## surface pattern sampled in 3D (so rotation frames wrap seamlessly). The base
## drones are the Academy sim pod's training holograms (drone()); each planet
## draws its own enemies through its roster (data/enemy_rosters.json). Enemies
## never have big eyes: heading shows in the silhouette, lights and trails.

const PLANET_FRAMES := 32


static func _n3(x: float, y: float, z: float, s: float, seed: float) -> float:
	return Pal.noise(x * s * 9.0 + z * s * 6.0 + seed, y * s * 9.0 - z * s * 4.0, seed * 0.7) * 0.65 \
		+ Pal.noise(z * s * 13.0 - x * s * 5.0, y * s * 13.0 + x * s * 3.0 + seed, seed + 3.0) * 0.35


static func planet(key: String, d: int, frame: int) -> PixBuf:
	if key == SIM_GLOBE:
		return sim_globe(d, frame)
	var b := PixBuf.new(d + 4, d + 4)
	var r := d / 2.0
	var c0 := Vector2(b.w / 2.0, b.h / 2.0)
	var rot := float(frame) / PLANET_FRAMES * TAU
	var L := Vector3(-0.6, -0.55, 0.58).normalized()
	var atmo := _atmo(key)
	for py in b.h:
		for px in b.w:
			var dx := (px + 0.5 - c0.x) / r
			var dy := (py + 0.5 - c0.y) / r
			var dd := dx * dx + dy * dy
			if dd > 1.0:
				if dd < 1.0 + 3.2 / r and atmo.a > 0.0 and dx < 0.3 and dy < 0.3:
					b.pset(px, py, Color(atmo, 1.0))
				continue
			var nz := sqrt(1.0 - dd)
			var n := Vector3(dx, dy, nz)
			# rotate the surface around the vertical axis
			var sx := dx * cos(rot) + nz * sin(rot)
			var sz := -dx * sin(rot) + nz * cos(rot)
			var col := _surface(key, sx, dy, sz, frame)
			var l := n.dot(L)
			var c := Pal.band(col, l)
			if l < -0.55:
				c = Pal.deep(col).lerp(Pal.INK, 0.35)
			b.img.set_pixel(px, py, c)
	b.outline()
	return b


static func _atmo(key: String) -> Color:
	match key:
		"green_planet": return Pal.SKY.lerp(Pal.SYNC, 0.3)
		"cold_planet": return Pal.FROST
		"hot_planet": return Pal.EMBER.lerp(Pal.ROSE, 0.3)
		"tempestris_planet": return Pal.LILAC.lerp(Pal.SKY, 0.3)
		"viscera_nova_planet": return Pal.ROSE.lerp(Pal.PINK, 0.3)
		"umbra_vacua_planet": return Pal.VOID.lerp(Pal.PLUM, 0.5)
		"metal_planet": return Pal.SYNC.lerp(Pal.STEEL, 0.5)
	return Color(0, 0, 0, 0)


static func _surface(key: String, x: float, y: float, z: float, frame: int) -> Color:
	match key:
		"cold_planet":
			var n := _n3(x, y, z, 1.0, 5.0)
			var c := Pal.FROST if n > -0.1 else Pal.SKY.lerp(Pal.FROST, 0.4)
			if absf(_n3(x, y, z, 2.2, 9.0)) < 0.05:
				c = Pal.STEEL.lerp(Pal.BLUE, 0.4)
			if absf(y) > 0.75:
				c = Pal.WHITE
			return c
		"hot_planet":
			var n := _n3(x, y, z, 1.4, 2.0)
			var c := Pal.BARK.lerp(Pal.INK2, 0.4)
			if n > 0.3:
				c = Pal.WOOD.lerp(Pal.INK2, 0.3)
			var crack := absf(_n3(x, y, z, 1.8, 7.0))
			if crack < 0.06:
				c = Pal.EMBER
			elif crack < 0.11:
				c = Pal.ORANGE.lerp(Pal.RED, 0.4)
			return c
		"metal_planet":
			var lat := asin(clampf(y, -1.0, 1.0))
			var lon := atan2(x, z)
			var c := Pal.STEEL.lerp(Pal.SLATE, 0.3)
			if fmod(absf(lat) * 5.0, 1.0) < 0.12 or fmod(lon * 2.4 + 20.0, 1.0) < 0.1:
				c = Pal.SLATE.lerp(Pal.NAVY, 0.4)
			if Pal.hash2(int(lat * 12.0 + 30), int(lon * 9.0 + 40), 3) > 0.9:
				c = Pal.SYNC
			return c
		"tempestris_planet":
			var band_v := sin(y * 9.0 + _n3(x, y, z, 1.2, 4.0) * 2.5)
			var c := Pal.LILAC if band_v > 0.3 else (Pal.PURPLE if band_v > -0.4 else Pal.SKY.lerp(Pal.LILAC, 0.5))
			var eye := Vector3(x, y, z).distance_to(Vector3(0.5, 0.25, 0.83))
			if eye < 0.22:
				c = Pal.WHITE.lerp(Pal.LILAC, eye * 3.0)
			return c
		"viscera_nova_planet":
			var n := _n3(x, y, z, 1.6, 6.0)
			var c := Pal.ROSE.lerp(Pal.PINK, 0.4) if n > 0.0 else Pal.ROSE.lerp(Pal.PLUM, 0.3)
			var vein := absf(_n3(x, y, z, 2.4, 11.0 + sin(frame * 0.4) * 0.15))
			if vein < 0.045:
				c = Pal.BLOOD
			elif n > 0.55:
				c = Pal.PEACH.lerp(Pal.PINK, 0.4)
			return c
		"umbra_vacua_planet":
			var n := _n3(x, y, z, 1.0, 13.0)
			var c := Pal.INK2.lerp(Pal.PLUM, 0.3) if n > 0.0 else Pal.INK2.lerp(Pal.INK, 0.4)
			if absf(n) < 0.03:
				c = Pal.VOID.lerp(Pal.INK2, 0.5)
			return c
	# green_planet: Terra Virex
	var n := _n3(x, y, z, 1.1, 1.0)
	var c := Pal.BLUE.lerp(Pal.WATER, 0.35)
	if n > 0.12:
		c = Pal.SAGE if n < 0.4 else Pal.GRASS
		if n > 0.62:
			c = Pal.DIRT.lerp(Pal.SAGE, 0.3)
	elif n > 0.05:
		c = Pal.SKY.lerp(Pal.BLUE, 0.3)
	# Patchy polar ice: only where the noise allows, so the poles never read as stripes.
	if absf(y) > 0.8 and _n3(x, y, z, 2.6, 31.0) > 0.25:
		c = Pal.FROST
	var cloud := _n3(x + 0.3, y, z, 1.8, 20.0)
	if cloud > 0.48:
		c = Pal.WHITE.lerp(c, 0.25)
	return c


# ---------------------------------------------------------------- threats --

static func sprite_size(kind: String, logical_size: float) -> int:
	var d := int(round(logical_size * 0.37 * 1.45))
	if kind == "asteroid":
		# the big drifting rocks go past the ships' size limit
		return clampi(int(round(logical_size * 0.37 * 1.5)), 8, 32)
	return clampi(d, 8, 22)


const HOLO := Color("5fb7bf")
const HOLO_D := Color("2f6f7a")
const HOLO_EDGE := Color("e2f7f3")
## Sim hazards (the boulders you block) are amber, so block-only threats
## never read as the cyan drones you shoot.
const HOLO_ROCK := Color("c08a48")
const HOLO_ROCK_D := Color("7a5232")


static func drone(kind: String, d: int, look: int, frame: int) -> PixBuf:
	if kind.begins_with(NEON):
		# the sim pod's drill drones: a neon outline only (Mission.training)
		return neon_outline(drone(kind.trim_prefix(NEON), d, look, frame), NEON_DRONE)
	## look: the heading the drone noses toward, in whole degrees (0 = right,
	## 90 = down, ...), so it faces the planet exactly.
	## The base kinds are the Academy sim pod's training holograms, and what
	## a planet shows until its roster (data/enemy_rosters.json) has its own
	## art: lit cyan sim solids with a scanline flicker and a bright leading
	## edge for their heading. No eyes.
	var pad := 4
	var b := PixBuf.new(d + pad * 2, d + pad * 2)
	var c := Vector2(b.w / 2.0, b.h / 2.0)
	var r := d / 2.0
	var dir := Vector2.from_angle(deg_to_rad(look))
	var nrm := Vector2(-dir.y, dir.x)
	var f := float(frame % 2)
	var P := func(u: float, v: float) -> Vector2: return c + dir * (u * r) + nrm * (v * r)
	if kind.begins_with("virex_"):
		return ArtEnemyTerra.drone(kind, d, look, frame)
	## bright pixels drawn after the lighting: the leading edge
	var lead: Array = []
	match kind:
		"drone_fast":
			# a dart: a long nose and a swept tail
			b.poly([P.call(1.1, 0.0), P.call(-0.15, 0.6), P.call(-0.95, 0.55), P.call(-0.5, 0.0), P.call(-0.95, -0.55), P.call(-0.15, -0.6)], HOLO)
			b.line(_xi(P.call(-0.45, 0.0)), _yi(P.call(-0.45, 0.0)), _xi(P.call(0.3, 0.0)), _yi(P.call(0.3, 0.0)), HOLO_D)
			lead = [[P.call(1.0, 0.0), P.call(0.55, 0.0)]]
		"drone_tank":
			# a heavy block, armour seams across it, its whole front face lit
			b.poly([P.call(0.85, 0.42), P.call(0.42, 0.92), P.call(-0.42, 0.92), P.call(-0.88, 0.42), P.call(-0.88, -0.42), P.call(-0.42, -0.92), P.call(0.42, -0.92), P.call(0.85, -0.42)], HOLO)
			for u in [0.15, -0.42]:
				var a0: Vector2 = P.call(u, -0.8)
				var a1: Vector2 = P.call(u, 0.8)
				b.line(_xi(a0), _yi(a0), _xi(a1), _yi(a1), HOLO_D)
			# the lit front face: a bright bar across the whole front
			lead = [[P.call(0.78, -0.42), P.call(0.78, 0.42)], [P.call(0.66, -0.5), P.call(0.66, 0.5)]]
		"charger_drone":
			# a wedge: an arrowhead with a notched back
			b.poly([P.call(1.15, 0.0), P.call(-0.7, 0.88), P.call(-0.3, 0.0), P.call(-0.7, -0.88)], HOLO)
			b.line(_xi(P.call(-0.2, 0.0)), _yi(P.call(-0.2, 0.0)), _xi(P.call(0.6, 0.0)), _yi(P.call(0.6, 0.0)), HOLO_D)
			lead = [[P.call(1.05, 0.0), P.call(0.45, 0.38)], [P.call(1.05, 0.0), P.call(0.45, -0.38)]]
		"drone_shifter":
			# a diamond with side marks: it slides across lanes
			b.poly([P.call(1.0, 0.0), P.call(0.0, 0.72), P.call(-0.85, 0.0), P.call(0.0, -0.72)], HOLO)
			b.ell(c.x, c.y, r * 0.25, r * 0.25, HOLO_D)
			lead = [P.call(0.9, 0.0), P.call(0.72, 0.0), P.call(0.0, 0.95 + f * 0.12), P.call(0.0, -0.95 - f * 0.12)]
		"drone_sine":
			# a ribbon: a small head and a band that weaves behind it
			var prev: Vector2 = P.call(0.35, 0.0)
			for k in 5:
				var u := 0.2 - k * 0.3
				var q: Vector2 = P.call(u, sin(k * 1.3 + f * PI) * 0.38 * (k / 4.0 + 0.3))
				b.cap(prev.x, prev.y, q.x, q.y, maxf(0.7, r * (0.3 - k * 0.04)), HOLO if k % 2 == 0 else HOLO_D)
				prev = q
			var hd: Vector2 = P.call(0.45, 0.0)
			b.ell(hd.x, hd.y, r * 0.45, r * 0.42, HOLO)
			lead = [P.call(0.85, 0.0), P.call(0.7, 0.0)]
		"circle_shooter_drone":
			# a ring turret: a square hub, a barrel on the planet, ring lights
			b.ell(c.x, c.y, r, r, HOLO)
			b.ell(c.x, c.y, r * 0.66, r * 0.66, HOLO_D)
			b.poly([P.call(0.36, 0.36), P.call(-0.36, 0.36), P.call(-0.36, -0.36), P.call(0.36, -0.36)], HOLO)
			var tip: Vector2 = P.call(1.15, 0.0)
			b.cap(c.x, c.y, tip.x, tip.y, maxf(1.0, r * 0.14), HOLO)
			lead = [P.call(1.12, 0.0)]
			for k in 6:
				if k % 2 == int(f):
					var a := k * TAU / 6.0 + 0.5
					lead.append(c + Vector2(cos(a), sin(a)) * r * 0.83)
		"strafer_drone":
			# a long slab that flies past side-on, its nose lit
			b.poly([P.call(1.15, 0.0), P.call(0.7, 0.4), P.call(-0.9, 0.46), P.call(-1.1, 0.25), P.call(-1.1, -0.25), P.call(-0.9, -0.46), P.call(0.7, -0.4)], HOLO)
			b.ell(c.x, c.y, r * 0.34, r * 0.34, HOLO_D)
			lead = [[P.call(1.05, 0.0), P.call(0.7, 0.32)], [P.call(1.05, 0.0), P.call(0.7, -0.32)]]
		"strafer_drone_gun", "strafer_drone_gun_charge":
			# its turret: a barrel on the planet
			var gt: Vector2 = P.call(0.85, 0.0)
			b.cap(c.x, c.y, gt.x, gt.y, maxf(1.0, r * 0.13), HOLO)
			lead = [P.call(0.85, 0.0)]
			if kind.ends_with("_charge"):
				lead = [P.call(0.85, 0.0), P.call(1.0, 0.0), P.call(0.9, 0.16), P.call(0.9, -0.16)]
		"spiral_drone", "spiral_drone_ccw":
			# a rotor: three blades swept back against the spin, so which way
			# it turns shows in the shape (and steps that way each frame)
			var s := -1.0 if kind == "spiral_drone_ccw" else 1.0
			for k in 3:
				var a0 := k * TAU / 3.0 + f * 0.35 * s
				var prev := c
				for j in 5:
					var t := (j + 1) / 5.0
					var a := a0 - s * 1.0 * t * t
					var q := c + Vector2(cos(a), sin(a)) * r * (0.25 + t * 0.72)
					b.cap(prev.x, prev.y, q.x, q.y, maxf(0.6, r * (0.24 - t * 0.12)), HOLO)
					prev = q
				lead.append(c + Vector2(cos(a0 - s * 0.2), sin(a0 - s * 0.2)) * r * 0.55)
			b.ell(c.x, c.y, r * 0.36, r * 0.36, HOLO_D)

		"aegis_drone":
			# an Aegis Relay bay ship: a stubby armoured gunmetal hull with
			# twin engine pods down its flanks, a canopy at the bow and engine
			# glows at the stern; it noses at the planet (dir). Lit like the
			# warship: each part a rounded body in the four house bands.
			var hull := Pal.STEEL.lerp(Pal.SLATE, 0.55)
			var l3 := PixBuf.LIGHT.normalized()
			# fills a polygon shaded as a rounded body: curved across (nrm)
			# about centre v0, and bevelled at its fore and aft ends
			var lit := func(pts: Array, cc: Color, v0: float, half_w: float, u0: float, u1: float) -> void:
				var mn := Vector2(INF, INF)
				var mx := Vector2(-INF, -INF)
				for q in pts:
					mn = mn.min(q)
					mx = mx.max(q)
				for py in range(maxi(0, floori(mn.y)), mini(b.h, ceili(mx.y) + 1)):
					for px in range(maxi(0, floori(mn.x)), mini(b.w, ceili(mx.x) + 1)):
						if PixBuf._inside(pts, px + 0.5, py + 0.5):
							var o := Vector2(px + 0.5, py + 0.5) - c
							var sv := clampf((o.dot(nrm) / r - v0) / half_w, -1.0, 1.0)
							var su := o.dot(dir) / r
							var bev := clampf((su - u1 + 0.3) / 0.3, 0.0, 1.0) - clampf((u0 + 0.3 - su) / 0.3, 0.0, 1.0)
							var n3 := Vector3(nrm.x * sv * 0.8 + dir.x * bev * 0.5, nrm.y * sv * 0.8 + dir.y * bev * 0.5, 1.0).normalized()
							b.img.set_pixel(px, py, Pal.band(cc, n3.dot(l3) * 1.25 - 0.05))
			# sleek: a long tapered needle with slim nacelles flush to its
			# flanks, swept fins at the stern, engine glows behind
			for sgn in [-1.0, 1.0]:
				var g: Vector2 = P.call(-1.02 - 0.14 * f, 0.36 * sgn)
				b.rect(g.x - 0.5, g.y - 0.5, 1.5, 1.5, Pal.GLOW.lerp(Pal.WHITE, 0.35 if f == 0.0 else 0.0))
			for sgn in [-1.0, 1.0]:
				# a swept fin off the stern
				b.poly([P.call(-0.45, 0.3 * sgn), P.call(-0.95, 0.62 * sgn), P.call(-0.8, 0.3 * sgn)], Pal.deep(hull))
				# the nacelle, tapered to a point at the front
				lit.call([P.call(0.2, 0.3 * sgn), P.call(-0.92, 0.24 * sgn), P.call(-0.92, 0.48 * sgn), P.call(-0.3, 0.46 * sgn)], hull.lerp(Pal.SLATE, 0.3), 0.36 * sgn, 0.3, -0.92, 0.2)
				var nz: Vector2 = P.call(-0.9, 0.36 * sgn)
				b.pset(int(round(nz.x)), int(round(nz.y)), Pal.STEEL.lerp(Pal.WHITE, 0.3))
			# the hull: a needle from a sharp nose to a squared stern
			var hp := [P.call(1.15, 0.0), P.call(0.5, 0.16), P.call(-0.3, 0.26), P.call(-0.9, 0.2), P.call(-0.9, -0.2), P.call(-0.3, -0.26), P.call(0.5, -0.16)]
			lit.call(hp, hull, 0.0, 0.5, -0.9, 1.15)
			# a bright spine line and a seam
			var s0: Vector2 = P.call(-0.75, 0.0)
			var s1: Vector2 = P.call(0.3, 0.0)
			b.line(int(round(s0.x)), int(round(s0.y)), int(round(s1.x)), int(round(s1.y)), Pal.hi(hull))
			var a0: Vector2 = P.call(-0.35, -0.2)
			var a1: Vector2 = P.call(-0.35, 0.2)
			b.line(int(round(a0.x)), int(round(a0.y)), int(round(a1.x)), int(round(a1.y)), Pal.shade(hull))
			# the canopy, set forward on the needle
			var ck: Vector2 = P.call(0.5, 0.0)
			b.rect(ck.x - 0.5, ck.y - 0.5, 1.5, 1.5, Pal.NAVY.lerp(Pal.INK, 0.2))
			b.pset(int(round(ck.x)), int(round(ck.y)), Pal.FROST)
			# running lights on the fin tips, blinking in turn
			for sgn in [-1.0, 1.0]:
				var pt: Vector2 = P.call(-0.92, 0.6 * sgn)
				var on := (int(f) + (1 if sgn > 0 else 0)) % 2 == 0
				b.pset(int(round(pt.x)), int(round(pt.y)), Pal.GLOW if on else Pal.SLATE)
			b.outline()
			return b
		_:
			# drone_basic: a teardrop target drone, its nose on the planet and
			# a tail bar across its back
			var t0: Vector2 = P.call(-0.75, -0.72)
			var t1: Vector2 = P.call(-0.75, 0.72)
			b.cap(t0.x, t0.y, t1.x, t1.y, maxf(0.8, r * 0.16), HOLO_D)
			b.ell(c.x - dir.x * r * 0.1, c.y - dir.y * r * 0.1, r * 0.66, r * 0.66, HOLO)
			b.poly([P.call(1.15, 0.0), P.call(0.25, 0.62), P.call(0.25, -0.62)], HOLO)
			lead = [[P.call(0.6, 0.0), P.call(1.05, 0.0)]]
	_holo_finish(b, c, r, frame, lead)
	return b


static func lit_poly(b: PixBuf, c: Vector2, r: float, dir: Vector2, nrm: Vector2, pts: Array, cc: Color, v0: float, half_w: float, u0: float, u1: float) -> void:
	## Fills a polygon shaded as a rounded body (the Aegis bay-ship lighting,
	## for planet enemies): curved across nrm about centre v0 (half width
	## half_w, in units of r), bevelled at its fore (u1) and aft (u0) ends
	## along dir, in the four house bands.
	var l3 := PixBuf.LIGHT.normalized()
	var mn := Vector2(INF, INF)
	var mx := Vector2(-INF, -INF)
	for q in pts:
		mn = mn.min(q)
		mx = mx.max(q)
	for py in range(maxi(0, floori(mn.y)), mini(b.h, ceili(mx.y) + 1)):
		for px in range(maxi(0, floori(mn.x)), mini(b.w, ceili(mx.x) + 1)):
			if PixBuf._inside(pts, px + 0.5, py + 0.5):
				var o := Vector2(px + 0.5, py + 0.5) - c
				var sv := clampf((o.dot(nrm) / r - v0) / half_w, -1.0, 1.0)
				var su := o.dot(dir) / r
				var bev := clampf((su - u1 + 0.3) / 0.3, 0.0, 1.0) - clampf((u0 + 0.3 - su) / 0.3, 0.0, 1.0)
				var n3 := Vector3(nrm.x * sv * 0.8 + dir.x * bev * 0.5, nrm.y * sv * 0.8 + dir.y * bev * 0.5, 1.0).normalized()
				b.img.set_pixel(px, py, Pal.band(cc, n3.dot(l3) * 1.25 - 0.05))


static func _xi(p: Vector2) -> int:
	return int(round(p.x))


static func _yi(p: Vector2) -> int:
	return int(round(p.y))


static func _holo_finish(b: PixBuf, c: Vector2, r: float, frame: int, lead: Array, edge: Color = HOLO_EDGE) -> void:
	## Lights a sim hologram as one dome from the top left (each part keeps
	## its own colour's bands, short of the highlight), runs scanlines down it that step each
	## frame, lights the leading-edge pixels, then the house outline.
	var l3 := PixBuf.LIGHT.normalized()
	b.recolor(func(x: int, y: int, col: Color) -> Color:
		var nx := clampf((x + 0.5 - c.x) / (r * 1.15), -1.0, 1.0)
		var ny := clampf((y + 0.5 - c.y) / (r * 1.15), -1.0, 1.0)
		var nz := sqrt(maxf(0.0, 1.0 - nx * nx - ny * ny))
		# no highlight band: the brightest pixels are the leading edge
		var o := Pal.band(col, minf(0.7, Vector3(nx, ny, nz).dot(l3) * 1.2 + 0.1))
		if (y + frame) % 3 == 0:
			o = o.lerp(Pal.NAVY, 0.3)
		return o)
	## lead: pixels (Vector2) and bars ([from, to]), drawn only on the body
	for q in lead:
		var pts: Array = [q]
		if q is Array:
			pts = []
			var n := maxi(1, int(ceil((q[1] as Vector2).distance_to(q[0]))))
			for i in n + 1:
				pts.append((q[0] as Vector2).lerp(q[1], float(i) / n))
		for p in pts:
			var px := int(round(p.x))
			var py := int(round(p.y))
			if b.solid(px, py):
				b.pset(px, py, edge)
	b.outline()


static func boss(art: Dictionary, col: Color, d: int, look: int, frame: int, open: bool) -> PixBuf:
	## A boss body drawn from data: shape (orb | relay | colossus | crucible |
	## cyclone | heart | eye | mirror), a ring of `nodes` that turns with the
	## frame, `spikes` around the rim, and a big eye on the planet. When the
	## boss is shut (can't be hurt) the eye is lidded and the rim armoured.
	if str(art.get("shape", "")) == "warship":
		return warship(art, col, d, look * 2, frame, open)
	var pad := 6
	var b := PixBuf.new(d + pad * 2, d + pad * 2)
	var c := Vector2(b.w / 2.0, b.h / 2.0)
	var r := d / 2.0
	var dir := Vector2.from_angle(look * TAU / 8.0)
	var shape := str(art.get("shape", "orb"))
	var spin := frame * TAU / 16.0
	var body := col
	var nodes := int(art.get("nodes", 0))
	var spikes := int(art.get("spikes", 0))
	for k in spikes:
		var a := k * TAU / spikes + (spin * 0.5 if shape == "crucible" else 0.0)
		var tip := c + Vector2.from_angle(a) * r * (1.12 + (0.08 if (k + frame) % 2 == 0 and shape == "crucible" else 0.0))
		var s1 := c + Vector2.from_angle(a - 0.22) * r * 0.75
		var s2 := c + Vector2.from_angle(a + 0.22) * r * 0.75
		b.tri(s1.x, s1.y, s2.x, s2.y, tip.x, tip.y, Pal.shade(body) if shape != "crucible" else Pal.EMBER.lerp(Pal.LEMON, 0.3))
	match shape:
		"relay":
			b.ball(c.x, c.y, r * 0.62, r * 0.62, body)
			for k in 4:
				var a := k * TAU / 4.0 + PI / 4.0
				var e := c + Vector2.from_angle(a) * r * 0.95
				b.cap(c.x, c.y, e.x, e.y, 1.0, Pal.SLATE)
				b.rect(e.x - 3, e.y - 1.5, 6, 3, Pal.STEEL.lerp(Pal.SKY, 0.3))
		"colossus":
			b.ball(c.x, c.y + r * 0.1, r * 0.95, r * 0.8, Pal.shade(body))
			b.ball(c.x, c.y - r * 0.05, r * 0.85, r * 0.72, body)
			for k in 5:
				var x := c.x - r * 0.6 + k * r * 0.3
				b.tri(x - 2, c.y - r * 0.5, x + 2, c.y - r * 0.5, x, c.y - r * (0.95 + 0.1 * (k % 2)), Pal.FROST)
		"cyclone":
			b.ball(c.x, c.y, r * 0.8, r * 0.8, Pal.shade(body))
			for k in 40:
				var t := k / 40.0
				for arm in 3:
					var a := spin + arm * TAU / 3.0 + t * TAU * 0.9
					b.pset(int(c.x + cos(a) * r * (0.2 + t * 0.75)), int(c.y + sin(a) * r * (0.2 + t * 0.75)), Pal.hi(body))
		"heart":
			for k in 5:
				var a := k * TAU / 5.0 + sin(spin + k) * 0.1
				var p := c + Vector2.from_angle(a) * r * 0.42
				b.ball(p.x, p.y, r * 0.5, r * 0.5, Pal.shade(body) if k % 2 == 0 else body)
			b.ball(c.x, c.y, r * (0.62 + 0.04 * (frame % 2)), r * (0.62 + 0.04 * (frame % 2)), body)
		"eye":
			b.ball(c.x, c.y, r * 0.95, r * 0.75, Pal.INK2.lerp(body, 0.3))
		"mirror":
			b.ball(c.x, c.y, r * 0.7, r * 0.7, Pal.STEEL.lerp(body, 0.4))
			var back := -dir
			for k in 9:
				var a := back.angle() + (k - 4) * 0.22
				b.rect(c.x + cos(a) * r * 0.92 - 1, c.y + sin(a) * r * 0.92 - 1, 2.5, 2.5, Pal.SYNC)
		_:
			b.ball(c.x, c.y, r * 0.85, r * 0.85, body)
	for k in nodes:
		var a := k * TAU / nodes + spin
		var p := c + Vector2.from_angle(a) * r * 0.95
		b.ball(p.x, p.y, maxf(2.0, r * 0.16), maxf(2.0, r * 0.16), Pal.SYNC if k % 2 == 0 else Pal.hi(body))
	# the eye, on the planet
	var eye_r := maxf(3.0, r * (0.42 if shape == "eye" else 0.3))
	var ec := c + dir * r * 0.18
	if open:
		b.circ(ec.x, ec.y, eye_r, Pal.WHITE)
		var pc := ec + dir * eye_r * 0.4
		b.circ(pc.x, pc.y, eye_r * 0.55, Pal.BLOOD)
		b.circ(pc.x, pc.y, eye_r * 0.25, Pal.INK)
		b.pset(int(ec.x - eye_r * 0.4), int(ec.y - eye_r * 0.5), Pal.WHITE)
	else:
		# shut: a lid and an armour band across the eye
		b.circ(ec.x, ec.y, eye_r, Pal.deep(body))
		b.rect(ec.x - eye_r, ec.y - 1, eye_r * 2, 2, Pal.STEEL.lerp(Pal.INK, 0.3))
	b.outline()
	return b


## Headings a warship is drawn at (its sprite is drawn fresh per heading, not
## rotated, so the pixels stay crisp).
const SHIP_HEADINGS := 16


static func warship(art: Dictionary, col: Color, d: int, heading: int, frame: int, open: bool, dmg: int = 0, pose: Dictionary = {}) -> PixBuf:
	## A long warship seen from above, nose along `heading` (0..SHIP_HEADINGS-1,
	## 0 = pointing right, clockwise). d is the hull length in pixels. Terra
	## Virex's Aegis Relay: a colony defence relay refitted as a gunship, a
	## green-and-steel armoured hull with a relay dish at the bow, solar wings,
	## hangar bays down both flanks, a reactor core amidships behind armour
	## shutters (open = shutters apart and the core blazing) and a bank of
	## three green engines at the stern.
	## pose (all 0..1, the transform poses later phases use):
	##   wings (folded..spread), bays (shut..open), dish (stowed..raised).
	## dmg 0..2: scorch, then torn panels and a broken wing.
	var pad := 8
	var sz := int(ceil(d * 1.02)) + pad * 2
	var b := PixBuf.new(sz, sz)
	var c := Vector2(sz / 2.0, sz / 2.0)
	var ang := heading * TAU / SHIP_HEADINGS
	var fwd := Vector2.from_angle(ang)
	var side := fwd.orthogonal()
	var L := float(d)
	var P := func(u: float, v: float) -> Vector2: return c + fwd * (u * L) + side * (v * L)
	var wings := clampf(float(pose.get("wings", art.get("wings", 1.0))), 0.0, 1.0)
	var bays := clampf(float(pose.get("bays", 0.0)), 0.0, 1.0)
	var dish := clampf(float(pose.get("dish", 1.0)), 0.0, 1.0)
	var hull := col
	var trim := Pal.STEEL
	# gunmetal grays, with Virex green kept to the running lights and glows
	var panel := Pal.SLATE.lerp(Pal.STEEL, 0.35)
	var light := Pal.GLOW.lerp(Pal.FROST, 0.55)
	var l3 := PixBuf.LIGHT.normalized()
	# a filled polygon lit like a long rounded hull: the normal tilts across
	# the ship (side axis), so one flank catches the light and the other falls
	# into shade, in the four house bands
	var lit := func(pts: Array, cc: Color, half_w: float, centre: Vector2) -> void:
		var mn := Vector2(INF, INF)
		var mx := Vector2(-INF, -INF)
		for p in pts:
			mn = mn.min(p)
			mx = mx.max(p)
		for py in range(maxi(0, floori(mn.y)), mini(b.h, ceili(mx.y) + 1)):
			for px in range(maxi(0, floori(mn.x)), mini(b.w, ceili(mx.x) + 1)):
				if PixBuf._inside(pts, px + 0.5, py + 0.5):
					var s := clampf((Vector2(px + 0.5, py + 0.5) - centre).dot(side) / maxf(0.5, half_w), -1.0, 1.0)
					var n := Vector3(side.x * s, side.y * s, sqrt(maxf(0.0, 1.0 - s * s)))
					b.img.set_pixel(px, py, Pal.band(cc, n.dot(l3) + 0.15))
	var poly := func(pts: Array, cc: Color) -> void: b.poly(pts, cc)
	var quad := func(u0: float, u1: float, v0: float, v1: float) -> Array:
		return [P.call(u0, v0), P.call(u1, v0), P.call(u1, v1), P.call(u0, v1)]
	# engine flames first, so the hull sits over them
	var flick: float = [0.0, 0.05, 0.02, 0.07][frame % 4]
	for v in [-0.13, 0.0, 0.13]:
		var fl: float = 0.1 + flick + (0.03 if v == 0.0 else 0.0)
		poly.call([P.call(-0.44, v - 0.045), P.call(-0.44, v + 0.045), P.call(-0.44 - fl, v)], light.lerp(Pal.WHITE, 0.15))
		poly.call([P.call(-0.44, v - 0.022), P.call(-0.44, v + 0.022), P.call(-0.44 - fl * 0.6, v)], Pal.WHITE)
	# solar wings: a long panel each side, spread or folded against the hull
	for sgn in [-1.0, 1.0]:
		if dmg >= 2 and sgn > 0.0:
			# the starboard wing is shot to a stump
			var stub := [P.call(-0.2, 0.1 * sgn), P.call(0.06, 0.1 * sgn), P.call(0.02, 0.2 * sgn), P.call(-0.14, 0.24 * sgn)]
			poly.call(stub, panel.lerp(Pal.INK, 0.3))
			continue
		# swept back like a gunship's, not square like a satellite's
		# kept inside the bow shield's dome (Boss.FrontShield, radius 0.6)
		var reach := lerpf(0.14, 0.27, wings)
		var root_u0 := -0.26
		var root_u1 := 0.04
		var tip_u0 := lerpf(-0.24, -0.38, wings)
		var tip_u1 := lerpf(-0.02, -0.2, wings)
		var w_pts := [P.call(root_u0, 0.1 * sgn), P.call(root_u1, 0.1 * sgn), P.call(tip_u1, reach * sgn), P.call(tip_u0, reach * sgn)]
		poly.call(w_pts, panel)
		# the cell grid and a green running light at the tip
		if wings > 0.3:
			for k in range(1, 4):
				var t := k / 4.0
				var a: Vector2 = P.call(lerpf(root_u0, tip_u0, t), lerpf(0.1, reach, t) * sgn)
				var e: Vector2 = P.call(lerpf(root_u1, tip_u1, t), lerpf(0.1, reach, t) * sgn)
				b.line(int(a.x), int(a.y), int(e.x), int(e.y), Pal.SLATE.lerp(Pal.INK, 0.4))
			var spar_a: Vector2 = P.call((root_u0 + root_u1) * 0.5, 0.1 * sgn)
			var spar_e: Vector2 = P.call((tip_u0 + tip_u1) * 0.5, reach * sgn)
			b.line(int(spar_a.x), int(spar_a.y), int(spar_e.x), int(spar_e.y), trim.lerp(Pal.INK, 0.2))
		var tip: Vector2 = P.call((tip_u0 + tip_u1) * 0.5, reach * sgn)
		var blink := (frame + (1 if sgn > 0.0 else 3)) % 4 < 2
		b.rect(tip.x - 0.5, tip.y - 0.5, 1.5, 1.5, Pal.GLOW if blink else Pal.STEEL)
	# the engine block at the stern
	lit.call(quad.call(-0.46, -0.3, -0.19, 0.19), trim.lerp(hull, 0.3), 0.19 * L, P.call(-0.38, 0.0))
	for v in [-0.13, 0.0, 0.13]:
		var nz: Vector2 = P.call(-0.45, v)
		b.rect(nz.x - 1, nz.y - 1, 2.5, 2.5, light if frame % 2 == 0 else light.lerp(Pal.WHITE, 0.4))
	# the main hull: a long armoured hexagon tapering to the bow
	var hull_pts := [P.call(-0.34, -0.15), P.call(0.18, -0.13), P.call(0.36, -0.07), P.call(0.42, 0.0),
		P.call(0.36, 0.07), P.call(0.18, 0.13), P.call(-0.34, 0.15)]
	lit.call(hull_pts, hull, 0.15 * L, P.call(0.0, 0.0))
	# a steel keel plate down the spine and armour seams across it
	lit.call(quad.call(-0.3, 0.3, -0.035, 0.035), trim, 0.15 * L, P.call(0.0, 0.0))
	for u in [-0.2, 0.12, 0.26]:
		var s0: Vector2 = P.call(u, -0.12)
		var s1: Vector2 = P.call(u, 0.12)
		b.line(int(s0.x), int(s0.y), int(s1.x), int(s1.y), Pal.shade(hull))
	# hangar bays down both flanks: steel doors, or dark mouths lit green inside
	for sgn in [-1.0, 1.0]:
		for u in [-0.24, 0.1]:
			var door: Array = quad.call(u, u + 0.12, 0.075 * sgn, 0.15 * sgn)
			if bays > 0.5:
				poly.call(door, Pal.INK)
				# the launch lights inside, a green strip down the bay
				var l0: Vector2 = P.call(u + 0.02, 0.112 * sgn)
				var l1: Vector2 = P.call(u + 0.1, 0.112 * sgn)
				b.line(int(l0.x), int(l0.y), int(l1.x), int(l1.y), light if frame % 2 == 0 else light.lerp(Pal.INK, 0.3))
			else:
				poly.call(door, trim.lerp(Pal.INK, 0.15) if bays <= 0.0 else Pal.SLATE)
	# the bridge: a raised block forward of the core, its windows lit
	lit.call(quad.call(0.1, 0.22, -0.06, 0.06), trim.lerp(hull, 0.25), 0.06 * L, P.call(0.16, 0.0))
	for v in [-0.03, 0.0, 0.03]:
		var wp: Vector2 = P.call(0.2, v)
		b.pset(int(wp.x), int(wp.y), Pal.SYNC.lerp(Pal.WHITE, 0.3) if (frame + int(v * 100.0)) % 3 != 0 else Pal.SYNC)
	# twin relay prongs flanking the dish: the colony array's emitters, now guns
	for sgn in [-1.0, 1.0]:
		lit.call([P.call(0.26, 0.06 * sgn), P.call(0.46, 0.075 * sgn), P.call(0.46, 0.105 * sgn), P.call(0.26, 0.13 * sgn)], trim, 0.035 * L, P.call(0.36, 0.09 * sgn))
		var tipg: Vector2 = P.call(0.46, 0.09 * sgn)
		b.rect(tipg.x - 1, tipg.y - 1, 2.5, 2.5, light if frame % 2 == 0 else light.lerp(Pal.WHITE, 0.5))
	# the relay dish at the bow, on a short mast; stowed it folds flat
	var mast_u := 0.36 + 0.06 * dish
	var mast: Vector2 = P.call(mast_u, 0.0)
	var base: Vector2 = P.call(0.32, 0.0)
	b.cap(base.x, base.y, mast.x, mast.y, 0.8, trim)
	var dr := L * lerpf(0.05, 0.11, dish)
	var dc: Vector2 = P.call(mast_u + 0.02, 0.0)
	var drx := dr * lerpf(0.35, 0.55, dish)
	# a dish seen edge-on along the heading: an ellipse squashed along fwd
	var dish_pts := []
	for k in 14:
		var a := k * TAU / 14.0
		dish_pts.append(dc + fwd * cos(a) * drx + side * sin(a) * dr)
	lit.call(dish_pts, Pal.FROST, dr, dc)
	var emit: Vector2 = dc + fwd * drx * 0.6
	var pulse := frame % 4 == 0
	b.rect(emit.x - 1, emit.y - 1, 2.5, 2.5, Pal.WHITE if pulse else Pal.SYNC)
	# the reactor core amidships, under two armour shutters
	var core: Vector2 = P.call(-0.04, 0.0)
	var cr := L * 0.075
	if open:
		b.circ(core.x, core.y, cr + 1.0, light.lerp(Pal.INK, 0.2))
		b.ball(core.x, core.y, cr, cr, light.lerp(Pal.WHITE, 0.25 + 0.15 * (frame % 2)))
		b.circ(core.x, core.y, cr * 0.45, Pal.WHITE)
		# shutters slid wide to the flanks
		for sgn in [-1.0, 1.0]:
			lit.call(quad.call(-0.13, 0.05, (0.07 + 0.02) * sgn, 0.125 * sgn), trim, 0.15 * L, P.call(0.0, 0.0))
	else:
		b.circ(core.x, core.y, cr, Pal.deep(hull))
		for sgn in [-1.0, 1.0]:
			lit.call(quad.call(-0.13, 0.05, 0.004 * sgn, (cr / L + 0.02) * sgn), trim.lerp(Pal.SLATE, 0.3), 0.15 * L, P.call(0.0, 0.0))
		var s0: Vector2 = P.call(-0.12, 0.0)
		var s1: Vector2 = P.call(0.04, 0.0)
		b.line(int(s0.x), int(s0.y), int(s1.x), int(s1.y), Pal.INK2)
		# a faint glow leaking at the seam
		var seam: Vector2 = P.call(-0.04, 0.0)
		b.pset(int(seam.x), int(seam.y), light.lerp(Pal.INK, 0.35))
	# battle damage: scorch blotches, then torn plating
	if dmg >= 1:
		for k in 7 + dmg * 5:
			var u := lerpf(-0.3, 0.32, Pal.hash2(k, 3, 17))
			var v := lerpf(-0.12, 0.12, Pal.hash2(k, 5, 23))
			var p: Vector2 = P.call(u, v)
			if b.solid(int(p.x), int(p.y)):
				b.pset(int(p.x), int(p.y), Pal.INK2.lerp(hull, 0.25))
				if dmg >= 2 and k % 3 == 0:
					b.pset(int(p.x) + 1, int(p.y), Pal.INK2)
					b.pset(int(p.x), int(p.y) + 1, Pal.EMBER.lerp(Pal.INK, 0.3))
	b.outline()
	return b


static func asteroid(d: int, v: int, frame: int) -> PixBuf:
	var rock := Pal.STONE.lerp(Pal.WOOD, 0.35)
	var b := PixBuf.new(d + 4, d + 4)
	var c := Vector2(b.w / 2.0, b.h / 2.0)
	var r := d / 2.0
	var pts := []
	for k in 9:
		var a := k * TAU / 9.0 + frame * TAU / 16.0
		var rr := r * (0.78 + Pal.hash2(k, v, 3) * 0.28)
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	b.poly(pts, rock)
	b.recolor(func(x: int, y: int, col: Color) -> Color:
		var nx := (x + 0.5 - c.x) / r
		var ny := (y + 0.5 - c.y) / r
		var l := -nx * 0.7 - ny * 0.7
		var o := Pal.band(rock, l * 1.2 + 0.2)
		if Pal.hash2(x + frame * 3, y, v) > 0.88:
			o = Pal.shade(o)
		return o)
	for k in 2:
		var a := frame * TAU / 16.0 + k * 2.4 + v
		var cp := c + Vector2(cos(a), sin(a)) * r * 0.35
		b.circ(cp.x, cp.y, maxf(1.0, r * 0.22), Pal.deep(rock))
	b.outline()
	return b


## Frames in one full turn of any hazard.
const HAZARD_FRAMES := 32


static func meteor(d: int, v: int, frame: int, rock: Color, vein: Color) -> PixBuf:
	## A lumpy, lopsided rock (variant v), one of HAZARD_FRAMES steps round a
	## full turn. Outline, craters and mineral patches are all fixed to the
	## rock and turn with it; the light stays top left.
	var b := PixBuf.new(d + 4, d + 4)
	var c := Vector2(b.w / 2.0, b.h / 2.0)
	var r := d / 2.0
	var turn := frame * TAU / HAZARD_FRAMES
	var h := func(k: int) -> float: return Pal.hash2(k, v, 17)
	var long: float = 0.10 + 0.10 * h.call(1)
	# bites taken out of the edge: [angle, half width, depth]
	var bites := []
	for k in 2:
		bites.append([TAU * (h.call(10 + k) * 0.35 + k * 0.5), 0.35 + 0.3 * h.call(20 + k), 0.16 + 0.12 * h.call(30 + k)])
	# craters: [centre on the rock, radius], no two alike
	var craters := []
	for k in (2 if d < 15 else (3 if d < 22 else 5)):
		var ca: float = k * 2.4 + h.call(40 + k) * 1.2
		craters.append([Vector2.from_angle(ca) * (0.2 + 0.42 * h.call(50 + k)), 0.13 + 0.17 * h.call(60 + k)])
	var w3: float = TAU * h.call(2)
	var w5: float = TAU * h.call(3)
	var w8: float = TAU * h.call(4)
	for y in b.h:
		for x in b.w:
			var p := (Vector2(x + 0.5, y + 0.5) - c) / r
			if p.length_squared() > 1.09:
				continue   # past any edge
			var q := p.rotated(-turn)
			var a := q.angle()
			var edge: float = 0.84 + long * cos(2.0 * a) + 0.06 * sin(3.0 * a + w3) + 0.045 * sin(5.0 * a + w5) + 0.03 * sin(8.0 * a + w8)
			for bite in bites:
				var off: float = absf(angle_difference(a, bite[0])) / bite[1]
				if off < 1.0:
					edge -= bite[2] * (1.0 - off * off)
			edge = minf(edge, 1.04)
			if q.length() > edge:
				continue
			var n := p / edge
			var grain := Pal.noise(q.x * 14.0 + v * 31.0, q.y * 14.0, float(v))
			var l := -(n.x + n.y) * 0.72 + 0.22 + grain * 0.38
			var base := rock.lerp(vein, 0.55) if Pal.noise(q.x * 9.0 - v * 17.0, q.y * 9.0, v + 5.0) > 0.42 else rock
			for cr in craters:
				var o: Vector2 = (q - cr[0]) / cr[1]
				if o.length_squared() < 1.0:
					# a bowl: dark on the lit side, bright on the far wall
					var w := o.rotated(turn)
					l = (w.x + w.y) * 0.75 - 0.3
			b.pset(x, y, Pal.band(base, l))
	b.outline()
	return b


static func hazard(kind: String, d: int, v: int, frame: int) -> PixBuf:
	if kind.begins_with(NEON):
		return neon_outline(hazard(kind.trim_prefix(NEON), d, v, frame), NEON_ROCK)
	## Blockable threats: one match arm per planet roster's hazard art kind;
	## "rock" is the plain asteroid, "asteroid" (and anything unknown) the
	## sim pod's boulder.
	match kind:
		"rock":
			return meteor(d, v, frame, Pal.STONE.lerp(Pal.WOOD, 0.35), Pal.WOOD)
		"rock_drift":
			# drifts past and stops shots: cold slate, never the warm brown
			# of a rock that is coming in to be blocked
			return meteor(d, v, frame, Pal.SLATE.lerp(Pal.STEEL, 0.35), Pal.INK2)
		_:
			return sim_boulder(d, v, frame)


static func sim_boulder(d: int, v: int, frame: int) -> PixBuf:
	## The training hologram of an asteroid: a faceted amber block that
	## turns (HAZARD_FRAMES), amber so it never reads as a drone to shoot.
	var b := PixBuf.new(d + 4, d + 4)
	var c := Vector2(b.w / 2.0, b.h / 2.0)
	var r := d / 2.0
	var pts := []
	for k in 6:
		var a := k * TAU / 6.0 + frame * TAU / HAZARD_FRAMES
		pts.append(c + Vector2(cos(a), sin(a)) * r * (0.82 + Pal.hash2(k, v, 5) * 0.18))
	b.poly(pts, HOLO_ROCK)
	# facet lines from the centre to every other corner
	for k in [0, 2, 4]:
		var q: Vector2 = pts[(k + v) % 6]
		b.line(int(round(c.x)), int(round(c.y)), int(round(q.x)), int(round(q.y)), HOLO_ROCK_D)
	_holo_finish(b, c, r, frame / 8, [pts[(1 + v) % 6].lerp(c, 0.2)], Pal.LEMON.lerp(Pal.WHITE, 0.4))
	return b


static func spawn_portal(d: int, frame: int) -> PixBuf:
	var b := PixBuf.new(d, d)
	var c := d / 2.0
	for k in 16:
		var a := k * TAU / 16.0 + frame * 0.5
		var rr := c - 1.0 - (k % 2)
		b.pset(int(c + cos(a) * rr), int(c + sin(a) * rr), Pal.SYNC if k % 2 == 0 else Pal.WHITE)
	b.circ(c, c, c * 0.35, Pal.SYNC.lerp(Pal.WHITE, 0.5))
	return b


# ----------------------------------------------------------------- space ---

const BAYER := [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


static func nebula_colors(key: String) -> Array:
	match key:
		"cold_planet": return [Color("0f1420"), Color("172338"), Color("23324a")]
		"hot_planet": return [Color("150c14"), Color("2a1220"), Color("41201e")]
		"metal_planet": return [Color("0e1218"), Color("161e2a"), Color("1f2a36")]
		"tempestris_planet": return [Color("120e1e"), Color("201734"), Color("2f2348")]
		"viscera_nova_planet": return [Color("150b13"), Color("2a1222"), Color("3d1a2c")]
		"umbra_vacua_planet": return [Color("0b0a10"), Color("110e18"), Color("181424")]
	return [Color("0e1119"), Color("131b2b"), Color("1b2a3a")]


static func space(w: int, h: int, key: String, nebula: bool = true) -> PixBuf:
	## nebula = false: the same star dust on the nebula's darkest tone, flat.
	if key == SIM_GLOBE:
		return sim_grid(w, h)
	var b := PixBuf.new(w, h)
	var cols := nebula_colors(key)
	if not nebula:
		b.img.fill(cols[0])
	for y in (h if nebula else 0):
		for x in w:
			var n := Pal.noise(x * 0.9, y * 0.9, 4.0 + key.length()) * 0.6 + Pal.noise(x * 2.3, y * 2.1, 9.0) * 0.4
			var t := clampf((n + 0.6) / 1.4, 0.0, 0.999) * (cols.size() - 1)
			var i := int(t)
			var f := t - i
			var c: Color = cols[i] if f * 16.0 <= BAYER[y % 4][x % 4] else cols[mini(i + 1, cols.size() - 1)]
			b.img.set_pixel(x, y, c)
	for i in int(w * h / 90):
		var x := int(Pal.hash2(i, 1, key.length()) * w)
		var y := int(Pal.hash2(i, 2, key.length()) * h)
		b.pset(x, y, Pal.WHITE.lerp(cols[0], 0.35 + Pal.hash2(i, 3) * 0.5))
	return b


static func star(kind: int) -> PixBuf:
	var b := PixBuf.new(5, 5)
	match kind:
		0:
			b.pset(2, 2, Pal.WHITE)
		1:
			b.pset(2, 2, Pal.WHITE)
			b.pset(1, 2, Pal.SKY)
			b.pset(3, 2, Pal.SKY)
			b.pset(2, 1, Pal.SKY)
			b.pset(2, 3, Pal.SKY)
		_:
			b.ascii(["..X..", "..X..", "XXWXX", "..X..", "..X.."], {"X": Pal.SYNC.lerp(Pal.WHITE, 0.4), "W": Pal.WHITE})
	return b


# ------------------------------------------------------------ the sim pod --
## Training drills run inside the Academy's sim pod: no planet, no space, a
## machine drawing one. The planet is a turning wireframe globe and the
## arena a dark polar grid, in neon line work (Mission sets planet_key to
## SIM_GLOBE when Mission.training is on).

const SIM_GLOBE := "sim_globe"
const SIM_BG := Color("050b12")
const SIM_GRID := Color("09161d")
const SIM_RING := Color("0f2f38")
const SIM_LINE := Color("5ff0e6")
const SIM_LINE_BACK := Color("1d5a63")
const SIM_RIM := Color("b8fff6")
const SIM_FILL := Color("0b1e28")


static func sim_globe(d: int, frame: int) -> PixBuf:
	## A wireframe globe: latitude rings and meridians that turn with the
	## frame (PLANET_FRAMES), the far side's lines dim through the near side,
	## a bright rim.
	var b := PixBuf.new(d + 4, d + 4)
	var c := Vector2(b.w / 2.0, b.h / 2.0)
	var r := d / 2.0
	b.circ(c.x, c.y, r, SIM_FILL)
	var rot := float(frame) / PLANET_FRAMES * TAU
	var lats := [-0.55, 0.0, 0.55] if d < 40 else [-0.8, -0.55, -0.28, 0.0, 0.28, 0.55, 0.8]
	var mers := 8 if d < 40 else 16
	var steps := maxi(24, d * 3)
	for pass_i in 2:
		# pass 0: the far side (dim), pass 1: the near side (bright)
		var front := pass_i == 1
		for k in mers:
			var lam := rot + k * TAU / mers
			if (cos(lam) > 0.0) != front:
				continue
			for i in steps + 1:
				var phi := -PI / 2.0 + PI * i / steps
				b.pset(int(floor(c.x + r * cos(phi) * sin(lam))), int(floor(c.y + r * sin(phi))), SIM_LINE if front else SIM_LINE_BACK)
		for lat in lats:
			var w: float = r * sqrt(1.0 - lat * lat)
			for i in steps + 1:
				var a := PI * i / steps
				# the near half of each ring runs across the front of the globe
				var y: float = c.y + lat * r + (sin(a) * w * 0.18 if front else -sin(a) * w * 0.18)
				b.pset(int(floor(c.x - cos(a) * w)), int(floor(y)), SIM_LINE if front else SIM_LINE_BACK)
	for i in steps * 2:
		var a := TAU * i / (steps * 2)
		b.pset(int(floor(c.x + cos(a) * (r - 0.5))), int(floor(c.y + sin(a) * (r - 0.5))), SIM_RIM if sin(a) + cos(a) < 0.3 else SIM_LINE)
	return b


static func sim_grid(w: int, h: int) -> PixBuf:
	## The sim pod's arena: near black, a faint square grid, and polar rings
	## and spokes around the centre where the globe sits.
	var b := PixBuf.new(w, h)
	b.img.fill(SIM_BG)
	var c := Vector2(w / 2.0, h / 2.0)
	for x in range(int(c.x) % 11, w, 11):
		for y in h:
			b.pset(x, y, SIM_GRID)
	for y in range(int(c.y) % 11, h, 11):
		for x in w:
			b.pset(x, y, SIM_GRID)
	for k in 12:
		var a := k * TAU / 12.0
		var p0 := c + Vector2(cos(a), sin(a)) * 14.0
		var p1 := c + Vector2(cos(a), sin(a)) * float(w)
		b.line(int(p0.x), int(p0.y), int(p1.x), int(p1.y), SIM_RING.lerp(SIM_BG, 0.5))
	for rr in [22.0, 44.0, 66.0, 88.0, 110.0]:
		var n := int(rr * 7.0)
		for i in n:
			var a := TAU * i / n
			b.pset(int(floor(c.x + cos(a) * rr)), int(floor(c.y + sin(a) * rr)), SIM_RING)
	return b


## Training drills draw their targets as neon outlines on the sim grid:
## magenta drones (clear of the grid's cyan) and orange boulders. Threat
## asks for "neon:<kind>" when its mission is a drill.
const NEON := "neon:"
const NEON_DRONE := Color("ff4fd8")
const NEON_ROCK := Color("ff9a2e")


static func neon_outline(src: PixBuf, col: Color) -> PixBuf:
	## Keeps only the silhouette's edge, in col, plus the bright leading-edge
	## pixels (HOLO_EDGE) lit near white; the body is left empty.
	var b := PixBuf.new(src.w, src.h)
	var im := src.img
	var lead := col.lerp(Color.WHITE, 0.6)
	for y in src.h:
		for x in src.w:
			var p := im.get_pixel(x, y)
			if p.a <= 0.5:
				continue
			var edge := false
			for dv in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
				var nx: int = x + dv.x
				var ny: int = y + dv.y
				if nx < 0 or ny < 0 or nx >= src.w or ny >= src.h or im.get_pixel(nx, ny).a <= 0.5:
					edge = true
					break
			var is_lead := absf(p.r - HOLO_EDGE.r) + absf(p.g - HOLO_EDGE.g) + absf(p.b - HOLO_EDGE.b) < 0.12
			if is_lead:
				b.img.set_pixel(x, y, lead)
			elif edge:
				b.img.set_pixel(x, y, col)
	return b

