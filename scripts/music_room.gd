class_name MusicRoom
extends Control
## The soundtrack, to listen to: opens on the title menu once you've reached
## any ending. Songs and titles come from data/soundtrack.json, the same list
## as the credits and the soundtrack release. Confirm plays the chosen song,
## which loops until another is picked; back leaves.

const ROWS := 13
const ROW_H := 10

var songs: Array = []
var sel := 0
var top := 0
var playing := -1
var labels: Array = []
var bar: ColorRect
var now: Label
var clock: Label
var viz: Node2D
var t := 0.0


static func unlocked() -> bool:
	return not Game.history.is_empty()


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var d := CreditsScreen.soundtrack()
	# a demo leaves some songs out
	songs = d.tracks.filter(func(s): return ResourceLoader.exists("res://music/" + s.file))
	var bg := TextureRect.new()
	bg.texture = Art.cine("studio")
	add_child(bg)
	var head := Art.shadow_label("MUSIC ROOM", Pal.SYNC)
	head.position = Vector2(10, 6)
	add_child(head)
	var list := Art.make_box("box")
	list.position = Vector2(6, 20)
	list.size = Vector2(150, ROWS * ROW_H + 10)
	add_child(list)
	for i in ROWS:
		var l := Lang.raw(Art.label("", Pal.TEXT))
		l.position = Vector2(8, 4 + i * ROW_H)
		list.add_child(l)
		labels.append(l)
	var side := Art.make_box("sys_box")
	side.position = Vector2(162, 20)
	side.size = Vector2(152, ROWS * ROW_H + 10)
	add_child(side)
	now = Lang.raw(Art.label("", Pal.LEMON))
	now.position = Vector2(10, 72)
	side.add_child(now)
	var by := Lang.raw(Art.label("\n".join([d.artist] + Array(Art.wrap(d.credit, 134))), Pal.TEXT_DIM))
	by.position = Vector2(10, 96)
	side.add_child(by)
	clock = Lang.raw(Art.label("", Pal.TEXT))
	clock.position = Vector2(108, 84)
	side.add_child(clock)
	var groove := ColorRect.new()
	groove.color = Pal.INK
	groove.position = Vector2(10, 87)
	groove.size = Vector2(92, 3)
	side.add_child(groove)
	bar = ColorRect.new()
	bar.color = Pal.SYNC
	bar.position = groove.position
	bar.size = Vector2(0, 3)
	side.add_child(bar)
	viz = Node2D.new()
	viz.position = Vector2(76, 38)
	viz.draw.connect(_draw_viz)
	side.add_child(viz)
	var help := Art.label("", Pal.TEXT_DIM)
	help.position = Vector2(10, 166)
	add_child(help)
	Prompts.watch(help, "{updown} choose   {accept} play   {cancel} back", "Tap a song to play it   B back")
	_rows()


func _player() -> AudioStreamPlayer:
	## The one the current song is on (Sfx crossfades between two).
	for p in [Sfx.music_a, Sfx.music_b]:
		if playing >= 0 and p.playing and p.stream and p.stream.resource_path.get_file() == songs[playing].file:
			return p
	return null


func _process(delta: float) -> void:
	t += delta
	viz.queue_redraw()
	var p := _player()
	var at := p.get_playback_position() if p else 0.0
	var whole := p.stream.get_length() if p else 0.0
	bar.size.x = roundf(92.0 * at / whole) if whole > 0.0 else 0.0
	clock.text = "%d:%02d" % [int(at) / 60, int(at) % 60]


func _draw_viz() -> void:
	## A planet under a shield of light that turns while a song plays.
	viz.draw_circle(Vector2.ZERO, 12, Pal.TEAL)
	viz.draw_circle(Vector2(-2, -2), 9, Pal.TEAL.lerp(Pal.SYNC, 0.35))
	for k in 24:
		var a := k * TAU / 24.0 + t * (0.5 if playing >= 0 else 0.05)
		var r := 20.0 + (sin(t * 2.2 + k * 1.7) * 3.0 + sin(t * 3.7 + k * 0.9) * 2.0 if playing >= 0 and Access.glitches() else 0.0)
		viz.draw_rect(Rect2((Vector2.from_angle(a) * r).round(), Vector2(2, 2)), Color(Pal.SYNC, 1.0 if k % 6 else 0.4))


func _rows() -> void:
	top = clampi(top, maxi(0, sel - ROWS + 1), sel)
	for i in ROWS:
		var k := top + i
		var l: Label = labels[i]
		l.text = "" if k >= songs.size() else "%02d  %s" % [k + 1, songs[k].title]
		l.add_theme_color_override("font_color", Pal.LEMON if k == sel else (Pal.SYNC if k == playing else Pal.TEXT_DIM))
	now.text = songs[playing].title if playing >= 0 else ""


func play(i: int) -> void:
	playing = i
	Sfx.music(str(songs[i].file).get_basename(), 0.6)
	_rows()


func scroll_by(px: float) -> void:
	_rest += px
	var n := int(_rest / ROW_H)
	_rest -= n * ROW_H
	if n != 0:
		sel = clampi(sel + n, 0, songs.size() - 1)
		_rows()


var _rest := 0.0


func tap(p: Vector2) -> bool:
	for i in ROWS:
		if Rect2(labels[i].global_position - Vector2(6, 0), Vector2(148, ROW_H)).has_point(p) and top + i < songs.size():
			sel = top + i
			play(sel)
	return true


func run() -> void:
	set_meta("tap_priority", 20)
	add_to_group("tap_targets")
	play(0)
	await get_tree().process_frame
	while true:
		await get_tree().process_frame
		var dir := int(Nav.pressed("down")) - int(Nav.pressed("up"))
		if Input.is_action_just_pressed("cancel"):
			break
		if dir != 0 and sel + dir >= 0 and sel + dir < songs.size():
			sel += dir
			Sfx.play("blip", 1.0, -14.0)
			_rows()
		elif Input.is_action_just_pressed("accept"):
			play(sel)
	Sfx.play("cancel")
	remove_from_group("tap_targets")
	Sfx.stop_music(0.8)
