extends Node
## Steam, when there is any (autoload SteamService). Everything the game does
## with Steamworks goes through here, and every call is safe without it: on
## Android, the web, itch and site builds, in dev runs, or when the Steam
## client isn't running, `on` stays false and nothing happens.
##
## The Steamworks calls come from the GodotSteam GDExtension in
## addons/godotsteam (tools/get_godotsteam.sh fetches it; only Steam presets
## pack it). It is reached by name, never by type, so this script also
## compiles where the extension is missing.
##
## Only builds tagged "steam" (Build.store()) start it. To try it from a dev
## run, have the Steam client open and run: PK_STORE=steam godot
## Automated runs (PK_TEST) never talk to Steam; they can hand start() a
## stand-in instead (tools/fake_steam.gd).

signal overlay_changed(open: bool)

## Whether Steam is up and answering.
var on := false
## The Steamworks singleton (or a stand-in), null while off.
var api: Object
var overlay_open := false
var _presence := {}
var _presence_t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not Build.is_store("steam") or Build.dev_env("PK_TEST") != "":
		return
	if not Engine.has_singleton("Steam"):
		print("[steam] no GodotSteam in this build; running without Steam")
		return
	var steam := Engine.get_singleton("Steam")
	var id := app_id()
	if id <= 0:
		print("[steam] no app ID for the %s edition in data/store.json; running without Steam" % Build.edition())
		return
	# a release build started outside Steam hands over to the Steam client,
	# which starts it again with the overlay attached. Only if the client is
	# open: without one this would quit and leave nothing running
	if not OS.is_debug_build() and steam.isSteamRunning() and steam.restartAppIfNecessary(id):
		get_tree().quit()
		return
	start(steam)


func start(steam: Object) -> bool:
	var r: Dictionary = steam.steamInitEx(app_id(), false)
	# 0 is OK; anything else (no client, not signed in, ...) says why
	if int(r.get("status", -1)) != 0:
		print("[steam] not available: %s" % r.get("verbal", r))
		return false
	api = steam
	on = true
	print("[steam] app %d, %s edition" % [app_id(), Build.edition()])
	api.overlay_toggled.connect(_on_overlay)
	return true


func stop() -> void:
	if not on:
		return
	if api.overlay_toggled.is_connected(_on_overlay):
		api.overlay_toggled.disconnect(_on_overlay)
	api.steamShutdown()
	on = false
	api = null
	overlay_open = false
	_presence = {}


func _process(delta: float) -> void:
	if on:
		api.run_callbacks()
		_presence_t -= delta
		if _presence_t <= 0.0:
			_presence_t = 1.0
			update_presence()


func _exit_tree() -> void:
	stop()


static func app_id() -> int:
	## This edition's app ID: the demo and the playtest are apps of their own
	## on Steam.
	return int(Demo.links().get({"demo": "steam_demo_app_id", "playtest": "steam_playtest_app_id"}.get(Build.edition(), "steam_app_id"), 0))


func _on_overlay(active: bool, _by_user: bool = true, _app: int = 0) -> void:
	overlay_open = active
	Display.overlay_changed(active)
	overlay_changed.emit(active)


func suggested_name() -> String:
	## The player's Steam name, or "" if too little of it can be spelled.
	return spellable(api.getPersonaName()) if on else ""


func has_keyboard() -> bool:
	## Steam's own on-screen keyboard is the one to type on: on a Deck, or on
	## a TV in Big Picture.
	return on and (Build.on_deck() or api.isSteamInBigPictureMode())


func ask_text(prompt: String, preset: String, max_len: int) -> String:
	## Text from Steam's on-screen keyboard, or "" if the player backed out or
	## Steam wouldn't show it.
	if not has_keyboard() or not api.showGamepadTextInput(0, 0, prompt, max_len, preset):
		return ""
	var r := await _answer("gamepad_text_input_dismissed", INF)
	return str(r[1]) if r.size() == 3 and bool(r[0]) else ""


static func spellable(s: String) -> String:
	## Cut down to what the pilot registry can spell (NameEntry: A-Z and a-z,
	## up to 8), or "" if that leaves fewer than two letters.
	var out := ""
	for c in s:
		if (c >= "A" and c <= "Z") or (c >= "a" and c <= "z"):
			out += c
	out = out.left(NameEntry.MAXLEN)
	return out if out.length() >= 2 else ""


# ----------------------------------------------------------- achievements ---

## Steam names for the game's own achievements (Achievements.defs). The ids
## are in players' save files, so neither they nor these may ever change.
## tools/export_steam_achievements.gd writes the list to enter on the partner
## site. Full game only: the demo is a separate Steam app with no list.

static func achievement_name(id: String) -> String:
	return "ACH_" + id.to_upper()


static func stat_name(stat: String) -> String:
	return "STAT_" + stat.to_upper()


static func stat_targets() -> Dictionary:
	## Counters that lead to an achievement: stat -> its targets, rising. Each
	## is a Steam integer stat, so Steam can show how far along it is.
	var out := {}
	for a in Achievements.defs():
		if a.has("stat") and int(a.get("target", 1)) > 1:
			out[a.stat] = out.get(a.stat, []) + [int(a.target)]
	for s in out:
		out[s].sort()
	return out


