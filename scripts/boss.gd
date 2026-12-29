class_name Boss
extends Threat
## A boss or mini-boss: a big, many-hit Threat that holds its ground out in
## the arena and attacks on timers, defined in data/bosses.json. Being a
## Threat, the player's bolts, beam and missiles hit it, and the mission's
## clear check (and wait_until_clear) waits for it.
##
## A definition:
##   name, mini, hp, size (logical), dist (from the planet), color [r,g,b],
##   art {shape, nodes, spikes}, score,
##   phases: [{until (hp fraction this phase lasts down to), move, open,
##             attacks: [{type, every, first, ...}]}]
## move:  {type: hold | orbit (speed_deg) | hop (every, step_deg) |
##         mirror (delay, offset_deg) | lunge (every, depth, speed)}
## open:  "always" | {type: cycle, open, closed} | {type: after_attack, sec,
##        on} (on = an attack type: only that attack opens it, once it has
##        played out) | {type: after_block, sec} | {type: when_clear} (open
##        only when no other threats are in the arena)   (when shut, hits only
##        spark off it; with punish_shut: true in the def it fires back)
##
## Fairness rules (every boss follows them; PK_TEST=bossfair checks a fight):
##   - every attack has a tell of at least FAIR_TELL s (0.5);
##   - enemy shots fly no faster than SHOT_MAX_SPEED (190) unless the boss sets
##     shot_max_speed;
##   - shots that reach the planet from directions more than 90 degrees
##     apart arrive at least FAIR_GAP_BASE s + FAIR_GAP_PER_90 s per 90
##     degrees of separation apart (0.35 + 0.45 per 90: a full turn-around
##     gets 1.25 s), so the player can turn between them;
##   - no more than FAIR_MAX_DIRS distinct arrival directions (clusters more
##     than 45 degrees apart) inside any FAIR_WINDOW s (1.5);
##   - adds never spawn on the side opposite a shot already in flight
##     (more than 120 degrees from it).
## fair_violations() measures a log of arrivals against them.
##
## Damage windows: bosses are meant to be shut most of the time and open
## in short, readable windows. Each window opens with a green ring and a
## chime and takes at most window_cap of max HP (def; default 0.12 for a
## boss, 0.3 for a mini) before it slams shut early, so a fight can't be
## won by holding the trigger down.
## attacks:
##   volley      n shots from the boss at the planet (gap, speed)
##   arc_burst   count shots from the arena edge, centred on the boss's
##               angle + offset_deg, spread over width_deg, all at once
##   spin_stream one shot every gap from an edge angle that turns at
##               deg_per_sec, for duration
##   adds        spawn enemy_type at the boss's angle + each of degrees[]
##               (optional hold_dist + hold_sec: they freeze there, then thaw
##               together hold_sec after the attack)
##   on_rotate   a shot from the boss each time the player turns (cooldown),
##               or with lunge: true a lunge at the planet, or with
##               from: "behind" shots at the player's back as they now face.
##               A lunge counts a turn as turn_deg (default 60) of rotation
##               within TURN_WINDOW s, so one 45-degree key step that tracks
##               the boss doesn't set it off; it never lunges while open (the
##               window is the player's to turn and shoot in). A lunge that
##               meets the shield (the player's back toward it) is blocked:
##               the boss staggers back reeling and opens (see _stagger).
## Every attack can carry tell (seconds of warning flash before it fires).
##
## Intro armor: a boss can't be hurt until its opening pattern has played,
## i.e. until every phase-1 attack has fired once (first + tell, plus a
## beat), so a fight can't be front-loaded with damage before it starts.
## intro_armor: false in the def turns it off; intro_armor_sec overrides
## the length. The HP bar shows steel and shots spark off while it holds;
## when it drops the boss flashes and rings green.

signal phase_changed(index: int)

var boss_id := ""
var def := {}
var is_mini := false
var title := ""
var phases: Array = []
var phase := -1
var angle := 0.0
var dist := 170.0
var home_dist := 170.0
var open := true
var _open_t := 0.0
var _cycle_t := 0.0
var _timers: Array = []
var _hist: Array = []
var _last_facing := Vector2.UP
var _rotate_cd := 0.0
var _enter_t := 0.0
var _invuln_t := 0.0
var _tell_t := 0.0
var _hop_t := 0.0
var _lunge_t := 0.0
var _lunging := 0.0
## Blocked lunge: seconds left of the stagger (knocked back, reeling, no attacks).
var _stagger_t := 0.0
## [clock, |turn|] per frame over the last TURN_WINDOW s (on_rotate lunges).
var _turn_log: Array = []
var _turn_clock := 0.0
## This lunge has already hit the planet (one hit per lunge).
var _lunge_hit := false
const TURN_WINDOW := 0.3
const STAGGER_SEC := 1.2
## A blocked lunge opens it this much longer than a blocked shot does.
const STAGGER_OPEN_BONUS := 1.0
var _streams: Array = []
var _shut_spark_t := 0.0
## The boss's own clock: the level clock stands still behind the
## wait_until_clear gate a boss fight sits behind.
var _clock := 0.0
var _intro_t := 0.0
var _open_wait := 0.0
var _win_dmg := 0.0
var _capped_t := 0.0
var _was_open := false
const ENTER_SEC := 1.6
## A warship (art shape warship, the Aegis Relay): a long hull drawn per
## heading. heading turns smoothly: the bow toward the planet, banked toward
## where it's flying. pose (wings, bays, dish; 0..1) is the hull's current
## configuration, for phase transforms and the drone bays.
var ship := false
## A relay escort (art shape escort, the Relay Sentinel): drawn to the degree
## with its prow on the planet. _plates (0..1) slides its core shutters.
var escort := false
var _plates := 0.0
var heading := 0.0
var pose := {"wings": 1.0, "bays": 0.0, "dish": 1.0}
var _prev_lp := Vector2.ZERO
var _vel := Vector2.ZERO
var _smoke_t := 0.0
## How far the warship banks toward its travel direction, at most.
const SHIP_BANK := 0.6


static func defs() -> Dictionary:
	if Engine.has_meta("pk_bosses"):
		return Engine.get_meta("pk_bosses")
	var f := FileAccess.open("res://data/bosses.json", FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text()) if f else {}
	Engine.set_meta("pk_bosses", d if d is Dictionary else {})
	return Engine.get_meta("pk_bosses")


func setup_boss(id: String, deg: float) -> void:
	boss_id = id
	def = defs().get(id, {})
	is_mini = bool(def.get("mini", false))
	title = str(def.get("name", id.replace("_", " ").to_upper()))
	max_hp = float(def.get("hp", 40.0))
	size = float(def.get("size", 90.0 if not is_mini else 60.0))
	home_dist = float(def.get("dist", 165.0))
	dist = home_dist + 220.0
	var c: Array = def.get("color", [0.8, 0.4, 0.5])
	color = Color(c[0], c[1], c[2])
	ship = str(def.get("art", {}).get("shape", "")) == "warship"
	escort = str(def.get("art", {}).get("shape", "")) == "escort"
	shot_cap = float(def.get("shot_max_speed", SHOT_MAX_SPEED))
	fair_planned = bool(def.get("fair", false))
	seed_lines = bool(def.get("seed_lines", false))
	seed_speed = float(def.get("seed_speed", 0.0))
	face_lock = bool(def.get("face_lock", false))
	min_dist = float(def.get("min_dist", 0.0))
	front_shield = bool(def.get("front_shield", false))
	if front_shield:
		var fs := FrontShield.new()
		fs.b = self
		add_child(fs)
	phases = def.get("phases", [{}])
	hit_stun_sec = 0.0
	contact_damage = float(def.get("contact_damage", 1.0))
	drone_type = "boss"
	angle = deg_to_rad(deg - 90.0)
	lp = m.CENTER + Vector2.from_angle(angle) * dist
	_enter_t = ENTER_SEC
	_intro_t = _intro_armor_sec()


func _intro_armor_sec() -> float:
	## How long the boss stays armored after gliding in: until its opening
	## attacks have all gone off once.
	if not bool(def.get("intro_armor", true)):
		return 0.0
	if def.has("intro_armor_sec"):
		return float(def.intro_armor_sec)
	var ph0: Dictionary = phases[0] if not phases.is_empty() else {}
	var longest := 0.0
	for a in ph0.get("attacks", []):
		if str(a.get("type", "")) == "on_rotate":
			continue
		var when := float(a.get("first", a.get("every", 3.0))) + float(a.get("tell", 0.0))
		if str(a.get("type", "")) == "spin_stream":
			when += float(a.get("duration", 3.0))
		longest = maxf(longest, when)
	if longest <= 0.0:
		longest = 4.0
	return clampf(longest + 0.8, 3.0, 12.0)


func _ready() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = FLASH_SHADER
	hp = max_hp
	d = int(round(size * m.K))
	spr = Sprite2D.new()
	mat = ShaderMaterial.new()
	mat.shader = _shader
	spr.material = mat
	add_child(spr)
	_anim = randf() * 10.0
	_refresh_sprite()
	sync_pos()
	_set_phase(0)


