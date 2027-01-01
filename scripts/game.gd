extends Node
## Game state autoload: the pilot, story choices and Protektor's progression rules
## (ported from MissionProgress: unlocks, relationships, Midas, endings).

## Three save slots hold playthroughs; the profile holds what carries over
## between them (planet unlocks, Protektor upgrades, Free Missions, endings).
const SLOTS := 3
const LEGACY_SAVE_PATH := "user://protektor_jrpg_save.json"
const PROFILE_PATH := "user://protektor_profile.json"
const PILOTS := ["hiro", "pala", "midas"]
const LEVELS := 3
const FAILURE_ENDING_COUNT := 3

var main: Node
const DEFAULT_NAME := "Ari"
var player_name := DEFAULT_NAME
var look := 0
## The player's eyebrow type, chosen at name entry (ArtPeople.BROW_TYPES).
var brows := "straight"
var vars := {}
var story := {}
var unlocked: Array = ["terra_virex"]
var seen: Array = ["terra_virex"]
var arcade := {}
var games_completed := 0
var history: Array = []
var chapter := "prologue"
## Where the player was standing at the last save made while they were free
## to walk (Story.snapshot): {phase, map, name, x, y, dir, npcs}. Loading
## rebuilds that map and puts them back there (Story.begin). Empty means the
## chapter starts from its beginning.
var location := {}
var slot := 1
## Whether a story playthrough is live. Free Missions and the title run on
## the profile alone, and must never write their blank story into a slot.
var in_story := true
## Carried between playthroughs. story.upgrades/specials/weapons point into it.
var profile := {}
var rng := RandomNumberGenerator.new()
## Set by ./run_mission: nothing is written to the save file.
var testing := false
## ./run_mission god mode (its backtick debug panel, or --god): the player takes no damage.
var dev_god := false
## ./run_mission timeline tools (DevPanel): the mission time to jump to on the
## next start (-1 = none), the spawn seed a jump replays, and the play speed.
var dev_jump := -1.0
var dev_seed := 0
var dev_speed := 1.0
## Achievements and their running stats outlive any one playthrough.
const ACH_PATH := "user://protektor_achievements.json"
var achieved := {}
var achv_stats := {}
## The window shell (game picture + touch controls).
var shell: Shell
## Touch: whether on-screen controls are in use, and in a mission the
## floating joystick's aim (a vector up to length 1; zero when released).
var touch_active := false
var touch_aim := Vector2.ZERO
## Minigames pick their touch layout ("" = auto, "console" = stick + A/B)
## and set touch_running only while one is live (see TouchControls).
var touch_layout := ""
var touch_running := false
## A Starbox game's pause screen is up (touch shows B to quit it).
var touch_paused := false


func _ready() -> void:
	rng.randomize()
	CrashGuard.install()
	if Demo.on():
		DisplayServer.window_set_title(Demo.window_title())
	print("Protektor v%s, %s build" % [ProjectSettings.get_setting("application/config/version", "?"), Build.describe()])
	_init_save_dir()
	load_settings()
	Fullscreen.apply_startup()
	Display.apply_startup()
	_migrate_legacy_save()
	load_profile()
	new_game()
	load_achievements()


func _exit_tree() -> void:
	CrashGuard.session_ended()


func _notification(what: int) -> void:
	# Android may kill a backgrounded app without a clean exit: that isn't a
	# crash, so drop the crash marker while in the background.
	if what == NOTIFICATION_APPLICATION_PAUSED:
		CrashGuard.session_ended()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		CrashGuard.session_started()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		Display.focus_changed(false)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		Display.focus_changed(true)


