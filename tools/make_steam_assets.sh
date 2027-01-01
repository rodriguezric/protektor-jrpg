#!/bin/bash
# Build every graphic the Steam store and library ask for into
# tools/steam_assets/ (what goes where: docs/steam/store_assets.md):
#   the capsules, library art, logo, page background and icons, drawn by
#   tools/make_steam_art.gd;
#   screenshot_01..12.png, 1920x1080, from trailer moments (PK_TEST=itchshot).
#
#   tools/make_steam_assets.sh            everything
#   tools/make_steam_assets.sh art        only the drawn graphics
#   tools/make_steam_assets.sh 03 07      only these screenshots
#
# The screenshots need a display (WSLg is fine). They run at a fixed frame
# rate, three at once; the fights keep the busiest moment of a stretch. The fights are bot play, so look
# the pictures over before uploading. None shows an ending or a death.
cd "$(dirname "$0")/.."
OUT=tools/steam_assets
mkdir -p "$OUT" && touch "$OUT/.gdignore"
if [ $# -eq 0 ] || [ "$1" = art ]; then
	godot --headless --path . -s tools/make_steam_art.gd 2>/dev/null | grep '^wrote' || exit 1
	[ "$1" = art ] && exit 0
fi
[ -e /dev/dxg ] && export GALLIUM_DRIVER=d3d12
abs=$(cd "$OUT" && pwd)
logs=$(mktemp -d)
want=" $* "
failed=0
shot() {
	local n=$1; shift
	[ "$want" = "  " ] || [[ "$want" == *" $n "* ]] || return 0
	while [ "$(jobs -rp | wc -l)" -ge 3 ]; do wait -n; done
	(
		name=screenshot_$n
		env PK_TEST=itchshot PK_MUTE=1 PK_OUT="$logs" PK_NAME="$name" "$@" timeout 240 \
			godot --rendering-driver opengl3 --audio-driver Dummy --disable-vsync --fixed-fps 60 > "$logs/$name.log" 2>&1
		if [ ! -f "$logs/$name.png" ] || grep -q "SCRIPT ERROR" "$logs/$name.log"; then
			echo "$name failed:" >&2
			grep -A2 "ERROR" "$logs/$name.log" | head -6 >&2
			touch "$logs/failed"
		else
			mv "$logs/$name.png" "$abs/$name.png"
			echo "wrote $OUT/$name.png"
		fi
	) &
}
MAX="PK_WEAPON=beam PK_UP=max PK_LEN=140"
shot 01 PK_SEG=play PK_LEVEL=terra_virex_level_03 $MAX PK_AT=45 PK_BEST=30
shot 02 PK_SEG=boss PK_BOSS=boreal_colossus PK_AT=12 PK_BEST=25
shot 03 PK_SEG=hub PK_AT=4.8
shot 04 PK_SEG=boss PK_BOSS=solar_crucible PK_AT=14 PK_BEST=16
shot 05 PK_SEG=parade PK_AT=3
shot 06 PK_SEG=play PK_LEVEL=tempestris_level_02 PK_WEAPON=wave PK_UP=max PK_LEN=140 PK_AT=30 PK_BEST=30
shot 07 PK_SEG=stargaze PK_AT=14
shot 08 PK_SEG=choice PK_AT=12
shot 09 PK_SEG=starmap PK_AT=3
shot 10 PK_SEG=boss PK_BOSS=cyclarch PK_AT=12 PK_BEST=25
shot 11 PK_SEG=starbox PK_AT=14 PK_BEST=14
shot 12 PK_SEG=play PK_LEVEL=viscera_nova_level_02 PK_WEAPON=auto PK_UP=max PK_LEN=140 PK_AT=25 PK_BEST=20
wait
[ -e "$logs/failed" ] && failed=1
rm -rf "$logs"
exit $failed
