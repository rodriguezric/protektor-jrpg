class_name DemoEnd
extends Control
## The end of the demo (Demo), after StoryHub's story beat: a montage of the
## six worlds still to come with their bosses, then the thank-you card with
## the store buttons. Accept or Back skips the montage. The buttons come from
## res://data/store.json; one whose URL is empty is left out, so until the
## store pages exist the card only offers Back to title.

const SLIDE_SECS := 2.2

var skip := false
## The thank-you card's menu (store buttons, then Back to title).
var card_menu: Menu
var montage_layer: Control


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Pal.INK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	montage_layer = Control.new()
	montage_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(montage_layer)


func _process(_d: float) -> void:
	if Input.is_action_just_pressed("accept") or Input.is_action_just_pressed("cancel"):
		skip = true


func run() -> void:
	Sfx.music("level_select", 1.0)
	await _montage()
	for c in montage_layer.get_children():
		c.queue_free()
	await _card()


# ---------------------------------------------------------------- montage ---

func _montage() -> void:
	var head := Art.shadow_label("SIX WORLDS STILL CALLING", Pal.SYNC)
	head.position = Vector2(160 - Art.text_width(head.text) / 2.0, 18)
	head.modulate.a = 0.0
	montage_layer.add_child(head)
	create_tween().tween_property(head, "modulate:a", 1.0, 0.6)
	await _wait(0.8)
	for p in Data.PLANETS:
		if p == Demo.PLANET or skip:
			continue
		await _slide(p)
	create_tween().tween_property(head, "modulate:a", 0.0, 0.4)
	await _wait(0.5)


func _slide(p: String) -> void:
	## One world drifts across: its planet, name and the boss that holds it,
	## the boss only as a red-lit name (seen properly in the full game).
	var info: Dictionary = Data.PLANET_INFO[p]
	var group := Control.new()
	group.position = Vector2(340, 0)
	montage_layer.add_child(group)
	var pic := TextureRect.new()
	pic.texture = ArtMission.planet(str(info.tex), 72, 0).tex()
	pic.position = Vector2(-36, 52)
	group.add_child(pic)
	var nm := Art.shadow_label(tr(info.name).to_upper(), Pal.TEXT, 2)
	nm.position = Vector2(-Art.text_width(nm.text, 2) / 2.0, 132)
	group.add_child(nm)
	var boss := Art.label(tr("Held by %s") % tr(info.boss), Pal.BLOOD.lerp(Pal.WHITE, 0.3))
	boss.position = Vector2(-Art.text_width(boss.text) / 2.0, 156)
	group.add_child(boss)
	Sfx.play("whoosh", 0.9, -12.0)
	var tw := create_tween()
	tw.tween_property(group, "position:x", 160.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(group, "position:x", 150.0, SLIDE_SECS - 1.0)
	tw.tween_property(group, "position:x", -60.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_callback(group.queue_free)
	await _wait(SLIDE_SECS)


func _wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end and not skip:
		await get_tree().process_frame


# ------------------------------------------------------------------- card ---

func _card() -> void:
	var title := Art.shadow_label("THANK YOU FOR PLAYING", Pal.SYNC, 2)
	title.position = Vector2(160 - Art.text_width(title.text, 2) / 2.0, 22)
	add_child(title)
	var sub := Art.label("the Protektor: Children of the Void demo", Pal.TEXT_DIM)
	sub.position = Vector2(160 - Art.text_width(sub.text) / 2.0, 44)
	add_child(sub)
	var lines := [  # l10n
		"The full game: seven worlds, seven bosses,", "every pilot's story, and more than one ending.",
		"Demo saves stay in this browser." if OS.has_feature("web") else "Your save carries over to the full game."]
	for i in lines.size():
		var l := Art.label(lines[i], Pal.TEXT if i < 2 else Pal.LEMON)
		l.position = Vector2(160 - Art.text_width(lines[i]) / 2.0, 64 + i * 11)
		add_child(l)
	var opts := []
	var urls := []
	for b in buttons():
		opts.append(b[0])
		urls.append(b[1])
	opts.append("Back to title")  # l10n
	var w := 0
	for o in opts:
		w = maxi(w, Art.text_width(o))
	var m := Menu.make(self, opts, Vector2(160 - (w + 20) / 2.0, 108), Vector2(w + 20, opts.size() * 10 + 7))
	card_menu = m
	m.cancellable = false
	await get_tree().process_frame
	while true:
		var r := await m.ask()
		if r < urls.size():
			if Build.dev_env("PK_TEST") != "":
				# automated runs never open a browser
				print("[demo_end] would open ", urls[r])
			else:
				OS.shell_open(urls[r])
			continue
		break


static func buttons() -> Array:
	## [label, url] for this build's store; entries with no URL yet are left
	## out. Steam builds point at the Steam page; itch builds offer the Steam
	## wishlist and following on itch.io; the site builds link the site.
	var l := Demo.links()
	var out := []
	var steam := str(l.get("steam_store_url", ""))
	var itch := str(l.get("itch_url", ""))
	var site := str(l.get("site_url", ""))
	match Build.store():
		"steam":
			if steam != "":
				out.append(["Wishlist on Steam", steam])  # l10n
		"itch":
			if steam != "":
				out.append(["Wishlist on Steam", steam])  # l10n
			if itch != "":
				out.append(["Follow on itch.io", itch])  # l10n
		_:
			if steam != "":
				out.append(["Wishlist on Steam", steam])  # l10n
			if site != "":
				out.append(["Visit the website", site])  # l10n
	return out
