extends ConsoleGame
## PROTEKTOR (Starbox cartridge): the toy version of the real thing. A cartoon
## robot guards a little planet from four lanes: up, down, left and right.
## The arrows / stick snap it to face a lane at once; Z fires down the lane
## you face at drones, and the shield arc on your back (the opposite lane)
## blocks rocks and bolts. X sets off an Overdrive that clears the screen
## (three charges, one more every 2000 points). Three hearts.
##
## Threats only ever come straight in along the four lanes, so they come in
## fast. They arrive in patterns (singles, streams, swaps between opposite
## lanes, spins round the planet, shoot-one-block-the-other pairs, mixes)
## that start calm and ramp steadily to hectic: faster threats, tighter
## spacing, longer patterns, less rest between them. A blinking chevron at
## the screen edge warns of each threat just before it flies in.
##
## Score: drone 100, block 50 x chain multiplier (every 5 blocks in a row adds
## x1, up to x5), bolt block 25, Overdrive kills 50. Stats for achievements:
## survive (seconds), chain (best block chain), kills.

const C := Vector2(72, 44)
const PLANET_R := 6.0
const SHIELD_R := 12.0
const SHIELD_HALF := 0.9
## The four lanes, as facing angles: right, down, left, up (clockwise).
const LANES := [0.0, PI / 2, PI, -PI / 2]
## Where each lane's threats enter (just off screen) and where the warning
## chevron blinks (just inside the edge).
const LANE_START := [Vector2(148, 44), Vector2(72, 84), Vector2(-4, 44), Vector2(72, -4)]
const LANE_WARN := [Vector2(140, 44), Vector2(72, 76), Vector2(3, 44), Vector2(72, 12)]
## How close a firing drone parks before it starts shooting bolts.
const DRONE_HOLD := 26.0
## Seconds before a threat enters that its warning chevron shows.
const WARN := 0.45
## Seconds of play until the ramp tops out.
const RAMP := 200.0

## Test hook: the bot plays it (aims the shield at rocks, shoots drones).
var auto := false

var facing := -PI / 2
var lives := 3
var od := 1
var od_next := 2000
var chain := 0
var threats: Array = []
var shots: Array = []
var sparks: Array = []
var stars: Array = []
## Scheduled threats not yet on screen: {kind, lane, at (spawn time), spd}.
var queue: Array = []
## Arrival time of the last threat of the current pattern.
var beat := 0.0
var patterns := 0
var cool := 0.0
var hurt_t := 0.0
var flash_t := 0.0
var robot_mood := "" # "", "happy", "hurt"
var robot_t := 0.0
var intro := 1.6
var dying := -1.0
var title_l: Array = []
var mult_l: Label


func begin() -> void:
	for i in 26:
		stars.append(Vector3(randf() * W, randf() * H, randf_range(2, 9)))
	for spec in [["PROTEKTOR", 2, Color("5fd3e0")], ["STEEL THAT NEVER SLEEPS", 46, Color("ffd36b")]]:
		var l := Art.label(spec[0], spec[2])
		l.position = Vector2(floorf(W / 2.0 - Art.text_width(spec[0]) / 2.0), spec[1])
		add_child(l)
		title_l.append(l)
	mult_l = Art.label("", Color("ffd36b"))
	mult_l.position = Vector2(46, 0)
	add_child(mult_l)
	Sfx.play("chime", 1.4, -8.0)


func hud_text() -> String:
	var mult := mini(5, 1 + chain / 5)
	if mult_l:
		mult_l.text = "x%d" % mult if mult > 1 and dying < 0.0 else ""  # l10n-ok: a multiplier
	return "" if intro > 0.0 else "%06d" % score