func new_game() -> void:
	vars = {}
	story = {
		"completed_levels": {}, "relationships": {"hiro": 0, "pala": 0, "midas": 0}, "conversations": [],
		"home_contacts": 0, "midas_dead": false, "midas_death_announced": false, "midas_death_response": "", "midas_breakdown_seen": false,
		"missions_failed": 0, "home_unavailable": false, "pala_unavailable": false, "pala_escape_chosen": false,
		"story_ending_requested": false, "interval_used": false, "interval_count": 0, "last_mission": "",
		"terminal_seen": false, "deployments": 0,
		"credits": 0, "medicine": 0, "training": {"block": 0, "shoot": 0, "combo": 0},
		"stripped": false, "bought": false,
	}
	chapter = "prologue"
	location = {}
	in_story = true
	_link_profile()


func _link_profile() -> void:
	## Upgrades live in the profile; the story just points at them, so a
	## purchase in any playthrough carries into the next.
	if profile.is_empty():
		profile = _default_profile()
	story.upgrades = profile.upgrades
	story.specials = profile.specials
	story.weapons = profile.weapons
	story.weapon = profile.weapon
	unlocked = profile.unlocked
	seen = profile.unlocked
	arcade = profile.arcade
	history = profile.history
	games_completed = int(profile.games_completed)


func _default_profile() -> Dictionary:
	return {"unlocked": ["terra_virex"], "upgrades": {"cooldown": 0, "armor": 0}, "specials": [], "weapons": ["basic"],
		"weapon": "basic", "arcade": {}, "history": [], "games_completed": 0}


# ------------------------------------------------------------------ pilot ---

func player_spec(outfit: String = "") -> Dictionary:
	var l: Dictionary = Data.LOOKS[look]
	var s := l.duplicate()
	s.id = "player%d%s" % [look, brows]
	s.brows = brows
	s.name = player_name
	s.voice = "child"
	if outfit == "":
		outfit = "home" if chapter == "prologue" else "academy"
		# in the prologue, dress the portrait like the walker on the map
		# (the parade uniform at the parade, home clothes at home)
		if chapter == "prologue" and main != null and is_instance_valid(main.get("world")):
			var worn := str(main.world.def.get("outfit", ""))
			if worn != "":
				outfit = worn
	# Mother's scarf: given the night before the parade, first worn at it, and
	# never taken off after (every outfit but the prologue's home clothes).
	if outfit != "home" or chapter != "prologue":
		s.scarf = true
		s.id += "s"
	# Juno and Tomas's ribbon bracelet: on from the moment they give it to you
	# on departure morning (home clothes included), never taken off after.
	if bool(story.get("bracelet", false)):
		s.bracelet = true
		s.id += "b"
	if outfit == "home":
		s.top = Pal.SAGE.lerp(Pal.TEAL, 0.3)
		s.hood = true
		s.hoodc = Pal.SAGE
		s.bottom = Pal.SLATE
		s.variant = "home"
	else:
		s.top = Pal.ROSE.lerp(Pal.SLATE, 0.35)
		s.hood = true
		s.hoodc = Pal.ROSE.lerp(Pal.SLATE, 0.2)
		s.jacket = Data.JACKET
		s.bottom = Pal.INK2.lerp(Pal.SLATE, 0.4)
		s.badge = outfit != "parade"
		s.variant = outfit
	s.shoes = Pal.BARK
	var sp := sync_percent()
	if sp >= 75:
		s.hollow = true
	return s


func cast(id: String) -> Dictionary:
	## Cast spec, aged by the story (Hiro empties out as he synchronizes).
	if id == "player":
		return player_spec()
	if Data.RECRUITS.has(id):
		var rc: Array = Data.RECRUITS[id]
		var rs: Dictionary = Data.EXTRAS[int(rc[0]) % Data.EXTRAS.size()].duplicate()
		rs.id = "rec_" + id
		rs.name = rc[1]
		rs.voice = rc[2]
		return rs
	var s: Dictionary = Data.CAST[id].duplicate()
	if id == "hiro":
		var r := relationship("hiro")
		if r >= 1:
			s.smile = false
		if r >= 3:
			s.hollow = true
		s.variant = "r%d" % mini(r, 3)
	return s


