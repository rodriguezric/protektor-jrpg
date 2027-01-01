extends Node
## Debug autopilot (PK_TEST=<scenario>, PK_OUT=<dir>): drives the game and saves
## screenshots. A tiny bot plays missions: shield toward rocks and shots, gun
## toward everything else.

var out := ""
var main: Node
var auto_talk := true
var bot := false
var shots_taken := 0
## Trailer captions off (itchshot: clean store screenshots).
var quiet := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	out = OS.get_environment("PK_OUT")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 60
	main = Game.main
	_run.call_deferred(OS.get_environment("PK_TEST"))


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("shot ", name, " fps=", Engine.get_frames_per_second())


func wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _send(action: String, pressed: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = pressed
	Input.parse_input_event(e)


func tap(action: String, t: float = 0.2) -> void:
	_send(action, true)
	await get_tree().process_frame
	await get_tree().process_frame
	_send(action, false)
	await wait(t)


func hold(action: String, t: float) -> void:
	_send(action, true)
	await wait(t)
	_send(action, false)



# ------------------------------------------------------------ gamepad only ---
# full_controller_navigation: synthetic joypad events, nothing else.

func ptap(btn: JoyButton, t: float = 0.25) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = btn
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame
	var r := e.duplicate()
	r.pressed = false
	Input.parse_input_event(r)
	await wait(t)


func phold(btn: JoyButton, secs: float) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = btn
	e.pressed = true
	Input.parse_input_event(e)
	await wait(secs)
	var r := e.duplicate()
	r.pressed = false
	Input.parse_input_event(r)
	await wait(0.1)


func pstick(x: float, y: float, secs: float) -> void:
	for a in [[JOY_AXIS_LEFT_X, x], [JOY_AXIS_LEFT_Y, y]]:
		var m := InputEventJoypadMotion.new()
		m.axis = a[0]
		m.axis_value = a[1]
		Input.parse_input_event(m)
	await wait(secs)
	for a in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var m := InputEventJoypadMotion.new()
		m.axis = a
		m.axis_value = 0.0
		Input.parse_input_event(m)
	await wait(0.1)


var pad_fails: Array = []


func pcheck(what: String, ok: bool) -> void:
	print("[padplay] %s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		pad_fails.append(what)


func _padplay() -> void:
	auto_talk = false
	Game.testing = true
	Game.player_name = "Ari"
	Game.chapter = "hub"
	Game.story.credits = 400
	for p in ["terra_virex", "glacien_ix"]:
		Game._unlock(p)
	Game.mark_completed("terra_virex", 1)
	main.fade_rect.color.a = 0.0
	var run := func(f: Callable, box: Dictionary) -> void:
		box.result = await f.call()
		box.done = true
	# --- field: walk with the stick, Start opens the menu, read Controls ---
	main.load_map(Maps.commons(), Vector2i(6, 12), 1)
	await wait(1.0)
	main.world.busy = false
	var x0: float = main.world.player.position.x
	await pstick(1.0, 0.0, 0.6)
	pcheck("field: left stick walks", main.world.player.position.x > x0 + 4)
	await ptap(JOY_BUTTON_START, 0.6)
	var ps: Array = main.ui.get_children().filter(func(c): return c is PilotStatus)
	pcheck("field: Start opens the field menu", not ps.is_empty())
	if not ps.is_empty():
		for i in 4:
			await ptap(JOY_BUTTON_DPAD_DOWN, 0.15)
		await ptap(JOY_BUTTON_A, 0.8)
		await shot("pad_controls_page")
		pcheck("field: Controls page opens", main.dialog.visible)
		for i in 12:
			if not main.dialog.visible:
				break
			await ptap(JOY_BUTTON_A, 0.6)
		await ptap(JOY_BUTTON_B, 0.6)
		pcheck("field: B closes the menu", main.ui.get_children().filter(func(c): return c is PilotStatus).is_empty())
	# the screens below run over the field: keep stray B presses from
	# opening its menu underneath them
	main.world.busy = true
	# --- a dialog choice ---
	var ask := {"done": false}
	run.call(func(): return await main.dialog.ask("Pad test?", ["First", "Second"], "", {"sys": true}), ask)
	await wait(2.0)
	await ptap(JOY_BUTTON_DPAD_DOWN, 0.2)
	await ptap(JOY_BUTTON_A, 0.6)
	pcheck("dialog: d-pad + A picks the second choice (got %s)" % ask.get("result", "none"), ask.get("done", false) and ask.get("result", -1) == 1)
	# --- options from the field menu path: repeat on a held d-pad ---
	var o := OptionsScreen.new()
	main.ui.add_child(o)
	var od := {"done": false}
	run.call(o.run, od)
	await wait(0.5)
	var vol := int(Game.settings.music)
	await phold(JOY_BUTTON_DPAD_LEFT, 0.9)
	pcheck("options: holding the d-pad repeats (music %d -> %d)" % [vol, int(Game.settings.music)], int(Game.settings.music) <= vol - 3)
	await phold(JOY_BUTTON_DPAD_RIGHT, 0.9)
	await phold(JOY_BUTTON_DPAD_DOWN, 1.2)
	pcheck("options: held d-pad walks to the end and stops (row %d of %d)" % [o.menu.index, o.rows.size()], o.menu.index == o.rows.size() - 1)
	await shot("pad_options")
	await ptap(JOY_BUTTON_B, 0.5)
	pcheck("options: B closes", od.done)
	o.queue_free()
	# --- starmap ---
	var sd := {"done": false}
	run.call(main.starmap.bind(true), sd)
	await wait(2.0)
	var sm: Array = main.cine_layer.get_children().filter(func(c): return c is StarMap)
	if sm.is_empty():
		sm = main.ui.get_children().filter(func(c): return c is StarMap)
	var sel0: int = sm[0].sel if not sm.is_empty() else -1
	await ptap(JOY_BUTTON_DPAD_RIGHT, 0.4)
	pcheck("starmap: d-pad moves the cursor", not sm.is_empty() and sm[0].sel != sel0)
	await shot("pad_starmap")
	await ptap(JOY_BUTTON_B, 0.5)
	await ptap(JOY_BUTTON_B, 1.0)
	pcheck("starmap: B leaves", sd.done)
	# --- training ---
	var td := {"done": false}
	run.call(main.training, td)
	await wait(1.5)
	await ptap(JOY_BUTTON_DPAD_RIGHT, 0.3)
	await ptap(JOY_BUTTON_A, 0.5)
	await shot("pad_training")
	await ptap(JOY_BUTTON_B, 0.4)
	await ptap(JOY_BUTTON_B, 1.2)
	pcheck("training: A opens tiers, B backs out", td.done)
	# --- workshop ---
	var wd := {"done": false}
	run.call(main.workshop, wd)
	await wait(1.2)
	await phold(JOY_BUTTON_DPAD_DOWN, 0.7)
	await shot("pad_workshop")
	await ptap(JOY_BUTTON_B, 1.2)
	pcheck("workshop: B leaves", wd.done)
	# --- achievements ---
	var scr := AchievementsScreen.new()
	main.cine_layer.add_child(scr)
	var ad := {"done": false}
	run.call(scr.run, ad)
	await wait(1.0)
	var tab0: int = scr.tab
	await ptap(JOY_BUTTON_DPAD_UP, 0.3)       # up from the grid to the tabs
	await ptap(JOY_BUTTON_DPAD_RIGHT, 0.3)
	await phold(JOY_BUTTON_DPAD_DOWN, 0.6)
	pcheck("achievements: d-pad changes tab", scr.tab != tab0)
	await ptap(JOY_BUTTON_B, 0.8)
	pcheck("achievements: B leaves", ad.done)
	if is_instance_valid(scr):
		scr.queue_free()
	# --- a deployment: stick aims, A fires, Start pauses, A resumes ---
	main.world.busy = true
	var md := {"done": false}
	run.call(main.start_mission.bind("terra_virex_level_01", false, false), md)
	var ms: Array = []
	for i in 40:
		await wait(0.25)
		ms = main.mission_layer.get_children().filter(func(c): return c is Mission)
		if not ms.is_empty() and ms[0].running:
			break
	var m: Mission = ms[0]
	var f0: Vector2 = m.facing
	await pstick(-1.0, 0.0, 0.8)
	pcheck("mission: left stick turns the Protektor", m.facing.distance_to(f0) > 0.3)
	await phold(JOY_BUTTON_A, 1.0)
	await ptap(JOY_BUTTON_START, 0.5)
	pcheck("mission: Start pauses", m.paused)
	await shot("pad_mission_pause")
	await ptap(JOY_BUTTON_A, 0.5)
	pcheck("mission: A resumes", not m.paused)
	await ptap(JOY_BUTTON_START, 0.5)
	await ptap(JOY_BUTTON_DPAD_DOWN, 0.2)
	await ptap(JOY_BUTTON_A, 2.5)     # Retreat
	for i in 20:
		if md.done:
			break
		await ptap(JOY_BUTTON_A, 0.6)
	pcheck("mission: retreat and the result screen work by pad", md.done)
	# --- the Starbox console ---
	var cd := {"done": false}
	run.call(main.console, cd)
	await wait(4.0)
	await ptap(JOY_BUTTON_A, 3.0)
	await shot("pad_console_game")
	await ptap(JOY_BUTTON_START, 0.6)
	await shot("pad_console_pause")
	await ptap(JOY_BUTTON_B, 1.5)
	for i in 6:
		if cd.done:
			break
		await ptap(JOY_BUTTON_B, 1.0)
	pcheck("console: play, Start pauses, B quits and powers off", cd.done)
	# --- hub game: High-Low by d-pad, B quits ---
	var hd := {"done": false}
	run.call(main.hub_game.bind("cards"), hd)
	await wait(2.5)
	for i in 4:
		await ptap(JOY_BUTTON_DPAD_UP if i % 2 == 0 else JOY_BUTTON_DPAD_DOWN, 0.8)
	await shot("pad_hubgame")
	for i in 6:
		if hd.done:
			break
		await ptap(JOY_BUTTON_B, 1.0)
	pcheck("hub game: plays and quits by pad", hd.done)
	# --- TV ---
	var tvd := {"done": false}
	run.call(main.tv.bind(1), tvd)
	await wait(2.0)
	await ptap(JOY_BUTTON_DPAD_UP, 1.0)
	for i in 4:
		if tvd.done:
			break
		await ptap(JOY_BUTTON_B, 1.0)
	pcheck("tv: channel and B leave", tvd.done)
	# --- escape run: the stick steers ---
	var e := Escape.new()
	main.cine_layer.add_child(e)
	e.run()
	await wait(2.5)
	var p0: Vector2 = e.pos
	await pstick(0.0, -1.0, 0.8)
	pcheck("escape: left stick steers", e.pos.distance_to(p0) > 4)
	e.queue_free()
	# --- title, new game, slot and name entry by pad ---
	main.world.queue_free()
	main.world = null
	Game.testing = false
	var title_d := {"done": false}
	run.call(main.title, title_d)
	await wait(7.0)
	await ptap(JOY_BUTTON_A, 1.5)      # New Game
	await ptap(JOY_BUTTON_A, 1.5)      # slot 1
	for i in 3:
		if main.cine_layer.get_children().any(func(c): return c is NameEntry):
			break
		await ptap(JOY_BUTTON_A, 1.2)  # any keep-upgrades question
	pcheck("title: New Game and a slot by pad", main.cine_layer.get_children().any(func(c): return c is NameEntry))
	await ptap(JOY_BUTTON_B, 0.2)
	await ptap(JOY_BUTTON_B, 0.2)
	await ptap(JOY_BUTTON_A, 0.2)
	await ptap(JOY_BUTTON_DPAD_RIGHT, 0.15)
	await ptap(JOY_BUTTON_A, 0.2)
	await shot("pad_name_entry")
	await ptap(JOY_BUTTON_START, 0.3)     # jump to End
	await ptap(JOY_BUTTON_A, 2.0)
	pcheck("name entry: typed and finished by pad (name '%s')" % Game.player_name, Game.player_name.length() >= 1 and not main.cine_layer.get_children().any(func(c): return c is NameEntry))
	for i in 6:
		await ptap(JOY_BUTTON_A, 0.8)
	await shot("pad_prologue")
	print("[padplay] done: %d failed %s" % [pad_fails.size(), pad_fails])
	get_tree().quit()



func ktap(code: Key, t: float = 0.25) -> void:
	## A real-looking key press (physical code), for rebinding tests.
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame
	var r := e.duplicate()
	r.pressed = false
	Input.parse_input_event(r)
	await wait(t)


func _first_key(action: String) -> int:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			return e.physical_keycode
	return -1


func _first_pad(action: String) -> int:
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadButton:
			return e.button_index
	return -1


func _rebind_test() -> void:
	auto_talk = false
	Game.testing = true
	if OS.get_environment("PK_REBIND_PHASE") == "check":
		await wait(0.5)
		pcheck("relaunch: Confirm still on K (%s)" % OS.get_keycode_string(_first_key("accept")), _first_key("accept") == KEY_K)
		pcheck("relaunch: Run still on pad Y", _first_pad("run") == JOY_BUTTON_Y)
		Controls.reset()
		pcheck("reset: Confirm back on Z", _first_key("accept") == KEY_Z and _first_key("cancel") == KEY_X and _first_pad("run") == JOY_BUTTON_X)
		print("[padplay] done: %d failed %s" % [pad_fails.size(), pad_fails])
		get_tree().quit()
		return
	main.fade_rect.color.a = 0.0
	main.load_map(Maps.commons(), Vector2i(6, 12), 1)
	main.world.busy = true
	var o := OptionsScreen.new()
	main.ui.add_child(o)
	var od := {"done": false}
	var runner := func() -> void:
		await o.run()
		od.done = true
	runner.call()
	await wait(0.4)
	# Options > Controls... by pad
	o.menu.index = o.rows.find("controls")
	o.menu._place_cursor()
	await ptap(JOY_BUTTON_A, 0.6)
	var c: Array = o.get_children().filter(func(x): return x is OptionsScreen)
	pcheck("Controls page opens", not c.is_empty() and c[0].page == "controls")
	var cp: OptionsScreen = c[0]
	await shot("rebind_page")
	# Confirm -> K (row 0)
	await ptap(JOY_BUTTON_A, 0.4)
	pcheck("waiting for a key", cp.capturing == "accept")
	await shot("rebind_waiting")
	await ktap(KEY_K, 0.6)
	pcheck("Confirm rebound to K", _first_key("accept") == KEY_K and cp.capturing == "")
	pcheck("prompts show K", Prompts.text("{accept}") == Prompts.key_glyph(_key(KEY_K)))
	# Back/menu -> K: swaps, Confirm gets X
	cp.menu.index = 1
	cp.menu._place_cursor()
	await ptap(JOY_BUTTON_A, 0.4)
	await ktap(KEY_K, 0.6)
	pcheck("Back -> K swaps: Back=K, Confirm=X (%s / %s)" % [OS.get_keycode_string(_first_key("cancel")), OS.get_keycode_string(_first_key("accept"))],
		_first_key("cancel") == KEY_K and _first_key("accept") == KEY_X)
	pcheck("no key on two first slots", _first_key("accept") != _first_key("cancel"))
	# back to the wanted layout: Confirm K, Back X
	cp.menu.index = 0
	cp.menu._place_cursor()
	await ptap(JOY_BUTTON_A, 0.4)
	await ktap(KEY_K, 0.6)
	pcheck("Confirm K, Back X again", _first_key("accept") == KEY_K and _first_key("cancel") == KEY_X)
	# Run -> pad Y
	cp.menu.index = 2
	cp.menu._place_cursor()
	await ptap(JOY_BUTTON_A, 0.4)
	await ptap(JOY_BUTTON_Y, 0.6)
	pcheck("Run rebound to pad Y", _first_pad("run") == JOY_BUTTON_Y)
	# waiting out the timer changes nothing
	cp.menu.index = 3
	cp.menu._place_cursor()
	var p0 := _first_key("pause")
	await ptap(JOY_BUTTON_A, 0.4)
	await wait(OptionsScreen.CAPTURE_SECS + 0.6)
	pcheck("timeout leaves Pause alone", cp.capturing == "" and _first_key("pause") == p0)
	await shot("rebind_done")
	# the new key works: K confirms this menu's Back row
	cp.menu.index = cp.rows.find("back")
	cp.menu._place_cursor()
	await ktap(KEY_K, 0.6)
	pcheck("K confirms in menus (Controls page closed)", not is_instance_valid(cp) or not cp.is_inside_tree() or cp.menu.active == false)
	await ktap(KEY_X, 0.6)
	pcheck("X still backs out of Options", od.done)
	o.queue_free()
	# and fires in a deployment
	main.start_mission("terra_virex_level_01", false, false)
	var ms: Array = []
	for i in 40:
		await wait(0.25)
		ms = main.mission_layer.get_children().filter(func(x): return x is Mission)
		if not ms.is_empty() and ms[0].running:
			break
	var e := InputEventKey.new()
	e.physical_keycode = KEY_K
	e.keycode = KEY_K
	e.pressed = true
	Input.parse_input_event(e)
	await wait(0.3)
	pcheck("K held = firing in a mission", Input.is_action_pressed("accept"))
	await shot("rebind_mission")
	var r := e.duplicate()
	r.pressed = false
	Input.parse_input_event(r)
	print("[padplay] saved bindings: ", JSON.stringify(Game.settings.bindings).substr(0, 120))
	print("[padplay] done: %d failed %s" % [pad_fails.size(), pad_fails])
	get_tree().quit()


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e



func _access_test() -> void:
	auto_talk = false
	if OS.get_environment("PK_ACCESS_PHASE") == "check":
		await wait(0.5)
		pcheck("relaunch keeps the settings", int(Game.settings.shake) == 1 and int(Game.settings.flashes) == 1 and Game.settings.run_toggle and Game.settings.auto_advance and Game.settings.colour_assist and Game.settings.assist)
		print("[padplay] done: %d failed %s" % [pad_fails.size(), pad_fails])
		get_tree().quit()
		return
	main.fade_rect.color.a = 0.0
	Game.player_name = "Ari"
	main.load_map(Maps.commons(), Vector2i(6, 12), 1)
	main.world.busy = true
	# Options > Accessibility by pad
	var o := OptionsScreen.new()
	main.ui.add_child(o)
	var od := {"done": false}
	var runner := func() -> void:
		await o.run()
		od.done = true
	runner.call()
	await wait(0.4)
	o.menu.index = o.rows.find("access")
	o.menu._place_cursor()
	await ptap(JOY_BUTTON_A, 0.6)
	var ap: OptionsScreen = o.get_children().filter(func(x): return x is OptionsScreen)[0]
	pcheck("Accessibility page opens", ap.page == "access")
	await shot("access_page")
	# shake: Full -> Low by d-pad left
	await ptap(JOY_BUTTON_DPAD_LEFT, 0.4)
	pcheck("shake Low", int(Game.settings.shake) == 1)
	main.shake_t = 0.0
	main.shake(5.0, 0.3)
	pcheck("Low shake is 40%% (%.1f)" % main.shake_amt, absf(main.shake_amt - 2.0) < 0.01)
	await ptap(JOY_BUTTON_DPAD_LEFT, 0.4)
	main.shake_t = 0.0
	main.shake_amt = 0.0
	main.shake(5.0, 0.3)
	pcheck("Off: no shake", main.shake_amt == 0.0)
	await ptap(JOY_BUTTON_DPAD_RIGHT, 0.3)   # back to Low
	# flashes Reduced
	await ptap(JOY_BUTTON_DPAD_DOWN, 0.2)
	await ptap(JOY_BUTTON_DPAD_RIGHT, 0.3)
	main.flash(Pal.WHITE, 0.5, 0.9)
	pcheck("reduced flash at about a third (%.2f)" % main.fade_rect.color.a, main.fade_rect.color.a < 0.4)
	pcheck("no HUD glitching", not Access.glitches())
	# toggle run, auto-advance, colour assist, assist: A on each
	for id in ["run_toggle", "auto_advance", "colour_assist", "assist"]:
		ap.menu.index = ap.rows.find(id)
		ap.menu._place_cursor()
		await ptap(JOY_BUTTON_A, 0.4)
		pcheck("%s on" % id, bool(Game.settings[id]))
	await shot("access_set")
	await ptap(JOY_BUTTON_B, 0.5)
	await ptap(JOY_BUTTON_B, 0.5)
	pcheck("B leaves Options", od.done)
	o.queue_free()
	# toggle run: one press of Run, then walking is running
	main.world.busy = false
	await wait(0.3)
	var x0: float = main.world.player.position.x
	await pstick(1.0, 0.0, 0.5)
	var walk: float = main.world.player.position.x - x0
	await ptap(JOY_BUTTON_X, 0.2)       # run on
	x0 = main.world.player.position.x
	await pstick(-1.0, 0.0, 0.5)
	var run_d: float = x0 - main.world.player.position.x
	pcheck("toggle run: one press runs (walk %.0f px, run %.0f px)" % [walk, run_d], run_d > walk * 1.3)
	# still running after a map change
	main.load_map(Maps.commons(), Vector2i(6, 12), 1)
	await wait(1.0)
	main.world.busy = false
	x0 = main.world.player.position.x
	await pstick(1.0, 0.0, 0.5)
	var after_d: float = main.world.player.position.x - x0
	pcheck("toggle run survives a map change (%.0f px)" % after_d, after_d > walk * 1.3)
	await ptap(JOY_BUTTON_X, 0.2)       # and off again
	pcheck("second press walks again", not Access.running_on)
	main.world.busy = true
	# auto-advance: two pages, no input
	var t0 := Time.get_ticks_msec()
	var said := {"done": false}
	var sayer := func() -> void:
		await main.dialog.say(["One page with a few words.", "Another page."], "", {"sys": true})
		said.done = true
	sayer.call()
	for i in 40:
		if said.done:
			break
		await wait(0.25)
	pcheck("auto-advance finishes with no input (%.1f s)" % ((Time.get_ticks_msec() - t0) / 1000.0), said.done)
	# assist + colour assist in a deployment with armor and shooters
	Game.story.upgrades = {"cooldown": 0, "armor": 2, "missile": 0}
	Game.testing = true
	main.start_mission("glacien_ix_level_02", false, false)
	var ms: Array = []
	for i in 40:
		await wait(0.25)
		ms = main.mission_layer.get_children().filter(func(x): return x is Mission)
		if not ms.is_empty() and ms[0].running:
			break
	var m: Mission = ms[0]
	pcheck("assist pace 0.8 (%.2f)" % m.pace(), absf(m.pace() - 0.8) < 0.01)
	var before: float = m.red_hp + m.hp
	m.damage_player(1.0, null)
	pcheck("assist halves damage (%.1f -> %.1f)" % [before, m.red_hp + m.hp], absf(before - (m.red_hp + m.hp) - 0.5) < 0.01)
	# a few enemy shots (slow, so they stay on screen), drawn both ways
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		m.spawn_enemy_shot(Mission.CENTER + Vector2.from_angle(a) * 70.0, -Vector2.from_angle(a), 4.0, 0.0, 2.5, "drone")
	await wait(0.2)
	await shot("access_colour_assist")
	Game.settings.colour_assist = false
	await wait(0.1)
	await shot("access_colour_normal")
	Game.settings.colour_assist = true
	# combat achievements stay locked under assist, others don't
	Game.testing = false
	Game.unlock_achievement("aim_10")
	Game.unlock_achievement("clear_terra_virex")
	pcheck("assist blocks combat achievements", not Game.achieved.has("aim_10"))
	pcheck("assist keeps world achievements", Game.achieved.has("clear_terra_virex"))
	# progress under assist doesn't bank: a long streak, then assist off
	Game.achv_stats.best_shot_streak = 0
	Game.achv_stats.shot_streak = 0
	for i in 12:
		Achievements.shot_hit()
	Achievements.mission_cleared(3, 0)
	Game.settings.assist = false
	Achievements.shot_hit()
	pcheck("assisted streak doesn't unlock later (best %d)" % int(Game.achv_stats.best_shot_streak), not Game.achieved.has("aim_10") and int(Game.achv_stats.best_shot_streak) <= 1)
	pcheck("assisted flawless clear doesn't count", int(Game.achv_stats.get("flawless_count", 0)) == 0)
	Game.settings.assist = true
	Game.save_settings()
	print("[padplay] done: %d failed %s" % [pad_fails.size(), pad_fails])
	get_tree().quit()



func _demo_test() -> void:
	## PK_DEMO=1: the demo's locks, the Terra Virex boss cut-off, the end
	## screens and the save; PK_DEMO_PHASE=carry (without PK_DEMO, same
	## PK_SAVE_DIR) loads that save in the full game.
	if OS.get_environment("PK_DEMO_PHASE") == "carry":
		pcheck("full game build", not Demo.on())
		pcheck("demo save found", Game.load_slot(1))
		var ed = JSON.parse_string(FileAccess.get_file_as_string(Game.slot_path(1))).get("edition")
		pcheck("save is from the demo (edition %s)" % ed, ed == "demo")
		main.story.begin(Game.chapter)
		for i in 40:
			await wait(0.5)
			if is_instance_valid(main.world) and main.world.def.id == "commons" and not main.cine_layer.get_children().any(func(c): return c is DemoEnd):
				break
		await wait(3.0)
		await shot("demo_carry_commons")
		pcheck("full game continues in the Commons after the boss", is_instance_valid(main.world) and main.world.def.id == "commons" and Game.highest("terra_virex") >= 3)
		pcheck("next worlds open in the full game", Demo.allows_planet("glacien_ix") and Game.is_planet_unlocked("glacien_ix"))
		print("[padplay] done: %d failed %s" % [pad_fails.size(), pad_fails])
		get_tree().quit()
		return
	pcheck("demo build", Demo.on())
	main.title()
	await wait(6.0)
	await shot("demo_title")
	for c in main.cine_layer.get_children():
		c.queue_free()
	# a demo save that has cleared Terra Virex 1 and 2
	Game.new_game()
	Game.slot = 1
	Game.player_name = "Ari"
	Game.mark_completed("terra_virex", 1)
	Game.mark_completed("terra_virex", 2)
	Game.story.interval_count = 2
	Game.story.interval_used = true
	Game.story.terminal_seen = true
	Game.chapter = "hub"
	pcheck("Glacien IX unlocked by the story but kept for the full game", Game.is_planet_unlocked("glacien_ix") and not Demo.allows_planet("glacien_ix"))
	pcheck("archive opens, observation sealed for the full game", StoryWing.unlocked("archive") and not StoryWing.unlocked("observation") and StoryWing.unlock_hint("observation") == Demo.FULL_GAME_HINT)
	# Free Missions: only Terra Virex even if the others were seen
	Game.seen.append("glacien_ix")
	var fm := StarMap.new()
	main.cine_layer.add_child(fm)
	fm.setup(true, false)
	pcheck("Free Missions: Glacien IX locked", not fm._unlocked("glacien_ix") and fm._unlocked("terra_virex"))
	fm.sel = fm.visible_planets.find("glacien_ix")
	fm._update_info()
	await wait(0.3)
	await shot("demo_freemissions_locked")
	fm.queue_free()
	Game.seen.erase("glacien_ix")
	# the hub, then the terminal: deploy to the boss
	main.story.begin("hub")
	for i in 30:
		await wait(0.5)
		if is_instance_valid(main.world) and main.world.def.id == "commons" and not main.world.busy and not main.dialog.visible:
			break
	var td := {"done": false}
	var term := func() -> void:
		await main.story.hub._terminal()
		td.done = true
	term.call()
	var sm: StarMap = null
	for i in 40:
		await wait(0.25)
		var found: Array = main.cine_layer.get_children().filter(func(c): return c is StarMap)
		if not found.is_empty():
			sm = found[0]
			break
	await wait(1.5)
	await shot("demo_starmap")
	sm.sel = sm.visible_planets.find("glacien_ix")
	sm._update_info()
	await wait(0.2)
	await shot("demo_starmap_glacien")
	pcheck("starmap: Glacien IX shows FULL GAME", sm.info_tag.text == "FULL GAME")
	sm.sel = sm.visible_planets.find("terra_virex")
	sm._update_info()
	await wait(0.2)
	await tap("accept", 0.6)
	for k in 3:
		await tap("down", 0.15)
	await shot("demo_levels")
	await tap("accept", 0.5)
	# the boss, by the bot, quickly and safely
	OS.set_environment("PK_GOD", "1")
	bot = true
	Engine.time_scale = 4.0
	var ended := false
	var beat_shots := 0
	for i in 400:
		await wait(0.5)
		if main.dialog.visible and is_instance_valid(main.world) and main.world.def.id == "commons" and beat_shots < 4:
			Engine.time_scale = 1.0
			await wait(1.2)
			await shot("demo_beat_%d" % beat_shots)
			beat_shots += 1
		if main.cine_layer.get_children().any(func(c): return c is DemoEnd):
			ended = true
			break
	Engine.time_scale = 1.0
	bot = false
	pcheck("the boss victory leads to the demo end", ended)
	await shot("demo_end_montage")
	var de: DemoEnd = main.cine_layer.get_children().filter(func(c): return c is DemoEnd)[0] if ended else null
	if de:
		await wait(3.0)
		await shot("demo_end_montage2")
		await tap("accept", 1.5)       # skip the montage
		await shot("demo_end_card")
		# one button per store link that's filled in (none while store.json is
		# empty), then Back to title, which is always last
		var l := Demo.links()
		var want := 0
		match Build.store():
			"itch":
				want = int(str(l.get("steam_store_url", "")) != "") + int(str(l.get("itch_url", "")) != "")
			"steam":
				want = int(str(l.get("steam_store_url", "")) != "")
			_:
				want = int(str(l.get("steam_store_url", "")) != "") + int(str(l.get("site_url", "")) != "")
		pcheck("store buttons match the links (%d)" % want, DemoEnd.buttons().size() == want)
		if want > 0:
			await tap("accept", 0.8)   # a store button: logged, never opened in tests
			pcheck("store button keeps the card open", is_instance_valid(de) and de.card_menu != null)
		de.card_menu.index = de.card_menu.entries.size() - 1
		de.card_menu._place_cursor()
		await tap("accept", 2.5)       # Back to title
	var back := false
	for i in 20:
		await wait(0.5)
		if main.cine_layer.get_children().any(func(c): return c is TitleScreen):
			back = true
			break
	pcheck("back on the title", back)
	var d = JSON.parse_string(FileAccess.get_file_as_string(Game.slot_path(1)))
	pcheck("save left at the interval after the boss (chapter %s, interval %s, used %s, edition %s)" % [d.chapter, d.story.interval_count, d.story.interval_used, d.edition],
		d.chapter == "hub" and int(d.story.interval_count) == 3 and not d.story.interval_used and d.edition == "demo")
	# Continue on the title goes back to the end screen, not past the cut-off
	Game.load_slot(1)
	main.story.begin("hub")
	await wait(2.0)
	pcheck("continuing a finished demo save shows the end again", main.cine_layer.get_children().any(func(c): return c is DemoEnd))
	print("[padplay] done: %d failed %s" % [pad_fails.size(), pad_fails])
	get_tree().quit()


func _boom() -> void:
	## A deliberate script error for the hardening scenario's error notice.
	var d := {}
	var _x = d.nope


func _apply_loadout() -> void:
	var w := OS.get_environment("PK_WEAPON")
	if w != "":
		Game.story.weapons = ["basic", "wave", "beam", "auto"]
		Game.story.weapon = w
	if OS.get_environment("PK_UP") == "max":
		Game.story.upgrades = {"cooldown": 3, "armor": 3, "missile": 3}
		Game.story.specials = ["missile", "ext_shield"]


# ------------------------------------------------------------- trailer ---

func _itchshot() -> void:
	## PK_TEST=itchshot PK_SEG=<trailer segment> PK_AT=<seconds> PK_NAME=<file>:
	## one trailer moment with the captions off, saved 6x nearest (1920x1080)
	## as PK_OUT/<PK_NAME>.png. tools/make_itch_assets.sh picks the moments.
	quiet = true
	_trailer(OS.get_environment("PK_SEG"))  # not awaited: we cut in mid-scene
	await wait(float(OS.get_environment("PK_AT")))
	# PK_BEST=<seconds>: watch that long and keep the busiest picture, so a
	# fight isn't caught between two waves
	var until := float(OS.get_environment("PK_BEST"))
	var img: Image = null
	var best := -1
	while img == null or until > 0.0:
		await RenderingServer.frame_post_draw
		var now := get_viewport().get_texture().get_image()
		var n := _busy(now) if until > 0.0 else 0
		if n > best:
			best = n
			img = now
		if until > 0.0:
			await wait(0.2)
			until -= 0.2
	img.resize(img.get_width() * 6, img.get_height() * 6, Image.INTERPOLATE_NEAREST)
	img.save_png("%s/%s.png" % [out, OS.get_environment("PK_NAME")])
	print("itchshot ", OS.get_environment("PK_NAME"), " ", img.get_size())
	get_tree().quit()


func _busy(img: Image) -> int:
	## How much is going on in the arena: edges between its coloured pixels
	## (enemies, shots, sparks). Edges, not area, so a boss flashing white or
	## red doesn't win over a screen full of shots.
	var n := 0
	for y in range(16, 176, 2):
		for x in range(74, 246):
			var a := img.get_pixel(x, y)
			var b := img.get_pixel(x + 1, y)
			if maxf(a.v, b.v) > 0.35 and absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.3:
				n += 1
	return n


func caption(text: String, at: float, hold: float, y: float = 132.0) -> void:
	## Trailer caption in the game's pixel font, faded in and out.
	if quiet:
		return
	await wait(at)
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	var l := Art.shadow_label(text, Pal.TEXT, 2)
	l.position = Vector2(160 - Art.text_width(text, 2) / 2.0, y)
	l.modulate.a = 0.0
	layer.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.35)
	tw.tween_interval(hold)
	tw.tween_property(l, "modulate:a", 0.0, 0.35)
	tw.tween_callback(layer.queue_free)


func _trailer(seg: String) -> void:
	Game.testing = true
	Game.player_name = "Ari"
	auto_talk = false
	main.fade_rect.color.a = 0.0
	match seg:
		"city":
			var c := Cinema.open()
			c.animate_bg("city", 8, 3.0)
			var ship := c.sprite(Art.prop("shuttle", 0), Vector2(-40, 42))
			ship.modulate = Color(0.1, 0.1, 0.16)
			ship.scale = Vector2(0.5, 0.5)
			c.create_tween().tween_property(ship, "position:x", 200.0, 6.0)
			c.sprite(Art.cine("city_frame"), Vector2(160, 90))
			caption("PARTICIPATION IS VOLUNTARY.", 0.8, 3.4, 140)
			await wait(6.0)
		"home":
			var mp := Maps.home()
			mp.npcs = [{"id": "mother", "who": "mother", "tile": Vector2i(3, 7), "dir": 2, "mood": "sad"}, {"id": "father", "who": "father", "tile": Vector2i(6, 7), "dir": 3}]
			var w = main.load_map(mp, Vector2i(5, 9), 1)
			w.busy = true
			w.player.spec = Game.player_spec("home")
			w.player.refresh()
			w.cam_follow = false
			w.cam_focus = w.tile_center(Vector2i(6, 5))
			w.cam.position = w.cam_focus
			await wait(1.6)
			var c := Cinema.open(Color(0, 0, 0, 0))
			c.modulate.a = 0.0
			c.show_tex(Art.cine("table"), 0.0)
			c.sprite(Art.cine("letter", 0), Vector2(160, 92), 1.0)
			c.create_tween().tween_property(c, "modulate:a", 1.0, 0.5)
			caption("YOUR CHILD HAS BEEN SELECTED.", 1.8, 2.2, 150)
			await wait(4.6)
		"parade":
			var w = main.load_map(Maps.parade(), Vector2i(17, 9), 1)
			w.busy = true
			w.cam_follow = false
			w.cam_focus = w.tile_center(Vector2i(8, 7))
			w.cam.position = w.cam_focus
			w.tint.color = Color(1.05, 1.02, 0.95)
			w.pan_to(w.tile_center(Vector2i(21, 7)), 5.0)
			main.story.confetti(w.tile_center(Vector2i(14, 4)), 60)
			for i in 16:
				var cr = w.actor("crowd%d" % i)
				if cr:
					cr.hop(3.0, 0.35)
			caption("THE COLONIES NEED PROTEKTORS.", 0.6, 3.2, 150)
			await wait(1.8)
			main.story.confetti(w.tile_center(Vector2i(18, 5)), 50)
			await wait(3.4)
		"badge":
			var w = main.load_map(Maps.hall(), Vector2i(5, 9), 1)
			w.busy = true
			w.player.set_pose("sit")
			w.cam_follow = false
			w.cam_focus = w.tile_center(Vector2i(9, 7))
			w.cam.position = w.cam_focus
			await wait(1.6)
			var c := Cinema.open()
			c.show_tex(Art.cine("badge_bg"), 0.0)
			var bs := c.sprite(Art.cine("badge", 0), Vector2(160, 104), 1.0)
			var nm := Art.shadow_label(OS.get_environment("PK_NAME") if OS.get_environment("PK_NAME") != "" else "ARI", Pal.FROST)
			nm.position = Vector2(-Art.text_width(nm.text) / 2.0, 8)
			bs.add_child(nm)
			caption("ONE TOUCH.", 0.4, 1.0, 30)
			await wait(1.7)
			bs.texture = Art.cine("badge", 1)
			await main.flash(Pal.SYNC, 0.25, 0.9)
			nm.queue_free()
			c.clear_sprites()
			c.show_tex(null, 0.0)
			c.effect = "warp"
			c.effect_k = 1.0
			c.set_vignette(0.8, 0.0)
			caption("EVERYTHING RUSHES FORWARD.", 0.2, 1.6, 82)
			await wait(2.4)
		"intro":
			main.start_mission("terra_virex_level_02", false, true)
			await wait(16.5)
		"play":
			bot = true
			Game.chapter = "hub"   # in uniform
			OS.set_environment("PK_GOD", "1")
			var lv := OS.get_environment("PK_LEVEL")
			Game.story.weapons = ["basic", "wave", "beam", "auto"]
			Game.story.weapon = OS.get_environment("PK_WEAPON") if OS.get_environment("PK_WEAPON") != "" else "basic"
			if OS.get_environment("PK_UP") == "max":
				Game.story.upgrades = {"cooldown": 3, "armor": 3, "missile": 3}
				Game.story.specials = ["missile", "ext_shield"]
			main.start_mission(lv, false, false)
			var cap := OS.get_environment("PK_CAP")
			if cap != "":
				caption(cap, float(OS.get_environment("PK_CAP_AT")), 2.6, 150)
			await wait(float(OS.get_environment("PK_LEN")) if OS.get_environment("PK_LEN") != "" else 14.0)
		"hub":
			Game.chapter = "hub"
			Game.mark_completed("terra_virex", 1)
			var w = main.load_map(main.story.hub._map(), Vector2i(8, 6), 2)
			w.busy = true
			var hiro: Actor = w.actor("hiro")
			w.player.walk_to([w.tile_center(Vector2i(6, 4)) + Vector2(4, 0)], 50.0)
			await wait(1.3)
			hiro.hop()
			hiro.emote("note")
			main.story.say("hiro", "You felt it, right? The flow. That turn near the end was perfect.", "still_smiling")
			caption("BETWEEN DEPLOYMENTS,", 0.6, 1.4, 6)
			caption("CHOOSE WHO YOU BECOME.", 2.4, 1.6, 6)
			await wait(5.0)
		"starmap":
			for p in Data.PLANETS:
				Game._unlock(p)
			var sm := StarMap.new()
			main.cine_layer.add_child(sm)
			sm.setup(false, true)
			sm.run()
			caption("SEVEN WORLDS TO DEFEND.", 2.4, 1.6, 104)
			await wait(4.6)
		"ending":
			var c := Cinema.open()
			c.show_tex(Art.cine("ascend"), 0.0)
			c.effect = "stars"
			c.effect_k = 0.6
			var mech := c.sprite(Art.prop("mech", 0), Vector2(160, 150))
			mech.modulate = Color(0.85, 1.0, 1.1)
			c.create_tween().tween_property(mech, "position:y", 96.0, 4.0).set_trans(Tween.TRANS_SINE)
			caption("FIVE ENDINGS.", 0.6, 1.6, 20)
			caption("HOW MUCH OF YOU REMAINS?", 2.4, 1.6, 20)
			await wait(4.6)
		"street":
			# the street outside home at evening: you step out of your door
			# and walk the sidewalk past the neighbours (camera follows)
			Game.new_game()
			Game.player_name = "Ari"
			Game.chapter = "prologue"
			var w = main.load_map(Maps.block7("evening"), Vector2i(9, 3), 0)
			w.player.spec = Game.player_spec("home")
			w.player.refresh()
			w.busy = true
			await wait(0.6)
			w.player.walk_to([w.tile_center(Vector2i(9, 4)), w.tile_center(Vector2i(22, 4))], 34.0)
			await wait(float(OS.get_environment("PK_LEN")) if OS.get_environment("PK_LEN") != "" else 7.0)
		"hands":
			# the parade: your mother and father at the barrier, and he finds
			# her hand without taking his eyes off the parade
			Game.new_game()
			Game.player_name = "Ari"
			Game.chapter = "prologue"
			var w = main.load_map(Maps.parade(), Vector2i(17, 9), 1)
			w.busy = true
			w.cam_follow = false
			w.cam_focus = w.tile_center(Vector2i(6, 11))
			w.cam.position = w.cam_focus
			w.tint.color = Color(1.05, 1.02, 0.95)
			var mom: Actor = w.actor("mother")
			var dad: Actor = w.actor("father")
			mom.position = w.tile_center(Vector2i(4, 13))
			dad.position = w.tile_center(Vector2i(6, 13))
			mom.face(1)
			for i in 16:
				var cr = w.actor("crowd%d" % i)
				if cr:
					cr.hop(3.0, 0.35)
			main.story.confetti(w.tile_center(Vector2i(8, 9)), 40)
			await wait(0.8)
			dad.walk_to([w.tile_center(Vector2i(5, 13))], 30.0)
			await wait(1.3)
			dad.face(1)
			await wait(0.4)
			dad.set_pose("reach_l")
			dad.refresh()
			await wait(0.35)
			mom.set_pose("reach_r")
			mom.refresh()
			await wait(3.5)
		"academy":
			# the Academy from outside, stars drifting (orientation's opening)
			var c := Cinema.open()
			c.show_tex(Art.cine("academy_ext"), 0.0)
			c.effect = "stars"
			c.effect_k = 0.3
			await wait(float(OS.get_environment("PK_LEN")) if OS.get_environment("PK_LEN") != "" else 4.0)
		"pod":
			# the pairing pod: you walk into the circle of light, the badge
			# thrums, a gasp, and the vignette closes in on the pulse
			Game.new_game()
			Game.player_name = "Ari"
			Game.chapter = "academy"
			var w = main.load_map(Maps.corridor(), Vector2i(23, 4), 2)
			w.player.spec = Game.player_spec("academy")
			w.player.refresh()
			w.busy = true
			await wait(0.3)
			await w.player.walk_to([w.tile_center(Vector2i(26, 3)) + Vector2(0, 4)], 40.0)
			w.player.face(0)
			Sfx.play("door", 0.8, -4.0)
			await wait(0.6)
			Sfx.play("gasp", 1.0, -2.0)
			var c := Cinema.open(Color(0, 0, 0, 0))
			c.set_vignette(1.3, 0.0)
			await c.set_vignette(0.35, 0.6)
			c.back.color = Pal.INK
			c.set_vignette(1.3, 0.0)
			c.effect = "pulse"
			await wait(2.5)
		"sync":
			# the badge: thumb down, a gasp, the eyes roll back, the rush of
			# light, then the starscape (no dialog)
			Game.player_name = "Ari"
			var c := Cinema.open()
			c.show_tex(Art.cine("badge_bg"), 0.0)
			var bs := c.sprite(Art.cine("badge", 0), Vector2(160, 104), 1.0)
			var nm := Art.shadow_label("ARI", Pal.FROST)
			nm.position = Vector2(-Art.text_width(nm.text) / 2.0, 8)
			bs.add_child(nm)
			await wait(1.2)
			bs.texture = Art.cine("badge", 1)
			Sfx.play("sync", 0.8, -4.0)
			await wait(0.35)
			Sfx.play("gasp", 1.0, -2.0)
			await c.eyes_roll(1.2)
			var to_warp := func() -> void:
				nm.queue_free()
				c.clear_sprites()
				c.show_tex(null, 0.0)
				c.effect = "warp"
				c.effect_k = 1.0
				c.set_vignette(0.75, 0.0)
				Sfx.play("warp", 1.0, -2.0)
			await c.eyes_fade(to_warp, 0.6, 0.4, 1.2)
			main.shake(2.0, 1.5)
			await wait(1.4)
			c.effect = "stars"
			c.effect_k = 0.2
			c.set_vignette(1.2, 1.5)
			await wait(4.0)
		"talk":
			# a pilot in the Commons turns to you and says one line
			# (PK_WHO = hiro | pala | midas), dialog box and portrait shown
			Game.new_game()
			Game.player_name = "Ari"
			Game.chapter = "hub"
			Game.mark_completed("terra_virex", 1)
			var who := OS.get_environment("PK_WHO") if OS.get_environment("PK_WHO") != "" else "hiro"
			var lines := {
				"hiro": ["You felt it, right? The flow. That turn near the end was perfect.", "still_smiling", "note"],
				"pala": ["My hands are still shaking. I don't remember moving them.", "closed", "sweat"],
				"midas": ["I hope she's not watching the sky right now.", "uneasy", "dots"],
			}
			var w = main.load_map(main.story.hub._map(), Vector2i(12, 6), 1)
			w.busy = true
			var npc: Actor = w.actor(who)
			if npc == null:
				push_error("talk: no %s in the Commons" % who)
				return
			w.player.position = npc.position + Vector2(18, 10)
			w.player.face(3)
			w.cam_follow = false
			w.cam_focus = npc.position + Vector2(9, 0)
			w.cam.position = w.cam_focus
			await wait(0.4)
			npc.face(2)
			npc.hop()
			npc.emote(lines[who][2])
			await wait(0.5)
			main.story.say(who, lines[who][0], lines[who][1])
			await wait(float(OS.get_environment("PK_LEN")) if OS.get_environment("PK_LEN") != "" else 4.0)
		"boss":
			# a boss fight from its entrance (PK_BOSS), bot play, full loadout
			bot = true
			Game.chapter = "hub"
			OS.set_environment("PK_GOD", "1")
			Game.story.weapons = ["basic", "wave", "beam", "auto"]
			Game.story.weapon = OS.get_environment("PK_WEAPON") if OS.get_environment("PK_WEAPON") != "" else "beam"
			Game.story.upgrades = {"cooldown": 3, "armor": 3, "missile": 3}
			Game.story.specials = ["missile", "ext_shield"]
			var bd: Dictionary = main.boss_fight_data(OS.get_environment("PK_BOSS"), false)
			main.start_mission(str(bd.level_id), false, false, null, bd)
			await wait(120.0)
		"stargaze":
			# Pala names the constellations at the observation deck's glass
			Game.new_game()
			Game.player_name = "Ari"
			Game.chapter = "hub"
			Game.story.completed_levels["terra_virex"] = 3
			Game.story.relationships = {"hiro": 1, "pala": 1, "midas": 1}
			main.load_map(Building.map("room_observation"), Vector2i(10, 6), 1)
			auto_talk = true
			main.story.wing._stargazing()
			# let her draw a few strokes, then hold on the line she's saying
			await wait(float(OS.get_environment("PK_HOLD")) if OS.get_environment("PK_HOLD") != "" else 10.6)
			auto_talk = false
			await wait(20.0)
		"choice":
			# Midas' dorm room: will you post his letter? (held on the choice)
			Game.new_game()
			Game.player_name = "Ari"
			Game.chapter = "hub"
			Game.story.completed_levels["terra_virex"] = 3
			Game.story.relationships = {"hiro": 1, "pala": 1, "midas": 1}
			var mp: Dictionary = Building.map("dorm_midas")
			mp.npcs = mp.npcs.duplicate()
			mp.npcs.append({"id": "away_midas", "who": "midas", "tile": Vector2i(5, 3), "dir": 1})
			main.load_map(mp, Vector2i(4, 4), 2)
			auto_talk = true
			main.story.scenes._midas_letter()
			while main.dialog.get_children().filter(func(n): return n is Menu).is_empty():
				await get_tree().process_frame
			auto_talk = false
			await wait(20.0)
		"starbox":
			# the toy console at home, its game playing itself
			Game.new_game()
			Game.player_name = "Ari"
			var c := ConsoleScreen.new()
			main.ui.add_child(c)
			c.run()
			await wait(3.2)
			await tap("accept", 0.5)
			while c.state == "playing":
				if c.game and is_instance_valid(c.game) and "auto" in c.game:
					c.game.auto = true
				await wait(0.2)
		"title":
			main.title()
			await wait(7.0)
	get_tree().quit()


func _orientation_story() -> void:
	Game.testing = true
	Game.new_game()
	Game.player_name = "Ari"
	Game.chapter = "academy"
	bot = true
	Engine.time_scale = 3.0
	main.story.begin("academy")
	var played := false
	var t := 0.0
	while t < 240.0:
		await wait(0.25)
		t += 0.25
		if main.mission_layer.get_child_count() > 0:
			played = played or main.mission_layer.get_child(0).lessons != null
		elif played and Game.vars.get("pretrained", false):
			break
	pcheck("the story reaches the orientation and finishes it (%.0fs)" % t, played and bool(Game.vars.get("pretrained", false)))
	for i in 4:
		await wait(5.0)
		await shot("orientation_after_%d" % i)


func _orientation_test(mode: String) -> void:
	Game.testing = true
	Game.new_game()
	Game.player_name = "Ari"
	Game.chapter = "academy"
	auto_talk = true
	main.load_map(Maps.hall(), Vector2i(9, 9), 1)
	var st := {"done": false}
	var go := func() -> void:
		await main.story.academy.pre_badge_training()
		st.done = true
	go.call()
	var m: Mission = null
	while m == null or not m.running:
		await get_tree().process_frame
		if main.mission_layer.get_child_count() > 0:
			m = main.mission_layer.get_child(0)
	pcheck("orientation opens, not the module select", m.lessons != null and not _has_training())
	for l: Dictionary in Orientation.LESSONS:
		for k in ["say", "ok", "miss"]:
			pcheck("comms text fits one page: %s" % l[k], m._comms_pages(m._comms_wrap(tr(l[k]))).size() == 1)
	for sch in ["touch", "pad", "keys"]:
		Prompts.set_scheme_for_test(sch)
		for l: Dictionary in Orientation.LESSONS:
			var hint := Prompts.text(l["keys"], l.touch)
			pcheck("%s hint fits: %s" % [sch, l.touch if sch == "touch" else l["keys"]], Art.text_width(hint) < 170 and not hint.contains("{"))
	if mode == "leave":
		await wait(2.0)
		await tap("cancel", 0.5)
		await shot("orientation_pause")
		await tap("down", 0.2)
		await tap("accept", 0.2)
	elif mode == "idle":
		m.lessons._begin(1)
		await wait(12.0)
		await shot("orientation_idle")
		pcheck("hits cost nothing (%d taken)" % m.hits_taken, m.hits_taken > 1 and m.hp == Mission.MAX_HP and m.alive)
		# facing up, the rock from below meets the shield by itself: one of three
		pcheck("the lesson waits (%d of 3)" % m.lessons.got, m.lessons.n == 1 and m.lessons.got <= 1)
		bot = true
	else:
		bot = true
	var seen := -1
	var t := 0.0
	while not st.done and t < 120.0:
		await wait(0.1)
		t += 0.1
		if is_instance_valid(m) and m.lessons.n != seen:
			seen = m.lessons.n
			print("lesson %d at %.1fs" % [seen + 1, t])
			await wait(2.6)
			t += 2.6
			if is_instance_valid(m):
				await shot("orientation_%d" % (seen + 1))
		if is_instance_valid(m) and m.finished and seen < 90:
			seen = 99
			await wait(2.5)
			await shot("orientation_result")
	pcheck("the story carries on", st.done)
	pcheck("pretrained is %s" % (mode != "leave"), bool(Game.vars.get("pretrained", false)) == (mode != "leave"))
	pcheck("module progress untouched", Game.training_level("block") + Game.training_level("shoot") + Game.training_level("combo") == 0)


func _has_training() -> bool:
	for c in main.cine_layer.get_children():
		if c is Training:
			return true
	return false


func _has_starmap() -> bool:
	for c in main.cine_layer.get_children():
		if c is StarMap:
			return true
	return false


# ---------------------------------------------------------------- touch ---

func _finger(i: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = pos
	e.pressed = pressed
	Input.parse_input_event(e)


func _drag_to(i: int, pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = pos
	Input.parse_input_event(e)


func _touch_tap(pos: Vector2, after: float = 0.3) -> void:
	_finger(9, pos, true)
	await wait(0.08)
	_finger(9, pos, false)
	await wait(after)


func window_shot(name: String) -> void:
	## The whole window, touch controls included.
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png("%s/%s.png" % [out, name])


func _control(id: String) -> Vector2:
	for c in Game.shell.touch.controls:
		if c.id == id:
			return (c.rect as Rect2).get_center()
	return Vector2.ZERO


func _touch_test() -> void:
	## Real touch events: walk with the stick, pause from MENU, then in a
	## deployment aim with the stick, fire by tapping, and pause.
	Game.testing = true
	auto_talk = false
	main.fade_rect.color.a = 0.0
	var sh: Shell = Game.shell
	var tc: TouchControls = sh.touch
	var win: Vector2 = get_tree().root.get_visible_rect().size
	Game.chapter = "hub"
	main.load_map(main.story.hub._map(), Vector2i(8, 6), 2)
	var w = main.world
	await wait(0.6)
	await _touch_tap(sh.game_rect.get_center(), 0.5)   # first touch wakes the controls
	print("[touch] active=%s layout=%s slot=%s in_bars=%s game_rect=%s" % [tc.active, tc.layout, tc.slot_mode, tc.in_bars, sh.game_rect])
	# the floating stick: touch the left side, push right, then far right to run
	var start := Vector2(win.x * 0.2, win.y * 0.7)
	var p0: Vector2 = w.player.position
	_finger(1, start, true)
	await wait(0.1)
	_drag_to(1, start + Vector2(tc.joy_radius * 0.5, 0))
	await wait(0.6)
	var walked: float = w.player.position.x - p0.x
	var at_touch := tc.joy_origin.distance_to(start) < 2.0
	var run0: Vector2 = w.player.position
	_drag_to(1, start + Vector2(tc.joy_radius * 1.4, 0))
	await wait(0.4)
	await window_shot("touch_field")
	print("[touch] stick at touch=%s walked_right=%.1f (0.6s) running=%s ran=%.1f (0.4s)" % [at_touch, walked, tc.running, w.player.position.x - run0.x])
	_finger(1, start, false)
	await wait(0.3)
	# no A button: a quick tap on the stick (never pushed) presses OK, and the
	# stick is only drawn while held
	var saw := {"accept": false}
	var watch := func() -> void:
		if Input.is_action_pressed("accept"):
			saw.accept = true
	get_tree().process_frame.connect(watch)
	await _touch_tap(start, 0.2)
	get_tree().process_frame.disconnect(watch)
	print("[touch] no A=%s stick tap accepted=%s stick hidden=%s" % [tc.controls.all(func(x): return x.id != "a"), saw.accept, tc.joy_finger < 0])
	# MENU opens the pilot status; B closes it
	await _touch_tap(_control("menu"), 0.8)
	var open := false
	for c in main.ui.get_children():
		if c is PilotStatus:
			open = true
	await window_shot("touch_menu")
	print("[touch] menu opened pilot status=%s slot now=%s" % [open, tc.slot_mode])
	await _touch_tap(_control("b"), 0.8)
	# a deployment
	w.busy = true
	main.start_mission("terra_virex_level_01", false, false)
	await wait(1.6)
	var m: Mission = tc._mission()
	print("[touch] mission layout=%s slot=%s controls=%s" % [tc.layout, tc.slot_mode, tc.controls.map(func(x): return x.id)])
	# aim up-left with the stick
	_finger(1, start, true)
	await wait(0.1)
	_drag_to(1, start + Vector2(-1, -1).normalized() * tc.joy_radius * 0.9)
	await wait(0.3)
	print("[touch] facing=%s (want about (-0.71, -0.71)) aim=%s" % [m.facing, Game.touch_aim])
	# a second finger on the right fires; holding keeps firing
	var shots_before := 0
	var fired := {"n": 0}
	var fire_pos := Vector2(win.x * 0.7, win.y * 0.5)
	_finger(2, fire_pos, true)
	for i in 30:
		await get_tree().process_frame
		fired.n = maxi(fired.n, m.bolts.size())
	await window_shot("touch_mission")
	_finger(2, fire_pos, false)
	print("[touch] bolts in the air while holding fire: %d (before %d)" % [fired.n, shots_before])
	# letting go of the stick keeps the facing
	_finger(1, start, false)
	await wait(0.2)
	print("[touch] facing kept after release=%s" % [m.facing.distance_to(Vector2(-1, -1).normalized()) < 0.05])
	# a single tap fires once (after the last volley has cleared: three in
	# the air is the weapon's limit)
	for i in 240:
		if m.bolts.is_empty():
			break
		await get_tree().process_frame
	await wait(0.2)
	var b0: int = m.bolts.size()
	_finger(3, fire_pos, true)
	await get_tree().process_frame
	await get_tree().process_frame
	var b1: int = m.bolts.size()
	_finger(3, fire_pos, false)
	print("[touch] tap fired=%s" % [b1 > b0])
	# the top-right button pauses; tap Resume twice (select, confirm)
	await wait(0.3)
	await _touch_tap(_control("menu"), 0.6)
	print("[touch] paused=%s slot=%s" % [m.paused, tc.slot_mode])
	await window_shot("touch_pause")
	var rows := get_tree().get_nodes_in_group("tap_targets")
	if not rows.is_empty():
		var menu: Menu = rows[0]
		var row := sh.to_window(menu.get_global_rect().position + menu._slot(0) + Vector2(10, 4))
		await _touch_tap(row, 0.5)
	print("[touch] resumed=%s" % [not m.paused])
	# desktop still works through the shell: a key hides the touch controls,
	# the mouse aims where it points and a click fires
	var k := InputEventKey.new()
	k.keycode = KEY_RIGHT
	k.physical_keycode = KEY_RIGHT
	k.pressed = true
	Input.parse_input_event(k)
	await get_tree().process_frame
	k = k.duplicate()
	k.pressed = false
	Input.parse_input_event(k)
	await wait(0.3)
	print("[touch] key hid touch controls=%s aim_mode=%s" % [not tc.active, m._aim_mode])
	var target := sh.to_window(Mission.ARENA.position + m.core.position + Vector2(40, 0))
	for i in 3:
		var mm := InputEventMouseMotion.new()
		mm.position = target + Vector2(i, 0)
		mm.relative = Vector2(4, 0)
		Input.parse_input_event(mm)
		await get_tree().process_frame
	await wait(0.1)
	print("[touch] mouse aim facing=%s (want about (1, 0)) aim_mode=%s" % [m.facing, m._aim_mode])
	for i in 240:
		if m.bolts.is_empty():
			break
		await get_tree().process_frame
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	mb.position = target
	mb.pressed = true
	Input.parse_input_event(mb)
	await get_tree().process_frame
	await get_tree().process_frame
	print("[touch] mouse click fired=%s" % [m.bolts.size() > 0])
	mb = mb.duplicate()
	mb.pressed = false
	Input.parse_input_event(mb)
	get_tree().quit()


const ROWS_N := 4


func _touch_mg() -> void:
	## The Pilot Wing games by touch (ping-pong: tap anywhere, bars too;
	## high-low: the big UP/DOWN buttons; drill: swipes, then buttons), the
	## achievements wall drag-scrolled and flung, and a volume bar tapped.
	Game.testing = true
	auto_talk = false
	Game.player_name = "Ari"
	var sh: Shell = Game.shell
	var tc: TouchControls = sh.touch
	var win := tc.get_viewport_rect().size   # the window, not the 320x180 game
	main.fade_rect.color.a = 0.0
	await _touch_tap(sh.to_window(Vector2(250, 20)), 0.2)   # wake the controls
	for kind in ["pingpong", "cards", "drill", "drill_buttons"]:
		var k: String = kind.split("_")[0]
		Game.settings.touch_arrows = 1 if kind == "drill_buttons" else 0
		var g := HubGame.new()
		main.ui.add_child(g)
		var res := {"r": {}}
		var go := func() -> void:
			res.r = await g.run(k, Data.EXTRAS[2])
		go.call()
		await wait(1.4)
		await window_shot("mg_%s" % kind)
		print("[touch_mg] %s: layout=%s running=%s slot=%s controls=%s stick_blocked=%s help='%s'" % [kind, tc.layout, Game.touch_running, tc.slot_mode,
			tc.controls.filter(func(c): return tc._shown(c)).map(func(c): return c.id), tc.joy_blocked, g.info_l.text])
		match k:
			"pingpong":
				# a tap on the empty side bar is a swing (the whole glass is the button)
				var sw0 := g.swing_t
				_finger(1, Vector2(win.x - 4, win.y * 0.5), true)
				await get_tree().process_frame
				await get_tree().process_frame
				print("[touch_mg] pingpong: tap on the bar swung=%s held=%s" % [g.swing_t > sw0, tc.held.has("accept")])
				_finger(1, Vector2(win.x - 4, win.y * 0.5), false)
			"cards":
				var c0 := g.card
				var s0 := g.streak
				_finger(1, _control("up"), true)
				await wait(0.1)
				_finger(1, _control("up"), false)
				await wait(0.8)
				print("[touch_mg] cards: UP button guessed (card %d -> %d, streak %d -> %d, flip=%s)" % [c0, g.card, s0, g.streak, g.flip_t != 0.0 or g.card != c0 or g.streak != s0])
			"drill":
				var hits := 0
				for i in 3:
					while g.prompt == "" and g.is_inside_tree():
						await get_tree().process_frame
					var want := g.prompt
					var n0 := g.times.size()
					if kind == "drill":
						var p0 := sh.to_window(Vector2(160, 90))
						var v: Vector2 = {"up": Vector2(0, -1), "down": Vector2(0, 1), "left": Vector2(-1, 0), "right": Vector2(1, 0)}[want]
						_finger(2, p0, true)
						await get_tree().process_frame
						_drag_to(2, p0 + v * win.y * 0.12)
						await get_tree().process_frame
						_finger(2, p0 + v * win.y * 0.12, false)
					else:
						_finger(2, _control(want), true)
						await wait(0.06)
						_finger(2, _control(want), false)
					await wait(0.2)
					if g.times.size() > n0:
						hits += 1
				print("[touch_mg] %s: 3 prompts answered by %s -> %d right, penalty %d" % [kind, "swipe" if kind == "drill" else "buttons", hits, g.penalty])
		# B quits the round
		_finger(3, _control("b"), true)
		await wait(0.08)
		_finger(3, _control("b"), false)
		await wait(2.6)
		print("[touch_mg] %s: B quit -> layout now '%s' running=%s" % [kind, Game.touch_layout, Game.touch_running])
		g.queue_free()
		await wait(0.3)
	# achievements: drag the grid up, then flick it
	var a := AchievementsScreen.new()
	main.ui.add_child(a)
	var done := {"v": false}
	var go2 := func() -> void:
		await a.run()
		done.v = true
	go2.call()
	await wait(0.6)
	var p := sh.to_window(Vector2(160, 120))
	_finger(4, p, true)
	for i in 8:
		await wait(0.03)
		_drag_to(4, p - Vector2(0, (i + 1) * 10))
	_finger(4, p - Vector2(0, 80), false)
	await wait(0.05)
	var after_drag := a.scroll_to
	await wait(0.8)
	print("[touch_mg] achievements: drag scrolled to %.1f, after the flick glided to %.1f, selection unchanged=%s" % [after_drag, a.scroll_to, a.sel == 0])
	await window_shot("mg_achievements")
	await _touch_tap(sh.to_window(Vector2(8 + 58 + 4 + 20, 38 + 20 - a.scroll + 2 + (int(a.scroll / 54.0) + 1) * 54)), 0.3)
	print("[touch_mg] achievements: tap on a card selected #%d" % a.sel)
	_finger(3, _control("b"), true)
	await wait(0.08)
	_finger(3, _control("b"), false)
	await wait(0.4)
	print("[touch_mg] achievements: B closed=%s" % done.v)
	a.queue_free()
	# options: tap the music bar at 30%
	var o := OptionsScreen.new()
	main.ui.add_child(o)
	var go3 := func() -> void:
		await o.run()
	go3.call()
	await wait(0.4)
	var bar0: Vector2 = o.menu.global_position + Vector2(76, 5)
	await _touch_tap(sh.to_window(bar0 + Vector2(3 + 15, 3)), 0.3)
	print("[touch_mg] options: tapping the music bar at 30%% set music=%d, rows=%s" % [int(Game.settings.music), o.rows])
	await window_shot("mg_options")
	get_tree().quit()


func _touch_screens() -> void:
	## The title shows no stick or buttons; the star map is played by tapping
	## worlds (stick hidden, B kept for back).
	Game.testing = true
	auto_talk = false
	var sh: Shell = Game.shell
	var tc: TouchControls = sh.touch
	main.title()
	await wait(0.8)
	await _touch_tap(sh.to_window(Vector2(250, 20)), 0.2)   # wake the controls
	await wait(3.0)
	await window_shot("touch_title")
	var shown := tc.controls.filter(func(c): return tc._shown(c) and (not tc.hidden_ids.has(c.id)) and (not tc.slot_alpha.has(c.id) or tc.slot_mode == c.id))
	print("[screens] title: active=%s slot='%s' hidden=%s stick blocked=%s visible controls=%s" % [tc.active, tc.slot_mode, tc.hidden_ids, tc.joy_blocked, shown.map(func(c): return c.id)])
	# the star map, every world open
	for c in main.cine_layer.get_children():
		c.queue_free()
	main.fade_rect.color.a = 0.0
	Game.load_meta_only()
	for p in Data.PLANETS:
		Game._unlock(p)
	var res := {"pick": "?"}
	var go := func() -> void:
		res.pick = await main.starmap(true, false)
	go.call()
	await wait(1.5)
	var sm: StarMap
	for c in main.cine_layer.get_children():
		if c is StarMap:
			sm = c
	await window_shot("touch_starmap")
	print("[screens] starmap: slot='%s' hidden=%s stick blocked=%s" % [tc.slot_mode, tc.hidden_ids, tc.joy_blocked])
	var before := sm.sel
	var target := (before + 2) % sm.visible_planets.size()
	var tp: Vector2 = sh.to_window(sm._planet_pos(target))
	await _touch_tap(tp, 0.3)
	print("[screens] tap a world: selected %s -> %s (want %s, %s)" % [before, sm.sel, target, sm.visible_planets[sm.sel]])
	await _touch_tap(sh.to_window(Vector2(300, 100)), 0.3)   # empty space: nothing
	print("[screens] tap empty space: still %s, level menu open=%s" % [sm.sel, not get_tree().get_nodes_in_group("tap_targets").filter(func(n): return n is Menu).is_empty()])
	await _touch_tap(sh.to_window(sm._planet_pos(sm.sel)), 0.5)   # again: choose it
	var menus := get_tree().get_nodes_in_group("tap_targets").filter(func(n): return n is Menu)
	print("[screens] tap it again: level menu open=%s slot='%s'" % [not menus.is_empty(), tc.slot_mode])
	await window_shot("touch_starmap_levels")
	if not menus.is_empty():
		var m: Menu = menus[0]
		var row := sh.to_window(m.get_global_rect().position + m._slot(0) + Vector2(12, 4))
		await _touch_tap(row, 0.3)
		await _touch_tap(row, 2.0)
	print("[screens] deployed to: %s" % res.pick)
	# training: tap a module, tap it again, tap a tier (no stick, B for back)
	for c in main.cine_layer.get_children():
		c.queue_free()
	main.fade_rect.color.a = 0.0
	var tr := Training.new()
	main.cine_layer.add_child(tr)
	var tres := {"pick": null}
	var go_tr := func() -> void:
		tres.pick = await tr.run()
	go_tr.call()
	await wait(0.6)
	await window_shot("touch_training")
	print("[screens] training: slot='%s' hidden=%s stick blocked=%s" % [tc.slot_mode, tc.hidden_ids, tc.joy_blocked])
	var tb := tr.sel
	var tt := (tb + 1) % Data.TRAINING_MODULES.size()
	await _touch_tap(sh.to_window(tr._module_pos(tt)), 0.3)
	print("[screens] tap a module: selected %s -> %s (want %s)" % [tb, tr.sel, tt])
	await _touch_tap(sh.to_window(Vector2(300, 100)), 0.3)   # empty space: nothing
	print("[screens] tap empty space: still %s" % tr.sel)
	await _touch_tap(sh.to_window(tr._module_pos(tr.sel)), 0.5)
	var tmenus := get_tree().get_nodes_in_group("tap_targets").filter(func(n): return n is Menu)
	print("[screens] tap it again: tier menu open=%s slot='%s'" % [not tmenus.is_empty(), tc.slot_mode])
	await window_shot("touch_training_tiers")
	if not tmenus.is_empty():
		var tm: Menu = tmenus[0]
		var trow := sh.to_window(tm.get_global_rect().position + tm._slot(0) + Vector2(12, 4))
		await _touch_tap(trow, 0.3)
		await _touch_tap(trow, 0.5)
	print("[screens] training pick: %s (want module %s tier 0)" % [tres.pick, Data.TRAINING_MODULES[tt]])
	tr.queue_free()
	# save slots: tap a slot, tap it again; B backs out
	var ss := SlotScreen.new()
	ss.setup("new")
	main.cine_layer.add_child(ss)
	var sres := {"n": -1}
	var go_ss := func() -> void:
		sres.n = await ss.run()
	go_ss.call()
	await wait(0.6)
	await window_shot("touch_slots")
	print("[screens] slots: slot='%s' hidden=%s stick blocked=%s" % [tc.slot_mode, tc.hidden_ids, tc.joy_blocked])
	await _touch_tap(sh.to_window((ss.cards[2] as Control).get_global_rect().get_center()), 0.3)
	print("[screens] tap slot 3: sel=%s (want 2) chosen=%s" % [ss.sel, sres.n])
	await _touch_tap(sh.to_window((ss.cards[2] as Control).get_global_rect().get_center()), 0.3)
	print("[screens] tap it again: chosen=%s (want 3) still tappable=%s" % [sres.n, ss.is_in_group("tap_targets")])
	sres.n = -1
	go_ss.call()
	await wait(0.3)
	await _touch_tap(_control("b"), 0.3)
	print("[screens] B on slots: chosen=%s (want 0)" % sres.n)
	ss.queue_free()
	# name entry: letters type on one tap, B erases, Look changes, End accepts
	Game.player_name = ""
	var ne := NameEntry.new()
	main.cine_layer.add_child(ne)
	var nres := {"done": false}
	var go_ne := func() -> void:
		await ne.run()
		nres.done = true
	go_ne.call()
	await wait(0.6)
	print("[screens] name entry: slot='%s' hidden=%s stick blocked=%s" % [tc.slot_mode, tc.hidden_ids, tc.joy_blocked])
	for k in [[0, 0], [2, 1], [2, 2]]:   # A, b, c
		await _touch_tap(sh.to_window((ne.grid[k[0]][k[1]] as Label).global_position + Vector2(2, 3)), 0.2)
	print("[screens] typed: '%s' (want 'Abc')" % ne.name_text)
	await _touch_tap(_control("b"), 0.3)
	print("[screens] B erased: '%s' (want 'Ab')" % ne.name_text)
	var look0 := Game.look
	var look_l: Label = ne.grid[ROWS_N][0]
	await _touch_tap(sh.to_window(look_l.global_position + Vector2(Art.text_width(look_l.text) - 2, 3)), 0.2)
	print("[screens] tap Look >: look %s -> %s" % [look0, Game.look])
	var brows0 := Game.brows
	var brow_l: Label = ne.grid[ROWS_N][1]
	await _touch_tap(sh.to_window(brow_l.global_position + Vector2(Art.text_width(brow_l.text) - 2, 3)), 0.2)
	print("[screens] tap Brows >: brows %s -> %s, label '%s', player spec brows=%s" % [brows0, Game.brows, brow_l.text, Game.player_spec().get("brows")])
	await window_shot("touch_name")
	await _touch_tap(sh.to_window(brow_l.global_position + Vector2(2, 3)), 0.2)
	print("[screens] tap < Brows: brows -> %s" % Game.brows)
	var end_l: Label = ne.grid[ROWS_N][3]
	await _touch_tap(sh.to_window(end_l.global_position + Vector2(4, 3)), 0.3)
	print("[screens] tap End: done=%s name='%s'" % [nres.done, Game.player_name])
	get_tree().quit()


func _process(_d: float) -> void:
	if auto_talk and main.dialog.visible and Engine.get_process_frames() % 9 == 0:
		_send("accept", true)
		_send.call_deferred("accept", false)
	if bot:
		_bot()


# ------------------------------------------------- reachability (v1.7.0) --

func _flood(w, starts: Array) -> Dictionary:
	## Every open floor tile reachable from the start tiles.
	var seen := {}
	var q := []
	for st in starts:
		if not w.solid.has(st):
			seen[st] = true
			q.append(st)
	while not q.is_empty():
		var c: Vector2i = q.pop_back()
		for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nt: Vector2i = c + dv
			if nt.x >= 0 and nt.y >= 0 and nt.x < w.tw and nt.y < w.th and not w.solid.has(nt) and not seen.has(nt):
				seen[nt] = true
				q.append(nt)
	return seen


func _reach_problems(name: String, w, starts: Array) -> Array:
	## Events (grouped: a bed's two-tile area counts once), exits and people
	## that no reachable floor tile stands next to.
	var seen := _flood(w, starts)
	var bad := []
	var near := func(t: Vector2i) -> bool:
		for dv in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
			if seen.has(t + dv):
				return true
		return false
	var done := {}
	for t in w.events:
		if done.has(t):
			continue
		var id := str(w.events[t].get("id", ""))
		# the connected tiles carrying this same event
		var group := [t]
		var gq := [t]
		done[t] = true
		while not gq.is_empty():
			var c: Vector2i = gq.pop_back()
			for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nt: Vector2i = c + dv
				if w.events.has(nt) and not done.has(nt) and str(w.events[nt].get("id", "")) == id:
					done[nt] = true
					group.append(nt)
					gq.append(nt)
		var ok := false
		for g in group:
			if seen.has(g) or near.call(g):
				ok = true
		if not ok:
			bad.append("%s: event %s at %s unreachable" % [name, id, group])
	for ex in w.def.get("exits", []):
		var ok := false
		var r: Rect2i = ex.rect
		for yy in range(r.position.y, r.end.y):
			for xx in range(r.position.x, r.end.x):
				if seen.has(Vector2i(xx, yy)):
					ok = true
		if not ok:
			bad.append("%s: exit to %s unreachable" % [name, ex.get("to", "?")])
	for n: Actor in w.npcs:
		var nt := Vector2i(floori(n.position.x / 16.0), floori(n.position.y / 16.0))
		# up on the stage on purpose: nobody walks up to the announcer
		if str(w.def.id) == "parade" and n.info.get("id", "") == "announcer":
			continue
		if n.visible and not seen.has(nt) and not near.call(nt):
			bad.append("%s: npc %s at %s unreachable" % [name, n.info.get("id", n.info.get("who", "?")), nt])
	print("[mapcheck] %s %dx%d reachable=%d events=%d exits=%d npcs=%d" % [name, w.tw, w.th, seen.size(), w.events.size(),
		w.def.get("exits", []).size(), w.npcs.size()])
	return bad


func _markers_test() -> void:
	## PK_TEST=markers (godot-jrpg-style 7b3): every marker centres on the
	## whole thing it marks. For each story show_marker tile and every hub
	## building's route tile, the expected x is worked out here from the map
	## (the person standing there; the prop sprite on the tile, then the one
	## just above it; the door or stair run on the row or the row above; the
	## exit rect; else the tile centre) and compared with World.marker_x and
	## with the marker sprite show_marker places.
	Game.new_game()
	Game.player_name = "Ari"
	main.fade_rect.color.a = 0.0
	var pr = main.story.prologue
	# [name, map, tile]
	var marks := [
		["home evening (prologue)", func(): pr.evening = true; return pr._house("home"), Vector2i(21, 2)],
		["home_up evening (prologue)", func(): pr.evening = true; return pr._house("home_up"), Vector2i(2, 2)],
		["parade (prologue)", func(): return Maps.parade(), Vector2i(17, 9)],
		["corridor pods (academy)", func(): return Maps.corridor(), Vector2i(26, 3)],
		["launch_wing (endings)", func(): return Maps.launch_wing(), Vector2i(23, 3)],
	]
	Game.chapter = "hub"
	var ids := ["commons"]
	ids.append_array(Building.PARENT.keys())
	for id in ids:
		var mp: Dictionary = main.story.wing.build(id)
		if mp.get("route", null) is Vector2i:
			marks.append(["%s route (hub)" % id, func(): return main.story.wing.build(id), mp.route])
	var bad := []
	var swept := {}
	var fronts := 0
	for m in marks:
		pr.evening = false
		var mp: Dictionary = m[1].call()
		var t: Vector2i = m[2]
		var w = main.load_map(mp, t + Vector2i(0, 2) if not mp.has("entry") else mp.entry[0], 1)
		await wait(0.05)
		var want: float = w.tile_center(t).x
		var what := "tile"
		var found := false
		for a in w.npcs:
			if is_instance_valid(a) and a.visible and Vector2i(floori(a.position.x / World.TILE), floori(a.position.y / World.TILE)) == t:
				want = a.position.x
				what = "person"
				found = true
				break
		for front in [false, true]:
			if found:
				break
			for ps in w.prop_spans:
				var area: Rect2i = ps.area
				if area.has_point(t + Vector2i(0, -1)) if front else (ps.tile == t or area.has_point(t)):
					var sp: Sprite2D = ps.sprite
					var l: float = sp.position.x + sp.offset.x
					var tw: int = sp.texture.get_width()
					want = l + tw * 0.5
					what = "%sprop %dpx wide at x %d..%d" % ["step in front of " if front else "", tw, l, l + tw]
					found = true
					break
		if not found:
			for y in [t.y, t.y - 1]:
				var ch: String = w.char_at(Vector2i(t.x, y))
				if not "DdSvU".contains(ch):
					continue
				var x0 := t.x
				while w.char_at(Vector2i(x0 - 1, y)) == ch:
					x0 -= 1
				var x1 := t.x
				while w.char_at(Vector2i(x1 + 1, y)) == ch:
					x1 += 1
				want = (x0 + x1 + 1) * World.TILE * 0.5
				what = "door/stair tiles %d..%d%s" % [x0, x1, " (row above)" if y != t.y else ""]
				found = true
				break
		if not found:
			for e in mp.get("exits", []):
				var r: Rect2i = e.rect
				if r.has_point(t):
					want = (r.position.x * 2 + r.size.x) * World.TILE * 0.5
					what = "exit %s" % r
					break
		var got: float = w.marker_x(t)
		w.show_marker(t)
		var shown: float = w.marker.position.x
		# a prop sprite is placed a half pixel left of its true middle when
		# its width is odd, so allow that half pixel
		var ok := absf(got - want) <= 0.51 and absf(shown - want) <= 0.51
		print("[markers] %s %s on %s at %s: x %.1f (want %.1f, tile centre %.1f)" % ["ok " if ok else "BAD", m[0], what, t, got, want, w.tile_center(t).x])
		if not ok:
			bad.append(m[0])
		# every prop's step in front (the tile below its footprint's left
		# column), wherever nothing else claims that tile first
		if not swept.has(mp.id):
			swept[mp.id] = true
			for ps in w.prop_spans:
				var area: Rect2i = ps.area
				if area.size == Vector2i.ZERO:
					continue
				var f := Vector2i(area.position.x, area.end.y)
				var claimed := false
				for q in w.prop_spans:
					if q.tile == f or (q.area as Rect2i).has_point(f):
						claimed = true
				for a in w.npcs:
					if is_instance_valid(a) and a.visible and Vector2i(floori(a.position.x / World.TILE), floori(a.position.y / World.TILE)) == f:
						claimed = true
				if claimed:
					continue
				# the first prop above f in prop order is the one marker_x picks
				var first: Dictionary = {}
				for q in w.prop_spans:
					if (q.area as Rect2i).has_point(f + Vector2i(0, -1)):
						first = q
						break
				if first != ps:
					continue
				var sp: Sprite2D = ps.sprite
				var c: float = sp.position.x + sp.offset.x + sp.texture.get_width() * 0.5
				var fx: float = w.marker_x(f)
				fronts += 1
				if absf(fx - c) > 0.51:
					bad.append("%s: step in front of prop at %s" % [mp.id, f])
					print("[markers] BAD %s step in front of the %dpx prop at %s: x %.1f (want %.1f)" % [mp.id, sp.texture.get_width(), f, fx, c])
		await wait(0.3)
		await shot("markers_" + str(m[0]).get_slice(" ", 0))
	pr.evening = false
	print("[markers] %s: %d markers and %d steps in front of props, %d off-centre" % ["PASS" if bad.is_empty() else "FAIL", marks.size(), fronts, bad.size()])


func _mapcheck() -> void:
	## PK_TEST=mapcheck: every field map outside the hub building (that is
	## buildcheck), in each of its variants, from where the story puts you.
	## Not here: hall and briefing, where you stay seated in your row for
	## the whole scene and never walk.
	Game.new_game()
	Game.player_name = "Ari"
	main.fade_rect.color.a = 0.0
	var pr = main.story.prologue
	var maps := [
		["home", func(): return Maps.home(), Vector2i(5, 9)],
		["home_evening", func(): pr.evening = true; return pr._house("home"), Vector2i(7, 8)],
		["home_up_evening", func(): pr.evening = true; return pr._house("home_up"), Vector2i(4, 9)],
		["block7_evening", func(): return Maps.block7("evening"), Vector2i(9, 3)],
		["block7_dawn", func(): return Maps.block7("dawn"), Vector2i(9, 3)],
		["parade", func(): return Maps.parade(), Vector2i(23, 10)],
		["corridor", func(): return Maps.corridor(), Vector2i(2, 4)],
		["waiting", func(): return Maps.waiting(), Vector2i(5, 5)],
		["recovery", func(): return Maps.recovery(), Vector2i(7, 5)],
		["midas_home", func(): return Maps.midas_home(), Vector2i(10, 7)],
		["launch_wing", func(): return Maps.launch_wing(), Vector2i(2, 3)],
	]
	var bad := []
	for m in maps:
		pr.evening = false
		var mp: Dictionary = m[1].call()
		var w = main.load_map(mp, m[2], 1)
		await wait(0.05)
		var starts := [m[2] as Vector2i]
		if w.solid.has(m[2]):
			bad.append("%s: start tile %s is solid" % [m[0], m[2]])
		# arrivals from this map's exits must land on open floor of their map
		for ex in mp.get("exits", []):
			if ex.has("tile") and ex.get("to", "") == mp.id:
				starts.append(ex.tile)
		bad.append_array(_reach_problems(m[0], w, starts))
	# the stairs and front door land on open floor on the other side
	pr.evening = true
	for pair in [["home", "home_up"], ["home_up", "home"], ["home", "block7"]]:
		var mp: Dictionary = pr._house(pair[0])
		for ex in mp.get("exits", []):
			if ex.get("to", "") != pair[1]:
				continue
			var dest: Dictionary = Maps.block7("evening") if pair[1] == "block7" else pr._house(pair[1])
			var w = main.load_map(dest, ex.tile, ex.get("dir", 0))
			await wait(0.05)
			if w.solid.has(ex.tile):
				bad.append("%s -> %s: arrival %s is solid" % [pair[0], pair[1], ex.tile])
			for e2 in dest.get("exits", []):
				if (e2.rect as Rect2i).has_point(ex.tile):
					bad.append("%s -> %s: arrival %s is on an exit" % [pair[0], pair[1], ex.tile])
	pr.evening = false
	# the windows at home, used for real: walk up, press OK, read the line
	auto_talk = false
	for use in [["home", Maps.home(), Vector2i(18, 5), Vector2i(18, 1)], ["home_up", pr._house("home_up"), Vector2i(10, 9), Vector2i(10, 1)]]:
		main.load_map(use[1], use[2], 1)
		await wait(0.3)
		var used: bool = await auto_use("window", use[3])
		await wait(1.2)
		var shown: bool = main.dialog.visible
		await shot("mapcheck_window_" + use[0])
		if not used or not shown:
			bad.append("%s: the window can't be used (pressed=%s, line shown=%s)" % [use[0], used, shown])
		main.dialog.close()
		await _field_free(10.0)
	auto_talk = true
	print("[mapcheck] %d maps, %d problems" % [maps.size(), bad.size()])
	for b in bad:
		print("[mapcheck] BAD ", b)


func auto_use(id: String, near: Vector2i = Vector2i(-1, -1)) -> bool:
	## Uses an event the way a player does: walks up to it over open floor,
	## faces it and sends a real accept press. push_errors if no floor tile
	## faces it, or the press doesn't start it (the field never locks).
	## near: only that event's tiles within a tile of it (one of two windows).
	var w = main.world
	var targets := {}
	for t in w.events:
		if str(w.events[t].get("id", "")) == id and (near.x < 0 or maxi(absi(t.x - near.x), absi(t.y - near.y)) <= 1):
			targets[t] = true
	if targets.is_empty():
		push_error("auto_use: no event %s on %s" % [id, w.def.id])
		return false
	var p: Vector2 = w.player.position
	var start := Vector2i(floori(p.x / 16.0), floori((p.y - 3) / 16.0))
	# breadth-first to the nearest floor tile with the event in front of it
	var from := {start: start}
	var q := [start]
	var goal := Vector2i(-1, -1)
	var face := 0
	var dirs := [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]
	while not q.is_empty() and goal.x < 0:
		var c: Vector2i = q.pop_front()
		for k in 4:
			if targets.has(c + dirs[k]):
				goal = c
				face = k
				break
		if goal.x >= 0:
			break
		for dv in dirs:
			var nt: Vector2i = c + dv
			if nt.x >= 0 and nt.y >= 0 and nt.x < w.tw and nt.y < w.th and not w.solid.has(nt) and not from.has(nt):
				from[nt] = c
				q.append(nt)
	if goal.x < 0:
		push_error("auto_use: event %s on %s can't be reached from %s" % [id, w.def.id, start])
		return false
	var path := []
	var c2 := goal
	while c2 != start:
		path.push_front(w.tile_center(c2))
		c2 = from[c2]
	w.busy = true
	await w.player.walk_to(path, 70.0)
	w.player.scripted = false
	w.player.moving = false
	w.player.face(face)
	w.busy = false
	await wait(0.1)
	_send("accept", true)
	await get_tree().process_frame
	await get_tree().process_frame
	_send("accept", false)
	var started: bool = not is_instance_valid(w) or w.busy or main.world != w
	if not started:
		push_error("auto_use: OK at %s facing %d didn't start %s on %s" % [goal, face, id, w.def.id])
	return started


func _field_free(limit: float = 40.0) -> bool:
	## Waits until the player can walk (no scene, talk or fade running).
	var t := 0.0
	while t < limit:
		var w = main.world
		if w != null and is_instance_valid(w) and not w.busy and main.story.active == 0 and main.fade_rect.color.a < 0.05:
			return true
		await wait(0.25)
		t += 0.25
	return false


func _quit_and_load(n: int) -> void:
	## As if the game were closed and the slot loaded from the title.
	main.dialog.close()
	for c in main.cine_layer.get_children():
		c.queue_free()
	if main.world:
		main.world.queue_free()
		main.world = null
	Game.location = {}
	Game.load_slot(n)
	main.fade_rect.color.a = 1.0
	main.story.begin(Game.chapter)
	await wait(0.2)


func _resume_check(tag: String, want: Dictionary) -> void:
	var ok := await _field_free(20.0)
	var w = main.world
	var got_pos: Vector2 = w.player.position if w else Vector2.ZERO
	var same := w != null and str(w.def.id) == str(want.map) and got_pos.distance_to(Vector2(want.x, want.y)) < 0.5 and int(w.player.dir) == int(want.dir)
	print("[resume] %s: %s free=%s map=%s pos=%s dir=%s (want %s %s %s)" % [tag, "PASS" if same and ok else "FAIL", ok,
		w.def.id if w else "-", got_pos, w.player.dir if w else -1, want.map, Vector2(want.x, want.y), want.dir])
	await shot("resume_" + tag)


func _resume_test() -> void:
	## PK_TEST=resume: saves in the field come back on the same spot.
	auto_talk = true
	# 1. the Commons between missions: walk somewhere, face left, save
	Game.player_name = "Ari"
	Game.start_new_game(1, false)
	Game.chapter = "hub"
	Game.mark_completed("terra_virex", 1)
	main.story.begin("hub")
	print("[resume] hub free=", await _field_free())
	var count := int(Game.story.interval_count)
	await hold("left", 0.7)
	await hold("down", 0.3)
	await tap("left", 0.05)
	await wait(0.3)
	# Save from the pilot menu, as a player would
	auto_talk = false
	await tap("cancel", 0.6)
	await tap("down", 0.2)
	await tap("accept", 1.2)
	await shot("resume_saved_msg")
	auto_talk = true
	await wait(1.0)
	await tap("cancel", 0.6)
	await _field_free()
	var want: Dictionary = Game.location.duplicate()
	print("[resume] saved location=", want, " slot info where=", Game.slot_info(1).get("where", ""))
	# a save in the middle of a scene keeps that spot
	main.world.busy = true
	main.world.player.position += Vector2(32, 0)
	Game.save()
	print("[resume] busy save kept spot: ", "PASS" if Game.location.x == want.x else "FAIL")
	main.world.busy = false
	await _quit_and_load(1)
	await _resume_check("hub", want)
	print("[resume] no intro replay (interval_count %d -> %d): %s" % [count, int(Game.story.interval_count), "PASS" if count == int(Game.story.interval_count) else "FAIL"])
	# 2. through a door to another part of the building, then save there
	await main.story.exit({"to": "concourse"})
	print("[resume] concourse free=", await _field_free(), " map=", main.world.def.id)
	await hold("up", 0.5)
	await tap("right", 0.05)
	await wait(0.2)
	Game.save()
	want = Game.location.duplicate()
	await _quit_and_load(1)
	await _resume_check("concourse", want)
	# 3. a save from before this feature (no location): the chapter start
	var f := FileAccess.open(Game.slot_path(1), FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	f.close()
	d.erase("location")
	f = FileAccess.open(Game.slot_path(1), FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	await _quit_and_load(1)
	await _field_free()
	print("[resume] legacy save -> %s at %s: %s" % [main.world.def.id, main.world.player.position,
		"PASS" if str(main.world.def.id) == "commons" else "FAIL"])
	# 4. the prologue evening, upstairs
	Game.start_new_game(2, false)
	main.story.prologue.evening = false
	main.story.prologue._evening()
	await _field_free()
	await main.story.prologue.exit({"to": "home_up", "tile": Vector2i(20, 3), "dir": 0})
	await _field_free()
	await hold("down", 0.3)
	await tap("left", 0.05)
	Game.save()
	want = Game.location.duplicate()
	await _quit_and_load(2)
	await _resume_check("evening", want)
	# 5. the academy's pairing wing
	Game.start_new_game(3, false)
	Game.chapter = "academy"
	main.story.academy.pods()
	await _field_free()
	await hold("right", 0.8)
	await tap("up", 0.05)
	Game.save()
	want = Game.location.duplicate()
	await _quit_and_load(3)
	await _resume_check("pods", want)
	# 6. the slot picker says where each save is
	if main.world:
		main.world.queue_free()
		main.world = null
	var ss := SlotScreen.new()
	ss.setup("load")
	main.cine_layer.add_child(ss)
	main.fade_rect.color.a = 0.0
	await wait(1.0)
	await shot("resume_slots")


func _bot() -> void:
	for c in main.mission_layer.get_children():
		if not (c is Mission):
			continue
		var m: Mission = c
		if OS.get_environment("PK_GOD") != "" and m.alive:
			m.hp = 5.0
		if not m.running:
			# confirm the result screen, win or lose (a defeat used to stall here)
			if (m.finished or not m.alive) and Engine.get_process_frames() % 20 == 0:
				_send("accept", true)
				_send.call_deferred("accept", false)
			return
		var best = null
		var best_d := INF
		for s in m.shots:
			var d: float = s.lp.distance_to(m.CENTER)
			if d < 120.0 and d < best_d:
				best_d = d
				best = {"lp": s.lp, "rock": true}
		for th in m.threats:
			if not th.can_be_hit() or th.is_cover():
				continue
			var d: float = th.lp.distance_to(m.CENTER) * (0.6 if th.is_asteroid else 1.0)
			if d < best_d:
				best_d = d
				best = {"lp": th.lead_point(m.CENTER, float(m.wstat.speed)), "rock": th.is_asteroid}
		if best == null:
			if m.lessons and m.lessons.marker() != Vector2.ZERO:
				m._aim_mode = "key"
				m.facing = m.lessons.marker()
			return
		var to: Vector2 = (best.lp - m.CENTER).normalized()
		if best.rock:
			# block toward the middle of everything blockable that's close,
			# weighted to the nearest (a wall of rocks, not just one of them)
			var sum := Vector2.ZERO
			for s in m.shots:
				var d: float = s.lp.distance_to(m.CENTER)
				if d < 170.0:
					sum += (s.lp - m.CENTER).normalized() / maxf(20.0, d)
			for th in m.threats:
				if th.is_asteroid and not th.is_cover():
					var d: float = th.lp.distance_to(m.CENTER)
					if d < 170.0:
						sum += (th.lp - m.CENTER).normalized() / maxf(20.0, d)
			if sum.length() > 0.0001:
				to = sum.normalized()
		# "key" aim with no keys held leaves facing alone ("mouse" aim would
		# snap it back to the cursor every frame and undo the block)
		m._aim_mode = "key"
		m.facing = -to if best.rock else to
		if not best.rock:
			m._try_fire(true)
		else:
			# back to the rocks: still shoot whatever the front is facing
			for th in m.threats:
				if not th.is_asteroid and th.can_be_hit() and (th.lead_point(m.CENTER, float(m.wstat.speed)) - m.CENTER).normalized().dot(m.facing) > 0.97:
					m._try_fire(true)
					break


# ---------------------------------------------------------- levelcheck ---

func _levelcheck() -> void:
	## Plays levels with the standard kit (no upgrades, basic shot) using the
	## bot and prints one result line per level. PK_LEVEL=<id>|<substring>|all
	## (default all); PK_SPEED=<n> runs the game n times faster (times are
	## still reported in game seconds); PK_LIMIT=<s> gives up on a level after
	## s game seconds (default 300). Sped up with several games running, long
	## frames make shots skip targets: confirm a LOSE at speed 1. Pair with tools/level_report.py, which
	## checks the timelines without playing them.
	Game.testing = true
	Game.player_name = "Ari"
	Game.chapter = "hub"
	auto_talk = false
	Game.story.upgrades = {"cooldown": 0, "armor": 0, "missile": 0}
	Game.story.specials = []
	Game.story.weapons = ["basic"]
	Game.story.weapon = "basic"
	Game.story.stripped = false
	var want := OS.get_environment("PK_LEVEL")
	var ids := []
	for f in DirAccess.get_files_at("res://data/missions"):
		var id := f.get_basename()
		if f.ends_with(".json") and (want == "" or want == "all" or id == want or id.contains(want)):
			ids.append(id)
	ids.sort()
	var speed := maxf(1.0, float(OS.get_environment("PK_SPEED"))) if OS.get_environment("PK_SPEED") != "" else 1.0
	var limit := float(OS.get_environment("PK_LIMIT")) if OS.get_environment("PK_LIMIT") != "" else 300.0
	var rows := []
	main.fade_rect.color.a = 0.0
	for id in ids:
		bot = true
		Engine.time_scale = speed
		main.start_mission(id, false, false)
		var m: Mission = null
		while m == null:
			await get_tree().process_frame
			var n: int = main.mission_layer.get_child_count()
			if n > 0:
				m = main.mission_layer.get_child(n - 1)
		while not m.running:
			await get_tree().process_frame
		# the mission sets its own speed as it starts; the bot run's wins
		Game.dev_speed = speed
		Engine.time_scale = speed
		if OS.get_environment("PK_FROM") != "":
			# PK_FROM=<s>: skip the timeline up to s (for filming one moment)
			m.level_t = float(OS.get_environment("PK_FROM"))
			while m.t_index < m.timeline.size() and float(m.timeline[m.t_index].get("time", 0.0)) < m.level_t:
				m.t_index += 1
			m._pilot_script = m._pilot_script.filter(func(c): return c.t >= m.level_t)
		var t0 := Time.get_ticks_msec()
		var game_t := 0.0
		var outcome := ""
		var seen_hits := 0
		var verbose := OS.get_environment("PK_VERBOSE") != ""
		# dead time: the field empty while the level (not a boss intro) runs;
		# gaps of 2 s or more are listed with when they started
		var idle := 0.0
		var idle_run := 0.0
		var gaps := []
		while outcome == "":
			await get_tree().process_frame
			game_t += get_process_delta_time()
			if m.running and m.threats.is_empty() and m.shots.is_empty():
				idle += get_process_delta_time()
				idle_run += get_process_delta_time()
			else:
				if idle_run >= 2.0:
					gaps.append("%.0f@%.0f" % [idle_run, game_t - idle_run])
				idle_run = 0.0
			if verbose and m.hits_taken > seen_hits:
				# what was closest to the planet when it was hit, and where the bot faced
				seen_hits = m.hits_taken
				var near := []
				for th in m.threats:
					near.append([th.lp.distance_to(m.CENTER), "%s@%d" % [th.drone_type if not th.is_asteroid else "rock", int(rad_to_deg((th.lp - m.CENTER).angle()) + 450) % 360]])
				for sh in m.shots:
					near.append([sh.lp.distance_to(m.CENTER), "shot@%d" % (int(rad_to_deg((sh.lp - m.CENTER).angle()) + 450) % 360)])
				near.sort_custom(func(a, b): return a[0] < b[0])
				print("[levelcheck]   hit %d at %.1fs (level_t %.1f) facing %d, nearest: %s" % [seen_hits, game_t, m.level_t,
					int(rad_to_deg(m.facing.angle()) + 450) % 360, ", ".join(near.slice(0, 3).map(func(x): return "%s d%d" % [x[1], int(x[0])]))])
			if m.finished:
				outcome = "WIN"
			elif not m.alive:
				outcome = "LOSE"
			elif game_t > limit:
				outcome = "TIMEOUT"
		var line := "[levelcheck] %-26s %-7s %6.1fs  hits %2d  hp %d/%d  idle %4.1fs  real %.0fs  gaps %s" % [id, outcome, game_t,
			m.hits_taken, int(m.hp), int(m.MAX_HP), idle, (Time.get_ticks_msec() - t0) / 1000.0, " ".join(gaps)]
		print(line)
		rows.append(line)
		if outcome == "TIMEOUT":
			m.alive = false
			m.running = false
			m._finish("retreat")
		# the bot confirms the result screen; wait for the mission to go
		while is_instance_valid(m) and not m.is_queued_for_deletion():
			await get_tree().process_frame
		Engine.time_scale = 1.0
		Game.dev_speed = 1.0
		await wait(0.5)
	bot = false
	print("[levelcheck] ---- summary (standard kit, speed x%.0f) ----" % speed)
	for r in rows:
		print(r)


func _traffic() -> void:
	## Cross traffic rules (Threat behavior_type "flyby"): belts and strafers
	## pass the planet, never touch it and leave without scoring; a drifting
	## rock stops bolts, missiles' aim and enemy shots but not the beam; a
	## strafer fires, patrols its passes, and a led keyboard shot hits it.
	auto_talk = false
	Game.testing = true
	Game.story.weapons = ["basic", "beam"]
	Game.story.weapon = "basic"
	main.start_mission("terra_virex_level_01", true, false)
	await wait(1.0)
	var m: Mission = main.mission_layer.get_child(0)
	while not m.running:
		await get_tree().process_frame
	m.timeline = []
	m.triggers = [{"id": "never", "trigger": {"type": "none"}}]
	m._aim_mode = "key"
	m.facing = Vector2.DOWN
	# a drone parked far off so an empty arena never ends the mission
	m._spawn({"enemy_type": "drone_basic", "spawn_side": "south", "move_speed": 0.0})
	var add := func(kind: String, deg: float, dist: float, extra: Dictionary = {}) -> Threat:
		var e := {"enemy_type": kind, "spawn_side": "pass", "degrees": deg, "pass_dist": dist}
		e.merge(extra)
		m._spawn(e)
		return m.threats[m.threats.size() - 1]
	# every rock, incoming or drifting, turns right round while in view
	var full := true
	for k in 20:
		var turner: Threat
		if k % 2 == 0:
			turner = add.call("asteroid_drift", 0, 105.0)
		else:
			m._spawn({"enemy_type": "asteroid" if k % 4 == 1 else "asteroid_slow", "spawn_side": "north"})
			turner = m.threats[m.threats.size() - 1]
		var view := (480.0 if turner.is_cover() else 240.0) / turner.move_speed
		full = full and absf(turner._rock_spin) * view >= ArtMission.HAZARD_FRAMES
		m.remove_threat(turner, false)
	pcheck("traffic: every rock makes a full turn on screen", full)
	Engine.time_scale = 4.0
	# every side, both ways: starts outside, never comes close, leaves
	var watch := []
	for k in 12:
		var kind := "asteroid_drift" if k % 2 == 0 else "strafer_drone"
		var want := 105.0 if k % 2 == 0 else 178.0
		var th: Threat = add.call(kind, k * 30.0, want, {"sense": 1 if k % 4 < 2 else -1})
		th.fire_every = 0.0
		watch.append({"th": th, "want": want, "near": INF, "out": not Rect2(0, 0, 480, 480).has_point(th.lp)})
	var score := m.score
	var hits := m.hits_taken
	for i in 4000:
		var left := 0
		for w in watch:
			if is_instance_valid(w.th) and m.threats.has(w.th):
				w.near = minf(w.near, w.th.lp.distance_to(m.CENTER))
				left += 1
		if left == 0:
			break
		await get_tree().process_frame
	pcheck("traffic: every line starts outside the arena", watch.all(func(w): return w.out))
	pcheck("traffic: nearest approach is pass_dist", watch.all(func(w): return absf(w.near - w.want) < 4.0))
	pcheck("traffic: all of them leave", watch.all(func(w): return not is_instance_valid(w.th) or not m.threats.has(w.th)))
	pcheck("traffic: leaving scores nothing and hurts nobody", m.score == score and m.hits_taken == hits)
	Engine.time_scale = 1.0
	# a rock straight above the planet
	var rock: Threat = add.call("asteroid_drift", 0, 105.0, {"move_speed": 0.001})
	rock.lp = m.CENTER + Vector2(0, -105)
	var ship: Threat = add.call("strafer_drone", 0, 178.0, {"move_speed": 0.001})
	ship.lp = m.CENTER + Vector2(0, -178)
	ship.fire_every = 0.0
	m.facing = Vector2.UP
	m._fire_cd = 0.0
	m._try_fire()
	await wait(0.7)
	pcheck("traffic: a rock stops the player's shot", ship.hp == ship.max_hp and m.bolts.is_empty())
	pcheck("traffic: missiles never chase a rock", m._nearest_threat(rock.lp) != rock)
	hits = m.hits_taken
	var blocked := m.block_count
	m.spawn_enemy_shot(ship.lp, Vector2.DOWN, 220.0, 1.0, 7.0, "circle", "drone_spark")
	await wait(1.2)
	pcheck("traffic: a rock stops the enemy's shot", m.shots.is_empty() and m.hits_taken == hits and m.block_count == blocked)
	m.lo.weapon = "beam"
	m._fire_cd = 0.0
	m._try_fire()
	await wait(0.4)
	pcheck("traffic: the beam goes through the rock", ship.hp < ship.max_hp)
	m.beam = {}
	m.lo.weapon = "basic"
	m.remove_threat(rock, false)
	m.remove_threat(ship, false)
	# keyboard aim, 8 ways: a ship crossing overhead is led and hit
	for dirs in [1, -1]:
		var s2: Threat = add.call("strafer_drone", 0, 178.0, {"sense": dirs})
		s2.fire_every = 0.0
		s2.lp = m.CENTER + Vector2(-40.0 * dirs, -178)
		m._fire_cd = 0.0
		m._try_fire()
		await wait(0.6)
		pcheck("traffic: aim assist leads a ship flying %s" % ("right" if dirs > 0 else "left"), s2.hp < s2.max_hp)
		m.remove_threat(s2, false)
	# a patrol: turns back, faces its way, fires, then goes
	m.facing = Vector2.DOWN
	var pat: Threat = add.call("strafer_drone", 0, 178.0, {"passes": 3})
	var turns := 0
	var dir0 := pat.pass_dir
	var shots := 0
	var had := 0
	var near := INF
	var inside := true
	Engine.time_scale = 3.0
	for i in 6000:
		if not is_instance_valid(pat) or not m.threats.has(pat):
			break
		if pat.pass_dir != dir0:
			turns += 1
			dir0 = pat.pass_dir
			inside = inside and Rect2(0, 0, 480, 480).has_point(pat.lp)
		if m.shots.size() > had:
			shots += 1
		had = m.shots.size()
		near = minf(near, pat.lp.distance_to(m.CENTER))
		await get_tree().process_frame
	Engine.time_scale = 1.0
	pcheck("traffic: a patrol turns inside the arena (%d turns), fires (%d) and leaves" % [turns, shots], turns == 2 and inside and shots >= 5 and not m.threats.has(pat))
	pcheck("traffic: a patrol keeps its distance", near > 170.0)
	print("[traffic] %s" % ("ALL PASS" if pad_fails.is_empty() else "FAILED: %s" % ", ".join(pad_fails)))


func _enemysheet(planet: String) -> void:
	## One row per base enemy id: its planet name (or the base id) and, when
	## a roster changes it, "<- base id"; then 16 cells: look octants 0-7 on
	## frame 0, then 0-7 on frame 1 (hazards: variants 0-3, each at four quarter turns). An
	## enemy with tell_art gets a row for its wind-up art, one with bank_art
	## a row for each banked art.
	const CELL := 30
	const LABEL_W := 96
	var key: String = Data.PLANET_INFO.get(planet, {}).get("tex", "green_planet")
	var rows := []
	var tuned := 0
	for kind in Mission.enemy_configs().keys():
		var cfg := Mission.enemy_config(kind, "" if planet == "base" else planet)
		var rostered: bool = planet != "base" and Mission.enemy_rosters().get(planet, {}).has(kind)
		tuned += int(rostered)
		var rock := bool(cfg.get("is_asteroid", false))
		var art := str(cfg.get("art", "asteroid" if rock else ("spiral_drone" if str(cfg.get("behavior_type", "")) == "spiral" else str(cfg.get("drone_type", kind)))))
		if art == "spiral_drone" and int(cfg.get("spiral_turn_direction", 1)) < 0:
			art = "spiral_drone_ccw"
		var d := ArtMission.sprite_size("asteroid" if rock else art, float(cfg.get("size", 22.0)))
		rows.append({"name": str(cfg.get("name", kind)), "sub": ("<- " + kind) if rostered else "", "rostered": rostered, "art": art, "rock": rock, "d": d, "gun": str(cfg.get("gun_art", ""))})
		if str(cfg.get("tell_art", "")) != "":
			rows.append({"name": "  (wind-up)", "sub": "", "rostered": rostered, "art": str(cfg.tell_art), "rock": rock, "d": d})
		if str(cfg.get("recoil_art", "")) != "":
			rows.append({"name": "  (recoil)", "sub": "", "rostered": rostered, "art": str(cfg.recoil_art), "rock": rock, "d": d})
		if str(cfg.get("bank_art", "")) != "":
			rows.append({"name": "  (banking +)", "sub": "", "rostered": rostered, "art": str(cfg.bank_art) + "_p", "rock": rock, "d": d})
			rows.append({"name": "  (banking -)", "sub": "", "rostered": rostered, "art": str(cfg.bank_art) + "_n", "rock": rock, "d": d})
	var w := LABEL_W + CELL * 16
	var h := 14 + CELL * rows.size()
	var vp := SubViewport.new()
	vp.size = Vector2i(w, h)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var bg := TextureRect.new()
	bg.texture = Art.space(w, h, key)
	vp.add_child(bg)
	var title := Art.shadow_label("%s  (%s)" % [planet.to_upper(), "data/enemies.json" if planet == "base" else "roster + base"], Pal.LEMON)
	title.position = Vector2(4, 1)
	vp.add_child(title)
	for i in rows.size():
		var row: Dictionary = rows[i]
		var y := 14 + i * CELL
		var name_l := Art.shadow_label(row.name, Pal.WHITE if row.rostered else Pal.STONE)
		name_l.position = Vector2(4, y + 4)
		vp.add_child(name_l)
		if row.sub != "":
			var base_l := Art.shadow_label(row.sub, Pal.SYNC)
			base_l.position = Vector2(4, y + 15)
			vp.add_child(base_l)
		for c in 16:
			var spr := Sprite2D.new()
			spr.texture = Art.hazard(row.art, row.d, c / 4, c % 4 * ArtMission.HAZARD_FRAMES / 4) if row.rock else Art.drone(row.art, row.d, int(c * 22.5), c % 2)
			spr.position = Vector2(LABEL_W + c * CELL + CELL / 2, y + CELL / 2)
			vp.add_child(spr)
			if str(row.get("gun", "")) != "":
				# a turret over the hull, a quarter turn off it; winding up on frame 1
				var gun := Sprite2D.new()
				gun.texture = Art.drone(str(row.gun) + ("_charge" if c >= 8 else ""), row.d, posmod(int(c * 22.5) + 90, 360), c % 2)
				gun.position = spr.position
				vp.add_child(gun)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.resize(w * 3, h * 3, Image.INTERPOLATE_NEAREST)
	var path := "%s/enemies_%s.png" % [out, planet]
	img.save_png(path)
	print("[enemysheet] %s: %d kinds, %d from the roster -> %s" % [planet, Mission.enemy_configs().size(), tuned, path])
	vp.queue_free()


func _run(scenario: String) -> void:
	print("autotest ", scenario, " -> ", out)
	if scenario == "trailer":
		await _trailer(OS.get_environment("PK_SEG"))
		return
	if scenario == "itchshot":
		await _itchshot()
		return
	if scenario == "splash":
		# the studio card at 0.5 s steps, then the title fading in after it
		auto_talk = false
		var t0 := Time.get_ticks_msec()
		var done := {"v": false}
		var go := func() -> void:
			await main.company_splash()
			done.v = true
		go.call()
		for i in 12:
			await wait(0.5)
			await shot("splash_%02d" % i)
		print("[splash] finished on its own=%s after %.1fs, screen black=%s" % [done.v, (Time.get_ticks_msec() - t0) / 1000.0, main.fade_rect.color.a > 0.99])
		main.title()
		await wait(1.5)
		await shot("splash_then_title")
		# skipping: press Z partway through; it must end the same way
		main.cine_layer.get_child(main.cine_layer.get_child_count() - 1).queue_free()
		done.v = false
		var t1 := Time.get_ticks_msec()
		go.call()
		await wait(1.0)
		await tap("accept", 0.1)
		for i in 60:
			if done.v:
				break
			await wait(0.05)
		print("[splash] skipped=%s in %.1fs, screen black=%s, splash freed=%s" % [done.v, (Time.get_ticks_msec() - t1) / 1000.0, main.fade_rect.color.a > 0.99,
			main.cine_layer.get_children().filter(func(c): return c is CompanySplash and not c.is_queued_for_deletion()).is_empty()])
		get_tree().quit()
		return
	if scenario == "touch_screens":
		await _touch_screens()
		return
	if scenario == "touch":
		await _touch_test()
		return
	if scenario == "touch_mg":
		await _touch_mg()
		return
	match scenario:
		"edition":
			# Build tags (PK_DEMO / PK_STORE stand in for export tags in debug
			# runs) and the edition/store stamp on a slot save.
			print("[edition] demo=%s edition=%s store='%s' describe=%s debug=%s" % [Build.is_demo(), Build.edition(), Build.store(), Build.describe(), OS.is_debug_build()])
			Game.in_story = true
			Game.slot = 3
			Game.player_name = "EDITION"
			Game.save()
			var d = JSON.parse_string(FileAccess.get_file_as_string(Game.slot_path(3)))
			print("[edition] slot stamp edition=%s store='%s'" % [d.get("edition"), d.get("store")])
			print("[edition] slot reloads=%s name=%s" % [Game.load_slot(3), Game.player_name])
			print("[edition] user dir=%s" % OS.get_user_data_dir())
			get_tree().quit()
		"demo":
			await _demo_test()
		"access":
			await _access_test()
		"rebind":
			await _rebind_test()
		"padplay":
			await _padplay()
		"prompts":
			# control_scheme_prompts: a sheet of every glyph, the same hints in
			# each scheme, live switching from real input events, and the real
			# screens with a pad.
			auto_talk = false
			Game.testing = true
			var sheet := ColorRect.new()
			sheet.color = Pal.INK
			sheet.size = Vector2(320, 180)
			main.ui.add_child(sheet)
			var all := Glyphs.all().keys()
			var line := ""
			var y := 2
			for ch in all:
				line += ch + " "
				if Art.text_width(line) > 300:
					var l := Art.label(line, Pal.TEXT)
					l.position = Vector2(4, y)
					sheet.add_child(l)
					line = ""
					y += 11
			var last := Art.label(line, Pal.TEXT)
			last.position = Vector2(4, y)
			sheet.add_child(last)
			await shot("prompts_glyphs")
			sheet.queue_free()
			var hints := ["{accept} select   {cancel} back   {pause} pause   {run} run", "{move} choose   {leftright} change   {updown}", "{up} higher   {down} lower   {click} fire"]
			for sc in [["keys", "generic"], ["pad", "xbox"], ["pad", "ps"], ["pad", "switch"], ["pad", "deck"], ["touch", "generic"]]:
				Prompts.set_scheme_for_test(sc[0], sc[1])
				var box := ColorRect.new()
				box.color = Pal.INK
				box.size = Vector2(320, 180)
				main.ui.add_child(box)
				var head := Art.label("%s / %s" % sc, Pal.SYNC)
				head.position = Vector2(6, 4)
				box.add_child(head)
				for i in hints.size():
					var hl := Art.label(Prompts.text(hints[i], "(touch line)"), Pal.TEXT)
					hl.position = Vector2(6, 20 + i * 12)
					box.add_child(hl)
				var pl := Art.label(Prompts.press("to continue"), Pal.TEXT)
				pl.position = Vector2(6, 60)
				box.add_child(pl)
				var cl := PilotStatus.controls_lines()
				for i in cl.size():
					var cll := Art.label(str(cl[i]).substr(0, 64), Pal.TEXT_DIM)
					cll.position = Vector2(6, 80 + i * 12)
					box.add_child(cll)
				await shot("prompts_%s_%s" % sc)
				box.queue_free()
			# live: a watched label follows real input events
			Prompts.set_scheme_for_test("keys")
			var watched := Art.label("", Pal.TEXT)
			main.ui.add_child(watched)
			Prompts.watch(watched, "{accept} select", "Tap to select", 160)
			var seen := [watched.text]
			var jb := InputEventJoypadButton.new()
			jb.button_index = JOY_BUTTON_A
			jb.pressed = true
			Input.parse_input_event(jb)
			await get_tree().process_frame
			seen.append(watched.text)
			var st := InputEventScreenTouch.new()
			st.pressed = true
			st.position = Vector2(10, 10)
			Input.parse_input_event(st)
			await get_tree().process_frame
			seen.append(watched.text)
			var k := InputEventKey.new()
			k.physical_keycode = KEY_SPACE
			k.pressed = true
			Input.parse_input_event(k)
			await get_tree().process_frame
			seen.append(watched.text)
			print("[prompts] keys->pad->touch->keys: ", seen.map(func(t): return t.to_utf8_buffer().hex_encode() if t.unicode_at(0) >= 0xE000 else t), " schemes ok=", Prompts.scheme == "keys")
			watched.queue_free()
			# the starmap's help line fits between its header and the screen edge
			# in every scheme
			var smp := StarMap.new()
			main.cine_layer.add_child(smp)
			smp.setup(true, false)
			for sc in [["keys", "generic"], ["pad", "xbox"], ["pad", "ps"], ["pad", "switch"], ["touch", "generic"]]:
				Prompts.set_scheme_for_test(sc[0], sc[1])
				await get_tree().process_frame
				await get_tree().process_frame
				var right: float = smp.help.position.x + Art.text_width(smp.help.text)
				pcheck("starmap help fits (%s/%s: %d..%d)" % [sc[0], sc[1], smp.help.position.x, right], right <= 318.0 and smp.help.position.x >= StarMap.HELP_LEFT - 1)
			Prompts.set_scheme_for_test("keys")
			await wait(0.3)
			await shot("prompts_starmap_keys")
			smp.queue_free()
			# real screens with a pad: starmap, options, name entry, mission HUD
			Prompts.set_scheme_for_test("pad", "ps")
			main.fade_rect.color.a = 0.0
			main.load_map(Maps.commons(), Vector2i(6, 12), 1)
			var o := OptionsScreen.new()
			main.ui.add_child(o)
			await wait(0.5)
			await shot("prompts_options_ps")
			o.queue_free()
			Prompts.set_scheme_for_test("pad", "xbox")
			main.start_mission("terra_virex_level_01", false, false)
			await wait(3.0)
			await shot("prompts_mission_xbox")
			Prompts.set_scheme_for_test("keys")
			await wait(0.3)
			await shot("prompts_mission_keys")
			get_tree().quit()
		"display":
			# desktop_display_options: the Display page, every setting live,
			# Steam Deck / ultrawide letterboxing, focus pause, and (second run
			# with PK_DISP_PHASE=check and the same PK_SAVE_DIR) relaunch.
			auto_talk = false
			var st := func(tag: String) -> void:
				print("[display] %s: mode=%d win=%s scale=%s vsync=%d max_fps=%d settings=%s" % [tag, DisplayServer.window_get_mode(), DisplayServer.window_get_size(), Game.shell.game_scale, DisplayServer.window_get_vsync_mode(), Engine.max_fps,
					{"fs": Game.settings.fullscreen, "kind": Game.settings.fs_kind, "ws": Game.settings.window_scale, "sc": Game.settings.scaling, "b": Game.settings.borders, "v": Game.settings.vsync, "f": Game.settings.fps_cap, "u": Game.settings.unfocused}])
			if OS.get_environment("PK_DISP_PHASE") == "check":
				await wait(1.5)
				st.call("after relaunch")
				get_tree().quit()
				return
			st.call("start")
			print("[display] max_scale=%d" % Display.max_scale())
			for w in [Vector2(1280, 800), Vector2(3440, 1440), Vector2(2560, 1080), Vector2(1920, 1080), Vector2(1366, 768)]:
				var k := Shell.scale_for(w)
				print("[display] sharp layout %s -> %sx, picture %s, bars %s" % [w, k, Vector2(320, 180) * k, (w - Vector2(320, 180) * k) / 2.0])
			main.title()
			await wait(7.0)
			var o := OptionsScreen.new()
			main.ui.add_child(o)
			var ran := {"v": false}
			var runner := func() -> void:
				await o.run()
				ran.v = true
			runner.call()
			await wait(0.4)
			o.menu.index = o.rows.find("display")
			o.menu._place_cursor()
			await shot("disp_options_main")
			await tap("accept", 0.6)
			var d: OptionsScreen = o.get_children().filter(func(c): return c is OptionsScreen)[0]
			await shot("disp_page")
			var pick := func(id: String) -> void:
				d.menu.index = d.rows.find(id)
				d.menu._place_cursor()
			# window size: 3x, then back to 4x
			pick.call("window")
			await tap("left", 0.8)
			st.call("window 3x")
			print("[display] 3x shell rect=%s root size=%s" % [Game.shell.get_viewport_rect().size, get_tree().root.size])
			await wait(1.0)
			st.call("window 3x +1s")
			await window_shot("disp_window_3x")
			await tap("right", 0.8)
			st.call("window 4x")
			# Steam Deck sized window, sharp then fill, ink then black borders
			get_tree().root.size = Vector2i(1280, 800)
			await wait(0.8)
			st.call("deck window sharp")
			await window_shot("disp_deck_sharp")
			pick.call("borders")
			await tap("right", 0.5)
			await window_shot("disp_deck_black")
			get_tree().root.size = Vector2i(1000, 700)
			await wait(0.6)
			st.call("1000x700 sharp")
			pick.call("scaling")
			await tap("right", 0.5)
			st.call("1000x700 fill")
			await window_shot("disp_fill")
			await tap("left", 0.3)
			pick.call("borders")
			await tap("left", 0.3)
			pick.call("vsync")
			await tap("accept", 0.4)
			pick.call("fps")
			await tap("right", 0.2)
			await tap("right", 0.4)
			st.call("vsync off, cap 60")
			# display mode: borderless, fullscreen (exclusive), windowed
			pick.call("mode")
			await tap("right", 1.5)
			st.call("borderless")
			await shot("disp_page_borderless")
			await tap("right", 1.5)
			st.call("exclusive")
			await tap("left", 0.3)
			await tap("left", 1.5)
			st.call("windowed again")
			await tap("cancel", 0.4)
			await tap("cancel", 0.6)
			print("[display] options closed=%s" % ran.v)
			# focus: pause + mute in a deployment, pause menu on return
			Game.settings.unfocused = 2
			OS.set_environment("PK_FOCUS", "1")
			Game.testing = true
			main.start_mission("terra_virex_level_01", false, false)
			var ms: Array = []
			while ms.is_empty() or not ms[0].running:
				await wait(0.2)
				ms = main.mission_layer.get_children().filter(func(c): return c is Mission)
			Display.focus_changed(false)
			await get_tree().process_frame
			print("[display] unfocused: tree paused=%s master muted=%s" % [get_tree().paused, AudioServer.is_bus_mute(0)])
			Display.focus_changed(true)
			await wait(0.5)
			print("[display] focused again: tree paused=%s muted=%s mission pause menu=%s" % [get_tree().paused, AudioServer.is_bus_mute(0), ms[0].paused])
			await shot("disp_focus_return")
			Game.settings.unfocused = 1
			Game.settings.window_scale = 3
			Game.save_settings()
			print("[display] settings file: ", FileAccess.get_file_as_string(Game._p(Game.SETTINGS_PATH)))
			get_tree().quit()
		"fullscreen":
			# fullscreen_mode: F11, Alt+Enter, the title's corner button, the
			# Options row, leaving fullscreen outside the game, and (with a
			# fixed PK_SAVE_DIR, PK_FS_PHASE=check on a second run) the
			# setting coming back at startup.
			auto_talk = false
			var fs_state := func(tag: String) -> void:
				print("[fullscreen] %s: is_on=%s setting=%s mode=%d win=%s scale=%s" % [tag, Fullscreen.is_on(), Game.settings.fullscreen, DisplayServer.window_get_mode(), DisplayServer.window_get_size(), Game.shell.game_scale])
			if OS.get_environment("PK_FS_PHASE") == "check":
				await wait(1.5)
				fs_state.call("after restart")
				await window_shot("fs_after_restart")
				get_tree().quit()
				return
			if OS.get_environment("PK_FS_PHASE") == "altenter":
				# a real Alt+Enter on the title menu must not also confirm it
				main.title()
				await wait(7.0)
				var alt_down := InputEventKey.new()
				alt_down.keycode = KEY_ALT
				alt_down.physical_keycode = KEY_ALT
				alt_down.alt_pressed = true
				alt_down.pressed = true
				Input.parse_input_event(alt_down)
				await get_tree().process_frame
				await get_tree().process_frame
				var ae := InputEventKey.new()
				ae.keycode = KEY_ENTER
				ae.physical_keycode = KEY_ENTER
				ae.alt_pressed = true
				ae.pressed = true
				Input.parse_input_event(ae)
				await get_tree().process_frame
				await get_tree().process_frame
				var au := ae.duplicate()
				au.pressed = false
				Input.parse_input_event(au)
				var alt_up := alt_down.duplicate()
				alt_up.pressed = false
				alt_up.alt_pressed = false
				Input.parse_input_event(alt_up)
				await wait(1.5)
				print("[fullscreen] accept has Enter again=%s" % InputMap.action_get_events("accept").any(func(e): return e is InputEventKey and e.physical_keycode == KEY_ENTER))
				var t_s: Array = main.cine_layer.get_children().filter(func(c): return c is TitleScreen)
				print("[fullscreen] after Alt+Enter on title: still on title menu=%s is_on=%s" % [not t_s.is_empty() and t_s[0].menu != null and t_s[0].menu.active, Fullscreen.is_on()])
				await shot("fs_altenter_title")
				get_tree().quit()
				return
			fs_state.call("start")
			main.title()
			await wait(7.0)
			var key := func(code: Key, alt: bool) -> void:
				# like a person: Alt goes down first and comes up last
				var a := InputEventKey.new()
				a.keycode = KEY_ALT
				a.physical_keycode = KEY_ALT
				a.alt_pressed = true
				a.pressed = true
				if alt:
					Input.parse_input_event(a)
					await get_tree().process_frame
					await get_tree().process_frame
				var e := InputEventKey.new()
				e.keycode = code
				e.physical_keycode = code
				e.alt_pressed = alt
				e.pressed = true
				Input.parse_input_event(e)
				await get_tree().process_frame
				var r := e.duplicate()
				r.pressed = false
				Input.parse_input_event(r)
				if alt:
					var au := a.duplicate()
					au.pressed = false
					au.alt_pressed = false
					Input.parse_input_event(au)
			await key.call(KEY_F11, false)
			await wait(1.5)
			fs_state.call("F11")
			await window_shot("fs_f11_on")
			await key.call(KEY_ENTER, true)
			await wait(1.5)
			fs_state.call("Alt+Enter")
			var ts: Array = main.cine_layer.get_children().filter(func(c): return c is TitleScreen)
			print("[fullscreen] title menu untouched by Alt+Enter=%s" % (not ts.is_empty() and ts[0].menu.active))
			# the corner button: hover, then click (window coordinates)
			var btn_pos: Vector2 = Game.shell.to_window(Vector2(310, 9))
			var mv := InputEventMouseMotion.new()
			mv.position = btn_pos
			mv.global_position = btn_pos
			Input.parse_input_event(mv)
			await wait(0.4)
			await shot("fs_button_hover")
			var mb := InputEventMouseButton.new()
			mb.button_index = MOUSE_BUTTON_LEFT
			mb.position = btn_pos
			mb.global_position = btn_pos
			mb.pressed = true
			Input.parse_input_event(mb)
			var mu := mb.duplicate()
			mu.pressed = false
			Input.parse_input_event(mu)
			await wait(1.5)
			fs_state.call("button click")
			await shot("fs_button_on")
			# leaving fullscreen another way (the browser's Esc / the OS)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			await wait(1.5)
			fs_state.call("left outside the game")
			# Options row
			var o := OptionsScreen.new()
			main.ui.add_child(o)
			o.run()
			await wait(0.5)
			if Display.available():
				# desktop: Options > Display... > Display mode
				o.menu.index = o.rows.find("display")
				o.menu._place_cursor()
				await tap("accept", 0.6)
				o = o.get_children().filter(func(c): return c is OptionsScreen)[0]
				o.menu.index = o.rows.find("mode")
			else:
				o.menu.index = o.rows.find("fullscreen")
			o.menu._place_cursor()
			await shot("fs_options_off")
			await tap("accept", 1.5)
			fs_state.call("Options on")
			await shot("fs_options_on")
			print("[fullscreen] settings file: ", FileAccess.get_file_as_string(Game._p(Game.SETTINGS_PATH)))
			get_tree().quit()
		"hardening":
			# release_build_hardening: the quit entries in the field menu and
			# the mission pause, and the error notice (PK_CRASH_UI=1 to see it).
			Game.testing = true
			auto_talk = false
			# the next-launch notice after a hard crash
			CrashGuard.previous_crash = "user://logs/crash_test.txt"
			var nd := {"v": false}
			var notice := func() -> void:
				await CrashGuard.notice_previous(main)
				nd.v = true
			notice.call()
			await wait(0.5)
			await shot("hard_crash_notice")
			await tap("accept", 0.5)
			print("[hardening] notice closed=%s" % nd.v)
			Game.player_name = "Ari"
			main.fade_rect.color.a = 0.0
			main.load_map(Maps.hall(), Vector2i(5, 9), 0)
			await wait(1.0)
			main.field_menu()
			await wait(0.8)
			await shot("hard_field_menu")
			for i in 6:
				await tap("down", 0.15)
			await tap("accept", 3.0)
			await shot("hard_field_quit_confirm")
			await tap("accept", 0.8)   # Stay
			await tap("cancel", 0.8)   # close the field menu
			await shot("hard_field_closed")
			main.world.busy = true
			main.start_mission("terra_virex_level_01", false, false)
			var ms: Array = main.mission_layer.get_children().filter(func(c): return c is Mission)
			while ms.is_empty() or not ms[0].running:
				await wait(0.2)
				ms = main.mission_layer.get_children().filter(func(c): return c is Mission)
			await wait(0.5)
			await tap("cancel", 0.6)
			await shot("hard_pause")
			await tap("down", 0.15)
			await tap("down", 0.15)
			await tap("accept", 0.5)
			await shot("hard_pause_quit_confirm")
			await tap("accept", 0.5)   # Keep playing
			await tap("cancel", 0.5)
			await wait(0.5)
			await shot("hard_resumed")
			print("[hardening] triggering a script error")
			_boom.call_deferred()
			await wait(1.0)
			await shot("hard_crash_notice")
			var up := is_instance_valid(CrashGuard.notice)
			var text := ""
			if up:
				for c in CrashGuard.notice.get_children():
					if c is Label:
						text += c.text + " | "
			print("[hardening] error notice up=%s paused=%s text=%s" % [up, get_tree().paused, text])
			# the game keeps taking input: the pause menu opens and closes
			await tap("cancel", 0.6)
			var mis: Array = main.mission_layer.get_children().filter(func(c): return c is Mission)
			var paused_menu: bool = not mis.is_empty() and mis[0].paused
			await shot("hard_notice_pause")
			await tap("cancel", 0.6)
			print("[hardening] input after the error: pause opened=%s, resumed=%s, location shown=%s" % [paused_menu, mis.is_empty() or not mis[0].paused, text.contains("autotest.gd:")])
			await wait(7.0)
			await shot("hard_notice_gone")
			print("[hardening] notice gone after its time=%s" % (not is_instance_valid(CrashGuard.notice) or CrashGuard.notice.modulate.a < 0.05))
			var logs := DirAccess.get_files_at("user://logs/")
			print("[hardening] logs: ", Array(logs).filter(func(f): return f.begins_with("crash_") or f == "godot.log"))
			get_tree().quit()
		"levelcheck":
			await _levelcheck()
			get_tree().quit()
		"enemysheet":
			# every enemy a planet's missions can spawn, through its roster
			# (data/enemy_rosters.json), in all 8 look octants x 2 frames on
			# the planet's nebula: PK_PLANET=<planet_type> | base | all
			# (default all). Saves enemies_<planet>.png (3x) to PK_OUT.
			var want := OS.get_environment("PK_PLANET")
			var planets: Array = ["base"] + Data.PLANET_INFO.keys() if want in ["", "all"] else [want]
			for p in planets:
				await _enemysheet(str(p))
			get_tree().quit()
		"storypoint":
			# ./run_story's story points, played hands-off: PK_STORY=<id>
			# (PK_STORY_ARGS='--set=relationships.hiro=2 ...'), dialogs
			# advanced, the bot plays any mission, a shot every PK_EVERY s
			# (default 2) for PK_N shots (default 8)
			var sid := OS.get_environment("PK_STORY")
			var sargs := PackedStringArray(Array(OS.get_environment("PK_STORY_ARGS").split(" ", false)))
			bot = true
			var every := float(OS.get_environment("PK_EVERY")) if OS.get_environment("PK_EVERY") != "" else 2.0
			var n := int(OS.get_environment("PK_N")) if OS.get_environment("PK_N") != "" else 8
			var sp: RefCounted = load("res://tools/story_points.gd").new(main)
			sp.run(sid, sargs)
			for i in n:
				await wait(every)
				await shot("%s_%02d" % [sid, i])
			print("[storypoint] %s chapter=%s phase=%s map=%s" % [sid, Game.chapter, main.story.phase, main.world.def.id if main.world else "-"])
			get_tree().quit()
		"uiscreens":
			# feature l10n_ui_strings: one shot of every non-story screen, for
			# checking text under PK_LANG=catalog (in the catalog: <text>) or
			# PK_LANG=pseudo. PK_SCREEN=<name> runs just that one.
			await _uiscreens(OS.get_environment("PK_SCREEN"))
			get_tree().quit()
		"lang":
			# feature l10n_runtime: the Options Language row switches the
			# locale live (English, Chinese (S), and Pseudo in debug builds),
			# Labels re-translate at once, and the choice is saved.
			Game.settings.language = "en"
			Lang.apply()
			main.title()
			await wait(7.0)
			var o := OptionsScreen.new()
			main.ui.add_child(o)
			o.run()
			await wait(0.4)
			o.menu.index = o.rows.find("language")
			o.menu._place_cursor()
			var res := []
			res.append(["row present", o.rows.has("language")])
			res.append(["choices %s" % [Lang.choices()], Lang.choices() == ["en", "zh_CN", "pseudo", "catalog", "cjk", "hangul"]])
			res.append(["en locale %s" % TranslationServer.get_locale(), TranslationServer.get_locale() == "en"])
			await shot("lang_en")
			await tap("right", 0.4)
			res.append(["right -> zh_CN (locale %s)" % TranslationServer.get_locale(), Game.settings.language == "zh_CN" and TranslationServer.get_locale() == "zh_CN"])
			# feature translation_pipeline: zh_CN is drafted, drawn by the CJK font
			var zh := tr("Text speed")
			res.append(["zh_CN is translated: '%s', with a glyph for every character" % zh, zh != "Text speed" and Art.is_cjk(zh.unicode_at(0))
				and Art.font.fallbacks.size() > 0 and Array(zh.to_utf32_buffer().to_int32_array()).all(func(c): return c < 0x7F or (Art.font.fallbacks[0] as FontFile).has_char(c))])
			res.append(["zh_CN leaves text outside the catalog: '%s'" % tr("Not a string in the game"), tr("Not a string in the game") == "Not a string in the game"])
			await shot("lang_zh")
			await tap("right", 0.4)
			res.append(["right -> pseudo, tr gives '%s'" % tr("Text speed"), Game.settings.language == "pseudo" and tr("Text speed").begins_with("[")])
			res.append(["pseudo keeps %%s: '%s'" % tr("Press a key or button for %s  (%d)"), tr("Press a key or button for %s  (%d)").contains("%s  (%d)")])
			res.append(["pseudo leaves text outside the catalog: '%s'" % tr("Not a string in the game"), tr("Not a string in the game") == "Not a string in the game"])
			var first_w := func() -> float:
				return (o.menu.get_children().filter(func(c): return c is Label and is_instance_valid(c) and not c.is_queued_for_deletion())[0] as Label).get_minimum_size().x
			var shaped: float = first_w.call()
			await shot("lang_pseudo")
			await tap("right", 0.4)
			res.append(["right -> catalog, known '%s', unknown '%s'" % [tr("OPTIONS"), tr("Not a string in the game")], Game.settings.language == "catalog" and tr("OPTIONS") == "<OPTIONS>" and tr("Not a string in the game") == "Not a string in the game"])
			await shot("lang_catalog")
			await tap("right", 0.4)
			var opt := tr("OPTIONS")
			res.append(["right -> cjk, OPTIONS as hanzi '%s' with a CJK font (%d fallbacks)" % [opt, Art.font.fallbacks.size()],
				Game.settings.language == "cjk" and opt != "OPTIONS" and Art.is_cjk(opt.unicode_at(0)) and Art.font.fallbacks.size() > 0
				and (Art.font.fallbacks[0] as FontFile).has_char(opt.unicode_at(0))])
			var wrapped := Art.wrap("一二三四五六七八九十。一二三四五", Art.raw_width("一二三四五六七八九十"))
			res.append(["CJK wraps between characters, 。 stays on its line: %s" % [wrapped], wrapped.size() == 2 and wrapped[0] == "一二三四五六七八九" and wrapped[1].begins_with("十。")])
			await shot("lang_cjk")
			await tap("right", 0.4)
			res.append(["right -> hangul '%s'" % tr("OPTIONS"), Game.settings.language == "hangul" and tr("OPTIONS").unicode_at(0) >= 0xAC00])
			await shot("lang_hangul")
			await tap("right", 0.4)
			res.append(["right stops at the end", Game.settings.language == "hangul"])
			for k in 5:
				await tap("left", 0.4)
			res.append(["left back to en, label shrinks (%d -> %d)" % [shaped, first_w.call()], Game.settings.language == "en" and not tr("Text speed").begins_with("[") and first_w.call() < shaped])
			Game.settings.language = "pseudo"
			Game.save_settings()
			Game.settings.language = ""
			Game.load_settings()
			res.append(["saved language reloads (%s)" % Game.settings.language, Game.settings.language == "pseudo" and TranslationServer.get_locale() == "la"])
			Game.settings.language = "klingon"
			Lang.clean_settings(Game.settings)
			res.append(["unknown language -> OS (%s)" % Game.settings.language, Game.settings.language == Lang.detect()])
			await wait(0.3)
			await shot("lang_pseudo_reloaded")
			for r in res:
				print("[lang] %s %s" % ["PASS" if r[1] else "FAIL", r[0]])
			get_tree().quit()
		"title":
			main.title()
			await wait(2.5)
			await shot("title")
			await wait(3.5)
			await shot("title_menu")
			await tap("accept", 1.4)
			await tap("right", 0.3)
			await tap("right", 0.3)
			await tap("accept", 0.3)
			await shot("name_entry")
			get_tree().quit()
		"devpanel":
			await _devpanel()
			get_tree().quit()
		"devtimeline":
			await _devtimeline()
			get_tree().quit()
		"sentinel":
			await _sentinel()
			get_tree().quit()
		"runboss":
			await _runboss()
			get_tree().quit()
		"shipsheet":
			_shipsheet()
			get_tree().quit()
		"bossxf":
			await _bossxf()
			get_tree().quit()
		"bossmoves":
			await _bossmoves()
			get_tree().quit()
		"bossintro":
			await _bossintro()
			get_tree().quit()
		"deploy":
			await _deploy()
			get_tree().quit()
		"bowshield":
			await _bowshield()
			get_tree().quit()
		"droneflight":
			await _droneflight()
			get_tree().quit()
		"vent":
			await _vent()
			get_tree().quit()
		"deathcine":
			await _deathcine()
			get_tree().quit()
		"seedlines":
			await _seedlines()
			get_tree().quit()
		"shotstyles":
			await _shotstyles()
			get_tree().quit()
		"dronephase":
			await _dronephase()
			get_tree().quit()
		"bossfair":
			await _bossfair()
			get_tree().quit()
		"warpin":
			await _warpin()
			get_tree().quit()
		"mission":
			var lv := OS.get_environment("PK_LEVEL")
			if lv == "":
				lv = "terra_virex_level_02"
			bot = true
			auto_talk = false
			Game.player_name = "Ari"
			Game.chapter = "hub"
			Game.testing = true
			_apply_loadout()
			if lv.begins_with("training_"):
				var bits := lv.split("_")
				var td := Training.build(bits[1], int(bits[2]) - 1)
				main.start_mission(td.level_id, false, false, null, td, true)
			else:
				main.start_mission(lv, false, OS.get_environment("PK_INTRO") != "off")
			var n := int(OS.get_environment("PK_N")) if OS.get_environment("PK_N") != "" else 14
			for i in n:
				await wait(1.6 if i < 4 else 3.0)
				if i == 3 and OS.get_environment("PK_TOAST") != "":
					# PK_TOAST=1: two unlocks mid-play go on the comms, not over the field
					main.toast_achievement(Achievements.find("block_10"))
					main.toast_achievement(Achievements.find("aim_10"))
				await shot("mission_%02d" % i)
				if i >= 3 and i <= 6 and OS.get_environment("PK_TOAST") != "":
					await wait(0.8)
					await shot("mission_%02d_toast" % i)
			get_tree().quit()
		"bosscheck":
			# one boss (PK_BOSS, default aegis_relay) alone in an arena with the
			# bot fighting it: logs each second whether it can take damage, its
			# HP and the player's, so armor and damage windows can be checked.
			# PK_SECS caps the fight (default 60); PK_GOD=1 keeps you alive.
			# PK_ASSIST=1 turns colour assist on.
			var bid := OS.get_environment("PK_BOSS") if OS.get_environment("PK_BOSS") != "" else "aegis_relay"
			bot = true
			auto_talk = false
			Game.player_name = "Ari"
			Game.chapter = "hub"
			Game.testing = true
			if OS.get_environment("PK_ASSIST") != "":
				Game.settings.colour_assist = true
			_apply_loadout()
			main.start_mission("terra_virex_level_01", false, false)
			var m: Mission = null
			while m == null or not m.running:
				await get_tree().process_frame
				var nm: int = main.mission_layer.get_child_count()
				if nm > 0:
					m = main.mission_layer.get_child(nm - 1)
			for th in m.threats.duplicate():
				th.queue_free()
			m.threats.clear()
			m.timeline = [{"type": "spawn_boss", "boss_id": bid, "degrees": 0, "intro": false, "time": m.level_t}, {"type": "wait_until_clear", "time": m.level_t + 0.1}]
			m.t_index = 0
			var secs := float(OS.get_environment("PK_SECS")) if OS.get_environment("PK_SECS") != "" else 60.0
			var open_s := 0
			var first_dmg := -1.0
			var hp0 := -1.0
			for i in int(secs * 4.0):
				await wait(0.25)
				var live: Array = m.bosses.filter(func(x): return is_instance_valid(x) and not x.dying)
				if live.is_empty():
					if hp0 > 0.0:
						print("[bosscheck] %s down at %.1fs" % [bid, i / 4.0])
						break
					continue
				var b: Boss = live[0]
				if hp0 < 0.0:
					hp0 = b.hp
				if b.can_take_damage():
					open_s += 1
				if first_dmg < 0.0 and b.hp < hp0:
					first_dmg = i / 4.0
				if i % 4 == 0:
					print("[bosscheck] t=%4.1f phase=%d open=%s dmg_ok=%s hp=%.1f/%.0f player_hp=%d" % [i / 4.0, b.phase, b.open, b.can_take_damage(), b.hp, b.max_hp, int(m.hp)])
				if i % 8 == 0 and i < 40:
					await shot("boss_%02d" % (i / 4))
				if not m.alive:
					print("[bosscheck] player down at %.1fs" % (i / 4.0))
					break
			print("[bosscheck] %s first damage at %.1fs, damageable %.0f%% of the time" % [bid, first_dmg, 100.0 * open_s / maxf(1.0, secs * 4.0)])
			get_tree().quit()
		"codec":
			# pilot codec calls: the portrait panel blinks to the pilot's face
			# for their messages and back to the protagonist afterwards
			bot = true
			auto_talk = false
			Game.player_name = "Ari"
			Game.chapter = "hub"
			Game.testing = true
			main.start_mission("terra_virex_level_01", false, false)
			await wait(1.5)
			var m: Node = main.mission_layer.get_child(main.mission_layer.get_child_count() - 1)
			m._chatter_t = 999.0
			await shot("codec_00_player")
			m.pilot_call("hiro", "Ari, rocks inbound on your left. Turn!", "smile")
			m.pilot_call("hiro", "Clean. Again.", "")
			for i in 16:
				await wait(0.08 if i < 6 else 0.4)
				await shot("codec_hiro_%02d" % i)
			m._comms("SYSTEM", "Sector clear. Hold position.", 30.0, 1.0)
			m.pilot_call("pala", "Steady. Breathe. Count it out.", "sad")
			m._set_mood("shock", 0.4)   # a hit mid-call must not cover Pala
			for i in 18:
				await wait(0.35)
				await shot("codec_pala_%02d" % i)
			print("[codec] pilot_on='%s' busy=%s" % [m._pilot_on, m._comms_busy])
			Game.story.midas_dead = true
			m.pilot_call("midas", "This should never show.")
			await wait(0.3)
			print("[codec] after dead midas call: pilot_on='%s' queue=%d" % [m._pilot_on, m._comms_queue.size()])
			get_tree().quit()
		"pilotcomms":
			# every story level's scripted pilot calls under three story states
			Game.new_game()
			var M = load("res://scripts/mission.gd")
			var states := [["fresh", {"hiro": 0, "pala": 0, "midas": 0}, false, false],
				["close", {"hiro": 3, "pala": 2, "midas": 1}, false, false],
				["midas_dead+pala_gone", {"hiro": 1, "pala": 1, "midas": 2}, true, true]]
			for st in states:
				Game.story.relationships = st[1].duplicate()
				Game.story.midas_dead = st[2]
				Game.story.pala_unavailable = st[3]
				print("[pilotcomms] ---- %s ----" % st[0])
				var data: Dictionary = M.pilot_comms_data()
				for planet in Data.PLANETS:
					for lv in ["1", "2", "3"]:
						var said := []
						for c in data[planet][lv]:
							var l: Dictionary = M.pilot_line(c)
							said.append("-" if l.is_empty() else "%s/%d: %s" % [l.pilot, l.tier, l.text])
						print("[pilotcomms] %s_%s  %s" % [planet, lv, "  |  ".join(said)])
			get_tree().quit()
		"breakdown":
			# Midas' death on the codec: the first story mission after his memory
			# talk (relationship 2) freezes play, cuts him off and marks him dead
			bot = true
			auto_talk = false
			Game.player_name = "Ari"
			Game.chapter = "hub"
			Game.testing = true
			Game.story.relationships = {"hiro": 1, "pala": 1, "midas": 2}
			Game.story.midas_dead = false
			Game.story.midas_breakdown_seen = false
			main.start_mission("glacien_ix_level_01", false, false)
			await wait(0.5)
			var m: Node = main.mission_layer.get_child(main.mission_layer.get_child_count() - 1)
			print("[breakdown] armed at %.1f, midas calls left: %d" % [m._breakdown_at, m._pilot_script.filter(func(l): return l.pilot == "midas").size()])
			# the clock runs naturally up to the call (skipping ahead floods spawns)
			var hp0: float = m.hp
			var k := 0
			while not m._cutin and k < 450:
				await wait(0.1)
				k += 1
			hp0 = m.hp
			var lt: float = m.level_t
			var pos := []
			for th in m.threats:
				pos.append(th.position)
			for i in 40:
				await wait(0.45)
				await shot("breakdown_%02d" % i)
				if i == 12:
					var still := true
					for j in mini(pos.size(), m.threats.size()):
						if is_instance_valid(m.threats[j]) and m.threats[j].position != pos[j]:
							still = false
					print("[breakdown] mid-call: cutin=%s clock frozen=%s threats still=%s pilot_on=%s" % [m._cutin, is_equal_approx(lt, m.level_t), still, m._pilot_on])
			print("[breakdown] after: cutin=%s hp at call %s, now %s midas_dead=%s pilot_on='%s'" % [m._cutin, hp0, m.hp, Game.midas_dead(), m._pilot_on])
			m._arm_breakdown()
			print("[breakdown] re-arm once dead: %.1f (want -1)" % m._breakdown_at)
			Game.story.midas_dead = false
			Game.story.relationships.midas = 1
			m._arm_breakdown()
			print("[breakdown] arm at relationship 1: %.1f (want -1), dead()=%s (want false)" % [m._breakdown_at, Game.midas_dead()])
			Game.story.relationships.midas = 2
			m._arm_breakdown()
			m._finish("retreat")
			print("[breakdown] retreat before the call: midas_dead=%s (want true)" % Game.midas_dead())
			get_tree().quit()
		"fieldsave":
			# Save from the field menu: "Game saved." in the system dialog box,
			# and the map behind the menu must not move
			auto_talk = false
			Game.new_game()
			Game.player_name = "Ari"
			main.fade_rect.color.a = 0.0
			main.load_map(Maps.hall(), Vector2i(5, 9), 0)
			await wait(1.0)
			main.field_menu()
			await wait(0.6)
			var cam0: Vector2 = main.world.cam.position
			await shot("fieldsave_menu")
			await tap("down", 0.15)
			await tap("accept", 0.4)
			await shot("fieldsave_notice")
			var cam1: Vector2 = main.world.cam.position
			await wait(1.0)
			var cam2: Vector2 = main.world.cam.position
			print("[fieldsave] save: dialog=%s bias %.1f cam %s -> %s -> %s (want true, 0, unchanged)" % [main.dialog.visible, main.world.cam_bias, cam0, cam1, cam2])
			await tap("accept", 0.6)
			await shot("fieldsave_after")
			# Controls (row 4), Title (5), Quit game (6): each opens the dialog
			# box over the menu; the map must not move (cam_bias stays 0). The
			# menu is reopened fresh for each, and every answer is Stay.
			await tap("cancel", 0.6)
			for item in [["controls", 4], ["title", 5], ["quit", 6]]:
				if item[0] == "quit" and not CrashGuard.can_quit():
					continue
				main.field_menu()
				await wait(0.5)
				for k in int(item[1]):
					await tap("down", 0.12)
				await tap("accept", 1.0)
				await shot("fieldsave_" + item[0])
				print("[fieldsave] %s: dialog=%s cam %s bias %.1f (want %s, 0)" % [item[0], main.dialog.visible, main.world.cam.position, main.world.cam_bias, cam0])
				var guard := 0
				while main.dialog.visible and guard < 8:
					await tap("accept", 0.4)   # page on / Stay (the first choice)
					guard += 1
				await tap("cancel", 0.6)
			# a field conversation still lifts the view
			main.dialog.say(["Lift check."], "", {})
			await wait(1.0)
			print("[fieldsave] conversation: bias %.1f (want 34)" % main.world.cam_bias)
			get_tree().quit()
		"console":
			# the Starbox: the bedroom prop, boot, shelf, a game (PK_GAME, or the
			# empty-slot path), pause, game over and the high-score table
			auto_talk = false
			Game.new_game()
			Game.player_name = "Ari"
			var pr: StoryPrologue = main.story.prologue
			pr.evening = true
			main.fade_rect.color.a = 0.0
			var w = main.load_map(pr._house("home_up"), Vector2i(3, 4), 0)
			await wait(0.8)
			await shot("console_room")
			var gid := OS.get_environment("PK_GAME")
			if OS.get_environment("PK_TOUCH") != "":
				Game.shell.touch._set_active(true)
			var c := ConsoleScreen.new()
			main.ui.add_child(c)
			c.run()
			await wait(0.4)
			await shot("console_boot")
			await wait(2.8)
			await shot("console_shelf")
			var idx := 0
			for i in ConsoleScreen.GAMES.size():
				if ConsoleScreen.GAMES[i].id == gid:
					idx = i
			for i in idx:
				await tap("down", 0.2)
			await shot("console_shelf_sel")
			await tap("accept", 0.3)
			if gid == "":
				await shot("console_nocart")
				await wait(1.6)
			else:
				bot = false
				var secs := float(OS.get_environment("PK_SECS")) if OS.get_environment("PK_SECS") != "" else 12.0
				var n := int(secs / 0.5)
				for i in n:
					await wait(0.5)
					if c.game and is_instance_valid(c.game) and "auto" in c.game and OS.get_environment("PK_HUMAN") == "":
						c.game.auto = true
					if i == 0 and OS.get_environment("PK_WAVE") != "" and "wave" in c.game:
						c.game.wave = int(OS.get_environment("PK_WAVE"))
					if OS.get_environment("PK_TOUCH") != "" and i == 4:
						await window_shot("console_touch")
						c.game.auto = false
						var f0: float = c.game.facing if "facing" in c.game else 0.0
						var win := get_viewport().get_visible_rect().size
						var p0 := Vector2(win.x * 0.2, win.y * 0.6)
						_finger(0, p0, true)
						await wait(0.1)
						_drag_to(0, p0 + Vector2(120, 0))
						await wait(0.6)
						print("[console] touch stick: facing %.2f -> %.2f (want toward 0)" % [f0, c.game.facing if "facing" in c.game else 0.0])
						_finger(0, p0 + Vector2(120, 0), false)
						var n0: int = c.game.shots.size() if "shots" in c.game else 0
						_finger(1, _control("pa"), true)
						await get_tree().process_frame
						await get_tree().process_frame
						print("[console] touch A: shots %d -> %d" % [n0, c.game.shots.size() if "shots" in c.game else 0])
						_finger(1, _control("pa"), false)
					if i % 2 == 0:
						await shot("console_play_%02d" % i)
					if c.state != "playing":
						break
				if c.state == "playing":
					await tap("pause", 0.4)
					await shot("console_paused")
					if OS.get_environment("PK_TOUCH") != "":
						var tc: TouchControls = Game.shell.touch
						await wait(0.4)
						await window_shot("console_paused_touch")
						print("[console] paused touch slot=%s (want b)" % tc.slot_mode)
						await _touch_tap(_control("b"), 0.8)
						print("[console] B tap quit=%s slot after=%s" % [c.state != "playing", tc.slot_mode])
					else:
						await tap("cancel", 0.8)
				await wait(0.8)
				await shot("console_over")
				print("[console] %s score=%d table=%s stats=%s" % [gid, c.game.score if c.game else -1, ConsoleScreen.scores(gid), Game.achv_stats])
				await tap("cancel", 0.6)
			await tap("cancel", 1.0)
			await shot("console_off")
			print("[console] state=%s inside=%s ach=%s" % [c.state, c.is_inside_tree(), Game.achieved.keys()])
			get_tree().quit()
		"tv":
			# the home TV: tune PK_CH (default 1) and screenshot its show for
			# PK_SECS, then flip through every channel once and switch off
			auto_talk = false
			Game.new_game()
			Game.player_name = "Ari"
			var pr: StoryPrologue = main.story.prologue
			pr.evening = true
			main.fade_rect.color.a = 0.0
			main.load_map(pr._house("home"), Vector2i(11, 3), 1)
			await wait(0.6)
			if OS.get_environment("PK_EP") != "":
				Game.profile.tv_serial_ep = int(OS.get_environment("PK_EP")) - 1
			var t := TvScreen.new()
			main.ui.add_child(t)
			var ch := int(OS.get_environment("PK_CH")) if OS.get_environment("PK_CH") != "" else 1
			t.run(ch - 1)
			var secs := float(OS.get_environment("PK_SECS")) if OS.get_environment("PK_SECS") != "" else 20.0
			var every := float(OS.get_environment("PK_EVERY")) if OS.get_environment("PK_EVERY") != "" else 1.0
			var n := int(secs / every)
			for i in n:
				await wait(every)
				await shot("tv_%d_%03d" % [ch, i])
			if OS.get_environment("PK_FLIP") != "":
				# PK_FLIP_GAP: seconds between flips (0.15 flips past channels
				# before their 0.3 s static ends, as a quick thumb does)
				var gap := float(OS.get_environment("PK_FLIP_GAP")) if OS.get_environment("PK_FLIP_GAP") != "" else 1.5
				# PK_TV_SLOW: game time at a fifth, so timers last five times as
				# many frames, the way a 120 Hz phone sees them (the 0.3 s
				# static outlived a 30-frame free there)
				if OS.get_environment("PK_TV_SLOW") != "":
					Engine.time_scale = 0.2
				for rep in (8 if gap < 1.0 else 1):
					for k in TvShows.CHANNELS.size():
						await tap("up", gap)
						if gap >= 1.0:
							await shot("tv_flip_%d" % k)
			Engine.time_scale = 1.0
			await tap("cancel", 0.8)
			print("[tv] seen=%s left on=%s serial_ep=%s ach=%s" % [t.seen.keys(), t.channel_id(), Game.profile.get("tv_serial_ep", 0), Game.achieved.keys()])
			get_tree().quit()
		"block7":
			# the street outside home: arrival, a look round, the kids' game,
			# the friends' gift, Mrs. Okafor, and the dawn send-off
			Game.new_game()
			Game.player_name = "Ari"
			var pr: StoryPrologue = main.story.prologue
			pr.evening = true
			main.fade_rect.color.a = 0.0
			main.load_map(pr._house("home"), Vector2i(15, 3), 1)
			await wait(0.5)
			var snap := {"on": true, "k": 0}
			var snapper := func() -> void:
				while snap.on:
					await wait(0.9)
					await shot("b7_%03d" % snap.k)
					snap.k += 1
			snapper.call()
			await main.story.exit({"to": "block7", "tile": Vector2i(9, 3), "dir": 0})
			var w = main.world
			for t in [Vector2i(4, 4), Vector2i(15, 4), Vector2i(25, 4), Vector2i(6, 10), Vector2i(14, 10)]:
				w.player.position = w.tile_center(t)
				await wait(1.0)
			await main.story.trigger("kids_game")
			w.player.position = w.tile_center(Vector2i(8, 10))
			await wait(0.6)
			await main.story.talk(w.actor("tomas"))
			await main.story.talk(w.actor("juno"))
			w.player.position = w.tile_center(Vector2i(24, 4))
			await wait(0.5)
			await main.story.talk(w.actor("okafor"))
			await main.story.talk(w.actor("hale"))
			await main.story.examine({"id": "noticeboard"})
			print("[block7] bracelet=%s kids=%s talks=%s" % [Game.story.get("bracelet"), Game.story.get("kids_seen"), Game.story.get("block7_talks")])
			await pr._departure()
			snap.on = false
			print("[block7] departure done, map=%s" % main.world.def.id)
			get_tree().quit()
		"wing", "building":
			# the whole hub building: every map, entered the way a player
			# would (doors examined, the same handler), its first-visit scene
			# and a couple of its things. PK_DEAD=1 kills Midas.
			Game.new_game()
			Game.player_name = "Ari"
			Game.chapter = "hub"
			for p in ["terra_virex", "glacien_ix"]:
				Game.story.completed_levels[p] = 3
			Game.story.relationships = {"hiro": 1, "pala": 1, "midas": 1}
			if OS.get_environment("PK_DEAD") != "":
				Game.story.midas_dead = true
				Game.story.midas_death_announced = true
			main.fade_rect.color.a = 0.0
			main.load_map(main.story.hub._map(), Vector2i(21, 2), 1)
			await wait(0.5)
			var snap := {"on": true, "k": 0}
			var snapper := func() -> void:
				while snap.on:
					await wait(0.8)
					await shot("wing_%03d" % snap.k)
					snap.k += 1
			snapper.call()
			var skip := ["rec_tv", "rec_starbox", "simpod", "lore", "workshop", "terminal", "comm", "pingpong", "cards", "drill"]
			var tour := ["ops", "commons", "concourse", "engineering", "concourse", "dorms", "dorm_you", "dorms", "dorm_hiro", "dorms",
				"dorm_pala", "dorms", "dorm_midas", "dorms", "dorm_wash", "dorms", "concourse", "rec_deck", "room_rec", "rec_deck",
				"room_mess", "rec_deck", "room_gym", "rec_deck", "concourse", "upper_deck", "room_archive", "upper_deck",
				"room_observation", "upper_deck", "room_memorial", "upper_deck", "room_rooftop", "upper_deck", "concourse", "commons"]
			var only := OS.get_environment("PK_ROOM")
			var looked := {}
			for to in tour:
				if only != "" and to != only and Building.PARENT.has(to) and Building.PARENT[to] != "commons" and not to.ends_with("deck") and to != "dorms":
					continue
				var from: String = main.world.def.id
				var e := {"id": "go:" + to}
				# going back up the tree is a walk-out exit, like a player leaving
				for ex in main.world.def.get("exits", []):
					if ex.to == to:
						e = {}
						await main.story.exit(ex)
						break
				if not e.is_empty():
					# walk up to the door and press OK, as a player does
					if not await auto_use("go:" + to):
						print("[wing] BAD door to %s could not be used from %s" % [to, from])
					await _field_free(60.0)
				await wait(0.8)
				var w = main.world
				var pt := Vector2i(floori(w.player.position.x / 16.0), floori((w.player.position.y - 3) / 16.0))
				print("[wing] %s -> %s (map %s, at %s, solid=%s)" % [from, to, w.def.id, pt, w.solid.has(pt)])
				if looked.has(to):
					continue
				looked[to] = true
				var n := 0
				for ev in w.def.get("events", []):
					if n < 1 and not str(ev.id).begins_with("go:") and not skip.has(ev.id):
						await main.story.examine(ev)
						n += 1
				for pr in w.def.props:
					if pr.has("event") and not skip.has(pr.event.id):
						await main.story.examine(pr.event)
						break
			snap.on = false
			print("[wing] back in %s; flags stargazed=%s tomato=%s" % [main.world.def.id, Game.story.get("stargazed"), Game.story.get("midas_tomato")])
			get_tree().quit()
		"stargaze":
			# the observation deck's first visit: up to the glass with Pala,
			# then the sky view and her constellations drawn as she names them
			Game.new_game()
			Game.player_name = "Ari"
			Game.chapter = "hub"
			Game.story.completed_levels["terra_virex"] = 3
			Game.story.relationships = {"hiro": 1, "pala": 1, "midas": 1}
			main.fade_rect.color.a = 0.0
			main.load_map(Building.map("room_observation"), Vector2i(10, 6), 1)
			await wait(0.5)
			var snap := {"on": true, "k": 0}
			var snapper := func() -> void:
				while snap.on:
					await wait(0.35)
					await shot("sg_%03d" % snap.k)
					snap.k += 1
			snapper.call()
			await main.story.wing._stargazing()
			snap.on = false
			print("[stargaze] done; stargazed=%s pala=%s busy=%s" % [Game.story.get("stargazed"), main.world.actor("pala") != null, main.world.busy])
			get_tree().quit()
		"doorshots":
			# every map with doors: one shot looking at each run of door tiles
			# (and the home's bedroom doors, shut and swung open)
			Game.new_game()
			Game.player_name = "Ari"
			main.fade_rect.color.a = 0.0
			var defs := [Maps.home(), Maps.home_up(), Maps.midas_home(), Maps.hall(), Maps.corridor(), Maps.waiting(), Maps.recovery(),
				Building.map("commons"), Building.map("concourse"), Building.map("dorms"), Building.map("upper_deck"), Building.map("rec_deck"),
				Building.map("room_observation")]
			var k := 0
			for d in defs:
				var rows: Array = d.rows
				var seen := {}
				for y in rows.size():
					for x in (rows[y] as String).length():
						var ch := (rows[y] as String)[x]
						if (ch == "D" or ch == "d") and not seen.has(y) and not (x > 0 and (rows[y] as String)[x - 1] == ch):
							var below := Vector2i(x, y + 2)
							if below.y >= rows.size() or (rows[below.y] as String)[x] == "#":
								below = Vector2i(x, y - 2)
							main.load_map(d, below, 1)
							await wait(0.3)
							await shot("door_%02d_%s_%d_%d" % [k, d.id, x, y])
							k += 1
							seen[y] = true
			# the bedroom doors upstairs at home, one swung open
			main.load_map(Maps.home_up(), Vector2i(4, 8), 1)
			await wait(0.4)
			await shot("door_%02d_home_up_open" % k)
			get_tree().quit()
		"stairshots":
			# every staircase, from just below it
			Game.new_game()
			Game.player_name = "Ari"
			main.fade_rect.color.a = 0.0
			var spots := [[Maps.home(), Vector2i(20, 5)], [Building.map("concourse"), Vector2i(26, 4)],
				[Building.map("concourse"), Vector2i(4, 5)], [Building.map("rec_deck"), Vector2i(4, 4)],
				[Building.map("upper_deck"), Vector2i(4, 5)]]
			for i in spots.size():
				main.load_map(spots[i][0], spots[i][1], 3)
				await wait(0.3)
				await shot("stairs_%d_%s" % [i, spots[i][0].id])
			get_tree().quit()
		"afterhours":
			# after the interval's conversation: the pilots leave the Commons,
			# turn up around the building, their dorm scenes, and Midas' letter
			Game.new_game()
			Game.player_name = "Ari"
			Game.chapter = "hub"
			Game.story.completed_levels["terra_virex"] = 3
			Game.story.completed_levels["glacien_ix"] = 2
			Game.story.relationships = {"hiro": 2, "pala": 1, "midas": 1}
			Game.story.interval_count = 3
			main.fade_rect.color.a = 0.0
			var hub: StoryHub = main.story.hub
			var wing: StoryWing = main.story.wing
			var snap := {"on": true, "k": 0, "tag": "ah"}
			var snapper := func() -> void:
				while snap.on:
					await wait(0.7)
					await shot("%s_%03d" % [snap.tag, snap.k])
					snap.k += 1
			snapper.call()
			var who_here := func() -> Array:
				var out := []
				for n in main.world.npcs:
					var i: String = n.info.get("id", n.info.get("who", ""))
					if ["hiro", "pala", "midas", "away_hiro", "away_pala", "away_midas"].has(i):
						out.append(i)
				return out
			var talk_all := func() -> void:
				for i in ["away_hiro", "away_pala", "away_midas"]:
					var act = main.world.actor(i)
					if act:
						await main.story.talk(act)
			# 1. the interval ends in the Commons: the pilots walk out
			hub.used = false
			main.load_map(hub._map(), Vector2i(12, 8), 1)
			await wait(0.5)
			print("[afterhours] commons before: %s" % [who_here.call()])
			snap.tag = "close"
			await hub._close("hiro")
			await wait(0.5)
			print("[afterhours] commons after close: %s used=%s" % [who_here.call(), hub.used])
			main.load_map(hub._map(), Vector2i(12, 8), 1)
			await wait(0.3)
			print("[afterhours] commons reloaded: %s" % [who_here.call()])
			for w2 in ["hiro", "pala", "midas"]:
				print("[afterhours] %s is at %s" % [w2, wing.away_spot(w2)])
			# (direct examines below face the player away from the thing, so
			# the harness's accept presses can't start a second examine of it)
			# 2. the dorm scenes
			main.load_map(Building.dorms(), Vector2i(12, 4), 1)
			for room in ["dorm_hiro", "dorm_pala", "dorm_midas"]:
				snap.tag = room
				await main.story.examine({"id": "go:" + room})
				await wait(0.6)
				print("[afterhours] %s: here=%s" % [room, who_here.call()])
				await talk_all.call()
				await main.story.exit({"to": "dorms"})
				await wait(0.4)
			print("[afterhours] seen hiro_asleep=%s pala_map=%s midas_letter=%s gloves=%s letter=%s" % [StoryScenes.seen("hiro_asleep"),
				StoryScenes.seen("pala_map"), StoryScenes.seen("midas_letter"), Game.story.get("hiro_gloves"), Game.story.get("midas_letter")])
			# second visit: no scene, just the pilot
			await main.story.examine({"id": "go:dorm_hiro"})
			await wait(0.5)
			print("[afterhours] hiro's room again: here=%s" % [who_here.call()])
			await main.story.exit({"to": "dorms"})
			# Pala has moved on to the archive now that she's shown you the map
			print("[afterhours] pala now at %s" % [wing.away_spot("pala")])
			# 3. post the letter in Operations
			snap.tag = "ops"
			main.load_map(Building.ops(), Vector2i(15, 3), 0)
			await wait(0.3)
			await main.story.examine({"id": "comm"})
			print("[afterhours] after the booth: letter=%s" % Game.story.get("midas_letter"))
			# 4. Midas dies: Pala on his bunk, then the reply on your desk
			Game.story.midas_dead = true
			Game.story.midas_death_announced = true
			snap.tag = "bunk"
			main.load_map(Building.dorms(), Vector2i(18, 2), 0)
			await main.story.examine({"id": "go:dorm_midas"})
			await wait(0.5)
			print("[afterhours] midas' room: here=%s pala_bunk=%s" % [who_here.call(), StoryScenes.seen("pala_bunk")])
			await main.story.exit({"to": "dorms"})
			await main.story.examine({"id": "go:dorm_midas"})
			await wait(0.4)
			print("[afterhours] midas' room again: here=%s" % [who_here.call()])
			snap.tag = "reply"
			main.load_map(main.story.wing.build("dorm_you"), Vector2i(7, 3), 0)
			await wait(0.3)
			await main.story.examine({"id": "yourdesk"})
			print("[afterhours] reply read=%s" % Game.story.get("midas_reply_read"))
			# 5. the kept-letter branch
			Game.story.midas_letter = "kept"
			main.load_map(main.story.wing.build("dorm_midas"), Vector2i(5, 3), 0)
			await wait(0.3)
			await main.story.examine({"id": "midasdesk"})
			print("[afterhours] took the kept letter: %s" % Game.story.get("midas_letter"))
			main.load_map(main.story.wing.build("dorm_you"), Vector2i(7, 3), 0)
			await wait(0.3)
			await main.story.examine({"id": "yourdesk"})
			main.load_map(Building.ops(), Vector2i(15, 3), 0)
			await wait(0.3)
			await main.story.examine({"id": "comm"})
			print("[afterhours] posted late: %s" % Game.story.get("midas_letter"))
			# 6. early on: Hiro in the gym, Pala in the rec room
			Game.story.midas_dead = false
			Game.story.relationships = {"hiro": 0, "pala": 0, "midas": 0}
			snap.tag = "early"
			for rm in ["room_gym", "room_rec"]:
				main.load_map(main.story.wing.build(rm), Building.room_door(rm.trim_prefix("room_")) + Vector2i(0, -1), 1)
				await wait(0.5)
				print("[afterhours] %s: here=%s" % [rm, who_here.call()])
				await talk_all.call()
			snap.on = false
			get_tree().quit()
		"paradecheck":
			# nobody at the parade stands on (or right against) anyone else
			var mp := Maps.parade()
			var tiles := []
			for n in mp.npcs:
				tiles.append([n.get("id", n.get("who", "")), n.tile])
			var close := []
			for i in tiles.size():
				for j in range(i + 1, tiles.size()):
					var d: Vector2i = (tiles[i][1] as Vector2i) - (tiles[j][1] as Vector2i)
					if absi(d.x) + absi(d.y) < 2 and not (absi(d.x) == 0 and absi(d.y) == 1):
						close.append("%s %s / %s %s" % [tiles[i][0], tiles[i][1], tiles[j][0], tiles[j][1]])
			var fam := []
			for t in tiles:
				var tt: Vector2i = t[1]
				if tt.y >= 12 and tt.x >= 3 and tt.x <= 7:
					fam.append("%s %s" % [t[0], tt])
			print("[paradecheck] %d people, side by side or stacked: %s" % [tiles.size(), close])
			print("[paradecheck] around the family: %s" % [fam])
			get_tree().quit()
		"homecheck":
			# upstairs at home: every event reachable from the hallway, and
			# no two pieces of furniture drawn on top of each other
			Game.new_game()
			Game.player_name = "Ari"
			main.fade_rect.color.a = 0.0
			var w = main.load_map(main.story.prologue._house("home_up"), Vector2i(4, 9), 1)
			await wait(0.3)
			var seen := {Vector2i(4, 9): true}
			var q := [Vector2i(4, 9)]
			while not q.is_empty():
				var c: Vector2i = q.pop_back()
				for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nt: Vector2i = c + dv
					if nt.x >= 0 and nt.y >= 0 and nt.x < w.tw and nt.y < w.th and not w.solid.has(nt) and not seen.has(nt):
						seen[nt] = true
						q.append(nt)
			var bad := []
			# an event counts if any of its tiles can be faced from open floor
			var reach := {}
			for t in w.events:
				for dv in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
					if seen.has(t + dv):
						reach[str(w.events[t].id) + str(t.x / 7)] = true
			for t in w.events:
				if not reach.has(str(w.events[t].id) + str(t.x / 7)):
					bad.append("event %s at %s unreachable" % [w.events[t].id, t])
			var rects := []
			for c in w.ents.get_children():
				if c is Sprite2D and (c as Sprite2D).texture:
					var sp: Sprite2D = c
					rects.append(Rect2(sp.position + sp.offset, sp.texture.get_size()))
			for i in rects.size():
				for j in range(i + 1, rects.size()):
					var r: Rect2 = (rects[i] as Rect2).intersection(rects[j])
					if r.size.x > 2 and r.size.y > 2:
						bad.append("sprites overlap at %s (%s / %s)" % [r, rects[i], rects[j]])
			print("[homecheck] %d events, %d sprites, problems: %s" % [w.events.size(), rects.size(), bad])
			# walk up through each room door off the hallway: it swings open as
			# you reach it and you end up in the room (bugfix_house_upstairs_doors_stay_shut)
			var walked := []
			for d in w.doors:
				w.player.position = Vector2((d.pos as Vector2).x, w.tile_center(Vector2i(0, 9)).y)
				w.player.face(0)
				await wait(0.2)
				var opened := {"v": false}
				_send("up", true)
				for i in 70:
					await get_tree().process_frame
					opened.v = opened.v or d.open
				_send("up", false)
				var row := floori((w.player.position.y - 3) / 16.0)
				var ok: bool = opened.v and row <= 5
				walked.append("%d:%s" % [int((d.pos as Vector2).x / 16), "ok" if ok else "FAIL(opened=%s row=%d)" % [opened.v, row]])
				w.player.position = w.tile_center(Vector2i(10, 9))
				await wait(0.3)
			print("[homecheck] walk through each room door: %s" % ", ".join(walked))
			w.player.position = w.tile_center(Vector2i(4, 4))
			await wait(0.3)
			await shot("home_up_room")
			get_tree().quit()
		"emotecheck":
			# every emote placement case side by side: child and adult,
			# standing, sitting and lying, facing each way, plus a hop
			Game.new_game()
			Game.player_name = "Ari"
			main.fade_rect.color.a = 0.0
			var mp := Maps.commons()
			mp.npcs = []
			mp.props = []
			var w = main.load_map(mp, Vector2i(26, 13), 0)
			w.player.visible = false
			var specs := [Game.player_spec("academy"), Game.cast("mother"), Game.cast("hiro"), Game.cast("instructor")]
			var poses := ["walk", "sit", "lie"]
			var kinds := ["!", "heart", "?", "..."]
			var acts := []
			for si in specs.size():
				for pi in poses.size():
					for d in 4:
						if (poses[pi] == "lie" and d > 0) or (poses[pi] == "sit" and d > 2):
							continue
						var col: int = [0, 4, 7][pi] + d
						var a = w.add_npc({"id": "e%d_%d_%d" % [si, pi, d], "spec": specs[si], "tile": Vector2i(2 + col * 2, 3 + si * 3), "dir": d, "pose": poses[pi]})
						acts.append(a)
			await wait(0.3)
			for k in acts.size():
				acts[k].emote(kinds[k % kinds.size()], 30.0)
			await wait(0.5)
			w.cam_follow = false
			w.cam.position = Vector2(170, 92)
			await wait(0.3)
			await shot("emotes_top")
			w.cam.position = Vector2(170, 162)
			await wait(0.3)
			await shot("emotes_bottom")
			# a hop carries the bubble with it
			acts[0].hop(6.0, 0.6)
			await wait(0.18)
			var hb: Vector2 = acts[0].bubble.position
			var ht: Vector2 = acts[0].head_top()
			print("[emotecheck] mid-hop: bubble tail %.1f px above the head (want %.1f)" % [ht.y - (hb.y + Actor.EMOTE_TAIL.y), Actor.EMOTE_GAP])
			var worst := 0.0
			for a in acts:
				var tip: Vector2 = a.bubble.position + Actor.EMOTE_TAIL
				worst = maxf(worst, absf((a.head_top().y - tip.y) - Actor.EMOTE_GAP))
			print("[emotecheck] %d actors, worst gap error %.1f px" % [acts.size(), worst])
			get_tree().quit()
		"buildcheck":
			# static checks on every hub-building map: arrivals land on open
			# floor, and every door, exit and interactable can be reached
			# from where you arrive
			Game.new_game()
			Game.player_name = "Ari"
			Game.chapter = "hub"
			main.fade_rect.color.a = 0.0
			var ids := ["commons"]
			ids.append_array(Building.PARENT.keys())
			var bad := []
			for id in ids:
				var mp: Dictionary = main.story.wing.build(id)
				var arrivals := []
				var froms: Array = [Building.PARENT.get(id, "")]
				froms.append_array(Building.DOORS.get(id, {}).keys())
				for ex in mp.get("exits", []):
					froms.append(ex.to)
				for fr in froms:
					if fr != "":
						arrivals.append([fr, Building.arrival(id, fr, mp)])
				var w = main.load_map(mp, (arrivals[0][1][0] as Vector2i), 1)
				await wait(0.05)
				var open_t := func(t: Vector2i) -> bool:
					return t.x >= 0 and t.y >= 0 and t.x < w.tw and t.y < w.th and not w.solid.has(t)
				for arr in arrivals:
					if not open_t.call(arr[1][0]):
						bad.append("%s: arrival from %s at %s is blocked" % [id, arr[0], arr[1][0]])
					for ex in mp.get("exits", []):
						if (ex.rect as Rect2i).has_point(arr[1][0]):
							bad.append("%s: arrival from %s at %s is on an exit" % [id, arr[0], arr[1][0]])
				# flood fill from the first arrival
				var start: Vector2i = arrivals[0][1][0]
				var seen := {start: true}
				var q := [start]
				while not q.is_empty():
					var c: Vector2i = q.pop_back()
					for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						var nt: Vector2i = c + dv
						if not seen.has(nt) and open_t.call(nt):
							seen[nt] = true
							q.append(nt)
				var near := func(t: Vector2i) -> bool:
					for dv in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
						if seen.has(t + dv):
							return true
					return false
				for ex in mp.get("exits", []):
					var ok := false
					var r: Rect2i = ex.rect
					for yy in range(r.position.y, r.end.y):
						for xx in range(r.position.x, r.end.x):
							if seen.has(Vector2i(xx, yy)):
								ok = true
					if not ok:
						bad.append("%s: exit to %s unreachable" % [id, ex.to])
				for t in w.events:
					if not seen.has(t) and not near.call(t):
						bad.append("%s: event %s at %s unreachable" % [id, w.events[t].id, t])
				for a in arrivals:
					if not seen.has(a[1][0]):
						bad.append("%s: arrival from %s not connected" % [id, a[0]])
				for npc in mp.get("npcs", []):
					if not near.call(npc.tile) and not seen.has(npc.tile):
						bad.append("%s: npc %s unreachable" % [id, npc.get("id", npc.get("who"))])
				print("[buildcheck] %s %dx%d arrivals=%d reachable=%d events=%d" % [id, w.tw, w.th, arrivals.size(), seen.size(), w.events.size()])
			print("[buildcheck] %d maps, %d problems" % [ids.size(), bad.size()])
			for b in bad:
				print("[buildcheck] BAD ", b)
			get_tree().quit()
		"hubgame":
			# a Pilot Wing game (PK_HG = pingpong / cards / drill) played by a bot
			auto_talk = false
			Game.player_name = "Ari"
			var g := HubGame.new()
			g.auto = OS.get_environment("PK_HUMAN") == ""
			main.ui.add_child(g)
			var snap := {"on": true, "k": 0}
			var snapper := func() -> void:
				while snap.on:
					await wait(0.5)
					await shot("hg_%03d" % snap.k)
					snap.k += 1
			snapper.call()
			var stop := func() -> void:
				await wait(float(OS.get_environment("PK_SECS")) if OS.get_environment("PK_SECS") != "" else 20.0)
				g.auto = false
			stop.call()
			var res: Dictionary = await g.run(OS.get_environment("PK_HG"), Data.EXTRAS[2])
			snap.on = false
			print("[hubgame] %s -> %s ach=%s" % [OS.get_environment("PK_HG"), res, Game.achieved.keys()])
			get_tree().quit()
		"propaganda":
			# the FILES page, the archive's brief reveal, and the rec room TV's
			# special bulletin with its reveal
			Game.new_game()
			Game.player_name = "Ari"
			Game.chapter = "hub"
			for p in ["terra_virex", "glacien_ix"]:
				Game.story.completed_levels[p] = 3
			Game.story.last_mission = "glacien_ix_level_03"
			main.fade_rect.color.a = 0.0
			for id in ["poster", "toy", "news", "cartridge"]:
				Propaganda.find(id)
			await wait(0.5)
			var f := PropagandaScreen.new()
			main.ui.add_child(f)
			f.run()
			await wait(0.5)
			await tap("down", 0.2)
			await shot("prop_files")
			await tap("down", 0.2)
			await tap("down", 0.2)
			await tap("down", 0.2)
			await tap("down", 0.4)
			await shot("prop_files_unfound")
			await tap("cancel", 0.5)
			f.queue_free()
			var snap := {"on": true, "k": 0}
			var snapper := func() -> void:
				while snap.on:
					await wait(0.6)
					await shot("prop_%03d" % snap.k)
					snap.k += 1
			snapper.call()
			main.load_map(Maps.wing_room("archive"), Vector2i(7, 7), 1)
			Game.story.room_archive_seen = true
			await wait(0.5)
			await main.story.wing._brief_reveal()
			main.load_map(Maps.wing_room("rec"), Vector2i(7, 7), 1)
			await wait(0.5)
			var closer := func() -> void:
				await wait(26.0)
				await tap("cancel", 0.3)
			closer.call()
			await main.story.examine({"id": "rec_tv"})
			snap.on = false
			print("[propaganda] found=%d/%d %s footage_seen=%s ach=%s" % [Propaganda.count(), Propaganda.ORDER.size(), Propaganda.found_all().keys(), Game.story.get("footage_seen"), Game.achieved.keys()])
			get_tree().quit()
		"tomato":
			# the rooftop planter across visits once Midas is gone
			Game.new_game()
			Game.chapter = "hub"
			for p in ["terra_virex", "glacien_ix"]:
				Game.story.completed_levels[p] = 3
			Game.story.midas_dead = true
			main.fade_rect.color.a = 0.0
			for step in ["first", "again", "watered"]:
				if step == "watered":
					Game.story.watered_tomato = true
				main.load_map(Maps.wing_room("rooftop"), Vector2i(7, 7), 1)
				Game.story.room_rooftop_seen = true
				await wait(0.6)
				var tom: Sprite2D = main.world.prop_sprite("tomato")
				print("[tomato] %s: planter is %s" % [step, "v2 wilted" if tom.texture == Art.prop("planter", 2) else ("v0 green" if tom.texture == Art.prop("planter", 0) else "v1 tomatoes")])
				await shot("tomato_" + step)
			get_tree().quit()
		"ascend":
			# beat the very last story level and come back to the Commons: the
			# ascension ending should play (PK_SKIP leaves one planet short)
			Game.new_game()
			Game.player_name = "Ari"
			Game.chapter = "hub"
			Game.testing = true
			for pl in Data.PLANETS:
				Game.unlock_planet(pl)
				Game.story.completed_levels[pl] = 3
			var last := OS.get_environment("PK_SKIP") if OS.get_environment("PK_SKIP") != "" else "mechanon_ascens"
			Game.story.completed_levels[last] = 2
			Game.story.interval_count = 9
			print("[ascend] before: all_levels_done=%s" % Game.all_levels_done())
			if OS.get_environment("PK_SKIP") == "":
				Game.mark_completed(last, 3)
			print("[ascend] after last level: all_levels_done=%s automatic=%s" % [Game.all_levels_done(), Game.automatic_ending_type()])
			main.fade_rect.color.a = 0.0
			main.story.hub.enter({"result": "win", "credits": 0})
			for i in 30:
				await wait(1.0)
				if i % 3 == 0:
					await shot("ascend_%02d" % i)
			print("[ascend] ending played: %s (endings so far %s)" % [main.story.endings.kind, Game.history.map(func(h): return h.ending)])
			get_tree().quit()
		"doorwalk":
			# every door and exit, walked through like a player would (keys
			# held, fast and back to back), checking walking mode comes back
			# each time; then a lock with nothing behind it must lift itself
			auto_talk = true
			Game.new_game()
			Game.player_name = "Ari"
			for pl in ["terra_virex", "glacien_ix"]:
				Game.story.completed_levels[pl] = 3
			var pr: StoryPrologue = main.story.prologue
			pr.evening = true
			Game.story.block7_seen = true
			Game.story.wing_seen = true
			main.fade_rect.color.a = 0.0
			var fails := []
			var checks := {"n": 0, "log": []}
			var settle := func() -> bool:
				for k in 250:
					await wait(0.1)
					var cw = main.world
					if cw and is_instance_valid(cw) and not cw.busy and not main.dialog.visible and main.fade_rect.color.a < 0.05:
						return true
				return false
			var can_move := func() -> bool:
				# walking mode is on and at least one direction is open
				var cw = main.world
				if cw.busy or cw.paused or main.dialog.visible:
					return false
				for v in [Vector2(0, -3), Vector2(-3, 0), Vector2(3, 0), Vector2(0, 3)]:
					if not cw.blocked(cw.player.position + v, cw.player):
						return true
				return false
			var step := func(label: String, tile: Vector2i, dir: String, mode: String) -> void:
				var cw = main.world
				cw.player.position = cw.tile_center(tile)
				await wait(0.1)
				if mode == "walk":
					await hold(dir, 0.6)
				else:
					cw.player.face({"up": 1, "down": 0, "left": 3, "right": 2}[dir])
					await tap("accept", 0.2)
				var ok: bool = await settle.call()
				var mv: bool = ok and await can_move.call()
				checks.n += 1
				checks.log.append("%s -> %s" % [label, main.world.def.id])
				print("[doorwalk] %s -> %s settled=%s moved=%s" % [label, main.world.def.id, ok, mv])
				if not ok or not mv:
					fails.append("%s (map %s, settled=%s moved=%s)" % [label, main.world.def.id, ok, mv])
			for rep in int(OS.get_environment("PK_REPS")) if OS.get_environment("PK_REPS") != "" else 3:
				main.load_map(pr._house("home"), Vector2i(20, 4), 1)
				await wait(0.4)
				await step.call("home stairs up", Vector2i(21, 3), "up", "walk")
				await step.call("home_up stairs down", Vector2i(20, 10), "down", "walk")
				await step.call("front door out", Vector2i(15, 3), "up", "walk")
				await step.call("Block 7 door home", Vector2i(9, 3), "up", "walk")
				Game.chapter = "hub"
				main.load_map(main.story.hub._map(), Vector2i(21, 3), 1)
				await wait(0.4)
				await step.call("Commons door to Operations", Vector2i(25, 2), "up", "examine")
				await step.call("leave Operations", Vector2i(8, 8), "down", "walk")
				await step.call("Commons door to the Concourse", Vector2i(21, 2), "up", "examine")
				await step.call("Concourse door to Engineering", Vector2i(6, 2), "up", "examine")
				await step.call("leave Engineering", Vector2i(9, 8), "down", "walk")
				await step.call("Concourse door to the dorms", Vector2i(19, 2), "up", "examine")
				for dr in ["dorm_you", "dorm_hiro", "dorm_wash"]:
					await step.call("dorm door " + dr, Vector2i(Building.DOORS.dorms[dr], 2), "up", "examine")
					await step.call("leave " + dr, Vector2i(4, 5), "down", "walk")
				await step.call("dorms back to the Concourse", Vector2i(12, 4), "down", "walk")
				await step.call("stairs down to the lower deck", Vector2i(1, 4), "down", "walk")
				for id in ["rec", "mess", "gym"]:
					await step.call("lower deck door " + id, Vector2i(Building.DOORS.rec_deck["room_" + id], 2), "up", "examine")
					await step.call("leave " + id, Building.room_door(id) + Vector2i(0, -1), "down", "walk")
				await step.call("stairs up from the lower deck", Vector2i(1, 3), "up", "walk")
				await step.call("stairs up to the upper deck", Vector2i(27, 3), "up", "walk")
				for id in ["archive", "observation", "memorial", "rooftop"]:
					if not StoryWing.unlocked(id):
						continue
					await step.call("upper deck door " + id, Vector2i(Building.DOORS.upper_deck["room_" + id], 2), "up", "examine")
					await step.call("leave " + id, Building.room_door(id) + Vector2i(0, -1), "down", "walk")
				await step.call("stairs down from the upper deck", Vector2i(1, 5), "down", "walk")
				await step.call("Concourse back to the Commons", Vector2i(13, 8), "down", "walk")
				Game.chapter = "prologue"
			print("[doorwalk] path: %s" % ", ".join(checks.log.slice(0, 14)))
			print("[doorwalk] %d door checks, %d stuck: %s" % [checks.n, fails.size(), fails])
			# a lock nobody will lift
			main.world.busy = true
			var t0 := Time.get_ticks_msec()
			while main.world.busy and Time.get_ticks_msec() - t0 < 9000:
				await wait(0.2)
			print("[doorwalk] stale lock lifted=%s after %.1fs" % [not main.world.busy, (Time.get_ticks_msec() - t0) / 1000.0])
			get_tree().quit()
		"stuckcheck":
			# can the player always move after a field cutscene? and does a
			# map-changing interaction keep control locked until it's done?
			Game.new_game()
			Game.player_name = "Ari"
			var pr: StoryPrologue = main.story.prologue
			pr.evening = true
			main.fade_rect.color.a = 0.0
			main.load_map(Maps.block7("evening"), Vector2i(8, 10), 1)
			await wait(0.5)
			var w = main.world
			await main.story.talk(w.actor("tomas"))
			await wait(0.3)
			var moves := []
			for d in ["left", "right", "up", "down"]:
				var before: Vector2 = w.player.position
				await hold(d, 0.35)
				moves.append("%s %.0f" % [d, w.player.position.distance_to(before)])
			print("[stuck] after the bracelet scene: busy=%s moves=%s" % [w.busy, moves])
			await shot("stuck_bracelet")
			# someone parked right on top of you
			var pip = w.actor("pip")
			pip.position = w.player.position + Vector2(3, 0)
			var b2: Vector2 = w.player.position
			await hold("left", 0.35)
			print("[stuck] overlapped by Mike: stepped away %.0f px (want > 0)" % w.player.position.distance_to(b2))
			# a map-changing interaction: entering a Pilot Wing room
			Game.chapter = "hub"
			main.load_map(Building.rec_deck(), Vector2i(7, 2), 1)
			await wait(0.4)
			var unlocked_mid := []
			var watch := {"on": true}
			var watcher := func() -> void:
				while watch.on:
					await get_tree().process_frame
					var cw = main.world
					if cw and is_instance_valid(cw) and cw.def.id == "room_rec" and not cw.busy:
						unlocked_mid.append(Engine.get_process_frames())
			watcher.call()
			main.world.run(main.story.examine.bind({"id": "room:rec"}))
			await wait(0.1)
			while main.world.busy or main.world.def.id != "room_rec":
				await wait(0.1)
			watch.on = false
			print("[stuck] room entry: frames unlocked during the scene=%d, unlocked at the end=%s on %s" % [maxi(0, unlocked_mid.size() - 2), not main.world.busy, main.world.def.id])
			get_tree().quit()
		"commonstalk":
			# the Commons' named recruits and the bot, talked to in the field
			auto_talk = false
			Game.new_game()
			Game.player_name = "Ari"
			Game.chapter = "hub"
			main.fade_rect.color.a = 0.0
			main.load_map(main.story.hub._map(), Vector2i(12, 8), 1)
			await wait(0.5)
			var w = main.world
			var k := 0
			for id in ["rec0", "rec1", "rec2", "rec3", "rec4", "bot"]:
				var act = w.actor(id)
				if act == null:
					continue
				var go := func() -> void:
					await main.story.talk(act)
				go.call()
				await wait(1.6)
				await shot("ct_%d" % k)
				k += 1
				for j in 4:
					await tap("accept", 0.3)
			get_tree().quit()
		"scenes":
			# every staged field moment (StoryScenes), each under the story state
			# that unlocks it; PK_SCENE runs just one
			var all := {"nell_birthday": ["commons", {"interval_count": 2}, {}, 1],
				"pala_files": ["commons", {}, {"pala": 1}, 1],
				"hiro_alone": ["commons", {}, {"hiro": 2}, 1],
				"transfer": ["commons", {}, {}, 4],
				"forgot_name": ["commons", {"last_result": "lose"}, {}, 1],
				"midas_bread": ["mess", {}, {}, 1],
				"argument": ["rooftop", {}, {"hiro": 2, "pala": 2}, 5],
				"pala_note": ["memorial", {"midas_dead": true, "midas_death_announced": true}, {"midas": 2}, 4],
				"barrier": ["parade", {}, {}, 0]}
			var only := OS.get_environment("PK_SCENE")
			var snap := {"on": true, "k": 0, "tag": ""}
			var snapper := func() -> void:
				while snap.on:
					await wait(0.7)
					await shot("sc_%s_%03d" % [snap.tag, snap.k])
					snap.k += 1
			snapper.call()
			for id in all:
				if only != "" and id != only:
					continue
				var spec: Array = all[id]
				Game.new_game()
				Game.player_name = "Ari"
				Game.chapter = "hub" if spec[0] != "parade" else "prologue"
				for k in spec[1]:
					Game.story[k] = spec[1][k]
				var rel := {"hiro": 0, "pala": 0, "midas": 0}
				rel.merge(spec[2], true)
				Game.story.relationships = rel
				var lv := 0
				for pl in Data.PLANETS:
					if lv >= spec[3]:
						break
					Game.story.completed_levels[pl] = mini(3, spec[3] - lv)
					lv += mini(3, spec[3] - lv)
				for other in all:
					if other != id:
						StoryScenes.mark(other)
				snap.tag = id
				snap.k = 0
				main.fade_rect.color.a = 0.0
				match spec[0]:
					"commons":
						main.load_map(main.story.hub._map(), Vector2i(12, 12), 1)
						await wait(0.4)
						await main.story.scenes.commons_scene()
					"parade":
						main.load_map(Maps.parade(), Vector2i(23, 10), 3)
						await wait(0.4)
						await main.story.scenes.barrier()
					_:
						var rm := Maps.wing_room(spec[0])
						rm.npcs = rm.npcs.duplicate()
						rm.npcs.append_array(main.story.scenes.room_cast(spec[0]))
						main.load_map(rm, Vector2i(7, 7), 1)
						await wait(0.4)
						await main.story.scenes.room_scene(spec[0])
				print("[scenes] %s played=%s" % [id, StoryScenes.seen(id)])
				await wait(0.8)
			snap.on = false
			get_tree().quit()
		"npctalk":
			# every talkable person, three talks each, under three story states
			Game.new_game()
			Game.player_name = "Ari"
			var states := [["fresh", {}, 0],
				["middle", {"block7_seen": true, "bracelet": true, "last_result": "win"}, 4],
				["late", {"midas_dead": true, "last_result": "lose"}, 7]]
			for st in states:
				Game.new_game()
				for k in st[1]:
					Game.story[k] = st[1][k]
				var lv := 0
				for p in Data.PLANETS:
					if lv >= st[2]:
						break
					Game.story.completed_levels[p] = mini(3, st[2] - lv)
					lv += mini(3, st[2] - lv)
				Game.vars.letter_choice = "resolve" if st[0] == "middle" else "silent"
				print("[npctalk] ---- %s (done=%d) ----" % [st[0], Game.completed_count()])
				for key in NpcTalk.data():
					var said := []
					var inst := "crowd3" if key.ends_with(".crowd") else ("rec1" if key.ends_with(".rec") else "")
					for i in 3:
						var l := NpcTalk.line(key, inst)
						said.append("-" if l.is_empty() else l[1])
					var rep: bool = said[0] == said[1] or said[1] == said[2]
					print("[npctalk] %s%s  %s" % [key, "  REPEAT!" if rep else "", "  |  ".join(said)])
			get_tree().quit()
		"house":
			# both floors of home: walk into your room through its door, then
			# take the stairs down and back up
			Game.new_game()
			Game.player_name = "Ari"
			auto_talk = false
			var pr: StoryPrologue = main.story.prologue
			pr.evening = true
			main.fade_rect.color.a = 0.0
			var w = main.load_map(pr._house("home"), Vector2i(16, 5), 0)
			w.cam_follow = true
			await wait(0.8)
			await shot("house_ground")
			w.player.position = w.tile_center(Vector2i(6, 5))
			await wait(0.4)
			await shot("house_kitchen")
			w.player.position = w.tile_center(Vector2i(21, 4))
			await hold("up", 0.7)
			await wait(1.2)
			w = main.world
			print("[house] after stairs up: map=%s at %s" % [w.def.id, Vector2i(w.player.position / 16.0)])
			await shot("house_up")
			w.player.position = w.tile_center(Vector2i(4, 9)) + Vector2(4, 0)   # a little off centre
			var door: Dictionary = w.doors[0]
			print("[house] door shut before=%s" % [not door.open])
			await hold("up", 0.35)
			await wait(0.1)
			print("[house] door open in the doorway=%s at %s" % [door.open, w.player.position])
			await shot("house_door")
			await hold("up", 0.8)
			print("[house] walked into the bedroom: tile=%s (want y<=5)" % [Vector2i(w.player.position / 16.0)])
			await shot("house_bedroom")
			await wait(0.6)
			print("[house] door shut again=%s" % [not door.open])
			w.player.position = w.tile_center(Vector2i(20, 9))
			await hold("down", 0.9)
			await wait(1.2)
			print("[house] after stairs down: map=%s at %s" % [main.world.def.id, Vector2i(main.world.player.position / 16.0)])
			await shot("house_back_down")
			w = main.world
			w.player.position = w.tile_center(Vector2i(21, 4))
			await hold("up", 0.7)
			await wait(1.2)
			w = main.world
			w.player.position = w.tile_center(Vector2i(2, 4))
			w.player.face(1)
			await tap("accept", 0.4)
			await wait(0.2)
			print("[house] back up, bed asks to sleep=%s" % main.dialog.visible)
			await shot("house_bed")
			get_tree().quit()
		"prologue":
			Game.new_game()
			Game.player_name = "Ari"
			main.story.begin("prologue")
			for i in 40:
				await wait(1.5)
				await shot("prologue_%02d" % i)
				var w = main.world
				if w and w.marker and w.marker.visible and not w.busy and w.def.id == "home":
					# up the stairs
					w.player.position = w.tile_center(Vector2i(21, 4))
					await hold("up", 0.7)
				elif w and w.marker and w.marker.visible and not w.busy and w.def.id == "home_up":
					w.player.position = w.tile_center(Vector2i(2, 4))
					w.player.face(1)
					await tap("accept", 0.5)
				elif w and w.marker and w.marker.visible and not w.busy and w.def.id == "parade":
					w.player.position = w.tile_center(Vector2i(18, 9))
					await hold("left", 0.4)
			get_tree().quit()
		"glassesscene":
			# the Instructor's welcome in the orientation hall, a frame a second
			Game.new_game()
			Game.player_name = "Ari"
			Game.chapter = "academy"
			main.story.begin("academy")
			for i in 30:
				await wait(1.0)
				await shot("glassesscene_%02d" % i)
			get_tree().quit()
		"hallexit":
			# the recruits filing out of the orientation hall, a frame every 0.3 s
			Game.new_game()
			Game.player_name = "Ari"
			Game.chapter = "academy"
			main.story.begin("academy")
			var k := 0
			for i in 400:
				await wait(0.3)
				var w = main.world
				if w and w.def.get("id", "") == "hall" and w.actor("rec0") != null and w.actor("rec0").scripted:
					await shot("hallexit_%03d" % k)
					k += 1
				elif k > 0:
					break
			get_tree().quit()
		"paradeboard":
			# the parade from taking your place in line to the transport
			# leaving; a frame every PK_EVERY s (default 0.4)
			Game.new_game()
			Game.player_name = "Ari"
			Game.chapter = "prologue"
			main.fade_rect.color.a = 0.0
			main.load_map(Maps.parade(), Vector2i(17, 9), 1)
			await wait(0.3)
			var every := float(OS.get_environment("PK_EVERY")) if OS.get_environment("PK_EVERY") != "" else 0.4
			var snap := {"on": true, "k": 0}
			var snapper := func() -> void:
				while snap.on:
					await wait(every)
					await shot("pb_%03d" % snap.k)
					snap.k += 1
			snapper.call()
			var go := func() -> void:
				await main.story.prologue.trigger("lineup")
			go.call()
			# PK_PICK: which answer to "Where do you focus?" (0 parents,
			# 1 Protektors, 2 recruits)
			var pick := int(OS.get_environment("PK_PICK")) if OS.get_environment("PK_PICK") != "" else 0
			var picked := false
			for i in 1500:
				await wait(0.04)
				if not picked and main.dialog.get_children().any(func(c): return c is Menu):
					picked = true
					auto_talk = false
					await wait(0.3)
					for j in pick:
						await tap("down", 0.15)
					await tap("accept", 0.2)
					auto_talk = true
				if main.world == null or main.world.def.get("id", "") != "parade":
					break
			snap.on = false
			get_tree().quit()
		"walldoor":
			# doors in a wall face open as you reach them and close behind you
			Game.new_game()
			Game.player_name = "Ari"
			main.fade_rect.color.a = 0.0
			for spec in [[Maps.block7("evening"), Vector2i(9, 3)], [Building.map("commons"), Vector2i(21, 3)]]:
				var w = main.load_map(spec[0], spec[1], 0)
				await wait(0.4)
				await shot("wd_%s_0_arrive" % w.def.id)
				await hold("down", 0.7)
				await wait(0.2)
				await shot("wd_%s_1_away" % w.def.id)
				await hold("up", 0.45)
				await wait(0.2)
				await shot("wd_%s_2_back" % w.def.id)
				print("[walldoor] %s doors=%d open=%s" % [w.def.id, w.doors.size(), w.doors.map(func(d): return d.open)])
			get_tree().quit()
		"nightdoor":
			# the night before the parade: your mother comes in through your door
			Game.new_game()
			Game.player_name = "Ari"
			Game.chapter = "prologue"
			main.fade_rect.color.a = 0.0
			main.load_map(Maps.home_up(), Vector2i(2, 4), 0)
			await wait(0.3)
			var go := func() -> void:
				await main.story.prologue._night()
			go.call()
			for i in 50:
				await wait(0.3)
				await shot("nd_%03d" % i)
			get_tree().quit()
		"scarf":
			# Mother's scarf: given at bedtime, first worn at the parade. A
			# sheet of the player's spec through the story (home clothes,
			# parade, academy), then the night scene played into the parade.
			Game.new_game()
			Game.player_name = "Ari"
			Game.chapter = "prologue"
			var sheet := Image.create_empty(4 * 3 * 34, 3 * 34, false, Image.FORMAT_RGBA8)
			sheet.fill(Color("3a3548"))
			var row := 0
			for st in [["prologue", "home"], ["prologue", "parade"], ["hub", "academy"]]:
				Game.chapter = st[0]
				for lk in Data.LOOKS.size():
					Game.look = lk
					var sp: Dictionary = Game.player_spec(st[1])
					for d in 3:
						var img: Image = ArtPeople.render(sp, [0, 2, 1][d], 0).img
						sheet.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i((lk * 3 + d) * 34 + 1, row * 34 + 1))
				print("[scarf] %s/%s scarf=%s id=%s" % [st[0], st[1], Game.player_spec(st[1]).get("scarf", false), Game.player_spec(st[1]).id])
				row += 1
			sheet.resize(sheet.get_width() * 3, sheet.get_height() * 3, Image.INTERPOLATE_NEAREST)
			sheet.save_png(out + "/scarf_sheet.png")
			Game.look = 0
			Game.chapter = "prologue"
			main.fade_rect.color.a = 0.0
			main.load_map(Maps.home_up(), Vector2i(2, 4), 0)
			await wait(0.3)
			var go := func() -> void:
				await main.story.prologue._night()
			go.call()
			for i in 140:
				await wait(1.0)
				await shot("scarf_%03d" % i)
				var w = main.world
				if w and w.marker and w.marker.visible and not w.busy and w.def.id == "parade":
					print("[scarf] parade portrait scarf=%s" % Game.player_spec().get("scarf", false))
					break
			print("[scarf] story.scarf=%s" % Game.story.get("scarf", false))
			get_tree().quit()
		"glasses":
			# every glasses wearer (the Instructor's monocle and the shades for comparison): down, side,
			# up, in each mood, plus the down view zoomed like a portrait
			var specs: Array = [Data.CAST.instructor, Data.CAST.okafor, TvShows.FORECASTER, TvSerial.BRICK]
			var moods := ["", "smile", "sad", "angry", "shock", "+blink"]
			var sheet := Image.create_empty((3 + moods.size()) * 34, specs.size() * 34, false, Image.FORMAT_RGBA8)
			sheet.fill(Color("3a3548"))
			for r in specs.size():
				var col := 0
				for d in [0, 2, 1]:
					var img: Image = ArtPeople.render(specs[r], d, 0, "").img
					sheet.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(col * 34 + 1, r * 34 + 1))
					col += 1
				for m in moods:
					var img: Image = ArtPeople.render(specs[r], 0, 0, m).img
					sheet.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(col * 34 + 1, r * 34 + 1))
					col += 1
			sheet.resize(sheet.get_width() * 4, sheet.get_height() * 4, Image.INTERPOLATE_NEAREST)
			sheet.save_png(out + "/glasses_sheet.png")
			print("[glasses] sheet saved")
			get_tree().quit()
		"bracelet":
			# Juno and Tomas's ribbon bracelet: a sheet of the player's spec
			# without it, then with it (home, parade, academy; every look;
			# down / side / up, walk frames and a paddle pose), then the gift
			# played on Block 7 with the field sprite before and after.
			Game.new_game()
			Game.player_name = "Ari"
			var sheet := Image.create_empty(4 * 5 * 34, 6 * 34, false, Image.FORMAT_RGBA8)
			sheet.fill(Color("3a3548"))
			var row := 0
			for has in [false, true]:
				Game.story.bracelet = has
				for st in [["prologue", "home"], ["prologue", "parade"], ["hub", "academy"]]:
					Game.chapter = st[0]
					for lk in Data.LOOKS.size():
						Game.look = lk
						var sp: Dictionary = Game.player_spec(st[1])
						sp.held = "paddle:blue"
						var cells := [[0, 0, "walk"], [2, 0, "walk"], [1, 0, "walk"], [2, 1, "walk"], [2, 4, "strike"]]
						for k in cells.size():
							var c: Array = cells[k]
							var img: Image = ArtPeople.render(sp, c[0], c[1], "", c[2]).img
							sheet.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i((lk * 5 + k) * 34 + 1, row * 34 + 1))
					print("[bracelet] has=%s %s/%s bracelet=%s id=%s" % [has, st[0], st[1], Game.player_spec(st[1]).get("bracelet", false), Game.player_spec(st[1]).id])
					row += 1
			sheet.resize(sheet.get_width() * 3, sheet.get_height() * 3, Image.INTERPOLATE_NEAREST)
			sheet.save_png(out + "/bracelet_sheet.png")
			Game.look = 0
			Game.chapter = "prologue"
			Game.story.bracelet = false
			var pr: StoryPrologue = main.story.prologue
			pr.evening = true
			main.fade_rect.color.a = 0.0
			main.load_map(Maps.block7("evening"), Vector2i(8, 10), 1)
			await wait(0.5)
			var w = main.world
			print("[bracelet] before gift: sprite bracelet=%s" % w.player.spec.get("bracelet", false))
			await shot("bracelet_before")
			await main.story.talk(w.actor("tomas"))
			await wait(0.3)
			w.player.face(0)
			await wait(0.2)
			print("[bracelet] after gift: story=%s sprite bracelet=%s portrait bracelet=%s" % [Game.story.get("bracelet", false), w.player.spec.get("bracelet", false), Game.player_spec().get("bracelet", false)])
			await shot("bracelet_after")
			get_tree().quit()
		"academy":
			Game.new_game()
			Game.player_name = "Ari"
			Game.chapter = "academy"
			main.story.begin("academy")
			for i in 60:
				await wait(1.5)
				await shot("academy_%02d" % i)
				var w = main.world
				if w and w.marker and w.marker.visible and w.def.id == "corridor" and not w.busy:
					w.player.position = w.tile_center(Vector2i(25, 3))
					await hold("right", 0.6)
				if main.mission_layer.get_child_count() > 0:
					bot = true
			get_tree().quit()
		"hub":
			Game.new_game()
			Game.player_name = "Ari"
			Game.chapter = "hub"
			Game.mark_completed("terra_virex", 1)
			var mode := OS.get_environment("PK_HUB")
			if mode == "late":
				Game.story.relationships = {"hiro": 3, "pala": 2, "midas": 2}
				Game.story.midas_dead = true
				Game.story.home_contacts = 1
				Game.mark_completed("terra_virex", 3)
				Game.mark_completed("glacien_ix", 2)
			main.story.begin("hub")
			await wait(4.0)
			await shot("hub_0")
			await wait(4.0)
			await shot("hub_1")
			var w = main.world
			var hiro: Actor = w.actor("hiro")
			w.player.position = hiro.position + Vector2(0, 14)
			w.player.face(1)
			await wait(0.3)
			await tap("accept", 0.8)
			await shot("hub_hiro")
			await wait(6.0)
			await shot("hub_2")
			await tap("cancel", 0.6)
			auto_talk = false
			await shot("hub_menu")
			await tap("accept", 0.5)
			auto_talk = true
			await main.story.wing.go("ops")
			await wait(0.5)
			await shot("hub_ops")
			w = main.world
			w.player.position = w.tile_center(Vector2i(9, 6))
			w.player.face(1)
			await wait(0.5)
			await tap("accept", 1.0)
			await wait(3.0)
			await shot("starmap")
			get_tree().quit()
		"ending":
			Game.new_game()
			Game.player_name = "Ari"
			main.load_map(Maps.commons(), Vector2i(12, 12), 1)
			main.story.endings.play(OS.get_environment("PK_END"))
			for i in 16:
				await wait(1.5)
				await shot("ending_%02d" % i)
				var w = main.world
				if w and w.def.id == "launch_wing" and w.marker and w.marker.visible:
					w.player.position = w.tile_center(Vector2i(22, 3))
					await hold("right", 0.6)
			get_tree().quit()
		"loop":
			Game.new_game()
			Game.player_name = "Ari"
			Game.chapter = "hub"
			Game.mark_completed("terra_virex", 1)
			main.story.begin("hub")
			await wait(5.0)
			var w = main.world
			var pala: Actor = w.actor("pala")
			w.player.position = pala.position + Vector2(0, 14)
			w.player.face(1)
			await wait(0.3)
			await tap("accept", 0.5)
			await wait(14.0)
			await shot("loop_after_pala")
			await main.story.wing.go("ops")
			await wait(0.5)
			w = main.world
			w.player.position = w.tile_center(Vector2i(9, 6))
			w.player.face(1)
			await wait(0.3)
			await tap("accept", 0.5)
			while not _has_starmap():
				await wait(0.3)
			await wait(4.0)
			await shot("loop_starmap")
			auto_talk = false
			await tap("accept", 0.8)
			await tap("accept", 0.6)
			bot = true
			auto_talk = true
			for i in 50:
				await wait(2.0)
				if i % 5 == 0:
					await shot("loop_%02d" % i)
				if main.world and main.world.visible and main.mission_layer.get_child_count() == 0 and i > 10:
					break
			await wait(4.0)
			await shot("loop_back")
			print("rel pala=", Game.relationship("pala"), " completed=", Game.completed_count(), " interval=", Game.story.interval_count, " credits=", Game.credits())
			get_tree().quit()
		"introcheck":
			Game.player_name = "Ari"
			Game.chapter = "hub"
			if OS.get_environment("PK_DEPLOY") != "":
				main.load_map(Maps.commons(), Vector2i(12, 12), 1)
				main.story.hub.deploy("terra_virex_level_01")
			elif OS.get_environment("PK_FROM") == "planet":
				# the first story mission's hand-over: the planet close up on a cinematic
				var c := Cinema.open()
				var big := c.sprite(Art.planet("green_planet", 128, 0), Vector2(160, 90))
				big.scale = Vector2.ONE * Mission.intro_close_scale() * 16.0 / 128.0
				await wait(0.5)
				await shot("intro_cover")
				main.start_mission("terra_virex_level_01", false, true, c, {}, false, "planet")
			else:
				main.start_mission("terra_virex_level_01", false, true)
			var n := int(OS.get_environment("PK_N")) if OS.get_environment("PK_N") != "" else 45
			var step := float(OS.get_environment("PK_STEP")) if OS.get_environment("PK_STEP") != "" else 0.1
			for i in n:
				await get_tree().create_timer(step).timeout
				await shot("intro_%02d" % i)
			get_tree().quit()
		"portraits":
			auto_talk = false
			Game.chapter = "hub"
			Game.player_name = "Ari"
			main.load_map(Maps.commons(), Vector2i(12, 8), 1)
			for who in ["hiro", "you", "instructor", "pala"]:
				main.story.say(who, "Checking how this portrait sits in the dialog box.", "")
				await wait(1.6)
				await shot("pt_" + who)
				await tap("accept", 0.4)
			get_tree().quit()
		"brows":
			# the cast's faces in every mood: portraits (zoom 3) and field
			# sprites front and side, saved as one sheet (PK_OUT/brows.png)
			Game.player_name = "Ari"
			var specs := [Game.player_spec("academy"), Game.cast("hiro"), Game.cast("pala"), Game.cast("midas"),
				Game.cast("mother"), Game.cast("father"), Game.cast("instructor"), Game.cast("okafor")]
			if OS.get_environment("PK_BROWS") == "types":
				# both brow types on the same faces (the player's looks), plus a
				# light-haired face and one in glasses
				specs = []
				for bt in ArtPeople.BROW_TYPES:
					for lk in [0, 3]:
						var sp: Dictionary = Data.LOOKS[lk].duplicate()
						sp.merge({"id": "bt%d%s" % [lk, bt], "brows": bt, "top": Pal.ROSE, "jacket": Data.JACKET})
						specs.append(sp)
					var gl: Dictionary = Data.LOOKS[1].duplicate()
					gl.merge({"id": "btg%s" % bt, "brows": bt, "glasses": true, "top": Pal.SAGE})
					specs.append(gl)
			var moods := ["", "smile", "sad", "cry", "angry", "shock", "terrified", "hollow", "closed"]
			var cw := 72
			var ch := 72 + 40
			var img := Image.create(cw * moods.size(), ch * specs.size(), false, Image.FORMAT_RGBA8)
			img.fill(Color("1a1626"))
			for r in specs.size():
				for c in moods.size():
					var pt: Image = Art.portrait(specs[r], moods[c], false, false, 3).get_image()
					img.blend_rect(pt, Rect2i(Vector2i.ZERO, pt.get_size()), Vector2i(c * cw + 0, r * ch))
					for k in 2:
						var sp: Image = Art.person(specs[r], [0, 2][k], 0, moods[c], "walk").get_image()
						sp.resize(sp.get_width() * 1, sp.get_height() * 1, Image.INTERPOLATE_NEAREST)
						img.blend_rect(sp, Rect2i(Vector2i.ZERO, sp.get_size()), Vector2i(c * cw + 4 + k * 34, r * ch + 74))
			img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
			img.save_png(out + "/brows.png")
			print("[brows] saved %dx%d" % [img.get_width(), img.get_height()])
			get_tree().quit()
		"facecheck":
			auto_talk = false
			Game.chapter = "hub"
			main.load_map(Maps.commons(), Vector2i(12, 8), 1)
			main.story.say("pala", "This is a long line of dialog so that the typewriter keeps running for a good few seconds while we watch her mouth move and wait for a blink to happen.", "")
			var states := []
			for i in 160:
				await get_tree().process_frame
				await get_tree().process_frame
				await get_tree().process_frame
				states.append("%s talking=%s" % [main.dialog._face_state, main.dialog._talking])
			var c := {}
			for st in states:
				c[st] = c.get(st, 0) + 1
			print("face states: ", c)
			get_tree().quit()
		"looks":
			var img := Image.create_empty(4 * 76, 2 * 76, false, Image.FORMAT_RGBA8)
			img.fill(Color("1a1622"))
			for i in Data.LOOKS.size():
				Game.look = i
				for j in 2:
					var sp := Game.player_spec("home" if j == 0 else "academy")
					var im := ArtPortraits.from_sprite(sp, "").img
					img.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(i * 76 + 2, j * 76 + 2))
			img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
			img.save_png(out + "/looks.png")
			get_tree().quit()
		"planetcheck":
			var img := Image.create_empty(4 * 92, 92, false, Image.FORMAT_RGBA8)
			img.fill(Color("0e1119"))
			for f in 4:
				var im := ArtMission.planet("green_planet", 84, f * 8).img
				img.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(f * 92 + 2, 2))
			img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
			img.save_png(out + "/planet.png")
			get_tree().quit()
		"titlefade":
			main.title()
			for i in 6:
				await wait(0.5)
				await shot("tf_%d" % i)
			get_tree().quit()
		"endtitle":
			Game.new_game()
			Game.player_name = "Ari"
			main.load_map(Maps.commons(), Vector2i(12, 12), 1)
			main.story.endings.play(OS.get_environment("PK_END"))
			var got := false
			for i in 120:
				await wait(1.0)
				var w = main.world
				if w and w.def.id == "launch_wing" and w.marker and w.marker.visible and not w.busy:
					w.player.position = w.tile_center(Vector2i(22, 3))
					await hold("right", 0.6)
				for c in main.cine_layer.get_children():
					if c is TitleScreen:
						got = true
				if got:
					break
				if not main.dialog.visible:
					await tap("accept", 0.2)
			await wait(1.0)
			await shot("endtitle")
			print("returned to title: ", got)
			get_tree().quit()
		"endflow":
			Game.new_game()
			Game.player_name = "Ari"
			Game.chapter = "hub"
			Game.mark_completed("terra_virex", 1)
			Game.story.relationships.pala = 3
			main.story.begin("hub")
			# The Commons plays its arrival lines first: wait until it is free,
			# then walk up to Pala wherever she stands and talk, trying again
			# until her conversation has started.
			var talked := false
			for i in 120:
				await wait(0.5)
				# the talk has really happened once the story moved: an ending was
				# asked for or a Pala conversation was recorded (her lines in the
				# arrival scene don't count)
				if Game.story.get("story_ending_requested", false) or (Game.story.get("conversations", []) as Array).any(func(c): return c.get("choice", "") == "pala"):
					talked = true
					break
				var w0 = main.world
				if not is_instance_valid(w0) or w0.def.id != "commons":
					continue
				if main.dialog.visible:
					await tap("accept", 0.2)
					continue
				if w0.busy:
					continue
				var pala: Actor = w0.actor("pala")
				if pala == null:
					continue
				w0.player.position = pala.position + Vector2(0, 14)
				w0.player.face(1)
				await wait(0.2)
				await tap("accept", 0.6)
			print("[endflow] talked to pala=%s" % talked)
			var got := false
			for i in 150:
				await wait(1.0)
				var w = main.world
				if is_instance_valid(w) and w.def.id == "launch_wing" and w.marker and w.marker.visible and not w.busy:
					w.player.position = w.tile_center(Vector2i(22, 3))
					await hold("right", 0.6)
				for c in main.cine_layer.get_children():
					if c is TitleScreen:
						got = true
				if got:
					break
				if not main.dialog.visible:
					await tap("accept", 0.2)
			await wait(1.5)
			await shot("endflow")
			print("returned to title: ", got, " chapter=", Game.chapter)
			get_tree().quit()
		"credits":
			await _credits()
			get_tree().quit()
		"musicroom":
			await _musicroom()
			get_tree().quit()
		"feedback":
			await _feedback()
			get_tree().quit()
		"steam":
			await load("res://tools/steam_tests.gd").new(self).run()
			get_tree().quit()
		"traffic":
			await _traffic()
			get_tree().quit()
		"beamcheck":
			# Beam Shot: pierces a line of tanks at once and can be swept onto a target
			auto_talk = false
			Game.story.weapons = ["basic", "beam"]
			Game.story.weapon = "beam"
			main.start_mission("terra_virex_level_01", true, false)
			await wait(1.0)
			var m: Mission = main.mission_layer.get_child(0)
			m.timeline = []
			m._aim_mode = "key"
			var line := []
			for d in [70.0, 120.0, 170.0]:
				m._spawn({"enemy_type": "drone_tank", "spawn_side": "north"})
				var th: Threat = m.threats[m.threats.size() - 1]
				th.lp = Mission.CENTER + Vector2(0, -d)
				th.move_speed = 0.0
				line.append(th)
			m._spawn({"enemy_type": "drone_tank", "spawn_side": "east"})
			var side: Threat = m.threats[m.threats.size() - 1]
			side.lp = Mission.CENTER + Vector2(140, 0)
			side.move_speed = 0.0
			for th in m.threats:
				print("before hp ", th.hp)
			m.facing = Vector2.UP
			m._fire_cd = 0.0
			m._try_fire()
			await wait(0.08)
			await shot("beam_fire")
			# sweep the beam toward the side target while it is still active
			for i in 8:
				m.facing = Vector2.UP.rotated(PI / 2.0 * (i + 1) / 8.0)
				await get_tree().process_frame
			await shot("beam_sweep")
			print("beam active after sweep: ", not m.beam.is_empty())
			for th in line:
				print("line hp ", th.hp if is_instance_valid(th) else -1.0)
			print("side hp ", side.hp if is_instance_valid(side) else -1.0)
			await wait(0.4)
			print("beam ended: ", m.beam.is_empty(), " can refire right away: ", m._try_fire())
			await wait(1.0)
			print("refire after cooldown: ", m._try_fire())
			get_tree().quit()
		"missilecheck":
			# Auto Missile levels 1-3: bought in the Workshop, one missile per level per volley
			auto_talk = false
			Game.testing = true
			Game.story.credits = 5000
			Game.mark_completed("terra_virex", 5)
			main.load_map(Maps.commons(), Vector2i(6, 12), 1)
			main.workshop()
			await wait(1.2)
			var ws: Workshop = null
			for c in main.ui.get_children():
				if c is Workshop:
					ws = c
			print("start: missile level ", Game.missile_level(), " credits ", Game.credits(), " upgrades ", Game.story.upgrades, " specials ", Game.story.specials)
			for k in 4:
				for i in ws.rows.size():
					if ws.rows[i].get("id", "") == "missile":
						ws.menu.index = i
						ws._describe(i)
				await wait(0.3)
				if k == 1:
					await shot("ws_missile")
				print("row: ", ws.rows[ws.menu.index].text, " ", ws.rows[ws.menu.index].right, " stat: ", ws.d_stat.text)
				await tap("accept", 0.8)
			print("missile level ", Game.missile_level(), " specials ", Game.story.specials, " credits ", Game.credits())
			await tap("cancel", 1.2)
			for lvl in [1, 2, 3]:
				Game.story.upgrades.missile = lvl
				main.start_mission("terra_virex_level_01", true, false)
				await wait(1.0)
				var m: Mission = main.mission_layer.get_child(main.mission_layer.get_child_count() - 1)
				m.timeline = []
				for d in [0.0, 90.0, 180.0, 270.0]:
					m._spawn({"enemy_type": "drone_tank", "spawn_side": "north"})
					var th: Threat = m.threats[m.threats.size() - 1]
					th.lp = Mission.CENTER + Vector2.from_angle(deg_to_rad(d)) * (120.0 + d * 0.2)
					th.move_speed = 0.0
				m._missile_t = 0.0
				for i in 3:
					await get_tree().process_frame
				var tg := {}
				for ms in m.missiles:
					if ms.target != null:
						tg[ms.target.get_instance_id()] = true
				if lvl == 3:
					await wait(0.15)
					await shot("missile_volley")
				print("level ", lvl, " loadout ", m.lo.missile, " missiles ", m.missiles.size(), " distinct targets ", tg.size())
				m.queue_free()
				await wait(0.3)
			get_tree().quit()
		"eyesroll":
			# badge contact: gasp, eyes roll up, then the sync flash
			auto_talk = false
			var c := Cinema.open()
			c.show_tex(Art.cine("badge_bg"), 0.0)
			var bs := c.sprite(Art.cine("badge", 1), Vector2(160, 104), 1.0)
			var nm := Art.shadow_label("ARI", Pal.FROST)
			nm.position = Vector2(-Art.text_width(nm.text) / 2.0, 8)
			bs.add_child(nm)
			await wait(0.5)
			Sfx.play("gasp", 1.0, -2.0)
			print("gasp stream: ", Sfx.sounds["gasp"].get_class(), " length ", Sfx.sounds["gasp"].get_length())
			var done := [false]
			var roll := func() -> void:
				await c.eyes_roll(1.2)
				done[0] = true
			roll.call()
			for i in 4:
				await wait(0.28)
				await shot("eyes_%d" % i)
			while not done[0]:
				await get_tree().process_frame
			print("eyes_roll returned: ", done[0])
			var to_warp := func() -> void:
				c.clear_sprites()
				c.show_tex(null, 0.0)
				c.effect = "warp"
				c.effect_k = 1.0
				c.set_vignette(0.75, 0.0)
			var faded := [false]
			var cross := func() -> void:
				await c.eyes_fade(to_warp, 0.6, 0.4, 2.0)
				faded[0] = true
			cross.call()
			for i in 6:
				await wait(0.5)
				await shot("eyes_after_%d" % i)
			await wait(0.2)
			print("fade returned: ", faded[0])
			get_tree().quit()
		"firecheck":
			auto_talk = false
			var fw := OS.get_environment("PK_WEAPON")
			if fw != "":
				Game.story.weapons = ["basic", fw]
				Game.story.weapon = fw
			main.start_mission("terra_virex_level_01", true, false)
			await wait(1.0)
			var m: Mission = main.mission_layer.get_child(0)
			var mx := 0
			var shots := 0
			# hold fire
			_send("accept", true)
			for i in 90:
				var before := m.bolts.size()
				await get_tree().process_frame
				shots += maxi(0, m.bolts.size() - before)
				mx = maxi(mx, m.bolts.size())
			_send("accept", false)
			print("weapon ", m.lo.weapon, " held fire, shots: ", shots, " max in flight: ", mx)
			await wait(1.0)
			mx = 0
			# mash fire as fast as possible (a press every 2 frames)
			for i in 30:
				_send("accept", true)
				await get_tree().process_frame
				_send("accept", false)
				await get_tree().process_frame
				mx = maxi(mx, m.bolts.size())
			print("mashed fire, max in flight: ", mx)
			get_tree().quit()
		"opening":
			auto_talk = false
			Game.new_game()
			main.story.begin("prologue")
			for i in 5:
				await wait(1.6)
				await shot("open_%d" % i)
			get_tree().quit()
		"warpcine":
			auto_talk = false
			var c := Cinema.open()
			c.effect = "warp"
			c.effect_k = 1.0
			c.set_vignette(0.75, 0.0)
			for i in 4:
				await wait(0.5)
				await shot("warpcine_%d" % i)
			get_tree().quit()
		"screens":
			auto_talk = false
			Game.testing = true
			Game.story.credits = 420
			Game.mark_completed("terra_virex", 3)
			Game.mark_completed("glacien_ix", 1)
			Game.story.training = {"block": 2, "shoot": 1, "combo": 0}
			main.load_map(Maps.commons(), Vector2i(6, 12), 1)
			main.workshop()
			await wait(1.2)
			await shot("workshop")
			await tap("down", 0.2)
			await tap("down", 0.2)
			await tap("accept", 1.0)
			await shot("workshop_bought")
			for i in 9:
				await tap("down", 0.15)
			await shot("workshop_weapons")
			await tap("cancel", 1.2)
			main.training()
			await wait(1.5)
			await shot("training")
			await tap("right", 0.3)
			await tap("accept", 0.5)
			await shot("training_tiers")
			print("credits now ", Game.credits(), " upgrades ", Game.story.upgrades)
			get_tree().quit()
		"weaponshot":
			auto_talk = false
			Game.testing = true
			var img := Image.create_empty(4 * 90, 90, false, Image.FORMAT_RGBA8)
			var col := 0
			for w in ["basic", "wave", "beam", "auto"]:
				Game.story.weapons = ["basic", "wave", "beam", "auto"]
				Game.story.weapon = w
				var td := Training.build("block", 0)
				main.start_mission(td.level_id, false, false, null, td, true)
				await wait(2.4)
				var m: Mission = main.mission_layer.get_child(main.mission_layer.get_child_count() - 1)
				m._aim_mode = "key"
				m.facing = Vector2(1, -1).normalized()
				for k in 3:
					m._fire_cd = 0.0
					m._try_fire()
					await wait(0.04)
				await RenderingServer.frame_post_draw
				var full := get_viewport().get_texture().get_image()
				full.convert(Image.FORMAT_RGBA8)
				img.blit_rect(full, Rect2i(150, 10, 90, 90), Vector2i(col * 90, 0))
				print(w, " in flight: ", m.bolts.size())
				col += 1
				m.queue_free()
				await wait(0.3)
			img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
			img.save_png(out + "/weapons.png")
			get_tree().quit()
		"orientation":
			# the story's guided orientation, from the choice before the badge.
			# PK_MODE: "" the bot plays it; idle: nobody turns or fires (a hit
			# must cost nothing and the lesson must not advance); leave: retreat
			# from the pause menu. The story has to carry on after each.
			# story: the whole chapter from its opening to the badge, at 3x.
			if OS.get_environment("PK_MODE") == "story":
				await _orientation_story()
			else:
				await _orientation_test(OS.get_environment("PK_MODE"))
			get_tree().quit()
		"trainlap":
			Game.testing = true
			Game.story.credits = 0
			main.load_map(Maps.commons(), Vector2i(6, 12), 1)
			main.training()
			await wait(1.5)
			auto_talk = false
			await tap("accept", 0.6)
			await tap("accept", 0.6)
			bot = true
			for i in 60:
				await wait(1.0)
				if _has_training():
					break
			print("after drill: credits=", Game.credits(), " training=", Game.story.training)
			get_tree().quit()
		"achscreen":
			auto_talk = false
			Game.testing = true
			var now := int(Time.get_unix_time_from_system())
			for id in ["aim_10", "aim_25", "block_10", "flawless_1", "unlock_glacien_ix", "clear_terra_virex", "ending_partial_pala", "ending_ascended", "all_training"]:
				Game.achieved[id] = now
			Game.achv_stats = {"best_shot_streak": 37, "best_block_chain": 18, "flawless_count": 3}
			var scr := AchievementsScreen.new()
			main.cine_layer.add_child(scr)
			scr.run()
			await wait(1.0)
			await shot("ach_all")
			await tap("right", 0.3)
			await tap("right", 0.3)
			await tap("down", 0.5)
			await shot("ach_scrolled")
			await tap("down", 0.3)
			await tap("down", 0.6)
			await shot("ach_down")
			for k in 6:
				await tap("up", 0.15)
			await tap("right", 0.2)
			await tap("right", 0.6)
			await shot("ach_tab")
			main.toast_achievement(Achievements.find("clear_glacien_ix"))
			await wait(0.8)
			await shot("ach_toast")
			get_tree().quit()
		"achplay":
			# real play with achievements live (PK_ACH points at a scratch file)
			Game.testing = false
			Game.player_name = "Ari"
			Game.chapter = "hub"
			bot = true
			auto_talk = false
			main.start_mission("terra_virex_level_01", false, false)
			for i in 110:
				await wait(1.0)
				if main.mission_layer.get_child_count() == 0:
					break
			print("achieved: ", Game.achieved.keys(), " stats: ", Game.achv_stats)
			get_tree().quit()
		"slots":
			auto_talk = false
			print("after migration: slot1=", Game.slot_info(1), " profile unlocked=", Game.profile.unlocked, " upgrades=", Game.profile.upgrades, " weapons=", Game.profile.weapons)
			main.title()
			await wait(5.0)
			await tap("down", 0.4)
			await shot("slots_title")
			await tap("accept", 1.2)
			await shot("slots_new")
			await tap("down", 0.3)
			await tap("accept", 1.5)
			await shot("slots_keep")
			await tap("accept", 0.3)
			await tap("accept", 1.5)
			for k in 4:
				await tap("down", 0.1)
			await tap("right", 0.1)
			await tap("right", 0.1)
			await tap("accept", 2.0)
			auto_talk = true
			await wait(4.0)
			print("slot2 after new game=", Game.slot_info(2), " active slot=", Game.slot, " loadout=", Game.loadout())
			auto_talk = false
			main.dialog.close()
			for c in main.cine_layer.get_children():
				c.queue_free()
			if main.world:
				main.world.queue_free()
				main.world = null
			var s2 := SlotScreen.new()
			s2.setup("load")
			main.cine_layer.add_child(s2)
			main.fade_rect.color.a = 0.0
			await wait(1.0)
			await shot("slots_load")
			get_tree().quit()
		"slotlogic":
			auto_talk = true
			Game.player_name = "Kai"
			Game.start_new_game(2, false)
			main.story.begin("prologue")
			await wait(2.0)
			print("A slot2=", Game.slot_info(2))
			# buy an upgrade in slot 2: it should carry over to every slot
			if not Game.story.specials.has("missile"):
				Game.story.specials.append("missile")
			Game.save()
			Game.start_new_game(3, true)
			Game.player_name = "Rin"
			Game.save()
			print("B stripped slot3 loadout=", Game.loadout(), " info=", Game.slot_info(3))
			Game.load_slot(1)
			print("C slot1 chapter=", Game.chapter, " name=", Game.player_name, " credits=", Game.credits(), " loadout=", Game.loadout())
			Game.load_profile()
			print("D profile specials=", Game.profile.specials, " unlocked=", Game.profile.unlocked, " most recent=", Game.most_recent_slot())
			get_tree().quit()
		"resume":
			await _resume_test()
			get_tree().quit()
		"mapcheck":
			await _mapcheck()
			get_tree().quit()
		"markers":
			await _markers_test()
			get_tree().quit()
		"menutext":
			Game.testing = true
			auto_talk = false
			main.load_map(Maps.commons(), Vector2i(12, 8), 1)
			await wait(0.5)
			await tap("cancel", 0.6)
			await tap("down", 0.2)
			await tap("down", 0.2)
			await tap("accept", 1.5)
			await shot("menutext")
			get_tree().quit()
		"victory":
			# Results panel straight after a clear; PK_LEVEL picks the level so
			# unlocks can be included (level 3 of a world unlocks the next).
			Game.testing = true
			var lv := OS.get_environment("PK_LEVEL") if OS.get_environment("PK_LEVEL") != "" else "terra_virex_level_01"
			main.start_mission(lv, false, false)
			await wait(1.5)
			var m: Mission = main.mission_layer.get_child(main.mission_layer.get_child_count() - 1)
			m.score = 1234
			m._begin_victory()
			for i in 4:
				await wait(1.5)
				await shot("victory_%d" % i)
			get_tree().quit()
		"freeloadout":
			# Free Missions fly with no power-ups; story missions keep them;
			# run_mission's dev flags still apply
			Game.testing = true
			Game.story.upgrades.cooldown = 3
			Game.story.upgrades.armor = 3
			Game.story.upgrades.missile = 3
			Game.story.specials = ["missile", "ext_shield"]
			Game.story.weapons = ["basic", "wave", "beam", "auto"]
			Game.story.weapon = "beam"
			for mode in [["free", true, false], ["story", false, false], ["free+dev", true, true]]:
				Game.dev_loadout = mode[2]
				main.start_mission("terra_virex_level_01", mode[1], false)
				await wait(1.0)
				var m: Mission = main.mission_layer.get_child(main.mission_layer.get_child_count() - 1)
				print("[freeloadout] %s: arcade=%s lo=%s red_hp=%s" % [mode[0], m.arcade, m.lo, m.red_hp])
				await shot("freeloadout_%s" % mode[0])
				m.queue_free()
				await wait(0.5)
			get_tree().quit()
		"comms":
			# A long transmission in the comms pane, shot as it types and scrolls.
			Game.testing = true
			main.start_mission("terra_virex_level_01", false, false)
			await wait(1.0)
			var m: Mission = main.mission_layer.get_child(main.mission_layer.get_child_count() - 1)
			m._comms_queue.clear()
			m._comms("SYSTEM", "Multiple hostile signatures converging on the northern hemisphere. Shield harmonics unstable. Recalibrating the defensive lattice now, stand by for further instructions, pilot.", 30.0, 3.0)
			for i in 20:
				await wait(0.8)
				await shot("comms_%d" % i)
			get_tree().quit()
		"blink":
			# Idle actors blink on their own; so does the pilot status portrait.
			Game.testing = true
			main.load_map(Maps.hall(), Vector2i(5, 9), 0)
			var w = main.world
			w.busy = true
			var seen := {}
			var shot_taken := false
			for i in 360:
				await get_tree().process_frame
				if w.player.blinking:
					seen["player"] = int(seen.get("player", 0)) + 1
					if not shot_taken:
						shot_taken = true
						await shot("blink_field")
			print("player blink frames: ", seen)
			var ps := PilotStatus.new()
			main.ui.add_child(ps)
			var shut := 0
			for i in 360:
				await get_tree().process_frame
				if ps.blink_t <= 0.0:
					shut += 1
					if shut == 2:
						await shot("blink_menu")
			print("menu blink frames: ", shut)
			get_tree().quit()
		"choices":
			# Every ask() in the scripts: does the question fit one 3-line page,
			# and does the choice menu stay on screen, clear of the portrait?
			Game.testing = true
			var re := RegEx.new()
			re.compile("(?s)ask\\(\\s*\"([^\"]*)\"(?:\\s*%\\s*\\[[^\\]]*\\])?\\s*,\\s*\\[([^\\]]*)\\]\\s*(?:,\\s*\"([^\"]*)\")?")
			var opt_re := RegEx.new()
			opt_re.compile("\"([^\"]*)\"")
			var d: DialogBox = main.dialog
			auto_talk = false
			main.fade_rect.color.a = 0.0
			main.load_map(Maps.hall(), Vector2i(5, 9), 0)
			main.world.busy = true
			var worst := []
			var problems := 0
			for f in ["main", "pilot_status", "story_prologue", "story_academy", "story_hub"]:
				var src := FileAccess.get_file_as_string("res://scripts/%s.gd" % f)
				for mt in re.search_all(src):
					var q := mt.get_string(1).replace("%d", "3").replace("%s", "WWWWWWWW")
					var opts: Array = []
					for om in opt_re.search_all(mt.get_string(2)):
						opts.append(om.get_string(1))
					var who := mt.get_string(3)
					var pages := d.paginate(q)
					var w := 0
					for o in opts:
						w = maxi(w, Art.text_width(o))
					var h := opts.size() * 10 + 7
					var r := Rect2(312 - w - 22, 124 - h, w + 20, h)
					var portrait := who == "system"
					var issues := []
					if pages.size() > 1:
						issues.append("question needs %d pages" % pages.size())
					if r.position.x < 4 or r.position.y < 4:
						issues.append("menu off screen")
					if portrait and r.intersects(Rect2(8, 40, 78, 78)):
						issues.append("menu overlaps portrait")
					problems += issues.size()
					print("%-14s q_lines=%d menu=%s %s | %s" % [f, d.paginate(q)[0].count("\n") + 1, r, "OK" if issues.is_empty() else str(issues), q])
					worst.append({"q": q, "opts": opts, "who": who, "w": w * 100 + opts.size()})
			print("choice problems: ", problems)
			# show the widest and the tallest menus on screen
			worst.sort_custom(func(a, b): return a.w > b.w)
			# plus the longest question
			var longest: Dictionary = worst[0]
			for c in worst:
				if Art.text_width(c.q) > Art.text_width(longest.q):
					longest = c
			worst.insert(1, longest)
			for i in 2:
				var c: Dictionary = worst[i]
				var sp: Array = main.story.speaker(c.who)
				d.ask(c.q, c.opts, sp[0], sp[1])
				await wait(2.5)
				await shot("choices_%d" % i)
				tap("accept")
				await wait(0.4)
			get_tree().quit()
		"walkcheck":
			main.load_map(Maps.hall(), Vector2i(5, 9), 1)
			var w = main.world
			w.busy = true
			var act: Actor = w.actor("instructor")
			var frames := {}
			act.walk_to([w.tile_center(Vector2i(10, 12))], 40.0)
			var pf := {}
			w.player.walk_to([w.tile_center(Vector2i(1, 9))], 40.0)
			for i in 60:
				await get_tree().process_frame
				frames[act.frame] = true
				pf[w.player.frame] = true
				if i % 12 == 6:
					await shot("walk_%d" % i)
			print("npc frames seen: ", frames.keys(), " player frames seen: ", pf.keys())
			get_tree().quit()
		"escape":
			var e := Escape.new()
			main.cine_layer.add_child(e)
			e.run()
			for i in 6:
				await wait(2.0)
				await shot("escape_%d" % i)
			get_tree().quit()