# ------------------------------------------------------------------ tick ---

func tick(delta: float) -> void:
	if dying:
		return
	var sd: float = delta * m.pace()
	_anim += sd
	_clock += sd
	if _flash_t > 0.0:
		_flash_t = maxf(0.0, _flash_t - sd)
	if _enter_t > 0.0:
		# glide in from beyond the edge
		_enter_t = maxf(0.0, _enter_t - sd)
		var k := 1.0 - _enter_t / ENTER_SEC
		dist = lerpf(home_dist + 220.0, home_dist, 1.0 - pow(1.0 - k, 3.0))
		if str(def.get("entrance", "glide")) == "warp":
			_warp_entrance(k)
		lp = m.CENTER + Vector2.from_angle(angle) * dist
		if ship:
			heading = (m.CENTER - lp).angle()
			_prev_lp = lp
		_visual_tick(sd)
		return
	_invuln_t = maxf(0.0, _invuln_t - sd)
	_tell_t = maxf(0.0, _tell_t - sd)
	_shut_spark_t = maxf(0.0, _shut_spark_t - sd)
	_punish_cd = maxf(0.0, _punish_cd - sd)
	var ph: Dictionary = phases[phase] if phase >= 0 and phase < phases.size() else {}
	var drones: Dictionary = ph.get("drone_phase", {})
	if _stagger_t > 0.0:
		_stagger_t = maxf(0.0, _stagger_t - sd)
		_stagger_move(sd)
	elif not drones.is_empty():
		_drone_phase(drones, sd)
	else:
		_move(ph.get("move", {}), sd)
	if drones.is_empty():
		_update_open(ph.get("open", "always"), sd)
	else:
		open = str(_dp.get("stage", "")) == "vent"
	if _intro_t > 0.0:
		_intro_t = maxf(0.0, _intro_t - sd)
		open = false
	if _capped_t > 0.0:
		_capped_t = maxf(0.0, _capped_t - sd)
		open = false
	_window_edges()
	_atk_hold = maxf(0.0, _atk_hold - sd)
	_flare_t = maxf(0.0, _flare_t - sd)
	# a deploying drone phase leaves the fighting to its drones
	var deploying := not drones.is_empty() and str(_dp.get("stage", "")) == "deploy"
	if _stagger_t <= 0.0 and _atk_hold <= 0.0 and not _warped_out() and not deploying:
		_attacks(ph.get("attacks", []), sd)
	_update_streams(sd)
	_check_rotate(ph.get("attacks", []), sd)
	if min_dist > 0.0 and _enter_t <= 0.0:
		dist = maxf(dist, min_dist)
	lp = m.CENTER + Vector2.from_angle(angle) * dist
	if ship:
		_steer(sd)
	if front_shield:
		var warping := _warping()
		var want_k := 0.0 if can_take_damage() or not can_be_hit() or warping else 1.0
		if warping and str(_ms.get("stage", "")) != "drop":
			_shield_k = 0.0   # never seen during the warp itself
		# snaps up almost at once; fades away more slowly
		_shield_k = move_toward(_shield_k, want_k, sd * (25.0 if want_k > _shield_k else (8.0 if warping else 4.0)))
		_shield_hit = maxf(0.0, _shield_hit - sd)
	if _lunging > 0.0 and m.alive:
		_handle_target_contact()
	_visual_tick(sd)


func _move(mv: Dictionary, sd: float) -> void:
	_path_on = false
	if str(mv.get("type", "")) == "sequence":
		mv = _sequence_step(mv, sd)
	match str(mv.get("type", "hold")):
		"orbit":
			angle += deg_to_rad(float(mv.get("speed_deg", 20.0))) * sd
		"hop":
			_hop_t -= sd
			if _hop_t <= 0.0:
				_hop_t = float(mv.get("every", 4.0))
				var step := deg_to_rad(float(mv.get("step_deg", 90.0)))
				_glide_to(angle + step * (1.0 if randf() < 0.5 else -1.0))
		"mirror":
			# follows where the player faced `delay` seconds ago
			_hist.push_back([_clock, m.facing.angle()])
			var delay := float(mv.get("delay", 0.6))
			while _hist.size() > 1 and float(_hist[1][0]) <= _clock - delay:
				_hist.pop_front()
			var want: float = float(_hist[0][1]) + deg_to_rad(float(mv.get("offset_deg", 0.0)))
			angle = lerp_angle(angle, want, clampf(sd * 6.0, 0.0, 1.0))
		"lunge":
			_lunge_t -= sd
			if _lunge_t <= 0.0 and _lunging <= 0.0:
				_lunge_t = float(mv.get("every", 5.0))
				_lunging = 1.0
				_lunge_hit = false
				_tell(0.6)
		"strafe", "dive", "warp", "weave", "broadside":
			_path_move(mv, sd)
		_:
			pass
	if _lunging > 0.0:
		var spd := float(mv.get("speed", 1.2))
		_lunging = maxf(0.0, _lunging - sd * spd * 0.5)
		# out to the planet's edge and back, shaped like a bump
		var k := sin((1.0 - _lunging) * PI)
		dist = lerpf(home_dist, float(mv.get("depth", m.PLAYER_RADIUS + hit_radius() - 2.0)), k)
	elif _enter_t <= 0.0 and not _path_on:
		dist = move_toward(dist, home_dist, sd * 200.0)


func _glide_to(a: float) -> void:
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: angle = v, angle, a, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _update_open(o, sd: float) -> void:
	if o is String:
		open = o != "closed"
		return
	var od: Dictionary = o
	match str(od.get("type", "always")):
		"cycle":
			_cycle_t += sd
			var a := float(od.get("open", 3.0))
			var b := float(od.get("closed", 3.0))
			open = fmod(_cycle_t, a + b) < a
		"after_attack", "after_block":
			if _open_wait > 0.0:
				_open_wait = maxf(0.0, _open_wait - sd)
				open = false
				return
			_open_t = maxf(0.0, _open_t - sd)
			open = _open_t > 0.0
		"when_clear":
			# shut while anything else is in the arena (its nodes, its adds)
			open = m.threats.all(func(x): return x == self or (x is Boss))
		_:
			open = true


func _attacks(list: Array, sd: float) -> void:
	for i in list.size():
		var a: Dictionary = list[i]
		if str(a.get("type", "")) == "on_rotate":
			continue
		_timers[i] = float(_timers[i]) - sd
		if float(_timers[i]) > 0.0:
			continue
		var tell := float(a.get("tell", 0.0))
		if front_blocked() and _forward_gun(a):
			# its bow shield is up: these guns wait for it to drop
			_timers[i] = 0.25
			continue
		# the fairness planner: hold the attack a beat while it would break
		# the rules against shots already in flight or committed (or while
		# the ship is mid-run, when its shots couldn't be predicted)
		var plan := _plan(a, tell)
		if fair_planned and (bool(_ms.get("busy", false)) or (not plan.is_empty() and not _fits(plan))):
			_held[i] = float(_held.get(i, 0.0)) + 0.25
			if float(_held[i]) < FAIR_HOLD_MAX:
				_timers[i] = 0.25
				continue
			# held too long: skip this one, try again next cycle
			_held[i] = 0.0
			_timers[i] = float(a.get("every", 3.0))
			continue
		_held[i] = 0.0
		_commit(plan)
		_timers[i] = float(a.get("every", 3.0))
		# the aim is locked when it commits, so what fires is what was planned
		var aim := angle
		if tell > 0.0:
			_tell(tell)
			get_tree().create_timer(tell / maxf(0.05, m.pace()), false).timeout.connect(_fire_attack.bind(a, aim))
		else:
			_fire_attack(a, aim)


func _check_rotate(list: Array, sd: float) -> void:
	_rotate_cd = maxf(0.0, _rotate_cd - sd)
	var turned: float = absf(m.facing.angle_to(_last_facing))
	_last_facing = m.facing
	# the player's turning is timed in real (unpaced) seconds: hit-stun
	# slowing the boss mustn't stretch the window
	_turn_clock += get_process_delta_time()
	_turn_log.push_back([_turn_clock, turned])
	var swept := 0.0
	while not _turn_log.is_empty() and float(_turn_log[0][0]) < _turn_clock - TURN_WINDOW:
		_turn_log.pop_front()
	for rec in _turn_log:
		swept += float(rec[1])
	for a in list:
		if str(a.get("type", "")) != "on_rotate" or _rotate_cd > 0.0:
			continue
		if bool(a.get("lunge", false)):
			# a deliberate swing, not one key step; never while it is open or reeling
			if swept < deg_to_rad(float(a.get("turn_deg", 60.0))) or open or _stagger_t > 0.0:
				continue
		elif turned < 0.5:
			continue
		_rotate_cd = float(a.get("cooldown", 0.8))
		_turn_log.clear()
		_fire_attack(a)


func front_blocked() -> bool:
	return front_shield and _shield_k > 0.5