func sync_achievements() -> void:
	## Sends Steam whatever it doesn't have yet: achievements earned here (also
	## ones from before, or from playing offline) and counters that have grown,
	## with a progress pop-up for a grown one that is still short of its next
	## achievement. Called at launch and whenever progress is saved.
	if not on or Build.is_demo():
		return
	var changed := false
	for id in Game.achieved:
		var got: Dictionary = api.getAchievement(achievement_name(id))
		if bool(got.get("ret", false)) and not bool(got.get("achieved", false)):
			api.setAchievement(achievement_name(id))
			changed = true
	var targets := stat_targets()
	for s in targets:
		var now := Achievements.stat(s)
		var had := int(api.getStatInt(stat_name(s)))
		if now <= had:
			continue   # some counters belong to one playthrough; never go back
		api.setStatInt(stat_name(s), now)
		changed = true
		for a in Achievements.defs():
			if a.get("stat", "") == s and now < int(a.target):
				api.indicateAchievementProgress(achievement_name(a.id), now, int(a.target))
				break
	if changed:
		api.storeStats()


# ---------------------------------------------------------- rich presence ---

func update_presence() -> void:
	## Tells friends what's going on (RichPresence), when it has changed.
	if not on:
		return
	var now := RichPresence.state()
	if now == _presence:
		return
	for k in _presence:
		if not now.has(k):
			api.setRichPresence(k, "")
	# the display line last, once everything it mentions is there
	for k in now:
		if k != "steam_display":
			api.setRichPresence(k, now[k])
	api.setRichPresence("steam_display", now.get("steam_display", ""))
	_presence = now


# ----------------------------------------------------------- leaderboards ---

## One board per mission (best score) and one for the sum of them all. Steam
## creates a board the first time it's asked for, so there is nothing to set
## up; docs/steam/leaderboards.md has the names and the score details.
const BOARD_TOTAL := "TOTAL_SCORE"
## GodotSteam's values for descending, a plain number, and whose entries.
const SORT_DESCENDING := 2
const SHOW_NUMERIC := 1
const ENTRIES_GLOBAL := 0
const ENTRIES_AROUND_USER := 1
const ENTRIES_FRIENDS := 2
const TOP_N := 10
## Seconds to wait for each of Steam's answers.
const ANSWER_SEC := 8.0

var _board_busy := false


static func board_name(level_id: String) -> String:
	return "LEVEL_" + level_id.to_upper().replace("_LEVEL_", "_")


func has_boards() -> bool:
	## The demo is its own Steam app, and its missions don't count.
	return on and not Build.is_demo()


static func loadout_details(lo: Dictionary) -> PackedInt32Array:
	## How a score was made (Mission.lo), kept with it on Steam: [format,
	## weapon, cooldown, armor, missile level, extended shield]. Weapons count
	## in Data.WEAPONS order.
	return PackedInt32Array([1, Data.WEAPONS.keys().find(lo.get("weapon", "basic")), int(lo.get("cooldown", 0)),
		int(lo.get("armor", 0)), int(lo.get("missile", 0)), int(lo.get("ext_shield", false))])


func submit_score(level_id: String, score: int, details: PackedInt32Array) -> Dictionary:
	## Sends a mission's score (Steam keeps the best) and the new total, then
	## returns the mission's board: {rank, total, friends, top}, each entry
	## {rank, name, score, me}. {} if Steam doesn't answer.
	if not has_boards():
		return {}
	# Steam's answers don't say which question they're for: one at a time
	while _board_busy:
		await get_tree().process_frame
	_board_busy = true
	var board := {}
	var h := await _find_board(board_name(level_id))
	# an earlier best that never got through (offline) goes up now
	var best := maxi(score, int(Game.profile.get("best_scores", {}).get(level_id, 0)))
	if h != 0 and await _upload(h, best, details):
		board = {"rank": 0, "total": int(api.getLeaderboardEntryCount(h))}
		board.friends = await _entries(h, ENTRIES_FRIENDS, 0, 0)
		board.top = await _entries(h, ENTRIES_GLOBAL, 1, TOP_N)
		for e in await _entries(h, ENTRIES_AROUND_USER, 0, 0):
			if e.me:
				board.rank = e.rank
		var t := await _find_board(BOARD_TOTAL)
		if t != 0:
			await _upload(t, Game.total_best_score(), PackedInt32Array())
	_board_busy = false
	return board


func _find_board(n: String) -> int:
	if not on:
		return 0
	api.findOrCreateLeaderboard.call_deferred(n, SORT_DESCENDING, SHOW_NUMERIC)
	var r := await _answer("leaderboard_find_result")
	return int(r[0]) if r.size() == 2 and int(r[1]) == 1 else 0


func _upload(h: int, score: int, details: PackedInt32Array) -> bool:
	if not on:
		return false
	api.uploadLeaderboardScore.call_deferred(score, true, details, h)
	var r := await _answer("leaderboard_score_uploaded")
	return not r.is_empty() and bool(r[0])


func _entries(h: int, whose: int, from: int, to: int) -> Array:
	if not on:
		return []
	api.downloadLeaderboardEntries.call_deferred(from, to, whose, h)
	var r := await _answer("leaderboard_scores_downloaded")
	var out := []
	if r.size() == 3 and on:
		var me: int = api.getSteamID()
		for e in r[2]:
			var id := int(e.get("steam_id", 0))
			out.append({"rank": int(e.get("global_rank", 0)), "score": int(e.get("score", 0)), "me": id == me,
				"name": str(api.getPersonaName() if id == me else api.getFriendPersonaName(id))})
	return out


func _answer(sig: String, secs: float = ANSWER_SEC) -> Array:
	## The arguments of the next `sig` from Steam, or [] after secs.
	var got := [null]
	var take := func(a = null, b = null, c = null) -> void:
		got[0] = [a, b] if sig == "leaderboard_find_result" else [a, b, c]
	var steam := api
	steam.connect(sig, take, CONNECT_ONE_SHOT)
	var until := Time.get_ticks_msec() + secs * 1000.0
	while got[0] == null and on and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	if got[0] != null:
		return got[0]
	if is_instance_valid(steam) and steam.is_connected(sig, take):
		steam.disconnect(sig, take)
	return []