# ----------------------------------------------------- run_mission devtools ---
# PK_TEST=devpanel: ./run_mission's backtick debug panel and god mode.

func _backtick() -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = KEY_QUOTELEFT
		e.keycode = KEY_QUOTELEFT
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func _click(p: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = p
		e.global_position = p
		get_viewport().push_input(e)
		await get_tree().process_frame


func _devpanel() -> void:
	var lv := OS.get_environment("PK_LEVEL")
	if lv == "":
		lv = "terra_virex_level_02"
	Game.player_name = "Tester"
	Game.chapter = "hub"
	Game.testing = true
	Game.dev_god = false
	main.start_mission(lv, true, false)
	await wait(3.0)
	var m: Mission = main.mission_layer.get_children().filter(func(c): return c is Mission)[0]
	await _backtick()
	await wait(0.3)
	pcheck("devpanel: backtick opens the panel and pauses", m.paused and m.get_children().any(func(c): return c is DevPanel))
	var t0 := m.level_t
	await wait(1.0)
	pcheck("devpanel: mission clock stops while open", is_equal_approx(m.level_t, t0))
	await shot("devpanel_open")
	await tap("accept", 0.3)
	pcheck("devpanel: accept ticks God mode", Game.dev_god)
	await shot("devpanel_god_on")
	await _backtick()
	await wait(0.3)
	pcheck("devpanel: backtick closes it and resumes", not m.paused and not m.get_children().any(func(c): return c is DevPanel))
	var hp0 := m.hp
	await wait(30.0)
	await shot("devpanel_god_play")
	pcheck("devpanel: god mode takes hits (%d) without losing HP or dying" % m.dev_god_hits, m.dev_god_hits > 0 and m.hp == hp0 and m.alive)
	pcheck("devpanel: GOD tag shown", m._dev_tag != null and m._dev_tag.visible)
	# mouse: click God mode off, then Close
	await _backtick()
	await wait(0.3)
	await _click(Vector2(115, 76 + 3 + 4))
	await wait(0.3)
	pcheck("devpanel: clicking God mode unticks it", not Game.dev_god)
	await _click(Vector2(115, 76 + 33 + 4))
	await wait(0.3)
	pcheck("devpanel: clicking Close resumes", not m.paused)
	pcheck("devpanel: GOD tag hidden", not m._dev_tag.visible)
	# Esc closes it too
	await _backtick()
	await wait(0.3)
	await tap("cancel", 0.4)
	pcheck("devpanel: Esc closes it", not m.paused)
	# outside run_mission the key does nothing
	Game.testing = false
	await _backtick()
	await wait(0.3)
	pcheck("devpanel: key ignored outside run_mission", not m.paused)
	Game.testing = true
	var hits0 := m.hits_taken
	await wait(30.0)
	pcheck("devpanel: with god mode off hits count again (%d)" % (m.hits_taken - hits0), m.hits_taken > hits0 or not m.alive)


func rwait(t: float) -> void:
	## Real seconds, whatever Engine.time_scale is (the dev Speed and catch-up change it).
	await get_tree().create_timer(t, true, false, true).timeout


func _cur_mission() -> Mission:
	var ms: Array = main.mission_layer.get_children().filter(func(c): return c is Mission and not c.finished and c.is_inside_tree())
	return ms[0] if not ms.is_empty() else null


func _wait_running(timeout: float = 30.0) -> Mission:
	## The next mission instance once it is running and any catch-up is over.
	var t := 0.0
	while t < timeout:
		var m := _cur_mission()
		if m and m.running and not m._dev_catching:
			return m
		await rwait(0.1)
		t += 0.1
	return null


func _same_spawns(a: Array, b: Array) -> bool:
	## The replay's spawns match the first run's, apart from 'echo' spawns,
	## which follow where the player was facing.
	var n := 0
	for i in mini(a.size(), b.size()):
		if a[i][1] != b[i][1] or a[i][2] != b[i][2]:
			print("[devpanel] spawn %d differs: %s vs %s" % [i, a[i], b[i]])
			return false
		n += 1
	return n >= 5


func _devtimeline() -> void:
	## PK_TEST=devtimeline: the panel's Time slider (jumps forward and back,
	## seeded replays), Speed and a jump to a boss.
	var lv := OS.get_environment("PK_LEVEL")
	if lv == "":
		lv = "terra_virex_level_02"
	Game.player_name = "Tester"
	Game.chapter = "hub"
	Game.testing = true
	Game.dev_god = true
	# the ./run_mission loop: restart after every result, intro off
	var loop := func():
		while true:
			var jumping := Game.dev_jump >= 0.0
			var res: Dictionary = await main.start_mission(lv, true, false)
			print("[devpanel] result ", res.get("result"))
	loop.call()
	var m := await _wait_running()
	await rwait(14.0)
	var first: Array = m.dev_spawn_log.duplicate()
	# forward: Time row, +20 s, accept jumps now
	await _backtick()
	await rwait(0.3)
	await tap("down", 0.15)
	var t_open := m.level_t
	for i in 20:
		await tap("right", 0.05)
	var p: DevPanel = m.get_children().filter(func(c): return c is DevPanel)[0]
	pcheck("devtimeline: right steps the target 1 s each (%.1f -> %.1f)" % [t_open, p.target], absf(p.target - (roundf(t_open) + 20.0)) < 0.01)
	await shot("devtimeline_panel")
	var want := p.target
	var t0 := Time.get_ticks_msec()
	await tap("accept", 0.1)
	m = await _wait_running()
	var took := (Time.get_ticks_msec() - t0) / 1000.0
	pcheck("devtimeline: forward jump lands at %.1f (wanted %.1f, %.1f s real)" % [m.level_t, want, took], m != null and m.level_t >= want - 0.1 and m.level_t < want + 1.5)
	pcheck("devtimeline: replay spawns match the first run", _same_spawns(first, m.dev_spawn_log))
	pcheck("devtimeline: sound back on after catch-up", not AudioServer.is_bus_mute(0))
	pcheck("devtimeline: god mode restored", Game.dev_god)
	await shot("devtimeline_after_jump")
	# rewind by mouse: click the bar near its start, close with backtick
	await _backtick()
	await rwait(0.3)
	p = m.get_children().filter(func(c): return c is DevPanel)[0]
	await _click(Vector2(DevPanel.BAR.position.x + 1.0 + (DevPanel.BAR.size.x - 3.0) * 3.0 / p.end_t, DevPanel.BAR.get_center().y))
	want = p.target
	await _backtick()
	m = await _wait_running()
	pcheck("devtimeline: rewind by clicking the bar lands at %.1f (wanted %.1f)" % [m.level_t, want], m != null and want <= 4.0 and m.level_t >= want - 0.1 and m.level_t < want + 1.5)
	# speed: 2x
	await _backtick()
	await rwait(0.3)
	await tap("down", 0.15)
	await tap("down", 0.15)
	await tap("right", 0.15)
	await tap("cancel", 0.3)
	var a := m.level_t
	await rwait(3.0)
	var rate := (m.level_t - a) / 3.0
	pcheck("devtimeline: Speed 2x runs the clock about twice as fast (%.2f)" % rate, Game.dev_speed == 2.0 and rate > 1.6 and rate < 2.3)
	await _backtick()
	await rwait(0.3)
	await tap("down", 0.15)
	await tap("down", 0.15)
	await tap("left", 0.15)
	await tap("cancel", 0.3)
	pcheck("devtimeline: back to 1x", Game.dev_speed == 1.0 and Engine.time_scale == 1.0)
	# to the end: drag the target to the far right of the bar
	await _backtick()
	await rwait(0.3)
	p = m.get_children().filter(func(c): return c is DevPanel)[0]
	await _click(DevPanel.BAR.end - Vector2(1, 7))
	await shot("devtimeline_to_end")
	t0 = Time.get_ticks_msec()
	await _backtick()
	m = await _wait_running(90.0)
	took = (Time.get_ticks_msec() - t0) / 1000.0
	var boss_live: bool = m != null and m.bosses.any(func(b): return is_instance_valid(b) and not b.dying)
	print("[devtimeline] end jump: level_t=%.1f boss=%s finished=%s (%.1f s real)" % [m.level_t if m else -1.0, boss_live, m.finished if m else true, took])
	pcheck("devtimeline: a jump to the end reaches the boss or the end", m == null or boss_live or m.level_t >= p.end_t - 1.5)
	await rwait(1.0)
	await shot("devtimeline_end")


# ------------------------------------------------------------ void sentinel ---
# PK_TEST=sentinel: Umbra Vacua 02's mini-boss. Its lunge on a turn is blocked
# by the shield (back toward it) and staggers it open; key steps don't set it
# off; it never lunges while open; and the fight can be won without god mode.

func _swing(m: Mission, to: Vector2, frames: int = 5) -> void:
	var a0 := m.facing.angle()
	var d := wrapf(to.angle() - a0, -PI, PI)
	for i in frames:
		m.facing = Vector2.from_angle(a0 + d * float(i + 1) / frames)
		await get_tree().process_frame


func _sentinel() -> void:
	Game.player_name = "Tester"
	Game.chapter = "hub"
	Game.testing = true
	Game.dev_god = false
	Game.dev_jump = 62.5
	main.start_mission("umbra_vacua_level_02", true, false)
	var m := await _wait_running(60.0)
	var b: Boss = null
	var t := 0.0
	while t < 20.0:
		for x in m.bosses:
			if is_instance_valid(x) and x.boss_id == "void_sentinel" and x._enter_t <= 0.0 and x._intro_t <= 0.0:
				b = x
		if b:
			break
		await rwait(0.1)
		t += 0.1
	pcheck("sentinel: reached the fight", b != null)
	if b == null:
		return
	var to_b := func() -> Vector2: return (b.lp - m.CENTER).normalized()
	var integ := func() -> float: return m.hp + m.red_hp
	# a single 45-degree key step doesn't lunge
	m.facing = -to_b.call()
	# that snap was a swing of its own: let any lunge, stagger and cooldown pass
	await rwait(0.1)
	t = 0.0
	while t < 6.0 and (b._lunging > 0.0 or b._stagger_t > 0.0 or b._rotate_cd > 0.0 or b.open):
		m.facing = -to_b.call()
		await rwait(0.1)
		t += 0.1
	await rwait(0.4)
	m.facing = m.facing.rotated(PI / 4.0)
	await rwait(0.4)
	pcheck("sentinel: one 45-degree step doesn't lunge", b._lunging <= 0.0 and b._stagger_t <= 0.0)
	# blocked lunge: face it, then swing your back to it
	m.facing = to_b.call()
	await rwait(0.6)
	var hp0: float = integ.call()
	await _swing(m, -to_b.call())
	var shot_taken := false
	t = 0.0
	while t < 3.0 and b._stagger_t <= 0.0:
		m.facing = -to_b.call()
		await get_tree().process_frame
		t += get_process_delta_time()
		if b._lunging > 0.4 and not shot_taken:
			shot_taken = true
			await shot("sentinel_lunge")
	await shot("sentinel_stagger")
	pcheck("sentinel: a swing sets off the lunge and the shield blocks it (stagger)", b._stagger_t > 0.0)
	pcheck("sentinel: blocking it costs no integrity (%.1f -> %.1f)" % [hp0, integ.call()], is_equal_approx(integ.call(), hp0))
	await rwait(0.35)
	await shot("sentinel_reeling")
	pcheck("sentinel: staggered open", b.open)
	# while open: turn and shoot freely, no lunge
	var bhp := b.hp
	var lunged := false
	await _swing(m, to_b.call(), 3)
	while b.open:
		m.facing = to_b.call()
		m._try_fire(true)
		lunged = lunged or b._lunging > 0.0
		await get_tree().process_frame
	pcheck("sentinel: no lunge while open, and shots land (%.1f -> %.1f)" % [bhp, b.hp], not lunged and b.hp < bhp)
	# unblocked: swing to side-on, the lunge lands
	await rwait(max(0.0, b._rotate_cd) + 0.3)
	m.facing = to_b.call().orthogonal()
	await rwait(0.5)
	hp0 = integ.call()
	await _swing(m, -to_b.call().orthogonal(), 6)
	t = 0.0
	while t < 3.0 and is_equal_approx(integ.call(), hp0):
		m.facing = -to_b.call().orthogonal()
		await get_tree().process_frame
		t += get_process_delta_time()
	pcheck("sentinel: a lunge you don't block still hits (%.1f -> %.1f)" % [hp0, integ.call()], integ.call() < hp0)
	# the fight: back to it until it opens, then turn and shoot
	var staggers := 0
	var was := false
	var hits0 := m.hits_taken
	t = 0.0
	while t < 90.0 and is_instance_valid(b) and not b.dying and m.alive:
		var dv: Vector2 = to_b.call()
		if b.open:
			m.facing = dv
			m._try_fire(true)
		else:
			m.facing = -dv
		if b._stagger_t > 0.0 and not was:
			staggers += 1
		was = b._stagger_t > 0.0
		await get_tree().process_frame
		t += get_process_delta_time()
	print("[sentinel] fight: %.1f s, %d staggers, %d hits taken, integrity %.1f, boss dead=%s" % [t, staggers, m.hits_taken - hits0, integ.call(), not is_instance_valid(b) or b.dying])
	pcheck("sentinel: beatable without god mode", m.alive and (not is_instance_valid(b) or b.dying))


func _runboss() -> void:
	## ./run_boss's fight: for each boss (PK_BOSS, or every boss in
	## data/bosses.json) the cut-down mission is only that boss (plus any
	## partner) on its home planet, no level waves, and the bot beats it with
	## god mode on. PK_INTRO=off skips the staged entrances.
	Game.player_name = "Tester"
	Game.chapter = "hub"
	Game.testing = true
	Game.dev_loadout = true
	# PK_GOD=0: a real fight (the bot can lose); PK_DEATHSHOTS=1: frames of
	# the boss's death (and, with the intro on, its entrance)
	Game.dev_god = OS.get_environment("PK_GOD") != "0"
	var deathshots := OS.get_environment("PK_DEATHSHOTS") == "1"
	_apply_loadout()
	bot = true
	auto_talk = false
	var intro := OS.get_environment("PK_INTRO") != "off"
	var ids: Array = [OS.get_environment("PK_BOSS")] if OS.get_environment("PK_BOSS") != "" else Boss.defs().keys()
	var fails := 0
	for bid in ids:
		var d: Dictionary = main.boss_fight_data(bid, intro)
		var kinds := {}
		var bosses_in := []
		for e in d.events:
			kinds[str(e.type)] = true
			if str(e.type).begins_with("spawn_") and str(e.type) != "spawn_enemy":
				bosses_in.append(str(e.boss_id))
		var ok_data: bool = bosses_in.has(bid) and not kinds.has("spawn_enemy")
		print("[runboss] %s: %s (%s) events=%d bosses=%s waves=%s" % [bid, d.planet_type, d.level_id, d.events.size(), bosses_in, kinds.has("spawn_enemy")])
		main.start_mission(str(d.level_id), true, false, null, d)
		var m := await _wait_running(60.0)
		var t := 0.0
		var seen := false
		var hurt_shot := false
		var shots_entry := {}
		var death_n := 0
		var result := ""
		while t < 240.0:
			var step := 0.1 if deathshots and not seen else 0.5
			await wait(step)
			t += step
			if m == null or not is_instance_valid(m) or m.finished:
				result = "win" if seen and m != null and is_instance_valid(m) and m.alive else "ended"
				break
			if deathshots:
				var ent: Array = m.bosses.filter(func(x): return is_instance_valid(x) and x.boss_id == bid and x._enter_t > 0.0)
				if not ent.is_empty() and not shots_entry.has(int(ent[0]._enter_t * 4.0)):
					shots_entry[int(ent[0]._enter_t * 4.0)] = true
					await shot("runboss_%s_enter_%d" % [bid, shots_entry.size()])
			if deathshots and seen and death_n < 6:
				var dy: Array = threats_dying(m, bid)
				if not dy.is_empty():
					death_n += 1
					await shot("runboss_%s_death_%d" % [bid, death_n])
					await wait(0.45)
			if not seen and m.bosses.any(func(x): return is_instance_valid(x) and x.boss_id == bid):
				seen = true
				await wait(2.5)
				await shot("runboss_%s" % bid)
			if seen and not hurt_shot:
				var hb: Array = m.bosses.filter(func(x): return is_instance_valid(x) and x.boss_id == bid and not x.dying and x.hp < x.max_hp * 0.3)
				if not hb.is_empty():
					hurt_shot = true
					await shot("runboss_%s_hurt" % bid)
			if seen and m.bosses.all(func(x): return not is_instance_valid(x) or x.dying) and (not deathshots or death_n >= 6 or threats_dying(m, bid).is_empty()):
				result = "win"
				break
			if not m.alive:
				result = "lost"
				break
		var ok: bool = ok_data and seen and result == "win"
		if not ok:
			fails += 1
		print("[runboss] %s %s: spawned=%s result=%s in %.0fs (integrity %.0f, god %s)" % ["PASS" if ok else "FAIL", bid, seen, result if result != "" else "timeout", t, m.hp + m.red_hp if is_instance_valid(m) else -1.0, Game.dev_god])
		# let the mission finish its outro before the next one
		var w := 0.0
		while main.mission_layer.get_child_count() > 0 and w < 30.0:
			await wait(0.5)
			w += 0.5
			_send("accept", true)
			_send("accept", false)
		await wait(1.0)
	print("[runboss] done, %d failed" % fails)


func _shipsheet() -> void:
	## A contact sheet of a warship boss (PK_BOSS, default aegis_relay) at
	## 1x and 4x: every heading, shut and open, each damage stage and the
	## transform poses. Saved as shipsheet_1x.png / shipsheet_4x.png.
	var bid := OS.get_environment("PK_BOSS") if OS.get_environment("PK_BOSS") != "" else "aegis_relay"
	var bd: Dictionary = Boss.defs().get(bid, {})
	var bc: Array = bd.get("color", [0.5, 0.5, 0.5])
	var col := Color(bc[0], bc[1], bc[2])
	var d := int(round(float(bd.get("size", 150)) * Mission.K))
	var cells := []
	if str(bd.art.get("shape", "")) == "escort":
		# shut and open round the compass, the shutters sliding, the charge
		for h in 16:
			cells.append(ArtEnemyTerra.escort(d, h * 45 / 2, h % 4, 0 if h < 8 else ArtEnemyTerra.ESCORT_STEPS, false))
		for k in ArtEnemyTerra.ESCORT_STEPS + 1:
			cells.append(ArtEnemyTerra.escort(d, 90, k, k, false))
		for h in 4:
			cells.append(ArtEnemyTerra.escort(d, h * 90, h, 0, true))
	for h in (0 if not cells.is_empty() else ArtMission.SHIP_HEADINGS):
		cells.append(ArtMission.warship(bd.art, col, d, h, h % 4, h % 2 == 1, 0, {}))
	if str(bd.art.get("shape", "")) == "warship":
		for dmg in 3:
			cells.append(ArtMission.warship(bd.art, col, d, 12, 0, false, dmg, {}))
			cells.append(ArtMission.warship(bd.art, col, d, 12, 1, true, dmg, {}))
		for p in [{"wings": 0.0, "bays": 0.0, "dish": 0.0}, {"wings": 0.5, "bays": 0.5, "dish": 0.5}, {"wings": 1.0, "bays": 1.0, "dish": 1.0}]:
			cells.append(ArtMission.warship(bd.art, col, d, 12, 2, false, 0, p))
	var cw: int = cells[0].w
	var cols := 8
	var rows := int(ceil(cells.size() / float(cols)))
	var img := Image.create_empty(cols * cw, rows * cw, false, Image.FORMAT_RGBA8)
	img.fill(Pal.INK)
	for i in cells.size():
		var src: Image = cells[i].img
		img.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), Vector2i((i % cols) * cw, (i / cols) * cw))
	img.save_png("%s/shipsheet_1x.png" % out)
	img.resize(img.get_width() * 4, img.get_height() * 4, Image.INTERPOLATE_NEAREST)
	img.save_png("%s/shipsheet_4x.png" % out)
	print("[shipsheet] %s: %d cells of %dpx" % [bid, cells.size(), cw])