func _forward_gun(a: Dictionary) -> bool:
	## Fires out of the ship's bow (not thrown to the arena edge).
	var ty := str(a.get("type", ""))
	return ty == "volley" or (ty == "on_rotate" and str(a.get("from", "boss")) != "behind" and not bool(a.get("lunge", false)))


func _fire_attack(a: Dictionary, aim: float = NAN) -> void:
	var base := angle if is_nan(aim) else aim
	if dying or not is_inside_tree() or not m.alive or m.finished:
		return
	var spd := float(a.get("speed", 220.0))
	var r := float(a.get("radius", 8.0))
	var dmg := float(a.get("damage", 1.0))
	var sty := str(a.get("shot", ""))
	if str(a.get("type", "")) == "on_rotate" and bool(a.get("lunge", false)):
		# a lunge at the planet instead of a shot
		if _lunging <= 0.0:
			_lunging = 1.0
			_lunge_hit = false
			_tell(0.3)
		return
	if str(a.get("type", "")) == "on_rotate" and str(a.get("from", "boss")) == "behind":
		# punish panic: shots at the player's back as they face now; hold
		# that facing and the shield takes them, keep turning and they land
		var back: Vector2 = -m.facing
		var g := _gen
		for k in int(a.get("n", 1)):
			var ang: float = back.angle() + (k - (int(a.get("n", 1)) - 1) / 2.0) * deg_to_rad(float(a.get("spread_deg", 18.0)))
			get_tree().create_timer((0.25 + k * float(a.get("gap", 0.25))) / maxf(0.05, m.pace()), false).timeout.connect(func() -> void:
				if g == _gen and not dying and is_inside_tree() and m.alive and not m.finished:
					_shoot_from(m._edge_point(Vector2.from_angle(ang), -10.0), spd, r, dmg, sty))
		return
	match str(a.get("type", "")):
		"volley", "on_rotate":
			var n := int(a.get("n", 1))
			var gap := float(a.get("gap", 0.18))
			var g := _gen
			for k in n:
				if k == 0:
					_bow_shot(spd, r, dmg, sty)
				else:
					get_tree().create_timer(gap * k / maxf(0.05, m.pace()), false).timeout.connect(func() -> void:
						if g == _gen and not dying and is_inside_tree() and m.alive and not m.finished:
							_bow_shot(spd, r, dmg, sty))
		"arc_burst":
			var count := int(a.get("count", 5))
			var width := deg_to_rad(float(a.get("width_deg", 120.0)))
			var mid := base + deg_to_rad(float(a.get("offset_deg", 180.0)))
			for k in count:
				var t := 0.5 if count == 1 else float(k) / float(count - 1)
				var ang := mid - width / 2.0 + width * t
				_edge_shot(ang, spd, r, dmg, sty, -1.0 if t < 0.5 else 1.0)
		"spin_stream":
			_streams.append({"a": base + deg_to_rad(float(a.get("offset_deg", 180.0))), "turn": deg_to_rad(float(a.get("deg_per_sec", 90.0))),
				"left": float(a.get("duration", 3.0)), "gap": float(a.get("gap", 0.3)), "t": 0.0, "spd": spd, "r": r, "dmg": dmg, "sty": sty})
		"adds":
			for dg in a.get("degrees", [0]):
				var deg := rad_to_deg(angle) + 90.0 + float(dg)
				var ev := {"enemy_type": str(a.get("enemy_type", "drone_basic")), "spawn_side": "degrees", "degrees": posmod(int(round(deg)), 360)}
				# adds can freeze at a distance and thaw together (Glacien)
				if a.has("hold_dist"):
					ev.hold_dist = float(a.hold_dist)
					ev.hold_sec = float(a.get("hold_sec", 2.5))
				for k in ["hold_style", "wake_on", "lunge_mult", "retaliate", "fire_on_turn"]:
					if a.has(k):
						ev[k] = a[k]
				m._spawn(ev)
	var o = (phases[phase] if phase >= 0 and phase < phases.size() else {}).get("open", "always")
	if o is Dictionary and str(o.get("type", "")) == "after_attack":
		var on := str(o.get("on", ""))
		if on == "" or on == str(a.get("type", "")):
			# the window opens once the attack has played out (its recovery)
			_open_wait = _attack_len(a)
			_open_t = float(o.get("sec", 2.5))


func _attack_len(a: Dictionary) -> float:
	match str(a.get("type", "")):
		"spin_stream":
			return float(a.get("duration", 3.0))
		"volley":
			return float(a.get("gap", 0.18)) * (int(a.get("n", 1)) - 1) + 0.6
		"arc_burst":
			return 0.7
	return 0.3


func _window_edges() -> void:
	## A window opening rings green; one closing clanks shut.
	if open and not _was_open:
		_win_dmg = 0.0
		if _clock > ENTER_SEC + 0.1:
			_expose_cue()
	elif _was_open and not open and _intro_t <= 0.0:
		Sfx.play("latch", 0.9, -12.0)
	_was_open = open


func _window_cap() -> float:
	var ph: Dictionary = phases[phase] if phase >= 0 and phase < phases.size() else {}
	return float(ph.get("window_cap", def.get("window_cap", 0.3 if is_mini else 0.12))) * max_hp


func _update_streams(sd: float) -> void:
	for s in _streams.duplicate():
		s.left -= sd
		s.t -= sd
		s.a += s.turn * sd
		if s.t <= 0.0:
			s.t = s.gap
			_edge_shot(s.a, s.spd, s.r, s.dmg, str(s.get("sty", "")), signf(float(s.turn)) if float(s.turn) != 0.0 else 1.0)
		if s.left <= 0.0:
			_streams.erase(s)


const FAIR_TELL := 0.5
const FAIR_GAP_BASE := 0.35
const FAIR_GAP_PER_90 := 0.45
const FAIR_MAX_DIRS := 2
const FAIR_WINDOW := 1.5
const FAIR_DIR_CLUSTER := 45.0


static func fair_gap(sep_deg: float) -> float:
	## The least time between two arrivals sep_deg apart (0 if 90 or less).
	if sep_deg <= 90.0:
		return 0.0
	return FAIR_GAP_BASE + FAIR_GAP_PER_90 * sep_deg / 90.0


static func fair_violations(arrivals: Array, slack: float = 0.0) -> Array:
	## arrivals: [[time, angle_deg], ...] of shots reaching the planet.
	## Returns a description of each broken rule (empty = fair). slack adds
	## a margin to every gap and window (the planner plans with one).
	var out := []
	var a := arrivals.duplicate()
	a.sort_custom(func(x, y): return float(x[0]) < float(y[0]))
	for i in a.size():
		for j in range(i + 1, a.size()):
			var dt := float(a[j][0]) - float(a[i][0])
			if dt > FAIR_GAP_BASE + FAIR_GAP_PER_90 * 2.0 + slack:
				break
			var sep := absf(wrapf(float(a[j][1]) - float(a[i][1]), -180.0, 180.0))
			if sep > 90.0 and dt < fair_gap(sep) + slack - 0.01:
				out.append("t=%.2f: %.0f deg apart only %.2fs apart (needs %.2f)" % [a[i][0], sep, dt, fair_gap(sep)])
		# distinct directions within the window that starts here
		var dirs := []
		for j in range(i, a.size()):
			if float(a[j][0]) - float(a[i][0]) > FAIR_WINDOW + slack:
				break
			var ang := float(a[j][1])
			var near := false
			for dd in dirs:
				if absf(wrapf(ang - float(dd), -180.0, 180.0)) <= FAIR_DIR_CLUSTER:
					near = true
			if not near:
				dirs.append(ang)
		if dirs.size() > FAIR_MAX_DIRS:
			out.append("t=%.2f: %d directions within %.1fs %s" % [a[i][0], dirs.size(), FAIR_WINDOW, dirs.map(func(x): return roundi(x))])
	return out


## The planner (fair_planned, on for every boss with fair: true in its def):
## each attack and strafe predicts where and when its shots reach the
## planet (_plan) and only commits if they fit the rules alongside what is
## already in the mission's fair_ledger (with FAIR_SLACK to spare).
const FAIR_SLACK := 0.12
const FAIR_HOLD_MAX := 4.0
var fair_planned := false
var seed_lines := false
var seed_speed := 0.0
## face_lock: the warship always points its bow at the planet (no banking,
## no broadside or strafe turns). min_dist: it never comes closer.
## front_shield: while it can't be damaged, an energy shield covers its bow;
## its forward guns (volleys, strafe shots) hold fire behind it.
var face_lock := false
var min_dist := 0.0
var front_shield := false
var _shield_k := 0.0
## the sprite is drawn at the nearest of SHIP_HEADINGS; the rest of the
## turn is a rotation, so the bow tracks the planet smoothly
var _head_rest := 0.0
var _shield_hit := 0.0
var _held := {}


