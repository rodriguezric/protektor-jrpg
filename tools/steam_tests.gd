extends RefCounted
## PK_TEST=steam: SteamService against tools/fake_steam.gd. `t` is the
## autotest node (pcheck, wait, main).

var t: Node
var fake: Object


func _init(autotest: Node) -> void:
	t = autotest
	fake = load("res://tools/fake_steam.gd").new()


func run() -> void:
	Game.testing = true
	await _service()
	SteamService.stop()
	print("[steam] %s" % ("ALL PASS" if t.pad_fails.is_empty() else "FAILED: %s" % ", ".join(t.pad_fails)))
	fake.free()


func _service() -> void:
	t.pcheck("steam: off in an automated run", not SteamService.on and SteamService.api == null)
	t.pcheck("steam: no name suggested while off", SteamService.suggested_name() == "")
	fake.status = 1
	t.pcheck("steam: a missing client leaves it off", not SteamService.start(fake) and not SteamService.on)
	fake.status = 0
	t.pcheck("steam: starts with the full game's app ID", SteamService.start(fake) and fake.inited == 6057630)
	OS.set_environment("PK_DEMO", "1")
	t.pcheck("steam: the demo never borrows the full game's ID", SteamService.app_id() != 6057630)
	OS.set_environment("PK_DEMO", "")
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	t.pcheck("steam: callbacks run every frame", fake.callbacks > 0)
	t.pcheck("steam: a Steam name is cut to what the registry spells (%s)" % SteamService.suggested_name(), SteamService.suggested_name() == "xXNovaXx")
	fake.persona = "あ1"
	t.pcheck("steam: a name with no letters suggests nothing", SteamService.suggested_name() == "")
	fake.persona = "Nova"
	Game.player_name = Game.DEFAULT_NAME
	var ne := NameEntry.new()
	t.pcheck("steam: the registry opens on the Steam name", ne.name_text == "Nova")
	ne.free()
	Game.player_name = "Kit"
	ne = NameEntry.new()
	t.pcheck("steam: a name already chosen stays", ne.name_text == "Kit")
	ne.free()
	# the overlay pauses a mission and closes into its pause menu
	t.main.start_mission("terra_virex_level_01", true, false)
	await t.wait(0.5)
	var m: Mission = t.main.mission_layer.get_child(0)
	while not m.running:
		await t.get_tree().process_frame
	fake.overlay_toggled.emit(true, true, 6057630)
	var at := m.level_t
	for i in 10:
		await t.get_tree().process_frame
	t.pcheck("steam: the overlay freezes a mission", SteamService.overlay_open and t.get_tree().paused and m.level_t == at)
	Display.focus_changed(true)
	fake.overlay_toggled.emit(false, true, 6057630)
	for i in 3:
		await t.get_tree().process_frame
	t.pcheck("steam: closing it opens the pause menu", not t.get_tree().paused and m.paused and not SteamService.overlay_open)
