class_name Threat
extends Node2D
## One enemy. Behaviour is a straight port of Protektor's EnemySquare and runs in
## the original 480x480 logical space (lp); the node is only its pixel-art face.

signal defeated(score_value: int, was_blocked: bool)

const SHIELD_THRESHOLD := 0.50
const FAST_SPAWN_PORTAL_SEC := 0.55
const CARDINAL_SIDES := ["north", "east", "south", "west"]
const OCTANT_SIDES := ["north", "north_east", "east", "south_east", "south", "south_west", "west", "north_west"]

const FLASH_SHADER := """
shader_type canvas_item;
uniform float flash = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	COLOR = vec4(mix(c.rgb * COLOR.rgb, flash_color.rgb, flash), c.a * COLOR.a);
}
"""
static var _shader: Shader

## Motion blur for a drifting rock: a quad three times the sprite's size, drawn
## behind it. Each pixel looks up to `reach` px ahead along the flight for the
## rock and takes its colour, fading in steps; streaks differ row by row so
## the tail is ragged, not a smooth smear.
const BLUR_SHADER := """
shader_type canvas_item;
uniform vec2 dir = vec2(1.0, 0.0);
uniform float reach = 14.0;
void vertex() {
	VERTEX *= 3.0;
	UV = (UV - 0.5) * 3.0 + 0.5;
}
void fragment() {
	vec2 px = floor(UV / TEXTURE_PIXEL_SIZE) + 0.5;
	float row = floor(dot(px, vec2(-dir.y, dir.x)) / 1.5);
	float len = reach * (0.35 + 0.65 * fract(sin(row * 12.9898) * 43758.5453));
	vec3 sum = vec3(0.0);
	float n = 0.0;
	float first = -1.0;
	for (float i = 1.0; i <= len; i += 1.0) {
		vec2 at = (floor(px + dir * i) + 0.5) * TEXTURE_PIXEL_SIZE;
		if (at.x < 0.0 || at.y < 0.0 || at.x > 1.0 || at.y > 1.0) {
			continue;
		}
		vec4 c = textureLod(TEXTURE, at, 0.0);
		if (c.a > 0.5) {
			if (first < 0.0) {
				first = i;
			}
			sum += c.rgb;
			n += 1.0;
		}
	}
	float a = first < 0.0 ? 0.0 : ceil((1.0 - first / (len + 1.0)) * 4.0) / 4.0;
	COLOR = vec4(sum / max(n, 1.0), a * 0.62);
}
"""
static var _blur_shader: Shader
## Tail length: a share of the rock's own size, so big ones streak further.
const BLUR_REACH := 0.75
var _blur: Sprite2D
## Loose rubble travelling with a drifting rock: [sprite, offset, wobble]
var _rubble := []

# --- config (same names as the original enemies.json / EnemySquare) -----
var move_speed := 100.0
var size := 22.0
var color := Color(0.95, 0.36, 0.36, 1.0)
var max_hp := 3.0
var hit_stun_sec := 0.16
var is_asteroid := false
var blockable_by_shield := false
var contact_damage := 1.0
var drone_type := "drone_basic"
var behavior_type := ""
var spawn_side := ""
var shifter_trigger_distance := 180.0
var shifter_turn_speed := 4.6
var sine_lateral_strength := 0.5
var sine_wave_speed := 5.2
var circle_shooter_hover_distance := 185.0
var circle_shooter_hold_sec := 1.2
var circle_shooter_post_shot_wait_sec := 0.75
var circle_shooter_turn_speed := 4.2
var circle_shooter_shoot_chance := 0.65
var circle_shooter_projectile_speed := 300.0
var circle_shooter_projectile_damage := 1.0
var circle_shooter_projectile_radius := 7.0
var spiral_turn_speed := 2.8
var spiral_turn_direction := 0
var spiral_trail_intensity := 1.0
var charger_approach_speed := 60.0
var charger_stop_distance := 180.0
var charger_hold_sec := 0.55
var charger_tell_sec := 0.6
var charger_flash_hz := 10.0
var charger_shake_amplitude := 4.0
var tank_move_interval_sec := 1.9
var tank_tell_sec := 0.7
var tank_flash_hz := 10.0
var tank_projectile_speed := 285.0
var tank_projectile_damage := 1.0
var tank_projectile_radius := 8.0
## Freeze-and-release (Glacien IX): a threat with hold_dist > 0 stops when it
## gets that close to the planet and waits, frosted, until the mission clock
## reaches release_at (or hold_sec after it froze), then carries on. It
## shakes and flashes for RELEASE_TELL seconds first. Frozen drones can be shot.
var hold_dist := 0.0
var hold_sec := 0.0
var release_at := -1.0
var _frozen := false
var _released := false
## Seconds until the thaw, counted down while frozen (the level clock can
## stand still behind a wait_until_clear gate, so it can't be used directly).
var _release_left := -1.0
## Viscera Nova intent: hold_style "watch" makes a held threat hover and
## pulse instead of frosting; wake_on "block" / "turn" releases it the moment
## the player blocks something / turns, and lunge_mult speeds it up when it
## goes. A retaliator (retaliate) answers a hit that doesn't kill it with a
## shot of its own RETALIATE_SEC later.
var hold_style := "frost"
var wake_on := ""
var lunge_mult := 1.0
var retaliate := false
## Umbra Vacua: a watcher with fire_on_turn stays put and fires each time the
## player turns (punish_on_rotation), until its hold runs out.
var fire_on_turn := false
var _turn_cd := 0.0
var _hold_facing := Vector2.ZERO
var _hold_blocks := 0
var _ret_t := -1.0
## Cross traffic (behavior_type "flyby"): a threat that passes the planet on
## a straight line and never closes on it. Mission sets the line from the
## spawn event (spawn_side "pass"): pass_mid is its nearest point to the
## planet, pass_dir the way it flies. It leaves at the far edge, scoring
## nothing. passes > 1: it turns round PATROL_HALF past the middle and flies
## the line again, that many times in all.
## With fire_every > 0 it shoots at the planet on that beat while it is in
## view, after a fire_tell wind-up. gun_art is a turret drawn over the hull
## that tracks the planet ("<gun_art>_charge" while winding up).
var pass_mid := Vector2.ZERO
var pass_dir := Vector2.ZERO
var passes := 1
var fire_first := 0.9
var fire_every := 0.0
var fire_tell := 0.6
var flyby_projectile_speed := 230.0
var gun_art := ""
var shot_style := ""
const PATROL_HALF := 150.0
const FLYBY_TURN_SEC := 0.9
var _fly_v := 0.0
var _fly_look := 0.0
var _fly_t := -1.0
var _gun: Sprite2D
const RETALIATE_SEC := 0.45
const RELEASE_TELL := 0.8

