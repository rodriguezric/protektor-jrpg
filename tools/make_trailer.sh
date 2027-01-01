#!/bin/bash
# Cut the Steam trailer and the GIFs for the store page's description:
#   exports/trailers/steam/trailer.mp4     1920x1080, 60 fps, with sound
#   exports/trailers/steam/gif_*.gif       640 wide, for "About this game"
#   exports/trailers/steam/sheet.png       16 frames, to look it over
#
#   tools/make_trailer.sh              build (clips already filmed are reused)
#   tools/make_trailer.sh --check      only print the timeline
#   tools/make_trailer.sh --gifs       only the GIFs, from clips already filmed
#   tools/make_trailer.sh hook,stars   film these beats again, then build
#
# The cut is tools/trailers/steam.json: edit the beats there. Filming and
# editing are the trailer-creator skill's (TRAILER points at its trailer.py).
# Leave the screen alone while it films: a mission pauses if another window takes
# the focus. Needs a display and about a minute per new clip. exports/ isn't in git.
set -e
cd "$(dirname "$0")/.."
TRAILER=${TRAILER:-$HOME/.claude/skills/trailer-creator/trailer.py}
[ -f "$TRAILER" ] || { echo "trailer-creator not found at $TRAILER (set TRAILER=...)" >&2; exit 1; }
OUT=exports/trailers/steam
mkdir -p "$OUT"
cp tools/trailers/steam.json "$OUT/edl.json"
python3 "$TRAILER" check "$OUT/edl.json"
[ "$1" = --check ] && exit 0
[ "$1" = --gifs ] || python3 "$TRAILER" build "$OUT/edl.json" ${1:+--recapture "$1"}
# name, beat, seconds in, length
while read -r name beat from dur; do
	src="$OUT/clips/$beat/landscape.mp4"
	ffmpeg -nostdin -v error -y -ss "$from" -t "$dur" -i "$src" -vf \
		"fps=15,scale=320:180:flags=neighbor,scale=640:360:flags=neighbor,split[a][b];[a]palettegen=max_colors=128:stats_mode=diff[p];[b][p]paletteuse=dither=none:diff_mode=rectangle" \
		"$OUT/gif_$name.gif"
	echo "wrote $OUT/gif_$name.gif ($(du -k "$OUT/gif_$name.gif" | cut -f1) KB)"
done < <(grep -v '^#' tools/trailers/steam_gifs.txt)