func _bossxf() -> void:
	## Boss phase transforms (PK_BOSS, default aegis_relay): forces each phase
	## change and checks that the arena zooms in and back, nothing moves or
	## hurts during it (player HP, boss clock, no shots), the pose lands, and
	## the fight resumes. Screenshots mid-transform. PK_CALM=1: shake Off,
	## which must play it without the zoom.
	var bid := OS.get_environment("PK_BOSS") if OS.get_environment("PK_BOSS") != "" else "aegis_relay"
	Game.player_name = "Tester"
	Game.chapter = "hub"
	Game.testing = true
	Game.dev_god = false
	var calm := OS.get_environment("PK_CALM") == "1"
	var shake0 = Game.settings.get("shake", 2)
	if calm:
		Game.settings.shake = 0
	var d: Dictionary = main.boss_fight_data(bid, false)
	main.start_mission(str(d.level_id), true, false, null, d)
	var m := await _wait_running(60.0)
	var b: Boss = null
	while b == null:
		await rwait(0.2)
		for x in m.bosses:
			if is_instance_valid(x) and x.boss_id == bid and x._enter_t <= 0.0:
				b = x
	await rwait(2.0)
	for i in range(1, b.phases.size()):
		var ph: Dictionary = b.phases[i]
		if not ph.has("transform"):
			continue
		var until_prev := float(b.phases[i - 1].get("until", 0.0))
		b.hp = b.max_hp * until_prev - 0.5
		var hp0: float = m.hp + m.red_hp
		b._set_phase(b._phase_for_hp())
		pcheck("bossxf: phase %d transform started" % i, not m._xf.is_empty())
		var clock0: float = b._clock
		var lt0: float = m.level_t
		var max_zoom := 1.0
		var t := 0.0
		var shots_n := 0
		while not m._xf.is_empty() and t < 4.0:
			await get_tree().process_frame
			t += get_process_delta_time()
			max_zoom = maxf(max_zoom, m.view.scale.x)
			shots_n = maxi(shots_n, m.shots.size())
			if t > 0.8 and t - get_process_delta_time() <= 0.8:
				await shot("bossxf_p%d_mid%s" % [i, "_calm" if calm else ""])
		print("[bossxf] phase %d: %.2fs, max zoom %.2f, pose %s" % [i, t, max_zoom, b.pose])
		pcheck("bossxf: phase %d ended in time" % i, m._xf.is_empty() and t < 3.0)
		pcheck("bossxf: phase %d zoom %s" % [i, "off (calm)" if calm else "in"], is_equal_approx(max_zoom, 1.0) if calm else max_zoom > 1.2)
		pcheck("bossxf: phase %d view reset" % i, m.view.scale == Vector2.ONE and m.view.position == Vector2.ZERO)
		pcheck("bossxf: phase %d nothing hurt the player" % i, is_equal_approx(m.hp + m.red_hp, hp0))
		pcheck("bossxf: phase %d froze the boss clock and level clock" % i, is_equal_approx(b._clock, clock0) and is_equal_approx(m.level_t, lt0))
		pcheck("bossxf: phase %d no shots during it" % i, shots_n == 0)
		var want: Dictionary = ph.transform.get("pose", {})
		var ok := true
		for k in want:
			ok = ok and is_equal_approx(float(b.pose[k]), float(want[k]))
		pcheck("bossxf: phase %d pose landed" % i, ok)
		await rwait(0.3)
		await shot("bossxf_p%d_after%s" % [i, "_calm" if calm else ""])
		var c1: float = b._clock
		await rwait(1.0)
		pcheck("bossxf: phase %d fight resumed" % i, b._clock > c1 + 0.5)
	Game.settings.shake = shake0
	print("[bossxf] done, %d failed" % pad_fails.size())


