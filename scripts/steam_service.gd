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


func _process(_delta: float) -> void:
	if on:
		api.run_callbacks()


func _exit_tree() -> void:
	stop()


static func app_id() -> int:
	## This edition's app ID: the demo is an app of its own on Steam.
	return int(Demo.links().get("steam_demo_app_id" if Build.is_demo() else "steam_app_id", 0))


func _on_overlay(active: bool, _by_user: bool = true, _app: int = 0) -> void:
	overlay_open = active
	Display.overlay_changed(active)
	overlay_changed.emit(active)


func suggested_name() -> String:
	## The player's Steam name cut down to what the pilot registry can spell
	## (NameEntry: A-Z and a-z, up to 8), or "" if too little is left.
	if not on:
		return ""
	var out := ""
	for c in str(api.getPersonaName()):
		if (c >= "A" and c <= "Z") or (c >= "a" and c <= "z"):
			out += c
	out = out.left(NameEntry.MAXLEN)
	return out if out.length() >= 2 else ""
