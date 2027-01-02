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
# Needs a display and about a minute per new clip. exports/ isn't in git.
set -e
cd "$(dirname "$0")/.."
TRAILER=${TRAILER:-$HOME/.claude/skills/trailer-creator/trailer.py}
[ -f "$TRAILER" ] || { echo "trailer-creator not found at $TRAILER (set TRAILER=...)" >&2; exit 1; }
OUT=exports/trailers/steam
mkdir -p "$OUT"
cp tools/trailers/steam.json "$OUT/edl.json"
python3 "$TRAILER" check "$OUT/edl.json"
[ "$1" = --check ] && exit 0
if [ "$1" != --gifs ]; then
	python3 "$TRAILER" build "$OUT/edl.json" ${1:+--recapture "$1"}
	# Steam asks for 5,000+ kbps; flat pixel art comes out of the cut at about half that
	ffmpeg -nostdin -v error -y -i "$OUT/trailer.mp4" -map 0 -c:v libx264 -preset medium -threads 4 \
		-b:v 12M -maxrate 20M -bufsize 24M -pix_fmt yuv420p -c:a copy -movflags +faststart "$OUT/trailer.tmp.mp4"
	mv "$OUT/trailer.tmp.mp4" "$OUT/trailer.mp4"
	echo "trailer.mp4: $(($(ffprobe -v error -show_entries format=bit_rate -of csv=p=0 "$OUT/trailer.mp4") / 1000)) kbps"
fi
# name, beat, seconds in, length
while read -r name beat from dur; do
	src="$OUT/clips/$beat/landscape.mp4"
	ffmpeg -nostdin -v error -y -ss "$from" -t "$dur" -i "$src" -vf \
		"fps=15,scale=320:180:flags=neighbor,scale=640:360:flags=neighbor,split[a][b];[a]palettegen=max_colors=128:stats_mode=diff[p];[b][p]paletteuse=dither=none:diff_mode=rectangle" \
		"$OUT/gif_$name.gif"
	echo "wrote $OUT/gif_$name.gif ($(du -k "$OUT/gif_$name.gif" | cut -f1) KB)"
done < <(grep -v '^#' tools/trailers/steam_gifs.txt)
