class_name TouchControls
extends Control
## On-screen controls for phones and tablets, drawn at window resolution by the
## Shell (ported from Pumpkin Man). They press the game's own input actions
## (accept / cancel / up / down / left / right / run), so every screen works
## with them unchanged.
##
## - Hidden until the first touch; fade out again when a key or gamepad button
##   is used, so desktop players never see them.
## - Wide screens: the controls live in the side bars beside the game.
##   16:9 screens: they overlay the corners, semi-transparent.
## - Walking around: a floating joystick (touch anywhere on the left part of
##   the screen; a small push walks, a big push runs) and MENU. The stick is
##   only drawn while a thumb holds it.
## - There is no A button: tapping the game itself presses OK (talk, advance
##   dialog...), and so does a quick tap that never pushes the stick. Menus
##   and dialog choices are tapped directly: tap a row to select it, tap again
##   to choose.
## - Screens driven by arrows (star map, training, slots...): the joystick
##   steers the cursor, a tap is OK, with B.
## - Deployments: the joystick aims the Protektor (any angle, not just the
##   eight directions) and tapping anywhere else fires; hold to keep firing.
##   The top-right button pauses.
## - Starbox games (Game.touch_layout "console"): while one is live
##   (Game.touch_running) the stick steers, A and B sit bottom right, MENU
##   pauses, and stray taps on the picture do nothing. Paused, a tap resumes
##   and B (top right) quits.
## - Pilot Wing minigames pick a layout through Game.touch_layout (see
##   HubGame.TOUCH): "tap"/"hold"/"mash" are played by touching anywhere
##   (side bars included), "lr" by touching the left or right half, "ud" with
##   big up/down buttons, and "arrows" by the "Arrow games" setting: swipe
##   anywhere, four arrow buttons, or both (swipe on the picture, buttons
##   beside it). B quits. Stray taps on the picture do nothing while one is
##   live (Game.touch_running).
## - Long lists (tap targets with scroll_by) drag-scroll with the finger and
##   keep gliding after a flick; a drag never selects anything.
## - The top-right slot holds one button at a time, the same size either way:
##   MENU (pause), B wherever "back" exists, or nothing at all.

const PAD_ART := 37
## The floating joystick: where it can be summoned (share of screen width
## from the left), the dead centre, and how far to push to run.
const JOY_REGION := 0.45
const JOY_DEAD := 0.2
const JOY_RUN := 0.7
## A direction counts once the stick leans this far toward it (diagonals ok).
const JOY_AXIS := 0.38
## A swipe in an arrow minigame: how far (share of screen height) a finger
## travels before it counts, once per touch.
const SWIPE := 0.06
## Scrolling lists: a finger must travel this far (game pixels) before a
## touch counts as a drag instead of a tap; a flick keeps gliding, slowing
## by this factor each second.
const SCROLL_START := 5.0
const FLING_DECAY := 0.03
## Minigame layouts (Game.touch_layout) played without the stick.
const MINIGAME_LAYOUTS := ["tap", "hold", "mash", "lr", "ud", "arrows"]
## Smallest each control may be, as a share of the screen height, whatever
## room the black side bars leave (they overhang the game if they must).
const MIN_PAD := 0.24
const MIN_BUTTON := 0.12
## A dead ring around every control (share of screen height): touches there
## do nothing, so a thumb that just misses never becomes a confirm.
const GUARD := 0.07
## Screens that are steered with arrows rather than tapped.
## (The title, star map, training, save slots and name entry are tapped
## directly, so they aren't here.)
const ARROW_SCREENS := ["AchievementsScreen", "Escape", "Workshop", "PilotStatus", "OptionsScreen", "TvScreen", "HubGame"]

