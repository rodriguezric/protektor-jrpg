#!/bin/bash
# Rebuild the website's generated files from the game: sprites, scenes, sounds,
# the pixel font, screenshots and music. Run after the game's art changes.
# Needs godot, ffmpeg and python3 with fonttools (PYTHON=... picks another one).
cd "$(dirname "$0")/../.." || exit 1
log=$(godot --headless --path . -s website/tools/export_art.gd 2>&1)
echo "$log" | grep '^atlas'
if echo "$log" | grep -q "SCRIPT ERROR\|Parse Error"; then echo "$log" >&2; exit 1; fi
"${PYTHON:-python3}" website/tools/build_font.py || exit 1
A=website/assets
mkdir -p $A/shots $A/music
# the itch screenshots are 6x the game's 320x180: take them back to 960 wide
for i in 1 2 3 4 5; do
	ffmpeg -v error -y -threads 2 -i tools/itch_assets/screenshot_$i.png -vf scale=960:540:flags=neighbor $A/shots/$i.png || exit 1
done
for m in title academy_battle; do
	ffmpeg -v error -y -threads 2 -i music/$m.mp3 -map 0:a -map_metadata -1 -b:a 96k $A/music/$m.mp3 || exit 1
done
cp icon.png $A/icon.png
du -sh website
