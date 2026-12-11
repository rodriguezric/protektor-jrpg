class_name Actor
extends Node2D
## A walking character on the field. Origin = feet. Scripted scenes drive it with
## walk_to / hop / emote; the field drives the player with input.

const DIRS := [Vector2.DOWN, Vector2.UP, Vector2.RIGHT, Vector2.LEFT]

var spec: Dictionary = {}
var dir := 0
var frame := 0
var moving := false
var anim_t := 0.0
var sprite: Sprite2D
var shadow: Sprite2D
var info: Dictionary = {}
var home_tile := Vector2i.ZERO
var walk_target: Variant = null
var wander_t := 0.0
var mood := ""
var pose := "walk"
var bubble: Sprite2D
var lift := 0.0
var walk_speed := 50.0
var bot := false
var walk_id := 0
## True while a script is walking this actor; the field leaves its animation alone.
var scripted := false
## Idle blinking: counts down to the next blink, then holds the eyes shut briefly.
var blink_t := 0.0
var blinking := false
## Idle breathing: counts down to the next breath, then holds it in briefly.
var breath_t := 0.0
var breathing := false
## Seated with their back to you, someone sorts a few pixels further down than
## their seat (the picture stays put), so they draw over the bench they sit on
## instead of behind it (which left only a head showing above the bench).
const BACK_SEAT_SORT := 6.0
var _sort_shift := 0.0


func _init(p_spec: Dictionary = {}) -> void:
	spec = p_spec
	shadow = Sprite2D.new()
	shadow.texture = Art.shadow(14, 5)
	shadow.modulate = Color(1, 1, 1, 0.28)
	shadow.position = Vector2(0, -1)
	add_child(shadow)
	sprite = Sprite2D.new()
	sprite.centered = false
	add_child(sprite)
	wander_t = randf_range(1.0, 3.0)
	blink_t = randf_range(1.5, 4.5)
	breath_t = randf_range(1.0, 4.0)
	refresh()


func set_feet(p: Vector2) -> void:
	## Put someone's feet (their seat) on p, whatever their pose.
	position = p + Vector2(0, _sort_shift)


func set_spec(s: Dictionary) -> void:
	spec = s
	refresh()


func face(d: int) -> void:
	if d != dir:
		dir = d
		refresh()


func face_toward(p: Vector2) -> void:
	var v := p - position
	if absf(v.x) > absf(v.y):
		face(2 if v.x > 0 else 3)
	else:
		face(0 if v.y > 0 else 1)


func set_mood(m: String) -> void:
	mood = m
	refresh()


func set_pose(p: String) -> void:
	pose = p
	refresh()


func refresh() -> void:
	if bot:
		sprite.texture = Art.prop("bot", frame % 2)
		sprite.offset = Vector2(-8, -13 - lift)
		_place_bubble()
		return
	var td: int = [0, 1, 2, 2][dir]
	var m := mood + "+blink" if blinking else mood
	var f := frame if pose == "walk" else 0
	if breathing and pose != "lie":
		f = 4
	sprite.texture = Art.person(spec, td, f, m, pose)
	var shift := BACK_SEAT_SORT if pose == "sit" and dir == 1 else 0.0
	if shift != _sort_shift:
		position.y += shift - _sort_shift
		_sort_shift = shift
		shadow.position.y = -1.0 - _sort_shift
	if pose == "lie":
		sprite.offset = Vector2(-16, -20 - lift)
	else:
		sprite.offset = Vector2(-16, -31 - lift - _sort_shift)
	sprite.flip_h = dir == 3
	_place_bubble()


func _process(delta: float) -> void:
	_blink(delta)
	_breathe(delta)
	if moving:
		anim_t += delta * 8.0
		var f := int(anim_t) % 4
		if f != frame:
			frame = f
			refresh()
	elif frame != 0:
		frame = 0
		anim_t = 0.0
		refresh()
	if bot:
		anim_t += delta
		var f2 := int(anim_t * 2.0) % 2
		if f2 != frame:
			frame = f2
			refresh()


func _blink(delta: float) -> void:
	## Every so often the eyes close for a moment; now and then twice in a row.
	if bot or dir == 1 or mood == "closed":
		if blinking:
			blinking = false
			refresh()
		return
	blink_t -= delta
	if blink_t > 0.0:
		return
	blinking = not blinking
	if blinking:
		blink_t = 0.12
	else:
		blink_t = 0.18 if randf() < 0.15 else randf_range(2.0, 5.0)
	refresh()


