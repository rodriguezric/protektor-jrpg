extends SceneTree
## Writes docs/steam/rich_presence.vdf, the localization file for
## Steamworks (Community > Rich Presence Localization), from RichPresence.TOKENS plus every
## planet, boss and Starbox game.
## godot --headless --path . -s tools/export_rich_presence.gd


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame   # the autoloads the scripts below use exist now
	var out := "\"lang\"\n{\n"
	for lang in [["english", "en", 0], ["schinese", "zh_CN", 1]]:
		TranslationServer.set_locale(lang[1])
		out += "\t\"%s\"\n\t{\n\t\t\"tokens\"\n\t\t{\n" % lang[0]
		var t := tokens(lang[2])
		for k in t:
			out += "\t\t\t\"#%s\"\t\"%s\"\n" % [k, t[k]]
		out += "\t\t}\n\t}\n"
	out += "}\n"
	DirAccess.make_dir_recursive_absolute("res://docs/steam")
	FileAccess.open("res://docs/steam/rich_presence.vdf", FileAccess.WRITE).store_string(out)
	print("wrote docs/steam/rich_presence.vdf")
	quit()


static func tokens(i: int) -> Dictionary:
	var d := {}
	var rp: Dictionary = load("res://scripts/rich_presence.gd").TOKENS
	for k in rp:
		d[k] = rp[k][i]
	var data = load("res://scripts/data.gd")
	for p in data.PLANET_INFO:
		d["Planet_" + p] = TranslationServer.translate(data.PLANET_INFO[p].name)
	var bosses: Dictionary = load("res://scripts/boss.gd").defs()
	for b in bosses:
		if b.begins_with("test_"):
			continue
		var raw := str(bosses[b].name)
		var nm := str(TranslationServer.translate(raw))
		d["Boss_" + b] = nm if nm != raw else "the " + raw.capitalize().trim_prefix("The ")
	for g in load("res://scripts/console_screen.gd").GAMES:
		d["Game_" + g.id] = str(TranslationServer.translate(g.name))
	return d