func _bossmoves() -> void:
	## Boss flight moves (PK_BOSS, default aegis_relay): plays each phase's
	## movement for PK_SECS (default 24) s with god mode and checks that the
	## boss stays inside the arena, never touches the planet, warps in only
	## in front of the player, and telegraphs every strafe, dive and warp for
	## at least 0.8 s (0.6 s for a dive). One screenshot per move type seen.
	var bid := OS.get_environment("PK_BOSS") if OS.get_environment("PK_BOSS") != "" else "aegis_relay"
	var secs := float(OS.get_environment("PK_SECS")) if OS.get_environment("PK_SECS") != "" else 24.0
	Game.player_name = "Tester"
	Game.chapter = "hub"
	Game.testing = true
	Game.dev_god = true
	bot = true
	auto_talk = false
	var d: Dictionary = main.boss_fight_data(bid, false)
	main.start_mission(str(d.level_id), true, false, null, d)
	var m := await _wait_running(60.0)
	var b: Boss = null
	while b == null:
		await rwait(0.2)
		for x in m.bosses:
			if is_instance_valid(x) and x.boss_id == bid and x._enter_t <= 0.0:
				b = x
	b.max_hp = 99999.0   # the bot mustn't end a phase early
	var shots_taken := {}
	for i in b.phases.size():
		var until_prev := 1.0 if i == 0 else float(b.phases[i - 1].get("until", 0.0))
		b.hp = b.max_hp * until_prev - 1.0
		if i > 0:
			b._set_phase(b._phase_for_hp())
			while not m._xf.is_empty():
				await get_tree().process_frame
		var min_clear := INF
		var max_out := 0.0
		var bad_warps := 0
		var warps := 0
		var tells := {}
		var stage_t := {}
		var prev_stage := ""
		var prev_key := ""
		var t := 0.0
		while t < secs:
			await get_tree().process_frame
			var dt := get_process_delta_time()
			t += dt
			b.hp = b.max_hp * until_prev - 1.0
			var typ := str(b._ms_key.get_slice(":", 1)) if b._ms_key != "" else ""
			var stage := str(b._ms.get("stage", ""))
			var key := "%s/%s" % [typ, stage]
			if key == prev_key:
				stage_t[key] = float(stage_t.get(key, 0.0)) + dt
			else:
				# a tell or mark just ended: how long did it run?
				if prev_stage == "tell" or prev_stage == "mark":
					var pt: String = prev_key.get_slice("/", 0)
					tells[pt] = minf(float(tells.get(pt, INF)), float(stage_t.get(prev_key, 0.0)))
				if prev_stage == "mark" and stage == "in":
					warps += 1
					var off := absf(wrapf(b.angle - m.facing.angle(), -PI, PI))
					if off > deg_to_rad(80.0):
						bad_warps += 1
				stage_t[key] = 0.0
			prev_key = key
			prev_stage = stage
			if not b._warped_out():
				min_clear = minf(min_clear, b.hit_point(m.CENTER).distance_to(m.CENTER) - m.PLAYER_RADIUS - b.hit_radius())
				var fwd := Vector2.from_angle(b.heading)
				for e in [-0.5, 0.5]:
					var tip: Vector2 = b.lp + fwd * b.size * e * 0.92
					max_out = maxf(max_out, maxf(absf(tip.x - m.CENTER.x), absf(tip.y - m.CENTER.y)))
			if stage == "run" or stage == "hold" or stage == "mark" or typ == "weave":
				var sk := "%d_%s_%s" % [i, typ, stage]
				if not shots_taken.has(sk) and float(stage_t.get(key, 0.0)) > 0.5:
					shots_taken[sk] = true
					await shot("bossmoves_p%d_%s_%s" % [i, typ, stage])
		print("[bossmoves] phase %d: min planet clearance %.1f, furthest %.1f of %.0f, warps %d (%d behind), shortest tells %s" % [i, min_clear, max_out, m.CENTER.x, warps, bad_warps, tells])
		pcheck("bossmoves: phase %d never touches the planet" % i, min_clear > 0.0)
		pcheck("bossmoves: phase %d stays inside the arena" % i, max_out <= m.CENTER.x + 4.0)
		pcheck("bossmoves: phase %d warps only in front of the player" % i, bad_warps == 0)
		for k in tells:
			pcheck("bossmoves: phase %d %s telegraphed %.2fs" % [i, k, tells[k]], float(tells[k]) >= (0.58 if k == "dive" else 0.78))
	print("[bossmoves] done, %d failed" % pad_fails.size())