var active := false
var alpha := 0.0
var in_bars := false
## Where the MENU/B button goes in a mission when there are no side bars, in
## game pixels: the empty right half of the SCORE box (Mission._build_right).
const MISSION_SLOT := Vector2(304, 96)
var ck := 4.0
## Each control: {id, rect (window space), hit, guard, art, action, kind}
var controls: Array = []
## Which control each finger is holding, by touch index.
var fingers := {}
## Reference counts per action, so two sources can hold the same action.
var held := {}
## Joystick state: which finger holds it, its ring centre and knob, its size,
## and the directions it is pressing.
var joy_finger := -1
var joy_origin := Vector2.ZERO
var joy_knob := Vector2.ZERO
var joy_radius := 1.0
var joy_dirs := {}
## When the ring had to shift to stay on screen, the thumb's starting offset
## from its centre, so touching down never counts as a push.
var joy_offset := Vector2.ZERO
var joy_blocked := true
## When the stick was touched and whether it was ever pushed: a quick touch
## that never leaves the dead centre counts as a tap (OK).
var joy_start_ms := 0
var joy_pushed := false
## A touch on the stick shorter than this (ms) without a push is a tap.
const JOY_TAP_MS := 300
var running := false
## "field" (walking around and every other screen), "mission" (aim + fire)
## or "console" (a Starbox game: stick + A/B).
var layout := ""
var _laid_running := false
## 0..1: how far controls have faded aside for dialog or a tappable menu, and
## which ones. The top-right slot is handled on its own.
var dialog_fade := 0.0
var hidden_ids: Array = []
## What the shared top-right slot shows: "menu", "b" or "" (nothing).
var slot_mode := ""
var slot_alpha := {"menu": 0.0, "b": 0.0}
## The "touch_arrows" setting the controls were laid out for: 0 swipe,
## 1 buttons, 2 both.
var arrow_mode := 0
## Drag-scrolling: the list's speed (game px/s) while a finger moves it, and
## the glide left over after a flick.
var scroll_v := 0.0
var scroll_t := 0.0
var fling_v := 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func shell() -> Shell:
	return Game.shell


# ----------------------------------------------------------------- layout --

func relayout() -> void:
	## Places every control for the current window and layout.
	var sh := shell()
	if sh == null:
		return
	var win := get_viewport_rect().size
	var g := sh.game_rect
	var bar := g.position.x
	var target := maxf(1.0, roundf(win.y * 0.26 / PAD_ART))
	var min_k := ceilf(win.y * MIN_PAD / PAD_ART)
	var in_bar_k := floorf((bar - 8.0) / PAD_ART)
	in_bars = in_bar_k >= target * 0.55
	ck = minf(target, in_bar_k) if in_bars else target
	ck = maxf(ck, min_k)
	var m := 4.0 * ck
	controls.clear()
	# the shared top-right slot: MENU and B are the same size, same place
	var ss := 21.0 * _scale_for("b")
	var slot_c := Vector2(win.x - bar / 2.0, maxf(win.y * 0.14, m + ss / 2.0)) if in_bars else Vector2(win.x - m - ss / 2.0, m + ss / 2.0)
	if not in_bars and layout == "mission":
		# no side bars: the top-right corner is the planet/level box, so the
		# button sits in the empty right half of the SCORE box instead
		slot_c = g.position + MISSION_SLOT * (g.size / Vector2(320, 180))
	_add("menu", slot_c, "menu", "", "menu")
	_add("b", slot_c, "b", "cancel", "button")
	_laid_running = Game.touch_running
	if layout == "console" and Game.touch_running:
		# A over B on the right, like a handheld; in wide bars they split it
		var bs := 21.0 * _scale_for("a")
		var a_c := Vector2(win.x - bar / 2.0, win.y * 0.56) if in_bars else Vector2(win.x - m - bs * 0.6, win.y - m - bs * 1.25)
		var b_c := Vector2(win.x - bar / 2.0, win.y * 0.82) if in_bars else a_c + Vector2(-bs * 1.3, bs * 0.6)
		_add("pa", a_c, "a", "accept", "button")
		_add("pb", b_c, "b", "cancel", "button")
	var left_c := Vector2(bar / 2.0, win.y * 0.62) if in_bars else Vector2(m + PAD_ART * ck / 2.0, win.y - m - PAD_ART * ck / 2.0)
	var right_c := Vector2(win.x - bar / 2.0, win.y * 0.62) if in_bars else Vector2(win.x - m - PAD_ART * ck / 2.0, win.y - m - PAD_ART * ck / 2.0)
	match layout:
		"ud":
			_add("up", left_c, "arrow_up", "up", "button", 1.4)
			_add("down", right_c, "arrow_down", "down", "button", 1.4)
		"arrows":
			if arrow_mode != 0:
				var s := 25.0 * _scale_for("arrow_up")
				# left/right stack diagonally so they fit a narrow side bar
				var dx := s * (0.25 if in_bars else 0.55)
				var dy := s * (0.55 if in_bars else 0.0)
				_add("left", left_c + Vector2(-dx, -dy), "arrow_left", "left", "button")
				_add("right", left_c + Vector2(dx, dy), "arrow_right", "right", "button")
				_add("up", right_c + Vector2(0, -s * 0.55), "arrow_up", "up", "button")
				_add("down", right_c + Vector2(0, s * 0.55), "arrow_down", "down", "button")
	if in_bars and _bar_buttons():
		_bar_hits(win, bar)
	# the joystick isn't a fixed control: it appears where you touch
	joy_radius = PAD_ART * ck / 2.0
	queue_redraw()