func sync_percent() -> int:
	## Cosmetic pilot-status readout (GDD 11.1): missions and Hiro pull it up,
	## Pala, home and Midas keep you human.
	var v := 12 + completed_count() * 4 + relationship("hiro") * 7 - relationship("pala") * 3 - home_contacts() * 3 - relationship("midas") * 2
	v += int(story.get("missions_failed", 0)) * 2
	return clampi(v, 3, 99)


func stage_name() -> String:  # l10n
	## English: Labels translate it, or tr() where it is drawn.
	var p := sync_percent()
	if p < 30:
		return "Familiarity"
	if p < 55:
		return "Addiction"
	if p < 80:
		return "Desensitization"
	return "Vegetation"


# --------------------------------------------------------------- progress ---

func completed_levels() -> Dictionary:
	return story.completed_levels


func highest(planet: String) -> int:
	return int(story.completed_levels.get(planet, 0))


func record_best(level_id: String, score: int) -> void:
	## The best score on each mission, over every playthrough.
	var best: Dictionary = profile.get("best_scores", {})
	best[level_id] = maxi(score, int(best.get(level_id, 0)))
	profile.best_scores = best
	save_profile()


func total_best_score() -> int:
	var t := 0
	for v in profile.get("best_scores", {}).values():
		t += int(v)
	return t


func completed_count() -> int:
	var t := 0
	for v in story.completed_levels.values():
		t += int(v)
	return t


func is_planet_unlocked(planet: String) -> bool:
	return unlocked.has(planet)


func is_level_unlocked(planet: String, level: int, arcade_mode: bool = false) -> bool:
	if not (seen.has(planet) if arcade_mode else is_planet_unlocked(planet)):
		return false
	if level <= 1:
		return true
	var h: int = int(arcade.get(planet, 0)) if arcade_mode else highest(planet)
	return h >= level - 1


func mark_completed(planet: String, level: int, arcade_mode: bool = false) -> Array:
	## Returns newly unlocked planets.
	if arcade_mode:
		arcade[planet] = maxi(int(arcade.get(planet, 0)), level)
		save_profile()
		Achievements.check()
		return []
	story.completed_levels[planet] = maxi(highest(planet), level)
	var before := unlocked.duplicate()
	if highest("terra_virex") >= 2:
		_unlock("glacien_ix")
		_unlock("ignara_prime")
	if completed_count() >= 5:
		_unlock("tempestris")
	if highest("tempestris") >= 2:
		_unlock("viscera_nova")
	var fresh := []
	for p in unlocked:
		if not before.has(p):
			fresh.append(p)
	save()
	Achievements.check()
	return fresh


func _unlock(planet: String) -> bool:
	if unlocked.has(planet) or not Data.PLANETS.has(planet):
		return false
	unlocked.append(planet)
	if not seen.has(planet):
		seen.append(planet)
	return true


func unlock_planet(planet: String) -> bool:
	var r := _unlock(planet)
	save()
	Achievements.check()
	return r


func record_failure() -> void:
	story.missions_failed = int(story.missions_failed) + 1
	save()


func has_failure_ending() -> bool:
	return int(story.missions_failed) >= FAILURE_ENDING_COUNT


func all_levels_done() -> bool:
	for p in Data.PLANETS:
		if highest(p) < LEVELS:
			return false
	return true


func relationship(pilot: String) -> int:
	return int(story.relationships.get(pilot, 0))


func home_contacts() -> int:
	return int(story.home_contacts)


func record_conversation(choice: String, response: String = "") -> void:
	story.conversations.append({"choice": choice, "response": response, "mission": completed_count()})
	if PILOTS.has(choice):
		# Midas' second talk (relationship 2) doesn't kill him here: he dies
		# on the codec in the next story mission (Mission._midas_breakdown)
		story.relationships[choice] = relationship(choice) + 1
	elif choice == "home":
		story.home_contacts = home_contacts() + 1
	save()