func step(delta: float) -> void:
	for s in stars.size():
		var st: Vector3 = stars[s]
		st.x -= st.z * delta
		if st.x < 0:
			st.x += W
		stars[s] = st
	if intro > 0.0:
		intro -= delta
		if intro <= 0.0:
			for l in title_l:
				l.queue_free()
			title_l.clear()
			beat = t + 0.6
		return
	if dying >= 0.0:
		dying += delta
		_tick_sparks(delta)
		if dying > 1.6:
			stats["survive"] = int(t)
			end()
		return
	_turn()
	cool -= delta
	hurt_t -= delta
	flash_t -= delta
	robot_t -= delta
	if robot_t <= 0.0:
		robot_mood = ""
	var fire := pressed("accept") or (held("accept") and cool <= -0.15)
	if auto:
		fire = _auto_fire()
	if fire and cool <= 0.0:
		cool = 0.14
		shots.append({"p": C + Vector2.from_angle(facing) * (PLANET_R + 2), "v": Vector2.from_angle(facing) * 160.0})
		blip(1.6, -16.0)
	if (pressed("cancel") or (auto and _auto_overdrive())) and od > 0:
		_overdrive()
	_spawn()
	_tick_threats(delta)
	_tick_shots(delta)
	_tick_sparks(delta)
	stat_max("survive", int(t - 1.6))
	if score >= od_next:
		od_next += 2000
		if od < 3:
			od += 1
			Sfx.play("chime", 1.6, -12.0)


# --------------------------------------------------------------- facing ---

## Four-way and instant: a newly pressed direction wins at once; otherwise a
## held stick snaps to its clear dominant axis (a dead-even diagonal keeps
## the current lane, so rolling the stick doesn't flicker).
func _turn() -> void:
	if auto:
		var l := _auto_lane()
		if l >= 0:
			facing = LANES[l]
		return
	for pair in [["right", 0], ["down", 1], ["left", 2], ["up", 3]]:
		if pressed(pair[0]):
			facing = LANES[pair[1]]
			return
	var v := stick()
	if v.length() < 0.4 or absf(absf(v.x) - absf(v.y)) < 0.25:
		return
	if absf(v.x) > absf(v.y):
		facing = LANES[0] if v.x > 0 else LANES[2]
	else:
		facing = LANES[1] if v.y > 0 else LANES[3]


func _lane_of(p: Vector2) -> int:
	var d := p - C
	if absf(d.x) >= absf(d.y):
		return 0 if d.x > 0 else 2
	return 1 if d.y > 0 else 3


# ------------------------------------------------------------- patterns ---

## 0..1: how far up the difficulty ramp we are.
func _k() -> float:
	return clampf((t - 1.6) / RAMP, 0.0, 1.0)


## Seconds a threat takes from its lane start to where it must be dealt with.
func _travel(lane: int, kind: String, spd: float) -> float:
	var stop := SHIELD_R if kind == "rock" else PLANET_R + 4.0
	return ((LANE_START[lane] as Vector2).distance_to(C) - stop) / spd


## Keeps the schedule topped up: once the current pattern is close to done,
## the next one is laid out after a rest that shrinks as the ramp climbs.
func _spawn() -> void:
	if queue.is_empty() and t >= beat - 1.0:
		_next_pattern()
	for q in queue.duplicate():
		if t >= q.at:
			queue.erase(q)
			var lane: int = q.lane
			var fires: bool = q.kind == "drone" and _k() > 0.18 and _firing_drones() < (1 if _k() < 0.6 else 2)
			threats.append({"kind": q.kind, "lane": lane, "p": LANE_START[lane], "spd": q.spd, "hp": 1,
				"fire": randf_range(0.6, 1.0) if fires else 99.0, "a": randf() * TAU})


func _firing_drones() -> int:
	var n := 0
	for th in threats:
		if th.kind == "drone" and th.fire < 90.0:
			n += 1
	return n