# --- runtime --------------------------------------------------------------
var m  # Mission
var lp := Vector2.ZERO
var hp := 0.0
var _hit_stun_left := 0.0
## Keeps moving and firing through hits (the orientation's tank).
var steady := false
var _flash_t := 0.0
var dying := false
var _move_dir := Vector2.ZERO
var _spawn_intro := 0.0
var _shifter_init := false
var _shifter_shifted := false
var _shifter_phase := "approach"
var _shifter_target_angle := 0.0
var _shifter_turn_dir := 1
var _shifter_side := ""
var _sine_t := 0.0
var _sine_sign := 1.0
var _sine_init := false
var _spiral_init := false
var _spiral_sign := 1
var _charger_init := false
var _charger_state := "approach"
var _charger_left := 0.0
var _tank_init := false
var _tank_state := "approach"
var _tank_left := 0.0
var _cs_init := false
var _cs_state := "entry"
var _cs_side := ""
var _cs_target_side := ""
var _cs_target_angle := 0.0
var _cs_turn_dir := 1
var _cs_left := 0.0

# --- visuals ---------------------------------------------------------------
var spr: Sprite2D
var mat: ShaderMaterial
var d := 12
var vis_kind := "drone_basic"
## Set by the spawn event: look swaps the art (e.g. aegis_drone);
## deploy_sec > 0 launches it from a boss's bay: it starts small and dark
## (far back, inside the hull) and grows and brightens as it drifts out
## along deploy_vel, untouchable and not yet advancing.
var look := ""
## What this planet calls it (its roster entry's name), "" for a base enemy.
var enemy_name := ""
## Roster option: an engine flare of this colour (hex) as it arrives.
var spawn_flare := ""
## Roster options for planet enemies whose warning is drawn in the art:
## tell_art is the art kind shown (pulsing) while a charger or tank winds
## up, in place of the colour flash (the shake stays); ghost_on leaves
## after-images ("always", or "charge" while a charger charges); trail_color
## (hex) colours the charge trail and the after-images.
var tell_art := ""
var ghost_on := ""
var trail_color := ""
## Roster options: bank_art (a sine weaver drawn banked into its turns:
## "<bank_art>_p" turning to its left of the planet line, "_n" to its
## right) and contrail (hex: a thin trail off its stern while it flies).
var bank_art := ""
var contrail := ""
## Roster option: art shown for a moment after a circle shooter fires.
var recoil_art := ""
## Roster option: extra spark colours (hex) burst out when it breaks up.
var break_colors: Array = []
## Whether this circle-shooter hold ends in a shot: rolled when the hold
## starts (-1 = not rolled), so a wind-up drawn in the art is never a feint.
var _cs_fire := -1
var deploy_sec := 0.0
var deploy_vel := Vector2.ZERO
var _deploy_t := 0.0
## after-images (Aegis bay ships): a fading copy of the sprite left behind
## every GHOST_EVERY seconds while it flies
const GHOST_EVERY := 0.045
const GHOST_LIFE := 0.22
var _ghost_t := 0.0
var _anim := 0.0
var _rock_v := 0
var _rock_spin := 0.0
var _trail_t := 0.0
var _jitter := Vector2.ZERO


