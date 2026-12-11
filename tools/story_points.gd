extends RefCounted
## ./run_story <id>: start the story at one of its points (tools/story_points.json)
## with the game state a player would have there. Dev tool: Main only loads
## this in debug builds, tools/ is left out of every export, and Game.testing
## keeps it from writing a save slot, the profile or achievements.

const PATH := "res://tools/story_points.json"

var m: Node
var story: Story


func _init(p_main: Node) -> void:
	m = p_main
	story = p_main.story


static func table() -> Dictionary:
	var f := FileAccess.open(PATH, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text()) if f else null
	return d if d is Dictionary else {}


static func find(id: String) -> Dictionary:
	for p in table().get("points", []):
		if str(p.get("id", "")) == id:
			return p
	return {}


func run(id: String, args: PackedStringArray) -> void:
	var t := table()
	var point := find(id)
	if point.is_empty():
		push_error("No story point named '%s' (tools/story_points.json); run ./run_story with no arguments to list them" % id)
		m.get_tree().quit(1)
		return
	var progress := str(_arg(args, "--progress=", str(point.get("progress", "new"))))
	if not t.progress.has(progress):
		push_error("No progress preset '%s' (tools/story_points.json: %s)" % [progress, ", ".join(t.progress.keys())])
		m.get_tree().quit(1)
		return
	setup(point, t.progress[progress], args)
	print("[run_story] %s: %s (chapter %s, progress %s). Nothing is saved." % [id, point.get("desc", ""), Game.chapter, progress])
	m.fade_rect.color = Color(Pal.INK, 1.0)
	await enter(point, args)


# ----------------------------------------------------------------- state ---

func setup(point: Dictionary, pre: Dictionary, args: PackedStringArray) -> void:
	## A fresh playthrough, then the progress preset, the point's own
	## overrides and the command line's --set overrides on top.
	Game.testing = true
	Game.profile = Game._default_profile()
	Game.new_game()
	Game.in_story = true
	Game.player_name = _arg(args, "--name=", "Ari")
	Game.chapter = str(point.get("chapter", "prologue"))
	Game.dev_god = args.has("--god")
	# the choices made before this point (later scenes refer back to them)
	if Game.chapter != "prologue" or str(point.id) in ["prologue_night", "departure", "parade", "parade_lineup"]:
		Game.vars.letter_choice = "doubt"
	if Game.chapter != "prologue" or str(point.id) == "parade_lineup":
		Game.vars.night_response = "fear"
	if Game.chapter != "prologue":
		Game.vars.parade_focus = "recruits"
		Game.vars.orientation_question = "failure"
	if Game.chapter == "hub":
		Game.vars.briefing_question = "fail"
		Game.vars.aftermath_response = "easy"
	var s := Game.story
	var levels: Dictionary = pre.get("levels", {})
	s.completed_levels = levels.duplicate()
	s.interval_count = int(pre.get("interval_count", 0))
	s.deployments = int(pre.get("deployments", 0))
	s.credits = int(pre.get("credits", 0))
	s.relationships = (pre.get("relationships", {}) as Dictionary).duplicate()
	for k in ["home_contacts", "midas_dead", "midas_death_announced"]:
		if pre.has(k):
			s[k] = pre[k]
	if int(s.interval_count) > 0:
		s.terminal_seen = true
		s.building_told = true
	# planets open the way mark_completed opens them
	if Game.highest("terra_virex") >= 2:
		Game._unlock("glacien_ix")
		Game._unlock("ignara_prime")
	if Game.completed_count() >= 5:
		Game._unlock("tempestris")
	if Game.highest("tempestris") >= 2:
		Game._unlock("viscera_nova")
	for p in levels:
		Game._unlock(p)
	var lo: Dictionary = pre.get("loadout", {})
	s.weapons.clear()
	s.weapons.append_array(lo.get("weapons", ["basic"]))
	s.weapon = str(s.weapons[-1])
	s.upgrades.cooldown = int(lo.get("cooldown", 0))
	s.upgrades.armor = int(lo.get("armor", 0))
	s.specials.clear()
	if int(lo.get("missile", 0)) > 0:
		s.specials.append("missile")
		s.upgrades.missile = int(lo.missile)
	if bool(lo.get("shield", false)):
		s.specials.append("ext_shield")
	for k in point.get("set", {}):
		_set_value(k, point.set[k])
	for a in args:
		if a.begins_with("--set="):
			var kv := a.substr(6).split("=", true, 1)
			if kv.size() == 2:
				var v = JSON.parse_string(kv[1])
				_set_value(kv[0], v if v != null else kv[1])
				print("[run_story] set %s = %s" % [kv[0], _get_value(kv[0])])


