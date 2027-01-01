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
	# PK_PART=saves|ranks|deck runs one part; they don't depend on each other
	var part := OS.get_environment("PK_PART")
	if part in ["", "saves"]:
		_achievements()
		_saves()
		await _service()
		await _presence()
	if part in ["", "ranks"]:
		await _boards()
	if part in ["", "deck"]:
		await _deck()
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


func _achievements() -> void:
	## Runs on the autotest's own save folder, so testing can be off.
	var defs := Achievements.defs()
	var names := {}
	for a in defs:
		names[SteamService.achievement_name(a.id)] = false
	t.pcheck("steam: %d achievements, each with its own name, within Steam's 100" % defs.size(), names.size() == defs.size() and defs.size() <= 100)
	Game.testing = false
	Game.achieved = {"aim_10": 1}
	Game.achv_stats = {"best_shot_streak": 12, "flawless_count": 4}
	fake.achievements = names.duplicate()
	SteamService.start(fake)
	SteamService.sync_achievements()
	t.pcheck("steam: an achievement earned offline is sent at launch", fake.achievements.ACH_AIM_10 and fake.stored == 1)
	t.pcheck("steam: counters are sent", fake.stats.STAT_BEST_SHOT_STREAK == 12 and fake.stats.STAT_FLAWLESS_COUNT == 4)
	t.pcheck("steam: a grown counter shows progress to the next one", fake.popups.has(["ACH_AIM_25", 12, 25]) and fake.popups.has(["ACH_FLAWLESS_10", 4, 10]))
	SteamService.sync_achievements()
	t.pcheck("steam: nothing new, nothing sent", fake.stored == 1)
	Game.achv_stats.best_shot_streak = 5
	SteamService.sync_achievements()
	t.pcheck("steam: a counter never goes down", fake.stats.STAT_BEST_SHOT_STREAK == 12)
	OS.set_environment("PK_DEMO", "1")
	Game.achieved.aim_25 = 1
	SteamService.sync_achievements()
	t.pcheck("steam: the demo sends none", not fake.achievements.ACH_AIM_25)
	OS.set_environment("PK_DEMO", "")
	# everything done: every achievement comes, through the game's own checks
	Game.achieved = {}
	var st := {"flawless_l3": 1, "clean_endings": 1, "serial_eps": TvSerial.EPISODES.size(), "hg_drill_fast": 1, "bosses": {}, "console_played": {}}
	for a in defs:
		if a.has("stat") and not a.stat in ["endings_seen", "training_tiers", "bosses_defeated", "propaganda_found", "console_played", "console_scored", "upgrades_owned"]:
			st[a.stat] = maxi(int(st.get(a.stat, 0)), int(a.target))
	for p in Achievements.BOSSES:
		st.bosses[Achievements.BOSSES[p][0]] = 1
	for g in Achievements.CONSOLE_GAMES:
		st.console_played[g] = true
		ConsoleScreen.record_score(g, 100)
	Game.achv_stats = st
	Game.unlocked = Data.PLANETS.duplicate()
	for p in Data.PLANETS:
		Game.story.completed_levels[p] = 3
	Game.history = Achievements.ENDING_NAMES.keys().map(func(e): return {"ending": e})
	for m in Data.TRAINING_MODULES:
		Game.story.training[m] = 3
	Game.story.upgrades = {"cooldown": 3, "armor": 3, "missile": 3}
	Game.story.specials = ["missile", "ext_shield"]
	Game.story.weapons = ["basic", "wave", "beam", "auto"]
	for id in Propaganda.ORDER:
		Propaganda.find(id)
	Achievements.check()
	var missing := defs.filter(func(a): return not Game.has_achievement(a.id)).map(func(a): return a.id)
	t.pcheck("steam: every achievement can be earned %s" % [missing], missing.is_empty())
	t.pcheck("steam: and every one reaches Steam", fake.achievements.values().all(func(v): return v))
	t.pcheck("steam: no stat target is out of reach", SteamService.stat_targets().keys().all(func(s): return Achievements.stat(s) >= int(SteamService.stat_targets()[s][-1])))
	SteamService.stop()
	fake.stored = 0
	Game.new_game()
	Game.testing = true