func _ready() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = FLASH_SHADER
	hp = max_hp
	vis_kind = "asteroid" if is_asteroid else drone_type
	if behavior_type == "spiral":
		vis_kind = "spiral_drone"
	if look != "":
		vis_kind = look
	d = ArtMission.sprite_size("asteroid" if is_asteroid else vis_kind, size)
	spr = Sprite2D.new()
	mat = ShaderMaterial.new()
	mat.shader = _shader
	spr.material = mat
	add_child(spr)
	if gun_art != "":
		_gun = Sprite2D.new()
		_gun.material = mat
		add_child(_gun)
	if is_passing():
		_move_dir = pass_dir
		_fly_v = move_speed
		_fly_look = pass_dir.angle()
		_fly_t = fire_first
	_rock_v = randi() % 5
	# hazard frames a second: every rock makes at least one full turn while
	# it is on screen, either way round
	var turn_sec: float = randf_range(0.7, 0.95) * m.L * 0.5 / maxf(move_speed, 1.0)
	if is_cover():
		turn_sec = randf_range(2.6, 3.6) * sqrt(size / 35.0)   # big ones turn slower
		_dress_rock()
	_rock_spin = ArtMission.HAZARD_FRAMES / clampf(turn_sec, 0.6, 5.0) * (1.0 if randf() < 0.5 else -1.0)
	_anim = randf() * 10.0
	if not is_asteroid and drone_type == "drone_fast":
		_spawn_intro = FAST_SPAWN_PORTAL_SEC
		Sfx.play("portal", randf_range(0.9, 1.15), -14.0)
	elif deploy_sec > 0.0:
		_deploy_t = deploy_sec
		scale = Vector2(0.25, 0.25)
		spr.modulate = Color(0.35, 0.42, 0.4)
	elif not is_asteroid:
		scale = Vector2(0.2, 0.2)
		create_tween().tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_refresh_sprite()
	sync_pos()
	if spawn_flare != "" and not is_asteroid and deploy_sec <= 0.0:
		# a roster enemy lighting its engines as it arrives
		var back := -Vector2.from_angle(deg_to_rad(_look()))
		m.fx.burst(position + back * d * 0.45, 6, [Color(spawn_flare), Pal.WHITE], Vector2(12, 40), Vector2(0.1, 0.25), {"dir": back.angle(), "spread": 0.5})


func _dress_rock() -> void:
	## A drifting rock's motion blur and the rubble around it. Only for show:
	## shots pass the rubble.
	if m.training:
		return   # drills are outlines only
	# it never flashes, and the flash shader darkens what it draws
	spr.material = null
	if _blur_shader == null:
		_blur_shader = Shader.new()
		_blur_shader.code = BLUR_SHADER
	_blur = Sprite2D.new()
	var bm := ShaderMaterial.new()
	bm.shader = _blur_shader
	bm.set_shader_parameter("dir", pass_dir)
	bm.set_shader_parameter("reach", maxf(6.0, d * BLUR_REACH))
	_blur.material = bm
	_blur.show_behind_parent = true
	add_child(_blur)
	move_child(_blur, 0)
	var side := Vector2(-pass_dir.y, pass_dir.x)
	for k in randi_range(2, 4):
		var bit := Sprite2D.new()
		bit.texture = Art.hazard(vis_kind, randi_range(2, 5), k, randi() % ArtMission.HAZARD_FRAMES)
		bit.modulate = Color(0.8, 0.8, 0.86)
		var at := side * randf_range(0.45, 0.8) * d * (1.0 if randf() < 0.5 else -1.0) - pass_dir * randf_range(-0.3, 1.0) * d
		add_child(bit)
		move_child(bit, 1)
		_rubble.append([bit, at, randf() * TAU])


func sync_pos() -> void:
	position = (lp * m.K).round() + _jitter


func target() -> Vector2:
	return m.CENTER


# ------------------------------------------------------------------ tick ---

func tick(delta: float) -> void:
	if dying:
		return
	var sd: float = delta * m.pace()
	_anim += sd
	if _spawn_intro > 0.0:
		_spawn_intro = maxf(0.0, _spawn_intro - sd)
		if _spawn_intro <= 0.0:
			m.fx.ring(position, 2, 9, 0.25, Pal.SYNC, 1.0, 1.0)
		_refresh_sprite()
		sync_pos()
		return
	if _deploy_t > 0.0:
		_deploy_t = maxf(0.0, _deploy_t - sd)
		var k := 1.0 - _deploy_t / deploy_sec
		var e := 1.0 - pow(1.0 - k, 3.0)
		lp += deploy_vel * sd * (1.0 - k * 0.6)
		scale = Vector2.ONE * lerpf(0.25, 1.0, e)
		spr.modulate = Color(0.35, 0.42, 0.4).lerp(Color.WHITE, e)
		if _deploy_t <= 0.0:
			scale = Vector2.ONE
			spr.modulate = Color.WHITE
			m.fx.ring(position, 2, d * 0.7, 0.2, Pal.GLOW, 1.0, 1.0)
		_refresh_sprite()
		sync_pos()
		return
	if look == "aegis_drone" or ghost_on == "always" or (ghost_on == "charge" and behavior_type == "charger" and _charger_state == "charge"):
		_ghost_t -= sd
		if _ghost_t <= 0.0:
			_ghost_t = GHOST_EVERY
			_leave_ghost()
	if _hit_stun_left > 0.0:
		_hit_stun_left = maxf(0.0, _hit_stun_left - sd)
	if _flash_t > 0.0:
		_flash_t = maxf(0.0, _flash_t - sd)
	if _ret_t >= 0.0:
		_ret_t -= sd
		if _ret_t < 0.0 and m.alive and not m.finished:
			_fire(230.0, 1.0, 7.0, "boss")
	if _check_hold(sd):
		_visual_tick(sd)
		return
	if (_hit_stun_left <= 0.0 or steady) and m.alive:
		_update_movement(sd)
		if is_queued_for_deletion():
			return   # flew out of the arena
		_handle_target_contact()
		if dying:
			return
	_visual_tick(sd)
	var area := Rect2(Vector2.ZERO, Vector2(m.L, m.L)).grow(120.0)
	if not area.has_point(lp):
		m.remove_threat(self, false)


