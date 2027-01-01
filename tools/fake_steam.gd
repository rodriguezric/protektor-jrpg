extends Object
## A stand-in for the GodotSteam singleton, for autotests: the same method
## and signal names, remembering what it was asked. Hand it to
## SteamService.start().

signal overlay_toggled(active: bool, user_initiated: bool, app_id: int)

var persona := "xX_Nova-77_Xx"
var status := 0
var inited := 0
var callbacks := 0


func steamInitEx(app_id: int, _embed: bool) -> Dictionary:
	inited = app_id
	return {"status": status, "verbal": "ok" if status == 0 else "fake: no Steam client"}


func run_callbacks() -> void:
	callbacks += 1


func steamShutdown() -> void:
	inited = 0


func getPersonaName() -> String:
	return persona
