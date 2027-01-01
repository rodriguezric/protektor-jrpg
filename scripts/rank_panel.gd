class_name RankPanel
extends Control
## Beside a won mission's results, on Steam: your place on the mission's
## leaderboard, with friends' scores or the top of the world. Up and Down
## switch between the two, so it never fights the result screen's own menu.

const W := 112
const ROWS := 7
const TABS := ["FRIENDS", "WORLD"]  # l10n

var board := {}
var tab := 0
var box: NinePatchRect
var body: Control
var _waiting := true


static func open(parent: Node, pos: Vector2, level_id: String, score: int, details: PackedInt32Array) -> RankPanel:
	var p := RankPanel.new()
	p.position = pos
	parent.add_child(p)
	p._load(level_id, score, details)
	return p


func _init() -> void:
	box = Art.make_box("sys_box")
	box.size = Vector2(W, 42 + ROWS * 11)
	add_child(box)
	body = Control.new()
	box.add_child(body)


func _load(level_id: String, score: int, details: PackedInt32Array) -> void:
	_note("Asking Steam...")  # l10n
	var b: Dictionary = await SteamService.submit_score(level_id, score, details)
	if not is_inside_tree():
		return
	_waiting = false
	if b.is_empty():
		_note("Steam didn't answer. Your best score goes up next time you clear this mission.")  # l10n
		return
	board = b
	# alone among friends: the world is the better view
	tab = 1 if board.friends.size() <= 1 else 0
	_show()
	Sfx.play("chime", 1.1, -10.0)


func _process(_d: float) -> void:
	if _waiting or board.is_empty():
		return
	if Input.is_action_just_pressed("up") or Input.is_action_just_pressed("down"):
		flip()


func flip() -> void:
	tab = 1 - tab
	Sfx.play("blip")
	_show()


func _note(text: String) -> void:
	_clear()
	_head()
	var lines := Art.wrap(tr(text), W - 12)
	for i in lines.size():
		var l := Lang.raw(Art.label(lines[i], Pal.TEXT_DIM))
		l.position = Vector2(6, 20 + i * 11)
		body.add_child(l)


func _clear() -> void:
	for c in body.get_children():
		c.queue_free()


func _head() -> void:
	var h := Art.label("STEAM RANKING", Pal.SYNC)
	h.position = Vector2(6, 4)
	body.add_child(h)


func _show() -> void:
	_clear()
	_head()
	if int(board.rank) > 0:
		var r := Art.label(tr("You: %d of %d") % [board.rank, maxi(board.total, board.rank)], Pal.LEMON)
		r.position = Vector2(6, 15)
		body.add_child(r)
	var x := 6.0
	for i in TABS.size():
		var l := Art.label(TABS[i], Pal.TEXT if i == tab else Pal.TEXT_DIM)
		l.position = Vector2(x, 28)
		body.add_child(l)
		if i == tab:
			var line := ColorRect.new()
			line.color = Pal.SYNC
			line.position = Vector2(x, 38)
			line.size = Vector2(Art.text_width(TABS[i]), 1)
			body.add_child(line)
		x += Art.text_width(TABS[i]) + 10
	# which way to switch: a small up and down arrow
	for k in 2:
		for i in 3:
			var a := ColorRect.new()
			a.color = Pal.TEXT_DIM
			a.size = Vector2(1 + i * 2, 1)
			a.position = Vector2(W - 11 - i, 29 + i if k == 0 else 37 - i)
			body.add_child(a)
	var rows := visible_rows(board.friends if tab == 0 else board.top)
	for i in rows.size():
		var e: Dictionary = rows[i]
		var col := Pal.LEMON if e.me else Pal.TEXT
		var y := 41 + i * 11
		var n := Lang.raw(Art.label(str(e.rank), Pal.TEXT_DIM))
		n.position = Vector2(6, y)
		body.add_child(n)
		var sc: String = str(e.score)
		var s := Lang.raw(Art.label(sc, col))
		s.position = Vector2(W - 6 - Art.raw_width(sc), y)
		body.add_child(s)
		var nx := 10.0 + maxf(12.0, Art.raw_width(str(e.rank)))
		var nm := Lang.raw(Art.label(fit_name(e.name, s.position.x - nx - 4.0), col))
		nm.position = Vector2(nx, y)
		body.add_child(nm)


static func visible_rows(entries: Array) -> Array:
	## The first ROWS, or if you're further down, the top few and then you.
	if entries.size() <= ROWS:
		return entries
	var out := entries.slice(0, ROWS)
	if out.any(func(e): return e.me):
		return out
	for e in entries:
		if e.me:
			out[-1] = e
	return out


static func fit_name(name: String, w: float) -> String:
	## A Steam name in the letters this font has, cut to the space it gets.
	var out := ""
	for i in name.length():
		var c := name.unicode_at(i)
		if c >= 32 and _has_glyph(c):
			out += name[i]
	out = out.strip_edges()
	if out == "":
		out = TranslationServer.translate("Pilot")
	if Art.raw_width(out) <= w:
		return out
	while out.length() > 1 and Art.raw_width(out + "..") > w:
		out = out.left(-1)
	return out + ".."


static func _has_glyph(c: int) -> bool:
	if Art.font.has_char(c):
		return true
	for f in Art.font.fallbacks:
		if f.has_char(c):
			return true
	return false