func _bar_hits(win: Vector2, bar: float) -> void:
	## In side-bar mode a minigame's buttons own their whole bar (or half of
	## it, with two per side), however small they're drawn: big thumb targets.
	var top := win.y * 0.22
	for side in [0, 1]:
		var x0 := 0.0 if side == 0 else win.x - bar
		var mine := controls.filter(func(c: Dictionary) -> bool:
			return c.kind == "button" and c.id not in ["b", "pa", "pb"] and ((c.rect as Rect2).get_center().x < win.x / 2.0) == (side == 0))
		mine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a.rect as Rect2).position.y < (b.rect as Rect2).position.y)
		var h := (win.y - top) / maxf(1.0, mine.size())
		for i in mine.size():
			mine[i].hit = Rect2(x0, top + h * i, bar, h)
			mine[i].guard = mine[i].hit


func _bar_buttons() -> bool:
	## Whether this layout's buttons take over the side bars.
	return layout == "ud" or (layout == "arrows" and arrow_mode != 0)


func _scale_for(art: String, k: float = 1.0) -> float:
	## Whole-number scale for a control: its layout size, shrunk to fit a
	## narrow side bar, but never below its minimum share of the screen.
	var tex := Art.ui("t_" + art)
	var win := get_viewport_rect().size
	var sc := roundf(ck * k)
	if in_bars:
		var bar := shell().game_rect.position.x
		sc = minf(sc, floorf((bar - 6.0) / tex.get_width()))
	return maxf(maxf(1.0, sc), ceilf(win.y * MIN_BUTTON / tex.get_height()))


func _add(id: String, center: Vector2, art: String, action: String, kind: String, k: float = 1.0) -> void:
	var tex := Art.ui("t_" + art)
	var sc := _scale_for(art, k)
	var sz := tex.get_size() * sc
	var win := get_viewport_rect().size
	var pos := (center - sz / 2.0).round()
	# keep every control fully on screen
	pos = pos.clamp(Vector2(2, 2), win - sz - Vector2(2, 2))
	var r := Rect2(pos, sz)
	var hit := r.grow(r.size.x * 0.12)
	controls.append({"id": id, "rect": r, "hit": hit, "guard": hit.grow(win.y * GUARD), "art": art, "action": action, "kind": kind})


# ------------------------------------------------------------------ drawing --

