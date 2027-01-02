#!/bin/bash
# Build the Windows game for Steam and upload it, from Linux, with the
# Steamworks SDK's steamcmd.
#   tools/steam_upload.sh demo --check      build, and write the upload file; no Steam login
#   tools/steam_upload.sh demo --preview    log in and compare with Steam; uploads nothing
#   tools/steam_upload.sh demo              upload
#   tools/steam_upload.sh demo --branch beta   upload and set it live on that branch
# The first word is demo, full or playtest.
#
# An upload isn't public by itself: set it live on the app's Builds page.
# (Steam doesn't let a script do that for the default branch.)
#
# steamcmd asks for the password and the Steam Guard code itself; nothing here
# reads or keeps them. STEAM_BUILD_USER is the account name, asked for if unset.
# STEAM_SDK is the SDK's folder (default ~/gamedev/01_steamworks_sdk).
# App IDs: data/store.json. Depot IDs: tools/steam_depots.json.
# steamcmd is 32-bit: sudo apt install lib32gcc-s1
set -e
cd "$(dirname "$0")/.."
usage() { sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 1; }
what=$1; shift || usage
preview=0; check=0; branch=""
while [ $# -gt 0 ]; do
	case "$1" in
		--preview) preview=1 ;;
		--check) check=1 ;;
		--branch) branch=$2; shift; [ -n "$branch" ] || usage ;;
		*) usage ;;
	esac
	shift
done
case "$what" in
	full) key=steam_app_id; dir=exports/steam; flag="" ;;
	demo) key=steam_demo_app_id; dir=exports/steam_demo; flag=--demo ;;
	playtest) key=steam_playtest_app_id; dir=exports/steam_playtest; flag=--playtest ;;
	*) usage ;;
esac
if [ "$branch" = default ]; then
	echo "Steam only sets the default branch live from the Builds page." >&2; exit 1
fi
app=$(python3 -c "import json; print(json.load(open('data/store.json'))['$key'])")
depot=$(python3 -c "import json; print(json.load(open('tools/steam_depots.json'))['$what'])")
[ "$app" != 0 ] || { echo "No app ID yet: set $key in data/store.json." >&2; exit 1; }
[ "$depot" != 0 ] || { echo "No depot ID yet: set \"$what\" in tools/steam_depots.json." >&2; exit 1; }
SDK=${STEAM_SDK:-$HOME/gamedev/01_steamworks_sdk}
CMD="$SDK/tools/ContentBuilder/builder_linux/steamcmd.sh"
if [ $check = 0 ]; then
	[ -x "$CMD" ] || { echo "steamcmd not found at $CMD (set STEAM_SDK)." >&2; exit 1; }
	[ -e /lib/ld-linux.so.2 ] || { echo "steamcmd needs 32-bit libraries: sudo apt install lib32gcc-s1" >&2; exit 1; }
fi

# always a fresh build: the app ID is baked into it
./export_steam $flag windows

version=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
desc="$what v$version $(git rev-parse --short HEAD)"
[ -z "$(git status --porcelain --untracked-files=no)" ] || desc="$desc with uncommitted changes"
out="$PWD/exports/steam_upload/$what"
mkdir -p "$out/logs"
vdf="$out/app_build.vdf"
cat > "$vdf" <<VDF
"AppBuild"
{
	"AppID" "$app"
	"Desc" "$desc"
	"Preview" "$preview"
	"SetLive" "$branch"
	"ContentRoot" "$PWD/$dir/windows/"
	"BuildOutput" "$out/logs/"
	"Depots"
	{
		"$depot"
		{
			"FileMapping"
			{
				"LocalPath" "*"
				"DepotPath" "."
				"Recursive" "1"
			}
		}
	}
}
VDF
echo "App $app, depot $depot: $desc"
ls -l "$dir/windows" | awk 'NR > 1 { s = $9; for (i = 10; i <= NF; i++) s = s " " $i; printf "  %6.1f MB  %s\n", $5 / 1e6, s }'
if [ $check = 1 ]; then echo "Wrote $vdf; nothing sent."; exit 0; fi
user=$STEAM_BUILD_USER
[ -n "$user" ] || read -rp "Steam build account name: " user
"$CMD" +login "$user" +run_app_build "$vdf" +quit
if [ $preview = 1 ]; then echo "Preview finished; nothing was uploaded."
else echo "Uploaded. Set it live: https://partner.steamgames.com/apps/builds/$app"; fi
