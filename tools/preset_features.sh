#!/bin/bash
# Set an export preset's custom feature tags in export_presets.cfg.
#   tools/preset_features.sh "<preset name>" "<tags>"     e.g. "Steam Windows Demo" "steam,demo"
# Exits 1 if the preset doesn't exist. export_presets.cfg is gitignored, so the
# export scripts call this on every build to keep the tags right. Which preset
# gets which tags is listed in scripts/build.gd.
cd "$(dirname "$0")/.."
preset="$1"; tags="$2"
[ -f export_presets.cfg ] && grep -q "^name=\"$preset\"\$" export_presets.cfg || exit 1
awk -v want="$preset" -v tags="$tags" '
	/^\[preset\.[0-9]+\]$/ { inp = 0 }
	$0 == "name=\"" want "\"" { inp = 1 }
	inp && /^custom_features=/ { print "custom_features=\"" tags "\""; inp = 0; next }
	{ print }
' export_presets.cfg > export_presets.cfg.tmp && mv export_presets.cfg.tmp export_presets.cfg