func _check_hold(sd: float) -> bool:
	## True while frozen in place.
	if hold_dist <= 0.0 or _released:
		return false
	if _release_left < 0.0 and release_at >= 0.0:
		# an absolute release time becomes a countdown from the spawn
		_release_left = maxf(0.3, release_at - m.level_t)
	if not _frozen:
		_release_left -= sd if _release_left > 0.0 else 0.0
		if lp.distance_to(target()) > hold_dist:
			return false
		_frozen = true
		if _release_left <= 0.0:
			_release_left = maxf(0.3, hold_sec)
		_hold_facing = m.facing
		_hold_blocks = m.block_count
		if hold_style == "frost":
			m.fx.ring(position, 2, d * 0.8, 0.3, Pal.FROST, 1.0, 1.0)
			Sfx.play("plate", 1.6, -16.0)
	_release_left -= sd
	if fire_on_turn:
		_turn_cd = maxf(0.0, _turn_cd - sd)
		if absf(m.facing.angle_to(_hold_facing)) > 0.6:
			_hold_facing = m.facing
			if _turn_cd <= 0.0 and m.alive:
				_turn_cd = 0.9
				m.on_tell(self, "tank")
				_fire(240.0, 1.0, 7.0, "boss")
	var woke: bool = (wake_on == "block" and m.block_count > _hold_blocks) or (wake_on == "turn" and absf(m.facing.angle_to(_hold_facing)) > 0.6)
	if _release_left <= 0.0 or woke:
		_frozen = false
		_released = true
		move_speed *= lunge_mult
		if hold_style == "frost":
			m.fx.burst(position, 8, [Pal.FROST, Pal.WHITE, Pal.SKY], Vector2(15, 50), Vector2(0.15, 0.35))
			Sfx.play("knock", 1.5, -12.0)
		else:
			m.on_tell(self, "charger")
		return false
	return true


func is_thawing() -> bool:
	return _frozen and _release_left <= RELEASE_TELL


func _update_movement(delta: float) -> void:
	match behavior_type:
		"shifter":
			_update_shifter(delta)
		"charger":
			_update_charger(delta)
		"circle_shooter":
			_update_circle_shooter(delta)
		"sine":
			_update_sine(delta)
		"spiral":
			_update_spiral(delta)
		"flyby":
			_update_flyby(delta)
		_:
			if not is_asteroid and drone_type == "drone_tank":
				_update_tank(delta)
			else:
				_update_direct(delta)


func _update_direct(delta: float) -> void:
	var to_t := target() - lp
	if to_t.length() > 1.0:
		_move_dir = to_t.normalized()
		lp += _move_dir * move_speed * delta
	else:
		_move_dir = Vector2.ZERO


func _update_shifter(delta: float) -> void:
	if not _shifter_init:
		_shifter_init = true
		_shifter_side = _resolve_side(CARDINAL_SIDES)
	if _shifter_phase == "shift":
		var off := lp - target()
		var radius := maxf(1.0, off.length())
		var cur := off.angle()
		var remaining := wrapf(_shifter_target_angle - cur, -PI, PI)
		var step := shifter_turn_speed * delta * _shifter_turn_dir
		var prev := lp
		if absf(remaining) <= absf(step):
			cur = _shifter_target_angle
			_shifter_phase = "final_approach"
			_shifter_shifted = true
		else:
			cur += step
		lp = target() + Vector2.RIGHT.rotated(cur) * radius
		_move_dir = (lp - prev).normalized()
		return
	var to_t := target() - lp
	var dist := to_t.length()
	if not _shifter_shifted and dist <= shifter_trigger_distance:
		_shifter_phase = "shift"
		var idx := CARDINAL_SIDES.find(_shifter_side)
		var next := str(CARDINAL_SIDES[posmod(idx + (-1 if randf() < 0.5 else 1), 4)]) if idx != -1 else "east"
		var cw := str(CARDINAL_SIDES[posmod(idx + 1, 4)]) if idx != -1 else next
		_shifter_turn_dir = 1 if cw == next else -1
		_shifter_target_angle = _cardinal_angle(next)
		_shifter_side = next
		_move_dir = Vector2.ZERO
		return
	if dist <= 1.0:
		_move_dir = Vector2.ZERO
		return
	_move_dir = to_t.normalized()
	lp += _move_dir * move_speed * delta


