# GodotSteam

`tools/get_godotsteam.sh` downloads GodotSteam (MIT, https://codeberg.org/godotsteam/godotsteam) and
Valve's Steamworks library into this folder. Everything here except this file is gitignored: the
Steamworks library isn't open source, and this repository is public.

Only `./export_steam` needs it. Without it the game runs the same, just without Steam
(`scripts/steam_service.gd`).