func _saves() -> void:
	## Whole-file writes, the backup, and settings split by machine. On the
	## autotest's own save folder.
	Game.testing = false
	var path := Game.slot_path(2)
	var write := func(name: String) -> void:
		Game.slot = 2
		Game.in_story = true
		Game.player_name = name
		Game.save()
	var spoil := func(p: String, text: String) -> void:
		FileAccess.open(p, FileAccess.WRITE).store_string(text)
	write.call("One")
	write.call("Two")
	t.pcheck("save: the newest save loads, no temp file left", Game.slot_info(2).get("name") == "Two" and not FileAccess.file_exists(path + ".tmp"))
	spoil.call(path, '{"player_name": "Tw')
	t.pcheck("save: a cut-off file falls back to the one before", Game.slot_info(2).get("name") == "One" and Game.load_slot(2) and Game.player_name == "One")
	write.call("Three")
	spoil.call(path, "")
	t.pcheck("save: a damaged file never replaces the backup", Game.slot_info(2).get("name") == "One")
	DirAccess.remove_absolute(path)
	t.pcheck("save: a missing file falls back too", Game.slot_info(2).get("name") == "One")
	spoil.call(path, "[1, 2]")
	spoil.call(path + ".bak", "nonsense")
	t.pcheck("save: both damaged reads as an empty slot", Game.slot_info(2).is_empty() and not Game.load_slot(2))
	# another machine's settings arrive; this one's window stays
	Game.settings.music = 3
	Game.settings.fps_cap = 2
	Game.save_settings()
	var shared: Dictionary = Game._parse(Game._p(Game.SETTINGS_PATH))
	t.pcheck("save: window settings stay out of the synced file", shared.music == 3 and not shared.has("fps_cap") and not shared.has("fullscreen"))
	shared.music = 7
	shared.fps_cap = 4   # as an older version's file would have
	spoil.call(Game._p(Game.SETTINGS_PATH), JSON.stringify(shared))
	Game.load_settings()
	t.pcheck("save: synced settings apply, this machine's win", Game.settings.music == 7 and Game.settings.fps_cap == 2)
	for ext in ["", ".bak"]:
		DirAccess.remove_absolute(Game._p(Game.MACHINE_PATH) + ext)
	Game.load_settings()
	t.pcheck("save: an older settings file still sets the window", Game.settings.fps_cap == 4)
	Game.settings.fps_cap = 0
	Game.testing = true


func _presence() -> void:
	## Follows on from _service, whose mission is still up. Every state must
	## be a token with text for everything it mentions.
	var main: Node = t.main
	var words: Dictionary = load("res://tools/export_rich_presence.gd").tokens(0)
	var seen := {}
	var look := func(want: String) -> void:
		SteamService.update_presence()
		var line := str(words.get(str(fake.presence.get("steam_display", "")).trim_prefix("#"), "?"))
		for k in fake.presence:
			line = line.replace("%" + k + "%", fake.presence[k])
		for w in words:
			line = line.replace("{#" + w + "}", words[w])
		seen[line] = true
		t.pcheck("steam: friends see '%s'" % line, line == want)
	var m: Mission = main.mission_layer.get_child(0)
	look.call("Defending Terra Virex, level 1")
	var b := m.spawn_boss({"type": "spawn_boss", "boss_id": "aegis_relay", "degrees": 0, "intro": false})
	look.call("Fighting the Aegis Relay on Terra Virex")
	m.bosses.erase(b)
	m.training = true
	look.call("Running drills in the sim pod")
	m.queue_free()
	await t.get_tree().process_frame
	for c in [[TitleScreen.new(), "At the title screen"], [StarMap.new(), "Choosing a world on the star map"], [Training.new(), "Running drills in the sim pod"]]:
		main.cine_layer.add_child(c[0])
		if c[0] is StarMap:
			c[0].setup(false, false)
		look.call(c[1])
		c[0].queue_free()
		await t.get_tree().process_frame
	Game.chapter = "hub"
	Game.story.interval_count = 4
	look.call("Between missions at the Academy, interval 4")
	t.pcheck("steam: keys no longer needed are cleared", not fake.presence.has("planet") and not fake.presence.has("boss"))
	var con := ConsoleScreen.new()
	main.ui.add_child(con)
	look.call("Picking a Starbox game")
	con.playing = "duel"
	look.call("Playing DUEL STRIDERS on the Starbox")
	con.queue_free()
	for c in [[TvScreen.new(), "Watching television"], [Workshop.new(), "Refitting the Protektor"]]:
		main.ui.add_child(c[0])
		look.call(c[1])
		c[0].queue_free()
		await t.get_tree().process_frame
	Game.chapter = "done"
	look.call("Reaching an ending")
	Game.new_game()