func _process(delta: float) -> void:
	var want := "field"
	if _mission() != null:
		want = "mission"
	elif Game.touch_layout == "console" or MINIGAME_LAYOUTS.has(Game.touch_layout):
		want = Game.touch_layout
	var am := int(Game.settings.get("touch_arrows", 0))
	if (want == "console" and Game.touch_running != _laid_running) or want != layout or am != arrow_mode:
		_release_all()
		layout = want
		arrow_mode = am
		relayout()
	if fling_v != 0.0:
		_fling(delta)
	var target := 1.0 if active else 0.0
	if not is_equal_approx(alpha, target):
		alpha = move_toward(alpha, target, delta * 4.0)
		queue_redraw()
	# while dialog is up the pad and buttons step aside (taps advance the
	# text, choices are tapped directly); they return when the box closes
	var want_hidden: Array = []
	if _dialog_up():
		want_hidden = ["pad", "b"]
	elif _menu_up():
		want_hidden = ["pad"]
	elif layout == "field" and not _field_control() and not _arrow_screen():
		# cutscenes and fades: nothing to steer, and a tap still means OK
		want_hidden = ["pad", "b"]
	if not want_hidden.is_empty():
		if want_hidden != hidden_ids:
			if dialog_fade == 0.0 or not hidden_ids.has("pad"):
				_joy_release()
			hidden_ids = want_hidden
			relayout()
	if layout == "mission":
		joy_blocked = want_hidden.has("pad") or not _mission_steerable()
	elif MINIGAME_LAYOUTS.has(layout):
		joy_blocked = true
	else:
		joy_blocked = want_hidden.has("pad")
	if joy_blocked and joy_finger >= 0:
		_joy_release()
	var sm := _slot_mode()
	if sm != slot_mode:
		slot_mode = sm
		queue_redraw()
	for k in slot_alpha:
		var t := 1.0 if k == slot_mode else 0.0
		if not is_equal_approx(slot_alpha[k], t):
			slot_alpha[k] = move_toward(slot_alpha[k], t, delta * 6.0)
			queue_redraw()
	var dlg := 1.0 if not want_hidden.is_empty() else 0.0
	if not is_equal_approx(dialog_fade, dlg):
		dialog_fade = move_toward(dialog_fade, dlg, delta * 6.0)
		queue_redraw()
	if dialog_fade == 0.0 and dlg == 0.0 and not hidden_ids.is_empty():
		hidden_ids = []
		relayout()


func _draw() -> void:
	if alpha <= 0.0:
		return
	var a := alpha * (1.0 if in_bars else 0.6)
	if layout == "lr" and Game.touch_running:
		# the half of the screen being held lights faintly
		var win := get_viewport_rect().size
		for id in fingers.values():
			if id == "zone:left" or id == "zone:right":
				var x0 := 0.0 if id == "zone:left" else win.x / 2.0
				draw_rect(Rect2(x0, 0, win.x / 2.0, win.y), Color(Pal.SYNC, 0.08 * alpha))
	if in_bars and _bar_buttons():
		# each bar zone that acts as a button shows faintly and lights while held
		for c in controls:
			if c.kind != "button" or c.id in ["b", "pa", "pb"]:
				continue
			var hr: Rect2 = (c.hit as Rect2).grow(-ck * 2)
			var on: bool = fingers.values().has(c.id)
			draw_rect(hr, Color(Pal.PANEL.lerp(Pal.SYNC, 0.25 if on else 0.0), (0.55 if on else 0.35) * a))
			draw_rect(hr, Color(Pal.TEAL, 0.35 * a), false, maxf(1.0, ck * 0.5))
	for c in controls:
		var ca := a
		if slot_alpha.has(c.id):
			ca *= slot_alpha[c.id]
			if ca <= 0.01:
				continue
		elif hidden_ids.has(c.id):
			ca *= 1.0 - dialog_fade
			if ca <= 0.01:
				continue
		var art: String = c.art
		if fingers.values().has(c.id):
			art += "_on"
		draw_texture_rect(Art.ui("t_" + art), c.rect, false, Color(1, 1, 1, ca))
	_draw_joystick(a)


func _draw_joystick(a: float) -> void:
	## The stick under your thumb, only while it is held.
	var base := Art.ui("t_joy_base")
	var knob := Art.ui("t_joy_knob_on" if running else "t_joy_knob")
	var bs := Vector2(joy_radius * 2.0, joy_radius * 2.0)
	var ks := bs * (19.0 / 37.0)
	if joy_finger < 0:
		return
	draw_texture_rect(base, Rect2((joy_origin - bs / 2.0).round(), bs), false, Color(1, 1, 1, a * 0.85))
	draw_texture_rect(knob, Rect2((joy_knob - ks / 2.0).round(), ks), false, Color(1, 1, 1, a))
	if running:
		draw_arc(joy_origin, joy_radius * 1.08, 0, TAU, 40, Color(Pal.SYNC, 0.4 * a), maxf(1.0, ck * 0.75))