func _shotstyles() -> void:
	## Terra Virex shot styles: each style in flight (screenshots at 1x, and a
	## 4x crop, normal and colour assist), each one blocked by the shield
	## (no damage) and each one landing when the shield faces away (damage),
	## and a seed mine hanging, then popping into shards.
	Game.player_name = "Tester"
	Game.chapter = "hub"
	Game.testing = true
	Game.dev_god = false
	var d: Dictionary = main.boss_fight_data("aegis_relay", false)
	d.events = []   # an empty arena
	main.start_mission(str(d.level_id), true, false, null, d)
	var m := await _wait_running(60.0)
	for ca in [false, true]:
		Game.settings.colour_assist = ca
		m.shots.clear()
		var i := 0
		for st in m.SHOT_STYLES:
			var ang := -PI * 0.75 + i * 0.5
			var p: Vector2 = m.CENTER + Vector2.from_angle(ang) * 90.0
			m.spawn_enemy_shot(p, (m.CENTER - p).normalized(), 0.0 if st != "seed_mine" else 0.0, 1.0, 6.0, "boss", st)
			i += 1
		m.shots[1].lp = m.CENTER + Vector2.from_angle(-PI * 0.75 + 0.5) * 90.0
		await rwait(0.3)
		await shot("shotstyles%s" % ("_assist" if ca else ""))
		var img := get_viewport().get_texture().get_image()
		var crop := img.get_region(Rect2i(Vector2i(m.ARENA.position) + Vector2i(30, 30), Vector2i(116, 70)))
		crop.resize(crop.get_width() * 4, crop.get_height() * 4, Image.INTERPOLATE_NEAREST)
		crop.save_png("%s/shotstyles_4x%s.png" % [out, "_assist" if ca else ""])
	Game.settings.colour_assist = false
	m.shots.clear()
	# blocked: the shield (the Protektor's back) toward the shot; hit: the gun toward it
	for st in m.SHOT_STYLES:
		if st == "seed_mine":
			continue
		for blocked in [true, false]:
			var dirv := Vector2.from_angle(0.3)
			var p: Vector2 = m.CENTER - dirv * 70.0
			m.facing = dirv if blocked else -dirv
			var hp0: float = m.hp + m.red_hp
			var b0: int = m.block_count
			m.spawn_enemy_shot(p, dirv, 120.0, 1.0, 6.0, "boss", st)
			var t := 0.0
			while not m.shots.is_empty() and t < 2.0:
				m.facing = dirv if blocked else -dirv
				await get_tree().process_frame
				t += get_process_delta_time()
			if blocked:
				pcheck("shotstyles: %s blocked by the shield" % st, m.block_count > b0 and is_equal_approx(m.hp + m.red_hp, hp0))
			else:
				pcheck("shotstyles: %s lands when not blocked" % st, m.hp + m.red_hp < hp0)
			m.hp = m.MAX_HP
			await rwait(1.6)
	# a seed mine: drifts in, hangs (no shards yet), then pops into shards
	var mp: Vector2 = m.CENTER + Vector2(0, -200)
	m.spawn_enemy_shot(mp, Vector2.DOWN, 80.0, 1.0, 6.0, "boss", "seed_mine")
	var t2 := 0.0
	var hung := false
	var popped := false
	var shards := 0
	while t2 < 4.0:
		await get_tree().process_frame
		t2 += get_process_delta_time()
		m.facing = Vector2.UP   # face it: the gun, no shield, so nothing is blocked early
		var mines: Array = m.shots.filter(func(x): return str(x.get("style", "")) == "seed_mine")
		if not mines.is_empty() and mines[0].speed == 0.0 and not hung:
			hung = true
			await shot("shotstyles_mine_hang")
		if mines.is_empty() and hung and not popped:
			popped = true
			shards = m.shots.filter(func(x): return str(x.get("style", "")) == "rock_shard").size()
			await rwait(0.15)
			await shot("shotstyles_mine_pop")
	pcheck("shotstyles: seed mine hangs, then pops into %d shards" % shards, hung and popped and shards == m.MINE_SHARDS)
	print("[shotstyles] done, %d failed" % pad_fails.size())


