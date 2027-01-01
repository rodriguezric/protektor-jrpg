class_name Feedback
extends Control
## Tell us about a problem from inside the game: Feedback in both pause menus.
## Opening it copies a short report (version, computer, where you are, the end
## of the log) to the clipboard; confirm then opens the place to paste it:
## Steam's discussions, the itch.io page, or the site. Nothing is sent by the
## game, and the text on screen says what was copied.
##
## Progress (off unless the player turns it on here) adds one line to the log
## at each save and to the report: chapter, missions won, deployments, play
## conditions. No names, no account, nothing that says who it is.

const LOG_LINES := 30

var menu: Menu


static func url() -> String:
	var l := Demo.links()
	match Build.store():
		"steam":
			# a demo or playtest shares the game's own discussions
			return "https://steamcommunity.com/app/%d/discussions/" % int(l.get("steam_app_id", 0))
		"itch":
			return str(l.get("itch_url", ""))
	return str(l.get("site_url", "")) if str(l.get("site_url", "")) != "" else str(l.get("itch_url", ""))


static func place() -> String:  # l10n
	match Build.store():
		"steam":
			return "Open Steam discussions"
		"itch":
			return "Open the itch.io page"
	return "Open the game's page"


static func report() -> String:
	var out := "Protektor v%s (%s)\n" % [ProjectSettings.get_setting("application/config/version", "?"), Build.describe()]
	out += "%s %s, %s, %s%s\n" % [OS.get_name(), OS.get_version(), RenderingServer.get_video_adapter_name(), TranslationServer.get_locale(), ", Steam Deck" if Build.on_deck() else ""]
	out += "Where: %s\n" % where()
	if bool(Game.settings.share_progress):
		out += progress() + "\n"
	return out + "\nWhat happened:\n\n\n--- log ---\n" + log_tail()


static func where() -> String:
	var m := Game.main
	if m == null:
		return "?"
	for c in m.mission_layer.get_children():
		if c is Mission:
			return "mission %s" % c.level_id
	if m.world:
		return "%s, %s" % [Game.chapter, m.world.def.id]
	return "title"


static func progress() -> String:
	var won := 0
	for p in Game.story.completed_levels:
		won += int(Game.story.completed_levels[p])
	return "[progress] chapter=%s missions_won=%d sync=%d%% assist=%s input=%s" % [Game.chapter, won, Game.sync_percent(), "on" if Access.assist() else "off", Prompts.scheme]


static func note_progress() -> void:
	## At each save (Game.save): only if the player turned it on.
	if bool(Game.settings.share_progress):
		print(progress())


static func log_tail() -> String:
	var path := str(ProjectSettings.get_setting("debug/file_logging/log_path", "user://logs/godot.log"))
	if not FileAccess.file_exists(path):
		return "(no log on this device)"
	var lines := FileAccess.get_file_as_string(path).strip_edges().split("\n")
	return scrub("\n".join(lines.slice(maxi(0, lines.size() - LOG_LINES))))


static func scrub(s: String) -> String:
	## Folder paths carry the computer's user name, and a pilot is often named
	## after the player: neither belongs in a public post.
	var out := s.replace(OS.get_user_data_dir(), "user:/")
	for v in ["HOME", "USERPROFILE"]:
		var home := OS.get_environment(v)
		if home.length() > 3:
			out = out.replace(home, "~").replace(home.replace("\\", "/"), "~")
	var names := [OS.get_environment("USER"), OS.get_environment("USERNAME"), SteamService.api.getPersonaName() if SteamService.on else "", Game.player_name]
	for n in names:
		if str(n).length() > 2 and n != Game.DEFAULT_NAME:
			out = out.replace(n, "(name)")
	return out


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(Pal.INK, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var box := Art.make_box("sys_box")
	box.position = Vector2(50, 28)
	box.size = Vector2(220, 76)
	add_child(box)
	var head := Art.label("FEEDBACK", Pal.SYNC)
	head.position = Vector2(8, 6)
	box.add_child(head)
	var body := Lang.raw(Art.label("\n".join(Art.wrap(tr("Found a bug, or have an idea? Your version and the last lines of the game's log are copied. Paste them into your post."), 202)), Pal.TEXT))
	body.position = Vector2(8, 20)
	box.add_child(body)


func _entries() -> Array:
	return [place(), {"text": "Add my progress", "right": "On" if bool(Game.settings.share_progress) else "Off"}, "Back"]  # l10n


func run() -> void:
	## Until the player goes back. Confirm on the first row opens the page.
	DisplayServer.clipboard_set(report())
	menu = Menu.make(self, _entries(), Vector2(80, 110), Vector2(160, 37))
	while true:
		var r := await menu.ask()
		if r == 0:
			open_page()
		elif r == 1:
			Game.settings.share_progress = not bool(Game.settings.share_progress)
			Game.save_settings()
			menu.set_entries(_entries())
			DisplayServer.clipboard_set(report())
		else:
			break


static func open_page() -> void:
	var u := url()
	if Build.dev_env("PK_TEST") != "" and not SteamService.on:
		print("[feedback] would open ", u)   # automated runs never open a browser
	elif SteamService.on and SteamService.api.isOverlayEnabled():
		SteamService.api.activateGameOverlayToWebPage(u)
	else:
		OS.shell_open(u)