## Lays out one pattern as a list of [kind, lane, arrival offset], then
## schedules each so it arrives on its beat (lanes differ in length, so
## spawn times differ). Two threats that need the shield on different lanes
## are always at least one gap apart, so every pattern can be cleared.
func _next_pattern() -> void:
	var k := _k()
	patterns += 1
	var gap := lerpf(0.75, 0.24, k) # seconds between beats inside a pattern
	var spd := lerpf(44.0, 80.0, k) # px/s for rocks; drones a little slower
	var rest := lerpf(1.1, 0.2, k)
	var lane := randi() % 4
	var turn := 1 if randf() < 0.5 else 3
	var n := int(lerpf(3.0, 7.0, k)) + randi() % 2
	var pool := ["one", "stream", "drones"]
	if k >= 0.08 or patterns > 4:
		pool += ["pair", "swap"]
	if k >= 0.25:
		pool += ["spin", "mix", "crossfire"]
	if k >= 0.5:
		pool += ["spin", "mix", "barrage"]
	var steps: Array = []
	match pool.pick_random():
		"one":
			steps.append(["rock" if randf() < 0.6 else "drone", lane, 0.0])
			if k > 0.1:
				steps.append(["rock", (lane + 2) % 4, gap * 1.5])
		"stream": # a line of rocks down one lane: hold the block
			for i in n:
				steps.append(["rock", lane, i * gap * 0.7])
		"drones": # shoot them down one after another, lanes moving round
			for i in clampi(n / 2, 2, 4):
				steps.append(["drone", (lane + i * turn) % 4, i * gap * 1.6])
		"pair": # shoot one way, the shield takes the other
			for i in clampi(n / 2, 1, 3):
				var l := (lane + i * turn) % 4
				steps.append(["drone", l, i * gap * 2.2])
				steps.append(["rock", (l + 2) % 4, i * gap * 2.2])
		"swap": # rocks flipping between opposite lanes
			for i in n:
				steps.append(["rock", (lane + 2 * (i % 2)) % 4, i * gap])
		"spin": # rocks walking round the planet
			for i in n + 1:
				steps.append(["rock", (lane + i * turn) % 4, i * gap])
		"crossfire": # a drone, then rocks from the sides while you aim
			steps.append(["drone", lane, 0.0])
			steps.append(["rock", (lane + 1) % 4, gap])
			steps.append(["rock", (lane + 3) % 4, gap * 2.0])
			steps.append(["drone", (lane + 2) % 4, gap * 3.2])
			steps.append(["rock", lane, gap * 3.2])
		"barrage": # quick rocks from anywhere with drones mixed in
			var last := lane
			for i in n + 2:
				var l := (last + 1 + randi() % 3) % 4
				steps.append(["drone" if randf() < 0.25 else "rock", l, i * gap * 0.85])
				last = l
		_: # mix
			var last := lane
			for i in n:
				var l := last if randf() < 0.3 else (last + 1 + randi() % 3) % 4
				steps.append(["drone" if randf() < 0.35 else "rock", l, i * gap * 1.1])
				last = l
	var base := maxf(beat + rest, t + 0.2)
	# the longest trip must still start in the future
	for st in steps:
		var s: float = spd if st[0] == "rock" else spd * 0.75
		base = maxf(base, t + WARN + _travel(st[1], st[0], s) - st[2])
	for st in steps:
		var s: float = spd if st[0] == "rock" else spd * 0.75
		queue.append({"kind": st[0], "lane": st[1], "at": base + st[2] - _travel(st[1], st[0], s), "spd": s})
		beat = maxf(beat, base + st[2])


# -------------------------------------------------------------- threats ---

func _tick_threats(delta: float) -> void:
	for th in threats.duplicate():
		var to: Vector2 = C - th.p
		var dist := to.length()
		var hold: bool = th.kind == "drone" and th.fire < 90.0 and dist <= DRONE_HOLD
		if not hold:
			th.p += to.normalized() * minf(th.spd * delta, dist)
		th.a += delta * 3.0
		if th.kind == "drone" and th.fire < 90.0 and hold:
			th.fire -= delta
			if th.fire <= 0.0:
				th.fire = lerpf(2.2, 1.1, _k()) * randf_range(0.85, 1.15)
				threats.append({"kind": "bolt", "lane": th.lane, "p": th.p, "spd": lerpf(45.0, 70.0, _k()), "hp": 1, "fire": 99.0, "a": 0.0})
				blip(0.7, -18.0)
		dist = (C - th.p).length()
		if dist <= SHIELD_R + 1.5 and th.kind != "drone" and _in_shield(th.p):
			_block(th)
			continue
		if dist <= PLANET_R + 1.0:
			threats.erase(th)
			_hurt()


