extends Node
## Root: owns the field, missions, cinematics, dialog, fades and the field menu.
## The story itself lives in Story (story*.gd); main is the stage it plays on.

const WIPE_SHADER := """
shader_type canvas_item;
uniform float progress = 0.0;
uniform vec4 tint : source_color = vec4(0.17, 0.21, 0.31, 1.0);
void fragment() {
	vec2 p = floor(FRAGCOORD.xy);
	vec2 cell = fract(p / 16.0) - 0.5;
	float d = abs(cell.x) + abs(cell.y);
	float sweep = (p.x + p.y * 0.6) / 428.0;
	float t = progress * 2.0 - sweep;
	COLOR = vec4(tint.rgb, step(d, t));
}
"""

var world: World
var world_root: Node2D
var mission_layer: CanvasLayer
var cine_layer: CanvasLayer
var ui: CanvasLayer
var dialog: DialogBox
var fade_rect: ColorRect
var wipe: ColorRect
var story: Story
var shake_t := 0.0
var shake_amt := 0.0


func _ready() -> void:
    Game.main = self
    _setup_input()
    world_root = Node2D.new()
    add_child(world_root)
    mission_layer = CanvasLayer.new()
    mission_layer.layer = 5
    add_child(mission_layer)
    cine_layer = CanvasLayer.new()
    cine_layer.layer = 8
    add_child(cine_layer)
    ui = CanvasLayer.new()
    ui.layer = 10
    add_child(ui)
    dialog = DialogBox.new()
    ui.add_child(dialog)
    wipe = ColorRect.new()
    wipe.set_anchors_preset(Control.PRESET_FULL_RECT)
    wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var sh := Shader.new()
    sh.code = WIPE_SHADER
    var mat := ShaderMaterial.new()
    mat.shader = sh
    wipe.material = mat
    ui.add_child(wipe)
    fade_rect = ColorRect.new()
    fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
    fade_rect.color = Color(Pal.INK, 0.0)
    fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ui.add_child(fade_rect)
    story = Story.new()
    add_child(story)
    # Dev hooks (PK_TEST autotests, ./run_mission flags) only work in debug
    # builds; release exports ignore them and don't ship tools/.
    if Build.dev_env("PK_TEST") != "" and ResourceLoader.exists("res://tools/autotest.gd"):
        add_child(load("res://tools/autotest.gd").new())
        return
    var test_mission := _arg("--mission=")
    if test_mission != "":
        test_level(test_mission)
        return
    var test_boss_id := _arg("--boss=")
    if test_boss_id != "":
        test_boss(test_boss_id)
        return
    var story_point := _arg("--story=")
    if story_point != "" and ResourceLoader.exists("res://tools/story_points.gd"):
        # ./run_story <id>: start the story at that point (nothing is saved)
        await load("res://tools/story_points.gd").new(self).run(story_point, Build.dev_args())
        return
    # itch's page has its own Run game button, so web builds start straight
    # into the studio card (no click-to-play screen of our own)
    await company_splash()
    await CrashGuard.notice_previous(self)
    title()


func _arg(prefix: String) -> String:
    for a in Build.dev_args():
        if a.begins_with(prefix):
            return a.substr(prefix.length())
    return ""


func _dev_setup() -> void:
    ## Shared by the ./run_mission and ./run_boss dev tools: nothing is saved,
    ## and the loadout comes from the command line.
    Game.testing = true
    Game.player_name = "Tester"
    Game.chapter = "hub"
    # loadout flags: --weapon=beam --cooldown=3 --armor=2 --missile[=1-3] --shield, or --upgrades=max
    var user_args := Build.dev_args()
    var maxed := _arg("--upgrades=") == "max"
    Game.dev_loadout = true
    Game.dev_god = user_args.has("--god")
    Game.story.weapons = ["basic", "wave", "beam", "auto"]
    Game.story.weapon = _arg("--weapon=") if _arg("--weapon=") != "" else ("basic")
    Game.story.upgrades.cooldown = 3 if maxed else int(_arg("--cooldown=")) if _arg("--cooldown=") != "" else 0
    Game.story.upgrades.armor = 3 if maxed else int(_arg("--armor=")) if _arg("--armor=") != "" else 0
    if maxed or user_args.has("--missile") or _arg("--missile=") != "":
        Game.story.specials.append("missile")
        Game.story.upgrades.missile = 3 if maxed else int(_arg("--missile=")) if _arg("--missile=") != "" else 1
    if maxed or user_args.has("--shield"):
        Game.story.specials.append("ext_shield")