# -------------------------------------------------------------------- input --

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		_set_active(false)
	elif event is InputEventJoypadButton and event.pressed:
		_set_active(false)
	elif event is InputEventScreenTouch:
		_touch(event)
	elif event is InputEventScreenDrag:
		_drag(event)


func _set_active(on: bool) -> void:
	if on == active:
		return
	active = on
	Game.touch_active = on
	if not on:
		_release_all()
	queue_redraw()


func _touch(e: InputEventScreenTouch) -> void:
	if e.pressed:
		_set_active(true)
		_web_unlock()
		fling_v = 0.0
		var hit := _hit(e.position)
		var win := get_viewport_rect().size
		if hit.is_empty() and not joy_blocked and joy_finger < 0 and e.position.x < win.x * JOY_REGION:
			# the left part of the screen summons the joystick under the thumb
			fingers[e.index] = "joy"
			joy_finger = e.index
			joy_origin = e.position.clamp(Vector2(joy_radius + 2, joy_radius + 2), win - Vector2(joy_radius + 2, joy_radius + 2))
			joy_offset = e.position - joy_origin
			joy_knob = joy_origin
			joy_start_ms = Time.get_ticks_msec()
			joy_pushed = false
			Game.buzz(6)
			queue_redraw()
			return
		if hit.is_empty() and layout == "mission" and _mission_steerable():
			# a deployment: every other touch fires, and holding keeps firing
			fingers[e.index] = "fire"
			_press("accept")
			Game.buzz(5)
			return
		if hit.is_empty() and layout == "console" and Game.touch_running:
			# a live Starbox game: only the stick and the buttons count
			fingers[e.index] = "guard"
			return
		if hit.is_empty() and _swipe_zone():
			# an arrow minigame: a swipe anywhere (bars too) is an arrow
			fingers[e.index] = "swipe"
			set_meta("start_%d" % e.index, e.position)
			set_meta("swiped_%d" % e.index, false)
			return
		var zone := _zone_action(e.position)
		if hit.is_empty() and zone != "":
			# a minigame played by touching the screen (black bars included)
			fingers[e.index] = "zone:" + zone
			_press(zone)
			Game.buzz(8)
			queue_redraw()
			return
		if hit.is_empty() and _guarded(e.position):
			# just beside a control (or on an empty bar): ignore it entirely
			fingers[e.index] = "guard"
			return
		if hit.is_empty():
			# the game picture itself: OK (advance dialog, choose, start...)
			fingers[e.index] = "game"
			if not _game_tap_allowed():
				# a live minigame: stray taps would count as inputs
				return
			set_meta("start_%d" % e.index, e.position)
			if _scroll_target() != null:
				# a scrolling list: wait for the release to tell a tap from a drag
				set_meta("pending_%d" % e.index, true)
				set_meta("scrolling_%d" % e.index, false)
				set_meta("last_%d" % e.index, e.position)
				scroll_v = 0.0
				return
			# menus take the tap first; if one is open and the tap misses it,
			# nothing happens (no accidental confirm)
			match _offer_tap(shell().to_game(e.position)):
				0:
					_press("accept")
					set_meta("accept_%d" % e.index, true)
					Game.buzz(8)
				1:
					Game.buzz(8)
			return
		fingers[e.index] = hit.id
		Game.buzz(10)
		match hit.kind:
			"menu":
				_pause()
			"button":
				_press(hit.action)
	else:
		var id: String = fingers.get(e.index, "")
		fingers.erase(e.index)
		match id:
			"":
				pass
			"joy":
				var quick := not joy_pushed and Time.get_ticks_msec() - joy_start_ms < JOY_TAP_MS
				_joy_release()
				if quick and layout != "mission":
					# a tap on the stick that never pushed it: OK
					_tap("accept")
					Game.buzz(8)
			"fire":
				_release("accept")
			"game":
				if get_meta("pending_%d" % e.index, false):
					set_meta("pending_%d" % e.index, false)
					if get_meta("scrolling_%d" % e.index, false):
						# a flick keeps the list gliding; a drag that stopped doesn't
						fling_v = scroll_v if Time.get_ticks_msec() / 1000.0 - scroll_t < 0.1 else 0.0
					else:
						# it never moved: a tap, offered where the finger went down
						var start: Vector2 = get_meta("start_%d" % e.index, e.position)
						match _offer_tap(shell().to_game(start)):
							0:
								_tap("accept")
								Game.buzz(8)
							1:
								Game.buzz(8)
				elif get_meta("accept_%d" % e.index, false):
					set_meta("accept_%d" % e.index, false)
					_release("accept")
			"menu", "guard":
				pass
			"swipe":
				# a flick too quick for any drag event still counts
				_swipe(e.index, e.position)
			_:
				if id.begins_with("zone:"):
					_release(id.substr(5))
				for c in controls:
					if c.id == id:
						_release(c.action)
		queue_redraw()