## The shield covers your back: centred opposite the facing / gun line.
func _shield_dir() -> float:
	return wrapf(facing + PI, -PI, PI)


func _in_shield(p: Vector2) -> bool:
	return absf(wrapf((p - C).angle() - _shield_dir(), -PI, PI)) <= SHIELD_HALF


func _block(th: Dictionary) -> void:
	threats.erase(th)
	chain += 1
	stat_max("chain", chain)
	var mult := mini(5, 1 + chain / 5)
	score += (25 if th.kind == "bolt" else 50) * mult
	_burst(th.p, Color("9fe8ff"), 5)
	blip(1.0 + mini(chain, 12) * 0.05, -12.0)


func _tick_shots(delta: float) -> void:
	for s in shots.duplicate():
		s.p += s.v * delta
		if not Rect2(-4, -4, W + 8, H + 8).has_point(s.p):
			shots.erase(s)
			continue
		for th in threats:
			if th.kind == "drone" and (th.p as Vector2).distance_to(s.p) < 5.0:
				threats.erase(th)
				shots.erase(s)
				score += 100
				stats["kills"] = int(stats.get("kills", 0)) + 1
				_burst(th.p, Color("ff7a6b"), 8)
				Sfx.play("explode", 1.6, -14.0)
				robot_mood = "happy"
				robot_t = 0.5
				break


func _overdrive() -> void:
	od -= 1
	flash_t = 0.35
	Sfx.play("explode", 0.8, -6.0)
	for th in threats:
		score += 50
		_burst(th.p, Color("ffd36b"), 6)
	threats.clear()


func _hurt() -> void:
	chain = 0
	lives -= 1
	hurt_t = 0.6
	flash_t = 0.15
	robot_mood = "hurt"
	robot_t = 0.8
	Sfx.play("hurt", 1.3, -6.0)
	if lives <= 0:
		dying = 0.0
		threats.clear()
		queue.clear()
		shots.clear()
		_burst(C, Color("ffd36b"), 30)
		Sfx.play("explode", 0.6, -2.0)


func _burst(p: Vector2, col: Color, n: int) -> void:
	for i in n:
		sparks.append({"p": p, "v": Vector2.from_angle(randf() * TAU) * randf_range(15, 45), "life": randf_range(0.25, 0.6), "c": col})


func _tick_sparks(delta: float) -> void:
	for s in sparks.duplicate():
		s.p += s.v * delta
		s.life -= delta
		if s.life <= 0.0:
			sparks.erase(s)


# ------------------------------------------------------------------ bot ---

## Seconds until a threat needs dealing with (shield for rocks/bolts, a shot
## for drones).
func _eta(th: Dictionary) -> float:
	var d := (th.p as Vector2).distance_to(C)
	if th.kind == "drone":
		return 0.15 if th.fire < 90.0 and d <= DRONE_HOLD + 1.0 else (d - PLANET_R - 4.0) / th.spd
	return (d - SHIELD_R) / th.spd


## The lane the bot wants to face: shield the most urgent rock or bolt if it's
## close, otherwise point the gun at the most urgent drone.
func _auto_lane() -> int:
	var block := {}
	var shoot := {}
	for th in threats:
		if th.kind == "drone":
			if shoot.is_empty() or _eta(th) < _eta(shoot):
				shoot = th
		elif block.is_empty() or _eta(th) < _eta(block):
			block = th
	if not block.is_empty() and _eta(block) < 0.35:
		return (int(block.lane) + 2) % 4
	if not shoot.is_empty():
		return shoot.lane
	if not block.is_empty():
		return (int(block.lane) + 2) % 4
	return -1