func test_level(level_id: String) -> void:
    ## ./run_mission <name>: play one mission straight away, again and again.
    ## Esc > Abort mission quits. Nothing is saved.
    _dev_setup()
    var tdata := {}
    if level_id.begins_with("training_"):
        var bits := level_id.split("_")
        if bits.size() == 3 and Data.TRAINING.has(bits[1]) and bits[2].is_valid_int():
            tdata = Training.build(bits[1], clampi(int(bits[2]) - 1, 0, 2))
    if tdata.is_empty() and not FileAccess.file_exists("res://data/missions/%s.json" % level_id):
        push_error("No mission named '%s' in data/missions/" % level_id)
        get_tree().quit(1)
        return
    var intro := _arg("--intro=") != "off"
    print("[run_mission] playing %s (intro %s). Esc > Abort mission to quit, ` for the debug panel." % [level_id, "on" if intro else "off"])
    while true:
        var jumping := Game.dev_jump >= 0.0   # a DevPanel timeline jump replays without the intro
        var res: Dictionary = await start_mission(level_id, true, intro and tdata.is_empty() and not jumping, null, tdata, not tdata.is_empty())
        print("[run_mission] %s: %s  score=%s" % [level_id, res.get("result", "?"), res.get("score", 0)])
        if res.get("result", "") == "retreat":
            break
    get_tree().quit()


func test_boss(boss_id: String) -> void:
    ## ./run_boss <boss_id>: fight one boss straight away, again and again.
    ## Esc > Abort mission quits. Nothing is saved.
    _dev_setup()
    if not Boss.defs().has(boss_id):
        push_error("No boss named '%s' in data/bosses.json" % boss_id)
        get_tree().quit(1)
        return
    var intro := _arg("--intro=") != "off"
    var data := boss_fight_data(boss_id, intro)
    var level_id := str(data.level_id)
    print("[run_boss] fighting %s on %s (%s, intro %s). Esc > Abort mission to quit, ` for the debug panel." % [boss_id, data.planet_type, level_id, "on" if intro else "off"])
    while true:
        var jumping := Game.dev_jump >= 0.0
        var res: Dictionary = await start_mission(level_id, true, intro and not jumping, null, boss_fight_data(boss_id, intro))
        print("[run_boss] %s: %s  score=%s" % [boss_id, res.get("result", "?"), res.get("score", 0)])
        if res.get("result", "") == "retreat":
            break
    get_tree().quit()


