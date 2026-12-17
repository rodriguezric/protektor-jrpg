class_name World
extends Node2D
## The field: generated ground, y-sorted props and characters, tile collision,
## talking, examining, step triggers and exits. Story scripts drive cutscenes
## through the helpers at the bottom (actor lookup, camera pans, tint).

const TILE := 16
const SPEED := 64.0

var def: Dictionary
var rows: Array
var tw := 0
var th := 0
var solid := {}
var events := {}
var ents: Node2D
var decals: Node2D
var lights: Node2D
var player: Actor
var npcs: Array = []
var by_id := {}
var props := {}
var cam: Camera2D
var busy := false
var _event_end_frame := -10
var paused := false
var animated: Array = []
var hud: CanvasLayer
var tint: CanvasModulate
var handler: Object
var cam_follow := true
var cam_focus := Vector2.ZERO
var marker: Sprite2D
## Every placed prop, for centring the marker on the whole of what's drawn:
## {tile, area (its footprint), x (its sprite's centre)}.
var prop_spans: Array = []
var fired := {}
var step_t := 0.0
var cam_bias := 0.0
## Doors that swing open while someone stands in or beside them:
## {sprite, kind, pos (bottom centre), open, player}. player: whether the
## player can really go through it (an exit, or a "go:" door the story
## allows). Other doors open for people in scenes and for scripted walks,
## never just because the player walked up to them.
var doors: Array = []


func setup(map_def: Dictionary, tile: Vector2i, facing: int, p_handler: Object) -> void:
	def = map_def
	handler = p_handler
	rows = def.rows
	tw = (rows[0] as String).length()
	th = rows.size()
	tint = CanvasModulate.new()
	tint.color = def.get("tint", Color.WHITE)
	add_child(tint)
	var ground := Sprite2D.new()
	ground.centered = false
	ground.texture = Art.ground(def.id, rows, def.get("theme", "academy"))
	add_child(ground)
	decals = Node2D.new()
	add_child(decals)
	ents = Node2D.new()
	ents.y_sort_enabled = true
	add_child(ents)
	lights = Node2D.new()
	add_child(lights)
	_build_tiles()
	_build_props()
	_build_wall_doors()
	_mark_player_doors()
	_build_signs()
	_build_npcs()
	player = Actor.new(Game.player_spec(def.get("outfit", "")))
	player.position = tile_center(tile)
	player.position.x = _door_centred_x(tile, player.position.x)
	player.face(facing)
	player.visible = not def.get("no_player", false)
	ents.add_child(player)
	cam = Camera2D.new()
	add_child(cam)
	cam.position = _clamp_cam(player.position)
	cam.make_current()
	hud = CanvasLayer.new()
	hud.layer = 3
	add_child(hud)
	if def.has("music"):
		Sfx.music(def.music)


func _clamp_cam(p: Vector2) -> Vector2:
	var mw := tw * TILE
	var mh := th * TILE
	var x := mw / 2.0 if mw <= 320 else clampf(p.x, 160.0, mw - 160.0)
	var y := mh / 2.0 + cam_bias * 0.5 if mh <= 180 else clampf(p.y, 90.0, mh - 90.0 + cam_bias)
	return Vector2(x, y)


func tile_center(t: Vector2i) -> Vector2:
	return Vector2(t.x * TILE + 8, t.y * TILE + 12)


func tile_pos(x: float, y: float) -> Vector2:
	return Vector2(x * TILE + 8, y * TILE + 12)


func _place(tex: Texture2D, pos: Vector2, parent: Node = null) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.offset = -Vector2(tex.get_width() * 0.5, tex.get_height()).floor()
	s.position = pos
	(parent if parent else ents).add_child(s)
	return s


func _shadow(pos: Vector2, w: int, h: int) -> void:
	var s := Sprite2D.new()
	s.texture = Art.shadow(w, h)
	s.modulate = Color(1, 1, 1, 0.25)
	s.position = pos
	decals.add_child(s)