func _auto_fire() -> bool:
	for th in threats:
		if th.kind == "drone" and absf(wrapf(LANES[th.lane] - facing, -PI, PI)) < 0.1:
			return true
	return false


func _auto_overdrive() -> bool:
	return threats.size() >= 9


# ---------------------------------------------------------------- draw ---

func _draw() -> void:
	for st in stars:
		draw_rect(Rect2(int(st.x), int(st.y), 1, 1), Color(0.6, 0.65, 0.9, 0.3 + st.z * 0.05))
	if flash_t > 0.0:
		draw_rect(Rect2(0, 0, W, H), Color(1, 0.95, 0.7, flash_t * 1.5))
	if intro > 0.0:
		_draw_title()
		return
	_draw_lanes()
	# the planet with its little robot
	var shake := Vector2(randi_range(-1, 1), randi_range(-1, 1)) if hurt_t > 0.3 else Vector2.ZERO
	if dying < 0.0:
		draw_circle(C + shake, PLANET_R, Color("3b8f6a"))
		draw_circle(C + shake + Vector2(-2, -2), 2.5, Color("62c08a"))
		_draw_robot(C + shake + Vector2(0, -PLANET_R - 4), 1)
		# shield arc and gun line
		var col := Color("9fe8ff") if hurt_t <= 0.0 or fmod(hurt_t, 0.12) < 0.06 else Color(1, 1, 1, 0.3)
		draw_arc(C, SHIELD_R, _shield_dir() - SHIELD_HALF, _shield_dir() + SHIELD_HALF, 10, col, 2.0, false)
		var tip := C + Vector2.from_angle(facing) * (PLANET_R + 4)
		draw_line(C + Vector2.from_angle(facing) * PLANET_R, tip, Color("ffd36b"), 1.0)
	for th in threats:
		var p: Vector2 = (th.p as Vector2).floor()
		match th.kind:
			"rock":
				draw_rect(Rect2(p - Vector2(2, 2), Vector2(5, 4)), Color("8a8496"))
				draw_rect(Rect2(p - Vector2(1, 2), Vector2(2, 1)), Color("b9b3c4"))
			"drone":
				draw_rect(Rect2(p - Vector2(2, 1), Vector2(5, 3)), Color("e0564f"))
				draw_rect(Rect2(p - Vector2(3, 0), Vector2(1, 1)) if int(th.a) % 2 == 0 else Rect2(p + Vector2(3, 0), Vector2(1, 1)), Color("ffd36b"))
				draw_rect(Rect2(p + Vector2(0, 0), Vector2(1, 1)), Color.WHITE)
			"bolt":
				draw_rect(Rect2(p, Vector2(2, 2)), Color("ff9ae0"))
	for s in shots:
		draw_rect(Rect2((s.p as Vector2).floor(), Vector2(2, 1)), Color("ffd36b"))
	for s in sparks:
		draw_rect(Rect2((s.p as Vector2).floor(), Vector2(1, 1)), s.c)
	# hearts, overdrive pips and the robot's face, along the top
	for i in 3:
		_heart(Vector2(98 + i * 8, 2), i < lives)
	for i in od:
		draw_rect(Rect2(124 + i * 6, 3, 4, 4), Color("ffd36b"))
	_draw_robot(Vector2(89, 6), 1)