static func boss_fight_data(boss_id: String, intro: bool = true) -> Dictionary:
    ## A mission that is only this boss: its home mission (the first one that
    ## spawns it) cut down to the timeline from the boss's spawn on, moved to
    ## start a second in. Bosses that spawn within a few seconds of it (the
    ## mirror twins) come too; so do the clear message and the triggers.
    ## Bosses in no mission (the test ones) fight over Terra Virex.
    ## intro false: the boss skips its staged WARNING entrance.
    const KINDS := ["spawn_boss", "spawn_miniboss"]
    for f in DirAccess.get_files_at("res://data/missions"):
        if not f.ends_with(".json"):
            continue
        var src = JSON.parse_string(FileAccess.get_file_as_string("res://data/missions/" + f))
        if typeof(src) != TYPE_DICTIONARY:
            continue
        var events: Array = src.get("events", [])
        var hit := -1.0
        for e in events:
            if typeof(e) == TYPE_DICTIONARY and KINDS.has(str(e.get("type", ""))) and str(e.get("boss_id", "")) == boss_id:
                hit = float(e.get("time", 0.0))
                break
        if hit < 0.0:
            continue
        # the group starts at the earliest boss spawned within 3 s before it
        var start := hit
        for e in events:
            if typeof(e) == TYPE_DICTIONARY and KINDS.has(str(e.get("type", ""))):
                var t := float(e.get("time", 0.0))
                if t < start and t >= hit - 3.0:
                    start = t
        var out := []
        for e in events:
            if typeof(e) != TYPE_DICTIONARY:
                continue
            var ev: Dictionary = e.duplicate(true)
            if ev.has("trigger"):
                out.append(ev)
                continue
            var t := float(ev.get("time", 0.0))
            if t < start:
                continue
            ev.time = snappedf(t - start + 1.0, 0.01)
            if KINDS.has(str(ev.type)) and not intro:
                ev.intro = false
            out.append(ev)
        var d: Dictionary = src.duplicate(true)
        d.events = out
        d.target_duration_sec = 0
        return d
    return {"format_version": 1, "level_id": "terra_virex_level_03", "planet_type": "terra_virex", "level_index": 3,
        "title": "Boss Test", "header": {"background_color": "black", "planet_texture": "green_planet", "planet_name": "Terra Virex"},
        "events": [{"type": "spawn_miniboss" if bool(Boss.defs().get(boss_id, {}).get("mini", false)) else "spawn_boss", "boss_id": boss_id, "degrees": 0, "time": 1.0, "intro": intro},
            {"type": "wait_until_clear", "time": 1.5}]}


func _setup_input() -> void:
    ## Default bindings plus any the player changed (Controls, Options >
    ## Controls).
    Controls.apply()


func _process(delta: float) -> void:
    if shake_t > 0.0:
        shake_t -= delta
        var a := int(ceilf(shake_amt * minf(1.0, shake_t * 4.0)))
        var o := Vector2(randi_range(-a, a), randi_range(-a, a))
        world_root.position = o
        cine_layer.offset = o
    else:
        world_root.position = Vector2.ZERO
        cine_layer.offset = Vector2.ZERO


func shake(amount: float, t: float) -> void:
    amount *= Access.shake_k()
    if amount <= 0.0:
        return
    shake_amt = maxf(amount, shake_amt if shake_t > 0 else 0.0)
    shake_t = maxf(t, shake_t)


# ------------------------------------------------------------------ title --

func company_splash() -> void:
    ## The studio card, once per launch, before the title. It opens on the
    ## same backdrop as the LOADING screen (no fade, so there's no seam) and
    ## ends on black, so the title fades in from the same black.
    fade_rect.color = Color(Pal.INK, 0.0)
    var c := CompanySplash.new()
    cine_layer.add_child(c)
    await c.run()
    fade_rect.color = Color(Pal.INK, 1.0)
    c.queue_free()


func title() -> void:
    Sfx.music("title", 1.5)
    if world:
        world.queue_free()
        world = null
    var t := TitleScreen.new()
    cine_layer.add_child(t)
    await fade_in(0.8)
    var choice: String = await t.run()
    await fade_out(0.5)
    t.queue_free()
    match choice:
        "new":
            Game.load_meta_only()
            var n := await pick_slot("new")
            if n == 0:
                title()
                return
            Game.start_new_game(n, _new_stripped)
            await name_entry()
            story.begin("prologue")
        "continue":
            Game.load_slot(Game.most_recent_slot())
            story.begin(Game.chapter)
        "load":
            Game.load_meta_only()
            var n := await pick_slot("load")
            if n == 0:
                title()
                return
            Game.load_slot(n)
            await fade_out(0.3)
            story.begin(Game.chapter)
        "arcade":
            Game.load_meta_only()
            await arcade()
        "achievements":
            var a := AchievementsScreen.new()
            cine_layer.add_child(a)
            await fade_in(0.4)
            await a.run()
            await fade_out(0.4)
            a.queue_free()
            title()
        "music":
            var mr := MusicRoom.new()
            cine_layer.add_child(mr)
            await fade_in(0.3)
            await mr.run()
            await fade_out(0.3)
            mr.queue_free()
            title()
        "credits":
            await credits(true)
            title()