func midas_dead() -> bool:
	return bool(story.midas_dead)


func midas_doomed() -> bool:
	## He has told you about his mother; the next story mission is his last.
	return relationship("midas") >= 2 and not midas_dead()


func ending_type() -> String:
	if bool(story.pala_escape_chosen):
		return "partial_pala"
	if home_contacts() >= 2 and story.get("home_escape", false):
		return "partial_parents"
	if home_contacts() >= 2:
		return "partial_parents"
	if relationship("hiro") >= 2:
		return "full_synchronization"
	return "full_synchronization_parents" if home_contacts() > 0 else "full_synchronization"


func automatic_ending_type() -> String:
	return "ascended" if all_levels_done() else "full_synchronization"


func complete_story(ending: String) -> void:
	history.append({"ending": ending, "missions": completed_count(), "failed": story.missions_failed, "at": int(Time.get_unix_time_from_system())})
	games_completed += 1
	profile.games_completed = games_completed
	chapter = "done"
	save()
	var lo := loadout()
	var bare: bool = int(lo.cooldown) == 0 and int(lo.armor) == 0 and lo.weapon == "basic" and not lo.missile and not lo.ext_shield
	if bare and not bool(story.get("bought", false)):
		achv_stats.clean_endings = int(achv_stats.get("clean_endings", 0)) + 1
	save_achievements()
	Achievements.check()


# --------------------------------------------------------------- loadout ---

func credits() -> int:
	return int(story.get("credits", 0))


func add_credits(n: int) -> void:
	story.credits = credits() + n
	save()


func spend(n: int) -> bool:
	if credits() < n:
		return false
	story.credits = credits() - n
	save()
	return true


func upgrade_level(id: String) -> int:
	return int(story.get("upgrades", {}).get(id, 0))


func has_special(id: String) -> bool:
	return story.get("specials", []).has(id)


func missile_level() -> int:
	## Auto Missile is a special that upgrades: one missile per launch per level.
	if not has_special("missile"):
		return 0
	return clampi(upgrade_level("missile"), 1, int(Data.SPECIALS.missile.max))


func has_weapon(id: String) -> bool:
	return id == "basic" or story.get("weapons", []).has(id)


func equipped_weapon() -> String:
	if bool(story.get("stripped", false)):
		return "basic"
	var w := str(story.get("weapon", "basic"))
	return w if has_weapon(w) else "basic"


func set_weapon(w: String) -> void:
	story.weapon = w
	profile.weapon = w
	save()


## The bare Protektor: what a stripped story run and every Free Mission use.
const BASE_LOADOUT := {"cooldown": 0, "armor": 0, "weapon": "basic", "missile": 0, "ext_shield": false}
## Set by the ./run_mission dev tool so its --weapon / --upgrades flags still
## apply to the (arcade-mode) missions it starts.
var dev_loadout := false


func loadout(free_mission: bool = false) -> Dictionary:
	## What the Protektor takes into a deployment. Free Missions are always
	## flown with no power-ups.
	if (free_mission and not dev_loadout) or bool(story.get("stripped", false)):
		return BASE_LOADOUT.duplicate()
	return {"cooldown": upgrade_level("cooldown"), "armor": upgrade_level("armor"), "weapon": equipped_weapon(),
		"missile": missile_level(), "ext_shield": has_special("ext_shield")}


func training_level(module: String) -> int:
	return int(story.get("training", {}).get(module, 0))


func use_medicine() -> bool:
	## A stabilizer wipes one failure from the record.
	if int(story.get("medicine", 0)) <= 0 or int(story.missions_failed) <= 0:
		return false
	story.medicine = int(story.medicine) - 1
	story.missions_failed = int(story.missions_failed) - 1
	save()
	return true


# ----------------------------------------------------------- achievements ---

func has_achievement(id: String) -> bool:
	return achieved.has(id)