func _update_charger(delta: float) -> void:
	if not _charger_init:
		_charger_init = true
		_charger_state = "approach"
	if _charger_state == "hold":
		_move_dir = Vector2.ZERO
		_charger_left = maxf(0.0, _charger_left - delta)
		if _charger_left <= 0.0:
			_charger_state = "tell"
			_charger_left = charger_tell_sec
			m.on_tell(self, "charger")
		return
	if _charger_state == "tell":
		_move_dir = Vector2.ZERO
		_charger_left = maxf(0.0, _charger_left - delta)
		if _charger_left <= 0.0:
			_charger_state = "charge"
			Sfx.play("whoosh", 1.4, -10.0)
		return
	var to_t := target() - lp
	var dist := to_t.length()
	if dist <= 1.0:
		_move_dir = Vector2.ZERO
		return
	if _charger_state == "approach" and dist <= charger_stop_distance:
		_charger_state = "hold"
		_charger_left = charger_hold_sec
		_move_dir = Vector2.ZERO
		return
	_move_dir = to_t.normalized()
	lp += _move_dir * (move_speed if _charger_state == "charge" else charger_approach_speed) * delta


func _update_tank(delta: float) -> void:
	if not _tank_init:
		_tank_init = true
		_tank_state = "approach"
		_tank_left = tank_move_interval_sec
	if _tank_state == "tell":
		_move_dir = Vector2.ZERO
		_tank_left = maxf(0.0, _tank_left - delta)
		if _tank_left <= 0.0:
			_fire(tank_projectile_speed, tank_projectile_damage, tank_projectile_radius, "tank")
			_tank_state = "approach"
			_tank_left = tank_move_interval_sec
		return
	_tank_left = maxf(0.0, _tank_left - delta)
	if _tank_left <= 0.0:
		_tank_state = "tell"
		_tank_left = tank_tell_sec
		_move_dir = Vector2.ZERO
		m.on_tell(self, "tank")
		return
	_update_direct(delta)


func _update_sine(delta: float) -> void:
	if not _sine_init:
		_sine_init = true
		_sine_t = randf_range(0.0, TAU)
		_sine_sign = -1.0 if randf() < 0.5 else 1.0
	var to_t := target() - lp
	if to_t.length() <= 1.0:
		_move_dir = Vector2.ZERO
		return
	var fwd := to_t.normalized()
	var lat := Vector2(-fwd.y, fwd.x) * _sine_sign
	_move_dir = (fwd + lat * sin(_sine_t) * sine_lateral_strength).normalized()
	lp += _move_dir * move_speed * delta
	_sine_t += delta * sine_wave_speed


func _update_spiral(delta: float) -> void:
	if not _spiral_init:
		_spiral_init = true
		if spiral_turn_direction == 1 or spiral_turn_direction == -1:
			_spiral_sign = spiral_turn_direction
		else:
			_spiral_sign = -1 if randf() < 0.5 else 1
	var off := lp - target()
	var radius := off.length()
	if radius <= 1.0:
		_move_dir = Vector2.ZERO
		return
	var ang := off.angle() + delta * spiral_turn_speed * _spiral_sign
	var nr := maxf(0.0, radius - move_speed * delta)
	var prev := lp
	lp = target() + Vector2.RIGHT.rotated(ang) * nr
	_move_dir = (lp - prev).normalized()


func is_passing() -> bool:
	## Cross traffic: goes past the planet, never at it.
	return behavior_type == "flyby"


func is_cover() -> bool:
	## A drifting rock: stops every shot, yours and theirs.
	return is_asteroid and is_passing()


func lead_point(from: Vector2, shot_speed: float) -> Vector2:
	## Where to aim so a shot leaving `from` now meets this ship.
	if not is_passing() or shot_speed <= 0.0:
		return lp
	var t := lp.distance_to(from) / shot_speed
	for i in 2:
		t = (lp + pass_dir * _fly_v * t).distance_to(from) / shot_speed
	return lp + pass_dir * _fly_v * t


func _update_flyby(delta: float) -> void:
	# _fly_v is signed along pass_dir, so a turning ship slows, stops and
	# picks up again the other way
	var along := (lp - pass_mid).dot(pass_dir)
	if passes > 1 and along >= PATROL_HALF:
		passes -= 1
		pass_dir = -pass_dir
		_fly_v = -_fly_v
	_fly_v = move_toward(_fly_v, move_speed, move_speed * 2.0 / FLYBY_TURN_SEC * delta)
	lp += pass_dir * _fly_v * delta
	_move_dir = pass_dir
	_fly_look = rotate_toward(_fly_look, pass_dir.angle(), PI / FLYBY_TURN_SEC * delta)
	var box := Rect2(Vector2.ZERO, Vector2(m.L, m.L))
	if (lp - pass_mid).dot(pass_dir) > 0.0 and not box.grow(size).has_point(lp):
		m.remove_threat(self, false)
		return
	if fire_every <= 0.0 or not box.grow(-14.0).has_point(lp):
		return
	var before := _fly_t
	_fly_t -= delta
	if before > fire_tell and _fly_t <= fire_tell:
		Sfx.play("tell", 1.1, -13.0)
	if _fly_t <= 0.0:
		_fly_t = fire_every
		_fire(flyby_projectile_speed, 1.0, 7.0, "circle")