func _dronephase() -> void:
	## The Aegis Relay's drone phase: deploy (sealed, drones from its bays,
	## at most max_alive) then vent (open for cool_sec, drones or not), round
	## and round. Both ways to play it land damage: clear the drones and then
	## shoot, or shoot while drones are still up. Its drones go when it dies.
	Game.player_name = "Tester"
	Game.chapter = "hub"
	Game.testing = true
	Game.dev_god = true
	bot = true
	auto_talk = false
	var d: Dictionary = main.boss_fight_data("aegis_relay", false)
	main.start_mission(str(d.level_id), true, false, null, d)
	var m := await _wait_running(60.0)
	var b: Boss = null
	while b == null:
		await rwait(0.2)
		for x in m.bosses:
			if is_instance_valid(x) and x.boss_id == "aegis_relay" and x._enter_t <= 0.0:
				b = x
	var di := -1
	for i in b.phases.size():
		if b.phases[i].has("drone_phase"):
			di = i
	pcheck("dronephase: the fight has a drone phase", di > 0)
	if di <= 0:
		return
	var dp: Dictionary = b.phases[di].drone_phase
	b.hp = b.max_hp * float(b.phases[di - 1].until) - 0.2
	b._set_phase(b._phase_for_hp())
	while not m._xf.is_empty():
		await get_tree().process_frame
	bot = false   # we fire by hand below
	var hp_lock: float = b.hp
	var max_alive := 0
	var far_launch := 0
	var launches := 0
	var sealed_ok := true
	var vents := 0
	var deploys := 0
	var vent_open_ok := true
	var prev := ""
	var seen_ids := {}
	var t := 0.0
	var shot_dep := false
	var shot_vent := false
	var strat_a := false
	var strat_b := false
	while t < 34.0:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		var stage := str(b._dp.get("stage", ""))
		if stage != prev:
			if stage == "vent":
				vents += 1
			elif stage == "deploy":
				deploys += 1
			prev = stage
		var bay: Array = m.threats.filter(func(x): return is_instance_valid(x) and x.has_meta("bay_of") and not x.dying)
		max_alive = maxi(max_alive, bay.size())
		for x in bay:
			if not seen_ids.has(x.get_instance_id()):
				seen_ids[x.get_instance_id()] = true
				launches += 1
				if x.lp.distance_to(b.lp) > b.size * 0.6:
					far_launch += 1
		if stage == "deploy":
			if b.can_take_damage():
				sealed_ok = false
			if not shot_dep and float(b._dp.t) > 2.5:
				shot_dep = true
				await shot("dronephase_deploy")
		elif stage == "vent":
			var vt := float(b._dp.t)
			if vt > 0.3 and vt < float(dp.cool_sec) - 0.3 and not b.open and b._capped_t <= 0.0:
				if vent_open_ok:
					print("[dronephase] shut in vent at %.2f: phase %d capped %.2f win %.2f cap %.2f paused %s freeze %.2f running %s" % [vt, b.phase, b._capped_t, b._win_dmg, b._window_cap(), m.paused, m.freeze, m.running])
				vent_open_ok = false
			if not shot_vent and vt > 1.0:
				shot_vent = true
				await shot("dronephase_vent")
			# vent 1: shoot while its drones are still up; vent 2: clear them first
			if vents == 1 and not strat_b and vt > 0.5:
				if bay.is_empty():
					b._launch_drone(dp)
				var h0: float = b.hp
				b.apply_damage(1.0)
				strat_b = b.hp < h0
			if vents == 2 and not strat_a and vt > 0.5:
				for x in bay:
					x.die(false)
				await get_tree().process_frame
				var h1: float = b.hp
				b.apply_damage(1.0)
				strat_a = b.hp < h1 and m.threats.filter(func(x): return is_instance_valid(x) and x.has_meta("bay_of") and not x.dying).is_empty()
		# keep it in this phase whatever happens
		b.hp = maxf(b.hp, b.max_hp * float(b.phases[di].until) + 1.0)
	print("[dronephase] %d deploys, %d vents, %d drones launched (%d far from the ship), most alive at once %d" % [deploys, vents, launches, far_launch, max_alive])
	pcheck("dronephase: deploy and vent repeat", deploys >= 2 and vents >= 2)
	pcheck("dronephase: drones launch from the ship's bays", launches >= 4 and far_launch == 0)
	pcheck("dronephase: never more than max_alive drones", max_alive <= int(dp.max_alive))
	pcheck("dronephase: sealed while deploying", sealed_ok)
	pcheck("dronephase: open through the vent, drones or not", vent_open_ok)
	pcheck("dronephase: shooting while drones are up lands", strat_b)
	pcheck("dronephase: clearing the drones then shooting lands", strat_a)
	# its drones go down with it
	while str(b._dp.get("stage", "")) != "deploy" or m.threats.filter(func(x): return is_instance_valid(x) and x.has_meta("bay_of") and not x.dying).is_empty():
		await get_tree().process_frame
	b.hp = 0.1
	b._invuln_t = 0.0
	b._dp.stage = "vent"
	b.open = true
	b.apply_damage(1.0)
	await rwait(0.5)
	pcheck("dronephase: its drones are cleared when it dies", m.threats.filter(func(x): return is_instance_valid(x) and x.has_meta("bay_of")).is_empty())
	print("[dronephase] done, %d failed" % pad_fails.size())