func unlock_achievement(id: String) -> void:
	if testing or achieved.has(id) or Access.blocks_achievement(id):
		return
	achieved[id] = int(Time.get_unix_time_from_system())
	save_achievements()
	if main and main.has_method("toast_achievement"):
		main.toast_achievement(Achievements.find(id))


func _ach_path() -> String:
	## Test runs can point achievements at a scratch file (PK_ACH).
	return Build.dev_env("PK_ACH") if Build.dev_env("PK_ACH") != "" else _p(ACH_PATH)


func save_achievements() -> void:
	if testing:
		return
	_write(_ach_path(), {"achieved": achieved, "stats": achv_stats})
	SteamService.sync_achievements()


func load_achievements() -> void:
	var d = _read(_ach_path())
	if d is Dictionary:
		achieved = d.get("achieved", {})
		achv_stats = d.get("stats", {})
	SteamService.sync_achievements()


# ------------------------------------------------------------------- save ---

## Where saves live. Autotest runs (PK_TEST) get their own folder, wiped at
## launch, so they never touch the player's real slots, profile or
## achievements. PK_SAVE_DIR overrides it (and is not wiped).
var save_dir := "user://"


func _init_save_dir() -> void:
	var custom := Build.dev_env("PK_SAVE_DIR")
	if custom != "":
		save_dir = custom.trim_suffix("/") + "/"
	elif Build.dev_env("PK_TEST") != "":
		save_dir = "user://autotest/"
		var abs_dir := ProjectSettings.globalize_path(save_dir)
		var d := DirAccess.open(abs_dir)
		if d:
			for f in d.get_files():
				d.remove(f)
	else:
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(save_dir))


func _p(path: String) -> String:
	## A user:// save path, moved into save_dir.
	return save_dir + path.trim_prefix("user://")


func slot_path(n: int) -> String:
	return _p("user://protektor_slot_%d.json" % n)


func save() -> void:
	## Autosaves the active slot and the shared profile.
	if testing:
		return
	if not in_story:
		save_profile()
		return
	profile.weapon = story.get("weapon", "basic")
	# where the player stands, if they're free to walk right now; a save in
	# the middle of a scene keeps the last spot they were free
	if main and main.get("story") != null:
		var here: Dictionary = main.story.snapshot()
		if not here.is_empty():
			location = here
	var data := {"player_name": player_name, "look": look, "brows": brows, "vars": vars, "story": story, "chapter": chapter, "location": location,
		"saved_at": int(Time.get_unix_time_from_system()),
		"edition": Build.edition(), "store": Build.store()}
	_write(slot_path(slot), data)
	save_profile()
	Feedback.note_progress()


func save_profile() -> void:
	if testing:
		return
	_write(_p(PROFILE_PATH), profile)


func load_profile() -> void:
	profile = _default_profile()
	var d = _read(_p(PROFILE_PATH))
	if d is Dictionary:
		for k in d:
			profile[k] = d[k]
	if not profile.unlocked.has("terra_virex"):
		profile.unlocked.push_front("terra_virex")
	if not profile.weapons.has("basic"):
		profile.weapons.push_front("basic")
	for k in ["cooldown", "armor"]:
		profile.upgrades[k] = int(profile.upgrades.get(k, 0))


func _read(path: String):
	## A save file's contents, or its backup's if the file is missing or
	## damaged, or null.
	var d = _parse(path)
	if d is Dictionary:
		return d
	var b = _parse(path + ".bak")
	if b is Dictionary:
		push_warning("[save] %s is missing or damaged; using its backup" % path.get_file())
	return b


static func _parse(path: String):
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var j := JSON.new()
	return j.data if j.parse(f.get_as_text()) == OK else null