func _set_value(key: String, value) -> void:
	## story.<key>, or vars.<key> for Game.vars; dots reach into dictionaries
	## (relationships.hiro, completed_levels.terra_virex).
	var root: Dictionary = Game.story
	if key.begins_with("vars."):
		root = Game.vars
		key = key.substr(5)
	var bits := key.split(".")
	for i in bits.size() - 1:
		if not root.get(bits[i]) is Dictionary:
			root[bits[i]] = {}
		root = root[bits[i]]
	if value is float and value == floorf(value):
		value = int(value)
	root[bits[-1]] = value


func _get_value(key: String):
	var root = Game.vars if key.begins_with("vars.") else Game.story
	for b in key.trim_prefix("vars.").split("."):
		root = root.get(b) if root is Dictionary else null
	return root


static func _arg(args: PackedStringArray, prefix: String, fallback: String = "") -> String:
	for a in args:
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


# ----------------------------------------------------------------- entry ---

func enter(point: Dictionary, args: PackedStringArray) -> void:
	var map_id := _arg(args, "--map=")
	match str(point.get("start", "")):
		"prologue_start":
			await story.prologue.start()
		"prologue_evening":
			await story.prologue._evening()
		"resume":
			await _resume(point.resume)
		"prologue_night":
			story.prologue.evening = true
			m.load_map(story.prologue._house("home_up"), Vector2i(3, 4), 1)
			await story.prologue._night()
		"departure":
			await story.prologue._departure()
			await story.prologue.parade()
		"parade":
			await story.prologue.parade()
		"parade_lineup":
			await _resume({"phase": "parade", "map": "parade", "tile": [17, 10], "dir": 1})
			await story.trigger("lineup")
		"orientation":
			await story.academy.orientation()
		"badge":
			# the badge goes on in the orientation hall, with its recruits
			m.load_map(Maps.hall(), Vector2i(5, 9), 1)
			Sfx.music("low_sync_hum", 0.5)
			m.world.tint.color = Maps.COLD
			await story.academy.badge()
		"pods":
			await story.academy.pods()
		"briefing":
			await story.academy.briefing()
		"waiting":
			await story.academy.waiting()
		"deploy_first":
			await story.academy.deploy_first()
		"aftermath":
			await story.academy.aftermath({"result": "win", "credits": 10, "score": 1000})
		"hub_first":
			await story.hub.enter({"result": "win", "credits": 10, "score": 1000})
		"hub":
			await _hub(map_id)
		"talk":
			await _hub("")
			var who := str(point.who)
			var act: Actor = m.world.actor(who) if m.world else null
			if act == null:
				push_error("[run_story] %s isn't in the Commons with this state" % who)
				return
			await story.talk(act)
		"examine":
			await _hub("")
			await story.examine({"id": str(point.what)})
		"midas_memory":
			await _hub("")
			m.world.busy = true
			await story.hub._midas_memory()
			m.world.busy = false
		"stargazing":
			story.set_phase("hub")
			m.load_map(Building.map("room_observation"), Vector2i(10, 6), 1)
			await m.fade_in(0.6)
			await story.wing._stargazing()
		"demo_end":
			await story.hub.demo_end(true)
		"ending":
			m.load_map(story.hub._map(), Vector2i(12, 12), 1)
			await m.fade_in(0.6)
			await story.endings.play(str(point.ending))
		_:
			push_error("[run_story] story point '%s' has no start '%s'" % [point.id, point.get("start", "")])


func _hub(map_id: String) -> void:
	## Into an interval: the Commons (its arrival scenes and all), or with
	## --map=<id> straight onto that building map.
	if map_id != "":
		if await _resume({"phase": "hub", "map": map_id, "tile": [-1, -1], "dir": 0}):
			return
		push_error("[run_story] no hub map '%s'; going to the Commons" % map_id)
	await story.hub.enter({})


func _resume(r: Dictionary) -> bool:
	var t: Array = r.get("tile", [5, 5])
	# npcs null: everyone stays where the chapter puts them (an empty
	# dictionary would hide them all, as people a save didn't see)
	var loc := {"phase": r.phase, "map": r.map, "dir": int(r.get("dir", 0)), "npcs": null}
	if int(t[0]) < 0:
		# a building map: walk in from the map it hangs off
		var id := str(r.map)
		if id != "commons" and not Building.PARENT.has(id):
			return false
		var arr: Array = Building.arrival(id, str(Building.PARENT.get(id, "ops")), Building.map(id))
		var at: Vector2i = arr[0]
		t = [at.x, at.y]
		loc.dir = int(arr[1])
	loc.x = float(int(t[0]) * World.TILE + World.TILE / 2)
	loc.y = float(int(t[1]) * World.TILE + World.TILE / 2)
	return await story.resume(loc)