func _bossfair() -> void:
	## The fairness rules (Boss header, Boss.fair_violations) on a boss's
	## fight (PK_BOSS, default aegis_relay): each phase is played for PK_SECS
	## (default 30) s with god mode and the bot, logging every shot's arrival
	## at the planet; then the data is checked (tells, speeds) and adds that
	## spawn opposite a shot in flight are counted. PK_REPORT=1 prints the
	## violations without failing (for surveying other bosses).
	var bid := OS.get_environment("PK_BOSS") if OS.get_environment("PK_BOSS") != "" else "aegis_relay"
	var secs := float(OS.get_environment("PK_SECS")) if OS.get_environment("PK_SECS") != "" else 30.0
	var report := OS.get_environment("PK_REPORT") == "1"
	Game.player_name = "Tester"
	Game.chapter = "hub"
	Game.testing = true
	Game.dev_god = true
	bot = false   # nothing should end a phase early; the rules don't depend on the player
	auto_talk = false
	var d: Dictionary = main.boss_fight_data(bid, false)
	main.start_mission(str(d.level_id), true, false, null, d)
	var m := await _wait_running(60.0)
	var b: Boss = null
	while b == null:
		await rwait(0.2)
		for x in m.bosses:
			if is_instance_valid(x) and x.boss_id == bid and x._enter_t <= 0.0:
				b = x
	var total := 0
	# the data: tells and speeds
	for i in b.phases.size():
		for at in b.phases[i].get("attacks", []):
			var t := str(at.get("type", ""))
			if t == "adds" or (t == "on_rotate" and bool(at.get("lunge", false))):
				continue
			var tell_ok: bool = float(at.get("tell", 0.0)) >= Boss.FAIR_TELL or t == "on_rotate"
			var spd_ok: bool = float(at.get("speed", 220.0)) <= Boss.SHOT_MAX_SPEED
			if not tell_ok or not spd_ok:
				total += 1
				print("[bossfair] %s phase %d %s: tell %.2f speed %.0f" % [bid, i, t, float(at.get("tell", 0.0)), float(at.get("speed", 220.0))])
	for i in b.phases.size():
		if i > 0:
			b.hp = b.max_hp * float(b.phases[i - 1].get("until", 0.0)) - 0.3
			b._set_phase(b._phase_for_hp())
			while not m._xf.is_empty():
				await get_tree().process_frame
		var lock_hp: float = b.max_hp * (1.0 if i == 0 else float(b.phases[i - 1].get("until", 0.0))) - 0.3
		var floor_hp: float = b.max_hp * float(b.phases[i].get("until", 0.0)) + 0.5
		m.shot_log = []
		var opp_adds := 0
		var seen := {}
		var t := 0.0
		while t < secs:
			await get_tree().process_frame
			t += get_process_delta_time()
			b.hp = clampf(b.hp, floor_hp, lock_hp)
			for th in m.threats:
				if not is_instance_valid(th) or th is Boss or seen.has(th.get_instance_id()):
					continue
				seen[th.get_instance_id()] = true
				var ta: float = (th.lp - m.CENTER).angle()
				for sh in m.shots:
					if absf(wrapf((sh.lp - m.CENTER).angle() - ta, -PI, PI)) > deg_to_rad(120.0):
						opp_adds += 1
						break
		var kinds := {}
		for e in m.shot_log:
			kinds[e[3]] = int(kinds.get(e[3], 0)) + 1
		print("[bossfair]   shots by kind: ", kinds)
		var v: Array = Boss.fair_violations(m.shot_log)
		print("[bossfair] %s phase %d: %d arrivals, %d violations, %d adds opposite a shot" % [bid, i, m.shot_log.size(), v.size(), opp_adds])
		for line in v.slice(0, 6):
			print("[bossfair]   ", line)
		total += v.size() + opp_adds
		if not report:
			pcheck("bossfair: %s phase %d is fair" % [bid, i], v.is_empty() and opp_adds == 0)
	m.shot_log = null
	print("[bossfair] %s done, %d issues, %d failed" % [bid, total, pad_fails.size()])