static func _write(path: String, data: Dictionary) -> bool:
	## Every save goes through here. The new file is written whole beside the
	## old one and then takes its place, so neither a crash nor Steam Cloud can
	## catch a half-written save. The one before it stays as .bak (only if it
	## reads: a damaged file never replaces a good backup).
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("[save] can't write %s (%s)" % [tmp, error_string(FileAccess.get_open_error())])
		return false
	var ok := f.store_string(JSON.stringify(data))
	f.close()
	if not ok:
		push_warning("[save] couldn't finish writing %s" % tmp)
		return false
	if _parse(path) is Dictionary:
		DirAccess.rename_absolute(path, path + ".bak")
	var err := DirAccess.rename_absolute(tmp, path)
	if err != OK:
		push_warning("[save] couldn't replace %s (%s)" % [path, error_string(err)])
	return err == OK


func slot_info(n: int) -> Dictionary:
	## A summary for the slot picker, or {} if the slot is empty.
	var d = _read(slot_path(n))
	if not (d is Dictionary):
		return {}
	var st: Dictionary = d.get("story", {})
	var done := 0
	for v in st.get("completed_levels", {}).values():
		done += int(v)
	return {"name": str(d.get("player_name", "?")), "look": int(d.get("look", 0)), "brows": str(d.get("brows", "straight")), "chapter": str(d.get("chapter", "prologue")),
		"missions": done, "credits": int(st.get("credits", 0)), "saved_at": int(d.get("saved_at", 0)), "stripped": bool(st.get("stripped", false)),
		"where": str((d.get("location", {}) as Dictionary).get("name", "")) if d.get("location", {}) is Dictionary else ""}


func most_recent_slot() -> int:
	var best := 0
	var best_t := -1
	for n in range(1, SLOTS + 1):
		var info := slot_info(n)
		if info.is_empty() or info.chapter == "done":
			continue
		if int(info.saved_at) > best_t:
			best_t = int(info.saved_at)
			best = n
	return best


func has_save() -> bool:
	return most_recent_slot() > 0


func has_any_save() -> bool:
	for n in range(1, SLOTS + 1):
		if not slot_info(n).is_empty():
			return true
	return false


func load_slot(n: int) -> bool:
	var d = _read(slot_path(n))
	if not (d is Dictionary):
		return false
	slot = n
	new_game()
	player_name = str(d.get("player_name", DEFAULT_NAME))
	look = int(d.get("look", 0))
	brows = str(d.get("brows", "straight"))
	if not ArtPeople.BROW_TYPES.has(brows):
		brows = "straight"
	vars = d.get("vars", {})
	var st: Dictionary = d.get("story", {})
	for k in st:
		if k in ["upgrades", "specials", "weapons"]:
			continue
		story[k] = st[k]
	for k in ["hiro", "pala", "midas"]:
		story.relationships[k] = int(story.relationships.get(k, 0))
	chapter = str(d.get("chapter", "prologue"))
	var loc = d.get("location", {})
	location = loc if loc is Dictionary else {}
	_link_profile()
	story.weapon = str(st.get("weapon", profile.weapon))
	return true


func start_new_game(n: int, stripped: bool) -> void:
	slot = n
	new_game()
	story.stripped = stripped


func load_meta_only() -> void:
	## Free Missions and the title use the profile only.
	load_profile()
	new_game()
	in_story = false