func credits(from_title: bool = false) -> void:
    ## The credits roll. From the title it can open the licenses; after an
    ## ending it just plays. Ends on black.
    var c := CreditsScreen.new()
    cine_layer.add_child(c)
    await fade_in(0.6)
    await c.run(from_title)
    await fade_out(0.6)
    c.queue_free()


var _new_stripped := false


func pick_slot(mode: String) -> int:
    ## Slot picker. For a new game, an occupied slot asks before it's overwritten.
    var s := SlotScreen.new()
    s.setup(mode)
    cine_layer.add_child(s)
    await fade_in(0.3)
    var n := 0
    while true:
        n = await s.run()
        if n == 0 or mode == "load" or Game.slot_info(n).is_empty():
            break
        var c: int = await dialog.ask(tr("Slot %d already holds %s. Overwrite it?") % [n, Game.slot_info(n).name], ["Keep it", "Overwrite"], "", {"sys": true, "voice": "system", "raw": true})
        if c == 1:
            break
    _new_stripped = false
    if mode == "new" and n > 0 and _profile_has_upgrades():
        var c2: int = await dialog.ask("Your Protektor remembers its upgrades. Bring them into this playthrough?",
            ["Keep my upgrades", "Start stripped"], "", {"sys": true, "voice": "system"})
        _new_stripped = c2 == 1
    await fade_out(0.3)
    s.queue_free()
    return n


func _profile_has_upgrades() -> bool:
    var p: Dictionary = Game.profile
    return int(p.upgrades.get("cooldown", 0)) + int(p.upgrades.get("armor", 0)) > 0 or not p.specials.is_empty() or p.weapons.size() > 1


func name_entry() -> void:
    var n := NameEntry.new()
    cine_layer.add_child(n)
    await fade_in(0.4)
    await n.run()
    await fade_out(0.4)
    n.queue_free()


func arcade() -> void:
    ## Free Missions: replay any unlocked planet outside the story.
    while true:
        var pick: String = await starmap(true)
        if pick == "":
            break
        # Retry / Next from the result screen go straight back in; Star map
        # (or cancel) returns to the map, still on the same world.
        var lv := pick
        var intro := true
        while true:
            var res: Dictionary = await start_mission(lv, true, intro)
            match str(res.get("next", "")):
                "retry":
                    intro = false
                "next":
                    lv = "%s_level_%02d" % [res.planet, int(res.level) + 1]
                    intro = true
                _:
                    break
    await fade_out(0.3)
    title()


# ------------------------------------------------------------- field flow --

func load_map(map_def: Dictionary, tile: Vector2i, dir: int) -> World:
    # an interaction that changes maps keeps control locked on the new map
    # until it finishes (Story releases it then)
    var was_busy := world != null and is_instance_valid(world) and world.busy
    if world:
        world.queue_free()
    world = World.new()
    world_root.add_child(world)
    world.setup(map_def, tile, dir, story)
    if was_busy:
        world.busy = true
    return world


func change_map(map_def: Dictionary, tile: Vector2i, dir: int, t: float = 0.3) -> World:
    await fade_out(t)
    load_map(map_def, tile, dir)
    await fade_in(t)
    return world


func wipe_in() -> void:
    var mat := wipe.material as ShaderMaterial
    var tw := create_tween()
    tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("progress", v), 0.0, 1.0, 0.5)
    await tw.finished


func wipe_out() -> void:
    var mat := wipe.material as ShaderMaterial
    var tw := create_tween()
    tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("progress", v), 1.0, 0.0, 0.45)
    await tw.finished