func _edge_eta(ang: float, spd: float) -> float:
	var e: Vector2 = m._edge_point(Vector2.from_angle(ang), -10.0)
	return (m.SEED_SEC + m.SEED_HOLD if seed_lines else 0.0) + maxf(0.0, e.distance_to(m.CENTER) - m.PLAYER_RADIUS) / maxf(1.0, _edge_speed(spd))


func _edge_speed(spd: float) -> float:
	## Shots dropped by seed lines come in fast (seed_speed), the line and
	## its node having been their warning.
	return seed_speed if seed_lines and seed_speed > 0.0 else minf(spd, shot_cap)


func _plan(a: Dictionary, tell: float) -> Array:
	## Predicted arrivals [[seconds from now, angle_deg], ...] of an attack.
	var out := []
	var spd := minf(float(a.get("speed", 220.0)), shot_cap) if str(a.get("shot", "")) != "" else float(a.get("speed", 220.0))
	match str(a.get("type", "")):
		"arc_burst":
			var count := int(a.get("count", 5))
			var width := deg_to_rad(float(a.get("width_deg", 120.0)))
			var mid := angle + deg_to_rad(float(a.get("offset_deg", 180.0)))
			for k in count:
				var t := 0.5 if count == 1 else float(k) / float(count - 1)
				var ang := mid - width / 2.0 + width * t
				out.append([tell + _edge_eta(ang, spd), rad_to_deg(wrapf(ang, -PI, PI))])
		"volley":
			var n := int(a.get("n", 1))
			var gap := float(a.get("gap", 0.18))
			for k in n:
				if str(a.get("shot", "")) == "seed_mine":
					var t0: float = tell + k * gap + maxf(0.0, dist - m.MINE_HANG_D) / maxf(1.0, spd) + m.MINE_HANG_SEC + (m.MINE_HANG_D - m.PLAYER_RADIUS) / 115.0
					for j in m.MINE_SHARDS:
						var off: float = m.MINE_SPREAD_DEG * (j - (m.MINE_SHARDS - 1) / 2.0)
						out.append([t0, rad_to_deg(wrapf(angle, -PI, PI)) - off * 0.3])
				else:
					out.append([tell + k * gap + maxf(0.0, dist - m.PLAYER_RADIUS) / maxf(1.0, spd), rad_to_deg(wrapf(angle, -PI, PI))])
		"spin_stream":
			var a0 := angle + deg_to_rad(float(a.get("offset_deg", 180.0)))
			var turn := deg_to_rad(float(a.get("deg_per_sec", 90.0)))
			var gap := float(a.get("gap", 0.3))
			var dur := float(a.get("duration", 3.0))
			var t := gap
			while t <= dur + 0.001:
				var ang := a0 + turn * t
				out.append([tell + t + _edge_eta(ang, spd), rad_to_deg(wrapf(ang, -PI, PI))])
				t += gap
	return out


func _fits(plan: Array) -> bool:
	var now: float = m.fight_clock
	var ledger: Array = m.fair_ledger.filter(func(e): return float(e[0]) > now - 2.0)
	m.fair_ledger = ledger
	var trial := ledger.duplicate()
	for e in plan:
		trial.append([now + float(e[0]), float(e[1])])
	return fair_violations(trial, FAIR_SLACK).size() <= fair_violations(ledger, FAIR_SLACK).size()


func _commit(plan: Array) -> void:
	var now: float = m.fight_clock
	for e in plan:
		m.fair_ledger.append([now + float(e[0]), float(e[1])])


## Boss shot styles (an attack's or strafe's "shot"; see Mission.SHOT_STYLES).
## Styled shots never go faster than SHOT_MAX_SPEED, so they can be read
## and reacted to.
const SHOT_MAX_SPEED := 190.0
## This boss's own limit (its shot_max_speed, else SHOT_MAX_SPEED).
var shot_cap := SHOT_MAX_SPEED


func _bow_shot(spd: float, r: float, dmg: float, sty: String) -> void:
	## A shot out of the bow; with the bow shield up it fizzles against it.
	if front_blocked():
		_shield_hit = 0.15
		return
	_shoot_from(lp, spd, r, dmg, sty)


func _edge_shot(ang: float, spd: float, r: float, dmg: float, sty: String, sgn: float) -> void:
	## A shot from the arena edge: thrown there as a seed line by a boss
	## with seed_lines (Mission.launch_seeder), else it just appears.
	var at: Vector2 = m._edge_point(Vector2.from_angle(ang), -10.0)
	if not seed_lines:
		_shoot_from(at, spd, r, dmg, sty)
		return
	if not m._xf.is_empty():
		return
	m.launch_seeder(self, at, sgn, _edge_speed(spd), r, dmg, sty)


func _shoot_from(p: Vector2, spd: float, r: float, dmg: float, style: String = "") -> void:
	if not m._xf.is_empty():
		return   # a phase transform holds fire
	if style != "":
		spd = minf(spd, shot_cap)
		var dirs: Vector2 = (m.CENTER - p).normalized()
		m.spawn_enemy_shot(p, dirs, spd, dmg, r, "boss", style)
		return
	var dirv: Vector2 = (m.CENTER - p).normalized()
	m.spawn_enemy_shot(p, dirv, spd, dmg, r, "boss")


func _expose_cue() -> void:
	## The boss's guard drops: a flash and a green ring so the player
	## knows shots will land now.
	_flash_t = maxf(_flash_t, 0.3)
	m.fx.ring(position, d * 0.35, d * 0.75, 0.35, Pal.GLOW, 2.0, 1.0)
	Sfx.play("sync", 1.3, -8.0)


func _tell(t: float) -> void:
	_tell_t = maxf(_tell_t, t)
	m.on_tell(self, "boss")


var _punish_cd := 0.0


func punish() -> void:
	## Hit while shut: a boss with punish_shut answers with a shot.
	if not bool(def.get("punish_shut", false)) or _punish_cd > 0.0:
		return
	_punish_cd = 0.9
	_tell(0.3)
	get_tree().create_timer(0.3 / maxf(0.05, m.pace()), false).timeout.connect(func() -> void:
		if not dying and is_inside_tree() and m.alive and not m.finished:
			_shoot_from(lp, 230.0, 8.0, 1.0))


func on_shot_blocked() -> void:
	## The mission tells the boss when the player blocks one of its shots.
	var o = (phases[phase] if phase >= 0 and phase < phases.size() else {}).get("open", "always")
	if o is Dictionary and str(o.get("type", "")) == "after_block":
		_open_t = float(o.get("sec", 3.0))


# ---------------------------------------------------------------- phases ---

func _set_phase(i: int) -> void:
	phase = clampi(i, 0, phases.size() - 1)
	_gen += 1   # shots still queued from the last phase's attacks are dropped
	var list: Array = phases[phase].get("attacks", [])
	_timers = []
	for a in list:
		_timers.append(float(a.get("first", a.get("every", 3.0))))
	_streams.clear()
	_open_t = 0.0
	_open_wait = 0.0
	_capped_t = 0.0
	_cycle_t = 0.0
	_hop_t = 1.5
	_lunge_t = 2.0
	if i > 0:
		_invuln_t = 1.2
		_flash_t = 0.4
		_intro_t = 0.0   # intro armour is for the opening only
	var ph: Dictionary = phases[phase]
	if i > 0 and ph.has("transform") and m != null:
		m.begin_boss_transform(self, ph.transform)
	elif ph.has("pose"):
		pose.merge(ph.pose, true)
	phase_changed.emit(phase)


func _phase_for_hp() -> int:
	var frac := hp / maxf(1.0, max_hp)
	for i in phases.size():
		if frac > float(phases[i].get("until", 0.0)):
			return i
	return phases.size() - 1


# --------------------------------------------------------------- contact ---

func can_be_hit() -> bool:
	return not dying and _enter_t <= 0.0 and not _warped_out()


func can_take_damage() -> bool:
	return can_be_hit() and open and _invuln_t <= 0.0


func hit_radius() -> float:
	return size * 0.13 if ship else size * 0.42


func hit_point(p: Vector2) -> Vector2:
	## A warship is hit along its hull: the nearest point on its keel.
	if not ship:
		return lp
	var fwd := Vector2.from_angle(heading)
	var half := size * 0.34
	return lp + fwd * clampf((p - lp).dot(fwd), -half, half)


func _steer(sd: float) -> void:
	## The warship's bow: toward the planet, banked toward where it's going.
	if sd <= 0.0:
		return
	var v := (lp - _prev_lp) / sd
	_prev_lp = lp
	_vel = _vel.lerp(v, clampf(sd * 4.0, 0.0, 1.0))
	var to_planet: float = (m.CENTER - lp).angle()
	var want := to_planet
	var rate := 3.0
	if face_lock:
		heading = to_planet
		return
	match _face:
		"travel":
			# a strafing run: nose along the run
			if _vel.length() > 8.0:
				want = _vel.angle()
			else:
				want = heading
			rate = 5.0
		"broadside":
			want = to_planet + PI / 2.0 * float(_ms.get("side", 1.0))
			rate = 1.6
		_:
			if _vel.length() > 8.0:
				var off := wrapf(_vel.angle() - to_planet, -PI, PI)
				want = to_planet + clampf(off * 0.5, -SHIP_BANK, SHIP_BANK) * clampf(_vel.length() / 60.0, 0.0, 1.0)
	heading = lerp_angle(heading, want, clampf(sd * rate, 0.0, 1.0))