func _drag(e: InputEventScreenDrag) -> void:
	var id: String = fingers.get(e.index, "")
	if id == "joy":
		_joy_move(e.position)
	elif id == "game" and get_meta("pending_%d" % e.index, false):
		_scroll_drag(e)
	elif id == "swipe":
		_swipe(e.index, e.position)


func _swipe(index: int, p: Vector2) -> void:
	## Once a finger has travelled far enough, taps the arrow it moved
	## toward (one arrow per touch).
	if get_meta("swiped_%d" % index, true):
		return
	var v: Vector2 = p - get_meta("start_%d" % index, p)
	if v.length() > get_viewport_rect().size.y * SWIPE:
		set_meta("swiped_%d" % index, true)
		var d := ("right" if v.x > 0 else "left") if absf(v.x) > absf(v.y) else ("down" if v.y > 0 else "up")
		_tap(d)
		Game.buzz(8)


func _scroll_target() -> Node:
	## The list a vertical drag should scroll (a tap target with scroll_by), if any.
	for n in get_tree().get_nodes_in_group("tap_targets"):
		if is_instance_valid(n) and n.is_inside_tree() and n.has_method("scroll_by") and (not n is CanvasItem or n.is_visible_in_tree()):
			return n
	return null


func _scroll_drag(e: InputEventScreenDrag) -> void:
	var k := maxf(0.001, shell().game_scale)
	if not get_meta("scrolling_%d" % e.index, false):
		var start: Vector2 = get_meta("start_%d" % e.index, e.position)
		if absf(e.position.y - start.y) / k < SCROLL_START:
			return
		set_meta("scrolling_%d" % e.index, true)
	var last: Vector2 = get_meta("last_%d" % e.index, e.position)
	set_meta("last_%d" % e.index, e.position)
	# content follows the finger: dragging up scrolls further down the list
	var dy := -(e.position.y - last.y) / k
	var tgt := _scroll_target()
	if tgt == null:
		return
	tgt.scroll_by(dy)
	var now := Time.get_ticks_msec() / 1000.0
	var dt := now - scroll_t
	scroll_t = now
	if dt > 0.0 and dt < 0.1:
		scroll_v = lerpf(scroll_v, dy / dt, 0.5)
	else:
		scroll_v = 0.0


func _fling(delta: float) -> void:
	var tgt := _scroll_target()
	if tgt == null:
		fling_v = 0.0
		return
	tgt.scroll_by(fling_v * delta)
	fling_v *= pow(FLING_DECAY, delta)
	if absf(fling_v) < 8.0:
		fling_v = 0.0


func _zone_action(p: Vector2) -> String:
	## While a touch-the-screen minigame is being played, the action a touch
	## at p holds down: OK anywhere, or left/right by half of the screen.
	if not Game.touch_running or _menu_up() or _dialog_up():
		return ""
	match layout:
		"hold", "mash", "tap":
			return "accept"
		"lr":
			return "left" if p.x < get_viewport_rect().size.x / 2.0 else "right"
	return ""


func _swipe_zone() -> bool:
	## While an arrow minigame is being played (and swiping is on), touches
	## anywhere but on a button are swipes.
	return layout == "arrows" and arrow_mode != 1 and Game.touch_running and not _menu_up() and not _dialog_up()


func _game_tap_allowed() -> bool:
	## Tapping the picture presses OK, except while a minigame is being played
	## (stray taps would count as inputs), unless it's a tap-to-play one.
	if not Game.touch_running or _menu_up() or _dialog_up():
		return true
	return layout == "tap"