func start_mission(level_id: String, arcade_mode: bool = false, intro: bool = true, cover: CanvasItem = null, data: Dictionary = {}, training_mode: bool = false, intro_from: String = "") -> Dictionary:
    ## Plays one mission JSON. Returns {result, score, ...}.
    ## cover: a cinematic still on screen; the mission starts beneath it and the
    ## cover dissolves away, so there is no cut or flash into the warp.
    ## intro_from: what the cover already showed, so the intro picks up from it
    ## ("warp": the stars are already streaming; "planet": the planet fills the view).
    if world:
        world.visible = false
        world.paused = true
    var m := Mission.new()
    mission_layer.add_child(m)
    m.intro_from = intro_from
    m.setup(level_id, arcade_mode, intro, data, training_mode)
    await get_tree().process_frame
    if cover:
        var ct := cover.create_tween()
        ct.tween_property(cover, "modulate:a", 0.0, 0.5)
        ct.tween_callback(cover.queue_free)
    if fade_rect.color.a > 0.0:
        await fade_in(0.2)
    var res: Dictionary = await m.run()
    await fade_out(0.6)
    m.queue_free()
    if world:
        world.visible = true
        world.paused = false
    return res


func training() -> void:
    ## The sim pods: pick a drill, run it, come back to the module select.
    if world:
        world.paused = true
    while true:
        await fade_out(0.35)
        var drill := Training.new()
        cine_layer.add_child(drill)
        Sfx.music("level_select", 1.0)
        await fade_in(0.35)
        var pick: Dictionary = await drill.run()
        await fade_out(0.35)
        drill.queue_free()
        if pick.is_empty():
            break
        var data := Training.build(pick.module, pick.tier)
        var res: Dictionary = await start_mission(data.level_id, false, false, null, data, true)
        if res.get("result", "") == "win":
            Game.story.training[pick.module] = maxi(Game.training_level(pick.module), int(pick.tier) + 1)
            Game.save()
            Achievements.check()
    if world:
        world.paused = false
        world.visible = true
    Sfx.music("low_mechanical_ambient", 1.0)
    await fade_in(0.35)


func orientation() -> bool:
    ## The sim pod's guided orientation (Orientation). True if it was finished,
    ## false if the player left it from the pause menu.
    await fade_out(0.35)
    var data := Orientation.build()
    var res: Dictionary = await start_mission(data.level_id, false, false, null, data, true)
    Sfx.music("low_mechanical_ambient", 1.0)
    await fade_in(0.35)
    return res.get("result", "") == "win"


func tv(start_channel: int = 0) -> Dictionary:
    ## A television, its own screen over the field. Returns which channels
    ## were watched and the one it was left on.
    if world:
        world.paused = true
    await fade_out(0.3)
    var t := TvScreen.new()
    ui.add_child(t)
    await fade_in(0.2)
    await t.run(start_channel)
    var res := {"seen": t.seen.duplicate(), "last": t.channel_id(), "index": t.idx}
    await fade_out(0.3)
    t.queue_free()
    if world:
        world.paused = false
    await fade_in(0.3)
    return res


func hub_game(kind: String, opponent: Dictionary = {}) -> Dictionary:
    ## One of the Pilot Wing's little games, full screen over the field.
    if world:
        world.paused = true
    await fade_out(0.25)
    var g := HubGame.new()
    g.prepare(kind, opponent)
    ui.add_child(g)
    await fade_in(0.2)
    var res: Dictionary = await g.run(kind, opponent)
    await fade_out(0.25)
    g.queue_free()
    if world:
        world.paused = false
    await fade_in(0.25)
    return res


func console() -> void:
    ## The Starbox in your room: its own screen over the field.
    if world:
        world.paused = true
    await fade_out(0.3)
    var c := ConsoleScreen.new()
    ui.add_child(c)
    await fade_in(0.2)
    await c.run()
    await fade_out(0.3)
    c.queue_free()
    if world:
        world.paused = false
    await fade_in(0.3)


func workshop() -> void:
    if world:
        world.paused = true
    await fade_out(0.3)
    var w := Workshop.new()
    ui.add_child(w)
    await fade_in(0.3)
    await w.run()
    await fade_out(0.3)
    w.queue_free()
    if world:
        world.paused = false
    await fade_in(0.3)


