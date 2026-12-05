class_name PilotStatus
extends Control
## The field menu: Pilot Status HUD from the design doc (synchronization,
## emotional stability, physical condition, neural fatigue) plus your bonds.
## The readout glitches more the further you are synchronized.

var bars := []
var labels := []
var t := 0.0
var glitch := 0.0
var pic: TextureRect
var pic_mood := ""
var blink_t := 2.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(Pal.INK, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var sync := Game.sync_percent()
	glitch = clampf((sync - 45) / 50.0, 0.0, 1.0)
	var box := Art.make_box("sys_box")
	box.position = Vector2(80, 6)
	box.size = Vector2(234, 168)
	add_child(box)
	pic = TextureRect.new()
	pic_mood = "flat" if sync >= 55 else ""
	pic.texture = Art.portrait(Game.player_spec(), pic_mood, false, false, 2)
	pic.position = Vector2(6, 6)
	box.add_child(pic)
	var nm := Art.label(Game.player_name, Pal.TEXT)
	nm.position = Vector2(76, 8)
	box.add_child(nm)
	var st := Art.label("Stage: " + Game.stage_name(), Pal.SYNC)
	st.position = Vector2(76, 20)
	box.add_child(st)
	labels.append(st)
	var ms := Art.label("Missions %d  Failed %d  %dc" % [Game.completed_count(), int(Game.story.missions_failed), Game.credits()], Pal.TEXT_DIM)
	ms.position = Vector2(76, 32)
	box.add_child(ms)
	var stats := [
		["SYNCHRONIZATION", sync, Pal.SYNC],
		["EMOTIONAL STABILITY", clampi(100 - sync + Game.relationship("pala") * 6 + Game.home_contacts() * 6 + Game.relationship("midas") * 5, 4, 100), Pal.GLOW],
		["PHYSICAL CONDITION", clampi(96 - Game.completed_count() * 3 - int(Game.story.missions_failed) * 6, 8, 100), Pal.LEMON],
		["NEURAL FATIGUE", clampi(10 + Game.completed_count() * 4 + Game.relationship("hiro") * 5, 0, 100), Pal.BLOOD],
	]
	for i in stats.size():
		var y := 74 + i * 12
		var l := Art.label(stats[i][0], Pal.TEXT_DIM)
		l.position = Vector2(8, y)
		box.add_child(l)
		labels.append(l)
		var bb := ColorRect.new()
		bb.color = Pal.INK
		bb.position = Vector2(110, y + 2)
		bb.size = Vector2(90, 6)
		box.add_child(bb)
		var f := ColorRect.new()
		f.color = stats[i][2]
		f.position = Vector2(111, y + 3)
		f.size = Vector2(0, 4)
		box.add_child(f)
		create_tween().tween_property(f, "size:x", 88.0 * stats[i][1] / 100.0, 0.5).set_delay(0.08 * i).set_trans(Tween.TRANS_SINE)
		var v := Art.label("%d%%" % stats[i][1], Pal.TEXT)
		v.position = Vector2(204, y)
		box.add_child(v)
		bars.append(f)
	var bonds := Art.label("BONDS", Pal.TEXT_DIM)
	bonds.position = Vector2(8, 124)
	box.add_child(bonds)
	var who := [["Hiro", "hiro"], ["Pala", "pala"], ["Midas", "midas"], ["Home", "home"]]
	for i in who.size():
		var x := 8 + i * 56
		var l := Art.label(who[i][0], Pal.TEXT)
		l.position = Vector2(x, 136)
		box.add_child(l)
		var n := Game.home_contacts() if who[i][1] == "home" else Game.relationship(who[i][1])
		var gone: bool = (who[i][1] == "midas" and Game.midas_dead()) or (who[i][1] == "pala" and bool(Game.story.pala_unavailable))
		if gone:
			l.add_theme_color_override("font_color", Pal.TEXT_DIM)
		for h in 3:
			var hr := TextureRect.new()
			hr.texture = Art.ui("heart" if h < n and not gone else "heart_off")
			hr.position = Vector2(x + h * 9, 147)
			box.add_child(hr)


func _process(delta: float) -> void:
	# the portrait blinks now and then, like the talking portraits do
	blink_t -= delta
	if blink_t <= 0.0:
		var shut := blink_t > -0.12
		pic.texture = Art.portrait(Game.player_spec(), pic_mood, shut, false, 2)
		if not shut:
			blink_t = randf_range(2.0, 5.0)
	t += delta
	if glitch > 0.0 and Access.glitches():
		for l in labels:
			l.position.x = (8 if l.position.x < 40 else 76) + (randi_range(-1, 1) if randf() < glitch * 0.15 else 0)
			l.modulate.a = 0.4 if randf() < glitch * 0.05 else 1.0


static func controls_lines() -> Array:
	## The Controls page, for the way you're playing right now (Prompts).
	var shield := "Your BACK raises the shield. Turn away from asteroids and enemy fire to block them. Drones must be shot."
	match Prompts.scheme:
		"touch":
			return ["The stick on the left walks (push far to run). Tap to talk and confirm; tap a choice, then tap it again.",
				"In a deployment the stick on the left aims. Tap anywhere else to fire, and hold to keep firing.", shield,
				"The top-right button pauses a deployment."]
		"pad":
			return [Prompts.text("{stick} or {move} walk; hold {run} to run. {accept} talks, examines and confirms. {cancel} opens this menu."),
				Prompts.text("In a deployment, turn with {stick}. {accept} fires the beam from your FRONT."), shield,
				Prompts.text("{pause} pauses a deployment.")]
	return [Prompts.text("{move} or WASD walk; hold {run} to run. {accept} talks, examines and confirms. {cancel} opens this menu."),
		Prompts.text("In a deployment, turn with {move}, WASD or the mouse. {accept} or {click} fires the beam from your FRONT."), shield,
		Prompts.text("{pause} pauses a deployment.")]


var _notice: NinePatchRect


func _saved_notice(y: float) -> void:
	## "Game saved." in a small box under the menu, fading on its own. Not the
	## dialog box: that would slide the field behind the menu (World lifts the
	## camera while a dialog is open), and the menu stays usable meanwhile.
	if is_instance_valid(_notice):
		_notice.queue_free()
	_notice = Art.make_box("sys_box")
	_notice.position = Vector2(6, y)
	_notice.size = Vector2(70, 15)
	add_child(_notice)
	var l := Art.label("Game saved.", Pal.SYNC)
	l.position = Vector2(floorf(35 - Art.text_width(l.text) / 2.0), 2)
	_notice.add_child(l)
	var tw := _notice.create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(_notice, "modulate:a", 0.0, 0.4)
	tw.tween_callback(_notice.queue_free)


func run() -> String:
	var opts := ["Close", "Save", "Options", "Files", "Controls", "Title"]
	if CrashGuard.can_quit():
		opts.append("Quit game")
	var m := Menu.make(self, opts, Vector2(6, 6), Vector2(70, opts.size() * 10 + 7))
	while true:
		var r := await m.ask()
		if r == 1:
			Game.save()
			Sfx.play("chime", 1.2, -6.0)
			_saved_notice(m.position.y + m.size.y + 3)
			continue
		if r == 2:
			var o := OptionsScreen.new()
			add_child(o)
			await o.run()
			o.queue_free()
			continue
		if r == 3:
			var f := PropagandaScreen.new()
			add_child(f)
			await f.run()
			f.queue_free()
			continue
		if r >= 4:
			r -= 3
		if r == 1:
			await Game.main.dialog.say(controls_lines(), "", {"sys": true, "voice": "system"})
			continue
		if r == 2:
			var c: int = await Game.main.dialog.ask("Return to the title screen? Progress is saved at each interval.", ["Stay", "Return to title"], "", {"sys": true})
			if c == 1:
				return "title"
			continue
		if r == 3:
			var q: int = await Game.main.dialog.ask("Quit the game? Progress is saved at each interval.", ["Stay", "Quit game"], "", {"sys": true})
			if q == 1:
				get_tree().quit()
			continue
		break
	Sfx.play("cancel")
	return ""