## Faint dotted guides down the four lanes, and a blinking chevron at the
## edge where a threat is about to fly in (red for drones, grey for rocks).
func _draw_lanes() -> void:
	var dim := Color(0.55, 0.6, 0.85, 0.16)
	for x in range(0, int(C.x - SHIELD_R - 2), 4):
		draw_rect(Rect2(x, C.y, 1, 1), dim)
		draw_rect(Rect2(W - 1 - x, C.y, 1, 1), dim)
	for y in range(10, int(C.y - SHIELD_R - 2), 4):
		draw_rect(Rect2(C.x, y, 1, 1), dim)
	for y in range(int(C.y + SHIELD_R + 3), H, 4):
		draw_rect(Rect2(C.x, y, 1, 1), dim)
	if fmod(t, 0.16) > 0.1:
		return
	for q in queue:
		if q.at - t > WARN:
			continue
		var lane: int = q.lane
		var at: Vector2 = LANE_WARN[lane]
		var col := Color("ff7a6b") if q.kind == "drone" else Color("c9c3d4")
		var inward := Vector2.from_angle(LANES[lane] + PI)
		var side := inward.orthogonal()
		for i in 3:
			draw_rect(Rect2((at + inward * i + side * (2 - i)).floor(), Vector2(1, 1)), col)
			draw_rect(Rect2((at + inward * i - side * (2 - i)).floor(), Vector2(1, 1)), col)


func _heart(p: Vector2, full: bool) -> void:
	var c := Color("ff5a6e") if full else Color(0.3, 0.25, 0.35)
	draw_rect(Rect2(p, Vector2(2, 2)), c)
	draw_rect(Rect2(p + Vector2(3, 0), Vector2(2, 2)), c)
	draw_rect(Rect2(p + Vector2(0, 1), Vector2(5, 2)), c)
	draw_rect(Rect2(p + Vector2(1, 3), Vector2(3, 1)), c)
	draw_rect(Rect2(p + Vector2(2, 4), Vector2(1, 1)), c)


func _draw_robot(at: Vector2, k: int) -> void:
	## The cartridge's hero: a square tin robot with an antenna. Its face
	## follows the action (happy on a kill, >< when the planet is hit).
	var o := at.floor() - Vector2(3, 3) * k
	var body := Color("c9ccd8")
	draw_rect(Rect2(o, Vector2(7, 6) * k), body)
	draw_rect(Rect2(o + Vector2(0, 5) * k, Vector2(7, 1) * k), Color("8f93a6"))
	draw_rect(Rect2(o + Vector2(3, -2) * k, Vector2(1, 2) * k), Color("8f93a6"))
	draw_rect(Rect2(o + Vector2(3, -3) * k, Vector2(1, 1) * k), Color("ff5a6e") if fmod(t, 0.6) < 0.3 else Color("ffd36b"))
	var eye := Color("1a1626")
	match robot_mood:
		"happy":
			draw_rect(Rect2(o + Vector2(1, 2) * k, Vector2(2, 1) * k), eye)
			draw_rect(Rect2(o + Vector2(4, 2) * k, Vector2(2, 1) * k), eye)
			draw_rect(Rect2(o + Vector2(2, 4) * k, Vector2(3, 1) * k), Color("ff5a6e"))
		"hurt":
			draw_rect(Rect2(o + Vector2(1, 1) * k, Vector2(1, 1) * k), eye)
			draw_rect(Rect2(o + Vector2(2, 2) * k, Vector2(1, 1) * k), eye)
			draw_rect(Rect2(o + Vector2(5, 1) * k, Vector2(1, 1) * k), eye)
			draw_rect(Rect2(o + Vector2(4, 2) * k, Vector2(1, 1) * k), eye)
			draw_rect(Rect2(o + Vector2(2, 4) * k, Vector2(3, 1) * k), eye)
		_:
			draw_rect(Rect2(o + Vector2(1, 1) * k, Vector2(2, 2) * k), eye)
			draw_rect(Rect2(o + Vector2(4, 1) * k, Vector2(2, 2) * k), eye)
			draw_rect(Rect2(o + Vector2(2, 4) * k, Vector2(3, 1) * k), eye)


func _draw_title() -> void:
	_draw_robot(Vector2(72, 30 + sin(t * 6.0) * 2.0), 3)
	draw_circle(Vector2(72, 66), 9, Color("3b8f6a"))
