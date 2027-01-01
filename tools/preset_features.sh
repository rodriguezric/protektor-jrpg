#!/bin/bash
# Set an export preset's custom feature tags in export_presets.cfg, and make
# sure its exclude_filter keeps the dev tools and old builds out of the pack
# (and, for demo presets, the content in tools/demo_exclude.txt).
#   tools/preset_features.sh "<preset name>" "<tags>"     e.g. "Steam Windows Demo" "steam,demo"
# Exits 1 if the preset doesn't exist. export_presets.cfg is gitignored, so the
# export scripts call this on every build to keep the presets right. Which
# preset gets which tags is listed in scripts/build.gd.
cd "$(dirname "$0")/.."
preset="$1"; tags="$2"
EXCLUDE="tools/* exports/* docs/* future_tickets/*"      # always left out of every pack
# only Steam builds carry the Steam files
if [[ ",$tags," != *",steam,"* ]]; then
	EXCLUDE="$EXCLUDE addons/godotsteam/* steam_appid.txt"
fi
# demo presets also leave out the content the demo can't reach
if [[ ",$tags," == *",demo,"* ]]; then
	EXCLUDE="$EXCLUDE $(grep -v '^#' tools/demo_exclude.txt | grep -v '^$' | tr '\n' ' ')"
fi
[ -f export_presets.cfg ] && grep -q "^name=\"$preset\"\$" export_presets.cfg || exit 1
awk -v want="$preset" -v tags="$tags" -v must="$EXCLUDE" '
	/^\[preset\.[0-9]+\]$/ { inp = 0 }
	$0 == "name=\"" want "\"" { inp = 1 }
	inp && /^custom_features=/ { print "custom_features=\"" tags "\""; next }
	inp && /^exclude_filter=/ {
		v = $0; sub(/^exclude_filter="/, "", v); sub(/"$/, "", v)
		n = split(must, m, " ")
		for (i = 1; i <= n; i++) {
			if (index(", " v ",", ", " m[i] ",") == 0) v = (v == "" ? m[i] : v ", " m[i])
		}
		print "exclude_filter=\"" v "\""; next
	}
	{ print }
' export_presets.cfg > export_presets.cfg.tmp && mv export_presets.cfg.tmp export_presets.cfg
