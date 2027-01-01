class_name RichPresence
## What Steam friends see under the player's name. SteamService asks state()
## every second and sends it when it changes, so no scene has to report
## itself: it is read off whatever is on screen now.
##
## Steam shows the text from docs/steam/rich_presence.vdf, one line per token
## below; tools/export_rich_presence.gd writes that file from TOKENS, the
## planets and the bosses. Endings are never named.

## token -> [English, Simplified Chinese]. %x% is a key sent along with it;
## {#Planet_%planet%} looks another token up.
const TOKENS := {
	"Status_Title": ["At the title screen", "标题画面"],
	"Status_Prologue": ["A child of Helion, before the draft", "征召之前"],
	"Status_Academy": ["In training at the Academy", "在学院受训"],
	"Status_Hub": ["Between missions at the Academy, interval %interval%", "任务间隙，第%interval%次休整"],
	"Status_Ending": ["Reaching an ending", "正在迎来结局"],
	"Status_StarMap": ["Choosing a world on the star map", "在星图上选择星球"],
	"Status_Mission": ["Defending {#Planet_%planet%}, level %level%", "守护{#Planet_%planet%}，第%level%关"],
	"Status_Boss": ["Fighting {#Boss_%boss%} on {#Planet_%planet%}", "在{#Planet_%planet%}与{#Boss_%boss%}交战"],
	"Status_Training": ["Running drills in the sim pod", "在模拟舱训练"],
	"Status_TV": ["Watching television", "看电视"],
	"Status_Starbox": ["Playing {#Game_%game%} on the Starbox", "在星盒上玩{#Game_%game%}"],
	"Status_StarboxMenu": ["Picking a Starbox game", "挑选星盒游戏"],
	"Status_Pastime": ["Killing time in the Pilot Wing", "在驾驶员宿舍消磨时间"],
	"Status_Workshop": ["Refitting the Protektor", "改装守护者"],
}


static func state() -> Dictionary:
	## The keys to send: steam_display (the token) and what it mentions.
	var main := Game.main
	if main == null or not is_instance_valid(main) or main.get("ui") == null:
		return {}
	# topmost screen first: a game over the field hides the field
	for c in main.ui.get_children():
		if c.is_queued_for_deletion():
			continue
		if c is ConsoleScreen:
			if c.playing != "":
				return _s("Starbox", {"game": c.playing})
			return _s("StarboxMenu")
		if c is TvScreen:
			return _s("TV")
		if c is HubGame:
			return _s("Pastime")
		if c is Workshop:
			return _s("Workshop")
	for m in main.mission_layer.get_children():
		if not m is Mission or m.is_queued_for_deletion():
			continue
		if m.training:
			return _s("Training")
		for b in m.bosses:
			if is_instance_valid(b) and not b.dying:
				return _s("Boss", {"boss": b.boss_id, "planet": m.planet_type})
		return _s("Mission", {"planet": m.planet_type, "level": str(m.level_index)})
	for c in main.cine_layer.get_children():
		if c.is_queued_for_deletion():
			continue
		if c is TitleScreen:
			return _s("Title")
		if c is StarMap:
			return _s("StarMap")
		if c is Training:
			return _s("Training")
	match Game.chapter:
		"done":
			return _s("Ending")
		"hub":
			return _s("Hub", {"interval": str(maxi(1, int(Game.story.get("interval_count", 1))))})
		"academy", "briefing":
			return _s("Academy")
	return _s("Prologue") if main.world != null else _s("Title")


static func _s(token: String, extra: Dictionary = {}) -> Dictionary:
	var d := {"steam_display": "#Status_" + token}
	d.merge(extra)
	return d