func _hit(p: Vector2) -> Dictionary:
	if alpha <= 0.01 and not active:
		return {}
	for c in controls:
		if not _shown(c):
			continue
		if (c.hit as Rect2).has_point(p):
			return c
	return {}


func _guarded(p: Vector2) -> bool:
	## True for touches in the dead ring around a control, or on the empty
	## black bars beside the game: these never count as a tap on the game.
	if not shell().game_rect.has_point(p):
		return true
	for c in controls:
		if not _shown(c):
			continue
		if (c.guard as Rect2).has_point(p):
			return true
	return false


func _shown(c: Dictionary) -> bool:
	## Whether a control is currently on screen (and so can be touched).
	if slot_alpha.has(c.id):
		return c.id == slot_mode
	return not (hidden_ids.has(c.id) and dialog_fade > 0.5)


# ------------------------------------------------------------ game state ---

func _main() -> Node:
	var m: Node = Game.main
	return m if m != null and is_instance_valid(m) else null


func _mission() -> Mission:
	var m := _main()
	if m == null:
		return null
	for c in m.mission_layer.get_children():
		if c is Mission and not c.is_queued_for_deletion():
			return c
	return null


func _mission_steerable() -> bool:
	## The deployment is live: aiming and firing mean something.
	var ms := _mission()
	return ms != null and ms.running and ms.alive and not ms.finished and not ms.paused


func _dialog_up() -> bool:
	var m := _main()
	return m != null and m.dialog.visible


func _field_control() -> bool:
	## The player is walking around: the one time MENU and the stick are for
	## the field itself.
	var m := _main()
	if m == null or m.dialog.visible or m.fade_rect.color.a > 0.5:
		return false
	var w: World = m.world
	if w == null or not is_instance_valid(w) or not w.is_visible_in_tree() or w.busy or w.paused or not w.player.visible:
		return false
	if _mission() != null:
		return false
	for c in m.cine_layer.get_children():
		if c is CanvasItem and c.visible:
			return false
	for c in m.ui.get_children():
		if _is_arrow_screen(c):
			return false
	return true


func _is_arrow_screen(n: Node) -> bool:
	if not (n is CanvasItem and n.visible) or n.is_queued_for_deletion():
		return false
	var sc: Script = n.get_script()
	return sc != null and ARROW_SCREENS.has(sc.get_global_name())


func _arrow_screen() -> bool:
	## A screen steered with arrows is open (the stick moves its cursor).
	var m := _main()
	if m == null:
		return false
	for layer in [m.cine_layer, m.ui]:
		for c in layer.get_children():
			if _is_arrow_screen(c):
				return true
	return false


func _slot_mode() -> String:
	## MENU while walking around or during a deployment (it pauses); B where
	## "back" means something; nothing during dialog and cutscenes.
	if _dialog_up():
		return ""
	if _menu_up():
		return "b" if _back_available() else ""
	if layout == "mission":
		return "menu" if _mission_steerable() else ""
	if layout == "console" and Game.touch_running:
		return "menu"
	if layout == "console" and Game.touch_paused:
		return "b"   # the pause screen: B quits the game
	if MINIGAME_LAYOUTS.has(layout):
		return "b"   # a Pilot Wing game: B quits it
	if _field_control():
		return "menu"
	if _arrow_screen():
		return "b"
	return ""


func _back_available() -> bool:
	for n in get_tree().get_nodes_in_group("tap_targets"):
		if not is_instance_valid(n) or not n.is_inside_tree():
			continue
		if n is Menu:
			if n.active and n.cancellable:
				return true
		elif not n is CanvasItem or n.is_visible_in_tree():
			return true
	return false


func _menu_up() -> bool:
	## A tappable menu is open (they're operated by tapping instead).
	for n in get_tree().get_nodes_in_group("tap_targets"):
		if is_instance_valid(n) and n.is_inside_tree() and (not n is CanvasItem or n.is_visible_in_tree()):
			return true
	return false


