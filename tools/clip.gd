extends Node
## Clip capture hook for the video-creator skill (~/.claude/skills/video-creator).
##
## Not part of the game: the skill copies this file into a scratch worktree of
## the version it is filming and registers it as an autoload there with an
## override.cfg, so it also works on versions from before it existed. Godot
## runs with --write-movie (fixed fps), the game starts the usual way (./run_boss
## and ./run_mission args, a PK_TEST scenario, or a plain boot), and this node:
##   - seeds the RNG so the same spec gives the same clip,
##   - plays missions with a small bot and keeps the player alive,
##   - hides dev-only overlays (the GOD tag),
##   - can jump to a mission time or a boss phase,
##   - prints the movie frames to keep ([clip] rec_start / rec_end) and quits.
## Debug builds only (the skill runs the editor binary on the source tree).
##
## Env (all optional except CLIP_SEC):
##   CLIP_SEC=15        seconds to keep
##   CLIP_ANCHOR=boot | mission | fight | boss
##                      when the clock starts: game boot, the mission running
##                      (after its intro), the fight (intro done and the boss
##                      on screen) or the boss fully entered. Default: boss for
##                      --boss=, mission for --mission=, boot otherwise.
##   CLIP_AFTER=2.5     seconds after the anchor before recording starts
##   CLIP_AT=80         mission time to jump to first (the dev panel's timeline jump)
##   CLIP_PHASE=3       boss phase to fight (1-based): its HP is set into that phase
##   CLIP_PHASE_AFTER=3 seconds after the anchor before the phase is set (let the
##                      boss's name card clear so its transform plays in shot)
##   CLIP_BOT=0         no bot (default on in missions)
##   CLIP_GOD=0         let the player take damage (default: can't die)
##   CLIP_SEED=1        RNG seed (default 1)
##   CLIP_FPS=60        the movie's --fixed-fps (the clock counts frames)
##   CLIP_MUSIC=0       mute the game's music bus, keep sound effects (trailers
##                      lay their own music over the clips)
##   CLIP_CAPTION=TEXT  a caption in the game's pixel font, bottom centre, for
##                      the whole run (drawn in the 320x180 game viewport)
##   CLIP_MAP=commons   a field map to film (a Building map id, or "hub" for the
##                      Commons as the story builds it). Run with PK_TEST=clipmap
##                      (no autotest scenario: the title is skipped, nothing else
##                      runs). CLIP_TILE=x,y and CLIP_DIR=0..3 place the player;
##                      CLIP_WALK=x,y walks them there after 0.6 s; the map's
##                      route marker shows (or CLIP_MARKER=x,y).
##   CLIP_SCRIPT=/abs/path.gd  a staging script (outside the project) with
##                      func run(clip: Node, main: Node) -> void (may await):
##                      sets up a story moment (map, cast, the scene function)
##                      the same way on every version filmed, for BEFORE /
##                      AFTER clips of field fixes. Run with PK_TEST=clipmap.
##                      With CLIP_ANCHOR=script the clock starts when the
##                      script calls clip.mark() (after its setup).
##   CLIP_TALK=1        press accept every 0.5 s while a dialog box is open
##                      (story scenes play through on their own)

var sec := 15.0
var anchor := "boot"
var after := 0.0
var phase := 0
var phase_after := 0.0
var bot := true
var god := true
## The clock is drawn frames, not game time: under --write-movie --fixed-fps
## every drawn frame is one movie frame, and slow motion (time_scale) or a
## hit-stop must not stretch the clip.
var fps := 60
var _anchor_frame := -1
var _start_frame := -1
var _phased := {}
var _quitting := false
var _caption: Node = null
var _map_done := false
var _script_done := false
var _talk_t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.is_debug_build():
		queue_free()
		return
	sec = float(_env("CLIP_SEC", "15"))
	after = float(_env("CLIP_AFTER", "0"))
	phase = int(_env("CLIP_PHASE", "0"))
	phase_after = float(_env("CLIP_PHASE_AFTER", "0"))
	bot = _env("CLIP_BOT", "1") != "0"
	fps = int(_env("CLIP_FPS", "60"))
	god = _env("CLIP_GOD", "1") != "0"
	var args := " ".join(OS.get_cmdline_user_args())
	var def_anchor := "boss" if args.contains("--boss=") else ("mission" if args.contains("--mission=") else "boot")
	anchor = _env("CLIP_ANCHOR", def_anchor)
	seed(int(_env("CLIP_SEED", "1")))
	var game := get_node_or_null("/root/Game")
	if game:
		if "dev_seed" in game:
			game.dev_seed = int(_env("CLIP_SEED", "1"))
		if _env("CLIP_AT", "") != "" and "dev_jump" in game:
			game.dev_jump = float(_env("CLIP_AT", "0"))
	print("[clip] %.1f s, anchor %s +%.1f s, phase %d, bot %s, god %s" % [sec, anchor, after, phase, bot, god])
	if anchor == "boot":
		_anchor_frame = 0