func damage_stage() -> int:
	var f := hp / maxf(1.0, max_hp)
	return 0 if f > 0.66 else (1 if f > 0.33 else 2)


func can_be_blocked() -> bool:
	return false


func _handle_target_contact() -> void:
	var dist_c: float = hit_point(m.CENTER).distance_to(m.CENTER)
	# the shield (with the Extended Shield's reach) meets the lunge first
	if dist_c <= maxf(m.PLAYER_RADIUS, m.block_reach) + hit_radius() and _shield_faces_me():
		_stagger()
		return
	if dist_c <= m.PLAYER_RADIUS + hit_radius() and not _lunge_hit:
		# one hit per lunge: it used to stay in contact at the peak and hit
		# every frame, a whole integrity bar in a blink
		_lunge_hit = true
		m.damage_player(contact_damage, self)
		_lunging = minf(_lunging, 0.5)


func _shield_faces_me() -> bool:
	## The shield is on the Protektor's back: blocked when it faces away from us.
	var off: Vector2 = lp - m.CENTER
	return off.length_squared() > 0.0001 and off.normalized().dot(-m.facing) >= SHIELD_THRESHOLD


func _stagger() -> void:
	## A lunge blocked by the shield: the boss is knocked back reeling, can't
	## attack for STAGGER_SEC, and opens (after_block bosses) for longer than
	## a blocked shot gives. The mission plays the big block.
	_lunging = 0.0
	_stagger_t = STAGGER_SEC
	_flash_t = 0.3
	_tell_t = 0.0
	var o = (phases[phase] if phase >= 0 and phase < phases.size() else {}).get("open", "always")
	if o is Dictionary and str(o.get("type", "")) == "after_block":
		_open_wait = 0.0
		_capped_t = 0.0
		_open_t = float(o.get("sec", 3.0)) + STAGGER_OPEN_BONUS
	m.on_boss_staggered(self)


func _stagger_move(sd: float) -> void:
	## Thrown back past its post, then drifting home while it reels.
	var k := 1.0 - _stagger_t / STAGGER_SEC
	if k < 0.25:
		dist = move_toward(dist, home_dist + 26.0, sd * 420.0)
	else:
		dist = move_toward(dist, home_dist, sd * 40.0)
	angle += sin(_clock * 23.0) * 0.6 * sd * (1.0 - k)


func apply_damage(amount: float) -> bool:
	if not can_be_hit() or amount <= 0.0:
		return false
	if not can_take_damage():
		if _shut_spark_t <= 0.0:
			_shut_spark_t = 0.12
			m.on_boss_deflect(self)
		_shield_hit = 0.18
		return false
	hp -= amount
	_win_dmg += amount
	if _win_dmg >= _window_cap() and hp > 0.0:
		# this window has given all it will: slam shut until the next one
		_capped_t = 3.0
		_open_t = 0.0
		_flash_t = maxf(_flash_t, 0.2)
	# a quick half-flash per hit: a stream of bolts mustn't keep it white
	_flash_t = maxf(_flash_t, 0.05)
	if hp <= 0.0:
		hp = 0.0
		die(false)
		return true
	var want := _phase_for_hp()
	if want != phase:
		_set_phase(want)
	return false


func score_value() -> int:
	return int(def.get("score", int(max_hp) * 100))


func die(was_blocked: bool) -> void:
	if dying:
		return
	dying = true
	defeated.emit(score_value(), was_blocked)
	m.on_boss_died(self)


# ---------------------------------------------------------------- visuals --

func _refresh_sprite() -> void:
	var frame := int(_anim * 6.0) % 4
	if ship:
		var hi := posmod(int(round(heading / (TAU / ArtMission.SHIP_HEADINGS))), ArtMission.SHIP_HEADINGS)
		_head_rest = wrapf(heading - hi * TAU / ArtMission.SHIP_HEADINGS, -PI, PI)
		spr.texture = Art.warship(boss_id, def.get("art", {}), color, d, hi, frame, open, damage_stage(), pose)
		spr.scale = Vector2.ONE
		spr.modulate.a = _warp_alpha()
		return
	if escort:
		var deg := posmod(roundi(rad_to_deg((m.CENTER - lp).angle())), 360)
		spr.texture = Art.escort(d, deg, frame, roundi(_plates * ArtEnemyTerra.ESCORT_STEPS), _tell_t > 0.0)
		spr.scale = Vector2.ONE
		spr.modulate.a = _warp_alpha()
		return
	var look := posmod(int(round((m.CENTER - lp).angle() / (TAU / 8.0))), 8)
	spr.texture = Art.boss(boss_id, def.get("art", {}), color, d, look, frame, open)
	spr.scale = Vector2.ONE
	spr.modulate.a = _warp_alpha()


func _visual_tick(delta: float) -> void:
	if escort:
		_plates = move_toward(_plates, 1.0 if open else 0.0, delta * 6.0)
	_refresh_sprite()
	var flash := 0.0
	var fcol := Pal.WHITE
	_jitter = Vector2.ZERO
	var t := Time.get_ticks_msec() / 1000.0
	if _tell_t > 0.0:
		flash = 0.35 + 0.65 * (sin(t * TAU * 8.0) * 0.5 + 0.5)
		fcol = Pal.BLOOD
		_jitter = Vector2(randf_range(-1, 1), randf_range(-1, 1))
	if _invuln_t > 0.0 and not _xf_on:
		flash = maxf(flash, 0.6 if int(t * 16.0) % 2 == 0 else 0.0)
	if str(_dp.get("stage", "")) == "vent" and flash <= 0.0:
		# venting: hot, cooling as the window runs. A warship only blushes
		# (its gunmetal stays gunmetal); the heat shows at its core
		var cool := float(phases[phase].get("drone_phase", {}).get("cool_sec", 5.5))
		var heat := 1.0 - clampf(float(_dp.t) / cool, 0.0, 1.0)
		flash = (0.18 if ship else 0.45) * heat * (0.8 + 0.2 * sin(t * 12.0))
		fcol = Pal.EMBER.lerp(Pal.WHITE, 0.35) if ship else Pal.EMBER
		if ship and randf() < 0.5 * heat + 0.1:
			var cp := position - Vector2.from_angle(heading) * d * 0.04
			m.fx.particle(cp + Vector2(randf_range(-2, 2), randf_range(-2, 2)), Vector2(randf_range(-6, 6), randf_range(-14, -4)), 0.35, Pal.EMBER.lerp(Pal.LEMON, randf() * 0.6), {"size": 2.0, "size_end": 0.5})
	if _flash_t > 0.0:
		flash = maxf(flash, 1.0 if _flash_t > 0.06 else 0.5)
		fcol = Pal.WHITE
		_jitter += Vector2(randf_range(-1, 1), randf_range(-1, 1))
	if _enter_t > 0.0 and str(def.get("entrance", "glide")) != "warp":
		spr.modulate.a = 1.0 - _enter_t / ENTER_SEC * 0.6
	# reeling from a blocked lunge: a dizzy rock that settles
	var reel := _stagger_t / STAGGER_SEC
	spr.rotation = sin(t * 18.0) * 0.32 * reel + (_head_rest if ship else 0.0)
	if reel > 0.0 and int(t * 10.0) % 3 == 0:
		var sa := t * 9.0
		m.fx.particle(position + Vector2(cos(sa) * d * 0.4, -d * 0.45 + sin(sa) * 3.0), Vector2.ZERO, 0.25, Pal.LEMON, {"size": 2.0, "size_end": 0.5})
	mat.set_shader_parameter("flash", flash)
	mat.set_shader_parameter("flash_color", fcol)
	sync_pos()
	if ship:
		_ship_fx(delta)
		return
	_trail_t -= delta
	if _trail_t <= 0.0:
		_trail_t = 0.08
		if escort:
			# exhaust off its twin engines
			var fwd: Vector2 = (m.CENTER - lp).normalized()
			var eng: Vector2 = position - fwd * d * 0.55 + fwd.orthogonal() * d * 0.15 * (1.0 if randf() < 0.5 else -1.0)
			m.fx.particle(eng, -fwd * randf_range(12.0, 20.0), 0.35, Pal.GLOW.lerp(Pal.WHITE, 0.2), {"size": 2.0, "size_end": 0.5})
			return
		var a := randf() * TAU
		m.fx.particle(position + Vector2.from_angle(a) * d * 0.45, Vector2.from_angle(a) * 6.0, 0.4, color.lerp(Pal.WHITE, 0.3), {"size": 2.0, "size_end": 0.5})