func _offer_tap(game_pos: Vector2) -> int:
	## Offers a tap on the picture to whatever is tappable right now (menus,
	## dialog choices). 0 = nothing tappable, 1 = taken, 2 = missed.
	var targets := get_tree().get_nodes_in_group("tap_targets").filter(func(n: Node) -> bool:
		return is_instance_valid(n) and n.is_inside_tree() and (not n is CanvasItem or n.is_visible_in_tree()))
	if targets.is_empty():
		return 0
	targets.sort_custom(func(a: Node, b: Node) -> bool: return int(a.get_meta("tap_priority", 0)) > int(b.get_meta("tap_priority", 0)))
	for t in targets:
		if t.tap(game_pos):
			return 1
	return 2


static func confirm() -> void:
	## For tap targets: the second tap on a selected row means OK.
	if Game.shell and Game.shell.touch:
		Game.shell.touch._tap("accept")


# ----------------------------------------------------------------- stick ---

func _joy_move(p: Vector2) -> void:
	## In a deployment the stick aims: its exact angle becomes the Protektor's
	## facing. Elsewhere each direction is pressed with a strength from how far
	## the stick leans that way, and pushing past JOY_RUN runs. Drag beyond the
	## ring and the ring follows the thumb.
	p -= joy_offset
	var v := p - joy_origin
	if v.length() > joy_radius:
		joy_origin += v.normalized() * (v.length() - joy_radius)
		v = p - joy_origin
	joy_knob = p
	var k := v.length() / joy_radius
	if k > JOY_DEAD:
		joy_pushed = true
	if layout == "mission":
		Game.touch_aim = v / joy_radius if k > JOY_DEAD else Vector2.ZERO
		queue_redraw()
		return
	var want := {}
	if k > JOY_DEAD:
		var n := v.normalized()
		var push := clampf((k - JOY_DEAD) / (1.0 - JOY_DEAD), 0.0, 1.0)
		for pair in [["right", n.x], ["left", -n.x], ["down", n.y], ["up", -n.y]]:
			if pair[1] > JOY_AXIS:
				want[pair[0]] = clampf(pair[1] * maxf(push, 0.5), 0.4, 1.0)
	for d in ["up", "down", "left", "right"]:
		if want.has(d):
			Input.action_press(d, want[d])
		elif joy_dirs.has(d):
			Input.action_release(d)
	joy_dirs = want
	var run := not want.is_empty() and k >= JOY_RUN and _field_control()
	if run != running:
		running = run
		if run:
			_press("run")
			Game.buzz(12)
		else:
			_release("run")
	queue_redraw()


func _joy_release() -> void:
	for d in joy_dirs:
		Input.action_release(d)
	joy_dirs.clear()
	if running:
		_release("run")
	running = false
	joy_finger = -1
	Game.touch_aim = Vector2.ZERO
	queue_redraw()


func _pause() -> void:
	## Opens the pause menu on the field; in a deployment it pauses; anywhere
	## else it acts as Back.
	var m := _main()
	if m == null:
		return
	if layout == "console":
		_tap("pause")
	elif _field_control():
		m.world.run(m.field_menu)
	else:
		_tap("cancel")


func _web_unlock() -> void:
	## Web builds: a touch is the user gesture browsers require, so the
	## remembered fullscreen (on by default on phones) comes back here.
	Fullscreen.on_user_input()


# -------------------------------------------------------------- actions ----

func _press(action: String) -> void:
	if action == "":
		return
	held[action] = int(held.get(action, 0)) + 1
	if int(held[action]) == 1:
		Input.action_press(action)


func _release(action: String) -> void:
	if action == "" or not held.has(action):
		return
	held[action] = int(held[action]) - 1
	if int(held[action]) <= 0:
		held.erase(action)
		Input.action_release(action)


func _tap(action: String) -> void:
	## A quick press and release, two frames apart so "just pressed" is seen.
	_press(action)
	await get_tree().process_frame
	await get_tree().process_frame
	_release(action)


func _release_all() -> void:
	for a in held.keys():
		Input.action_release(a)
	held.clear()
	fingers.clear()
	for d in joy_dirs:
		Input.action_release(d)
	joy_dirs.clear()
	joy_finger = -1
	running = false
	fling_v = 0.0
	Game.touch_aim = Vector2.ZERO
	queue_redraw()
