class_name Orientation
extends RefCounted
## The sim pod's guided orientation, the story's introduction to training
## (StoryAcademy.pre_badge_training): six short lessons that teach a
## deployment's rules one idea at a time. Runs inside a training Mission
## (Mission.lessons): each lesson explains itself on the comms, sends its
## threats and moves on once the player has done it. Hits cost no integrity.
## The website's training room (website/js/training.js) teaches the same six.

const MARKER_TURNS := [0.0, 90.0, 180.0, 270.0]   # degrees clockwise from east
const ON_MARKER := 0.35     # radians either side that count as facing it
const READ_CPS := 30.0      # a lesson's first threat waits for its text
const RETRY_SEC := 0.8
const DONE_SEC := 1.5

## keys, touch: the control the lesson needs, shown at the foot of the arena.
## goal: how many times to do it. counts: the Mission counter that shows it
## ("" = markers faced). waves: [enemy, degrees clockwise from up, overrides],
## sent in turn whenever the arena is clear.
const LESSONS := [  # l10n: say, ok, miss, keys, touch
	{"say": "Turn to aim. Face the marker.", "ok": "Response confirmed.", "miss": "",
		"keys": "{move} turn", "touch": "Drag to turn",
		"goal": 4, "counts": "", "waves": []},
	{"say": "Your shield is behind you. Turn it to the rock.", "ok": "Shield discipline: acceptable.", "miss": "Turn your back to the rock.",
		"keys": "{move} turn", "touch": "Drag to turn",
		"goal": 3, "counts": "blocks", "waves": [[["asteroid_slow", 90]], [["asteroid_slow", 180]], [["asteroid_slow", 315]]]},
	{"say": "Shields won't stop drones. Face them and fire.", "ok": "Target neutralized.", "miss": "Turn sooner. Two shots break a drone.",
		"keys": "{accept} {click} fire", "touch": "Hold the button to fire",
		"goal": 3, "counts": "defeated_n", "waves": [[["drone_basic", 90]], [["drone_basic", 270]], [["drone_basic", 45]]]},
	{"say": "Shoot the drone. Your back stops the rock.", "ok": "Efficient.", "miss": "Face the drone. Your back stops the rock.",
		"keys": "{accept} {click} fire", "touch": "Hold the button to fire",
		"goal": 4, "counts": "defeated_n", "waves": [[["drone_basic", 90], ["asteroid_slow", 270]], [["drone_basic", 0], ["asteroid_slow", 180]]]},
	{"say": "A charger flashes, then strikes. Fire first.", "ok": "Anticipation noted.", "miss": "The flash is your warning. Three shots.",
		"keys": "{accept} {click} fire", "touch": "Hold the button to fire",
		"goal": 2, "counts": "defeated_n", "waves": [[["charger_drone", 0]], [["charger_drone", 90]]]},
	# the tank is sturdy and shrugs off stun, so it always gets to fire
	{"say": "Tanks shoot. Catch the shot on your shield.", "ok": "Orientation complete.", "miss": "Face away from the shot.",
		"keys": "{move} turn", "touch": "Drag to turn",
		"goal": 1, "counts": "block_count", "waves": [[["drone_tank", 90, {"max_hp": 30.0, "steady": true, "tank_move_interval_sec": 1.2}]]]},
]

var m: Mission
var hint: Label
var n := -1            # the lesson, from 0
var got := 0
var _base := 0
var _hits := 0
var _wave := 0
var _wait := 0.0
var _done := 0.0
var _over := false


func _init(p_m: Mission) -> void:
	m = p_m


static func build() -> Dictionary:
	## Mission data for the pod: no timeline, the lessons send the threats.
	return {"format_version": 1, "level_id": "training_orientation", "planet_type": "training", "level_index": 1, "orientation": true,
		"header": {"planet_name": "Orientation", "music": {"file_path": "res://music/academy_battle.mp3"}},  # l10n: planet_name
		"events": [], "reward": 0}


func progress() -> float:
	## 0..1 through all the lessons.
	if n < 0:
		return 0.0
	return (n + float(got) / float(LESSONS[n].goal)) / LESSONS.size()


