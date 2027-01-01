class_name CreditsScreen
extends Control
## The credits: a slow roll over the stars, after every ending and from the
## title. Hold confirm to roll faster; back leaves. From the title, right (or
## a tap on the help line) opens the licenses.

const SPEED := 17.0
const FAST := 90.0
const TOP := 188.0

var rows: Array = []    # [Control, y]
var y := 0.0            # how far it has rolled
var length := 0.0
var roller: Control
var help: Label
var _licenses := false   # the help line was tapped
var _can_open := false


static func soundtrack() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/soundtrack.json"))


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := TextureRect.new()
	bg.texture = Art.cine("studio")
	add_child(bg)
	roller = Control.new()
	add_child(roller)
	# the roll passes under a strip of ink, so the help line stays readable
	for k in 3:
		var strip := ColorRect.new()
		strip.color = Color(Pal.INK, [0.35, 0.7, 1.0][k])
		strip.position = Vector2(0, 158 + k * 3)
		strip.size = Vector2(320, 3 if k < 2 else 16)
		add_child(strip)
	help = Art.shadow_label("", Pal.TEXT_DIM)
	help.position = Vector2(6, 168)
	add_child(help)
	_build()


func _build() -> void:
	var st := soundtrack()
	_line("PROTEKTOR", Pal.SYNC, 3, 30)
	_line("Children of the Void", Pal.LEMON, 1, 44)
	_head("A GAME BY")  # l10n
	_line(CompanySplash.NAME, Pal.TEXT, 2, 46, true)
	_head("SOUNDTRACK")  # l10n
	_line(st.artist, Pal.TEXT, 1, 12, true)
	_line(st.credit, Pal.SYNC, 1, 20)
	for track in st.tracks:
		if track.by == "suno":
			_line(track.title, Pal.TEXT, 1, 12, true)
	_gap(12)
	_line("Starbox music written for the game", Pal.SYNC, 1, 14)  # l10n
	for track in st.tracks:
		if track.by == "game":
			_line(track.title, Pal.TEXT, 1, 12, true)
	_gap(30)
	_head("MADE WITH")  # l10n
	_line("Godot Engine", Pal.TEXT, 1, 12, true)
	if Build.is_store("steam"):
		_line("GodotSteam", Pal.TEXT, 1, 12, true)
	_line("Fusion Pixel Font", Pal.TEXT, 1, 12, true)
	_line("Suno", Pal.TEXT, 1, 46, true)
	_head("FOR EVERY CHILD")  # l10n
	_line("who was told they were the shield.", Pal.TEXT, 1, 70)  # l10n
	_line("THANK YOU FOR PLAYING", Pal.SYNC, 2, 0)  # l10n
	length = float(rows[-1][1]) + TOP - 90.0   # stops with the last line centred


func _head(s: String) -> void:
	_line(s, Pal.TEXT_DIM, 1, 14)


func _gap(h: float) -> void:
	_next += h


var _next := 0.0


func _line(s: String, c: Color, k: int, after: float, raw: bool = false) -> void:
	var l := Art.shadow_label(s, c, k)
	if raw:
		Lang.raw(l)
	l.position = Vector2(roundf(160 - (Art.raw_width(s, k) if raw else Art.text_width(s, k)) / 2.0), TOP + _next)
	roller.add_child(l)
	rows.append([l, _next])
	_next += after


func tap(p: Vector2) -> bool:
	## Touch: the help line opens the licenses; anywhere else is confirm.
	if _can_open and p.y >= 160.0:
		_licenses = true
		return true
	return false


func run(from_title: bool = false) -> void:
	Sfx.music("good_ending", 2.0)
	if from_title:
		Prompts.watch(help, "{accept} faster   {cancel} back   {right} licenses", "Hold to speed up   B back   Tap here: licenses")
		_can_open = true
		set_meta("tap_priority", 10)
		add_to_group("tap_targets")
	else:
		Prompts.watch(help, "{accept} faster   {cancel} skip", "Hold to speed up   B skip")
	await get_tree().process_frame
	var held := 0.0
	while true:
		await get_tree().process_frame
		var d := get_process_delta_time()
		held += d
		help.modulate.a = clampf(5.0 - held, 0.35, 1.0)
		if y < length:
			y = minf(length, y + d * (FAST if Input.is_action_pressed("accept") else SPEED))
		elif Input.is_action_just_pressed("accept"):
			break   # at the end, confirm leaves
		roller.position.y = -roundf(y)
		if from_title and (_licenses or Input.is_action_just_pressed("right")):
			_licenses = false
			Sfx.play("confirm")
			var l := LicensesScreen.new()
			add_child(l)
			await l.run()
			l.queue_free()
			await get_tree().process_frame
			continue
		if Input.is_action_just_pressed("cancel"):
			break
	Sfx.play("cancel" if y < length else "confirm")
	Sfx.stop_music(1.0)