func _update_circle_shooter(delta: float) -> void:
	if not _cs_init:
		_cs_init = true
		_cs_state = "entry"
		_cs_side = _resolve_side(OCTANT_SIDES)
		_cs_target_side = _cs_side
		_cs_target_angle = _octant_angle(_cs_side)
		_cs_left = circle_shooter_hold_sec
	match _cs_state:
		"entry":
			var slot := _cs_slot(_cs_side)
			var to_s := slot - lp
			if to_s.length() <= maxf(6.0, move_speed * delta):
				lp = slot
				_move_dir = Vector2.ZERO
				_cs_state = "hold"
				_cs_left = circle_shooter_hold_sec
			else:
				_move_dir = to_s.normalized()
				lp += _move_dir * move_speed * delta
		"shift":
			var off := lp - target()
			var cur := off.angle()
			var remaining := wrapf(_cs_target_angle - cur, -PI, PI)
			var step := circle_shooter_turn_speed * delta * _cs_turn_dir
			var prev := lp
			if absf(remaining) <= absf(step):
				cur = _cs_target_angle
				_cs_side = _cs_target_side
				_cs_state = "hold"
				_cs_left = circle_shooter_hold_sec
			else:
				cur += step
			lp = target() + Vector2.RIGHT.rotated(cur) * maxf(1.0, circle_shooter_hover_distance)
			_move_dir = (lp - prev).normalized()
		"post_shot":
			_move_dir = Vector2.ZERO
			_cs_left = maxf(0.0, _cs_left - delta)
			if _cs_left <= 0.0:
				_cs_start_shift()
		_:
			lp = _cs_slot(_cs_side)
			_move_dir = Vector2.ZERO
			if _cs_fire < 0:
				_cs_fire = 1 if randf() <= clampf(circle_shooter_shoot_chance, 0.0, 1.0) else 0
			_cs_left = maxf(0.0, _cs_left - delta)
			if _cs_left <= 0.0:
				var fire := _cs_fire == 1
				_cs_fire = -1
				if fire:
					_fire(circle_shooter_projectile_speed, circle_shooter_projectile_damage, circle_shooter_projectile_radius, "circle")
					_cs_state = "post_shot"
					_cs_left = circle_shooter_post_shot_wait_sec
				else:
					_cs_start_shift()


func _cs_start_shift() -> void:
	_cs_state = "shift"
	var opts := []
	for s in OCTANT_SIDES:
		if s != _cs_side:
			opts.append(s)
	_cs_target_side = str(opts[randi() % opts.size()])
	var fi := OCTANT_SIDES.find(_cs_side)
	var ti := OCTANT_SIDES.find(_cs_target_side)
	_cs_turn_dir = 1 if posmod(ti - fi, 8) <= posmod(fi - ti, 8) else -1
	_cs_target_angle = _octant_angle(_cs_target_side)


func _cs_slot(side: String) -> Vector2:
	return target() + Vector2.RIGHT.rotated(_octant_angle(side)) * maxf(1.0, circle_shooter_hover_distance)


func _resolve_side(sides: Array) -> String:
	var key := spawn_side.strip_edges().to_lower()
	var alias := {"top": "north", "bottom": "south", "left": "west", "right": "east", "top_left": "north_west", "top_right": "north_east", "bottom_left": "south_west", "bottom_right": "south_east"}
	if sides.size() == 8 and alias.has(key):
		key = alias[key]
	if sides.has(key):
		return key
	var off := lp - target()
	if off.length() <= 0.001:
		return "north"
	var best := "north"
	var best_d := INF
	for s in sides:
		var a := _cardinal_angle(s) if sides.size() == 4 else _octant_angle(s)
		var dd := absf(wrapf(off.angle() - a, -PI, PI))
		if dd < best_d:
			best_d = dd
			best = s
	return best


static func _cardinal_angle(s: String) -> float:
	match s:
		"east": return 0.0
		"south": return PI * 0.5
		"west": return PI
	return -PI * 0.5


static func _octant_angle(s: String) -> float:
	match s:
		"east": return 0.0
		"south_east": return PI * 0.25
		"south": return PI * 0.5
		"south_west": return PI * 0.75
		"west": return PI
		"north_west": return -PI * 0.75
		"north": return -PI * 0.5
	return -PI * 0.25


func _fire(speed: float, dmg: float, radius: float, kind: String) -> void:
	var dirv := (target() - lp).normalized()
	if dirv.length_squared() <= 0.0001:
		dirv = Vector2.DOWN
	m.spawn_enemy_shot(lp, dirv, speed, dmg, radius, kind, shot_style)


# --------------------------------------------------------------- contact ---

func can_be_hit() -> bool:
	return not dying and _deploy_t <= 0.0


func hit_radius() -> float:
	return size * 0.55


func hit_point(_p: Vector2) -> Vector2:
	## The point of this threat's body nearest p; hits are measured from it
	## (within hit_radius). A round threat is its centre; a long one (the
	## warship boss) a point along its hull.
	return lp


func can_be_blocked() -> bool:
	return blockable_by_shield or is_asteroid


func _handle_target_contact() -> void:
	if is_passing():
		return
	var dist := lp.distance_to(target())
	# The Extended Shield upgrade catches blockable threats further out.
	if m.block_reach > m.PLAYER_RADIUS and dist <= m.block_reach + hit_radius() and _is_blocked():
		m.on_block(self)
		die(true)
		return
	var contact: float = m.PLAYER_RADIUS + hit_radius()
	if dist > contact:
		return
	if _is_blocked():
		m.on_block(self)
		die(true)
		return
	var did_damage: bool = m.damage_player(contact_damage, self)
	if did_damage or can_be_blocked():
		die(false)