func _breathe(delta: float) -> void:
	## Standing still, every few seconds the upper body rises a pixel for a
	## moment: a slow breath in and out.
	if bot or moving or pose == "lie":
		if breathing:
			breathing = false
			breath_t = randf_range(1.5, 3.5)
			refresh()
		return
	breath_t -= delta
	if breath_t > 0.0:
		return
	breathing = not breathing
	breath_t = randf_range(0.5, 0.8) if breathing else randf_range(2.5, 5.0)
	refresh()


# ------------------------------------------------------------- scripting ---

func stop_walk() -> void:
	walk_id += 1
	moving = false
	scripted = false


func walk_to(points: Array, speed: float = -1.0) -> bool:
	## Walks through world positions (Vector2) in order. Returns false if
	## another walk (or stop_walk) interrupted it.
	if speed < 0.0:
		speed = walk_speed
	walk_id += 1
	var my := walk_id
	scripted = true
	for p in points:
		var target: Vector2 = p
		while position.distance_to(target) > 0.5:
			if my != walk_id or not is_inside_tree():
				if my == walk_id:
					scripted = false
				return false
			var v := target - position
			if absf(v.x) > absf(v.y):
				face(2 if v.x > 0 else 3)
			else:
				face(0 if v.y > 0 else 1)
			moving = true
			var step := minf(speed * get_process_delta_time(), v.length())
			position += v.normalized() * step
			await get_tree().process_frame
		if my != walk_id:
			return false
		position = target
	moving = false
	scripted = false
	return true


func hop(height: float = 4.0, t: float = 0.22) -> void:
	var tw := create_tween()
	tw.tween_method(_set_lift, 0.0, height, t * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(_set_lift, height, 0.0, t * 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished


func _set_lift(v: float) -> void:
	lift = v
	sprite.offset.y = (-20.0 if pose == "lie" else -31.0 - _sort_shift) - lift
	if bot:
		sprite.offset.y = -13 - lift
	_place_bubble()


func emote(kind: String, hold: float = 1.2) -> void:
	## Pops a bubble over the head; doesn't block.
	if bubble:
		bubble.queue_free()
	bubble = Sprite2D.new()
	bubble.texture = Art.ui("emote_" + kind)
	bubble.z_index = 20
	add_child(bubble)
	_place_bubble()
	bubble.scale = Vector2(0.2, 0.2)
	var b := bubble
	Sfx.play("pop", 1.0 + randf() * 0.2, -14.0)
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector2(1.2, 1.2), 0.08)
	tw.tween_property(b, "scale", Vector2.ONE, 0.08)
	tw.tween_interval(hold)
	tw.tween_property(b, "modulate:a", 0.0, 0.2)
	tw.tween_callback(b.queue_free)


## Emote placement (house rule): the bubble's tail tip sits EMOTE_GAP px above
## the top-centre of the head, read from the frame actually on screen, so it
## follows height (child or adult), pose (stand, sit, lie), facing and hops.
const EMOTE_GAP := 2.0
## The 13x13 bubble's tail tip, relative to its centre (ArtUI._emote).
const EMOTE_TAIL := Vector2(-1.5, 6.0)


func head_top() -> Vector2:
	## Top-centre of the head in local space (origin = feet).
	var tex := sprite.texture
	if tex == null:
		return Vector2(0, -32)
	var r: Rect2i
	if tex.has_meta("head"):
		r = tex.get_meta("head")
	else:
		var img := tex.get_image()
		var used := img.get_used_rect()
		var x0 := used.end.x
		var x1 := used.position.x
		# the head is the opaque span of the top few rows
		for y in range(used.position.y, mini(used.position.y + 6, used.end.y)):
			for x in range(used.position.x, used.end.x):
				if img.get_pixel(x, y).a > 0.5:
					x0 = mini(x0, x)
					x1 = maxi(x1, x)
		if x1 < x0:
			x0 = used.position.x
			x1 = used.end.x - 1
		r = Rect2i(x0, used.position.y, x1 - x0 + 1, 1)
		tex.set_meta("head", r)
	var cx := r.position.x + r.size.x / 2.0
	if sprite.flip_h:
		cx = tex.get_width() - cx
	return sprite.position + sprite.offset + Vector2(cx, r.position.y)


func _place_bubble() -> void:
	if bubble == null or not is_instance_valid(bubble) or bubble.texture == null:
		return
	var tip := head_top() - Vector2(0, EMOTE_GAP)
	bubble.position = (tip - EMOTE_TAIL).round()


func shake(t: float = 0.3, amp: float = 1.0) -> void:
	var tw := create_tween()
	var n := int(t / 0.04)
	for i in n:
		tw.tween_property(sprite, "position:x", amp * (1 if i % 2 == 0 else -1), 0.04)
	tw.tween_property(sprite, "position:x", 0.0, 0.04)
