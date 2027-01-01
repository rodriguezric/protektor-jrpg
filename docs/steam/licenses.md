# What the game is built on, and the rights to it

Players see this in **Title > Credits**, then Right for the full licenses.

| What | License | Where it's credited |
|---|---|---|
| Godot Engine and its libraries | MIT, and the licenses it lists | Credits, and Licenses (read from the engine, so it always matches the build) |
| GodotSteam | MIT | Steam builds only: Credits and Licenses (`data/licenses.json`) |
| Steamworks SDK (the `steam_api` library) | Valve's SDK agreement. Ships with Steam builds only, and isn't in the public repository. | Licenses, Steam builds only |
| Fusion Pixel Font (Chinese, Japanese, Korean letters) | SIL OFL 1.1 | Credits and Licenses (read from `data/fonts`) |
| Soundtrack: 21 `.mp3` files in `music/` | Generated with Suno | Credits: "Music created with Suno", with the song titles from `data/soundtrack.json` |
| Starbox music: 5 `music/starbox_*.ogg` | Written for the game (`.chipwave` sources beside them) | Credits |
| Pixel font, graphics, and sound effects made in code | The game's own | |

## Music rights

Every Suno file carries a "made with suno" tag. The developer confirmed on 2026-12-04 that all of them
were made on a paid Suno plan that allows commercial use. Keep the invoices covering those months,
in case Steam or anyone else asks. They don't belong in this repository.

Suno's current terms add two conditions, on downloads and remixes. They're still to be checked: see `soundtrack.md`.

The short drone `low_sync_hum.mp3` is also from Suno, but isn't listed as a song.

## Still to confirm

Nothing in the files or the history says where these four came from. Each needs a source and a
license that allows selling the game, or a replacement, before release:

| File | Heard |
|---|---|
| `music/mellow_loop.wav` | At home |
| `music/mission_complete.ogg` | Winning a mission |
| `sfx/gasp.ogg` | Gasps in Academy scenes |
| `sfx/shield_up.wav` | The Protektor forming before a mission |

## Steam's AI question

The content survey asks about AI-generated content. The soundtrack counts as **pre-generated**.
