class_name Access
## Accessibility settings (Options > Accessibility), read by the code they
## change. All live in Game.settings and take effect at once.
##
##   shake          Off / Low / Full screen shake
##   flashes        Full / Reduced: screen and arena flashes at about a third,
##                  no HUD glitch jitter or blinking
##   run_toggle     run is held (default) or toggled with one press
##                  (keyboard and pad; touch keeps push-far-to-run)
##   auto_advance   dialog pages move on by themselves after a reading pause
##                  (choices still wait for you)
##   colour_assist  enemy shots drawn bright yellow with a dark rim, armor
##                  integrity cells orange with a light edge, so neither
##                  depends on telling dark violet or red from the background
##   assist         deployments: half damage, threats at 80% speed. Story,
##                  world and ending achievements still unlock; the combat
##                  ones (aim, block and flawless streaks) don't while it's on,
##                  since they measure doing it unassisted. Their progress doesn't bank either
##                  (Achievements skips the combat stats).
##
## Instant text is the "Instant" text speed. A larger dialog font was
## considered and left out: the 10 px pixel font at twice the size leaves
## room for one and a half lines in the 320x180 dialog box.

const SHAKES := ["Off", "Low", "Full"]  # l10n
const FLASHES := ["Full", "Reduced"]  # l10n
const DEFAULTS := {"shake": 2, "flashes": 0, "run_toggle": false, "auto_advance": false,
	"colour_assist": false, "assist": false}


static func clean_settings(s: Dictionary) -> void:
	for k in DEFAULTS:
		if not s.has(k):
			s[k] = DEFAULTS[k]
	s.shake = clampi(int(s.shake), 0, SHAKES.size() - 1)
	s.flashes = clampi(int(s.flashes), 0, FLASHES.size() - 1)
	for k in ["run_toggle", "auto_advance", "colour_assist", "assist"]:
		s[k] = bool(s[k])


static func _s(k: String):
	return Game.settings.get(k, DEFAULTS[k])


static func shake_k() -> float:
	## Multiplies every screen shake: 0, 0.4 or 1.
	return [0.0, 0.4, 1.0][int(_s("shake"))]


static func flash_k() -> float:
	## Multiplies the opacity of full-screen and arena flashes.
	return 1.0 if int(_s("flashes")) == 0 else 0.35


static func glitches() -> bool:
	## HUD jitter, blinking and glitch effects.
	return int(_s("flashes")) == 0


## Toggle run: whether you're running right now. Kept here, not on the
## World, so it survives map changes; reset when the option changes.
static var running_on := false


static func run_toggle() -> bool:
	return bool(_s("run_toggle"))


static func auto_advance() -> bool:
	return bool(_s("auto_advance"))


static func reading_pause(text: String) -> float:
	## How long an auto-advanced page stays up.
	return clampf(1.2 + text.length() * 0.045, 1.6, 6.0)


static func colour_assist() -> bool:
	return bool(_s("colour_assist"))


static func assist() -> bool:
	return bool(_s("assist"))


static func damage_k() -> float:
	return 0.5 if assist() else 1.0


static func pace_k() -> float:
	return 0.8 if assist() else 1.0


static func blocks_achievement(id: String) -> bool:
	## Combat achievements stay locked while assist is on.
	if not assist():
		return false
	return Achievements.find(id).get("cat", "") == "combat"
