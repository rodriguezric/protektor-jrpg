extends Object
## A stand-in for the GodotSteam singleton, for autotests: the same method
## and signal names, remembering what it was asked. Hand it to
## SteamService.start().

signal overlay_toggled(active: bool, user_initiated: bool, app_id: int)

var persona := "xX_Nova-77_Xx"
var status := 0
var inited := 0
var callbacks := 0
## Achievements the partner site knows (name -> unlocked), and the stats.
var achievements := {}
var stats := {}
var stored := 0
var popups := []


func steamInitEx(app_id: int, _embed: bool) -> Dictionary:
	inited = app_id
	return {"status": status, "verbal": "ok" if status == 0 else "fake: no Steam client"}


func run_callbacks() -> void:
	callbacks += 1


func steamShutdown() -> void:
	inited = 0


func getPersonaName() -> String:
	return persona


func getAchievement(n: String) -> Dictionary:
	return {"ret": achievements.has(n), "achieved": bool(achievements.get(n, false))}


func setAchievement(n: String) -> bool:
	if not achievements.has(n):
		return false
	achievements[n] = true
	return true


func getStatInt(n: String) -> int:
	return int(stats.get(n, 0))


func setStatInt(n: String, v: int) -> bool:
	stats[n] = v
	return true


func indicateAchievementProgress(n: String, now: int, of: int) -> bool:
	popups.append([n, now, of])
	return true


func storeStats() -> bool:
	stored += 1
	return true


var presence := {}


func setRichPresence(k: String, v: String) -> bool:
	if v == "":
		presence.erase(k)
	else:
		presence[k] = v
	return true


signal leaderboard_find_result(handle: int, found: int)
signal leaderboard_score_uploaded(success: bool, handle: int, score: Dictionary)
signal leaderboard_scores_downloaded(message: String, handle: int, entries: Array)

const ME := 1
## Board name -> {steam id: score}; people by steam id, 1-5 are friends.
var boards := {}
var people := {2: "Mara", 3: "星の子", 4: "LongNameOfAFriendIndeed", 5: "☃☃", 6: "ZeroSync", 7: "Kestrel", 8: "oak", 9: "Halcyon9", 10: "Vex", 11: "Tam"}
var details := {}
## Set to leave every question unanswered.
var silent := false


func getSteamID() -> int:
	return ME


func getFriendPersonaName(id: int) -> String:
	return people.get(id, "[unknown]")


func findOrCreateLeaderboard(n: String, _sort: int, _show: int) -> void:
	if silent:
		return
	if not boards.has(n):
		boards[n] = {}
	leaderboard_find_result.emit(boards.keys().find(n) + 1, 1)


func getLeaderboardEntryCount(h: int) -> int:
	return boards.values()[h - 1].size()


func uploadLeaderboardScore(score: int, keep_best: bool, det: PackedInt32Array, h: int) -> void:
	var b: Dictionary = boards.values()[h - 1]
	b[ME] = maxi(score, int(b.get(ME, 0))) if keep_best else score
	details[boards.keys()[h - 1]] = det
	leaderboard_score_uploaded.emit(true, h, {"score": score})


func downloadLeaderboardEntries(from: int, to: int, whose: int, h: int) -> void:
	var b: Dictionary = boards.values()[h - 1]
	var ids := b.keys()
	ids.sort_custom(func(x, y): return b[x] > b[y])
	var out := []
	for i in ids.size():
		var mine: int = ids.find(ME)
		if (whose == 0 and i + 1 >= from and i + 1 <= to) or (whose == 1 and i >= mine + from and i <= mine + to) or (whose == 2 and ids[i] <= 5):
			out.append({"steam_id": ids[i], "global_rank": i + 1, "score": b[ids[i]]})
	leaderboard_scores_downloaded.emit("", h, out)


signal gamepad_text_input_dismissed(submitted: bool, text: String, app_id: int)

var big_picture := false
## What the player types on Steam's keyboard; null backs out of it.
var typing = "Zoë-4Star"


func isSteamInBigPictureMode() -> bool:
	return big_picture


func showGamepadTextInput(_mode: int, _lines: int, _about: String, _max: int, _preset: String) -> bool:
	(func(): gamepad_text_input_dismissed.emit(typing != null, str(typing) if typing != null else "", 0)).call_deferred()
	return true


var pages: Array = []


func isOverlayEnabled() -> bool:
	return true


func activateGameOverlayToWebPage(url: String, _mode: int = 0) -> void:
	pages.append(url)
