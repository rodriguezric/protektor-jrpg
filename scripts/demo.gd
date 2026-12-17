class_name Demo
## The demo edition's rules (Build.is_demo()). One codebase: in the full game
## every check here says yes.
##
## The demo is the prologue, the academy (Terra Virex 1), the hub intervals
## after Terra Virex 1 and 2, and the Terra Virex 3 boss. Winning that is the
## cut-off: StoryHub plays DemoEnd instead of the next interval. Only Terra
## Virex can be deployed to (story and Free Missions); the hub rooms that open
## after three or more deployments stay sealed. Saves carry over: the full
## game continues from the interval after the boss.
##
## Store links for the end screen live in res://data/store.json; an empty URL
## hides its button, so no build ships a dead link.

const PLANET := "terra_virex"
const LEVELS := 3
const FULL_GAME_HINT := "Available in the full game."  # l10n


static func on() -> bool:
	return Build.is_demo()


static func allows_planet(p: String) -> bool:
	return not on() or p == PLANET


static func cut_reached() -> bool:
	## The Terra Virex boss has been beaten: the demo's story is over.
	return on() and Game.highest(PLANET) >= LEVELS


static func room_sealed(id: String) -> bool:
	## Hub rooms past the demo's reach.
	return on() and id in ["observation", "memorial", "rooftop"]


static func links() -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/store.json"))
	return d if d is Dictionary else {}


static func window_title() -> String:
	return str(ProjectSettings.get_setting("application/config/name", "")) + (" (Demo)" if on() else "")