func _env(k: String, d: String) -> String:
	var v := OS.get_environment(k).strip_edges()
	return v if v != "" else d


func _mission() -> Node:
	var main = get_node_or_null("/root/Game").get("main") if get_node_or_null("/root/Game") else null
	if main == null or not is_instance_valid(main) or not ("mission_layer" in main) or main.mission_layer == null:
		return null
	for c in main.mission_layer.get_children():
		if "running" in c and "threats" in c:
			return c
	return null


func _bosses(m: Node) -> Array:
	if m == null or not ("bosses" in m):
		return []
	return m.bosses.filter(func(b): return is_instance_valid(b) and not b.dying)


func _process(_delta: float) -> void:
	var m := _mission()
	var game := get_node_or_null("/root/Game")
	if m != null:
		_clean(m, game)
		if phase > 0 and _anchor_frame >= 0 and Engine.get_frames_drawn() >= _anchor_frame + int(round(phase_after * fps)):
			_set_phase(m)
		if bot:
			_bot(m)
	if _env("CLIP_MUSIC", "1") == "0":
		for bus in ["Music", "MusicBus"]:
			var i := AudioServer.get_bus_index(bus)
			if i >= 0 and not AudioServer.is_bus_mute(i):
				AudioServer.set_bus_mute(i, true)
	if not _map_done and _env("CLIP_MAP", "") != "":
		_load_map()
	if not _script_done and _env("CLIP_SCRIPT", "") != "":
		_run_script()
	if _env("CLIP_TALK", "0") == "1":
		_talk(_delta)
	if _caption == null and _env("CLIP_CAPTION", "") != "":
		_add_caption(_env("CLIP_CAPTION", ""))
	var f := Engine.get_frames_drawn()
	if _anchor_frame < 0:
		if not _anchor_reached(m):
			return
		_anchor_frame = f
	if _start_frame < 0 and f >= _anchor_frame + int(round(after * fps)):
		_start_frame = f
		print("[clip] rec_start frame=%d" % _start_frame)
	if _start_frame >= 0 and not _quitting and f >= _start_frame + int(round(sec * fps)):
		_quitting = true
		print("[clip] rec_end frame=%d" % f)
		get_tree().quit()


func _vec(k: String, d: String) -> Vector2i:
	var parts := _env(k, d).split(",")
	return Vector2i(int(parts[0]), int(parts[1]))


func _load_map() -> void:
	## CLIP_MAP: put the player on a field map with its route marker up.
	var game := get_node_or_null("/root/Game")
	var main = game.get("main") if game else null
	if main == null or not is_instance_valid(main) or main.get("story") == null:
		return
	_map_done = true
	game.new_game()
	game.player_name = "Ari"
	game.chapter = "hub"
	for pl in ["terra_virex", "glacien_ix"]:
		game.story.completed_levels[pl] = 3
	main.fade_rect.color.a = 0.0
	var id := _env("CLIP_MAP", "hub")
	var d: Dictionary = main.story.hub._map() if id == "hub" else Building.map(id)
	var w = main.load_map(d, _vec("CLIP_TILE", "2,4"), int(_env("CLIP_DIR", "0")))
	var mk = _vec("CLIP_MARKER", "0,0") if _env("CLIP_MARKER", "") != "" else w.def.get("route", null)
	if mk is Vector2i:
		w.show_marker(mk)
	if _env("CLIP_WALK", "") != "":
		await get_tree().create_timer(0.6).timeout
		if is_instance_valid(w) and is_instance_valid(w.player):
			w.player.walk_to([w.tile_center(_vec("CLIP_WALK", "0,0"))], 50.0)


func _run_script() -> void:
	var game := get_node_or_null("/root/Game")
	var main = game.get("main") if game else null
	if main == null or not is_instance_valid(main) or main.get("story") == null:
		return
	_script_done = true
	var g := GDScript.new()
	g.source_code = FileAccess.get_file_as_string(_env("CLIP_SCRIPT", ""))
	if g.reload() != OK:
		push_error("[clip] CLIP_SCRIPT failed to compile")
		return
	var obj = g.new()
	await obj.run(self, main)


func mark() -> void:
	## CLIP_ANCHOR=script: the staging script says the shot starts now.
	if _anchor_frame < 0:
		_anchor_frame = Engine.get_frames_drawn()


func _talk(delta: float) -> void:
	var game := get_node_or_null("/root/Game")
	var main = game.get("main") if game else null
	if main == null or not is_instance_valid(main) or main.get("dialog") == null:
		return
	_talk_t += delta
	if main.dialog.visible and _talk_t >= 0.5:
		_talk_t = 0.0
		_send("accept", true)
		await get_tree().create_timer(0.08).timeout
		_send("accept", false)


