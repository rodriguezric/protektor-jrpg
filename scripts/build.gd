class_name Build
## What this build is: edition (full game or demo) and storefront (Steam,
## itch.io or none). Every edition/store check in the game goes through here,
## never OS.has_feature() directly, so there is one place to change.
##
## The answers come from custom feature tags set on each export preset
## (custom_features in export_presets.cfg):
##   demo         the demo edition (absent = full game)
##   playtest     Steam Playtest: the full game under its own app ID
##   steam / itch the storefront (absent = the rodriguezric.com site builds)
## Preset matrix (the export scripts create / check these):
##   web, Android, Windows Desktop (site builds) ...... ""
##   Steam Windows, Steam Linux ....................... "steam"
##   Steam Windows Playtest, Steam Linux Playtest ..... "steam,playtest"
##   Steam Windows Demo, Steam Linux Demo ............. "steam,demo"
##   itch Windows, itch Linux, itch Web ............... "itch"
##   itch Windows Demo, itch Linux Demo, itch Web Demo  "itch,demo"
##
## Custom tags only exist in exported builds, so editor and autotest runs can
## pretend with PK_DEMO=1 and PK_STORE=steam|itch. Those are read only in debug
## builds; a release export ignores them.
##
## Saves: every edition and store must share one user:// folder so a demo save
## continues in the full game. Godot names that folder after
## application/config/name, so never override the name per tag (no
## "config/name.demo"); set the demo's window title in code instead. Leave
## use_custom_user_dir off too: turning it on moves desktop saves out of
## app_userdata/ and existing players would lose them.

const STORES := ["steam", "itch"]


static func is_demo() -> bool:
	return OS.has_feature("demo") or dev_env("PK_DEMO").to_lower() not in ["", "0"]


static func is_playtest() -> bool:
	return OS.has_feature("playtest") or dev_env("PK_PLAYTEST") == "1"


static func edition() -> String:
	## "demo", "playtest" or "full".
	return "demo" if is_demo() else ("playtest" if is_playtest() else "full")


static func store() -> String:
	## "steam", "itch", or "" for the site builds and dev runs.
	for s in STORES:
		if OS.has_feature(s):
			return s
	var o := dev_env("PK_STORE").to_lower()
	return o if o in STORES else ""


static func is_store(s: String) -> bool:
	return store() == s


static func on_deck() -> bool:
	## Running on a Steam Deck. Steam sets SteamDeck=1 for everything it starts
	## there, other stores' builds included. Dev runs can pretend: PK_DECK=1.
	return OS.get_environment("SteamDeck") == "1" or dev_env("PK_DECK") == "1"


static func describe() -> String:
	## For logs and crash reports, e.g. "demo/steam" or "full/site".
	return "%s/%s" % [edition(), store() if store() != "" else "site"]


# ------------------------------------------------------------- dev hooks ---
# Every developer switch (PK_* environment variables, ./run_mission's
# command-line flags) is read through these two, so a release export ignores
# them all. Debug exports and editor runs still honour them.

static func dev_env(name: String) -> String:
	## The PK_* variable's value in debug builds, "" in release builds.
	if not OS.is_debug_build():
		return ""
	return OS.get_environment(name).strip_edges()


static func dev_args() -> PackedStringArray:
	## Command-line user args (after --) in debug builds, none in release.
	return OS.get_cmdline_user_args() if OS.is_debug_build() else PackedStringArray()