func _is_blocked() -> bool:
	if not can_be_blocked():
		return false
	var off := lp - target()
	if off.length_squared() <= 0.0001:
		return false
	return off.normalized().dot(-m.facing) >= SHIELD_THRESHOLD


func apply_damage(amount: float) -> bool:
	if not can_be_hit() or amount <= 0.0:
		return false
	if is_cover():
		return false   # nothing breaks a drifting rock; it doesn't even flinch
	hp -= amount
	_hit_stun_left = maxf(_hit_stun_left, hit_stun_sec)
	_flash_t = 0.17
	if hp <= 0.0:
		die(false)
		return true
	if retaliate and _ret_t < 0.0:
		_ret_t = RETALIATE_SEC
		Sfx.play("tell", 1.4, -10.0)
	return false


func score_value() -> int:
	# Asteroids carry 99 hp only so the beam can't break them; score them like 1.
	if is_asteroid and max_hp > 5.0:
		return 100
	return int(round(max_hp * 100.0))


func die(was_blocked: bool) -> void:
	if dying:
		return
	dying = true
	defeated.emit(score_value(), was_blocked)
	m.on_threat_died(self, was_blocked)


# ---------------------------------------------------------------- visuals --

func _look() -> int:
	if is_passing():
		return posmod(int(round(rad_to_deg(_fly_look))), 360)
	var v := target() - lp
	if not is_asteroid and drone_type == "drone_fast" and _move_dir.length() > 0.1:
		v = _move_dir
	# to the degree: the art is drawn (and cached) per whole degree
	return posmod(int(round(rad_to_deg(v.angle()))), 360)


func _refresh_sprite() -> void:
	if _spawn_intro > 0.0:
		spr.texture = Art.portal(d + 8, int(_anim * 20.0) % 8)
		var k := 1.0 - _spawn_intro / FAST_SPAWN_PORTAL_SEC
		spr.scale = Vector2.ONE * lerpf(1.5, 0.9, k)
		spr.modulate.a = 0.6 + 0.4 * (1.0 if int(_anim * 18.0) % 2 == 0 else 0.0)
		return
	spr.scale = Vector2.ONE
	spr.modulate.a = 1.0
	if is_asteroid:
		# vis_kind is "asteroid" or a planet roster's hazard art
		# a training drill draws its targets as neon outlines (ArtMission.NEON)
		spr.texture = Art.hazard((ArtMission.NEON if m.training else "") + vis_kind, d, _rock_v, posmod(int(_anim * _rock_spin), ArtMission.HAZARD_FRAMES))
		if _blur:
			_blur.texture = spr.texture
		for r in _rubble:
			(r[0] as Sprite2D).position = ((r[1] as Vector2) + Vector2.from_angle(_anim * 0.9 + r[2]) * 1.5).round()
	else:
		var k := vis_kind
		var tk := _tell_k()
		if tell_art != "" and tk >= 0.0:
			# the wind-up drawn in the art: pulsing, then held for the end
			var hz := charger_flash_hz if behavior_type == "charger" else (6.0 if behavior_type == "circle_shooter" else tank_flash_hz)
			if tk > 0.6 or sin(Time.get_ticks_msec() / 1000.0 * TAU * hz) > -0.2:
				k = tell_art
		if recoil_art != "" and behavior_type == "circle_shooter" and _cs_state == "post_shot" and _cs_left > circle_shooter_post_shot_wait_sec - 0.16:
			k = recoil_art
		if bank_art != "" and behavior_type == "sine" and _sine_init:
			var turn := cos(_sine_t) * _sine_sign
			if absf(turn) > 0.35:
				k = bank_art + ("_p" if turn > 0.0 else "_n")
		if k == "spiral_drone" and _spiral_sign < 0:
			# the sim rotor shows which way it turns
			k = "spiral_drone_ccw"
		spr.texture = Art.drone((ArtMission.NEON if m.training else "") + k, d, _look(), int(_anim * 5.0) % 2)
		if _gun:
			var charging := _tell_k() >= 0.0
			var at := posmod(int(round(rad_to_deg((target() - lp).angle()))), 360)
			_gun.texture = Art.drone(gun_art + ("_charge" if charging else ""), d, at, int(_anim * 14.0) % 2)


func _tell_k() -> float:
	## How far through its wind-up a charger or tank is (0..1), -1 if not.
	if behavior_type == "charger" and _charger_state == "tell":
		return 1.0 - _charger_left / maxf(charger_tell_sec, 0.001)
	if not is_asteroid and drone_type == "drone_tank" and behavior_type == "" and _tank_state == "tell":
		return 1.0 - _tank_left / maxf(tank_tell_sec, 0.001)
	if is_passing() and fire_every > 0.0 and _fly_t <= fire_tell:
		return 1.0 - _fly_t / maxf(fire_tell, 0.001)
	if behavior_type == "circle_shooter" and _cs_init and _cs_state == "hold" and _cs_fire == 1:
		return 1.0 - _cs_left / maxf(circle_shooter_hold_sec, 0.001)
	return -1.0