func tick(delta: float) -> void:
	if _over:
		return
	if n < 0:
		_begin(0)
	var l: Dictionary = LESSONS[n]
	if _done > 0.0:
		_done -= delta
		if _done <= 0.0:
			if n + 1 < LESSONS.size():
				_begin(n + 1)
			else:
				_over = true
				hint.visible = false
				m._begin_victory()
		return
	if l.counts == "":
		if on_marker():
			got += 1
			Sfx.play("beep", 1.0 + got * 0.12, -10.0)
	else:
		got = mini(int(l.goal), int(m.get(l.counts)) - _base)
	if got >= int(l.goal):
		_done = DONE_SEC
		_say(l.ok)
		Sfx.play("sync", 1.0, -8.0)
		_clear()
		return
	if l.waves.is_empty() or not m.threats.is_empty() or not m.shots.is_empty():
		return
	_wait -= delta
	if _wait > 0.0:
		return
	if m.hits_taken > _hits:
		_hits = m.hits_taken
		_say(l.miss)
	for w: Array in l.waves[_wave % l.waves.size()]:
		var e := {"enemy_type": w[0], "spawn_side": "degrees", "degrees": w[1]}
		if w.size() > 2:
			e.merge(w[2])
		m._spawn(e)
	_wave += 1
	_wait = RETRY_SEC


func _begin(k: int) -> void:
	n = k
	got = 0
	_wave = 0
	_hits = m.hits_taken
	var l: Dictionary = LESSONS[n]
	_base = int(m.get(l.counts)) if l.counts != "" else 0
	_wait = 0.6 + m.tr(l.say).length() / READ_CPS
	m.set_lesson(n + 1)
	if hint:
		hint.queue_free()
	hint = Art.shadow_label("", Pal.TEXT)
	hint.position.y = 163
	m.overlay.add_child(hint)
	Prompts.watch(hint, l["keys"], l.touch, 88)
	_say(l.say)


func _say(text: String) -> void:
	# whatever was still waiting to be said is out of date now
	m._comms_queue.clear()
	m.pilot_call("instructor", text)


func _clear() -> void:
	## The lesson's leftovers break up, so the next one starts clean.
	m.shots.clear()
	for th: Threat in m.threats.duplicate():
		m._shatter(th.pixel_image(), th.position, Pal.PINK)
		th.dying = true
		m.remove_threat(th, false)


# ---------------------------------------------------------------- marker ---

func marker() -> Vector2:
	## Which way to face now, or ZERO when there is nothing to face.
	if n < 0 or _done > 0.0 or _over:
		return Vector2.ZERO
	if LESSONS[n].counts == "":
		return Vector2.from_angle(deg_to_rad(MARKER_TURNS[got % MARKER_TURNS.size()]))
	if not m.shots.is_empty():
		return (m.CENTER - m.shots[0].lp).normalized()
	var rock := Vector2.ZERO
	for th: Threat in m.threats:
		if not th.is_asteroid:
			return (th.lp - m.CENTER).normalized()
		rock = (m.CENTER - th.lp).normalized()
	return rock


func on_marker() -> bool:
	var d := marker()
	return d != Vector2.ZERO and absf(m.facing.angle_to(d)) < ON_MARKER


class Marker extends Node2D:
	## A dashed arc and an arrowhead off the globe: face this way. Lights up
	## yellow while the player does.
	var m: Mission

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if not m.running:
			return
		var d: Vector2 = m.lessons.marker()
		if d == Vector2.ZERO:
			return
		var col := Pal.LEMON if m.lessons.on_marker() else Pal.WHITE
		var r := 30.0 + roundf(sin(Time.get_ticks_msec() / 1000.0 * 6.0))
		for i in range(-4, 5, 2):
			draw_rect(Rect2((d.rotated(i * 0.07) * r).round(), Vector2.ONE), col)
		var side := Vector2(-d.y, d.x)
		for k in 5:
			for j in range(-k, k + 1):
				draw_rect(Rect2((d * (r + 9.0 - k) + side * j).round(), Vector2.ONE), col)