func _ship_fx(delta: float) -> void:
	## Engine exhaust off the stern, and smoke and sparks as the hull is hurt.
	var fwd := Vector2.from_angle(heading)
	var side := fwd.orthogonal()
	var stern := position - fwd * d * 0.5
	if _warp_alpha() < 0.5:
		return
	_trail_t -= delta
	if _trail_t <= 0.0:
		# a flare (a run or dive about to go) burns hotter and longer
		var flare := _flare_t > 0.0
		_trail_t = 0.02 if flare else 0.05
		var off := side * d * 0.13 * float(randi_range(-1, 1))
		m.fx.particle(stern + off, -fwd * randf_range(18.0, 30.0) * (2.2 if flare else 1.0) + side * randf_range(-3.0, 3.0), 0.45 if flare else 0.35, Pal.WHITE if flare else Pal.FROST.lerp(Pal.WHITE, 0.3), {"size": 3.0 if flare else 2.0, "size_end": 0.5})
	var dmg := damage_stage()
	if dmg <= 0:
		return
	_smoke_t -= delta
	if _smoke_t <= 0.0:
		_smoke_t = 0.22 if dmg == 1 else 0.1
		var p := position + fwd * d * randf_range(-0.3, 0.3) + side * d * randf_range(-0.1, 0.1)
		m.fx.particle(p, Vector2(randf_range(-4, 4), randf_range(-10, -4)), 0.8, Pal.SLATE.lerp(Pal.INK, 0.3), {"size": 3.0, "size_end": 1.0})
		if dmg >= 2 and randf() < 0.5:
			m.fx.particle(p, Vector2(randf_range(-20, 20), randf_range(-20, 20)), 0.25, Pal.EMBER, {"size": 1.5, "size_end": 0.5})


# ------------------------------------------------------------- transform --
## A phase transform (Mission.begin_boss_transform): the boss reconfigures
## for its new phase while play is frozen. A warship slides between poses
## (wings, bays, dish) with sparks and clanks; any other boss swells and
## shudders. The phase's pose (transform.pose, or the phase's own pose) is
## where it ends up.

var _xf_from := {}
## Bumped each phase change; queued volley shots from an older phase don't fire.
var _gen := 0
var _xf_to := {}
var _xf_spark := 0.0
## In a transform: no invulnerability blink, so the change can be seen.
var _xf_on := false
var _xf_dist := 0.0
## How far a transforming boss pulls in toward the planet (it eases back after).
const XF_PULL := 40.0
var _xf_beat := 0


func transform_begin(xform: Dictionary) -> void:
	_xf_from = pose.duplicate()
	_xf_to = pose.duplicate()
	_xf_to.merge(phases[phase].get("pose", {}), true)
	_xf_to.merge(xform.get("pose", {}), true)
	_xf_beat = 0
	_xf_on = true
	_ms = {}
	_ms_key = ""
	_face = "planet"
	_atk_hold = 0.0
	_dp = {}
	_xf_dist = dist
	_lunging = 0.0
	_tell_t = 0.0
	_flash_t = 0.0
	open = false


func transform_tick(a: float, delta: float) -> void:
	var e := smoothstep(0.0, 1.0, a)
	for key in _xf_to:
		pose[key] = lerpf(float(_xf_from.get(key, _xf_to[key])), float(_xf_to[key]), e)
	# three mechanical beats: unlatch, the slide, lock home
	var beats := [0.05, 0.45, 0.92]
	while _xf_beat < beats.size() and a >= beats[_xf_beat]:
		match _xf_beat:
			0:
				Sfx.play("latch", 0.7, -4.0)
			1:
				Sfx.play("assemble", 0.8, -4.0)
			2:
				Sfx.play("heavy_door", 0.9, -2.0)
				m.shake(3.0, 0.2)
				m.fx.ring(position, d * 0.3, d * 0.75, 0.35, Pal.GLOW, 1.0, 1.0)
		_xf_beat += 1
	_xf_spark -= delta
	if _xf_spark <= 0.0 and a > 0.0 and a < 1.0:
		_xf_spark = 0.04
		var fwd := Vector2.from_angle(heading if ship else 0.0)
		var p := position + (fwd * d * randf_range(-0.4, 0.4) + fwd.orthogonal() * d * randf_range(-0.25, 0.25) if ship else Vector2.from_angle(randf() * TAU) * d * 0.4)
		m.fx.burst(p, 3, [Pal.LEMON, Pal.WHITE, Pal.GLOW], Vector2(15, 45), Vector2(0.1, 0.25))
	_anim += delta
	# it looms in toward the planet while it reconfigures (a boss that keeps
	# its distance, min_dist, holds still: the zoom alone brings it close)
	var pull := 0.0 if min_dist > 0.0 else XF_PULL
	dist = _xf_dist - pull * sin(minf(a * 1.6, 1.0) * PI * 0.5)
	lp = m.CENTER + Vector2.from_angle(angle) * dist
	if ship:
		heading = (m.CENTER - lp).angle() if face_lock else lerp_angle(heading, (m.CENTER - lp).angle(), clampf(delta * 3.0, 0.0, 1.0))
		_prev_lp = lp
	_visual_tick(delta)
	if not ship:
		spr.scale = Vector2.ONE * (1.0 + 0.12 * sin(a * PI))
		spr.rotation = sin(a * TAU * 3.0) * 0.06 * (1.0 - a)


func transform_end() -> void:
	_xf_on = false
	if not _xf_to.is_empty():
		pose = _xf_to.duplicate()
	_xf_beat = 3
	spr.scale = Vector2.ONE
	spr.rotation = 0.0
	_flash_t = 0.3


# -------------------------------------------------------------- flight ---
## Flight moves (any boss can use them; a warship turns to match). Each is
## telegraphed before it commits: an engine flare plus a marker.
##   strafe     {sec, span_deg, tell, shots, speed, every, first}: a straight
##              run across a chord of the arena, nose along the run, firing
##              `shots` broadside shots at the planet as it passes
##   dive       {sec, depth, drift_deg, tell, every, first}: in toward the
##              planet to `depth` and back out, never touching it
##   warp       {out, mark, every, first}: fades out, the arrival point is
##              marked for `mark` s (at least 0.8), then it flashes back in.
##              It only arrives in front of where the player faces (never
##              behind them) and holds fire for a second after
##   weave      {cycle, amp_deg, depth, drift_deg}: a lazy figure-eight at range
##   broadside  {turn_side}: stops and swings its hull side-on to the planet
##   sequence   {steps: [move + sec, ...]}: plays its steps in turn, each for
##              its sec (a strafe/dive/warp step does one run, and a step
##              never cuts a run short)

var _path_on := false
var _face := "planet"
## The current flight move's own state (reset when the move changes).
var _ms := {}
var _ms_key := ""
var _seq_i := 0
var _seq_t := 0.0
var _seq_of: Dictionary = {}
var _atk_hold := 0.0
var _flare_t := 0.0
## The nearest a dive comes to the planet's centre, at least.
const DIVE_MIN := 110.0


func _sequence_step(seq: Dictionary, sd: float) -> Dictionary:
	var steps: Array = seq.get("steps", [])
	if steps.is_empty():
		return {}
	if not is_same(_seq_of, seq):
		_seq_of = seq
		_seq_i = 0
		_seq_t = 0.0
	_seq_t += sd
	var st: Dictionary = steps[_seq_i % steps.size()]
	if _seq_t >= float(st.get("sec", 4.0)) and not bool(_ms.get("busy", false)):
		_seq_i = (_seq_i + 1) % steps.size()
		_seq_t = 0.0
		st = steps[_seq_i]
		_ms_key = ""   # a fresh run of the next step
	var tagged := st.duplicate()
	tagged["_step"] = _seq_i
	return tagged


func _warp_entrance(k: float) -> void:
	## Drops out of warp over the planet: light pulls in from all round the
	## point where it will be, a ring tightens on it, and it snaps into being
	## at the end (Mission._boss_intro's flash and shockwave).
	dist = home_dist
	var at: Vector2 = (m.CENTER + Vector2.from_angle(angle) * dist) * m.K
	if k < 0.85:
		for n in 3:
			var dir := Vector2.from_angle(randf() * TAU)
			var r := d * randf_range(0.45, 1.0) * (1.0 - k * 0.5)
			m.fx.particle(at + dir * r, -dir * r / 0.2, 0.2, Pal.WHITE if randf() < 0.5 else Pal.GLOW, {"size": 1.5, "size_end": 1.0})
		if int(k * 12.0) != int((k - 0.02) * 12.0):
			m.fx.ring(at, d * 0.15, d * (0.9 - k * 0.6), 0.25, Pal.GLOW, 1.0, 1.0)


func _warping() -> bool:
	## Mid-warp (or about to: the shield dropping first), or warping in.
	if _enter_t > 0.0 and str(def.get("entrance", "glide")) == "warp":
		return true
	return _path_on and ["drop", "fade", "mark", "gone", "in"].has(str(_ms.get("stage", "")))