func _boards() -> void:
	## Every mission has a board; a win sends the score and shows the ranking
	## beside the results, in a real mission's victory.
	var names := {}
	for p in Data.PLANETS:
		for l in 3:
			names[SteamService.board_name("%s_level_%02d" % [p, l + 1])] = true
	t.pcheck("steam: 21 boards, such as %s" % names.keys()[0], names.size() == 21 and names.has("LEVEL_TERRA_VIREX_01"))
	fake.persona = "Nova"
	SteamService.start(fake)
	var rivals := {2: 5200, 3: 4100, 4: 900, 5: 300, 6: 9000, 7: 8000, 8: 7000, 9: 6000, 10: 5900, 11: 5800}
	fake.boards = {"LEVEL_TERRA_VIREX_01": rivals.duplicate()}
	Game.testing = false
	Game.profile.best_scores = {"glacien_ix_level_01": 1000}
	var m: Mission = await _win(3000)
	await t.shot("steam_rank_friends")
	var rp: RankPanel = m.get_children().filter(func(c): return c is RankPanel)[0]
	t.pcheck("steam: the score is ranked among everyone (%d of %d)" % [rp.board.rank, rp.board.total], rp.board.rank == 9 and rp.board.total == 11)
	t.pcheck("steam: friends are listed, and only friends", rp.tab == 0 and rp.board.friends.size() == 5)
	t.pcheck("steam: the total adds up each mission's best", fake.boards.TOTAL_SCORE[1] == 4000)
	t.pcheck("steam: the loadout goes along %s" % fake.details.LEVEL_TERRA_VIREX_01, fake.details.LEVEL_TERRA_VIREX_01.size() == 6)
	rp.flip()
	await t.shot("steam_rank_world")
	t.pcheck("steam: a low rank still shows on the world list", RankPanel.visible_rows(rp.board.top)[-1].me)
	m.queue_free()
	await t.wait(0.2)
	m = await _win(2000)
	t.pcheck("steam: a worse run doesn't lower the best", fake.boards.LEVEL_TERRA_VIREX_01[1] == 3000 and Game.profile.best_scores.terra_virex_level_01 == 3000)
	m.queue_free()
	Game.settings.assist = true
	m = await _win(9999)
	t.pcheck("steam: an assisted run isn't ranked", fake.boards.LEVEL_TERRA_VIREX_01[1] == 3000 and not m.get_children().any(func(c): return c is RankPanel))
	Game.settings.assist = false
	m.queue_free()
	fake.silent = true
	m = await _win(3500)
	await t.wait(SteamService.ANSWER_SEC)
	await t.shot("steam_rank_silent")
	t.pcheck("steam: no answer leaves a note and the results work on", not SteamService._board_busy and m.get_children().any(func(c): return c is RankPanel))
	m.queue_free()
	fake.silent = false
	m = await _win(100)
	t.pcheck("steam: a best Steam missed goes up with the next win", fake.boards.LEVEL_TERRA_VIREX_01[1] == 3500)
	m.queue_free()
	Game.testing = true


func _win(score: int) -> Mission:
	t.main.start_mission("terra_virex_level_01", true, false)
	await t.wait(0.6)
	var m: Mission = t.main.mission_layer.get_child(t.main.mission_layer.get_child_count() - 1)
	while not m.running:
		await t.get_tree().process_frame
	m.score = score
	m._begin_victory()
	await t.wait(5.0)
	return m


func _deck() -> void:
	## As on a Steam Deck: 1280x800, its buttons, Steam's keyboard, sleep.
	OS.set_environment("PK_DECK", "1")
	SteamService.start(fake)
	t.pcheck("deck: starts in fullscreen", Fullscreen.default_on())
	Prompts._ready()
	t.pcheck("deck: Deck buttons before anything is pressed", Prompts.scheme == "pad" and Prompts.pad == "deck")
	t.pcheck("deck: its virtual Xbox pad still shows Deck buttons", Prompts._family("Microsoft X-Box 360 pad") == "deck" and Prompts.pad_glyph(JOY_BUTTON_RIGHT_SHOULDER) == Glyphs.char_for("pad_R1"))
	t.pcheck("deck: a DualSense plugged in is still a DualSense", Prompts._family("Sony DualSense") == "ps")
	t.pcheck("deck: the picture is a sharp 4x with bars of 40", Shell.scale_for(Vector2(1280, 800)) == 4.0)
	t.get_tree().root.size = Vector2i(1280, 800)
	await t.wait(0.5)
	var main: Node = t.main
	for typed in ["Zoë-4Star", null]:
		fake.typing = typed
		Game.player_name = Game.DEFAULT_NAME
		fake.persona = "Nova"
		main.name_entry()
		await t.wait(1.2)
		var ne: NameEntry = main.cine_layer.get_children().filter(func(c): return c is NameEntry)[0]
		if typed != null:
			t.pcheck("deck: Steam's keyboard types the name (%s), cursor on End" % ne.name_text, ne.name_text == "ZoStar" and ne.cy == ne.grid.size() - 1)
			await t.window_shot("deck_name")
		else:
			t.pcheck("deck: backing out leaves the letter grid", ne.name_text == "Nova" and ne.cy == 0)
			ne.cy = ne.grid.size() - 1
			ne.cx = 3
		await t.tap("accept", 0.8)
	main.start_mission("terra_virex_level_01", true, false)
	await t.wait(0.6)
	var m: Mission = main.mission_layer.get_child(main.mission_layer.get_child_count() - 1)
	while not m.running:
		await t.get_tree().process_frame
	await t.wait(3.0)
	await t.window_shot("deck_mission")
	OS.set_environment("PK_FOCUS", "1")
	Display._clock_gap -= 60.0   # as if a minute had passed asleep
	for i in 3:
		await t.get_tree().process_frame
	OS.set_environment("PK_FOCUS", "")
	await t.wait(0.5)
	t.pcheck("deck: waking up opens the pause menu", m.paused and not t.get_tree().paused)
	await t.window_shot("deck_pause")
	m.queue_free()
	OS.set_environment("PK_DECK", "")
