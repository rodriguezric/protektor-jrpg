class_name Mission
extends Control
## Reflex combat. Loads one of Protektor's mission JSONs and runs it exactly like
## MissionDriver did (timeline events, spawner geometry, shield/cannon rules,
## triggers), in the original 480x480 logical arena. Everything you see is new:
## a pixel planet in a 176px window, side panels, and a lot of juice.

const L := 480.0
const K := 176.0 / 480.0
const CENTER := Vector2(240, 240)
const ARENA := Rect2(72, 2, 176, 176)
const PLAYER_CORE := 16.0
const SHIELD_T := 7.0
const PLAYER_RADIUS := 19.5
const BLOCK_RADIUS := 23.0
const CANNON_LEN := 18.0
const MAX_BULLETS := 3
## Weapons: shots in flight, speed, hit radius, damage, cooldown multiplier.
const WEAPON_STATS := {
	"basic": {"max": 3, "speed": 560.0, "r": 5.0, "dmg": 1.0, "cd": 1.0},
	"wave": {"max": 3, "speed": 470.0, "r": 14.0, "dmg": 1.0, "cd": 1.15},
	"beam": {"max": 1, "speed": 0.0, "r": 6.0, "dmg": 3.0, "cd": 7.0},
	"auto": {"max": 3, "speed": 600.0, "r": 5.0, "dmg": 1.0, "cd": 1.0},
}
## Beam Shot: a lance that lasts a moment, follows your aim and pierces
## everything on its line, hitting each target once.
const BEAM_LIFE := 0.32
const EXT_SHIELD_REACH := 14.0
const MISSILE_INTERVAL := 2.6
const MISSILE_SPEED := 300.0
const MISSILE_TURN := 6.0
const MISSILE_LIFE := 3.0
const BULLET_SPEED := 560.0
const BULLET_R := 5.0
const BULLET_DMG := 1.0
const MAX_HP := 5.0
const HITSTUN_SEC := 0.18
const HITSTUN_SCALE := 0.28
const SPAWN_MARGIN := 42.0
const FAST_INSET := 68.0
const ASSIST_CONE := 0.42

var level_id := ""
var arcade := false
var play_intro := true
## What the cinematic before the mission already showed: "" (nothing, start
## from black), "warp" (stars streaming) or "planet" (the planet close up).
var intro_from := ""
var data := {}
var header := {}
var planet_key := "green_planet"
var planet_type := "terra_virex"
var level_index := 1
var timeline: Array = []
var triggers: Array = []
var t_index := 0
var level_t := 0.0
var last_spawn_t := 1.0
var running := false
var alive := true
var finished := false
var paused := false
var hp := MAX_HP
var red_hp := 0.0
var training := false
## The guided orientation (data has "orientation": true), else null: it
## sends the threats and ends the mission instead of a timeline.
var lessons: Orientation = null
var lo := {}
var wstat := {}
var fire_cd_base := 0.14
var block_reach := PLAYER_RADIUS
var shot_block_r := BLOCK_RADIUS
var missiles: Array = []
var _missile_t := 1.5
var _fire_buffer := 0.0
var red_cells: Array = []
var credits_earned := 0
var facing := Vector2.UP
var speed_scale := 1.0
var _dev_tag: Label
var dev_god_hits := 0
## Spawn positions draw from their own RNG so ./run_mission's timeline jumps
## (DevPanel) replay a run with the same seed and get the same spawns.
var spawn_rng := RandomNumberGenerator.new()
## [level_t, spawn position] of each spawn in ./run_mission sessions (autotest checks replays).
var dev_spawn_log: Array = []
## ./run_mission timeline jump: fast-forwarding to a time (see _dev_catch_up).
var _dev_catching := false
var _dev_fps := 0
var _dev_vsync := DisplayServer.VSYNC_ENABLED
## Catch-up runs the mission this many times faster, muted, behind a cover.
const DEV_CATCHUP_SCALE := 16.0
## During catch-up, a threat still alive this many mission seconds after it
## appeared is destroyed (standing in for the player shooting it), so holds
## (wait_until_clear) don't stall the skip.
const DEV_CATCHUP_KILL_AFTER := 4.0


func pace() -> float:
	## How fast threats, shots and bosses move: hit-stop (speed_scale) times
	## the assist setting's slow-down.
	return speed_scale * Access.pace_k()
var _hitstun_until := 0.0
var freeze := 0.0
var threats: Array = []
var shots: Array = []
var bolts: Array = []
var beam := {}
var fired_triggers := {}
var score := 0
var shown_score := 0.0
var defeated_n := 0
var blocks := 0
var streak := 0
var best_streak := 0
var hits_taken := 0
var _aim_mode := "key"
var _fire_cd := 0.0
var _result := {}
var _done_sig := false
var _shake_t := 0.0
var _shake_amt := 0.0
var _mood := ""
var _mood_t := 0.0
var _heart_t := 0.0
var _chatter_t := 18.0
var _skip := false
var _sync0 := 0
var _victory_msg := ""
var cannon_k := 0.0
var shield_k := 0.0
var _recoil := 0.0
var _shield_pulse := 0.0
var _planet_frame := 0.0