func _warp_alpha() -> float:
	if _enter_t > 0.0 and str(def.get("entrance", "glide")) == "warp":
		var k := 1.0 - _enter_t / ENTER_SEC
		return clampf((k - 0.82) / 0.12, 0.0, 1.0)
	match str(_ms.get("stage", "")):
		"fade":
			return 1.0 - clampf(float(_ms.t) / maxf(0.05, float(_ms.get("out", 0.35))), 0.0, 1.0)
		"mark", "gone":
			return 0.0
		"in":
			return clampf(float(_ms.t) / 0.2, 0.0, 1.0)
	return 1.0


func _warped_out() -> bool:
	return str(_ms.get("stage", "")) == "gone" or str(_ms.get("stage", "")) == "mark"


func _set_polar(p: Vector2) -> void:
	var off: Vector2 = p - m.CENTER
	angle = off.angle()
	dist = off.length()


func _path_move(mv: Dictionary, sd: float) -> void:
	var key := "%d:%s:%s" % [phase, mv.get("type", ""), mv.get("_step", "")]
	if key != _ms_key:
		_ms_key = key
		_ms = {"wait": float(mv.get("first", 0.3)), "stage": "idle", "t": 0.0, "base": angle, "side": 1.0}
		_face = "planet"
	_path_on = true
	var typ := str(mv.get("type", ""))
	match typ:
		"weave":
			_ms.t = float(_ms.t) + sd
			var w := TAU / float(mv.get("cycle", 6.0))
			_ms.base = float(_ms.base) + deg_to_rad(float(mv.get("drift_deg", 6.0))) * sd
			var target := float(_ms.base) + deg_to_rad(float(mv.get("amp_deg", 30.0))) * sin(w * float(_ms.t))
			angle = lerp_angle(angle, target, clampf(sd * 4.0, 0.0, 1.0))
			var want_d := home_dist - float(mv.get("depth", 25.0)) * (0.5 - 0.5 * cos(2.0 * w * float(_ms.t)))
			dist = move_toward(dist, want_d, sd * 80.0)
			_face = "planet"
		"broadside":
			if str(_ms.stage) == "idle":
				_ms.stage = "hold"
				var ts := float(mv.get("turn_side", 0.0))
				_ms.side = ts if ts != 0.0 else (1.0 if randf() < 0.5 else -1.0)
				_flare_t = 0.5
			dist = move_toward(dist, home_dist, sd * 60.0)
			_face = "broadside"
		"strafe":
			_strafe(mv, sd)
		"dive":
			_dive(mv, sd)
		"warp":
			_warp(mv, sd)


func _strafe(mv: Dictionary, sd: float) -> void:
	var tell := maxf(0.8, float(mv.get("tell", 0.9)))
	var run := float(mv.get("sec", 2.4))
	match str(_ms.stage):
		"idle":
			dist = move_toward(dist, home_dist, sd * 120.0)
			_ms.wait = float(_ms.wait) - sd
			if float(_ms.wait) <= 0.0:
				# pick the chord: from here, swinging span_deg round the planet
				var span := deg_to_rad(float(mv.get("span_deg", 100.0)))
				var sgn := 1.0 if randf() < 0.5 else -1.0
				_ms.a = lp
				_ms.b = m.CENTER + Vector2.from_angle(angle + span * sgn) * home_dist
				# its broadside, planned like any attack: wait a beat if it
				# wouldn't be fair alongside what's already coming
				var plan := []
				var n := int(mv.get("shots", 3))
				var sspd := minf(float(mv.get("speed", 160.0)), shot_cap)
				for j in n:
					var f := (j + 1.0) / (n + 1.0)
					var pos: Vector2 = Vector2(_ms.a).lerp(_ms.b, smoothstep(0.0, 1.0, f))
					plan.append([tell + run * f + maxf(0.0, pos.distance_to(m.CENTER) - m.PLAYER_RADIUS) / sspd, rad_to_deg((pos - m.CENTER).angle())])
				if fair_planned and not _fits(plan):
					_ms.wait = 0.3
					return
				_commit(plan)
				_ms.stage = "tell"
				_ms.t = 0.0
				_ms.busy = true
				_ms.fired = 0
				_tell(tell)
				_flare_t = tell
		"tell":
			_ms.t = float(_ms.t) + sd
			_face = "travel"
			# the run's line, dotted across the arena
			if int(float(_ms.t) * 20.0) % 3 == 0:
				var k := randf()
				var p: Vector2 = Vector2(_ms.a).lerp(_ms.b, k)
				m.fx.particle((p * m.K).round(), Vector2.ZERO, 0.25, Pal.GLOW.lerp(Pal.INK, 0.3), {"size": 1.5, "size_end": 0.5})
			# nose round toward the run before it goes
			heading = lerp_angle(heading, (Vector2(_ms.b) - Vector2(_ms.a)).angle(), clampf(sd * 4.0, 0.0, 1.0))
			if float(_ms.t) >= tell:
				_ms.stage = "run"
				_ms.t = 0.0
				Sfx.play("thrust", 1.0, -8.0)
		"run":
			_ms.t = float(_ms.t) + sd
			_face = "travel"
			var k := clampf(float(_ms.t) / run, 0.0, 1.0)
			_set_polar(Vector2(_ms.a).lerp(_ms.b, smoothstep(0.0, 1.0, k)))
			# broadside shots spaced through the middle of the run
			var n := int(mv.get("shots", 3))
			while int(_ms.fired) < n and k >= (float(_ms.fired) + 1.0) / (n + 1.0):
				_ms.fired = int(_ms.fired) + 1
				_bow_shot(float(mv.get("speed", 160.0)), 6.0, 1.0, str(mv.get("shot", "")))
			if k >= 1.0:
				_ms.stage = "idle"
				_ms.wait = float(mv.get("every", 5.0))
				_ms.busy = false
				_face = "planet"


func _dive(mv: Dictionary, sd: float) -> void:
	var tell := maxf(0.6, float(mv.get("tell", 0.7)))
	var run := float(mv.get("sec", 1.8))
	match str(_ms.stage):
		"idle":
			dist = move_toward(dist, home_dist, sd * 120.0)
			_ms.wait = float(_ms.wait) - sd
			if float(_ms.wait) <= 0.0:
				_ms.stage = "tell"
				_ms.t = 0.0
				_ms.busy = true
				_ms.a0 = angle
				_ms.drift = deg_to_rad(float(mv.get("drift_deg", 30.0))) * (1.0 if randf() < 0.5 else -1.0)
				_tell(tell)
				_flare_t = tell
		"tell":
			_ms.t = float(_ms.t) + sd
			# it backs off a touch, gathering itself
			dist = move_toward(dist, home_dist + 10.0, sd * 30.0)
			if float(_ms.t) >= tell:
				_ms.stage = "run"
				_ms.t = 0.0
				Sfx.play("thrust", 0.8, -6.0)
		"run":
			_ms.t = float(_ms.t) + sd
			var k := clampf(float(_ms.t) / run, 0.0, 1.0)
			var depth := maxf(DIVE_MIN, float(mv.get("depth", 115.0)))
			dist = lerpf(home_dist, depth, sin(k * PI))
			angle = float(_ms.a0) + float(_ms.drift) * smoothstep(0.0, 1.0, k)
			if k >= 1.0:
				_ms.stage = "idle"
				_ms.wait = float(mv.get("every", 5.0))
				_ms.busy = false


func _warp(mv: Dictionary, sd: float) -> void:
	var out := float(mv.get("out", 0.35))
	var mark := maxf(0.8, float(mv.get("mark", 0.9)))
	match str(_ms.stage):
		"idle":
			dist = move_toward(dist, home_dist, sd * 120.0)
			_ms.wait = float(_ms.wait) - sd
			if float(_ms.wait) <= 0.0:
				# the bow shield winks out first; the warp starts once it's gone
				_ms.stage = "drop" if _shield_k > 0.0 else "fade"
				_ms.out = out
				_ms.t = 0.0
				_ms.busy = true
				if str(_ms.stage) == "fade":
					Sfx.play("warp", 1.2, -6.0)
		"drop":
			_ms.t = float(_ms.t) + sd
			if _shield_k <= 0.0:
				_ms.stage = "fade"
				_ms.t = 0.0
				Sfx.play("warp", 1.2, -6.0)
		"fade":
			_ms.t = float(_ms.t) + sd
			if float(_ms.t) >= out:
				# arrive in front of the player (within 70 degrees of where
				# they face), never behind them, and not where it already is
				var fa: float = m.facing.angle()
				var dest := fa + deg_to_rad(randf_range(20.0, 70.0)) * (1.0 if randf() < 0.5 else -1.0)
				if absf(wrapf(dest - angle, -PI, PI)) < deg_to_rad(30.0):
					dest = fa - wrapf(dest - fa, -PI, PI)
				_ms.dest = dest
				_ms.stage = "mark"
				_ms.t = 0.0
		"mark":
			_ms.t = float(_ms.t) + sd
			var dp: Vector2 = m.CENTER + Vector2.from_angle(float(_ms.dest)) * home_dist
			if int(float(_ms.t) * 10.0) != int((float(_ms.t) - sd) * 10.0):
				m.fx.ring((dp * m.K).round(), 2.0, d * 0.45, 0.3, Pal.GLOW, 1.0, 1.0)
			if float(_ms.t) >= mark:
				angle = float(_ms.dest)
				dist = home_dist
				lp = m.CENTER + Vector2.from_angle(angle) * dist
				_prev_lp = lp
				heading = (m.CENTER - lp).angle()
				_ms.stage = "in"
				_ms.t = 0.0
				_flash_t = 0.3
				_atk_hold = 1.0
				m.fx.ring(position, 2.0, d * 0.7, 0.35, Pal.WHITE, 1.0, 1.0)
				Sfx.play("warp_hit", 1.0, -6.0)
		"in":
			_ms.t = float(_ms.t) + sd
			if float(_ms.t) >= 0.2:
				_ms.stage = "idle"
				_ms.wait = float(mv.get("every", 6.0))
				_ms.busy = false