func starmap(arcade_mode: bool = false, first_time: bool = false) -> String:
    if world:
        world.paused = true
    await fade_out(0.35)
    var s := StarMap.new()
    cine_layer.add_child(s)
    s.setup(arcade_mode, first_time)
    await fade_in(0.35)
    var pick: String = await s.run()
    await fade_out(0.35)
    s.queue_free()
    if world:
        world.paused = false
    if pick == "":
        await fade_in(0.3)
    return pick


func fade_out(t: float = 0.3, c: Color = Pal.INK) -> void:
    fade_rect.color = Color(c, fade_rect.color.a)
    var tw := create_tween()
    tw.tween_property(fade_rect, "color:a", 1.0, t)
    await tw.finished


func fade_in(t: float = 0.3) -> void:
    var tw := create_tween()
    tw.tween_property(fade_rect, "color:a", 0.0, t)
    await tw.finished


var _toasts: Array = []
var _toasting := false


func toast_achievement(a: Dictionary) -> void:
    ## A card slides in at the top right whenever an achievement unlocks.
    ## During a mission's play it goes on the comms instead (badge in the
    ## portrait panel), so nothing covers the field.
    if a.is_empty():
        return
    for m in mission_layer.get_children():
        if m is Mission and m.announce_achievement(a):
            Sfx.play("paper" if a.has("header") else "levelup", 1.0, -6.0)
            return
    _toasts.append(a)
    if not _toasting:
        _show_toasts()


func _show_toasts() -> void:
    _toasting = true
    while not _toasts.is_empty():
        var a: Dictionary = _toasts.pop_front()
        var box := Art.make_box("gold_box")
        box.size = Vector2(156, 30)
        # clear of the door plaques on the field (a toast on arrival hid them)
        var top := 4.0
        if world != null and is_instance_valid(world) and world.visible:
            top = maxf(top, world.sign_band_bottom() + 2.0)
        box.position = Vector2(330, top)
        ui.add_child(box)
        var ic := TextureRect.new()
        ic.texture = Art.achievement(a, true)
        ic.position = Vector2(4, 3)
        box.add_child(ic)
        var h := Art.label(str(a.get("header", tr("ACHIEVEMENT UNLOCKED"))), Pal.TEXT_DIM)
        h.position = Vector2(32, 3)
        box.add_child(h)
        var n := Art.label(a.name, Pal.LEMON)
        n.position = Vector2(32, 15)
        box.add_child(n)
        if a.has("header"):
            Sfx.play("paper", 1.1, -6.0)
        else:
            Sfx.play("levelup", 1.0, -6.0)
        var tw := box.create_tween()
        tw.tween_property(box, "position:x", 158.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
        tw.tween_interval(2.6)
        tw.tween_property(box, "position:x", 330.0, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
        await tw.finished
        box.queue_free()
    _toasting = false


func flash(c: Color, t: float, a: float = 0.85) -> void:
    fade_rect.color = Color(c, a * Access.flash_k())
    var tw := create_tween()
    tw.tween_property(fade_rect, "color:a", 0.0, t)
    await tw.finished
    fade_rect.color = Color(Pal.INK, 0.0)


func wait(t: float) -> void:
    await get_tree().create_timer(t).timeout


# ------------------------------------------------------------- field menu --

## The pilot menu is open over the field: the field is locked only for the
## menu, so a Save from it records where the player stands (Story.snapshot).
var field_menu_open := false


func field_menu() -> void:
    world.paused = true
    Sfx.play("confirm")
    var panel := PilotStatus.new()
    ui.add_child(panel)
    # beneath the dialog box, so text it brings up (Controls, Save) reads on top
    ui.move_child(panel, dialog.get_index())
    field_menu_open = true
    var r: String = await panel.run()
    field_menu_open = false
    panel.queue_free()
    if r == "title":
        await fade_out(0.4)
        title()
        return
    world.paused = false
