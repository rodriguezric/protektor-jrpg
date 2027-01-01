#!/bin/bash
# Fetch the GodotSteam GDExtension (and the Steamworks library it ships with)
# into addons/godotsteam/, for the Steam builds. Does nothing if this version
# is already there; --force fetches it again.
#   tools/get_godotsteam.sh [--force]
#   GODOTSTEAM_ZIP=<file> tools/get_godotsteam.sh   use a copy already downloaded
# The version is pinned by commit and checked by hash. To move to a newer one,
# take the commit from https://godotengine.org/asset-library/asset/2445 and
# update VERSION, COMMIT and SHA256 together.
# Only 64-bit Windows and Linux are kept: the platforms ./export_steam builds
# (the Steam Deck runs the Linux one).
set -e
cd "$(dirname "$0")/.."
VERSION="4.24"
COMMIT="363010b702c34a454178c80ead87f45127608460"
SHA256="d21d7b7a85afedf3cc3294d27bdaf0748c1e70c50f443de4926dc5af04679d8c"
DIR="addons/godotsteam"
if [ "$1" != "--force" ] && [ "$(cat "$DIR/VERSION" 2>/dev/null)" = "$VERSION $COMMIT" ]; then
	exit 0
fi
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
echo "Fetching GodotSteam $VERSION ..."
if [ -n "$GODOTSTEAM_ZIP" ]; then
	cp "$GODOTSTEAM_ZIP" "$tmp/gs.zip"
else
	# give up on a stalled download (under 10 KB/s for 30 s) and try again
	curl -fsSL --connect-timeout 20 --speed-limit 10000 --speed-time 30 --retry 3 --retry-all-errors \
		-o "$tmp/gs.zip" "https://codeberg.org/godotsteam/godotsteam/archive/$COMMIT.zip"
fi
echo "$SHA256  $tmp/gs.zip" | sha256sum -c --quiet || { echo "GodotSteam download doesn't match its pinned hash; nothing installed." >&2; exit 1; }
unzip -q "$tmp/gs.zip" -d "$tmp"
src="$tmp/godotsteam/addons/godotsteam"
rm -rf "$DIR/win64" "$DIR/linux64"
cp -r "$src/win64" "$src/linux64" "$src/license.md" "$DIR/"
cat > "$DIR/godotsteam.gdextension" <<'GDE'
[configuration]
entry_symbol = "godotsteam_init"
compatibility_minimum = "4.4"

[libraries]
linux.debug.x86_64 = "res://addons/godotsteam/linux64/libgodotsteam.linux.template_debug.x86_64.so"
linux.release.x86_64 = "res://addons/godotsteam/linux64/libgodotsteam.linux.template_release.x86_64.so"
windows.debug.x86_64 = "res://addons/godotsteam/win64/libgodotsteam.windows.template_debug.x86_64.dll"
windows.release.x86_64 = "res://addons/godotsteam/win64/libgodotsteam.windows.template_release.x86_64.dll"

[dependencies]
linux.x86_64 = { "res://addons/godotsteam/linux64/libsteam_api.so": "" }
windows.x86_64 = { "res://addons/godotsteam/win64/steam_api64.dll": "" }
GDE
echo "$VERSION $COMMIT" > "$DIR/VERSION"
echo "GodotSteam $VERSION is in $DIR/"