# ------------------------------------------------------------- drone phase --
## A phase with a drone_phase block (data/bosses.json) alternates two steps:
##   deploy  the boss goes frantic, darting about the arena edge with its
##           bays open, and launches Virex drones from its bays (one every
##           launch_every s, never more than max_alive of them alive). It is
##           sealed and its own attacks hold: the drones are the threat.
##   vent    it overheats and stops, steam pouring off it, CORE VENTING, and
##           is open for cool_sec whether or not drones remain, then seals
##           and deploys again.
## {deploy_sec, launch_every, max_alive, enemy_types: [...], cool_sec,
##  dart_every, dart_deg}. The phase's window_cap can be larger than the
## boss's (the vent is the reward beat). Drones it launched are cleared when
## it dies (Mission.on_boss_died).

var _dp := {}


func _drone_phase(dp: Dictionary, sd: float) -> void:
	if _dp.is_empty():
		_dp = {"stage": "deploy", "t": 0.0, "launch": 0.6, "dart": 0.0, "n": 0}
		_dp_enter("deploy")
	_dp.t = float(_dp.t) + sd
	_path_on = true
	match str(_dp.stage):
		"deploy":
			pose.bays = move_toward(float(pose.get("bays", 0.0)), 1.0, sd * 3.0)
			# frantic darts round the arena edge
			_dp.dart = float(_dp.dart) - sd
			if float(_dp.dart) <= 0.0:
				_dp.dart = float(dp.get("dart_every", 0.7)) * randf_range(0.8, 1.2)
				var step := deg_to_rad(float(dp.get("dart_deg", 55.0))) * randf_range(0.5, 1.0) * (1.0 if randf() < 0.5 else -1.0)
				_dp.to_a = angle + step
				_dp.to_d = home_dist - randf_range(0.0, 25.0)
				_flare_t = 0.25
			angle = lerp_angle(angle, float(_dp.get("to_a", angle)), clampf(sd * 5.0, 0.0, 1.0))
			dist = move_toward(dist, float(_dp.get("to_d", home_dist)), sd * 90.0)
			_dp.launch = float(_dp.launch) - sd
			if float(_dp.launch) <= 0.0:
				_dp.launch = float(dp.get("launch_every", 0.9))
				if _bay_drones() < int(dp.get("max_alive", 4)):
					_launch_drone(dp)
			if float(_dp.t) >= float(dp.get("deploy_sec", 5.0)):
				_dp_enter("vent")
		"vent":
			pose.bays = move_toward(float(pose.get("bays", 1.0)), 0.0, sd * 2.0)
			dist = move_toward(dist, home_dist, sd * 40.0)
			# steam off the hull, thinning as it cools
			var k := 1.0 - clampf(float(_dp.t) / float(dp.get("cool_sec", 5.5)), 0.0, 1.0)
			for puff in 2:
				if randf() > 0.7 * k + 0.15:
					continue
				var off := Vector2(randf_range(-0.3, 0.3), randf_range(-0.15, 0.15)) * d
				if ship:
					var fwd := Vector2.from_angle(heading)
					off = fwd * d * randf_range(-0.3, 0.3) + fwd.orthogonal() * d * randf_range(-0.15, 0.15)
				m.fx.particle(position + off, Vector2(randf_range(-8, 8), randf_range(-26, -12)), 0.9, Pal.WHITE.lerp(Pal.STEEL, randf() * 0.4), {"size": 4.0, "size_end": 1.5})
			if float(_dp.t) >= float(dp.get("cool_sec", 5.5)):
				_dp_enter("deploy")


func _dp_enter(stage: String) -> void:
	_dp.stage = stage
	_dp.t = 0.0
	if stage == "vent":
		# a fresh window: nothing left over from before caps it
		_capped_t = 0.0
		_win_dmg = 0.0
		_flash_t = maxf(_flash_t, 0.3)
		m.shake(3.0, 0.3)
		Sfx.play("shutdown", 1.3, -6.0)
		m._popup(position + Vector2(0, -d * 0.45), "CORE VENTING", Pal.GLOW)
	else:
		_dp.launch = 0.5
		Sfx.play("alarm", 1.2, -12.0)
		m._popup(position + Vector2(0, -d * 0.45), "DRONES", Pal.BLOOD.lerp(Pal.WHITE, 0.3))


func _bay_drones() -> int:
	return m.threats.filter(func(x): return is_instance_valid(x) and not x.dying and x.has_meta("bay_of") and x.get_meta("bay_of") == get_instance_id()).size()


func _launch_drone(dp: Dictionary) -> void:
	## Out of a hangar bay: from the ship's flank, with a pop of light, so the
	## player sees where each drone comes from.
	var types: Array = dp.get("enemy_types", ["drone_basic"])
	var kind := str(types[int(_dp.n) % types.size()])
	_dp.n = int(_dp.n) + 1
	var at := lp
	if ship:
		var fwd := Vector2.from_angle(heading)
		at = lp + fwd * size * (-0.24 if int(_dp.n) % 2 == 0 else 0.1) + fwd.orthogonal() * size * 0.12 * (1.0 if int(_dp.n) % 4 < 2 else -1.0)
	var ev := {"enemy_type": kind, "spawn_side": "at", "at": at}
	if ship:
		# deployed: it comes up out of the bay (behind the hull) and drifts
		# clear of the flank before it flies
		var side: float = signf((at - lp).dot(Vector2.from_angle(heading).orthogonal()))
		ev.look = str(dp.get("look", "aegis_drone"))
		ev.deploy_sec = float(dp.get("deploy_sec", 0.7))
		ev.size = float(dp.get("drone_size", 28.0))
		ev.deploy_vel = Vector2.from_angle(heading).orthogonal() * (side if side != 0.0 else 1.0) * size * 0.5
	var base: float = float(m.enemy_configs().get(kind, {}).get("move_speed", 110.0))
	# launched from close in, so they fly slower than drones from the edge
	ev.move_speed = base * float(dp.get("speed_k", 0.8))
	m._spawn(ev)
	var th = m.threats[m.threats.size() - 1]
	th.set_meta("bay_of", get_instance_id())
	# drawn behind the warship
	m.threat_root.move_child(th, get_index())
	m.fx.burst((at * m.K).round(), 8, [Pal.GLOW, Pal.WHITE], Vector2(20, 60), Vector2(0.1, 0.3))
	Sfx.play("portal", 1.4, -10.0)


class FrontShield extends Node2D:
	## The bow shield: a curved energy screen just ahead of the warship's
	## nose, toward the planet, while it can't be damaged. It fades in and
	## out with _shield_k, shimmers, and flares where shots strike it.
	var b

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var k: float = b._shield_k
		if k <= 0.01 or b.dying:
			return
		var K: float = b.m.K
		var fwd := Vector2.from_angle(b.heading)
		# a dome over the whole front half: the ship sits behind it
		var r: float = b.size * 0.55 * K
		var c: Vector2 = Vector2.ZERO
		var t := Time.get_ticks_msec() / 1000.0
		var hit: float = clampf(b._shield_hit / 0.18, 0.0, 1.0)
		var col := Pal.GLOW.lerp(Pal.FROST, 0.5).lerp(Pal.WHITE, 0.2 + 0.6 * hit)
		var a0: float = b.heading - deg_to_rad(45.0)
		var a1: float = b.heading + deg_to_rad(45.0)
		var al := k * (0.55 + 0.15 * sin(t * 6.0) + 0.3 * hit)
		draw_arc(c, r + 1.0, a0, a1, 24, Color(col, al * 0.35), 3.0)
		draw_arc(c, r, a0, a1, 24, Color(col, al), 1.0)
		# hex-cell glints drifting along the screen
		for i in 5:
			var u := fposmod(t * 0.35 + i / 5.0, 1.0)
			var ang := lerpf(a0, a1, u)
			var q := (c + Vector2.from_angle(ang) * r).round()
			draw_rect(Rect2(q, Vector2.ONE), Color(Pal.WHITE, al * sin(u * PI)))
