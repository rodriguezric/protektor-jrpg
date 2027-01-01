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
