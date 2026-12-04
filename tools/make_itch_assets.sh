#!/bin/bash
# Build everything the itch.io page shows into tools/itch_assets/:
#   cover.png       630x500    the browse-grid cover
#   banner.png      960x240    the page header
#   background.png  1920x1080  behind the page
#   screenshot_1..5.png  1920x1080  demo moments, captions off
# The art comes from tools/make_branding.gd (headless). The screenshots are
# trailer moments from the autotest (PK_TEST=itchshot), so they need a
# display (WSLg is fine); the mission ones are bot play, so each run differs a
# little: look them over before uploading. Every shot is demo content only
# (Terra Virex, the prologue, the Commons). Page copy: docs/itch/page.md.
cd "$(dirname "$0")/.."
OUT=tools/itch_assets
mkdir -p "$OUT" && touch "$OUT/.gdignore"
godot --headless --path . -s tools/make_branding.gd 2>/dev/null | grep '^wrote' || exit 1
# on WSL, draw on the GPU instead of the CPU fallback
[ -e /dev/dxg ] && export GALLIUM_DRIVER=d3d12
abs=$(cd "$OUT" && pwd)
shot() {
	local name=$1; shift
	env PK_TEST=itchshot PK_OUT="$abs" PK_NAME="$name" "$@" \
		godot --rendering-driver opengl3 > "$abs/$name.log" 2>&1
	if [ ! -f "$abs/$name.png" ] || grep -q "SCRIPT ERROR" "$abs/$name.log"; then
		echo "screenshot $name failed (see $OUT/$name.log)" >&2
		exit 1
	fi
	rm -f "$abs/$name.log"
	echo "wrote $OUT/$name.png"
}
# 1: a Terra Virex 3 deployment, beam firing, shield turning
shot screenshot_1 PK_SEG=play PK_LEVEL=terra_virex_level_03 PK_WEAPON=beam PK_UP=max PK_LEN=90 PK_AT=70
# 2: the send-off parade in the prologue
shot screenshot_2 PK_SEG=parade PK_AT=3
# 3: the Pilot Commons between deployments, Hiro talking
shot screenshot_3 PK_SEG=hub PK_AT=4.8
# 4: home, the night before
shot screenshot_4 PK_SEG=home PK_AT=1.4
# 5: Terra Virex 3, a wave closing in on the shield
shot screenshot_5 PK_SEG=play PK_LEVEL=terra_virex_level_03 PK_WEAPON=beam PK_UP=max PK_LEN=90 PK_AT=50
