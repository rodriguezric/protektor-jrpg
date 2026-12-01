class_name WebStart
extends Control
## "Click or tap to play", before the studio card, in itch.io web builds.
##
## On itch the game runs in an iframe on the game page: until it's clicked it
## has no keyboard focus, and browsers keep audio silent until a click, tap
## or key. One deliberate first input fixes both, so the opening isn't played
## silently to a page that can't hear the keys. The first time, it also says
## that saves live in this browser and don't move to the desktop builds.
## (PK_WEBSTART=1 shows it in debug runs elsewhere, for tests.)

var done := false


static func needed() -> bool:
	return (OS.has_feature("web") and Build.is_store("itch")) or Build.dev_env("PK_WEBSTART") != ""


static func present(parent: Node) -> void:
	var w := WebStart.new()
	parent.add_child(w)
	await w.run()
	w.queue_free()


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Pal.INK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)


func run() -> void:
	var logo := Art.shadow_label("PROTEKTOR", Pal.SYNC, 2)
	logo.position = Vector2(160 - Art.text_width("PROTEKTOR", 2) / 2.0, 58)
	add_child(logo)
	var sub := Art.label("CHILDREN OF THE VOID", Pal.LEMON.lerp(Pal.EMBER, 0.25))
	sub.position = Vector2(160 - Art.text_width(sub.text) / 2.0, 80)
	add_child(sub)
	var go := Art.shadow_label("Click or tap to play", Pal.TEXT)
	go.position = Vector2(160 - Art.text_width(go.text) / 2.0, 112)
	add_child(go)
	if not bool(Game.settings.get("web_note_seen", false)):
		var note := Art.label("Your saves stay in this browser.", Pal.TEXT_DIM)
		note.position = Vector2(160 - Art.text_width(note.text) / 2.0, 150)
		add_child(note)
		var note2 := Art.label("They don't carry over to the desktop versions.", Pal.TEXT_DIM)
		note2.position = Vector2(160 - Art.text_width(note2.text) / 2.0, 161)
		add_child(note2)
	var t := 0.0
	while not done:
		await get_tree().process_frame
		t += get_process_delta_time()
		go.modulate.a = 0.55 + 0.45 * absf(sin(t * 2.2))
	Sfx.play("confirm")
	if not bool(Game.settings.get("web_note_seen", false)):
		Game.settings.web_note_seen = true
		Game.save_settings()


func _input(e: InputEvent) -> void:
	if done:
		return
	if (e is InputEventMouseButton or e is InputEventScreenTouch or e is InputEventKey or e is InputEventJoypadButton) and e.is_pressed():
		done = true
		get_viewport().set_input_as_handled()
