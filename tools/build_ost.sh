#!/bin/bash
# Build the soundtrack for a Steam soundtrack app into exports/soundtrack/:
#   mp3/01 - Protektor.mp3 ...   the MP3 depot, tagged, cover inside
#   cover.png                    the album cover, 1200x1200
#   tracklist.txt                number, title, length: what Steamworks asks for
# Songs, order and titles: data/soundtrack.json. Suno songs are copied without
# re-encoding; the Starbox songs (.ogg) are encoded to MP3. There is no
# lossless depot: no lossless files are in the project.
# Read "Selling the soundtrack" in docs/steam/soundtrack.md before uploading.
set -e
cd "$(dirname "$0")/.."
OUT=exports/soundtrack
mkdir -p "$OUT/mp3"; touch exports/.gdignore
rm -f "$OUT"/mp3/*.mp3
godot --headless --path . -s tools/make_ost_cover.gd -- "$PWD/$OUT/cover.png" > /dev/null 2>&1
[ -f "$OUT/cover.png" ] || { echo "the cover wasn't drawn" >&2; exit 1; }
python3 - "$OUT" <<'PY'
import json, re, subprocess, sys
out = sys.argv[1]
d = json.load(open("data/soundtrack.json"))
n = len(d["tracks"])
rows = []
for i, t in enumerate(d["tracks"], 1):
    dst = "%s/mp3/%02d - %s.mp3" % (out, i, re.sub(r'[\\/:*?"<>|]', "", t["title"]))
    codec = ["-c:a", "copy"] if t["file"].endswith(".mp3") else ["-c:a", "libmp3lame", "-b:a", "256k"]
    tags = {"title": t["title"], "artist": d["artist"], "album_artist": d["artist"],
            "album": "Protektor: Children of the Void (Original Soundtrack)", "track": "%d/%d" % (i, n), "genre": "Soundtrack"}
    if t["by"] == "suno":
        tags["comment"] = d["credit"]
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", "music/" + t["file"], "-i", out + "/cover.png",
        "-map", "0:a", "-map", "1:v", "-map_metadata", "-1", *codec, "-c:v", "mjpeg", "-q:v", "3", "-disposition:v", "attached_pic",
        "-id3v2_version", "3", *[x for k, v in tags.items() for x in ("-metadata", "%s=%s" % (k, v))], dst], check=True)
    s = float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", dst]))
    rows.append("%02d  %-28s %d:%02d" % (i, t["title"], s // 60, s % 60))
open(out + "/tracklist.txt", "w").write("\n".join(rows) + "\n")
print("wrote %d songs, cover.png and tracklist.txt to %s" % (n, out))
PY