func _visual_tick(delta: float) -> void:
	_refresh_sprite()
	var flash := 0.0
	var fcol := Pal.WHITE
	_jitter = Vector2.ZERO
	var t := Time.get_ticks_msec() / 1000.0
	if behavior_type == "charger":
		if _charger_state == "hold":
			spr.modulate = Color(0.75, 0.75, 0.8)
		elif _charger_state == "tell":
			var k := 1.0 - _charger_left / maxf(charger_tell_sec, 0.001)
			flash = lerpf(0.35, 1.0, k) * (sin(t * TAU * charger_flash_hz) * 0.5 + 0.5) if tell_art == "" else 0.0
			fcol = Pal.BLOOD
			_jitter = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * (charger_shake_amplitude / 4.0)
		else:
			spr.modulate = Color.WHITE
	if not is_asteroid and drone_type == "drone_tank" and behavior_type == "" and _tank_state == "tell":
		var k := 1.0 - _tank_left / maxf(tank_tell_sec, 0.001)
		flash = lerpf(0.35, 1.0, k) * (sin(t * TAU * tank_flash_hz) * 0.5 + 0.5) if tell_art == "" else 0.0
		fcol = Pal.WHITE
	if retaliate:
		# retaliators wear a hot pink cast, and glow red while winding up
		spr.modulate = Color(1.25, 0.75, 0.9)
		if _ret_t >= 0.0:
			flash = 0.8
			fcol = Pal.BLOOD
	if _frozen and hold_style == "watch":
		spr.modulate = Color(1.0, 0.85, 1.1) if not retaliate else spr.modulate
		flash = maxf(flash, 0.25 + 0.25 * (sin(t * TAU * 1.5) * 0.5 + 0.5))
		fcol = Pal.PINK
	elif _frozen:
		spr.modulate = Color(0.72, 0.9, 1.2)
		if is_thawing():
			flash = 0.4 + 0.5 * (sin(t * TAU * 6.0) * 0.5 + 0.5)
			fcol = Pal.FROST
			_jitter = Vector2(randf_range(-1, 1), randf_range(-1, 1))
	elif hold_dist > 0.0 and behavior_type != "charger" and not retaliate:
		spr.modulate = Color.WHITE
	if _flash_t > 0.0:
		flash = 1.0
		fcol = Pal.WHITE
		_jitter += Vector2(randf_range(-1, 1), randf_range(-1, 1))
	mat.set_shader_parameter("flash", flash)
	mat.set_shader_parameter("flash_color", fcol)
	sync_pos()
	# trails
	_trail_t -= delta
	if _trail_t <= 0.0:
		if is_cover():
			# a drifting rock isn't burning in: just a little dust behind it
			_trail_t = 0.1
			m.fx.particle(position - pass_dir * d * 0.45 + Vector2(randf_range(-3, 3), randf_range(-3, 3)), -pass_dir * randf_range(1, 5), randf_range(0.5, 0.9), Pal.SLATE, {"size": 1.0, "size_end": 0.5})
		elif is_asteroid:
			_trail_t = 0.03
			var back := -(target() - lp).normalized()
			# a roster hazard trails its own colour (trail_color) with slate dust
			var cols := [Pal.EMBER, Pal.ROSE.lerp(Pal.VOID, 0.3), Pal.SYNC] if trail_color == "" else [Color(trail_color), Color(trail_color), Pal.SLATE]
			m.fx.particle(position + back * d * 0.35 + Vector2(randf_range(-1, 1), randf_range(-1, 1)), back * randf_range(8, 20), randf_range(0.18, 0.35), cols[randi() % 3], {"size": 2.0, "size_end": 0.5})
		elif behavior_type == "spiral":
			_trail_t = 0.06
			m.fx.particle(position, Vector2.ZERO, 0.4 * spiral_trail_intensity, Pal.SYNC.lerp(Pal.SKY, 0.5), {"color2": Color(Pal.SKY, 0.0)})
		elif behavior_type == "charger" and _charger_state == "charge":
			_trail_t = 0.02
			m.fx.particle(position, Vector2.ZERO, 0.2, Color(trail_color) if trail_color != "" else Pal.BLOOD, {"size": 3.0, "size_end": 1.0})
		elif contrail != "" and _move_dir.length() > 0.1:
			_trail_t = 0.035
			m.fx.particle(position - _move_dir * d * 0.45, Vector2.ZERO, 0.32, Color(contrail), {"size": 1.0, "size_end": 0.5, "color2": Color(Color(contrail), 0.0)})
		elif drone_type == "drone_fast":
			_trail_t = 0.04
			m.fx.particle(position - _move_dir * d * 0.4, Vector2.ZERO, 0.2, Pal.SYNC.lerp(Pal.SKY, 0.4), {"size": 2.0, "size_end": 0.5})
		else:
			_trail_t = 0.2


func pixel_image() -> Image:
	return spr.texture.get_image() if spr.texture else null


func _leave_ghost() -> void:
	var g := Sprite2D.new()
	g.texture = spr.texture
	g.position = position
	g.modulate = Color((Color(trail_color) if trail_color != "" else Pal.GLOW).lerp(Pal.FROST, 0.5), 0.45)
	get_parent().add_child(g)
	get_parent().move_child(g, get_index())
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, GHOST_LIFE)
	tw.parallel().tween_property(g, "scale", Vector2.ONE * 0.8, GHOST_LIFE)
	tw.tween_callback(g.queue_free)