func _anchor_reached(m: Node) -> bool:
	if m == null or not m.running or m.get("_dev_catching") == true:
		return false
	match anchor:
		"mission":
			return true
		"fight", "boss":
			for b in _bosses(m):
				if b.get("_enter_t") == null or b._enter_t <= 0.0:
					if anchor == "fight" or not b.has_method("can_be_hit") or b.can_be_hit():
						return true
	return false


func _clean(m: Node, game: Node) -> void:
	# dev-only overlays never reach a clip
	var tag = m.get("_dev_tag")
	if tag != null and is_instance_valid(tag):
		tag.modulate.a = 0.0
	if game and god and "dev_god" in game:
		game.dev_god = true


func _add_caption(text: String) -> void:
	var game := get_node_or_null("/root/Game")
	var shell = game.get("shell") if game else null
	if shell == null or not is_instance_valid(shell) or shell.get("viewport") == null:
		return
	var layer := CanvasLayer.new()
	layer.layer = 90
	shell.viewport.add_child(layer)
	var art := get_node_or_null("/root/Art")
	var l: Label
	if art and art.has_method("shadow_label"):
		l = art.shadow_label(text, Color(1, 1, 1), 1)
	else:
		l = Label.new()
		l.text = text
	# a dark band so the caption reads over any scene
	var band := ColorRect.new()
	band.color = Color(0.086, 0.075, 0.122, 0.78)
	band.position = Vector2(0, 162)
	band.size = Vector2(320, 18)
	layer.add_child(band)
	layer.add_child(l)
	var w: float = art.text_width(text) if art and art.has_method("text_width") else l.get_minimum_size().x
	l.position = Vector2(round(160.0 - w / 2.0), 166)
	_caption = layer


func _set_phase(m: Node) -> void:
	for b in _bosses(m):
		if _phased.has(b) or not ("phases" in b) or b.phases.is_empty():
			continue
		if b.get("_enter_t") != null and b._enter_t > 0.0:
			continue
		var i := clampi(phase - 1, 0, b.phases.size() - 1)
		_phased[b] = true
		if i == 0:
			continue
		# the middle of that phase's HP band
		var hi := float(b.phases[i - 1].get("until", 1.0))
		var lo := float(b.phases[i].get("until", 0.0))
		b.hp = b.max_hp * (hi + lo) * 0.5
		if b.has_method("_set_phase"):
			b._set_phase(i)
		print("[clip] %s set to phase %d (hp %.0f/%.0f)" % [b.get("boss_id"), i + 1, b.hp, b.max_hp])


func _bot(m: Node) -> void:
	## The autotest's mission bot: shield toward rocks and shots, gun toward
	## everything else. Kept here (not loaded from tools/autotest.gd) so old
	## versions can be filmed the same way.
	if not m.running:
		if (m.finished or not m.alive) and Engine.get_process_frames() % 20 == 0:
			_send("accept", true)
			_send.call_deferred("accept", false)
		return
	if not ("CENTER" in m) or not m.has_method("_try_fire"):
		return
	var c: Vector2 = m.CENTER
	var best = null
	var best_d := INF
	for s in m.shots:
		var d: float = s.lp.distance_to(c)
		if d < 120.0 and d < best_d:
			best_d = d
			best = {"lp": s.lp, "rock": true}
	for th in m.threats:
		if not th.can_be_hit():
			continue
		var d: float = th.lp.distance_to(c) * (0.6 if th.is_asteroid else 1.0)
		if d < best_d:
			best_d = d
			best = {"lp": th.lp, "rock": th.is_asteroid}
	if best == null:
		return
	var to: Vector2 = (best.lp - c).normalized()
	if best.rock:
		var sum := Vector2.ZERO
		for s in m.shots:
			var d: float = s.lp.distance_to(c)
			if d < 170.0:
				sum += (s.lp - c).normalized() / maxf(20.0, d)
		for th in m.threats:
			if th.is_asteroid:
				var d: float = th.lp.distance_to(c)
				if d < 170.0:
					sum += (th.lp - c).normalized() / maxf(20.0, d)
		if sum.length() > 0.0001:
			to = sum.normalized()
	if "_aim_mode" in m:
		m._aim_mode = "key"
	m.facing = -to if best.rock else to
	if not best.rock:
		m._try_fire(true)
	else:
		for th in m.threats:
			if not th.is_asteroid and th.can_be_hit() and (th.lp - c).normalized().dot(m.facing) > 0.97:
				m._try_fire(true)
				break


func _send(action: String, pressed: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = pressed
	Input.parse_input_event(e)
