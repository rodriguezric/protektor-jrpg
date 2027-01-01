extends SceneTree
## Writes what the Steamworks partner site needs for the achievements into
## tools/steam_assets/achievements/:
##   ACH_<ID>.png, ACH_<ID>_locked.png   256x256 unlocked and locked icons
##   achievements.csv   API name, progress stat, display name, description, icons
##   stats.csv          API name, type, increment only, max, display name
## Names and descriptions are in English and Simplified Chinese.
## godot --headless --path . -s tools/export_steam_achievements.gd
## docs/steam/achievements.md says where each column goes.

const OUT := "res://tools/steam_assets/achievements/"
## What each counter is called on a Steam profile.
const STAT_LABELS := {"best_shot_streak": "Best shot streak", "best_block_chain": "Best block chain", "flawless_count": "Flawless missions",
	"bosses_defeated": "Bosses defeated", "endings_seen": "Endings seen", "propaganda_found": "Propaganda filed", "training_tiers": "Training tiers cleared",
	"upgrades_owned": "Upgrades owned", "console_played": "Starbox games played", "console_scored": "Starbox games scored", "serial_eps": "TV episodes watched",
	"hg_pingpong_best": "Best ping-pong rally", "hg_cards_best": "Best high-low streak", "cg_protektor_score": "PROTEKTOR best score",
	"cg_protektor_survive": "PROTEKTOR longest run (seconds)", "cg_protektor_chain": "PROTEKTOR best block chain", "cg_duel_wins": "DUEL STRIDERS best run",
	"cg_sword_wave": "SWORD STORY best wave", "cg_sword_combo": "SWORD STORY best combo"}


func _init() -> void:
	# the autoloads (Game, Art) are only up a frame later
	_run.call_deferred()


func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(OUT)
	FileAccess.open("res://tools/steam_assets/.gdignore", FileAccess.WRITE).store_string("")
	for f in DirAccess.get_files_at(OUT):
		DirAccess.remove_absolute(OUT + f)
	var en := _defs("en")
	var zh := _defs("zh_CN")
	var csv := FileAccess.open(OUT + "achievements.csv", FileAccess.WRITE)
	csv.store_csv_line(["api_name", "progress_stat", "progress_max", "name_english", "description_english", "name_schinese", "description_schinese", "icon", "icon_locked"])
	# found by path, here and for the emblems: autoload names don't exist yet when a -s script compiles
	var steam: Script = load("res://scripts/steam_service.gd")
	for i in en.size():
		var a: Dictionary = en[i]
		var api: String = steam.achievement_name(a.id)
		for unlocked in [true, false]:
			_plate(a, unlocked).save_png(OUT + api + ("" if unlocked else "_locked") + ".png")
		var counts: bool = a.has("stat") and int(a.target) > 1
		csv.store_csv_line([api, steam.stat_name(a.stat) if counts else "", str(a.target) if counts else "", a.name, a.desc, zh[i].name, zh[i].desc, api + ".png", api + "_locked.png"])
	var sc := FileAccess.open(OUT + "stats.csv", FileAccess.WRITE)
	sc.store_csv_line(["api_name", "type", "increment_only", "max_value", "display_name"])
	var targets: Dictionary = steam.stat_targets()
	for s in targets:
		sc.store_csv_line([steam.stat_name(s), "INT", "yes", "", STAT_LABELS.get(s, str(s).capitalize())])
	print("wrote %d achievements (%d icons) and %d stats to %s" % [en.size(), en.size() * 2, targets.size(), OUT])
	quit()


func _defs(loc: String) -> Array:
	TranslationServer.set_locale(loc)
	if Engine.has_meta("pk_achievement_defs"):
		Engine.remove_meta("pk_achievement_defs")
	return load("res://scripts/achievements.gd").defs().duplicate(true)


func _plate(a: Dictionary, unlocked: bool) -> Image:
	## The 24x24 emblem on a 32x32 plate, scaled by 8 so its pixels stay square.
	var b := PixBuf.new(32, 32)
	b.rect(0, 0, 32, 32, Pal.INK)
	b.rect(1, 1, 30, 30, Pal.STEEL if unlocked else Pal.INK2)
	b.rect(2, 2, 28, 28, Pal.NAVY if unlocked else Pal.INK)
	for i in 28:
		for k in 28:
			if unlocked and (i + k) % 2 == 0 and k < 10:
				b.pset(2 + i, 2 + k, Pal.NAVY.lerp(Pal.SYNC, 0.16))
	b.blit(load("res://scripts/art_achieve.gd").icon(a, unlocked), 4, 4)
	var img := b.img
	img.resize(256, 256, Image.INTERPOLATE_NEAREST)
	img.convert(Image.FORMAT_RGB8)
	return img