# nodes
var arena: Control
## The arena's world (space, stars, threats, shots, the player, fx) inside
## the clipped arena: a boss phase transform zooms it toward the boss.
var view: Node2D
## A boss phase transform in progress (begin_boss_transform), else empty.
var _xf := {}
var space: TextureRect
var stars: StarLayer
var danger: ColorRect
var vignette: ColorRect
var threat_root: Node2D
## Drifting rocks (Threat.is_cover), drawn over the ships they shield.
var drift_root: Node2D
var shot_layer: ShotLayer
var core: PlayerCore
var fx: Fx
var hud_fx: Fx
var popups: Node2D
var overlay: Control
var frame_box: NinePatchRect
var left_panel: Control
var right_panel: Control
var portrait: TextureRect
var comms_name: Label
var comms_text: Label
var comms_clip: Control
var _comms_scroll: Tween
const COMMS_W := 60.0
var score_label: Label
var level_label: Label
var streak_label: Label
var cells: Array = []
var sync_label: Label
var sync_bar: ColorRect
var prog_bar: ColorRect
## "[Esc] pause" / "(start) pause": hidden while playing by touch (the pause
## button sits there).
var pause_hint: Label
var _comms_queue: Array = []
## Bosses and mini-bosses (data/bosses.json) alive in the arena, the ids
## beaten this mission, and the HP bar along the top of the arena.
signal boss_spawned(boss: Boss)
signal boss_defeated(boss_id: String, is_mini: bool)
var bosses: Array = []
var bosses_beaten: Array = []
var boss_bar: Control
var _boss_fill: ColorRect
var _boss_name: Label
## While a boss intro (or death) is being staged the timeline holds and the
## level can't end.
var _hold := 0
## Everything the shield has stopped (rocks and shots); intent threats wake on it.
var block_count := 0
## Where the player has faced lately ([level-clock seconds, angle]), for
## spawn_side "echo" (Mechanon: threats arrive where you were facing).
var _facing_log: Array = []
var _comms_busy := false
## Codec calls: the pilot whose face is in the portrait panel ("" = the
## protagonist), the panel's name label, and the static drawn over a swap.
var _pilot_on := ""
var _pilot_mood := ""
var portrait_name: Label
var portrait_static: TextureRect
## This level's scripted pilot calls (data/pilot_comms.json), soonest first:
## [{t, pilot, text, mood}]. Story missions only.
var _pilot_script: Array = []
static var _pilot_comms_data: Dictionary = {}
const PILOT_CALL_AT := {"start": 0.06, "mid": 0.45, "late": 0.75}
## Codec look over an incoming pilot's face, on whole pixels: dark scanlines
## every other row, a bright band rolling down, a tint toward the caller's
## colour, darkened edges, and rows that tear a pixel sideways. 'harsh' (0-1)
## drives the tears and flicker up for Midas' breakdown.
const CODEC_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform vec4 tint : source_color = vec4(0.5, 0.8, 0.8, 1.0);
uniform float time = 0.0;
uniform float harsh = 0.0;
uniform vec2 box = vec2(64.0, 64.0);
float hash(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 px = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 p = floor(FRAGCOORD.xy);
	vec2 l = floor(UV * box);
	float tick = floor(time * (8.0 + harsh * 16.0));
	// tears: a row (or a run of rows when harsh) slides a pixel or two
	float tear = step(1.0 - (0.025 + harsh * 0.22), hash(vec2(floor(l.y / (1.0 + harsh * 3.0)), tick)));
	float shift = tear * (hash(vec2(l.y, tick + 7.0)) < 0.5 ? -1.0 : 1.0) * (1.0 + floor(harsh * 2.0 * hash(vec2(tick, l.y))));
	vec3 c = texture(screen_tex, (p + vec2(shift, 0.0) + 0.5) / px).rgb;
	// colour toward the caller's channel, keeping the face's light and shade
	float luma = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, luma * tint.rgb * 1.55, 0.32 + harsh * 0.2);
	// scanlines
	c *= mod(l.y, 2.0) < 1.0 ? 1.0 : 0.68;
	// the rolling band, a few rows tall, stepping a row at a time
	float band = fract(time * 0.28) * (box.y + 16.0) - 8.0;
	float d = abs(l.y - floor(band));
	c += tint.rgb * 0.16 * step(d, 2.0) * (1.0 - d / 3.0);
	// flicker
	c *= 1.0 - 0.08 * step(0.85 - harsh * 0.4, hash(vec2(tick, 3.0)));
	// darkened rim
	float e = min(min(l.x, box.x - 1.0 - l.x), min(l.y, box.y - 1.0 - l.y));
	c *= e < 1.0 ? 0.55 : (e < 3.0 ? 0.8 : 1.0);
	COLOR = vec4(c, 1.0);
}
"""
const PILOT_CHANNEL := {"hiro": 1, "pala": 2, "midas": 3}
var codec_fx: ColorRect
var codec_label: Label
var codec_dot: ColorRect
var _codec_t := 0.0
var _codec_harsh := 0.0
const PILOT_COLOR := {"hiro": Color("8fc7e8"), "pala": Color("f0b48a"), "midas": Color("e8d27a")}

signal mission_done


func setup(p_level: String, p_arcade: bool, p_intro: bool, p_data: Dictionary = {}, p_training: bool = false) -> void:
	level_id = p_level
	arcade = p_arcade
	play_intro = p_intro and not p_training
	training = p_training
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	lo = Game.loadout(arcade)
	wstat = WEAPON_STATS.get(lo.weapon, WEAPON_STATS.basic)
	fire_cd_base = Data.FIRE_COOLDOWN[clampi(int(lo.cooldown), 0, 3)] * float(wstat.cd)
	red_hp = float(lo.armor)
	if lo.ext_shield:
		block_reach = PLAYER_RADIUS + EXT_SHIELD_REACH
		shot_block_r = BLOCK_RADIUS + EXT_SHIELD_REACH
	data = p_data
	if DevPanel.enabled():
		# a fresh run gets a new seed; a timeline jump replays the last one
		if Game.dev_jump < 0.0:
			Game.dev_seed = randi()
		spawn_rng.seed = Game.dev_seed
		if Game.dev_jump >= 0.0:
			AudioServer.set_bus_mute(0, true)   # silent from the first frame of the replay
	else:
		spawn_rng.randomize()
	_load()
	_build()
	if play_intro:
		_intro_prep()


# ------------------------------------------------------------------ load ---

func _load() -> void:
	if data.is_empty():
		var f := FileAccess.open("res://data/missions/%s.json" % level_id, FileAccess.READ)
		data = JSON.parse_string(f.get_as_text()) if f else {}
	header = data.get("header", {})
	planet_type = str(data.get("planet_type", level_id.split("_level_")[0]))
	level_index = int(data.get("level_index", 1))
	planet_key = str(header.get("planet_texture", Data.PLANET_INFO.get(planet_type, {}).get("tex", "green_planet")))
	if training:
		# the sim pod draws a wireframe globe on a grid, not a planet in space
		planet_key = ArtMission.SIM_GLOBE
	if bool(data.get("orientation", false)):
		lessons = Orientation.new(self)
		_keep_face = true   # the Instructor stays on the comms throughout
	for e in data.get("events", []):
		if typeof(e) != TYPE_DICTIONARY:
			continue
		if e.has("trigger"):
			triggers.append(e)
		else:
			timeline.append(e)
	timeline.sort_custom(func(a, b): return float(a.get("time", 0.0)) < float(b.get("time", 0.0)))
	for e in timeline:
		if ["spawn_enemy", "spawn_boss", "spawn_miniboss"].has(str(e.get("type", ""))):
			last_spawn_t = maxf(last_spawn_t, float(e.get("time", 0.0)))


static func enemy_configs() -> Dictionary:
	if Engine.has_meta("pk_enemies"):
		return Engine.get_meta("pk_enemies")
	var f := FileAccess.open("res://data/enemies.json", FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text()) if f else {}
	Engine.set_meta("pk_enemies", d)
	return d


static func enemy_rosters() -> Dictionary:
	## data/enemy_rosters.json: planet_type -> base enemy id -> overrides
	## (any enemies.json field, plus name and art).
	if Engine.has_meta("pk_rosters"):
		return Engine.get_meta("pk_rosters")
	var f := FileAccess.open("res://data/enemy_rosters.json", FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text()) if f else {}
	if typeof(d) != TYPE_DICTIONARY:
		d = {}
	Engine.set_meta("pk_rosters", d)
	return d


static func enemy_config(kind: String, planet: String) -> Dictionary:
	## The base enemies.json entry for `kind` with `planet`'s roster entry on
	## top. A planet without an entry for it gets the base unchanged.
	var cfg: Dictionary = enemy_configs().get(kind, {}).duplicate()
	var over = enemy_rosters().get(planet, {})
	if typeof(over) == TYPE_DICTIONARY and typeof(over.get(kind)) == TYPE_DICTIONARY:
		cfg.merge(over[kind], true)
	return cfg


# ----------------------------------------------------------------- build ---

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Pal.INK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# arena
	arena = Control.new()
	arena.position = ARENA.position
	arena.size = ARENA.size
	arena.clip_contents = true
	add_child(arena)
	view = Node2D.new()
	arena.add_child(view)
	space = TextureRect.new()
	# ./run_mission ... --no-nebula: plain dark space, to compare the look
	var nebula := not Build.dev_args().has("--no-nebula")
	space.texture = Art.space(176, 176, planet_key, nebula)
	space.modulate.a = 1.0 if training else NEBULA_ALPHA
	view.add_child(space)
	stars = StarLayer.new()
	stars.m = self
	view.add_child(stars)
	danger = ColorRect.new()
	danger.size = ARENA.size
	danger.color = Color(Pal.BLOOD, 0.0)
	view.add_child(danger)
	threat_root = Node2D.new()
	view.add_child(threat_root)
	drift_root = Node2D.new()
	view.add_child(drift_root)
	shot_layer = ShotLayer.new()
	shot_layer.m = self
	view.add_child(shot_layer)
	core = PlayerCore.new()
	core.m = self
	core.position = (CENTER * K).round()
	view.add_child(core)
	if lessons:
		var mk := Orientation.Marker.new()
		mk.m = self
		mk.position = core.position
		view.add_child(mk)
	fx = Fx.new()
	view.add_child(fx)
	popups = Node2D.new()
	view.add_child(popups)
	vignette = ColorRect.new()
	vignette.size = ARENA.size
	vignette.color = Color(Pal.BLOOD, 0.0)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arena.add_child(vignette)
	overlay = Control.new()
	overlay.size = ARENA.size
	arena.add_child(overlay)
	frame_box = Art.make_box("sys_box")
	frame_box.draw_center = false
	frame_box.position = ARENA.position - Vector2(2, 2)
	frame_box.size = ARENA.size + Vector2(4, 4)
	add_child(frame_box)
	_build_left()
	_build_right()
	hud_fx = Fx.new()
	add_child(hud_fx)


func _build_left() -> void:
	left_panel = Control.new()
	add_child(left_panel)
	var pbox := Art.make_box("bar_box")
	pbox.position = Vector2(0, 2)
	pbox.size = Vector2(70, 70)
	left_panel.add_child(pbox)
	portrait = TextureRect.new()
	portrait.position = Vector2(11, 11)
	pbox.add_child(portrait)
	portrait_static = TextureRect.new()
	portrait_static.position = Vector2(3, 3)
	portrait_static.size = Vector2(64, 64)
	portrait_static.visible = false
	pbox.add_child(portrait_static)
	codec_fx = ColorRect.new()
	codec_fx.position = Vector2(3, 3)
	codec_fx.size = Vector2(64, 64)
	codec_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = CODEC_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	codec_fx.material = mat
	codec_fx.visible = false
	pbox.add_child(codec_fx)
	codec_label = Art.label("", Pal.SYNC)
	codec_label.position = Vector2(5, 3)
	codec_label.visible = false
	pbox.add_child(codec_label)
	codec_dot = ColorRect.new()
	codec_dot.color = Pal.BLOOD
	codec_dot.size = Vector2(2, 2)
	codec_dot.position = Vector2(62, 6)
	codec_dot.visible = false
	pbox.add_child(codec_dot)
	portrait_name = Art.label(_player_label(), Pal.SYNC)
	portrait_name.position = Vector2(4, 72)
	left_panel.add_child(portrait_name)
	var cbox := Art.make_box("sys_box")
	cbox.position = Vector2(2, 84)
	cbox.size = Vector2(68, 92)
	left_panel.add_child(cbox)
	var hd := Art.label("COMMS", Pal.TEXT_DIM)
	hd.position = Vector2(5, 3)
	cbox.add_child(hd)
	comms_name = Lang.raw(Art.label("", Pal.SYNC))  # names arrive translated
	comms_name.position = Vector2(5, 15)
	cbox.add_child(comms_name)
	# the message window clips, and the text inside scrolls like a terminal
	comms_clip = Control.new()
	comms_clip.position = Vector2(5, 26)
	comms_clip.size = Vector2(COMMS_W, 62)
	comms_clip.clip_contents = true
	cbox.add_child(comms_clip)
	comms_text = Label.new()
	comms_text.add_theme_color_override("font_color", Pal.TEXT)
	comms_clip.add_child(comms_text)
	_set_mood("closed")


func _build_right() -> void:
	right_panel = Control.new()
	right_panel.position = Vector2(250, 0)
	add_child(right_panel)
	var info: Dictionary = Data.PLANET_INFO.get(planet_type, {})
	var pb := Art.make_box("bar_box")
	pb.position = Vector2(0, 3)
	pb.size = Vector2(68, 34)
	right_panel.add_child(pb)
	var ps := TextureRect.new()
	ps.texture = Art.planet(planet_key, 14, 0)
	ps.position = Vector2(3, 7)
	ps.set_meta("spin", true)
	pb.add_child(ps)
	var nm := Label.new()
	var pname := tr(str(header.get("planet_name", info.get("name", planet_type)))).to_upper()
	# a word a line (TERRA / VIREX); CJK names have no spaces, so wrap them to
	# the room right of the planet
	var words := Art.wrap(pname, pb.size.x - 22) if Art.has_cjk(pname) else pname.split(" ")
	nm.text = "\n".join(words)
	nm.position = Vector2(20, 3)
	nm.add_theme_constant_override("line_spacing", 0 if Art.has_cjk(nm.text) else -2)
	nm.add_theme_color_override("font_color", Pal.TEXT)
	pb.add_child(nm)
	var lv := Art.label(tr("LESSON %d") % level_index if lessons else tr("LEVEL %02d") % level_index, Pal.SYNC)
	level_label = lv
	lv.position = Vector2(4, 22)
	pb.add_child(lv)
	var widest := 0
	for wd in words:
		widest = maxi(widest, Art.text_width(wd))
	if widest > int(pb.size.x) - 20 - 4:
		# a long one-word name (TEMPESTRIS) gets the whole top row, with the
		# planet and the level beneath it
		nm.text = " ".join(words)
		nm.position = Vector2(roundf((pb.size.x - Art.text_width(nm.text)) / 2.0), 4)
		ps.position = Vector2(4, 16)
		lv.position = Vector2(21, 18)
	var ib := Art.make_box("box")
	ib.position = Vector2(0, 40)
	ib.size = Vector2(68, 30)
	right_panel.add_child(ib)
	var il := Art.label("INTEGRITY", Pal.TEXT_DIM)
	il.position = Vector2(5, 3)
	ib.add_child(il)
	for i in int(MAX_HP):
		var c := TextureRect.new()
		c.texture = Art.ui("cell_on")
		c.position = Vector2(5 + i * 12, 15)
		ib.add_child(c)
		cells.append(c)
	# Red integrity sits on top of the normal cells and is spent first.
	for i in int(red_hp):
		var c := TextureRect.new()
		c.texture = Art.ui("cell_red")
		c.position = Vector2(5 + i * 12, 15)
		ib.add_child(c)
		red_cells.append(c)
		if Access.colour_assist():
			# armor cells: orange with a light edge instead of red on dark
			c.modulate = Color(1.4, 1.15, 0.6)
			var edge := ReferenceRect.new()
			edge.border_color = Pal.CREAM
			edge.editor_only = false
			edge.border_width = 1.0
			edge.size = c.texture.get_size() + Vector2(2, 2)
			edge.position = Vector2(-1, -1)
			c.add_child(edge)
	var sb := Art.make_box("box")
	sb.position = Vector2(0, 73)
	sb.size = Vector2(68, 44)
	right_panel.add_child(sb)
	var sl := Art.label("SCORE", Pal.TEXT_DIM)
	sl.position = Vector2(5, 3)
	sb.add_child(sl)
	score_label = Art.label("0", Pal.LEMON)
	score_label.position = Vector2(5, 14)
	sb.add_child(score_label)
	streak_label = Art.label("", Pal.SYNC)
	streak_label.position = Vector2(5, 27)
	sb.add_child(streak_label)
	var yb := Art.make_box("sys_box")
	yb.position = Vector2(0, 120)
	yb.size = Vector2(68, 56)
	right_panel.add_child(yb)
	var yl := Art.label("SYNC", Pal.TEXT_DIM)
	yl.position = Vector2(5, 3)
	yb.add_child(yl)
	sync_label = Art.label("", Pal.SYNC)
	sync_label.position = Vector2(34, 3)
	yb.add_child(sync_label)
	var sbb := ColorRect.new()
	sbb.color = Pal.INK
	sbb.position = Vector2(5, 15)
	sbb.size = Vector2(58, 5)
	yb.add_child(sbb)
	sync_bar = ColorRect.new()
	sync_bar.color = Pal.SYNC
	sync_bar.position = Vector2(6, 16)
	sync_bar.size = Vector2(0, 3)
	yb.add_child(sync_bar)
	var wl := Art.label("THREAT WAVES" if not lessons else "LESSONS", Pal.TEXT_DIM)  # l10n
	wl.position = Vector2(5, 25)
	yb.add_child(wl)
	var pbb := ColorRect.new()
	pbb.color = Pal.INK
	pbb.position = Vector2(5, 37)
	pbb.size = Vector2(58, 5)
	yb.add_child(pbb)
	prog_bar = ColorRect.new()
	prog_bar.color = Pal.BLOOD.lerp(Pal.ORANGE, 0.4)
	prog_bar.position = Vector2(6, 38)
	prog_bar.size = Vector2(0, 3)
	yb.add_child(prog_bar)
	pause_hint = Art.label("", Pal.TEXT_DIM)
	Prompts.watch(pause_hint, "{pause} pause")
	pause_hint.position = Vector2(5, 44)
	yb.add_child(pause_hint)
	_sync0 = Game.sync_percent()
	_update_sync()


# ------------------------------------------------------------------- run ---

func run() -> Dictionary:
	var music_path := str(header.get("music", {}).get("file_path", ""))
	if play_intro:
		await _intro()
	else:
		shield_k = 1.0
		cannon_k = 1.0
		if training:
			await _sim_banner()
	if music_path != "":
		Sfx.music(music_path.get_file().get_basename(), 0.6)
	running = true
	update_dev_tag()
	_set_mood("")
	_build_pilot_script()
	if DevPanel.enabled():
		if Game.dev_jump >= 0.0:
			var to := Game.dev_jump
			Game.dev_jump = -1.0
			await _dev_catch_up(to)
		Engine.time_scale = Game.dev_speed
	if not _done_sig:
		await mission_done
	return _result


## Intro pacing, from Protektor's MissionDriver.
const INTRO_BLACK_HOLD_SEC := 0.08
const INTRO_STAR_WARP_SEC := 3.0
const INTRO_WARP_TO_PLANET_SEC := 4.0
const INTRO_NAME_FLASH_IN_SEC := 0.05
const INTRO_NAME_FLASH_OUT_SEC := 0.15
const INTRO_NAME_FADE_IN_SEC := 0.51
const INTRO_NAME_HOLD_SEC := 2.0
const INTRO_NAME_FADE_OUT_SEC := 1.0
const INTRO_PLANET_ZOOM_OUT_SEC := 2.4
const INTRO_COMPONENT_BUILD_SEC := 1.15
const INTRO_HUD_FADE_SEC := 1.2
const INTRO_PLANET_START_SCALE := 0.16
const INTRO_PLANET_SCREEN_FILL := 0.70
const INTRO_ZOOM_LOOP_FADE_OUT_SEC := 12.0
const INTRO_SPACE_FADE_SEC := 1.6
## The galaxy backdrop sits at half strength over the dark arena.
const NEBULA_ALPHA := 0.5

var _zoom_loop: AudioStreamPlayer
var _intro_black: ColorRect
var _intro_warp: IntroWarp


static func intro_close_scale() -> float:
	## planet_scale of the close-up the warp ends on.
	return ARENA.size.x * INTRO_PLANET_SCREEN_FILL / 16.0


func _intro_prep() -> void:
	## Applied in setup, before the first frame is drawn, so the finished arena
	## never shows through before the warp.
	core.modulate.a = 0.0
	core.planet_scale = INTRO_PLANET_START_SCALE
	left_panel.modulate.a = 0.0
	right_panel.modulate.a = 0.0
	frame_box.modulate.a = 0.0
	# the galaxy backdrop stays hidden until the planet has pulled back out
	space.modulate.a = 0.0
	stars.warp = 0.0
	# The warp streams across the whole screen (not just the arena square),
	# from the arena's centre, over the same ink as the rest of the screen.
	_intro_warp = IntroWarp.new()
	_intro_warp.m = self
	add_child(_intro_warp)
	move_child(_intro_warp, 1)
	_intro_black = ColorRect.new()
	_intro_black.size = Vector2(320, 180)
	_intro_black.color = Pal.INK
	_intro_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_intro_black)
	move_child(_intro_black, 2)
	if intro_from == "warp":
		# the cinematic's warp is already at speed: no black, no spin-up
		_intro_black.color.a = 0.0
		stars.warp = 0.68
	elif intro_from == "planet":
		# the cinematic ends on the planet close up: start right there
		_intro_black.color.a = 0.0
		core.modulate.a = 1.0
		core.planet_scale = intro_close_scale()
		return
	# The zoom loop starts the moment the mission loads, like the original.
	_zoom_loop = AudioStreamPlayer.new()
	Sfx.itch_web_stream(_zoom_loop)
	var stream = load("res://music/zooming_loop2.mp3")
	if stream:
		stream = stream.duplicate()
		stream.loop = true
		_zoom_loop.stream = stream
		_zoom_loop.volume_db = 0.0 if not Sfx.muted_music else -80.0
		_zoom_loop.bus = Sfx.MUSIC_BUS
		add_child(_zoom_loop)
		_zoom_loop.play()


func _watch_skip() -> void:
	## Z fast-forwards the intro.
	while _intro_running:
		if Input.is_action_just_pressed("accept"):
			_skip = true
			Engine.time_scale = 6.0
		await get_tree().process_frame
	Engine.time_scale = 1.0


var _intro_running := false


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if _dev_catching:
		_dev_restore()


func _intro() -> void:
	_intro_running = true
	_watch_skip()
	Sfx.stop_music(0.8)
	var max_scale := intro_close_scale()
	if intro_from != "planet":
		if intro_from != "warp":
			await get_tree().create_timer(INTRO_BLACK_HOLD_SEC).timeout
			# 1. Star warp: the streaks accelerate while the black lifts (the
			# zoom loop is the only sound here).
			var t1 := create_tween().set_parallel(true)
			t1.tween_property(stars, "warp", 0.68, INTRO_STAR_WARP_SEC).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			t1.tween_property(_intro_black, "color:a", 0.0, INTRO_STAR_WARP_SEC * 0.68)
			await t1.finished
		# 2. Warp to the planet: it appears as a speck at the end of the tunnel
		# and rushes up to fill the view (it grows; it doesn't fade in).
		core.modulate.a = 1.0
		var t2 := create_tween().set_parallel(true)
		t2.tween_property(stars, "warp", 1.0, INTRO_WARP_TO_PLANET_SEC).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		t2.tween_property(core, "planet_scale", max_scale, INTRO_WARP_TO_PLANET_SEC).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		await t2.finished
		stars.warp = 0.0
		# 3. The planet's name, after a white flash over the whole screen; the
		# zoom loop begins its long fade.
		if _zoom_loop and _zoom_loop.playing:
			var zf := _zoom_loop.create_tween()
			zf.tween_property(_zoom_loop, "volume_db", -60.0, INTRO_ZOOM_LOOP_FADE_OUT_SEC).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			zf.tween_callback(_zoom_loop.stop)
		var flash := ColorRect.new()
		flash.size = Vector2(320, 180)
		flash.color = Color(1, 1, 1, 0)
		flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(flash)
		var tf := create_tween()
		tf.tween_property(flash, "color:a", Access.flash_k(), INTRO_NAME_FLASH_IN_SEC).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tf.tween_property(flash, "color:a", 0.0, INTRO_NAME_FLASH_OUT_SEC).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		await tf.finished
		flash.queue_free()
	_intro_warp.queue_free()
	var name_l := Art.shadow_label(tr(str(header.get("planet_name", planet_type))).to_upper(), Pal.TEXT, 2)
	overlay.add_child(name_l)
	name_l.position = Vector2(88 - Art.text_width(name_l.text, 2) / 2.0, 14)
	name_l.modulate.a = 0.0
	var sub := Art.shadow_label(tr("DEFENSE LEVEL %02d") % level_index, Pal.SYNC)
	overlay.add_child(sub)
	sub.position = Vector2(88 - Art.text_width(sub.text) / 2.0, 36)
	sub.modulate.a = 0.0
	var t3 := create_tween().set_parallel(true)
	t3.tween_property(name_l, "modulate:a", 1.0, INTRO_NAME_FADE_IN_SEC).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t3.tween_property(sub, "modulate:a", 1.0, INTRO_NAME_FADE_IN_SEC).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await t3.finished
	await get_tree().create_timer(INTRO_NAME_HOLD_SEC).timeout
	var t4 := create_tween().set_parallel(true)
	t4.tween_property(name_l, "modulate:a", 0.0, INTRO_NAME_FADE_OUT_SEC).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t4.tween_property(sub, "modulate:a", 0.0, INTRO_NAME_FADE_OUT_SEC).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await t4.finished
	name_l.queue_free()
	sub.queue_free()
	# 4. Pull back out to defense distance.
	var t5 := create_tween()
	t5.tween_property(core, "planet_scale", 1.0, INTRO_PLANET_ZOOM_OUT_SEC).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await t5.finished
	# The galaxy fades in around the planet as the Protektor forms.
	create_tween().tween_property(space, "modulate:a", NEBULA_ALPHA, INTRO_SPACE_FADE_SEC).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# 5. The Protektor forms: the shield grows in, then the cannon extends.
	var shield_up := AudioStreamPlayer.new()
	shield_up.stream = load("res://sfx/shield_up.wav")
	shield_up.bus = Sfx.SFX_BUS
	Sfx.itch_web_stream(shield_up)
	add_child(shield_up)
	shield_up.play()
	var t6 := create_tween()
	t6.tween_method(func(p: float) -> void:
		shield_k = clampf(p * 1.2, 0.0, 1.0)
		cannon_k = clampf((p - 0.3) / 0.7, 0.0, 1.0), 0.0, 1.0, INTRO_COMPONENT_BUILD_SEC).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await t6.finished
	shield_up.stop()
	shield_up.queue_free()
	shield_k = 1.0
	cannon_k = 1.0
	fx.ring(core.position, 4, 30, 0.5, Pal.SYNC, 1.0, 1.0)
	# 6. The HUD columns fade in, then the level begins.
	_comms("SYSTEM", "Planetary defense active. Orientation control enabled.", 40.0, 1.6)
	var t7 := create_tween().set_parallel(true)
	t7.tween_property(left_panel, "modulate:a", 1.0, INTRO_HUD_FADE_SEC)
	t7.tween_property(right_panel, "modulate:a", 1.0, INTRO_HUD_FADE_SEC)
	t7.tween_property(frame_box, "modulate:a", 1.0, INTRO_HUD_FADE_SEC)
	await t7.finished
	_intro_black.queue_free()
	_intro_running = false
	Engine.time_scale = 1.0


func _sim_banner() -> void:
	# the pod boots: the grid draws in top to bottom behind a scan line
	var cover := ColorRect.new()
	cover.color = Pal.INK
	cover.size = ARENA.size
	overlay.add_child(cover)
	var scan := ColorRect.new()
	scan.color = ArtMission.SIM_RIM
	scan.size = Vector2(ARENA.size.x, 1)
	overlay.add_child(scan)
	Sfx.play("beep", 1.4, -12.0)
	var bt := create_tween().set_parallel(true)
	bt.tween_property(cover, "position:y", ARENA.size.y, 0.55)
	bt.tween_property(cover, "size:y", 0.0, 0.55)
	bt.tween_property(scan, "position:y", ARENA.size.y, 0.55)
	await bt.finished
	cover.queue_free()
	scan.queue_free()
	_add_sim_tag()
	var t := Art.shadow_label("SIMULATION", Pal.SYNC, 2)
	t.position = Vector2(88 - Art.text_width(t.text, 2) / 2.0, 60)
	overlay.add_child(t)
	var sub_l := Art.shadow_label(str(header.get("planet_name", "")), Pal.TEXT)
	sub_l.position = Vector2(88 - Art.text_width(sub_l.text) / 2.0, 84)
	overlay.add_child(sub_l)
	Sfx.play("beep", 0.8, -6.0)
	await get_tree().create_timer(1.4).timeout
	var tw := create_tween().set_parallel(true)
	tw.tween_property(t, "modulate:a", 0.0, 0.4)
	tw.tween_property(sub_l, "modulate:a", 0.0, 0.4)
	await tw.finished
	t.queue_free()
	sub_l.queue_free()


func _add_sim_tag() -> void:
	## A blinking SIM tag in the arena's top-right corner for the whole drill.
	var tag := Art.label("SIM", ArtMission.SIM_LINE)
	tag.position = Vector2(ARENA.size.x - Art.text_width("SIM") - 4, 1)
	overlay.add_child(tag)
	var tw := tag.create_tween().set_loops()
	tw.tween_property(tag, "modulate:a", 0.35, 0.8)
	tw.tween_property(tag, "modulate:a", 1.0, 0.8)


func _arena_flash(c: Color, t: float, a: float = 0.9) -> void:
	var r := ColorRect.new()
	r.size = ARENA.size
	r.color = Color(c, a * Access.flash_k())
	overlay.add_child(r)
	var tw := create_tween()
	tw.tween_property(r, "color:a", 0.0, t)
	tw.tween_callback(r.queue_free)
	await tw.finished


# ------------------------------------------------------------------ loop ---

func _process(delta: float) -> void:
	_planet_frame += delta * 5.0
	_update_codec(delta)
	_update_shake(delta)
	_update_hud(delta)
	if paused or _cutin:
		return
	if not _xf.is_empty():
		_transform_tick(delta)
		return
	if running and alive and not finished and Input.is_action_just_pressed("cancel"):
		_pause_menu()
		return
	if alive and not finished:
		_handle_aim()
	if freeze > 0.0:
		freeze -= delta
		return
	_recoil = maxf(0.0, _recoil - delta * 40.0)
	_shield_pulse = maxf(0.0, _shield_pulse - delta * 4.0)
	if speed_scale < 1.0 and Time.get_ticks_msec() / 1000.0 >= _hitstun_until and alive:
		speed_scale = 1.0
	if not running:
		return
	_handle_fire(delta)
	_facing_log.push_back([level_t, facing.angle()])
	if _facing_log.size() > 400:
		_facing_log.pop_front()
	if _hold <= 0:
		level_t += delta
	while _hold <= 0 and t_index < timeline.size() and float(timeline[t_index].get("time", 0.0)) <= level_t:
		var e: Dictionary = timeline[t_index]
		if str(e.get("type", "")) == "wait_until_clear" and not threats.is_empty():
			# hold the clock here until every threat (and boss) is gone
			level_t = float(e.get("time", 0.0))
			break
		t_index += 1
		_run_event(e)
	if lessons:
		lessons.tick(delta)
	for th in threats.duplicate():
		if is_instance_valid(th):
			th.tick(delta)
	_update_shots(delta)
	_update_bolts(delta)
	_update_beam(delta)
	_update_missiles(delta)
	_chatter(delta)
	_pilot_tick()
	if hp <= 1.0 and alive:
		_heart_t -= delta
		if _heart_t <= 0.0:
			_heart_t = 0.9
			Sfx.play("heartbeat", 1.0, -6.0)


func _input(event: InputEvent) -> void:
	if DevPanel.is_toggle(event) and DevPanel.enabled():
		get_viewport().set_input_as_handled()
		if running and alive and not finished and not paused and not _cutin:
			_dev_panel()
		return
	if event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length() > 0.5:
		_aim_mode = "mouse"
	elif event is InputEventKey or event is InputEventJoypadButton:
		if event.is_action("up") or event.is_action("down") or event.is_action("left") or event.is_action("right"):
			_aim_mode = "key"
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.35:
		_aim_mode = "stick"
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_aim_mode = "mouse"
		_press_fire()


func _handle_aim() -> void:
	# touch: the floating joystick sets the facing at any angle
	if Game.touch_aim != Vector2.ZERO:
		_aim_mode = "touch"
		facing = Game.touch_aim.normalized()
		return
	if _aim_mode == "touch":
		return
	var v := Vector2.ZERO
	match _aim_mode:
		"mouse":
			var mp := get_viewport().get_mouse_position()
			v = mp - (ARENA.position + core.position)
		_:
			v = Input.get_vector("left", "right", "up", "down")
	if v.length() > 0.3:
		facing = v.normalized()


func _handle_fire(delta: float) -> void:
	_fire_cd -= delta
	_fire_buffer -= delta
	if Input.is_action_just_pressed("accept"):
		_press_fire()
	elif _fire_buffer > 0.0 and _fire_cd <= 0.0:
		_fire_buffer = 0.0
		_try_fire()
	# only Auto Shot keeps firing while held; every other weapon is one shot per press
	if str(lo.weapon) != "auto":
		return
	var held := Input.is_action_pressed("accept") or (_aim_mode == "mouse" and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	if held and _fire_cd <= 0.0:
		_try_fire()


func _press_fire() -> void:
	## A press during the cooldown is remembered briefly, so taps never get eaten.
	if not _try_fire():
		_fire_buffer = 0.15


func _try_fire(_unused: bool = false) -> bool:
	## The cooldown (upgradeable) gates every shot; the weapon sets how many
	## can be in the air at once.
	if not running or not alive or finished or paused or _cutin:
		return false
	if _fire_cd > 0.0:
		return false
	if bolts.size() >= int(wstat.max) or not beam.is_empty():
		return false
	_fire_cd = fire_cd_base
	var dirv := facing
	if _aim_mode != "mouse":
		dirv = _assist(facing)
	var tip := CENTER + facing * (PLAYER_CORE + CANNON_LEN)
	if str(lo.weapon) == "beam":
		beam = {"t": 0.0, "dir": dirv, "hit": {}, "hits": 0}
		_update_beam(0.0)
	else:
		bolts.append({"lp": tip, "dir": dirv, "trail": [], "w": str(lo.weapon)})
	_recoil = 3.0
	fx.burst(core.position + facing * 15.0, 5, [Pal.LEMON, Pal.WHITE, Pal.SYNC], Vector2(20, 60), Vector2(0.06, 0.16), {"dir": facing.angle(), "spread": 0.5})
	match str(lo.weapon):
		"beam":
			Sfx.play("lance", 1.0, -6.0)
			shake(1.5, 0.1)
		"wave":
			Sfx.play("shoot", 0.85, -8.0)
		_:
			Sfx.play("shoot", randf_range(0.95, 1.08), -9.0)
	return true


func _assist(f: Vector2) -> Vector2:
	## Keyboard aim snaps to 8 directions; nudge the shot toward the threat the
	## pilot is plainly facing (the shield still uses the real facing).
	var best := f
	var best_a := ASSIST_CONE
	for th in threats:
		if not th.can_be_hit() or th.is_asteroid:
			continue
		# a ship flying past is led, so the shot meets it (the beam is instant)
		var to: Vector2 = (th.lp if str(lo.weapon) == "beam" else th.lead_point(CENTER, float(wstat.speed))) - CENTER
		var a := absf(f.angle_to(to))
		if a < best_a and to.length() < 330.0:
			best_a = a
			best = to.normalized()
	return best


# ---------------------------------------------------------------- events ---

func _run_event(e: Dictionary) -> void:
	match str(e.get("type", "")):
		"spawn_enemy":
			_spawn(e)
		"fx_background_color":
			_bg_color(e)
		"fx_async_message":
			_comms("SYSTEM", str(e.get("text", "")), float(e.get("type_speed_cps", 24.0)), float(e.get("hold_sec", 2.0)))
		"pilot_comms":
			if not arcade:
				pilot_call(str(e.get("pilot", "")), str(e.get("text", "")), str(e.get("mood", "")), float(e.get("type_speed_cps", 30.0)), float(e.get("hold_sec", 2.2)))
		"scene_handoff":
			_begin_victory()
		"spawn_boss", "spawn_miniboss":
			_boss_entrance(e)
		"music":
			_music_event(e)
		"fx_flash":
			_arena_flash(_named_color(str(e.get("color", "white"))), float(e.get("duration_sec", 0.3)), float(e.get("alpha", 0.9)))
		"fx_shake":
			shake(float(e.get("amount", 3.0)), float(e.get("duration_sec", 0.5)))
		"fx_lane":
			_lane_fx(float(e.get("degrees", 0)), float(e.get("duration_sec", 0.6)), _named_color(str(e.get("color", "orange"))))


func _lane_fx(deg: float, dur: float, c: Color) -> void:
	## A lane "ignites": a pulsing streak from the arena edge to just short of
	## the planet, warning that something fast is coming down it.
	var a := deg_to_rad(deg - 90.0)
	var dirv := Vector2.from_angle(a)
	var from := (_edge_point(dirv, 0.0) * K).round()
	var to := ((CENTER + dirv * (PLAYER_RADIUS + 26.0)) * K).round()
	var ln := Line2D.new()
	ln.points = PackedVector2Array([from, to])
	ln.width = 3.0
	ln.default_color = Color(c, 0.0)
	ln.begin_cap_mode = Line2D.LINE_CAP_ROUND
	overlay.add_child(ln)
	var core_ln := Line2D.new()
	core_ln.points = ln.points
	core_ln.width = 1.0
	core_ln.default_color = Color(Pal.LEMON, 0.0)
	overlay.add_child(core_ln)
	Sfx.play("thrust", 1.4, -16.0)
	var tw := create_tween()
	var steps := maxi(1, int(dur / 0.2))
	for i in steps:
		tw.tween_property(ln, "default_color:a", 0.75, 0.1)
		tw.parallel().tween_property(core_ln, "default_color:a", 0.9, 0.1)
		tw.tween_property(ln, "default_color:a", 0.3, 0.1)
		tw.parallel().tween_property(core_ln, "default_color:a", 0.3, 0.1)
	tw.tween_property(ln, "default_color:a", 0.0, 0.25)
	tw.parallel().tween_property(core_ln, "default_color:a", 0.0, 0.25)
	tw.tween_callback(ln.queue_free)
	tw.tween_callback(core_ln.queue_free)
	fx.particle(to, Vector2.ZERO, dur, Color(c, 0.6), {"size": 4.0, "size_end": 1.0})


func _named_color(n: String) -> Color:
	return {"white": Pal.WHITE, "red": Pal.BLOOD, "danger_red": Pal.BLOOD, "orange": Pal.EMBER, "alert_orange": Pal.EMBER,
		"cyan": Pal.SYNC, "sync": Pal.SYNC, "black": Pal.INK}.get(n.to_lower(), Pal.WHITE)


func _music_event(e: Dictionary) -> void:
	## {action: play (track, fade_sec, volume_db) | fade_out (fade_sec) |
	##  duck (volume_db, fade_sec) | restore (fade_sec)}
	var fade := float(e.get("fade_sec", 1.0))
	match str(e.get("action", "play")):
		"play":
			Sfx.music(str(e.get("track", "")).get_file().get_basename(), fade, float(e.get("volume_db", Sfx.MUSIC_DB)))
		"fade_out":
			Sfx.stop_music(fade)
		"duck":
			Sfx.music_volume(float(e.get("volume_db", -20.0)), fade)
		"restore":
			Sfx.music_volume(Sfx.MUSIC_DB, fade)


# ----------------------------------------------------------------- bosses --

func spawn_boss(e: Dictionary) -> Boss:
	## {type: spawn_boss | spawn_miniboss, boss_id, degrees (compass, 0 = top)}
	var b := Boss.new()
	b.m = self
	b.setup_boss(str(e.get("boss_id", "")), float(e.get("degrees", 0)))
	threat_root.add_child(b)
	threats.append(b)
	bosses.append(b)
	_show_boss_bar(b)
	boss_spawned.emit(b)
	return b


func _show_boss_bar(b: Boss) -> void:
	if boss_bar == null:
		boss_bar = Control.new()
		boss_bar.position = Vector2(14, 3)
		overlay.add_child(boss_bar)
		_boss_name = Art.shadow_label("", Pal.BLOOD.lerp(Pal.WHITE, 0.35))
		boss_bar.add_child(_boss_name)
		var bb := ColorRect.new()
		bb.color = Pal.INK
		bb.position = Vector2(0, 11)
		bb.size = Vector2(148, 5)
		boss_bar.add_child(bb)
		_boss_fill = ColorRect.new()
		_boss_fill.color = Pal.BLOOD
		_boss_fill.position = Vector2(1, 12)
		_boss_fill.size = Vector2(146, 3)
		boss_bar.add_child(_boss_fill)
	_boss_name.text = b.title
	boss_bar.visible = true


func _update_boss_bar() -> void:
	if boss_bar == null or not boss_bar.visible:
		return
	var live := bosses.filter(func(x): return is_instance_valid(x) and not x.dying)
	if live.is_empty():
		boss_bar.visible = false
		return
	var b: Boss = live[0]
	_boss_name.text = b.title
	var want := 146.0 * clampf(b.hp / maxf(1.0, b.max_hp), 0.0, 1.0)
	_boss_fill.size.x = move_toward(_boss_fill.size.x, want, 146.0 * get_process_delta_time() * 1.5)
	_boss_fill.color = Pal.BLOOD if b.can_take_damage() else Pal.STEEL


func on_boss_deflect(b: Boss) -> void:
	## A hit on a boss that is shut: it sparks off (and a boss with
	## punish_shut fires back).
	fx.ring(b.position, b.d * 0.4, b.d * 0.55, 0.18, Pal.STEEL.lerp(Pal.WHITE, 0.4), 1.0, 1.0)
	Sfx.play("block", 1.8, -12.0)
	b.punish()


func on_boss_died(b: Boss) -> void:
	seeders = seeders.filter(func(e): return e.b != b)
	# drones it launched from its bays go down with it
	for th in threats.duplicate():
		if is_instance_valid(th) and th.has_meta("bay_of") and th.get_meta("bay_of") == b.get_instance_id() and not th.dying:
			fx.ring(th.position, 2, th.d + 4, 0.35, Pal.STEEL.lerp(Pal.WHITE, 0.3), 1.0, 1.0)
			threats.erase(th)
			th.queue_free()
	bosses_beaten.append(b.boss_id)
	bosses.erase(b)
	boss_defeated.emit(b.boss_id, b.is_mini)
	if not training:
		Achievements.boss_defeated(b.boss_id, b.is_mini)
	_boss_death(b)


# ------------------------------------------------------------ boss staging --
## A boss gets a staged entrance: the arena empties, the music dies, a beat
## of silence, then a WARNING build-up (red pulses, alarms, rising shake, the
## HUD glitching), the boss glides in, a white flash and hit-stop, the boss
## theme and its name card. Its death is a chain of explosions and a
## white-out. Mini-bosses get a short version over ducked level music.
## Flashes stay at two a second or slower. {intro: false} on the event skips it.

func _boss_entrance(e: Dictionary) -> void:
	var id := str(e.get("boss_id", ""))
	var mini := str(e.get("type", "")) == "spawn_miniboss" or bool(Boss.defs().get(id, {}).get("mini", false))
	if not bool(e.get("intro", true)):
		spawn_boss(e)
		return
	_hold += 1
	if mini:
		await _mini_intro(e)
	else:
		await _boss_intro(e)
	_hold = maxi(0, _hold - 1)


func _staged_wait(t: float) -> bool:
	## Waits t seconds of unpaused mission time; false if the mission ended.
	var left := t
	while left > 0.0:
		await get_tree().process_frame
		if not is_inside_tree() or not alive or finished:
			return false
		if not paused:
			left -= get_process_delta_time()
	return true


func _dissolve_threats() -> void:
	## Whatever is left in the arena fades out without scoring.
	for th in threats.duplicate():
		if is_instance_valid(th) and not (th is Boss):
			fx.ring(th.position, 2, th.d + 4, 0.35, Pal.STEEL.lerp(Pal.WHITE, 0.3), 1.0, 1.0)
			threats.erase(th)
			th.queue_free()
	shots.clear()


func _boss_intro(e: Dictionary) -> void:
	var def: Dictionary = Boss.defs().get(str(e.get("boss_id", "")), {})
	_dissolve_threats()
	Sfx.stop_music(1.4)
	if not await _staged_wait(1.8):
		return
	# the build-up
	var warn := Art.shadow_label("WARNING", Pal.BLOOD.lerp(Pal.WHITE, 0.2), 2)
	warn.position = Vector2(88 - Art.text_width("WARNING", 2) / 2.0, 58)
	overlay.add_child(warn)
	var sub := Art.label(str(def.get("warning", "MASSIVE SIGNAL CONVERGING")), Pal.BLOOD.lerp(Pal.WHITE, 0.45))  # l10n
	sub.position = Vector2(88 - Art.text_width(sub.text) / 2.0, 84)
	overlay.add_child(sub)
	_set_mood("shock", 6.0)
	var lp0 := left_panel.position
	var rp0 := right_panel.position
	for i in 6:
		var k := float(i) / 5.0
		warn.visible = true
		sub.visible = i % 2 == 0
		danger.color.a = (0.35 + 0.15 * k) * Access.flash_k()
		create_tween().tween_property(danger, "color:a", 0.0, 0.42)
		Sfx.play("alarm", 0.9 + k * 0.15, -8.0)
		shake(1.0 + k * 3.0, 0.45)
		# the HUD and the planet glitch harder each pulse (not with reduced
		# flashes)
		if Access.glitches():
			left_panel.position = lp0 + Vector2(randi_range(-1, 1), randi_range(-1, 1)) * (1 + int(k * 2))
			right_panel.position = rp0 + Vector2(randi_range(-1, 1), randi_range(-1, 1)) * (1 + int(k * 2))
			core.modulate.a = 0.55 if i % 2 == 0 else 1.0
		if i >= 3:
			Sfx.play("static", 1.0, -14.0)
		if not await _staged_wait(0.25):
			break
		warn.visible = false
		left_panel.position = lp0
		right_panel.position = rp0
		core.modulate.a = 1.0
		if not await _staged_wait(0.25):
			break
	warn.queue_free()
	sub.queue_free()
	left_panel.position = lp0
	right_panel.position = rp0
	core.modulate.a = 1.0
	if not alive or finished:
		return
	# the arrival
	Sfx.play("warp", 0.6, -4.0)
	var b := spawn_boss(e)
	while is_instance_valid(b) and b._enter_t > 0.0:
		if not await _staged_wait(0.02):
			return
	_arena_flash(Pal.WHITE, 0.7)
	freeze = maxf(freeze, 0.3)
	shake(6.0, 0.8)
	Sfx.play("explode", 0.55, -2.0)
	Sfx.play("heavy_door", 0.7, -6.0)
	fx.ring(b.position, 4, b.d + 30, 0.6, Pal.WHITE, 2.0, 1.0)
	Sfx.music(str(def.get("music", "boss_theme")), 0.4)
	_name_card(b.title, str(def.get("subtitle", tr("PLANETARY THREAT"))), 2)
	await _staged_wait(1.2)


func _mini_intro(e: Dictionary) -> void:
	var def: Dictionary = Boss.defs().get(str(e.get("boss_id", "")), {})
	Sfx.music_volume(-20.0, 0.6)
	_arena_flash(Pal.BLOOD, 0.4)
	Sfx.play("alarm", 1.2, -10.0)
	shake(2.0, 0.4)
	var warn := Art.shadow_label("! WARNING !", Pal.BLOOD.lerp(Pal.WHITE, 0.2))
	warn.position = Vector2(88 - Art.text_width(warn.text) / 2.0, 70)
	overlay.add_child(warn)
	var tw := warn.create_tween()
	for i in 2:
		tw.tween_property(warn, "modulate:a", 0.25, 0.25)
		tw.tween_property(warn, "modulate:a", 1.0, 0.25)
	tw.tween_property(warn, "modulate:a", 0.0, 0.2)
	tw.tween_callback(warn.queue_free)
	var b := spawn_boss(e)
	while is_instance_valid(b) and b._enter_t > 0.0:
		if not await _staged_wait(0.02):
			return
	fx.ring(b.position, 3, b.d + 16, 0.4, Pal.WHITE, 1.0, 1.0)
	freeze = maxf(freeze, 0.12)
	Sfx.play("heavy_door", 1.0, -8.0)
	Sfx.music_volume(Sfx.MUSIC_DB - 4.0, 0.8)
	_name_card(b.title, str(def.get("subtitle", tr("ELITE THREAT"))), 1)


func _name_card(title: String, subtitle: String, size_k: int) -> void:
	var box := Control.new()
	overlay.add_child(box)
	var t := Art.shadow_label(title, Pal.WHITE, size_k)
	# up in the arena, clear of the planet in the middle
	t.position = Vector2(88 - Art.text_width(title, size_k) / 2.0, 30)
	box.add_child(t)
	var st := Art.label(subtitle, Pal.BLOOD.lerp(Pal.WHITE, 0.4))
	st.position = Vector2(88 - Art.text_width(subtitle) / 2.0, 30 + 11 * size_k + 2)
	box.add_child(st)
	box.pivot_offset = Vector2(88, 40)
	box.scale = Vector2(1.5, 1.5)
	box.modulate.a = 0.0
	var tw := box.create_tween()
	tw.tween_property(box, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(box, "modulate:a", 1.0, 0.12)
	tw.tween_interval(1.8 if size_k > 1 else 1.2)
	tw.tween_property(box, "modulate:a", 0.0, 0.5)
	tw.tween_callback(box.queue_free)


func _boss_death(b: Boss) -> void:
	## Hit-stop, a chain of blasts across the body, a white-out, then the
	## pieces. The boss leaves the arena (and the level may end) after it.
	var p := b.position
	_hold += 1
	freeze = maxf(freeze, 0.35 if not b.is_mini else 0.18)
	# a warship gets the cinematic: no power-down whine, the music cut
	# fast, a flash and a jolt, the camera in close, and its end in slow motion
	var cine := b.ship and not b.is_mini
	if not cine:
		Sfx.play("shutdown", 0.8, -4.0)
	if not b.is_mini:
		Sfx.stop_music(0.25 if cine else 0.4)
	if cine:
		_arena_flash(Pal.WHITE, 0.5)
		shake(8.0, 0.6)
		_death_zoom(p, DEATH_ZOOM, 0.35)
		Engine.time_scale = DEATH_SLOWMO
	var n := 6 if not b.is_mini else 3
	if b.ship:
		n = 8
	var fwd := Vector2.from_angle(b.heading)
	for i in n:
		var o := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * b.d * 0.45
		if b.ship:
			# the blasts walk up the hull from the engines to the bow
			o = fwd * b.d * lerpf(-0.42, 0.4, i / float(n - 1)) + fwd.orthogonal() * b.d * randf_range(-0.12, 0.12)
		fx.burst(p + o, 14, [Pal.WHITE, Pal.LEMON, Pal.EMBER, b.color], Vector2(20, 90), Vector2(0.2, 0.5))
		fx.ring(p + o, 2, 12 + i * 2, 0.3, Pal.EMBER, 1.0, 1.0)
		Sfx.play("explode", randf_range(0.8, 1.2), -6.0)
		shake(2.0 + i * 0.6, 0.25)
		b._flash_t = 0.1
		await get_tree().create_timer(0.13 if b.ship else 0.16).timeout
		if not is_inside_tree():
			return
	if b.ship:
		await _ship_break(b, p)
		if not is_inside_tree():
			return
	if cine:
		# back to full speed and out to the whole arena for the last blast
		Engine.time_scale = Game.dev_speed if DevPanel.enabled() else 1.0
		_death_zoom(p, 1.0, 0.3)
	if not b.is_mini:
		_arena_flash(Pal.WHITE, 1.0)
	if not b.ship:
		_shatter(b.pixel_image(), p, b.color.lerp(Pal.EMBER, 0.4))
	for k in 3:
		fx.ring(p, 4 + k * 6, b.d + 20 + k * 14, 0.4 + k * 0.15, [Pal.WHITE, b.color, Pal.EMBER][k], 2.0, 1.0)
	fx.burst(p, 40, [Pal.WHITE, Pal.LEMON, Pal.EMBER, b.color], Vector2(30, 140), Vector2(0.3, 0.9))
	Sfx.play("explode", 0.6, -1.0)
	shake(6.0 if not b.is_mini else 3.0, 0.7)
	_on_defeated(b.score_value(), false, p)
	if b.is_mini:
		Sfx.music_volume(Sfx.MUSIC_DB, 1.0)
	b.visible = false
	if not b.is_mini:
		await get_tree().create_timer(0.9).timeout
	_hold = maxi(0, _hold - 1)
	remove_threat(b, true)

const DEATH_ZOOM := 1.8
const DEATH_SLOWMO := 0.45


func _death_zoom(p: Vector2, z: float, t: float) -> void:
	## Eases the arena's camera (view) to zoom z on p over t real seconds.
	## p is centred on screen as far as the arena's edges allow.
	var z0 := view.scale.x
	var pos0 := view.position
	if Access.shake_k() <= 0.0:
		z = minf(z, 1.0)   # calm mode: no camera moves
	var to := (ARENA.size / 2.0 - p * z).clamp(ARENA.size * (1.0 - z), Vector2.ZERO)
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_method(func(k: float) -> void:
		var zz := lerpf(z0, z, k)
		view.scale = Vector2(zz, zz)
		view.position = pos0.lerp(to, k).round(), 0.0, 1.0, t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _ship_break(b: Boss, p: Vector2) -> void:
	## A warship's last moments: its wings tear away in a spray of solar
	## panel, then the hull cracks in two across the core, and each half
	## drifts apart, burning, and goes up on its own.
	var fwd := Vector2.from_angle(b.heading)
	var side := fwd.orthogonal()
	# the wings tear off
	for sgn in [-1.0, 1.0]:
		var wp: Vector2 = p + side * b.d * 0.3 * sgn - fwd * b.d * 0.1
		fx.burst(wp, 18, [Pal.TEAL, Pal.PINE, Pal.WHITE, Pal.GLOW], Vector2(30, 110), Vector2(0.3, 0.8), {"dir": (side * sgn).angle(), "spread": 0.9})
		Sfx.play("explode", 1.3, -6.0)
		shake(4.0, 0.3)
		b._flash_t = 0.12
		await get_tree().create_timer(0.22).timeout
		if not is_inside_tree():
			return
	b.pose.wings = 0.0
	b._refresh_sprite()
	# the hull cracks in two across the core
	var img := b.pixel_image()
	if img == null:
		return
	var w := img.get_width()
	var h := img.get_height()
	var halves := [Image.create_empty(w, h, false, Image.FORMAT_RGBA8), Image.create_empty(w, h, false, Image.FORMAT_RGBA8)]
	var c := Vector2(w / 2.0, h / 2.0)
	for y in h:
		for x in w:
			var col := img.get_pixel(x, y)
			if col.a < 0.5:
				continue
			var along := (Vector2(x + 0.5, y + 0.5) - c).dot(fwd) + sin(((Vector2(x, y) - c).dot(side)) * 0.9) * 1.5
			halves[0 if along < 0.0 else 1].set_pixel(x, y, col)
	b.visible = false
	Sfx.play("heavy_door", 0.5, -2.0)
	Sfx.play("explode", 0.7, -3.0)
	freeze = maxf(freeze, 0.2)
	shake(7.0, 0.5)
	_arena_flash(Pal.WHITE, 0.35, 0.5)
	var parts := []
	for i in 2:
		var spr := Sprite2D.new()
		spr.texture = ImageTexture.create_from_image(halves[i])
		spr.position = p
		threat_root.add_child(spr)
		parts.append(spr)
		var dir := fwd * (-1.0 if i == 0 else 1.0)
		var tw := spr.create_tween()
		tw.set_parallel(true)
		tw.tween_property(spr, "position", p + dir * 16.0 + side * randf_range(-4.0, 4.0), 1.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(spr, "rotation", 0.45 * (1.0 if i == 0 else -1.0), 1.3).set_ease(Tween.EASE_OUT)
	# burning along the break while they drift apart
	for k in 10:
		for spr in parts:
			fx.burst(spr.position + side * randf_range(-6.0, 6.0), 3, [Pal.EMBER, Pal.LEMON, Pal.SLATE], Vector2(10, 40), Vector2(0.2, 0.5))
		if k % 3 == 0:
			Sfx.play("explode", randf_range(1.0, 1.3), -10.0)
		await get_tree().create_timer(0.12).timeout
		if not is_inside_tree():
			return
	# each half goes up on its own
	for spr in parts:
		_shatter(spr.texture.get_image(), spr.position, b.color.lerp(Pal.EMBER, 0.4))
		fx.ring(spr.position, 2, b.d * 0.6, 0.4, Pal.EMBER, 2.0, 1.0)
		Sfx.play("explode", 0.8, -3.0)
		shake(5.0, 0.35)
		spr.queue_free()
		await get_tree().create_timer(0.25).timeout
		if not is_inside_tree():
			return


func _bg_color(e: Dictionary) -> void:
	var name := str(e.get("color", "black")).to_lower()
	var target_a := 0.0
	if name == "danger_red":
		target_a = 0.3
		Sfx.play("tell", 0.8, -10.0)
		_warning()
	elif name == "alert_orange":
		target_a = 0.2
	var tw := create_tween()
	tw.tween_property(danger, "color:a", target_a, maxf(0.05, float(e.get("duration_sec", 0.2))))


func _warning() -> void:
	var w := Art.shadow_label("! WARNING !", Pal.BLOOD.lerp(Pal.WHITE, 0.2))
	overlay.add_child(w)
	w.position = Vector2(88 - Art.text_width(w.text) / 2.0, 8)
	var tw := w.create_tween()
	for i in 4:
		tw.tween_property(w, "modulate:a", 0.2, 0.12)
		tw.tween_property(w, "modulate:a", 1.0, 0.12)
	tw.tween_property(w, "modulate:a", 0.0, 0.2)
	tw.tween_callback(w.queue_free)


func _spawn(e: Dictionary) -> void:
	var th := Threat.new()
	th.m = self
	var kind := str(e.get("enemy_type", "")).strip_edges()
	# this planet's version of it (data/enemy_rosters.json)
	var cfg := enemy_config(kind, planet_type)
	if OS.is_debug_build() and not e.has("look"):
		var roster = enemy_rosters().get(planet_type, {})
		if typeof(roster) == TYPE_DICTIONARY and not roster.is_empty() and not roster.has(kind):
			# a planet that has its own enemies spawned a shared one
			push_warning("[roster] %s spawned base enemy '%s' (no roster entry)" % [planet_type, kind])
	for k in cfg:
		if k == "color":
			var c: Array = cfg[k]
			th.color = Color(c[0], c[1], c[2], c[3])
		elif k == "art":
			th.look = str(cfg[k])
		elif k == "name":
			th.enemy_name = str(cfg[k])
		elif k in th:
			th.set(k, cfg[k])
	for k in ["move_speed", "sine_lateral_strength", "sine_wave_speed", "size", "max_hp", "hold_dist", "hold_sec", "release_at", "lunge_mult", "tank_move_interval_sec", "fire_first", "fire_every"]:
		if e.has(k):
			th.set(k, float(e[k]))
	th.steady = bool(e.get("steady", false))
	if e.has("move_speed"):
		# level speeds are written against the base (build_levels.py RAMP);
		# a roster that tunes the speed scales them by the same ratio
		var base_speed := float(enemy_configs().get(kind, {}).get("move_speed", 0.0))
		var tuned := float(cfg.get("move_speed", base_speed))
		if base_speed > 0.0 and tuned != base_speed:
			th.move_speed *= tuned / base_speed
	for k in ["hold_style", "wake_on", "look"]:
		if e.has(k):
			th.set(k, str(e[k]))
	if e.has("deploy_sec"):
		th.deploy_sec = float(e.deploy_sec)
		th.deploy_vel = e.get("deploy_vel", Vector2.ZERO)
	if e.has("retaliate"):
		th.retaliate = bool(e.retaliate)
	if e.has("fire_on_turn"):
		th.fire_on_turn = bool(e.fire_on_turn)
	var side := str(e.get("spawn_side", "top")).strip_edges()
	th.spawn_side = side
	if side == "pass":
		# cross traffic: a line past the planet. degrees is the side it
		# passes on, pass_dist how far out, sense which way it flies
		# (1 clockwise round the planet), passes how often it crosses
		var out := Vector2.from_angle(deg_to_rad(float(e.get("degrees", 0)) - 90.0))
		th.pass_mid = CENTER + out * float(e.get("pass_dist", 170.0))
		th.pass_dir = Vector2(-out.y, out.x) * (1.0 if int(e.get("sense", 1)) >= 0 else -1.0)
		th.passes = int(e.get("passes", 1))
		th.steady = th.is_asteroid   # shots never stall a belt
		th.lp = _pass_start(th.pass_mid, th.pass_dir)
	else:
		th.lp = _spawn_pos(e, side, kind)
	if bool(e.get("equalize_arrival_time", false)):
		var margin := _margin(kind)
		var ex := Rect2(Vector2.ZERO, Vector2(L, L)).grow(margin)
		var ref := minf(minf(CENTER.x - ex.position.x, ex.end.x - CENTER.x), minf(CENTER.y - ex.position.y, ex.end.y - CENTER.y))
		var dist := th.lp.distance_to(CENTER)
		if ref > 0.0 and dist > 0.0:
			th.move_speed = th.move_speed * dist / ref
	(drift_root if th.is_cover() else threat_root).add_child(th)
	threats.append(th)
	if DevPanel.enabled():
		dev_spawn_log.append([snappedf(level_t, 0.01), th.lp.round(), kind])


func _margin(kind: String) -> float:
	if kind != "drone_fast":
		return SPAWN_MARGIN
	return -minf(FAST_INSET, maxf(8.0, L * 0.18))


func _spawn_pos(e: Dictionary, side: String, kind: String) -> Vector2:
	var margin := _margin(kind)
	var s := side.to_lower()
	if s == "at":
		# a given point (a boss's hangar bay)
		return Vector2(e.get("at", CENTER))
	if s == "echo":
		# where the player faced `delay` seconds ago, turned by `offset` degrees
		var want := level_t - float(e.get("delay", 0.8))
		var ang := facing.angle()
		for rec in _facing_log:
			if float(rec[0]) <= want:
				ang = float(rec[1])
		ang += deg_to_rad(float(e.get("offset", 0.0)))
		return _edge_point(Vector2.from_angle(ang), margin)
	if s == "degrees":
		var a := deg_to_rad(float(posmod(int(e.get("degrees", 0)), 360)) - 90.0)
		return _edge_point(Vector2(cos(a), sin(a)), margin)
	if s.begins_with("angle_"):
		var t := s.substr(6)
		if t.is_valid_float():
			var a := deg_to_rad(float(t))
			return _edge_point(Vector2(cos(a), sin(a)), margin)
		return CENTER
	var ranges := {
		"top": [-0.75, -0.25], "bottom": [0.25, 0.75], "left": [0.75, 1.25], "right": [-0.25, 0.25],
		"north": [-0.625, -0.375], "north_east": [-0.375, -0.125], "top_right": [-0.375, -0.125], "east": [-0.125, 0.125],
		"south_east": [0.125, 0.375], "bottom_right": [0.125, 0.375], "south": [0.375, 0.625], "south_west": [0.625, 0.875],
		"bottom_left": [0.625, 0.875], "west": [0.875, 1.125], "north_west": [1.125, 1.375], "top_left": [1.125, 1.375],
	}
	var r: Array = [-1.0, 1.0]
	if s == "random_left_right":
		r = [0.5, 1.0] if spawn_rng.randf() < 0.5 else [-1.0, -0.5]
	elif s == "random_top_bottom" or s == "random_top_down":
		r = [-0.5, 0.0] if spawn_rng.randf() < 0.5 else [0.0, 0.5]
	elif ranges.has(s):
		r = ranges[s]
	var ang := spawn_rng.randf_range(r[0] * PI, r[1] * PI)
	return _edge_point(Vector2(cos(ang), sin(ang)), margin)


func _pass_start(mid: Vector2, dirv: Vector2) -> Vector2:
	## Where a line through mid along dirv comes in, SPAWN_MARGIN outside.
	var ex := Rect2(Vector2.ZERO, Vector2(L, L)).grow(SPAWN_MARGIN)
	var t := INF
	for ax in 2:
		if absf(dirv[ax]) > 0.0001:
			var wall: float = ex.position[ax] if dirv[ax] > 0.0 else ex.end[ax]
			t = minf(t, (mid[ax] - wall) / dirv[ax])
	return mid - dirv * t


func covered(p: Vector2, r: float) -> Threat:
	## The drifting rock a shot of radius r at p has run into, or null.
	for th in threats:
		if th.is_cover() and th.lp.distance_to(p) <= th.hit_radius() + r:
			return th
	return null


func _edge_point(dirv: Vector2, margin: float) -> Vector2:
	var ex := Rect2(Vector2.ZERO, Vector2(L, L)).grow(margin)
	var best := INF
	for t in [(ex.position.x - CENTER.x) / dirv.x if absf(dirv.x) > 0.0001 else INF, (ex.end.x - CENTER.x) / dirv.x if absf(dirv.x) > 0.0001 else INF,
			(ex.position.y - CENTER.y) / dirv.y if absf(dirv.y) > 0.0001 else INF, (ex.end.y - CENTER.y) / dirv.y if absf(dirv.y) > 0.0001 else INF]:
		if t <= 0.0 or t >= best:
			continue
		var p: Vector2 = CENTER + dirv * float(t)
		if p.x < ex.position.x - 0.01 or p.x > ex.end.x + 0.01 or p.y < ex.position.y - 0.01 or p.y > ex.end.y + 0.01:
			continue
		best = t
	return CENTER if best == INF else CENTER + dirv * best


# ----------------------------------------------------------------- shots ---

## Terra Virex boss shot styles (the Aegis Relay's). Each has its own shape
## (so none relies on colour alone), trail, launch burst and block pop. All
## of them can be blocked by the shield, like every boss shot.
##   relay_pulse  a green-white arc of the colony array's signal, bowed forward
##   seed_mine    a slow pod that drifts in to MINE_HANG_D, hangs for its
##                hang time with a light blinking faster and faster, then
##                pops into a fan of shards (rock_shard)
##   rock_shard   a tumbling chunk of asteroid flung by the tractor array
##   drone_spark  a small fast streak (the Virex drones' volleys)
##   wave_pulse   a relay pulse that weaves side to side on a sine as it
##                comes, settling onto its line as it nears the planet
## Every styled shot leaves after-images (ghost) as it flies.
const SHOT_STYLES := ["relay_pulse", "seed_mine", "rock_shard", "drone_spark", "wave_pulse"]
const WAVE_AMP := 11.0
const WAVE_HZ := 1.6
const GHOST_EVERY := 0.03
const GHOST_N := 5
const MINE_HANG_D := 130.0
const MINE_HANG_SEC := 1.3
const MINE_SHARDS := 3
const MINE_SPREAD_DEG := 16.0


## Test logs for the fairness check (PK_TEST=bossfair): when shot_log is
## not null, each enemy shot's arrival at the planet [time, angle_deg, speed]
## is appended, timed on fight_clock (play time, paced, not counting freezes).
var shot_log = null
var fight_clock := 0.0

## Seed lines (bosses with seed_lines: true): instead of shots just
## appearing at the arena edge, the boss throws a glowing line that arches
## round the planet to the spot, stops there a beat (a pulsing node), then
## the shot spawns from it. Times are paced play time.
const SEED_SEC := 0.55
const SEED_HOLD := 0.3
const SEED_BULGE := 26.0
var seeders := []


func launch_seeder(b: Node, target: Vector2, sgn: float, spd: float, r: float, dmg: float, style: String) -> void:
	var from: Vector2 = b.lp
	var fa := (from - CENTER).angle()
	var ta := (target - CENTER).angle()
	var dA := wrapf(ta - fa, -PI, PI)
	if absf(absf(dA) - PI) < 0.08:
		dA = absf(dA) * sgn
	seeders.append({"b": b, "fa": fa, "dA": dA, "fr": from.distance_to(CENTER), "tr": target.distance_to(CENTER),
		"to": target, "t": 0.0, "spd": spd, "r": r, "dmg": dmg, "style": style})


func seeder_pos(sd: Dictionary, u: float) -> Vector2:
	var ang: float = float(sd.fa) + float(sd.dA) * u
	var rad: float = lerpf(float(sd.fr), float(sd.tr), u) + SEED_BULGE * sin(PI * u)
	var q: Vector2 = CENTER + Vector2.from_angle(ang) * rad
	return q.clamp(Vector2(4, 4), Vector2(L - 4, L - 4))


func _update_seeders(sd: float) -> void:
	for e in seeders.duplicate():
		e.t = float(e.t) + sd
		if float(e.t) < SEED_SEC + SEED_HOLD:
			continue
		seeders.erase(e)
		var b = e.b
		if not is_instance_valid(b) or b.dying or not alive or finished or not _xf.is_empty():
			continue
		var at: Vector2 = e.to
		fx.ring((at * K).round(), 1, 6, 0.2, Pal.WHITE, 1.0, 1.0)
		spawn_enemy_shot(at, (CENTER - at).normalized(), float(e.spd), float(e.dmg), float(e.r), "boss", str(e.style))
## Boss.fair planner: arrivals [time on fight_clock, angle_deg] committed
## by fair bosses' attacks.
var fair_ledger := []


func spawn_enemy_shot(p: Vector2, dirv: Vector2, speed: float, dmg: float, r: float, kind: String, style: String = "") -> void:
	if shot_log != null and style != "seed_mine":
		# where along its line it meets the planet, and when
		var along := (CENTER - p).dot(dirv)
		var miss := ((p + dirv * along) - CENTER).length()
		if along > 0.0 and miss <= PLAYER_RADIUS + r and speed > 0.0:
			var hit_at := maxf(0.0, along - PLAYER_RADIUS)
			shot_log.append([fight_clock + hit_at / maxf(1.0, speed * pace()), rad_to_deg((p - CENTER).angle()), speed, kind + ":" + style])
	var sh := {"lp": p, "dir": dirv, "speed": speed, "dmg": dmg, "r": r, "kind": kind, "trail": [], "style": style, "spin": randf() * TAU}
	if style == "seed_mine":
		sh.hang = MINE_HANG_SEC
	if style != "":
		sh.ghost = []
		sh.ghost_t = 0.0
	if style == "wave_pulse":
		sh.base = p
		sh.wt = 0.0
	shots.append(sh)
	var sp := (p * K).round()
	match style:
		"relay_pulse", "seed_mine", "wave_pulse":
			fx.burst(sp, 6, [Pal.GLOW, Pal.WHITE], Vector2(15, 40), Vector2(0.1, 0.25))
			Sfx.play("enemy_shoot", randf_range(1.2, 1.3), -10.0)
		"rock_shard":
			fx.burst(sp, 6, [Pal.STONE, Pal.WOOD], Vector2(15, 40), Vector2(0.1, 0.3))
			Sfx.play("thrust", randf_range(1.6, 1.8), -14.0)
		"drone_spark":
			fx.burst(sp, 4, [Pal.GLOW, Pal.WHITE], Vector2(20, 50), Vector2(0.08, 0.18))
			Sfx.play("enemy_shoot", randf_range(1.5, 1.6), -12.0)
		_:
			fx.burst(sp, 6, [Pal.LEMON if kind == "tank" else Pal.VOID, Pal.WHITE], Vector2(15, 40), Vector2(0.1, 0.25))
			Sfx.play("enemy_shoot", randf_range(0.9, 1.1), -10.0)


func _mine_tick(s: Dictionary, sd: float) -> bool:
	## A seed mine: drifts in, hangs, pops into shards. True once it has popped.
	if s.lp.distance_to(CENTER) > MINE_HANG_D:
		return false
	s.speed = 0.0
	s.hang = float(s.hang) - sd
	if float(s.hang) > 0.0:
		return false
	var base: float = (CENTER - s.lp).angle()
	for k in MINE_SHARDS:
		var off := deg_to_rad(MINE_SPREAD_DEG) * (k - (MINE_SHARDS - 1) / 2.0)
		var dirv := Vector2.from_angle(base + off)
		spawn_enemy_shot(s.lp, dirv, 115.0, float(s.dmg), 6.0, s.kind, "wave_pulse")
	fx.ring((s.lp * K).round(), 1.0, 9.0, 0.3, Pal.GLOW, 1.0, 1.0)
	Sfx.play("pop", 0.8, -6.0)
	return true


func _update_shots(delta: float) -> void:
	var sd := delta * pace()
	fight_clock += sd
	_update_seeders(sd)
	var area := Rect2(Vector2.ZERO, Vector2(L, L))
	for s in shots.duplicate():
		s.trail.push_front(s.lp)
		if s.trail.size() > 4:
			s.trail.pop_back()
		if s.has("base"):
			# weaving: a sine across its line, fading out over the last
			# 70 px so it lands where it was aimed
			s.base += s.dir * s.speed * sd
			s.wt = float(s.wt) + sd
			var env := clampf((Vector2(s.base).distance_to(CENTER) - PLAYER_RADIUS) / 70.0, 0.0, 1.0)
			s.lp = Vector2(s.base) + Vector2(-s.dir.y, s.dir.x) * WAVE_AMP * env * sin(float(s.wt) * WAVE_HZ * TAU)
		else:
			s.lp += s.dir * s.speed * sd
		if s.has("ghost"):
			s.ghost_t = float(s.ghost_t) + sd
			if float(s.ghost_t) >= GHOST_EVERY:
				s.ghost_t = 0.0
				s.ghost.push_front(s.lp)
				if s.ghost.size() > GHOST_N:
					s.ghost.pop_back()
		s.spin = float(s.get("spin", 0.0)) + sd * 6.0
		if str(s.get("style", "")) == "seed_mine" and _mine_tick(s, sd):
			shots.erase(s)
			continue
		var r: float = s.r
		if covered(s.lp, r * 0.5) != null:
			# a drifting rock takes it: cover works both ways
			shots.erase(s)
			fx.burst((s.lp * K).round(), 6, [Pal.STONE, Pal.SLATE, Pal.WHITE], Vector2(15, 50), Vector2(0.1, 0.3))
			Sfx.play("block", 1.4, -18.0)
			continue
		if not area.grow(r).has_point(s.lp):
			shots.erase(s)
			continue
		var dist: float = s.lp.distance_to(CENTER)
		if dist > maxf(PLAYER_RADIUS, shot_block_r) + r or not alive:
			continue
		if dist <= shot_block_r + r and (s.lp - CENTER).dot(-facing) >= -r:
			shots.erase(s)
			_block_fx((s.lp * K).round(), true)
			if str(s.get("style", "")) != "":
				fx.burst((s.lp * K).round(), 6, [Pal.GLOW if s.style != "rock_shard" else Pal.STONE, Pal.WHITE], Vector2(20, 60), Vector2(0.12, 0.3))
			if s.kind == "boss":
				for b in bosses:
					if is_instance_valid(b):
						b.on_shot_blocked()
			continue
		if dist <= PLAYER_RADIUS + r:
			shots.erase(s)
			damage_player(s.dmg, null)


func _update_bolts(delta: float) -> void:
	var sd := delta * speed_scale
	var r: float = wstat.r
	var area := Rect2(Vector2.ZERO, Vector2(L, L)).grow(r)
	for b in bolts.duplicate():
		b.trail.push_front(b.lp)
		if b.trail.size() > 3:
			b.trail.pop_back()
		b.lp += b.dir * float(wstat.speed) * sd
		if not area.has_point(b.lp):
			bolts.erase(b)
			Achievements.shot_missed()
			continue
		for th in threats:
			if not th.can_be_hit():
				continue
			if th.hit_point(b.lp).distance_to(b.lp) <= th.hit_radius() + r:
				bolts.erase(b)
				_bolt_hit(th, b)
				break


func _update_beam(delta: float) -> void:
	## Follows the aim every frame and hits whatever crosses its line, once each.
	if beam.is_empty():
		return
	beam.t += delta * speed_scale
	if beam.t >= BEAM_LIFE or not alive or finished:
		if int(beam.hits) == 0:
			Achievements.shot_missed()
		beam = {}
		return
	beam.dir = facing if _aim_mode == "mouse" else _assist(facing)
	var origin := CENTER + facing * (PLAYER_CORE + CANNON_LEN)
	var area := Rect2(Vector2.ZERO, Vector2(L, L))
	for th in threats.duplicate():
		if not is_instance_valid(th) or not th.can_be_hit() or beam.hit.has(th.get_instance_id()):
			continue
		if not area.has_point(th.lp):
			continue
		var along: float = (th.lp - origin).dot(beam.dir)
		var near: Vector2 = origin + beam.dir * maxf(0.0, along)
		var body: Vector2 = th.hit_point(near)
		along = (body - origin).dot(beam.dir)
		if along < -th.hit_radius():
			continue
		near = origin + beam.dir * maxf(0.0, along)
		if near.distance_to(body) <= th.hit_radius() + float(wstat.r):
			beam.hit[th.get_instance_id()] = true
			beam.hits = int(beam.hits) + 1
			_bolt_hit(th, {"lp": near, "dir": beam.dir})


func _update_missiles(delta: float) -> void:
	## Auto Missile: launches a volley on a timer, one missile per level. Each
	## homes on its own target when there are enough to go around, rocks
	## included (which it can't break).
	var n := int(lo.get("missile", 0))
	if n <= 0:
		return
	var sd := delta * speed_scale
	_missile_t -= sd
	if _missile_t <= 0.0 and not threats.is_empty():
		_missile_t = MISSILE_INTERVAL
		var side := 0.5 if randf() < 0.5 else -0.5
		for k in n:
			# fan out from alternating flanks of the cannon
			var s := side if k % 2 == 0 else -side
			var a := facing.angle() + PI * s + (k / 2) * 0.5 * signf(s)
			missiles.append({"lp": CENTER + Vector2.from_angle(a) * 20.0, "dir": Vector2.from_angle(a), "t": 0.0, "trail": [], "target": null})
		Sfx.play("portal", 1.6, -12.0)
	for ms in missiles.duplicate():
		ms.t += sd
		var target = ms.target
		if target == null or not is_instance_valid(target) or not target.can_be_hit():
			target = _missile_target(ms)
			ms.target = target
		if target != null:
			var want: Vector2 = (target.lp - ms.lp).normalized()
			var ang: float = ms.dir.angle_to(want)
			ms.dir = ms.dir.rotated(clampf(ang, -MISSILE_TURN * sd, MISSILE_TURN * sd))
		ms.lp += ms.dir * MISSILE_SPEED * sd
		ms.trail.push_front(ms.lp)
		if ms.trail.size() > 6:
			ms.trail.pop_back()
		if int(ms.t * 30.0) % 2 == 0:
			fx.particle((ms.lp * K).round(), Vector2.ZERO, 0.35, Pal.STONE.lerp(Pal.WHITE, 0.3), {"size": 2.0, "size_end": 0.5})
		var hit = null
		for th in threats:
			if th.can_be_hit() and th.hit_point(ms.lp).distance_to(ms.lp) <= th.hit_radius() + 4.0:
				hit = th
				break
		if hit != null or ms.t > MISSILE_LIFE or not Rect2(Vector2.ZERO, Vector2(L, L)).grow(40).has_point(ms.lp):
			missiles.erase(ms)
			var p: Vector2 = (ms.lp * K).round()
			fx.burst(p, 10, [Pal.EMBER, Pal.LEMON, Pal.WHITE], Vector2(20, 70), Vector2(0.15, 0.35))
			fx.ring(p, 1, 8, 0.25, Pal.EMBER, 1.0, 1.0)
			Sfx.play("enemy_hit", 0.8, -10.0)
			if hit != null and not (hit.is_asteroid and hit.max_hp > 5.0):
				hit.apply_damage(1.0)


func _missile_target(ms: Dictionary):
	## The nearest threat no other missile is chasing, else just the nearest.
	var taken := []
	for o in missiles:
		if o != ms and o.target != null and is_instance_valid(o.target):
			taken.append(o.target)
	var best = null
	var bd := INF
	for th in threats:
		if not th.can_be_hit() or th.is_cover() or taken.has(th):
			continue
		var d: float = th.lp.distance_to(ms.lp)
		if d < bd:
			bd = d
			best = th
	return best if best != null else _nearest_threat(ms.lp)


func _nearest_threat(from: Vector2):
	var best = null
	var bd := INF
	for th in threats:
		if not th.can_be_hit() or th.is_cover():
			continue
		var d: float = th.lp.distance_to(from)
		if d < bd:
			bd = d
			best = th
	return best


func _bolt_hit(th: Threat, b: Dictionary) -> void:
	Achievements.shot_hit()
	var p: Vector2 = (b.lp * K).round()
	if th.is_asteroid and th.max_hp > 5.0:
		fx.burst(p, 6, [Pal.STONE, Pal.WHITE, Pal.LEMON], Vector2(20, 60), Vector2(0.1, 0.25), {"dir": (-b.dir).angle(), "spread": 0.9})
		Sfx.play("block", 1.6, -16.0)
		th.apply_damage(float(wstat.dmg))
		return
	var died := th.apply_damage(float(wstat.dmg))
	fx.burst(p, 8, [Pal.LEMON, Pal.WHITE, Pal.EMBER], Vector2(20, 70), Vector2(0.1, 0.3), {"dir": (-b.dir).angle(), "spread": 1.1})
	if not died:
		Sfx.play("enemy_hit", randf_range(0.95, 1.1), -8.0)
		freeze = maxf(freeze, 0.025)


# --------------------------------------------------------- threat events ---

func on_tell(th: Threat, kind: String) -> void:
	Sfx.play("tell", 1.2 if kind == "charger" else 0.9, -11.0)
	var mark := Sprite2D.new()
	mark.texture = Art.ui("emote_!")
	mark.position = th.position + Vector2(0, -th.d * 0.5 - 8)
	popups.add_child(mark)
	mark.scale = Vector2(0.3, 0.3)
	var tw := mark.create_tween()
	tw.tween_property(mark, "scale", Vector2.ONE, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.35)
	tw.tween_property(mark, "modulate:a", 0.0, 0.15)
	tw.tween_callback(mark.queue_free)
	if kind == "tank":
		fx.ring(th.position, 14, 3, th.tank_tell_sec, Pal.WHITE, 1.0, 1.0)


func on_block(th: Threat) -> void:
	_block_fx(th.position, false)


## A boss phase transform (a transform block on the phase in data/bosses.json:
## {sec, zoom, caption, pose}): play freezes and nothing can hit you, shots
## in flight dissolve, a hit-stop and a punch, the arena zooms in toward the
## boss while it reconfigures (Boss.transform_tick), then zooms back out and
## the fight resumes. Shake Off (Access) plays it shorter with no zoom.
const XF_STOP := 0.12
const XF_ZOOM_IN := 0.45
const XF_ZOOM_OUT := 0.45


func begin_boss_transform(b: Boss, xform: Dictionary) -> void:
	b.transform_begin(xform)
	if _dev_catching or not alive or finished or not running:
		b.transform_end()
		return
	var calm := Access.shake_k() <= 0.0
	var sec := clampf(float(xform.get("sec", 2.2)), 1.2, 2.5) * (0.6 if calm else 1.0)
	_xf = {"b": b, "t": 0.0, "sec": sec, "zoom": 1.0 if calm else clampf(float(xform.get("zoom", 1.3)), 1.0, 1.4), "cap": null}
	for sh in shots:
		fx.burst((Vector2(sh.lp) * K).round(), 4, [Pal.WHITE, Pal.STEEL], Vector2(10, 30), Vector2(0.1, 0.25))
	shots.clear()
	seeders.clear()
	fair_ledger.clear()
	beam = {}
	freeze = 0.0
	# each phase hits harder than the last
	shake(5.0 + 1.5 * b.phase, 0.3 + 0.05 * b.phase)
	_arena_flash(Pal.WHITE, 0.2, 0.3)
	Sfx.play("plate", 0.7, -3.0)
	Sfx.play("thrust", 0.6, -10.0)
	var cap := str(xform.get("caption", ""))
	if cap != "":
		var lab := Art.shadow_label(cap, Pal.GLOW.lerp(Pal.WHITE, 0.3))
		lab.position = Vector2(roundf(ARENA.size.x / 2.0 - Art.text_width(cap) / 2.0), ARENA.size.y - 22)
		lab.modulate.a = 0.0
		overlay.add_child(lab)
		_xf.cap = lab


func _transform_tick(delta: float) -> void:
	var x := _xf
	x.t = float(x.t) + delta
	var t: float = x.t
	var sec: float = x.sec
	var b = x.b
	var k := 0.0
	if t < XF_STOP:
		k = 0.0
	elif t < XF_STOP + XF_ZOOM_IN:
		k = ease((t - XF_STOP) / XF_ZOOM_IN, 0.4)
	elif t < sec - XF_ZOOM_OUT:
		k = 1.0
	else:
		k = 1.0 - ease(clampf((t - (sec - XF_ZOOM_OUT)) / XF_ZOOM_OUT, 0.0, 1.0), -2.0)
	var z := lerpf(1.0, float(x.zoom), k)
	var focus: Vector2 = core.position
	if is_instance_valid(b):
		focus = core.position.lerp(b.position, 0.85)
	focus = focus.clamp(Vector2.ZERO, ARENA.size)
	view.scale = Vector2(z, z)
	view.position = (focus * (1.0 - z)).round()
	if x.cap != null:
		x.cap.modulate.a = clampf(minf((t - XF_STOP - 0.2) / 0.2, (sec - 0.3 - t) / 0.2), 0.0, 1.0)
	if is_instance_valid(b):
		var span := sec - XF_STOP - XF_ZOOM_IN * 0.5 - XF_ZOOM_OUT
		b.transform_tick(clampf((t - XF_STOP - XF_ZOOM_IN * 0.5) / maxf(0.1, span), 0.0, 1.0), delta)
	if t >= sec:
		view.scale = Vector2.ONE
		view.position = Vector2.ZERO
		if x.cap != null:
			x.cap.queue_free()
		_xf = {}
		if is_instance_valid(b):
			b.transform_end()


func on_boss_staggered(b: Boss) -> void:
	## A boss's lunge blocked by the shield (Boss._stagger): the biggest block
	## in the game. Hit-stop, a punch of shake, a white pop, rings and sparks
	## thrown back at it, the stagger clang and a STAGGER popup.
	var dir := (b.position - core.position).normalized()
	var p := core.position + dir * (PLAYER_RADIUS * K + 4.0)
	Achievements.blocked()
	block_count += 1
	_shield_pulse = 1.0
	freeze = maxf(freeze, 0.16)
	shake(6.0, 0.35)
	_arena_flash(Pal.WHITE, 0.18, 0.4)
	fx.ring(p, 2, 30, 0.4, Pal.SYNC, 2.0, 1.0)
	fx.ring(p, 1, 18, 0.25, Pal.WHITE, 1.0, 1.0)
	fx.ring(b.position, b.d * 0.3, b.d * 0.8, 0.45, Pal.LEMON, 1.0, 1.0, 0.08)
	fx.burst(p, 30, [Pal.SYNC, Pal.WHITE, Pal.LEMON], Vector2(50, 160), Vector2(0.2, 0.55), {"dir": dir.angle(), "spread": 1.1})
	Sfx.play("stagger", 1.0, -2.0)
	Sfx.play("block", 0.8, -8.0)
	_popup(p + dir * 10.0 + Vector2(0, -8), "STAGGER", Pal.LEMON)
	_set_mood("smile", 0.8)


func _block_fx(p: Vector2, is_shot: bool) -> void:
	Achievements.blocked()
	block_count += 1
	_shield_pulse = 1.0
	fx.ring(p, 1, 9, 0.25, Pal.SYNC, 1.0, 1.0)
	fx.burst(p, 10, [Pal.SYNC, Pal.WHITE, Pal.TEAL], Vector2(25, 80), Vector2(0.12, 0.3), {"dir": (p - core.position).angle(), "spread": 1.0})
	Sfx.play("block", randf_range(0.95, 1.05), -6.0)
	freeze = maxf(freeze, 0.05)
	shake(1.5, 0.1)


func on_threat_died(th: Threat, was_blocked: bool) -> void:
	var p := th.position
	var col := th.color.lerp(Pal.EMBER, 0.4)
	if training:
		# sim targets break up in neon, not fire
		col = Pal.PINK.lerp(Pal.WHITE, 0.25)
	if was_blocked:
		col = Pal.SYNC
	_shatter(th.pixel_image(), p, col)
	if not th.break_colors.is_empty():
		# a roster enemy's own break-up sparks (Threat.break_colors)
		var bc := []
		for h in th.break_colors:
			bc.append(Color(str(h)))
		fx.burst(p, 10, bc, Vector2(30, 90), Vector2(0.15, 0.4))
	fx.circle(p, th.d * 0.6, 1, 0.14, Pal.WHITE)
	fx.ring(p, 2, th.d + 4, 0.3, col, 1.0, 1.0)
	var collided := not was_blocked and th.lp.distance_to(CENTER) <= PLAYER_RADIUS + th.hit_radius() + 1.0
	if not collided:
		_on_defeated(th.score_value(), was_blocked, p)
	Sfx.play("enemy_die", randf_range(0.9, 1.1), -6.0)
	freeze = maxf(freeze, 0.045)
	shake(2.0 if th.d > 14 else 1.0, 0.12)
	remove_threat(th, true)


func _shatter(img: Image, center: Vector2, tint: Color) -> void:
	## The sprite breaks into its own pixels and blows outward.
	if img == null:
		return
	var w := img.get_width()
	var h := img.get_height()
	var step := 1 if w * h < 300 else 2
	for y in range(0, h, step):
		for x in range(0, w, step):
			var c := img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var off := Vector2(x - w / 2.0, y - h / 2.0)
			var v := off.normalized() * randf_range(20, 70) + Vector2(randf_range(-10, 10), randf_range(-10, 10))
			fx.particle(center + off, v, randf_range(0.25, 0.6), c, {"color2": Color(tint, 0.0), "drag": 0.9})


func _on_defeated(value: int, was_blocked: bool, p: Vector2) -> void:
	defeated_n += 1
	score += maxi(0, value)
	_popup(p + Vector2(0, -6), "+%d" % value, Pal.LEMON if not was_blocked else Pal.SYNC)
	if was_blocked:
		blocks += 1
		streak += 1
		best_streak = maxi(best_streak, streak)
		if streak >= 2:
			Sfx.play("combo", 1.0 + minf(streak, 10) * 0.05, -9.0)
			streak_label.text = tr("BLOCK x%d") % streak
			streak_label.scale = Vector2(1.4, 1.4)
			create_tween().tween_property(streak_label, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK)
		if streak >= 3:
			_set_mood("smile", 1.2)
	else:
		streak = 0
		streak_label.text = ""
	score_label.scale = Vector2(1.25, 1.25)
	create_tween().tween_property(score_label, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK)


func _popup(p: Vector2, text: String, c: Color) -> void:
	var s := Sprite2D.new()
	s.texture = Art.number(text, c)
	s.position = p
	popups.add_child(s)
	var tw := s.create_tween()
	tw.tween_property(s, "position:y", p.y - 10, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(s, "modulate:a", 0.0, 0.3).set_delay(0.3)
	tw.tween_callback(s.queue_free)


func remove_threat(th: Threat, _died: bool) -> void:
	if not threats.has(th):
		return
	threats.erase(th)
	th.queue_free()
	if threats.is_empty():
		_check_all_destroyed()


func _check_all_destroyed() -> void:
	if lessons:
		return
	for i in range(t_index, timeline.size()):
		if ["spawn_enemy", "spawn_boss", "spawn_miniboss"].has(str(timeline[i].get("type", ""))):
			return
	if not alive or finished or _hold > 0:
		return
	var any := false
	for e in triggers:
		var trig = e.get("trigger", {})
		if typeof(trig) != TYPE_DICTIONARY or str(trig.get("type", "")) != "all_enemies_destroyed":
			continue
		var id := str(e.get("id", str(e.hash())))
		if fired_triggers.has(id) and not bool(trig.get("repeat", false)):
			continue
		fired_triggers[id] = true
		any = true
		match str(e.get("type", "")):
			"fx_async_message":
				_victory_msg = str(e.get("text", ""))
				_comms("SYSTEM", _victory_msg, float(e.get("type_speed_cps", 26.0)), float(e.get("hold_sec", 2.0)))
			"fx_background_color":
				_bg_color(e)
	if any or triggers.is_empty():
		_begin_victory()


# ---------------------------------------------------------------- player ---

func damage_player(amount: float, _src) -> bool:
	if not alive or finished or amount <= 0.0 or hp <= 0.0:
		return false
	if Game.dev_god and DevPanel.enabled():
		# ./run_mission god mode: show the hit, take nothing
		dev_god_hits += 1
		Sfx.play("hurt", 1.0, -3.0)
		core.hurt_t = 0.3
		shake(4.0, 0.25)
		return true
	amount *= Access.damage_k()
	hits_taken += 1
	Achievements.took_damage()
	streak = 0
	streak_label.text = ""
	if lessons:
		pass   # a lesson shows the hit and costs nothing
	elif red_hp > 0.0:
		# red integrity takes the hit first
		red_hp = maxf(0.0, red_hp - amount)
		var ridx := int(red_hp)
		if ridx < red_cells.size():
			var rc: TextureRect = red_cells[ridx]
			rc.visible = false
			hud_fx.burst(right_panel.position + Vector2(5 + ridx * 12, 55) + Vector2(3, 4), 10, [Pal.BLOOD, Pal.WHITE, Pal.EMBER], Vector2(20, 60), Vector2(0.2, 0.5), {"up": 20.0, "acc": Vector2(0, 120)})
	else:
		hp = maxf(0.0, hp - amount)
		var idx := int(hp)
		if idx < cells.size():
			var c: TextureRect = cells[idx]
			c.texture = Art.ui("cell_off")
			hud_fx.burst(right_panel.position + Vector2(5 + idx * 12, 55) + Vector2(3, 4), 10, [Pal.SYNC, Pal.WHITE, Pal.TEAL], Vector2(20, 60), Vector2(0.2, 0.5), {"up": 20.0, "acc": Vector2(0, 120)})
	Sfx.play("hurt", 1.0, -3.0)
	core.hurt_t = 0.3
	shake(4.0, 0.25)
	var v := create_tween()
	vignette.color.a = 0.45
	v.tween_property(vignette, "color:a", 0.0, 0.35)
	fx.burst(core.position, 14, [Pal.BLOOD, Pal.EMBER, Pal.WHITE], Vector2(20, 70), Vector2(0.2, 0.45))
	_set_mood("shock", 0.6)
	if hp <= 0.0:
		_begin_death()
	else:
		_hitstun_until = Time.get_ticks_msec() / 1000.0 + HITSTUN_SEC
		speed_scale = HITSTUN_SCALE
	return true


func shake(a: float, t: float) -> void:
	a *= Access.shake_k()
	if a <= 0.0:
		return
	_shake_amt = maxf(a, _shake_amt if _shake_t > 0.0 else 0.0)
	_shake_t = maxf(t, _shake_t)


func _update_shake(delta: float) -> void:
	var o := Vector2.ZERO
	if _shake_t > 0.0:
		_shake_t -= delta
		var a := int(ceilf(_shake_amt * minf(1.0, _shake_t * 5.0)))
		o = Vector2(randi_range(-a, a), randi_range(-a, a))
	arena.position = ARENA.position + o
	frame_box.position = ARENA.position - Vector2(2, 2) + o


func set_lesson(k: int) -> void:
	level_label.text = tr("LESSON %d") % k


func _set_mood(mood: String, t: float = 0.0) -> void:
	_mood = mood
	_mood_t = t
	if _pilot_on != "":
		# a pilot is on the codec: the player's face comes back after the call
		return
	var spec := Game.player_spec()
	if mood == "" and Game.sync_percent() >= 55:
		mood = "flat"
	portrait.texture = Art.portrait(spec, mood, false, false, 2)


# ------------------------------------------------------------------- hud ---

func _update_hud(delta: float) -> void:
	if _mood_t > 0.0:
		_mood_t -= delta
		if _mood_t <= 0.0:
			_set_mood("")
	if shown_score < score:
		shown_score = minf(score, shown_score + maxf(40.0, (score - shown_score) * 8.0) * delta)
		score_label.text = str(int(shown_score))
	_update_boss_bar()
	pause_hint.visible = not Game.touch_active
	if running:
		prog_bar.size.x = 56.0 * (lessons.progress() if lessons else clampf(level_t / maxf(1.0, last_spawn_t), 0.0, 1.0))
		_update_sync()
	for c in right_panel.get_children():
		for g in c.get_children():
			if g.has_meta("spin"):
				g.texture = Art.planet(planet_key, 14, int(_planet_frame))


func _update_sync() -> void:
	var k := clampf(level_t / maxf(1.0, last_spawn_t), 0.0, 1.0)
	var v := _sync0 + k * 4.0
	sync_label.text = "%d%%" % int(v)
	sync_bar.size.x = 56.0 * clampf(v / 100.0, 0.0, 1.0)


func _comms(who: String, text: String, cps: float, hold: float, pilot: String = "", mood: String = "") -> void:
	# translated here, before it is wrapped and typed (the type speed and the
	# hold follow the translated text)
	_comms_queue.append({"who": who, "text": tr(text), "cps": cps, "hold": hold, "pilot": pilot, "mood": mood})
	if not _comms_busy:
		_comms_pump()


func pilot_call(pilot: String, text: String, mood: String = "", cps: float = 30.0, hold: float = 2.2) -> void:
	## Queue a codec call: the pilot's face blinks into the portrait panel for
	## the message and blinks back to the protagonist when the calls end.
	if pilot == "midas" and Game.midas_dead():
		return
	if not Data.CAST.has(pilot):
		_comms("SYSTEM", text, cps, hold)
		return
	_comms(tr(Data.CAST[pilot].name).to_upper(), text, cps, hold, pilot, mood)


## An achievement announced on the comms: its badge stands in for a face in
## the portrait panel while the message is up (see announce_achievement).
const BADGE := "@badge"


func announce_achievement(a: Dictionary) -> bool:
	## During play an unlock goes on the comms instead of a card over the
	## field: "Achievement unlocked: <name>" in the comm box, the badge in the
	## picture panel. Returns false once play is over (the results screen
	## covers nothing, so the usual card shows then).
	if finished or not is_inside_tree() or comms_name == null:
		return false
	var text := tr("Achievement unlocked: %s") % a.name
	if a.has("header"):
		text = tr("%s: %s") % [str(a.header).capitalize(), a.name]
	_comms_queue.append({"who": "HELION", "text": text, "cps": 40.0, "hold": 2.6, "pilot": BADGE, "mood": "", "badge": a})
	if not _comms_busy:
		_comms_pump()
	return true


func _badge_face(a: Dictionary) -> void:
	## The badge, doubled to fill the portrait slot like a face.
	var img: Image = Art.achievement(a, true).get_image()
	img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
	portrait.texture = ImageTexture.create_from_image(img)


var _badge_on: Dictionary = {}
var _pilot_scripted := false
## Midas' breakdown call (once per story, while relationship >= 1 and he is
## alive): the level clock time it fires at, or -1. While it plays the
## mission is frozen (_cutin) and his face shakes on the codec.
var _breakdown_at := -1.0
var _cutin := false
const BREAKDOWN_LINES := [["I... I c-can't...", 8.0, 1.0], ["It's in my head. It won't stop. It won't-", 13.0, 0.7],  # l10n
	["I.. I can't control it.. I can't...", 8.0, 1.6], ["Mom, I c-", 7.0, 0.15]]
## While true the comms pump leaves the pilot's face up when its queue runs out.
var _keep_face := false


func _arm_breakdown() -> void:
	## Armed on the first story mission after his memory talk; it is how he dies.
	_breakdown_at = -1.0
	if arcade or training or not Game.midas_doomed():
		return
	_breakdown_at = maxf(10.0, last_spawn_t * 0.22)
	# it takes the place of his ordinary lines this mission
	_pilot_script = _pilot_script.filter(func(l): return l.pilot != "midas")


func _midas_breakdown() -> void:
	## Midas' death. A transmission that stops the fight: the arena darkens,
	## the music drops out under static, his terrified face shakes in the codec
	## panel while he breaks down, his last word cuts off, static swallows the
	## channel over a flatline, SIGNAL LOST. Then the protagonist's face comes
	## back, play resumes, and SYSTEM logs the channel offline.
	_cutin = true
	Game.story.midas_breakdown_seen = true
	_keep_face = true
	_comms_queue.clear()
	var waited := 0.0
	while _comms_busy and waited < 4.0:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		waited += get_process_delta_time()
	Sfx.music_volume(-40.0, 0.5)
	Sfx.play("static", 1.0, -4.0)
	shake(2.0, 0.4)
	var veil := ColorRect.new()
	veil.size = ARENA.size
	veil.color = Color(Pal.INK, 0.0)
	overlay.add_child(veil)
	var tag := Art.label("PRIORITY SIGNAL", Pal.BLOOD.lerp(Pal.WHITE, 0.3))
	tag.position = Vector2(ARENA.size.x / 2.0 - Art.text_width("PRIORITY SIGNAL") / 2.0, 8)
	veil.add_child(tag)
	create_tween().tween_property(veil, "color:a", 0.6, 0.4)
	for l in BREAKDOWN_LINES:
		pilot_call("midas", l[0], "terrified", l[1], l[2])
	var home := portrait.position
	var t := 0.0
	var jolt := 0.0
	while _comms_busy:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		var d := get_process_delta_time()
		t += d
		tag.visible = fmod(t, 0.9) < 0.6
		# the signal frays as he comes apart
		_codec_harsh = clampf(0.25 + t / 14.0, 0.0, 1.0)
		jolt -= d
		if _pilot_on == "midas":
			portrait.position = home + Vector2(randi_range(-1, 1), randi_range(-1, 1))
			if jolt <= 0.0:
				# a stab of static across his face every so often
				jolt = randf_range(0.5, 1.2)
				Sfx.play("static", randf_range(0.8, 1.3), -12.0)
				portrait_static.texture = _static_tex(randi())
				portrait_static.visible = true
				shake(1.0, 0.15)
			elif jolt < randf_range(0.3, 1.0) and portrait_static.visible and portrait.visible:
				portrait_static.visible = false
		else:
			portrait.position = home
	portrait.position = home
	# the line dies mid-word: static floods his face and the channel flatlines
	Game.story.midas_dead = true
	Game.save()
	Sfx.play("static", 0.7, -2.0)
	Sfx.play("flatline", 1.0, -8.0)
	shake(3.0, 0.3)
	portrait.visible = false
	portrait_static.visible = true
	_codec_harsh = 1.0
	tag.text = "SIGNAL LOST"
	tag.position.x = ARENA.size.x / 2.0 - Art.text_width("SIGNAL LOST") / 2.0
	tag.visible = true
	var lost := 0.0
	while lost < 2.8:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		lost += get_process_delta_time()
		portrait_static.texture = _static_tex(int(lost * 14.0))
		portrait_static.modulate.a = clampf(1.0 - (lost - 1.6) / 1.2, 0.25, 1.0)
		if lost > 1.0:
			comms_name.text = "MIDAS"
			comms_name.add_theme_color_override("font_color", Pal.TEXT_DIM)
			comms_text.position.y = 0.0
			comms_text.text = "SIGNAL LOST"
	portrait_static.modulate.a = 1.0
	_keep_face = false
	await _portrait_swap("", "")
	if not is_inside_tree():
		return
	var tw := create_tween()
	tw.tween_property(veil, "color:a", 0.0, 0.8)
	tw.tween_callback(veil.queue_free)
	_set_mood("shock", 4.0)
	await get_tree().create_timer(1.0).timeout
	if not is_inside_tree():
		return
	Sfx.music_volume(Sfx.MUSIC_DB, 2.0)
	_cutin = false
	_comms("SYSTEM", "Pilot channel 3 offline. Continue engagement.", 26.0, 2.5)


func _breakdown_ready() -> bool:
	if _breakdown_at < 0.0 or level_t < _breakdown_at or not alive or finished or _hold > 0:
		return false
	for th in threats:
		if is_instance_valid(th) and th is Boss:
			return false
	return true


static func pilot_comms_data() -> Dictionary:
	if _pilot_comms_data.is_empty():
		var f := FileAccess.open("res://data/pilot_comms.json", FileAccess.READ)
		if f:
			_pilot_comms_data = JSON.parse_string(f.get_as_text())
	return _pilot_comms_data


static func pilot_line(call: Dictionary) -> Dictionary:
	## The line a scripted call speaks for the current story: Midas' slot goes
	## to its 'dead' call once he is gone, Pala is silent once she has left,
	## and the tier is the pilot's relationship (highest written tier not above
	## it). Empty when nobody should speak.
	var pilot: String = call.get("pilot", "")
	if pilot == "midas" and Game.midas_dead():
		if not call.has("dead"):
			return {}
		return pilot_line(call.dead)
	if pilot == "pala" and bool(Game.story.get("pala_unavailable", false)):
		return {}
	var lines: Dictionary = call.get("lines", {})
	var r := Game.relationship(pilot)
	var best := -1
	for k: String in lines:
		if int(k) <= r and int(k) > best:
			best = int(k)
	if best < 0:
		return {}
	var l: Array = lines[str(best)]
	return {"pilot": pilot, "text": str(l[0]), "mood": str(l[1]) if l.size() > 1 else "", "tier": best}


func _build_pilot_script() -> void:
	_pilot_script.clear()
	if arcade or training:
		return
	var calls: Array = pilot_comms_data().get(planet_type, {}).get(str(level_index), [])
	_pilot_scripted = not calls.is_empty()
	for c: Dictionary in calls:
		var l := pilot_line(c)
		if l.is_empty():
			continue
		l.t = maxf(4.0, last_spawn_t * float(PILOT_CALL_AT.get(str(c.get("at", "mid")), 0.45)))
		_pilot_script.append(l)
	_pilot_script.sort_custom(func(a, b): return a.t < b.t)
	_arm_breakdown()


func _pilot_tick() -> void:
	## Scripted calls wait out boss staging (the intro holds the clock) and
	## never start while a boss is on the field.
	if _breakdown_ready():
		_breakdown_at = -1.0
		_midas_breakdown()
		return
	if _pilot_script.is_empty() or not alive or finished or _hold > 0:
		return
	if float(_pilot_script[0].t) > level_t:
		return
	for th in threats:
		if is_instance_valid(th) and th is Boss:
			return
	var l: Dictionary = _pilot_script.pop_front()
	pilot_call(l.pilot, l.text, l.mood)


func _codec_show(pilot: String) -> void:
	## The transmission filter and channel tag sit over a caller's face only;
	## the protagonist's own face stays clean.
	var on := pilot != "" and pilot != BADGE
	codec_fx.visible = on
	codec_label.visible = on
	codec_dot.visible = on
	if not on:
		_codec_harsh = 0.0
		return
	var col: Color = PILOT_COLOR.get(pilot, Pal.SYNC)
	codec_fx.material.set_shader_parameter("tint", col.lerp(Pal.SYNC, 0.35))
	codec_label.text = "CH%d" % int(PILOT_CHANNEL.get(pilot, 0))  # l10n-ok: a channel number
	codec_label.add_theme_color_override("font_color", col)


func _update_codec(delta: float) -> void:
	if not codec_fx or not codec_fx.visible:
		return
	_codec_t += delta
	codec_fx.material.set_shader_parameter("time", _codec_t)
	codec_fx.material.set_shader_parameter("harsh", _codec_harsh)
	codec_dot.visible = fmod(_codec_t, 1.0) < 0.6
	if _codec_harsh > 0.0:
		codec_label.visible = fmod(_codec_t, 0.3) < 0.2


func _player_label() -> String:
	return Game.player_name if not arcade else "PILOT"


func _pilot_face(open: bool) -> void:
	portrait.texture = Art.portrait(Game.cast(_pilot_on), _pilot_mood, false, open, 2)


func _portrait_swap(to: String, mood: String) -> void:
	## Codec blink: the face cuts to static, holds a beat, and the new face
	## flickers in (to = "" brings the protagonist back).
	Sfx.play("blip", 0.7 if to == "" else 1.25, -10.0)
	portrait_static.visible = true
	for i in 3:
		portrait_static.texture = _static_tex(i)
		portrait.visible = i == 1
		await get_tree().create_timer(0.05, false).timeout
		if not is_inside_tree():
			return
	portrait.visible = false
	await get_tree().create_timer(0.08, false).timeout
	if not is_inside_tree():
		return
	_pilot_on = to
	_pilot_mood = mood
	_codec_show(to)
	if to == "":
		portrait_name.text = _player_label()
		portrait_name.add_theme_color_override("font_color", Pal.SYNC)
		_set_mood(_mood, _mood_t)
	elif to == BADGE:
		portrait_name.text = "UNLOCKED"
		portrait_name.add_theme_color_override("font_color", Pal.LEMON)
		_badge_face(_badge_on)
	else:
		portrait_name.text = str(Data.CAST[to].name)
		portrait_name.add_theme_color_override("font_color", PILOT_COLOR.get(to, Pal.LEMON))
		_pilot_face(false)
	for i in 3:
		portrait_static.texture = _static_tex(i + 3)
		portrait.visible = i != 1
		await get_tree().create_timer(0.04, false).timeout
		if not is_inside_tree():
			return
	portrait.visible = true
	portrait_static.visible = false


var _static_cache: Dictionary = {}


func _static_tex(k: int) -> Texture2D:
	## Codec static: grey snow with dark scanlines, a few frames cached.
	k = k % 4
	if _static_cache.has(k):
		return _static_cache[k]
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + k * 31
	for y in 64:
		var dark := y % 2 == 1
		var band := rng.randf() < 0.08
		for x in 64:
			var v := rng.randf_range(0.15, 0.7) * (0.55 if dark else 1.0)
			if band:
				v = 0.85
			img.set_pixel(x, y, Color(Pal.SYNC.lerp(Color(v, v, v), 0.75), 0.92))
	var tex := ImageTexture.create_from_image(img)
	_static_cache[k] = tex
	return tex


func _comms_pump() -> void:
	_comms_busy = true
	while not _comms_queue.is_empty():
		var msg: Dictionary = _comms_queue.pop_front()
		var pilot: String = msg.get("pilot", "")
		if pilot == "" and _pilot_on != "":
			await _portrait_swap("", "")
			if not is_inside_tree():
				return
		if pilot == BADGE:
			_badge_on = msg.badge
			if _pilot_on == BADGE:
				_badge_face(_badge_on)     # a second unlock in a row: just change the badge
		if pilot != "" and (pilot != _pilot_on or msg.mood != _pilot_mood):
			if pilot == _pilot_on:
				_pilot_mood = msg.mood
				_pilot_face(false)
			else:
				await _portrait_swap(pilot, msg.mood)
				if not is_inside_tree():
					return
		comms_name.text = tr("SYSTEM") if msg.who == "SYSTEM" else (tr("HELION") if msg.who == "HELION" else msg.who)
		comms_name.add_theme_color_override("font_color", Pal.SYNC if msg.who == "SYSTEM" else PILOT_COLOR.get(pilot, Pal.LEMON))
		var voice := "system" if msg.who == "SYSTEM" or pilot == BADGE else str(Data.CAST.get(pilot, {}).get("voice", "boy"))
		# a message longer than the box is shown a page (box-full) at a time,
		# so every page is read whole: type it, hold it with a ">" for "more",
		# then clear and type the next. The last page holds as long as asked.
		var pages := _comms_pages(_comms_wrap(msg.text))
		var lines := PackedStringArray()
		var n := 0
		for pi in pages.size():
			lines = pages[pi]
			var last: bool = pi == pages.size() - 1
			var total := 0
			for ln: String in lines:
				total += ln.length()
			comms_text.position.y = 0.0
			_comms_show(lines, 0, true)
			n = 0
			var t := 0.0
			while n < total:
				await get_tree().process_frame
				if not is_inside_tree():
					return
				t += get_process_delta_time() * maxf(8.0, msg.cps) * 1.6
				var nn := mini(int(t), total)
				if nn != n:
					n = nn
					if n % 3 == 0:
						Sfx.voice(voice, n)
					if pilot != "" and pilot != BADGE and pilot == _pilot_on:
						_pilot_face(n < total and (n / 2) % 2 == 0)
					_comms_show(lines, n, true)
			if last:
				break
			# time to read this page before the next one replaces it
			var read := 0.6 + total / 28.0
			var blink_more := 0.0
			while read > 0.0:
				await get_tree().process_frame
				if not is_inside_tree():
					return
				read -= get_process_delta_time()
				blink_more += get_process_delta_time()
				_comms_show(lines, n, true, ">" if fmod(blink_more, 0.6) < 0.4 else " ")
		var hold: float = msg.hold
		var blink := 0.0
		# a queued message may cut the hold short, but never before the last
		# page has had a moment to be read
		var shown_chars := 0
		for ln: String in lines:
			shown_chars += ln.length()
		var min_read := minf(hold, 0.6 + shown_chars / 28.0)
		while hold > 0.0 and (_comms_queue.is_empty() or blink < min_read):
			await get_tree().process_frame
			if not is_inside_tree():
				return
			hold -= get_process_delta_time()
			blink += get_process_delta_time()
			_comms_show(lines, n, fmod(blink, 0.8) < 0.4)
	if _pilot_on != "" and not _keep_face:
		await _portrait_swap("", "")
		if not is_inside_tree():
			return
		# a call that ended into a new message hands the queue back
		if not _comms_queue.is_empty():
			_comms_pump()
			return
	_comms_busy = false


func _comms_wrap(text: String) -> PackedStringArray:
	## Wrap to the pane (Art.wrap: words, or between CJK characters), leaving
	## room for the cursor at the end of the line.
	return Art.wrap(text, COMMS_W, "_")


func _comms_pages(lines: PackedStringArray) -> Array:
	## Split wrapped lines into box-fulls (as many lines as the pane shows).
	var lh: float = comms_text.get_line_height() + comms_text.get_theme_constant("line_spacing")
	var fit := maxi(1, int(comms_clip.size.y / lh))
	var pages := []
	var i := 0
	while i < lines.size():
		pages.append(lines.slice(i, i + fit))
		i += fit
	if pages.is_empty():
		pages.append(PackedStringArray())
	return pages


func _comms_show(lines: PackedStringArray, n: int, cursor: bool, mark: String = "_") -> void:
	## Show the first n characters as a terminal would: finished lines above,
	## the line being typed at the bottom with a cursor (or `mark`), scrolling
	## up a line if the window is ever full (the pump pages long messages, so
	## a page always fits).
	var shown := PackedStringArray()
	var left := n
	for ln: String in lines:
		if left <= 0 and not shown.is_empty():
			break
		shown.append(ln.substr(0, left))
		left -= ln.length()
	comms_text.text = "\n".join(shown) + (mark if cursor else " ")
	var lh: float = comms_text.get_line_height() + comms_text.get_theme_constant("line_spacing")
	var fit := int(comms_clip.size.y / lh)
	var target := -maxf(0.0, shown.size() - fit) * lh
	if not is_equal_approx(target, comms_text.position.y) and (_comms_scroll == null or not _comms_scroll.is_running()):
		if target < comms_text.position.y:
			_comms_scroll = create_tween()
			_comms_scroll.tween_property(comms_text, "position:y", target, 0.12).set_trans(Tween.TRANS_SINE)
		else:
			comms_text.position.y = target


func _chatter(delta: float) -> void:
	if arcade or training or not _pilot_script.is_empty() or _pilot_scripted:
		return
	_chatter_t -= delta
	if _chatter_t > 0.0:
		return
	_chatter_t = randf_range(16.0, 26.0)
	var who := ["hiro"]
	if not bool(Game.story.pala_unavailable):
		who.append("pala")
	if not Game.midas_dead():
		who.append("midas")
	var w: String = who[randi() % who.size()]
	var lines: Array = Data.COMMS[w]
	if w == "hiro" and Game.relationship("hiro") >= 3:
		lines = ["Target. Target. Target.", "...", "Faster."]  # l10n
	pilot_call(w, lines[randi() % lines.size()])


# ----------------------------------------------------------------- pause ---

func _dev_panel() -> void:
	## ./run_mission's backtick debug panel (DevPanel). Pauses like the pause menu.
	paused = true
	Sfx.play("confirm")
	Engine.time_scale = 1.0   # the panel's own blink and key repeat at normal speed
	var jump: float = await DevPanel.open(self)
	if jump >= 0.0:
		dev_jump(jump)
		return
	Engine.time_scale = Game.dev_speed
	paused = false


func dev_end_time() -> float:
	## The timeline's length for the panel's slider: its last event, or the
	## mission's target duration if that is later.
	var t := float(data.get("target_duration_sec", 0.0))
	for e in timeline:
		t = maxf(t, float(e.get("time", 0.0)))
	return maxf(t, 1.0)


func dev_jump(t: float) -> void:
	## Restarts this mission (no intro, same spawn seed) and fast-forwards to
	## mission time t. ./run_mission's loop starts the replay.
	print("[run_mission] jump to %s" % DevPanel.clock(t))
	Game.dev_jump = maxf(0.0, t)
	running = false
	finished = true
	_finish("dev_jump")


func _dev_catch_up(target: float) -> void:
	## Plays the mission at DEV_CATCHUP_SCALE, muted, behind a cover and in god
	## mode until level_t reaches target. Threats are cleared after
	## DEV_CATCHUP_KILL_AFTER s so holds pass. The final boss stops the skip
	## where it would be fought; a mini-boss does unless the target is past it.
	_dev_catching = true
	var god := Game.dev_god
	Game.dev_god = true
	AudioServer.set_bus_mute(0, true)
	var cover := ColorRect.new()
	cover.color = Pal.INK
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.z_index = 100
	add_child(cover)
	var lab := Art.shadow_label("", Pal.SYNC)
	cover.add_child(lab)
	_dev_fps = Engine.max_fps
	_dev_vsync = DisplayServer.window_get_vsync_mode()
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.time_scale = DEV_CATCHUP_SCALE
	var started := Time.get_ticks_msec()
	while is_inside_tree() and alive and not finished and level_t < target:
		var at_boss := false
		for th in threats.duplicate():
			if not is_instance_valid(th) or th.dying:
				continue
			if not th.has_meta("dev_born"):
				th.set_meta("dev_born", level_t)
			var born := float(th.get_meta("dev_born"))
			# a final boss always stops the skip (killing it would end the
			# mission); a mini-boss does when the target is at its entrance
			if th is Boss and (not th.is_mini or target < born + 1.0):
				at_boss = at_boss or _hold == 0   # entrance done: fight it from here
				continue
			if level_t - born > DEV_CATCHUP_KILL_AFTER:
				th.die(false)
		if at_boss or Time.get_ticks_msec() - started > 60000:
			break
		lab.text = "SKIPPING TO %s   %s" % [DevPanel.clock(target), DevPanel.clock(level_t)]  # l10n-ok: dev skip only
		lab.position = Vector2(160 - Art.text_width(lab.text) / 2.0, 86)
		await get_tree().process_frame
	print("[run_mission] caught up to %s in %.1f s" % [DevPanel.clock(level_t), (Time.get_ticks_msec() - started) / 1000.0])
	Game.dev_god = god
	_dev_restore()
	cover.queue_free()


func _dev_restore() -> void:
	_dev_catching = false
	Engine.time_scale = 1.0
	Engine.max_fps = _dev_fps
	DisplayServer.window_set_vsync_mode(_dev_vsync)
	AudioServer.set_bus_mute(0, false)


func update_dev_tag() -> void:
	## A 'GOD' tag in the arena corner while ./run_mission's god mode is on, so
	## a screenshot never hides it.
	var on := Game.dev_god and DevPanel.enabled()
	if on and _dev_tag == null:
		_dev_tag = Art.shadow_label("GOD", Pal.EMBER)
		_dev_tag.position = Vector2(ARENA.position.x + 3, ARENA.end.y - 11)   # bottom-left: the boss bar uses the top
		_dev_tag.z_index = 50
		add_child(_dev_tag)
	if _dev_tag:
		_dev_tag.visible = on


func _pause_menu() -> void:
	paused = true
	Sfx.play("confirm")
	get_tree().paused = false
	var dim := ColorRect.new()
	dim.color = Color(Pal.INK, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var title := Art.shadow_label("PAUSED", Pal.SYNC, 2)
	title.position = Vector2(160 - Art.text_width("PAUSED", 2) / 2.0, 50)
	dim.add_child(title)
	var opts := ["Resume", "Leave the sim pod" if lessons else ("Retreat (counts as failed)" if not arcade else "Abort mission")]  # l10n
	opts.append("Feedback")  # l10n
	if CrashGuard.can_quit():
		opts.append("Quit game")
	var m := Menu.make(dim, opts, Vector2(100, 84), Vector2(130, opts.size() * 10 + 7))
	var r := await m.ask()
	while r >= 2:
		if r == 2:
			var f := Feedback.new()
			dim.add_child(f)
			await f.run()
			f.queue_free()
		else:
			var sure := Menu.make(dim, ["Keep playing", "Quit game (this mission is lost)"], Vector2(84, 130), Vector2(162, 27))
			var q := await sure.ask()
			sure.queue_free()
			if q == 1:
				get_tree().quit()
				return
		r = await m.ask()
	dim.queue_free()
	paused = false
	if r == 1:
		alive = false
		running = false
		_finish("retreat")


# ------------------------------------------------------- victory / death ---

func _begin_victory() -> void:
	if finished or not alive:
		return
	finished = true
	running = false
	await get_tree().create_timer(0.6).timeout
	shots.clear()
	bolts.clear()
	beam = {}
	Sfx.music("mission_complete", 0.4, -6.0)
	Sfx.play("sync", 1.0, -4.0)
	fx.ring(core.position, 6, 120, 1.0, Pal.SYNC, 2.0, 1.0)
	fx.ring(core.position, 6, 90, 0.8, Pal.WHITE, 1.0, 1.0)
	_set_mood("smile" if Game.sync_percent() < 55 else "flat")
	var before := Game.sync_percent()
	var unlocks := []
	if training:
		credits_earned = int(data.get("reward", 0))
	else:
		unlocks = Game.mark_completed(planet_type, level_index, arcade)
		if not arcade:
			Game.story.last_mission = level_id
			Game.story.deployments = int(Game.story.get("deployments", 0)) + 1
			credits_earned = Data.mission_reward(planet_type, level_index)
	if credits_earned > 0:
		Game.add_credits(credits_earned)
	# scores flown with assist on don't count, as with the combat medals
	var ranked := not training and not Access.assist()
	if not training:
		Achievements.mission_cleared(level_index, hits_taken)
	if ranked:
		Game.record_best(level_id, score)
	var after := Game.sync_percent()
	var banner := Art.shadow_label("SIMULATION CLEARED" if training else "THREATS NEUTRALIZED", Pal.SYNC)
	overlay.add_child(banner)
	banner.position = Vector2(-120, 18)
	var tw := create_tween()
	tw.tween_property(banner, "position:x", 88 - Art.text_width(banner.text) / 2.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.6).timeout
	var panel := Art.make_box("sys_box")
	panel.position = Vector2(26, 36)
	if ranked and SteamService.has_boards():
		# room for the Steam ranking on the right
		panel.position.x = 6
		RankPanel.open(self, Vector2(206, 38), level_id, score, SteamService.loadout_details(lo))
	var n_rows := 6 if credits_earned > 0 else 5
	panel.size = Vector2(124, 5 + n_rows * 11 + 25 + unlocks.size() * 10 + 4)
	panel.scale = Vector2(1, 0)
	panel.pivot_offset = panel.size / 2.0
	overlay.add_child(panel)
	await create_tween().tween_property(panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).finished
	var rows := [["SCORE", score], ["DESTROYED", defeated_n], ["BLOCKED", blocks], ["BEST STREAK", best_streak], ["INTEGRITY", "%d/%d" % [int(hp), int(MAX_HP)]]]  # l10n
	if credits_earned > 0:
		rows.append(["CREDITS", credits_earned])  # l10n
	var sy := 5 + rows.size() * 11
	for i in rows.size():
		var l := Art.label(rows[i][0], Pal.TEXT_DIM)
		l.position = Vector2(6, 5 + i * 11)
		panel.add_child(l)
		var v := Art.label("0", Pal.LEMON)
		v.position = Vector2(76, 5 + i * 11)
		panel.add_child(v)
		if rows[i][1] is int:
			var target: int = rows[i][1]
			var dur := 0.4 if target > 0 else 0.05
			var tt := create_tween()
			tt.tween_method(func(x: float) -> void:
				var nv := str(int(x))
				if v.text != nv:
					v.text = nv
					Sfx.play("tick", 1.0, -18.0), 0.0, float(target), dur)
			await tt.finished
		else:
			v.text = rows[i][1]
		Sfx.play("coin" if rows[i][0] == "CREDITS" else "score", 1.0 + i * 0.05, -10.0)
		if rows[i][0] == "CREDITS":
			v.add_theme_color_override("font_color", Pal.GLOW)
			v.text = "+" + v.text
		await get_tree().create_timer(0.08).timeout
	# Synchronization: the heading (and any gain) on one line, the bar with
	# its percentage on the next, so nothing shares space with the long word.
	var sl := Art.label("SYNCHRONIZATION", Pal.SYNC)
	sl.position = Vector2(6, sy + 2)
	panel.add_child(sl)
	var bb := ColorRect.new()
	bb.color = Pal.INK
	bb.position = Vector2(6, sy + 15)
	bb.size = Vector2(84, 6)
	panel.add_child(bb)
	var fill := ColorRect.new()
	fill.color = Pal.SYNC
	fill.position = Vector2(7, sy + 16)
	fill.size = Vector2(82.0 * before / 100.0, 4)
	panel.add_child(fill)
	var pl := Art.label("%d%%" % before, Pal.TEXT)
	panel.add_child(pl)
	var place_pct := func() -> void:
		pl.position = Vector2(118 - Art.text_width(pl.text), sy + 13)
	place_pct.call()
	if training:
		sl.visible = false
		bb.visible = false
		fill.visible = false
		pl.visible = false
	await get_tree().create_timer(0.25).timeout
	if after != before and not arcade and not training:
		Sfx.play("sync", 1.2, -8.0)
		var ft := create_tween()
		ft.tween_property(fill, "size:x", 82.0 * after / 100.0, 0.8).set_trans(Tween.TRANS_SINE)
		ft.parallel().tween_method(func(x: float) -> void:
			pl.text = "%d%%" % int(x)
			place_pct.call(), float(before), float(after), 0.8)
		await ft.finished
		# the gain pops in at the end of the heading line
		var up := Art.label("%+d" % (after - before), Pal.LEMON)
		up.position = Vector2(118 - Art.text_width(up.text), sy + 2)
		up.pivot_offset = Vector2(Art.text_width(up.text) / 2.0, 5)
		up.scale = Vector2(1.6, 1.6)
		panel.add_child(up)
		create_tween().tween_property(up, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK)
	var y := sy + 25
	for p in unlocks:
		var u := Art.label(tr("NEW: %s") % tr(Data.PLANET_INFO[p].name), Pal.GLOW)
		u.position = Vector2(6, y)
		panel.add_child(u)
		Sfx.play("chime", 1.0, -6.0)
		y += 10
	var next := ""
	if arcade:
		next = await _arcade_menu(overlay, 88.0, 157.0, true)
	else:
		var press := Art.shadow_label("", Pal.TEXT)
		press.position.y = 160
		Prompts.watch_press(press, "", 88)
		overlay.add_child(press)
		while not Input.is_action_just_pressed("accept"):
			press.visible = fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.65
			await get_tree().process_frame
		Sfx.play("confirm")
	_result = {"result": "win", "next": next, "score": score, "defeated": defeated_n, "blocks": blocks, "best_streak": best_streak,
		"planet": planet_type, "level": level_index, "unlocks": unlocks, "hits": hits_taken, "credits": credits_earned, "bosses": bosses_beaten}
	_done_sig = true
	mission_done.emit()


func _begin_death() -> void:
	if not alive:
		return
	alive = false
	running = false
	speed_scale = 0.0
	Sfx.play("shutdown", 1.0, -4.0)
	Sfx.music_volume(-60.0, 2.5)
	shake(3.0, 3.6)
	_set_mood("hollow")
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "shield_k", 0.0, 1.35)
	tw.tween_property(self, "cannon_k", 0.0, 1.35)
	await tw.finished
	Sfx.play("explode", 0.8, -2.0)
	fx.burst(core.position, 40, [Pal.SYNC, Pal.WHITE, Pal.BLOOD], Vector2(20, 100), Vector2(0.3, 0.9))
	await _arena_flash(Pal.WHITE, 0.24)
	# CRT shutdown: the window collapses to a line, then a dot.
	arena.pivot_offset = ARENA.size / 2.0
	var c1 := create_tween()
	c1.tween_property(arena, "scale", Vector2(1.0, 0.01), 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	c1.tween_property(arena, "scale", Vector2(0.0, 0.01), 0.22)
	await c1.finished
	Sfx.stop_music(0.2)
	var lost := Art.shadow_label("SIMULATION ENDED" if training else "SYNCHRONIZATION LOST", Pal.BLOOD.lerp(Pal.WHITE, 0.2))
	lost.position = Vector2(160 - Art.text_width(lost.text) / 2.0, 70)
	add_child(lost)
	var sub := Art.label("No credits awarded." if training else ("Deployment failed." if not arcade else "Mission failed."), Pal.TEXT_DIM)
	sub.position = Vector2(160 - Art.text_width(sub.text) / 2.0, 84)
	add_child(sub)
	await get_tree().create_timer(1.0).timeout
	if arcade:
		_finish("lose", await _arcade_menu(self, 160.0, 140.0, false))
		return
	var press := Art.shadow_label("", Pal.TEXT)
	press.position.y = 150
	Prompts.watch_press(press, "", 160)
	add_child(press)
	while not Input.is_action_just_pressed("accept"):
		press.visible = fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.65
		await get_tree().process_frame
	_finish("lose")


func _arcade_menu(parent: Control, cx: float, y: float, won: bool) -> String:
	## Free Missions: what to do next, right on the result screen. Returns
	## "retry", "next" (only offered on a win with the next level open) or "map".
	var keys := ["retry"]
	var opts: Array = [{"text": "Retry"}]  # l10n
	if won:
		var open := level_index < Game.LEVELS and Game.is_level_unlocked(planet_type, level_index + 1, true)
		keys.append("next")
		opts.append({"text": "Next", "enabled": open})  # l10n
	keys.append("map")
	opts.append({"text": "Star map"})  # l10n
	var col := 56
	var w := col * keys.size() + 8
	var m := Menu.make(parent, opts, Vector2(roundf(cx - w / 2.0), y), Vector2(w, 17), keys.size())
	m.index = 1 if won and opts[1].enabled else 0
	m.set_entries(opts)
	var r := await m.ask()
	m.queue_free()
	return "map" if r < 0 else keys[r]


func _finish(result: String, next: String = "") -> void:
	if _breakdown_at >= 0.0 and Game.midas_doomed():
		# the mission ended before his call came through: he is gone all the same
		Game.story.midas_dead = true
		Game.story.midas_breakdown_seen = true
		_breakdown_at = -1.0
	if result != "win" and not arcade and not training:
		Game.record_failure()
	_result = {"result": result, "next": next, "score": score, "planet": planet_type, "level": level_index, "unlocks": [], "bosses": bosses_beaten}
	_done_sig = true
	mission_done.emit()


# ============================================================ inner nodes ===

class IntroWarp extends Node2D:
	## The intro's star warp, full screen: coloured streaks pouring out of the
	## arena's centre (the same look as the cinematic warp), at m.stars.warp speed.
	var m
	var pts := []
	const C := Vector2(160, 90)

	func _ready() -> void:
		for i in 150:
			pts.append(_star(true))

	func _star(anywhere: bool) -> Dictionary:
		var cols := [Pal.SYNC.lerp(Pal.BLUE, 0.3), Pal.SYNC, Pal.LEMON, Pal.WHITE, Pal.WHITE]
		var r := randf_range(4.0, 170.0) if anywhere else randf_range(2.0, 24.0)
		return {"p": C + Vector2.from_angle(randf() * TAU) * r, "z": randf_range(0.25, 1.0), "c": cols[randi() % cols.size()]}

	func _process(delta: float) -> void:
		var k: float = 0.15 + m.stars.warp * 1.6
		for s in pts:
			var v: Vector2 = s.p - C
			s.p += v.normalized() * (6.0 + k * 300.0) * s.z * (0.35 + v.length() / 90.0) * delta
			if not Rect2(-20, -20, 360, 220).has_point(s.p):
				var f := _star(false)
				s.p = f.p
				s.z = f.z
				s.c = f.c
		queue_redraw()

	func _draw() -> void:
		var k: float = 0.15 + m.stars.warp * 1.6
		for s in pts:
			var p: Vector2 = s.p
			var dirv: Vector2 = (p - C).normalized()
			var dist := (p - C).length()
			var length: float = (1.0 + k * 22.0 * s.z) * clampf(dist / 60.0, 0.2, 1.6)
			var col: Color = s.c
			col.a = clampf(0.25 + s.z * 0.75, 0.0, 1.0) * clampf(dist / 20.0, 0.0, 1.0)
			var n := maxi(1, int(length))
			for i in n:
				draw_rect(Rect2((p - dirv * i).round(), Vector2.ONE), Color(col, col.a * (1.0 - float(i) / n)))


class StarLayer extends Node2D:
	var m
	var pts := []
	var warp := 0.0

	func _ready() -> void:
		for i in 70:
			pts.append({"p": Vector2(randf() * 176, randf() * 176), "z": randf_range(0.2, 1.0), "ph": randf() * TAU, "k": 0 if randf() < 0.8 else (1 if randf() < 0.8 else 2)})

	func _process(delta: float) -> void:
		var c := Vector2(88, 88)
		for s in pts:
			var v: Vector2 = s.p - c
			var spd: float = (3.0 + warp * 340.0) * s.z
			s.p += v.normalized() * spd * delta * (0.4 + v.length() / 88.0)
			if not Rect2(-8, -8, 192, 192).has_point(s.p):
				s.p = c + Vector2.from_angle(randf() * TAU) * randf_range(2, 30)
		queue_redraw()

	func _draw() -> void:
		var t := Time.get_ticks_msec() / 1000.0
		var sway: Vector2 = -m.facing * 1.5 if m.alive else Vector2.ZERO
		# faint tactical rings at the distances threats like to hold
		var c := Vector2(88, 88)
		for rr in [66.0, 36.0]:
			var n := int(rr * 1.6)
			for i in n:
				if i % 3 != 0:
					continue
				var a := i * TAU / n + t * (0.05 if rr > 50.0 else -0.08)
				draw_rect(Rect2((c + Vector2(cos(a), sin(a)) * rr).round(), Vector2.ONE), Color(Pal.TEAL, 0.28))
		for k in 4:
			var d := Vector2.from_angle(k * PI / 2.0)
			draw_line((c + d * 70).round(), (c + d * 76).round(), Color(Pal.TEAL, 0.35), 1.0)
		if m.training:
			# the sim pod: no stars, a radar sweep round the globe and a
			# scanline rolling down the screen
			var sa := t * 0.9
			for k in 6:
				var d := Vector2.from_angle(sa - k * 0.05)
				draw_line((c + d * 12.0).round(), (c + d * 130.0).round(), Color(ArtMission.SIM_LINE, 0.16 - k * 0.025), 1.0)
			var sy := roundf(fmod(t * 34.0, 196.0)) - 10.0
			draw_line(Vector2(0, sy), Vector2(176, sy), Color(ArtMission.SIM_LINE, 0.07), 1.0)
			draw_line(Vector2(0, sy - 1), Vector2(176, sy - 1), Color(ArtMission.SIM_LINE, 0.03), 1.0)
			return
		for s in pts:
			var p: Vector2 = (s.p + sway * s.z).round()
			var a: float = 0.4 + 0.6 * (0.5 + 0.5 * sin(t * 2.0 + s.ph))
			if warp > 0.0:
				continue # the full-screen IntroWarp draws the streaks
			elif s.k == 0:
				draw_rect(Rect2(p, Vector2.ONE), Color(Pal.WHITE, a * s.z))
			else:
				draw_texture(Art.star(s.k), p - Vector2(2, 2), Color(1, 1, 1, a))


class ShotLayer extends Node2D:
	var m

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var K: float = m.K
		for b in m.bolts:
			var p: Vector2 = (b.lp * K).round()
			match str(b.get("w", "basic")):
				"wave":
					# a wide crescent bowed forward
					var nrm := Vector2(-b.dir.y, b.dir.x)
					for k in range(-5, 6):
						var q: Vector2 = p + nrm * k - b.dir * (absf(k) * absf(k) * 0.09)
						var col := Pal.SYNC.lerp(Pal.WHITE, 0.5 if absi(k) < 2 else 0.0)
						draw_rect(Rect2(q.round(), Vector2.ONE), col)
						draw_rect(Rect2((q - b.dir).round(), Vector2.ONE), Color(Pal.SYNC, 0.45))
				_:
					# the sim pod draws your shots as neon (cyan on its grid)
					var bc: Color = ArtMission.SIM_LINE if m.training else Pal.LEMON
					for i in b.trail.size():
						var q: Vector2 = (b.trail[i] * K).round()
						draw_line(q, p, Color(bc, 0.5 - i * 0.15), 3.0 - i)
					draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), bc)
					draw_rect(Rect2(p, Vector2(1, 1)), Pal.WHITE)
		if not m.beam.is_empty():
			_draw_beam(K)
		for ms in m.missiles:
			var p: Vector2 = (ms.lp * K).round()
			var back: Vector2 = -ms.dir
			draw_line(p, (p + back * 3.0).round(), Pal.STONE, 2.0)
			draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), Pal.EMBER)
			var flame: Vector2 = (p + back * (4.0 + randf() * 2.0)).round()
			draw_rect(Rect2(flame, Vector2.ONE), Pal.LEMON)
		for e in m.seeders:
			_draw_seeder(e, K)
		for s in m.shots:
			if m.training:
				_draw_sim_shot(s, K)
				continue
			if str(s.get("style", "")) != "":
				_draw_styled(s, K)
				continue
			var p: Vector2 = (s.lp * K).round()
			var col: Color = Pal.EMBER if s.kind == "tank" else (Pal.BLOOD.lerp(Pal.PINK, 0.3) if s.kind == "boss" else Pal.VOID)
			if m.training and s.kind != "tank":
				# sim shots: neon magenta on the grid
				col = Pal.PINK
			if Access.colour_assist():
				# bright yellow on a dark rim: stands out from space and from
				# your own cyan shots whatever colours you see
				col = Pal.LEMON
				draw_circle(p, maxf(1.5, s.r * K) + 2.0, Pal.INK)
			for i in s.trail.size():
				var q: Vector2 = (s.trail[i] * K).round()
				draw_circle(q, maxf(0.5, s.r * K - i * 0.6), Color(col, 0.35 - i * 0.08))
			var r: float = maxf(1.5, s.r * K) + (1.0 if Access.colour_assist() else 0.0)
			var fl := 1.0 if int(Time.get_ticks_msec() / 60) % 2 == 0 else 0.0
			draw_circle(p, r + 1.0, Color(col, 0.5))
			draw_circle(p, r, col.lerp(Pal.WHITE, 0.3 * fl))
			draw_rect(Rect2(p - Vector2(0, 1), Vector2(1, 1)), Pal.WHITE)


	func _draw_seeder(e: Dictionary, K: float) -> void:
		var ca := Access.colour_assist()
		var col: Color = Pal.LEMON if ca else (Pal.GLOW if str(e.style) != "wave_pulse" else Pal.FROST.lerp(Pal.GLOW, 0.4))
		var u := clampf(float(e.t) / m.SEED_SEC, 0.0, 1.0)
		# the line: a tail behind the head that thins and fades
		var steps := 10
		var u0 := maxf(0.0, u - 0.45)
		if float(e.t) > m.SEED_SEC:
			# stopped: the tail draws in to the node
			u0 = lerpf(u0, 1.0, clampf((float(e.t) - m.SEED_SEC) / m.SEED_HOLD, 0.0, 1.0))
		var prev: Vector2 = (m.seeder_pos(e, u0) * K).round()
		for k in range(1, steps + 1):
			var uk := lerpf(u0, u, float(k) / steps)
			var q: Vector2 = (m.seeder_pos(e, uk) * K).round()
			var f := float(k) / steps
			draw_line(prev, q, Color(col, 0.25 + 0.6 * f), 1.0 + f)
			prev = q
		draw_rect(Rect2(prev - Vector2(1, 1), Vector2(3, 3)), Pal.WHITE)
		if float(e.t) > m.SEED_SEC:
			# the node: pulses brighter as the shot is about to drop out of it
			var h := clampf((float(e.t) - m.SEED_SEC) / m.SEED_HOLD, 0.0, 1.0)
			var at: Vector2 = (Vector2(e.to) * K).round()
			draw_arc(at, 2.0 + 3.0 * (1.0 - h), 0.0, TAU, 12, Color(col, 0.5 + 0.5 * h), 1.0)
			draw_rect(Rect2(at - Vector2(1, 1), Vector2(3, 3)), col.lerp(Pal.WHITE, h))

	func _draw_sim_shot(s: Dictionary, K: float) -> void:
		## A training drill's enemy shot: a neon ring, never a solid dot, like
		## the drill's outlined targets (magenta; a tank's shot orange). Its
		## trail is fading rings.
		var p: Vector2 = (s.lp * K).round()
		var col: Color = ArtMission.NEON_ROCK if s.kind == "tank" else ArtMission.NEON_DRONE
		if Access.colour_assist():
			col = Pal.LEMON
		var r: float = maxf(2.0, s.r * K + 0.5)
		for i in s.trail.size():
			var q: Vector2 = (s.trail[i] * K).round()
			draw_arc(q, maxf(1.0, r - 1.0 - i * 0.5), 0.0, TAU, 12, Color(col, 0.35 - i * 0.08), 1.0, false)
		draw_arc(p, r, 0.0, TAU, 16, col, 1.0, false)
		draw_rect(Rect2(p, Vector2.ONE), Color(col.lerp(Color.WHITE, 0.6), 0.9))

	func _draw_styled(s: Dictionary, K: float) -> void:
		## The Terra Virex shot styles (Mission.SHOT_STYLES). Colour assist
		## keeps each shape and draws it in yellow on a dark rim.
		var p: Vector2 = (s.lp * K).round()
		var ca := Access.colour_assist()
		var dirv: Vector2 = s.dir
		var nrm := Vector2(-dirv.y, dirv.x)
		var fl := int(Time.get_ticks_msec() / 60) % 2 == 0
		# after-images: fading, shrinking copies of its glow along its path
		var gcol: Color = Pal.LEMON if ca else (Pal.FROST.lerp(Pal.GLOW, 0.4) if str(s.style) == "wave_pulse" else (Pal.WOOD if str(s.style) == "rock_shard" else Pal.GLOW))
		var gs: Array = s.get("ghost", [])
		for i in gs.size():
			var gq: Vector2 = (Vector2(gs[i]) * K).round()
			var gk := 1.0 - float(i + 1) / (gs.size() + 1)
			draw_circle(gq, 1.0 + 2.2 * gk, Color(gcol, 0.45 * gk))
		match str(s.style):
			"relay_pulse", "wave_pulse":
				# an arc bowed toward where it's going, with a faint echo behind
				# (the weaving wave pulse in a paler, colder light)
				var col := Pal.LEMON if ca else (Pal.GLOW if str(s.style) == "relay_pulse" else Pal.FROST.lerp(Pal.GLOW, 0.4))
				for k in range(-4, 5):
					var q: Vector2 = p + nrm * k - dirv * (absf(k) * absf(k) * 0.12)
					if ca:
						draw_rect(Rect2((q - Vector2.ONE).round(), Vector2(3, 3)), Pal.INK)
				for k in range(-4, 5):
					var q: Vector2 = p + nrm * k - dirv * (absf(k) * absf(k) * 0.12)
					draw_rect(Rect2(q.round(), Vector2(1, 2)), col.lerp(Pal.WHITE, 0.6 if absi(k) < 2 else (0.25 if fl else 0.0)))
					draw_rect(Rect2((q - dirv * 2.0).round(), Vector2.ONE), Color(col, 0.35))
			"seed_mine":
				# a pod in two leaf-halves round a light that blinks faster as it ripens
				var hang: float = s.get("hang", m.MINE_HANG_SEC)
				var rate: float = 4.0 + (m.MINE_HANG_SEC - hang) * 14.0 if s.speed == 0.0 else 3.0
				var on := int(Time.get_ticks_msec() / 1000.0 * rate) % 2 == 0
				if ca:
					draw_circle(p, 6.0, Pal.INK)
				var a := float(s.spin) * 0.3
				for side in [-1.0, 1.0]:
					var c: Vector2 = p + Vector2.from_angle(a + PI / 2.0) * side * 1.6
					draw_circle(c, 3.4, Pal.dark(Pal.LEAF) if not ca else Pal.INK)
					draw_circle(c, 2.8, Pal.LEMON if ca else Pal.LEAF.lerp(Pal.GLOW, 0.35))
				draw_circle(p, 1.8, (Pal.WHITE if on else Pal.LEMON) if not ca else (Pal.INK if on else Pal.WHITE))
				if s.speed == 0.0 and on:
					draw_arc(p, 6.5, 0.0, TAU, 12, Color(Pal.GLOW if not ca else Pal.LEMON, 0.6), 1.0)
			"rock_shard":
				# a tumbling chunk of rock: five uneven corners that turn as it
				# flies, a dark edge so it never reads as a star, a lit face
				var col := Pal.LEMON if ca else Pal.WOOD.lerp(Pal.STONE, 0.35)
				var pts := PackedVector2Array()
				var rim := PackedVector2Array()
				for k in 5:
					var rr: float = [3.6, 2.6, 3.2, 2.4, 3.0][k]
					var v := Vector2.from_angle(float(s.spin) + k * TAU / 5.0)
					pts.append(p + v * rr)
					rim.append(p + v * (rr + 1.0))
				for i in s.trail.size():
					var q: Vector2 = (s.trail[i] * K).round()
					draw_rect(Rect2(q, Vector2.ONE), Color(col, 0.45 - i * 0.1))
				draw_colored_polygon(rim, Pal.INK if ca else Pal.dark(col))
				draw_colored_polygon(pts, col)
				draw_rect(Rect2((p + Vector2(-1.5, -1.5)).round(), Vector2(2, 1)), Pal.hi(col))
				draw_rect(Rect2((p + Vector2(0.5, 1.0)).round(), Vector2.ONE), Pal.deep(col))
			"drone_spark":
				# a thin fast streak, bright at the head
				var col := Pal.LEMON if ca else Pal.GLOW
				var tail: Vector2 = (p - dirv * 5.0).round()
				if ca:
					draw_line(tail, p, Pal.INK, 3.0)
				draw_line(tail, p, Color(col, 0.6), 1.0)
				draw_rect(Rect2(p - Vector2(0.5, 0.5), Vector2(2, 2)), Pal.WHITE)


	func _draw_beam(K: float) -> void:
		# a white core in a violet glow, flaring at the muzzle and thinning out
		var k: float = m.beam.t / m.BEAM_LIFE
		var dirv: Vector2 = m.beam.dir
		var a: Vector2 = ((m.CENTER + m.facing * (m.PLAYER_CORE + m.CANNON_LEN)) * K).round()
		var b: Vector2 = (a + dirv * 260.0).round()
		var w := 1.0 - k * k
		var fl := 1.0 if int(Time.get_ticks_msec() / 40) % 2 == 0 else 0.0
		draw_line(a, b, Color(Pal.VOID.lerp(Pal.WHITE, 0.2), 0.35 * w), 5.0 * w + 1.0 + fl)
		draw_line(a, b, Color(Pal.VOID.lerp(Pal.WHITE, 0.55), 0.8 * w), 3.0 * w + 1.0)
		draw_line(a, b, Color(Pal.WHITE, 0.6 + 0.4 * w), 1.0)
		draw_circle(a, 2.0 + 2.0 * w + fl, Color(Pal.WHITE, 0.9 * w))
		var nrm := Vector2(-dirv.y, dirv.x)
		for i in 4:
			var q: Vector2 = a + dirv * randf_range(6.0, 120.0) + nrm * randf_range(-2.5, 2.5) * w
			draw_rect(Rect2(q.round(), Vector2.ONE), Color(Pal.WHITE, w))


class PlayerCore extends Node2D:
	## The planet, its shield crescent and the beam cannon, drawn pixel by pixel.
	var m
	var planet_scale := 1.0
	var hurt_t := 0.0
	var ring_cache := {}

	func _ring(r: int) -> Array:
		if not ring_cache.has(r):
			var pts := []
			var seen := {}
			for i in r * 12:
				var a := i * TAU / (r * 12)
				var p := Vector2(cos(a), sin(a)) * (r + 0.5)
				var q := Vector2i(roundi(p.x), roundi(p.y))
				if not seen.has(q):
					seen[q] = true
					pts.append([q, a])
			ring_cache[r] = pts
		return ring_cache[r]

	func _process(delta: float) -> void:
		hurt_t = maxf(0.0, hurt_t - delta)
		queue_redraw()

	func _draw() -> void:
		var tex: Texture2D = Art.planet(m.planet_key, 16, int(m._planet_frame))
		var sz := tex.get_size() * planet_scale
		if planet_scale > 1.5:
			# close up: draw a detailed render so the zoom isn't a blur of big pixels
			tex = Art.planet(m.planet_key, 128, 0)
			sz = tex.get_size() * (planet_scale * 16.0 / 128.0)
		var mod := Color(1, 0.45, 0.45) if hurt_t > 0.0 and int(hurt_t * 30) % 2 == 0 else Color.WHITE
		draw_texture_rect(tex, Rect2((-sz / 2.0).round(), sz), false, mod)
		if planet_scale > 1.05:
			return
		var back: float = (-m.facing).angle()
		var k: float = m.shield_k
		var pulse: float = m._shield_pulse
		if k > 0.0:
			var col := Pal.SYNC.lerp(Pal.WHITE, pulse)
			var rb: int = 11 + (5 if m.lo.get("ext_shield", false) else 0)
			for r in [rb + int(pulse * 2.0), rb + 1 + int(pulse * 2.0)]:
				for e in _ring(r):
					var da := absf(wrapf(e[1] - back, -PI, PI))
					if da > PI * 0.5 * k:
						continue
					var seg := int((e[1] - back + PI) / (PI / 5.0))
					var gap := absf(fmod(e[1] - back + PI + 100.0 * TAU, PI / 5.0) - PI / 10.0) > PI / 10.0 - 0.05
					if gap:
						continue
					var a := (0.95 if r == rb + int(pulse * 2.0) else 0.55) * (0.85 + 0.15 * sin(Time.get_ticks_msec() / 90.0 + seg))
					draw_rect(Rect2(Vector2(e[0]), Vector2.ONE), Color(col, a))
		var ck: float = m.cannon_k
		if ck > 0.0:
			var f: Vector2 = m.facing
			var n := Vector2(-f.y, f.x)
			var r0 := 8.0
			var r1: float = r0 + 7.0 * ck - m._recoil
			var steps := int(r1 - r0) + 1
			for i in steps:
				var p: Vector2 = f * (r0 + i)
				draw_rect(Rect2((p + n).round(), Vector2.ONE), ArtMission.HOLO if m.training else Pal.STEEL)
				draw_rect(Rect2((p - n).round(), Vector2.ONE), ArtMission.HOLO_D if m.training else Pal.SLATE)
				draw_rect(Rect2(p.round(), Vector2.ONE), Pal.SYNC.lerp(Pal.WHITE, 0.3))
			draw_rect(Rect2((f * r1).round() - Vector2(1, 1), Vector2(2, 2)), Pal.WHITE)