func add_light(pos: Vector2, r: int, c: Color, pulse: float = 0.0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = Art.light(r, c)
	s.position = pos
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = m
	lights.add_child(s)
	if pulse > 0.0:
		s.set_meta("pulse", pulse)
		s.set_meta("phase", randf() * TAU)
		animated.append(s)
	return s


func _build_tiles() -> void:
	for y in th:
		for x in tw:
			var ch: String = (rows[y] as String)[x]
			if ArtTiles.is_solid(ch):
				solid[Vector2i(x, y)] = true
	# doorways people in scenes use but the player can't (a locked way out)
	for t in def.get("solid_tiles", []):
		solid[t] = true


func _build_props() -> void:
	for p in def.get("props", []):
		var t: Vector2i = p.tile
		var pos: Vector2 = Vector2(t.x * TILE + 8, (t.y + 1) * TILE) + p.get("offset", Vector2.ZERO)
		var tex := Art.prop(p.kind, p.get("v", 0))
		var s: Sprite2D
		if p.get("decal", false):
			s = _place(tex, pos, decals)
		else:
			s = _place(tex, pos)
			if p.get("shadow", true) and tex.get_width() > 12 and p.get("wall", false) == false:
				_shadow(pos + Vector2(0, -1), int(tex.get_width() * 0.8), 5)
		if p.has("lift"):
			s.offset.y -= p.lift
		if p.has("id"):
			props[p.id] = s
		if p.get("door", false):
			doors.append({"sprite": s, "kind": p.kind, "pos": pos, "open": false, "half": tex.get_width() / 2.0})
		if p.has("anim"):
			s.set_meta("kind", p.kind)
			s.set_meta("frames", p.anim)
			s.set_meta("fps", p.get("fps", 3.0))
			animated.append(s)
		if p.has("light"):
			var lp: Vector2 = pos + p.get("light_off", Vector2(0, -tex.get_height() * 0.6))
			add_light(lp, p.get("lr", 18), p.light, p.get("pulse", 0.0))
		var area: Rect2i = p.get("area", Rect2i(t.x, t.y, 1, 1) if not p.get("decal", false) and not p.get("wall", false) else Rect2i())
		prop_spans.append({"tile": t, "area": area, "x": pos.x, "sprite": s})
		for yy in range(area.position.y, area.end.y):
			for xx in range(area.position.x, area.end.x):
				solid[Vector2i(xx, yy)] = true
				if p.has("event"):
					events[Vector2i(xx, yy)] = p.event
		if p.has("event") and area.size == Vector2i.ZERO:
			events[t] = p.event
		if p.kind == "holo":
			_holo_planet(pos + Vector2(0, -28), p.get("planet", "green_planet"), p.get("id", "holo") + "_planet")
	for e in def.get("events", []):
		events[e.tile] = e


func _build_wall_doors() -> void:
	## Doors drawn into a wall face (D runs with a sill below) open and close
	## like the prop doors: an overlay of the open doorway shows whenever
	## someone is at the door (see _update_doors).
	var theme: String = def.get("theme", "academy")
	var seen := {}
	for y in th:
		for x in tw:
			var t := Vector2i(x, y)
			if seen.has(t) or char_at(t) != "D" or char_at(t + Vector2i(0, -1)) == "D" or char_at(t + Vector2i(-1, 0)) == "D":
				continue
			var sill = door_sill(t)
			if sill == null:
				continue
			var x1 := x
			while char_at(Vector2i(x1 + 1, y)) == "D":
				x1 += 1
			for xx in range(x, x1 + 1):
				seen[Vector2i(xx, y)] = true
			var w := (x1 - x + 1) * TILE
			var s := Sprite2D.new()
			s.centered = false
			s.position = Vector2(x * TILE, y * TILE)
			s.texture = ImageTexture.create_from_image(ArtTiles.open_door(theme, x * TILE, y * TILE, w))
			s.visible = false
			decals.add_child(s)
			var half := w / 2.0 - (ArtTiles.DOOR_INSET if w > TILE else 0)
			doors.append({"sprite": s, "kind": "", "pos": sill, "open": false, "half": half, "wall": true})


func _mark_player_doors() -> void:
	## A door opens for the player only if they can really go through it:
	## its doorway is open floor they can walk across (the room doors off a
	## hallway, on "d" tiles), an exit covers its doorway, or one of its
	## event tiles is "go:<map>" (or "room:<id>") and the story says that way
	## is open. A sealed room, a neighbour's door or a painted-on wall door
	## stays shut.
	for d in doors:
		var p: Vector2 = d.pos
		var half: float = d.half
		var y0 := floori((p.y - 40.0) / TILE)
		var y1 := floori((p.y + 20.0) / TILE)
		var x0 := floori((p.x - half) / TILE)
		var x1 := floori((p.x + half - 0.5) / TILE)
		var ok := false
		if not d.get("wall", false):
			# a prop door stands on its doorway's bottom row
			var row := floori((p.y - 1.0) / TILE)
			for xx in range(x0, x1 + 1):
				var q := Vector2i(xx, row)
				if q.x >= 0 and q.y >= 0 and q.x < tw and q.y < th and not solid.has(q):
					ok = true
		for yy in range(y0, y1 + 1):
			for xx in range(x0, x1 + 1):
				var q := Vector2i(xx, yy)
				for e in def.get("exits", []):
					if (e.rect as Rect2i).has_point(q):
						ok = true
				var id := str((events[q] as Dictionary).get("id", "")) if events.has(q) else ""
				var to := ""
				if id.begins_with("go:"):
					to = id.trim_prefix("go:")
				elif id.begins_with("room:"):
					to = "room_" + id.trim_prefix("room:")
				if to != "":
					ok = ok or not (handler != null and handler.has_method("door_passable")) or bool(handler.door_passable(to))
		d.player = ok


func _build_signs() -> void:
	## Plaques on the walls: a dark plate with the name in lemon, over a door
	## or beside the stairs. {x, y (tile row), text, left/right: x is that edge}
	for sg in def.get("signs", []):
		var text: String = sg.text
		var w := Art.text_width(text) + 6
		var x: float = float(sg.x) - w / 2.0
		if sg.get("left", false):
			x = float(sg.x)
		elif sg.get("right", false):
			x = float(sg.x) - w
		x = clampf(roundf(x), 1.0, tw * TILE - w - 1.0)
		var rim := ColorRect.new()
		rim.color = Pal.STEEL
		rim.size = Vector2(w, 11)
		rim.set_meta("sign", true)
		rim.position = Vector2(x, int(sg.get("y", 1)) * TILE - 15)
		var plate := ColorRect.new()
		plate.color = Pal.INK2
		plate.size = Vector2(w - 2, 9)
		plate.position = Vector2(1, 1)
		rim.add_child(plate)
		# caps are 7 px tall from the label's top: one px of plate above and below
		var l := Art.label(text, Pal.LEMON)
		l.position = Vector2(3, 2)
		rim.add_child(l)
		decals.add_child(rim)


func _holo_planet(pos: Vector2, key: String, id: String) -> void:
	var s := Sprite2D.new()
	s.texture = Art.planet(key, 28, 0)
	s.position = pos
	s.modulate = Color(Pal.SYNC.lerp(Pal.WHITE, 0.3), 0.75)
	s.set_meta("holo", key)
	s.z_index = 5
	add_child(s)
	animated.append(s)
	props[id] = s
	add_light(pos, 26, Pal.SYNC.lerp(Pal.TEAL, 0.5), 2.0)


func _build_npcs() -> void:
	for n in def.get("npcs", []):
		add_npc(n)


func add_npc(n: Dictionary) -> Actor:
	var a: Actor
	if n.get("bot", false):
		a = Actor.new({})
		a.bot = true
		a.refresh()
	else:
		var spec: Dictionary = n.spec if n.has("spec") else Game.cast(n.who)
		a = Actor.new(spec)
	a.info = n
	a.home_tile = n.tile
	a.position = tile_center(n.tile) + n.get("offset", Vector2.ZERO)
	a.face(n.get("dir", 0))
	if n.has("mood"):
		a.mood = n.mood
	if n.has("pose"):
		a.pose = n.pose
	a.refresh()
	ents.add_child(a)
	npcs.append(a)
	if n.has("id"):
		by_id[n.id] = a
	elif n.has("who"):
		by_id[n.who] = a
	return a


func remove_npc(id: String) -> void:
	if by_id.has(id):
		var a: Actor = by_id[id]
		npcs.erase(a)
		by_id.erase(id)
		a.queue_free()


func view_rect() -> Rect2:
	## What the camera shows right now (pans included), in world space.
	var size := get_viewport_rect().size / (cam.zoom if cam else Vector2.ONE)
	var c := cam.get_screen_center_position() if cam else Vector2.ZERO
	return Rect2(c - size / 2.0, size)


func char_at(t: Vector2i) -> String:
	if t.y < 0 or t.y >= rows.size() or t.x < 0 or t.x >= (rows[t.y] as String).length():
		return " "
	return (rows[t.y] as String)[t.x]


func door_sill(t: Vector2i) -> Variant:
	## For a door in a wall face (a D with floor below it), the point at the
	## centre of its opening on the sill, where someone stepping out stands;
	## null for anything else.
	if char_at(t) != "D":
		return null
	var below := t
	while char_at(below) == "D":
		below.y += 1
	if ArtTiles.is_wall(char_at(below)) or char_at(below) == " ":
		return null
	var x0 := t.x
	while char_at(Vector2i(x0 - 1, t.y)) == "D":
		x0 -= 1
	var x1 := t.x
	while char_at(Vector2i(x1 + 1, t.y)) == "D":
		x1 += 1
	return Vector2((x0 + x1 + 1) * TILE / 2.0, below.y * TILE - 1)


func entrance(t: Vector2i) -> Variant:
	## The entrance at tile t, or null: {pos, step}. pos is where someone
	## appears or vanishes (inside the opening, faded), step the way into the
	## room from there. Entrances: a door in a top wall (D, stepping down off
	## its sill), a doorway in a bottom wall (d or D with floor above it,
	## stepping up into the room) and stairs (S at the top, v at the bottom).
	var ch := char_at(t)
	var sill = door_sill(t)
	if sill != null:
		return {"pos": sill, "step": Vector2(0, 14)}
	if ch == "d" or ch == "D":
		var up := t
		while char_at(up) == ch:
			up.y -= 1
		var above := char_at(up)
		if above != " " and not ArtTiles.is_wall(above) and up.y < t.y:
			var top := up.y + 1
			var x0 := t.x
			while char_at(Vector2i(x0 - 1, top)) == ch:
				x0 -= 1
			var x1 := t.x
			while char_at(Vector2i(x1 + 1, top)) == ch:
				x1 += 1
			return {"pos": Vector2((x0 + x1 + 1) * TILE / 2.0, top * TILE + 10), "step": Vector2(0, -14)}
	if ch == "v" or ch == "S":
		var end := t
		var dy := 1 if ch == "v" else -1
		while char_at(end + Vector2i(0, dy)) == ch:
			end.y += dy
		return {"pos": tile_center(end), "step": Vector2(0, -14 if ch == "v" else 14)}
	return null


func _door_centred_x(t: Vector2i, x: float) -> float:
	## Arriving on (or just inside) an entrance, you stand on its centre line:
	## a double door's centre falls between two tiles, half a tile off any
	## tile centre. Anywhere else x is kept.
	for dy in [0, -1, 1]:
		var e = entrance(t + Vector2i(0, dy))
		if e != null and absf((e.pos as Vector2).x - x) <= TILE * 0.5:
			return (e.pos as Vector2).x
	return x


func open_edge(t: Vector2i) -> bool:
	## A walkable tile on the map's rim: someone can really walk off here.
	var ch := char_at(t)
	if ch == " " or ArtTiles.is_solid(ch):
		return false
	return t.x <= 0 or t.y <= 0 or t.x >= tw - 1 or t.y >= th - 1


func nearest_entrance(p: Vector2) -> Variant:
	## The entrance closest to point p (in pixels), or null if the map has none.
	var best = null
	var best_d := INF
	for y in th:
		for x in tw:
			var ch: String = (rows[y] as String)[x]
			if not "DdvS".contains(ch):
				continue
			var e = entrance(Vector2i(x, y))
			if e == null:
				continue
			var d: float = (e.pos as Vector2).distance_to(p)
			if d < best_d:
				best_d = d
				best = e
	return best


func offstage(t: Vector2i) -> Vector2:
	## A point beyond the view edge nearest tile t, far enough out that a
	## standing sprite there is entirely out of sight.
	var v := view_rect()
	var p := tile_center(t)
	var d := {"left": p.x - v.position.x, "right": v.end.x - p.x, "top": p.y - v.position.y, "bottom": v.end.y - p.y}
	var best := "left"
	for k in d:
		if d[k] < d[best]:
			best = k
	match best:
		"left":
			return Vector2(v.position.x - 16, clampf(p.y, v.position.y + 40, v.end.y))
		"right":
			return Vector2(v.end.x + 16, clampf(p.y, v.position.y + 40, v.end.y))
		"top":
			return Vector2(clampf(p.x, v.position.x, v.end.x), v.position.y - 4)
	return Vector2(clampf(p.x, v.position.x, v.end.x), v.end.y + 36)


func sign_band_bottom() -> float:
	## Screen y just under the lowest wall plaque in view near the top of the
	## screen (0 when none): HUD tags and toasts sit below it.
	var top := cam.position.y - 90.0
	var left := cam.position.x - 160.0
	var bottom := 0.0
	for rim in decals.get_children():
		if not rim.has_meta("sign"):
			continue
		var r := Rect2((rim as ColorRect).position - Vector2(left, top), (rim as ColorRect).size)
		if r.end.x > 0.0 and r.position.x < 320.0 and r.end.y > 0.0 and r.position.y < 48.0:
			bottom = maxf(bottom, r.end.y)
	return roundf(bottom)


func show_area_name(text: String = "") -> void:
	if text == "":
		text = def.get("name", "")
	if text == "":
		return
	var b := Art.make_box("bar_box")
	var l := Label.new()
	l.text = text
	l.position = Vector2(6, 3)
	b.add_child(l)
	b.size = Vector2(Art.text_width(text) + 14, 15)
	# below the door plaques when they are on screen, so the tag never hides
	# where the doors go
	b.position = Vector2(-b.size.x, maxf(6.0, sign_band_bottom() + 3.0))
	hud.add_child(b)
	var tw_ := b.create_tween()
	tw_.tween_property(b, "position:x", 6.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw_.tween_interval(2.0)
	tw_.tween_property(b, "position:x", -b.size.x - 4, 0.3)
	tw_.tween_callback(b.queue_free)


# ---------------------------------------------------------------- update ---

func _process(delta: float) -> void:
	_animate(delta)
	_update_npcs(delta)
	# a dialog box lifts the view so it doesn't cover the player, except over
	# the pilot menu (Save / Title / Quit / Controls): there the map stays put
	var want := 34.0 if Game.main.dialog.visible and not Game.main.field_menu_open else 0.0
	cam_bias = move_toward(cam_bias, want, delta * 120.0)
	var target := _clamp_cam((player.position if cam_follow else cam_focus) + Vector2(0, cam_bias))
	if _pan_k >= 0.0:
		# a pan eases the camera itself from where it was to where it should
		# be, so it starts and ends at rest with no snap into follow mode
		cam.position = _pan_from.lerp(target, _pan_k)
	else:
		cam.position = cam.position.lerp(target, minf(1.0, delta * 8.0)) if not cam_follow else target
	cam.position = cam.position.round()
	_safety_net(delta)
	if not busy and not paused and player.visible and not player.scripted and not Game.main.dialog.visible:
		# only in walking mode: cutscenes seat people on benches on purpose
		_unstick_player()
	if busy or paused or Game.main.dialog.visible or not player.visible:
		if not player.scripted:
			player.moving = false
		return
	if Input.is_action_just_pressed("run") and Access.run_toggle():
		Access.running_on = not Access.running_on
	var v := Input.get_vector("left", "right", "up", "down")
	if v.length() > 0.2:
		var d: int
		if absf(v.x) > absf(v.y):
			d = 2 if v.x > 0 else 3
		else:
			d = 0 if v.y > 0 else 1
		player.face(d)
		var spd := SPEED * (1.6 if _running() else 1.0)
		var step := v.normalized() * spd * delta
		var before := player.position
		_try_move(Vector2(step.x, 0))
		_try_move(Vector2(0, step.y))
		var moved := player.position.distance_to(before)
		player.moving = moved > 0.01
		if moved > 0.01:
			step_t += moved
			if step_t > 18.0:
				step_t = 0.0
				Sfx.play("step", randf_range(0.9, 1.1), -22.0)
				if _running():
					_dust(player.position)
			_after_step()
	else:
		player.moving = false
	if busy or Engine.get_process_frames() - _event_end_frame <= 1:
		return
	if Input.is_action_just_pressed("accept"):
		_interact()
	elif Input.is_action_just_pressed("cancel"):
		run(Game.main.field_menu)


var _stuck_t := 0.0
func _running() -> bool:
	if Access.run_toggle() and not Prompts.is_touch():
		return Access.running_on
	return Input.is_action_pressed("run")


func _safety_net(delta: float) -> void:
	## Walking mode can never be lost: if the field has been locked for a
	## moment with nothing going on (no interaction running, no story beat
	## for several seconds, no dialog, fade, menu or cutscene picture up),
	## hand control back.
	var m: Node = Game.main
	# quiet for 4 s with no interaction running, or for 10 s even with one
	# (an interaction that has hung will never finish on its own)
	var quiet := Time.get_ticks_msec() - int(handler.get("last_activity")) if handler != null else 0
	var idle: bool = busy and not paused and is_visible_in_tree() and player.visible and not m.dialog.visible \
		and m.fade_rect.color.a < 0.05 and handler != null \
		and ((int(handler.get("active")) == 0 and quiet > 4000) or quiet > 10000)
	if idle:
		# someone still walking a scripted path is a cutscene in progress
		if player.scripted and player.moving:
			idle = false
		for n: Actor in npcs:
			if n.scripted and n.moving:
				idle = false
		for c in m.cine_layer.get_children():
			if c is CanvasItem and c.visible:
				idle = false
		for c in m.ui.get_children():
			if c is Control and c.visible and c != m.dialog and not (c is ColorRect) and c.get_script() != null and not c.has_meta("toast"):
				idle = false
	_stuck_t = _stuck_t + delta if idle else 0.0
	if _stuck_t > 1.0:
		_stuck_t = 0.0
		busy = false
		push_warning("field was locked with nothing running on %s; control restored" % def.get("id", "?"))


func _try_move(d: Vector2) -> void:
	var p := player.position + d
	if not blocked(p, player):
		player.position = p
	elif d.x == 0.0 and d.y != 0.0:
		# walking up or down into a narrow gap (a doorway, a stair) slightly
		# off centre: slide toward the gap instead of sticking on its frame
		var cx := floorf(player.position.x / TILE) * TILE + TILE / 2.0
		for c in [cx, cx - TILE, cx + TILE]:
			var off: float = c - player.position.x
			if absf(off) > 7.0 or absf(off) < 0.01:
				continue
			if not blocked(Vector2(c, p.y), player):
				var nudge := Vector2(signf(off) * minf(absf(off), absf(d.y)), 0)
				if not blocked(player.position + nudge, player):
					player.position += nudge
				return


func blocked_by_map(p: Vector2) -> bool:
	## The walls and props alone (no people).
	for c in [Vector2(-5, -5), Vector2(5, -5), Vector2(-5, -1), Vector2(5, -1)]:
		var q: Vector2 = p + c
		var t := Vector2i(floori(q.x / TILE), floori(q.y / TILE))
		if t.x < 0 or t.y < 0 or t.x >= tw or t.y >= th or solid.has(t):
			return true
	return false


func restore_spot(pos: Vector2, people) -> void:
	## A loaded save (Story.resume): the player on the exact spot they saved
	## on, and everyone saved standing where they stood. People the save
	## didn't see (gone off somewhere) stay out of sight.
	player.position = pos
	_unstick_player()
	cam.position = _clamp_cam(player.position)
	if not (people is Dictionary):
		return
	for n: Actor in npcs:
		var id := str(n.info.get("id", n.info.get("who", "")))
		var at = people.get(id, null)
		if at is Array and at.size() >= 3:
			n.position = Vector2(float(at[0]), float(at[1]))
			n.face(int(at[2]))
		else:
			n.visible = false


func _unstick_player() -> void:
	## If the player stands inside a wall or a prop (a bad arrival tile, a
	## scripted walk that ended in furniture), move them to the nearest tile
	## they can actually walk on.
	if player == null or not blocked_by_map(player.position):
		return
	var here := Vector2i(floori(player.position.x / TILE), floori((player.position.y - 3) / TILE))
	for r in range(1, maxi(tw, th)):
		var best := Vector2i(-1, -1)
		var bd := 1e9
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var t := here + Vector2i(dx, dy)
				if t.x < 0 or t.y < 0 or t.x >= tw or t.y >= th:
					continue
				var c := tile_center(t)
				if blocked_by_map(c) or ArtTiles.is_wall(char_at(t)) or char_at(t) == " ":
					continue
				var d := c.distance_to(player.position)
				if d < bd:
					bd = d
					best = t
		if best.x >= 0:
			push_warning("player was inside something solid at %s on %s; moved to %s" % [here, def.get("id", "?"), best])
			player.position = tile_center(best)
			return


## How close two people may stand: side by side 11 px, one above the other
## 14 px (sprites are ~24 px tall, so less than that drew a head inside the
## body in front of it), a full tile in front of someone seated.
const PERSON_DX := 11.0
const PERSON_DY := 14.0


func _person_dy(n: Actor, y: float) -> float:
	return PERSON_DY + (2.0 if n.pose == "sit" and y > n.position.y else 0.0)


func blocked(p: Vector2, who: Node2D) -> bool:
	for c in [Vector2(-5, -5), Vector2(5, -5), Vector2(-5, -1), Vector2(5, -1)]:
		var q: Vector2 = p + c
		var t := Vector2i(floori(q.x / TILE), floori(q.y / TILE))
		if t.x < 0 or t.y < 0 or t.x >= tw or t.y >= th or solid.has(t):
			return true
	for n: Actor in npcs:
		if n == who or not n.visible or n.info.get("ghost", false):
			continue
		if absf(n.position.x - p.x) < PERSON_DX and absf(n.position.y - p.y) < _person_dy(n, p.y):
			# already overlapping (a cutscene parked someone on top of you):
			# any step that doesn't go deeper in is allowed, so you can't be pinned
			var cur: Vector2 = who.position
			if absf(n.position.x - cur.x) < PERSON_DX and absf(n.position.y - cur.y) < _person_dy(n, cur.y) \
					and p.distance_to(n.position) >= cur.distance_to(n.position):
				continue
			return true
	if who != player and absf(player.position.x - p.x) < PERSON_DX and absf(player.position.y - p.y) < PERSON_DY:
		return true
	return false


func _after_step() -> void:
	var t := Vector2i(floori(player.position.x / TILE), floori((player.position.y - 3) / TILE))
	for e in def.get("exits", []):
		if (e.rect as Rect2i).has_point(t):
			run(handler.exit.bind(e))
			return
	for trig in def.get("triggers", []):
		if (trig.rect as Rect2i).has_point(t) and not fired.has(trig.id):
			if trig.get("once", true):
				fired[trig.id] = true
			run(handler.trigger.bind(trig.id))
			return


func _dust(p: Vector2) -> void:
	for i in 3:
		var d := Sprite2D.new()
		d.texture = Art.shadow(4, 3)
		d.modulate = Color(Pal.CREAM, 0.5)
		d.position = p + Vector2(randf_range(-4, 4), -1)
		decals.add_child(d)
		var tw := d.create_tween().set_parallel(true)
		tw.tween_property(d, "position", d.position + Vector2(randf_range(-6, 6), -4), 0.35)
		tw.tween_property(d, "modulate:a", 0.0, 0.35)
		tw.chain().tween_callback(d.queue_free)


func run(co: Callable) -> void:
	## Runs an async event with player control locked until it finishes.
	if busy:
		return
	busy = true
	if not player.scripted:
		player.moving = false
	await co.call()
	if is_instance_valid(self):
		busy = false
		_event_end_frame = Engine.get_process_frames()


func _update_npcs(delta: float) -> void:
	for n: Actor in npcs:
		if n.scripted:
			continue
		if not n.info.get("wander", false) or busy or paused:
			if n.walk_target == null:
				n.moving = false
			continue
		if n.walk_target == null:
			n.moving = false
			n.wander_t -= delta
			if n.wander_t <= 0:
				n.wander_t = randf_range(1.5, 4.0)
				var d := randi() % 4
				var target: Vector2 = n.position + Actor.DIRS[d] * TILE
				var home := tile_center(n.home_tile)
				if target.distance_to(home) <= TILE * n.info.get("range", 2.5) and not blocked(target, n):
					n.face(d)
					n.walk_target = target
		else:
			var tgt: Vector2 = n.walk_target
			var step := (tgt - n.position).limit_length(28.0 * delta)
			if blocked(n.position + step, n):
				n.walk_target = null
				continue
			n.position += step
			n.moving = true
			if n.position.distance_to(tgt) < 0.5:
				n.position = tgt
				n.walk_target = null


func _update_doors() -> void:
	for d in doors:
		var near := false
		for a: Actor in [player] + npcs:
			if not a.visible or a.info.get("ghost", false):
				continue
			if a == player and not d.get("player", true) and not player.scripted:
				continue
			var v: Vector2 = a.position - d.pos
			# prop doors: standing in the doorway; wall doors: on the sill or
			# the tile below it (and anyone fading in or out inside it)
			var reach: bool = (v.y > -8.0 and v.y < 30.0) if d.get("wall", false) else (v.y > -44.0 and v.y < 6.0)
			if absf(v.x) < float(d.half) + 4.0 and reach:
				near = true
				break
		if near != d.open:
			d.open = near
			if d.get("wall", false):
				(d.sprite as Sprite2D).visible = near
			else:
				(d.sprite as Sprite2D).texture = Art.prop(d.kind, 1 if near else 0)
			Sfx.play("latch", 1.0 if near else 0.88, -8.0)


func _animate(_delta: float) -> void:
	_update_doors()
	var t := Time.get_ticks_msec() / 1000.0
	for s in animated:
		if not is_instance_valid(s):
			continue
		if s.has_meta("pulse"):
			s.modulate.a = 0.75 + 0.25 * sin(t * s.get_meta("pulse") + s.get_meta("phase"))
		elif s.has_meta("holo"):
			s.texture = Art.planet(s.get_meta("holo"), 28, int(t * 6.0))
			s.modulate.a = 0.62 + (0.2 if fmod(t * 7.3, 1.0) > 0.12 else -0.25)
			s.position.y += sin(t * 2.0) * 0.02
		elif s.has_meta("frames"):
			s.texture = Art.prop(s.get_meta("kind"), int(s.get_meta("base", 0)) + int(t * s.get_meta("fps")) % int(s.get_meta("frames")))
	if marker:
		marker.position.y = marker.get_meta("y") + (1.0 if fmod(t, 0.6) < 0.3 else -1.0)


# ------------------------------------------------------------- interact ----

func _interact() -> void:
	var front: Vector2 = player.position + Actor.DIRS[player.dir] * 12 + Vector2(0, -3)
	for n: Actor in npcs:
		if n.visible and n.position.distance_to(front + Vector2(0, 3)) < 13:
			run(_talk.bind(n))
			return
	var t := Vector2i(floori(front.x / TILE), floori(front.y / TILE))
	if events.has(t):
		run(handler.examine.bind(events[t]))


func _talk(n: Actor) -> void:
	n.walk_target = null
	n.moving = false
	var was := n.dir
	if not n.info.get("no_turn", false) and n.pose == "walk":
		n.face_toward(player.position)
	await handler.talk(n)
	if is_instance_valid(n) and n.info.get("turn_back", true) and n.info.get("wander", false) == false:
		n.face(was)


# --------------------------------------------------------------- helpers ---

func actor(id: String) -> Actor:
	if id == "player":
		return player
	return by_id.get(id, null)


var _pan_k := -1.0
var _pan_from := Vector2.ZERO
var _pan_id := 0


func pan_to(p: Vector2, t: float = 0.8) -> void:
	## Ease the camera from exactly where it is now to its framing of p.
	cam_follow = false
	cam_focus = p
	_pan_id += 1
	var id := _pan_id
	_pan_from = cam.position
	_pan_k = 0.0
	var tw_ := create_tween()
	tw_.tween_method(func(k: float) -> void:
		if id == _pan_id:
			_pan_k = k, 0.0, 1.0, t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw_.finished
	if id == _pan_id:
		_pan_k = -1.0


func pan_back(t: float = 0.6) -> void:
	await pan_to(player.position, t)
	cam_follow = true


func set_tint(c: Color, t: float = 0.6) -> void:
	var tw_ := create_tween()
	tw_.tween_property(tint, "color", c, t)
	await tw_.finished


func show_marker(tile: Vector2i) -> void:
	if marker == null:
		marker = Sprite2D.new()
		marker.texture = Art.ui("marker")
		marker.z_index = 30
		add_child(marker)
	marker.position = Vector2(marker_x(tile), tile_center(tile).y - 22)
	marker.set_meta("y", marker.position.y)
	marker.visible = true


func marker_x(tile: Vector2i) -> float:
	## Where the marker centres for whatever is at tile: the middle of the
	## whole thing drawn there, not of the one tile named. A 2-wide door or
	## exit gets the marker between its two tiles. In order: someone standing
	## there, a prop whose footprint (or anchor) is that tile, then a prop
	## whose footprint is on the row just above (the tile is the step in front
	## of it), a run of door or stair tiles along the row (at the tile or just
	## above it), an exit rect; else the tile's centre (godot-jrpg-style 7b3).
	for a in npcs:
		if is_instance_valid(a) and a.visible and Vector2i(floori(a.position.x / TILE), floori(a.position.y / TILE)) == tile:
			return a.position.x
	for p in prop_spans:
		if (p.area as Rect2i).has_point(tile) or p.tile == tile:
			return p.x
	# the step in front of a prop (a desk, crate or console on the row above)
	for p in prop_spans:
		if (p.area as Rect2i).has_point(tile + Vector2i(0, -1)):
			return p.x
	# the door or stairs at tile, or the door just above it (a route
	# marker on the step in front of a door in the top wall)
	for q in [tile, tile + Vector2i(0, -1)]:
		var ch := char_at(q)
		if "DdSvU".contains(ch):
			var x0: int = q.x
			while char_at(Vector2i(x0 - 1, q.y)) == ch:
				x0 -= 1
			var x1: int = q.x
			while char_at(Vector2i(x1 + 1, q.y)) == ch:
				x1 += 1
			return (x0 + x1 + 1) * TILE / 2.0
	for e in def.get("exits", []):
		var r: Rect2i = e.rect
		if r.has_point(tile):
			return (r.position.x + r.end.x) * TILE / 2.0
	return tile_center(tile).x


func hide_marker() -> void:
	if marker:
		marker.visible = false


func prop_sprite(id: String) -> Sprite2D:
	return props.get(id, null)