func _migrate_legacy_save() -> void:
	## Saves from before slots become Slot 1, and seed the profile.
	if not FileAccess.file_exists(_p(LEGACY_SAVE_PATH)) or FileAccess.file_exists(_p(PROFILE_PATH)):
		return
	var d = _read(_p(LEGACY_SAVE_PATH))
	if not (d is Dictionary):
		return
	var st: Dictionary = d.get("story", {})
	var pr := _default_profile()
	pr.unlocked = d.get("unlocked", ["terra_virex"])
	for p in d.get("seen", []):
		if not pr.unlocked.has(p):
			pr.unlocked.append(p)
	pr.arcade = d.get("arcade", {})
	pr.history = d.get("history", [])
	pr.games_completed = int(d.get("games_completed", 0))
	pr.upgrades = st.get("upgrades", pr.upgrades)
	pr.specials = st.get("specials", [])
	pr.weapons = st.get("weapons", ["basic"])
	pr.weapon = str(st.get("weapon", "basic"))
	_write(_p(PROFILE_PATH), pr)
	if not FileAccess.file_exists(slot_path(1)):
		d["saved_at"] = int(Time.get_unix_time_from_system())
		_write(slot_path(1), d)
	DirAccess.rename_absolute(ProjectSettings.globalize_path(_p(LEGACY_SAVE_PATH)), ProjectSettings.globalize_path(_p(LEGACY_SAVE_PATH + ".migrated")))


func buzz(ms: int) -> void:
	## A short vibration, only when playing by touch (and not switched off).
	if touch_active and bool(settings.vibration):
		Input.vibrate_handheld(ms)


# --------------------------------------------------------------- settings ---

## Options: volumes 0-10, text speed index into TEXT_SPEEDS, vibration, and
## how arrow minigames are played by touch (0 swipe, 1 buttons, 2 both), and
## fullscreen (see Fullscreen; -1 until first decided for this machine), plus
## the desktop display settings in Display.DEFAULTS, and changed key / button
## bindings (Controls; {} = the defaults), and the language (Lang; "" until
## first picked from the OS).
## Kept in their own file, shared by every slot.
const SETTINGS_PATH := "user://protektor_settings.json"
## The settings that belong to one machine, not the player: the window, VSync
## and so on. They have their own file, which Steam Cloud leaves alone
## (docs/steam/cloud_saves.md), so a Steam Deck never inherits a desktop's.
const MACHINE_PATH := "user://protektor_machine.json"
const TEXT_SPEEDS := [  # l10n
	["Slow", 28.0], ["Normal", 48.0], ["Fast", 96.0], ["Instant", 0.0]]
var settings := {"music": 8, "sfx": 8, "text": 1, "vibration": true, "touch_arrows": 0, "fullscreen": -1, "bindings": {}, "language": "", "share_progress": false}
const TOUCH_ARROWS := ["Swipe", "Buttons", "Both"]  # l10n


func load_settings() -> void:
	settings.merge(Display.DEFAULTS)
	settings.merge(Access.DEFAULTS)
	# the machine file second: settings files from before it was split off
	# still hold the window settings, and count until it exists
	for path in [SETTINGS_PATH, MACHINE_PATH]:
		var d = _read(_p(path))
		if d is Dictionary:
			for k in settings:
				if d.has(k):
					settings[k] = d[k]
	settings.music = clampi(int(settings.music), 0, 10)
	settings.sfx = clampi(int(settings.sfx), 0, 10)
	settings.text = clampi(int(settings.text), 0, TEXT_SPEEDS.size() - 1)
	settings.vibration = bool(settings.vibration)
	settings.touch_arrows = clampi(int(settings.touch_arrows), 0, TOUCH_ARROWS.size() - 1)
	settings.fullscreen = bool(settings.fullscreen) if settings.fullscreen is bool else Fullscreen.default_on()
	Display.clean_settings(settings)
	Access.clean_settings(settings)
	Lang.clean_settings(settings)
	Lang.apply()
	Sfx.apply_volumes(settings.music, settings.sfx)


func save_settings() -> void:
	Sfx.apply_volumes(settings.music, settings.sfx)
	var player := settings.duplicate()
	var machine := {}
	for k in ["fullscreen"] + Display.DEFAULTS.keys():
		machine[k] = player[k]
		player.erase(k)
	_write(_p(SETTINGS_PATH), player)
	_write(_p(MACHINE_PATH), machine)


func text_cps() -> float:
	## Typewriter speed in characters per second; 0 means show the page at once.
	return float(TEXT_SPEEDS[int(settings.text)][1])