func threats_dying(m: Mission, bid: String) -> Array:
	## A boss of this id still in the arena but dying (its death playing).
	return m.threat_root.get_children().filter(func(x): return x is Boss and x.boss_id == bid and x.dying and x.visible) + m.threat_root.get_children().filter(func(x): return x is Sprite2D)


func _warpin() -> void:
	## A boss's staged entrance (PK_BOSS, default aegis_relay), a frame every
	## 0.2 s from the WARNING to the name card.
	var bid := OS.get_environment("PK_BOSS") if OS.get_environment("PK_BOSS") != "" else "aegis_relay"
	Game.player_name = "Tester"
	Game.chapter = "hub"
	Game.testing = true
	Game.dev_god = true
	var d: Dictionary = main.boss_fight_data(bid, true)
	main.start_mission(str(d.level_id), true, false, null, d)
	var m := await _wait_running(60.0)
	var k := 0
	var t := 0.0
	while t < 9.0:
		await rwait(0.2)
		t += 0.2
		var bs: Array = m.bosses.filter(func(x): return is_instance_valid(x))
		if not bs.is_empty() and (bs[0]._enter_t > 0.0 or k < 14):
			k += 1
			await shot("warpin_%02d" % k)
			print("[warpin] %02d enter_t %.2f alpha %.2f" % [k, bs[0]._enter_t, bs[0].spr.modulate.a])



func _seedlines() -> void:
	## Seed lines: the Aegis Relay throws an arc burst (phase PK_PHASE's
	## first arc, default 0) and frames are taken every 0.12 s as the lines
	## arch round the planet, stop, and drop their shots.
	Game.player_name = "Tester"
	Game.chapter = "hub"
	Game.testing = true
	Game.dev_god = true
	var d: Dictionary = main.boss_fight_data("aegis_relay", false)
	main.start_mission(str(d.level_id), true, false, null, d)
	var m := await _wait_running(60.0)
	var t := 0.0
	while m.bosses.filter(func(x): return is_instance_valid(x)).is_empty() and t < 20.0:
		await rwait(0.2)
		t += 0.2
	await rwait(2.0)
	var b = m.bosses[0]
	var ph := int(OS.get_environment("PK_PHASE")) if OS.get_environment("PK_PHASE") != "" else 0
	var arc: Dictionary = {}
	for a in b.phases[ph].get("attacks", []):
		if str(a.get("type", "")) == "arc_burst":
			arc = a
			break
	for k in b._timers.size():
		b._timers[k] = 99.0
	m.shots.clear()
	m.facing = Vector2.from_angle(b.angle)
	b._fire_attack(arc, b.angle)
	for k in 14:
		await shot("seedlines_%02d" % k)
		await rwait(0.12)
	print("[seedlines] phase %d arc %s, seeders now %d, shots %d" % [ph, arc.get("shot", ""), m.seeders.size(), m.shots.size()])


func _bossintro() -> void:
	## What ./run_boss does: the full planet intro, then the boss-only
	## mission. Logs every frame that takes over 150 ms, with the intro state.
	main._dev_setup()
	var bid := OS.get_environment("PK_BOSS") if OS.get_environment("PK_BOSS") != "" else "aegis_relay"
	var d: Dictionary = main.boss_fight_data(bid, true)
	main.start_mission(str(d.level_id), true, true, null, d)
	var t0 := Time.get_ticks_msec()
	var last := t0
	# PK_BLUR=<sec>: the window loses focus at that point of the intro and
	# gets it back 2 s later (needs PK_FOCUS=1)
	var blur := float(OS.get_environment("PK_BLUR")) if OS.get_environment("PK_BLUR") != "" else -1.0
	var blurred := false
	var refocused := false
	var t_st := 0
	while Time.get_ticks_msec() - t0 < 30000:
		var el := (Time.get_ticks_msec() - t0) / 1000.0
		if blur >= 0.0 and not blurred and el >= blur:
			blurred = true
			Display.focus_changed(false)
			print("[bossintro] %.1fs: focus out, tree paused=%s" % [el, get_tree().paused])
		if blurred and not refocused and el >= blur + 2.0:
			refocused = true
			Display.focus_changed(true)
			print("[bossintro] %.1fs: focus in, tree paused=%s" % [el, get_tree().paused])
		if int(el) != t_st and _cur_mission() != null:
			t_st = int(el)
			var mm = _cur_mission()
			print("[bossintro] %ds intro=%s shield_k=%.2f planet_scale=%.2f running=%s paused=%s" % [t_st, mm._intro_running, mm.shield_k, mm.core.planet_scale, mm.running, get_tree().paused])
		await get_tree().process_frame
		var now := Time.get_ticks_msec()
		var m = _cur_mission()
		if now - last > 150 and m != null:
			print("[bossintro] %.1fs: frame took %d ms  intro=%s shield_k=%.2f running=%s bosses=%d" % [(now - t0) / 1000.0, now - last, m._intro_running, m.shield_k, m.running, m.bosses.size()])
		last = now
	print("[bossintro] done")


func _deploy() -> void:
	## The Aegis Relay's drone phase: frames every PK_EVERY s (0.12) as its
	## bay drones deploy, plus a 3x crop round the ship.
	Game.player_name = "Tester"
	Game.chapter = "hub"
	Game.testing = true
	Game.dev_god = true
	var d: Dictionary = main.boss_fight_data("aegis_relay", false)
	main.start_mission(str(d.level_id), true, false, null, d)
	var m := await _wait_running(60.0)
	var t := 0.0
	while m.bosses.filter(func(x): return is_instance_valid(x)).is_empty() and t < 20.0:
		await rwait(0.2)
		t += 0.2
	await rwait(1.5)
	var b = m.bosses[0]
	b.hp = b.max_hp * 0.77
	b._set_phase(1)
	var every := float(OS.get_environment("PK_EVERY")) if OS.get_environment("PK_EVERY") != "" else 0.12
	t = 0.0
	while not m._xf.is_empty() or t < 0.3:
		await rwait(0.1)
		t += 0.1
	var k := 0
	var bays := 0
	while k < 40:
		await shot("deploy_%02d" % k)
		var img := get_viewport().get_texture().get_image()
		var c: Vector2 = m.ARENA.position + b.position
		var r := Rect2i(Vector2i(c) - Vector2i(40, 30), Vector2i(80, 60))
		r = r.intersection(Rect2i(Vector2i(m.ARENA.position), Vector2i(m.ARENA.size)))
		var crop := img.get_region(r)
		crop.resize(crop.get_width() * 3, crop.get_height() * 3, Image.INTERPOLATE_NEAREST)
		crop.save_png("%s/deployzoom_%02d.png" % [out, k])
		bays = maxi(bays, m.threats.filter(func(x): return is_instance_valid(x) and x.has_meta("bay_of")).size())
		await rwait(every)
		k += 1
	var behind := m.threats.filter(func(x): return is_instance_valid(x) and x.has_meta("bay_of") and x.get_index() < b.get_index()).size()
	var all := m.threats.filter(func(x): return is_instance_valid(x) and x.has_meta("bay_of")).size()
	print("[deploy] bay drones seen %d, now %d, behind the ship %d, looks %s" % [bays, all, behind, m.threats.filter(func(x): return is_instance_valid(x) and x.has_meta("bay_of")).map(func(x): return x.vis_kind)])


func _bowshield() -> void:
	## Aegis Relay: its bow shield going up and down (phase PK_PHASE, default
	## 0), the bow always on the planet, never closer than min_dist, and no
	## bow shots while the shield is up. Frames + 3x crops every 0.4 s.
	Game.player_name = "Tester"
	Game.chapter = "hub"
	Game.testing = true
	Game.dev_god = true
	var d: Dictionary = main.boss_fight_data("aegis_relay", false)
	main.start_mission(str(d.level_id), true, false, null, d)
	var m := await _wait_running(60.0)
	var t := 0.0
	while m.bosses.filter(func(x): return is_instance_valid(x)).is_empty() and t < 20.0:
		await rwait(0.2)
		t += 0.2
	var b = m.bosses[0]
	var ph := int(OS.get_environment("PK_PHASE")) if OS.get_environment("PK_PHASE") != "" else 0
	if ph > 0:
		while b._enter_t > 0.0:
			await rwait(0.1)
		await rwait(1.0)
		b.hp = b.max_hp * (float(b.phases[ph - 1].get("until", 0.5)) - 0.01)
		b._set_phase(ph)
		var xk := 0
		var xmin := INF
		while not m._xf.is_empty():
			xmin = minf(xmin, b.dist)
			await shot("bowxf_%02d" % xk)
			xk += 1
			await rwait(0.15)
		print("[bowshield] transform: closest %.0f (min_dist %.0f)" % [xmin, b.min_dist])
	var secs := float(OS.get_environment("PK_SECS")) if OS.get_environment("PK_SECS") != "" else 12.0
	var min_d := INF
	var max_off := 0.0
	var bow_shots_blocked := 0
	var n_shot_prev := 0
	var k := 0
	var up := 0
	var down := 0
	var shield_in_warp := 0
	var was_blocked := false
	var warp_seen := 0.0
	var every := float(OS.get_environment("PK_EVERY")) if OS.get_environment("PK_EVERY") != "" else 0.4
	t = 0.0
	var snap := 0.0
	while t < secs:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		snap += dt
		if not is_instance_valid(b) or b.dying:
			break
		min_d = minf(min_d, b.dist)
		max_off = maxf(max_off, absf(rad_to_deg(wrapf(b.heading - (m.CENTER - b.lp).angle(), -PI, PI))))
		# new shots (unmarked) fired from the bow while the shield was up
		# on the frame before (shots fire before the shield updates)
		for sh in m.shots:
			if sh.has("_seen"):
				continue
			sh["_seen"] = true
			var from_mine: bool = str(sh.style) == "wave_pulse" and absf(Vector2(sh.lp).distance_to(m.CENTER) - m.MINE_HANG_D) < 3.0
			if Vector2(sh.lp).distance_to(b.lp) < 30.0 and was_blocked and not from_mine:
				bow_shots_blocked += 1
				print("[bowshield]   bow shot while shielded: style %s, %.0f from the planet, ship stage %s" % [sh.style, Vector2(sh.lp).distance_to(m.CENTER), b._ms.get("stage", "")])
		was_blocked = b.front_blocked()
		if b._warp_alpha() < 1.0 and b._shield_k > 0.0:
			shield_in_warp += 1
		if b.front_blocked():
			up += 1
		else:
			down += 1
		var warp_near: bool = b._warping() or b._warp_alpha() < 1.0
		if warp_near:
			warp_seen = 0.4
		warp_seen -= dt
		if snap >= every and (OS.get_environment("PK_WARPONLY") == "" or warp_seen > 0.0):
			snap = 0.0
			await shot("bowshield_%02d" % k)
			var img := get_viewport().get_texture().get_image()
			var c: Vector2 = m.ARENA.position + b.position
			var r := Rect2i(Vector2i(c) - Vector2i(45, 35), Vector2i(90, 70)).intersection(Rect2i(Vector2i(m.ARENA.position), Vector2i(m.ARENA.size)))
			var crop := img.get_region(r)
			crop.resize(crop.get_width() * 3, crop.get_height() * 3, Image.INTERPOLATE_NEAREST)
			crop.save_png("%s/bowzoom_%02d.png" % [out, k])
			k += 1
	print("[bowshield] phase %d: min dist %.0f (min_dist %.0f), bow off planet max %.1f deg, shield up %d%% of frames, bow shots while shielded %d" % [ph, min_d, b.min_dist, max_off, int(100.0 * up / maxf(1, up + down)), bow_shots_blocked])
	print("[bowshield] frames with the shield showing mid-warp: %d" % shield_in_warp)
	pcheck("no shield during warps", shield_in_warp == 0)
	pcheck("never closer than min_dist", min_d >= b.min_dist - 0.5)
	pcheck("bow on the planet", max_off < 12.0)
	pcheck("no bow shots through the shield", bow_shots_blocked == 0)


func _droneflight() -> void:
	## Aegis bay ships in flight: the drone phase, then 3x crops that follow
	## the nearest flying bay ship every 0.1 s (its after-images).
	Game.player_name = "Tester"
	Game.chapter = "hub"
	Game.testing = true
	Game.dev_god = true
	var d: Dictionary = main.boss_fight_data("aegis_relay", false)
	main.start_mission(str(d.level_id), true, false, null, d)
	var m := await _wait_running(60.0)
	var t := 0.0
	while m.bosses.filter(func(x): return is_instance_valid(x)).is_empty() and t < 20.0:
		await rwait(0.2)
		t += 0.2
	var b = m.bosses[0]
	while b._enter_t > 0.0:
		await rwait(0.1)
	b.hp = b.max_hp * 0.77
	b._set_phase(1)
	var k := 0
	t = 0.0
	while k < 16 and t < 15.0:
		await rwait(0.1)
		t += 0.1
		var fl: Array = m.threats.filter(func(x): return is_instance_valid(x) and x.has_meta("bay_of") and x._deploy_t <= 0.0 and not x.dying)
		if fl.is_empty():
			continue
		var th = fl[0]
		var img := get_viewport().get_texture().get_image()
		var c: Vector2 = m.ARENA.position + th.position
		var r := Rect2i(Vector2i(c) - Vector2i(30, 22), Vector2i(60, 44)).intersection(Rect2i(Vector2i(m.ARENA.position), Vector2i(m.ARENA.size)))
		var crop := img.get_region(r)
		crop.resize(crop.get_width() * 4, crop.get_height() * 4, Image.INTERPOLATE_NEAREST)
		crop.save_png("%s/droneflight_%02d.png" % [out, k])
		k += 1
	print("[droneflight] %d frames" % k)


func _vent() -> void:
	## The Aegis Relay venting after its drones (shield down, core hot):
	## 3x crops round the ship every 0.3 s.
	Game.player_name = "Tester"
	Game.chapter = "hub"
	Game.testing = true
	Game.dev_god = true
	var d: Dictionary = main.boss_fight_data("aegis_relay", false)
	main.start_mission(str(d.level_id), true, false, null, d)
	var m := await _wait_running(60.0)
	var t := 0.0
	while m.bosses.filter(func(x): return is_instance_valid(x)).is_empty() and t < 20.0:
		await rwait(0.2)
		t += 0.2
	var b = m.bosses[0]
	while b._enter_t > 0.0:
		await rwait(0.1)
	b.hp = b.max_hp * 0.77
	b._set_phase(1)
	while not m._xf.is_empty():
		await rwait(0.1)
	await rwait(1.0)
	b._dp_enter("vent")
	for k in 12:
		await rwait(0.3)
		var img := get_viewport().get_texture().get_image()
		var c: Vector2 = m.ARENA.position + b.position
		var r := Rect2i(Vector2i(c) - Vector2i(45, 35), Vector2i(90, 70)).intersection(Rect2i(Vector2i(m.ARENA.position), Vector2i(m.ARENA.size)))
		var crop := img.get_region(r)
		crop.resize(crop.get_width() * 3, crop.get_height() * 3, Image.INTERPOLATE_NEAREST)
		crop.save_png("%s/vent_%02d.png" % [out, k])
	print("[vent] done, shield %.2f" % b._shield_k)


func _deathcine() -> void:
	## The Aegis Relay's death: killed outright, then a frame every 0.25 s
	## (real time) until the mission's results show; logs time scale, zoom
	## and when it finished.
	Game.player_name = "Tester"
	Game.chapter = "hub"
	Game.testing = true
	Game.dev_god = true
	var d: Dictionary = main.boss_fight_data("aegis_relay", false)
	main.start_mission(str(d.level_id), true, false, null, d)
	var m := await _wait_running(60.0)
	var t := 0.0
	while m.bosses.filter(func(x): return is_instance_valid(x)).is_empty() and t < 20.0:
		await rwait(0.2)
		t += 0.2
	var b = m.bosses[0]
	while b._enter_t > 0.0:
		await rwait(0.1)
	await rwait(1.0)
	b._intro_t = 0.0
	b._capped_t = 0.0
	b._invuln_t = 0.0
	b.open = true
	b.hp = 0.5
	b._shield_k = 0.0
	b.apply_damage(5.0)
	var t0 := Time.get_ticks_msec()
	var k := 0
	var fin_at := -1.0
	while (Time.get_ticks_msec() - t0) < 16000:
		await get_tree().create_timer(0.25, true, false, true).timeout
		var el := (Time.get_ticks_msec() - t0) / 1000.0
		await shot("deathcine_%02d" % k)
		k += 1
		if not is_instance_valid(m):
			break
		print("[deathcine] %.2fs ts=%.2f zoom=%.2f finished=%s" % [el, Engine.time_scale, m.view.scale.x, m.finished])
		if m.finished and fin_at < 0.0:
			fin_at = el
		if fin_at > 0.0 and el > fin_at + 2.0:
			break
	print("[deathcine] finished at %.1fs" % fin_at)


# PK_TEST=uiscreens: every non-story screen, one shot each (feature
# l10n_ui_strings). Run it under PK_LANG=catalog: text in the catalog shows as
# <text>, so anything on screen without angle brackets can't be translated.
func _uiscreens(only: String) -> void:
	auto_talk = false
	Game.testing = true
	Game.new_game()
	Game.player_name = "Ari"
	Game.chapter = "hub"
	for p in ["terra_virex", "glacien_ix"]:
		Game.story.completed_levels[p] = 3
	Game.story.last_mission = "glacien_ix_level_03"
	var now := int(Time.get_unix_time_from_system())
	for id in ["aim_10", "block_10", "unlock_glacien_ix", "clear_terra_virex"]:
		Game.achieved[id] = now
	var want := func(n: String) -> bool:
		return only == "" or only == n
	var show := func(node: Node, parent: Node, name: String, secs: float, run_args: Array = []) -> void:
		parent.add_child(node)
		if node.has_method("run"):
			node.callv("run", run_args)
		await wait(secs)
		await shot("ui_" + name)
		node.queue_free()
		await wait(0.2)
	if want.call("title"):
		main.title()
		await wait(7.0)
		await shot("ui_title")
		for c in main.cine_layer.get_children():
			if c is TitleScreen:
				c.queue_free()
	main.fade_rect.color.a = 0.0
	for page in ["main", "display", "controls", "access"]:
		if want.call("options_" + page):
			await show.call(OptionsScreen.new(page), main.ui, "options_" + page, 0.6)
	if want.call("slots"):
		var s := SlotScreen.new()
		s.setup("load")
		await show.call(s, main.cine_layer, "slots", 0.8)
	if want.call("name_entry"):
		await show.call(NameEntry.new(), main.cine_layer, "name_entry", 0.8)
	if want.call("achievements"):
		await show.call(AchievementsScreen.new(), main.cine_layer, "achievements", 1.0)
	if want.call("starmap"):
		var sm := StarMap.new()
		main.cine_layer.add_child(sm)
		sm.setup(false, false)
		sm.run()
		await wait(1.5)
		await shot("ui_starmap")
		sm.queue_free()
	if want.call("training"):
		await show.call(Training.new(), main.cine_layer, "training", 1.0)
	if want.call("demo_end"):
		await show.call(DemoEnd.new(), main.cine_layer, "demo_end", 2.0)
	if want.call("escape"):
		await show.call(Escape.new(), main.cine_layer, "escape", 4.0)
	for kind in ["pingpong", "cards", "drill"]:
		if want.call("hubgame") or want.call("hubgame_" + kind):
			var g := HubGame.new()
			g.auto = true
			await show.call(g, main.ui, "hubgame_" + kind, 3.0, [kind, Data.EXTRAS[2]])
	main.load_map(Maps.commons(), Vector2i(6, 12), 1)
	await wait(0.6)
	if want.call("field_menu"):
		await show.call(PilotStatus.new(), main.ui, "field_menu", 0.8)
	if want.call("workshop"):
		await show.call(Workshop.new(), main.ui, "workshop", 0.8)
	if want.call("propaganda"):
		for id in ["poster", "toy", "news", "cartridge"]:
			Propaganda.find(id)
		await show.call(PropagandaScreen.new(), main.ui, "propaganda", 0.8)
	if want.call("console"):
		await show.call(ConsoleScreen.new(), main.ui, "console", 3.4)
	if want.call("tv"):
		await show.call(TvScreen.new(), main.ui, "tv", 6.0, [0])
	if want.call("mission") or want.call("victory"):
		main.start_mission("terra_virex_level_01", false, false)
		await wait(4.0)
		await shot("ui_mission")
		var m: Mission = main.mission_layer.get_child(main.mission_layer.get_child_count() - 1)
		m.score = 1234
		m._begin_victory()
		await wait(4.5)
		await shot("ui_victory")


func _credits() -> void:
	## Credits from the title and after an ending, the licenses page, and that
	## every song and every engine license is listed.
	Game.testing = true
	var songs: Array = CreditsScreen.soundtrack().tracks
	pcheck("credits: every listed song exists", songs.all(func(s): return ResourceLoader.exists("res://music/" + s.file)))
	var listed := songs.map(func(s): return s.file)
	var left := []
	for f in DirAccess.get_files_at("res://music"):
		if f.get_extension() in ["mp3", "ogg", "wav"] and not f in listed:
			left.append(f)
	print("[credits] songs not listed: ", left)
	# PK_PART=title|ending runs one half
	if OS.get_environment("PK_PART") != "ending":
		await _credits_title()
	if OS.get_environment("PK_PART") != "title":
		await _credits_ending()


func _credits_title() -> void:
	main.title()
	var ts: TitleScreen = null
	while ts == null or ts.menu == null or not ts.menu.active:
		await wait(0.2)
		for c in main.cine_layer.get_children():
			if c is TitleScreen:
				ts = c
	await shot("credits_title")
	var texts := ts.menu.entries.map(func(e): return e.text if e is Dictionary else e)
	ts.menu.index = texts.find("Credits")
	await tap("accept", 2.2)
	var cs := _find_credits()
	pcheck("credits: open from the title", cs != null)
	if cs == null:
		return
	for i in 7:
		cs.y = cs.length * i / 6.0
		await wait(0.15)
		await shot("credits_%d" % i)
	pcheck("credits: nothing wider than the screen", cs.rows.all(func(r): return r[0].position.x >= 2))
	await tap("right", 0.4)
	var ls: LicensesScreen = cs.get_children().filter(func(c): return c is LicensesScreen)[0]
	await shot("licenses_0")
	var names := ls.items.map(func(i): return i[0])
	print("[credits] notices: ", names)
	pcheck("licenses: the engine, the font and the libraries", names.has("Godot Engine") and names.has("Fusion Pixel Font") and names.has("Godot's libraries"))
	pcheck("licenses: GodotSteam only in Steam builds", names.has("GodotSteam") == Build.is_store("steam"))
	pcheck("licenses: none is empty", ls.items.all(func(i): return str(i[1]).strip_edges().length() > 40))
	var odd := ls.items.filter(func(i): return LicensesScreen.printable(i[1]).count("?") > str(i[1]).count("?")).map(func(i): return i[0])
	pcheck("licenses: every letter can be shown %s" % [odd], odd.is_empty())
	await tap("down", 0.2)
	pcheck("licenses: down picks the next notice", ls.sel == 1)
	await tap("right", 0.2)
	await tap("down", 0.2)
	pcheck("licenses: right, then down scrolls the text", ls.reading and ls.top == 1 and ls.sel == 1)
	await shot("licenses_1")
	ls.scroll_by(35.0)
	pcheck("licenses: a finger drag scrolls too", ls.top == 4)
	await tap("cancel", 0.2)
	await tap("cancel", 0.4)
	pcheck("licenses: back twice returns to the credits", not is_instance_valid(ls) and is_instance_valid(cs))
	cs.y = cs.length
	await wait(0.2)
	await tap("accept", 2.0)
	pcheck("credits: confirm at the end leaves", not is_instance_valid(cs))
	# leave the title for whatever runs next
	for c in main.cine_layer.get_children():
		if c is TitleScreen:
			c.queue_free()


func _credits_ending() -> void:
	Game.new_game()
	var ends = main.story.endings
	ends.kind = "ascended"
	ends._end_card(Cinema.open())
	for i in 40:
		await wait(0.3)
		if _find_credits():
			break
		if i > 16:
			await tap("accept", 0.1)
	var cs := _find_credits()
	pcheck("credits: roll after an ending", cs != null)
	if cs:
		await wait(1.0)
		await shot("credits_after_ending")
		await tap("cancel", 3.0)
		pcheck("credits: then the title", main.cine_layer.get_children().any(func(c): return c is TitleScreen))


func _find_credits() -> CreditsScreen:
	for c in main.cine_layer.get_children():
		if c is CreditsScreen and not c.is_queued_for_deletion():
			return c
	return null


func _feedback() -> void:
	## Feedback from both pause menus: what it copies, what it leaves out,
	## where it leads, and that progress is only added when asked for.
	Game.testing = true
	auto_talk = false
	Game.new_game()
	Game.player_name = "Zephyrine"
	Game.chapter = "hub"
	Game.settings.share_progress = false
	OS.set_environment("PK_STORE", "itch")
	pcheck("feedback: itch leads to the itch page", Feedback.url() == str(Demo.links().itch_url))
	OS.set_environment("PK_STORE", "")
	pcheck("feedback: never an empty link", Feedback.url() != "")
	OS.set_environment("PK_STORE", "steam")
	pcheck("feedback: Steam leads to the discussions", Feedback.url() == "https://steamcommunity.com/app/6057630/discussions/")
	OS.set_environment("PK_PLAYTEST", "1")
	pcheck("feedback: a playtest has its own app ID, and the game's discussions", Build.describe() == "playtest/steam" and SteamService.app_id() == int(Demo.links().steam_playtest_app_id) and Feedback.url().contains("6057630"))
	OS.set_environment("PK_PLAYTEST", "")
	var dirty := "%s/logs/x.txt %s/thing Zephyrine" % [OS.get_user_data_dir(), OS.get_environment("HOME")]
	pcheck("feedback: no folders or names (%s)" % Feedback.scrub(dirty), Feedback.scrub(dirty) == "user://logs/x.txt ~/thing (name)")
	# in the field: open the menu, pick Feedback, confirm
	main.fade_rect.color.a = 0.0
	main.load_map(main.story.hub._map(), Vector2i(12, 12), 1)
	await wait(0.5)
	main.world.busy = true   # as when the game opens the menu
	var ps := PilotStatus.new()
	main.ui.add_child(ps)
	ps.run()
	await wait(0.5)
	await shot("feedback_field_menu")
	var fm: Menu = ps.get_children().filter(func(c): return c is Menu)[0]
	var fm_rows := fm.entries.map(func(e): return e.text if e is Dictionary else e)
	fm.index = fm_rows.find("Feedback")
	DisplayServer.clipboard_set("")
	await tap("accept", 0.4)
	var fb: Array = ps.get_children().filter(func(c): return c is Feedback)
	pcheck("feedback: opens from the field menu", fb.size() == 1)
	if fb.is_empty():
		return
	await shot("feedback_panel")
	var rep := Feedback.report()
	pcheck("feedback: version, place and log are in the report", rep.contains("v" + str(ProjectSettings.get_setting("application/config/version"))) and rep.contains("Where: hub, commons") and rep.contains("--- log ---") and rep.contains("[padplay]"))
	pcheck("feedback: no progress unless asked", not rep.contains("[progress]"))
	print("[feedback] clipboard holds the report: ", DisplayServer.clipboard_get().begins_with("Protektor v"))
	var fake = load("res://tools/fake_steam.gd").new()
	SteamService.start(fake)
	await tap("accept", 0.3)
	pcheck("feedback: confirm opens the discussions in the Steam overlay", fake.pages == [Feedback.url()])
	SteamService.stop()
	await tap("down", 0.2)
	await tap("accept", 0.3)
	pcheck("feedback: progress can be turned on here", bool(Game.settings.share_progress) and Feedback.report().contains("[progress] chapter=hub missions_won=0"))
	await shot("feedback_progress_on")
	await tap("accept", 0.3)
	pcheck("feedback: and off again", not bool(Game.settings.share_progress))
	await tap("cancel", 0.4)
	pcheck("feedback: back returns to the menu", ps.get_children().filter(func(c): return c is Feedback).is_empty())
	# the rows after Feedback still do what they say
	for row in ["Controls", "Title"]:
		fm.index = fm_rows.find(row)
		await tap("accept", 1.2)
		pcheck("field menu: %s still works (%s)" % [row, main.dialog.text.text.left(30)], main.dialog.visible and (row != "Title" or main.dialog.text.text.contains("title")))
		if row == "Title":
			await tap("accept", 0.6)   # Stay
		for i in 30:
			if not main.dialog.visible:
				break
			await tap("accept", 0.3)
	await tap("cancel", 0.5)
	pcheck("field menu: back closes it", not is_instance_valid(ps) or not fm.active)
	if is_instance_valid(ps):
		ps.queue_free()
	# in a mission
	main.start_mission("terra_virex_level_01", true, false)
	await wait(0.6)
	var m: Mission = main.mission_layer.get_child(main.mission_layer.get_child_count() - 1)
	while not m.running:
		await get_tree().process_frame
	m._pause_menu()
	await wait(0.4)
	await shot("feedback_mission_pause")
	await tap("down", 0.15)
	await tap("down", 0.15)
	await tap("accept", 0.4)
	await shot("feedback_mission")
	pcheck("feedback: a mission report names the mission", Feedback.report().contains("Where: mission terra_virex_level_01"))
	await tap("cancel", 0.4)
	pcheck("feedback: the mission is still paused", m.paused)
	await tap("down", 0.15)
	await tap("accept", 0.4)
	await shot("feedback_mission_quit")
	await tap("accept", 0.4)   # keep playing
	await tap("cancel", 0.4)
	pcheck("feedback: and resumes", not m.paused and not m.finished)


func _musicroom() -> void:
	## The Music Room: hidden until an ending, then every song plays.
	Game.testing = true
	Sfx.muted_music = false
	AudioServer.set_bus_mute(0, true)
	for seen in [false, true]:
		Game.history = [{"ending": "ascended"}] if seen else []
		main.title()
		var ts: TitleScreen = null
		while ts == null or ts.menu == null or not ts.menu.active:
			await wait(0.2)
			for c in main.cine_layer.get_children():
				if c is TitleScreen and not c.is_queued_for_deletion():
					ts = c
		var texts := ts.menu.entries.map(func(e): return e.text if e is Dictionary else e)
		pcheck("music room: on the title only after an ending (%s)" % seen, texts.has("Music Room") == seen)
		if not seen:
			ts.queue_free()
			await wait(0.2)
			continue
		await shot("music_title")
		ts.menu.index = texts.find("Music Room")
		await tap("accept", 1.5)
	var mr: MusicRoom = null
	for c in main.cine_layer.get_children():
		if c is MusicRoom:
			mr = c
	pcheck("music room: opens", mr != null)
	if mr == null:
		return
	pcheck("music room: has the whole soundtrack (%d)" % mr.songs.size(), mr.songs.size() == CreditsScreen.soundtrack().tracks.size())
	var silent := []
	for i in mr.songs.size():
		if i > 0:
			await tap("down", 0.1)
		await tap("accept", 0.8)
		var p := mr._player()
		if mr.playing != i or p == null or p.get_playback_position() <= 0.0:
			silent.append(mr.songs[i].title)
		if i in [3, mr.songs.size() - 1]:
			await shot("music_%02d" % i)
	pcheck("music room: every song plays %s" % [silent], silent.is_empty())
	await tap("cancel", 2.0)
	pcheck("music room: back to the title", not is_instance_valid(mr) and main.cine_layer.get_children().any(func(c): return c is TitleScreen))
