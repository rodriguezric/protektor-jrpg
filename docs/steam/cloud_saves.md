# Steam Cloud

The game uses Steam Auto-Cloud: Steam copies the save files itself, and the game has no cloud code.
Enter this on the partner site under **Application > Steam Cloud**, then publish.

- **Byte quota per user:** 1 MB. **Number of files allowed:** 16.
- **Enable cloud support for developers only:** on while testing, off at launch.

## Root path

| Field | Value |
|---|---|
| Root | `WinAppDataRoaming` |
| Subdirectory | `Godot/app_userdata/Protektor- Children of the Void` |
| Pattern | see below (one row each) |
| OS | All OSes |
| Recursive | No |

Patterns:

| Pattern | What it is |
|---|---|
| `protektor_slot_*.json` | the three save slots |
| `protektor_profile.json` | unlocks, upgrades, endings, Starbox scores |
| `protektor_achievements.json` | achievements and their counters |
| `protektor_settings.json` | volumes, text speed, language, controls, accessibility |

## Root override (Linux and Steam Deck)

| Field | Value |
|---|---|
| Original root | `WinAppDataRoaming` |
| OS | Linux + SteamOS |
| New root | `LinuxXdgDataHome` |
| Add/Replace path | `godot/app_userdata/Protektor- Children of the Void` |
| Replace path | Yes |

The folder is `Godot` on Windows and `godot` on Linux, which is why the path is replaced and not added to.
The hyphen is right: Godot swaps the colon in the game's name for one. Renaming the game in
`project.godot` would move everyone's saves.

## Left out on purpose

- `protektor_machine.json`: fullscreen, window size, VSync, frame cap. A Deck shouldn't inherit a desktop's.
- `*.bak` and `*.tmp`: each machine's own backup of the save before, and a save still being written.
- `logs/`.

## Demo

The demo keeps its saves in the same folder, so they carry over on the same computer. To carry them
between computers as well, set the demo's **Shared cloud APPID** to 6057630.

## Checking it

Save on one computer, quit, and wait for Steam to show the cloud as up to date. Then start the game on a
second computer: the slot, its place in the story, and the unlocks should match, with the window as that
computer had it. Steam's `logs/cloud_log.txt` names each file it syncs.
