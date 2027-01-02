# Steam graphics

Everything is in `tools/steam_assets/`. Rebuild it with `tools/make_steam_assets.sh`
(`art` for only the drawn graphics, or numbers such as `03 07` for only those screenshots).

## Store page: Steamworks > Store Page > Graphical Assets

| Steam's name | File | Size |
|---|---|---|
| Header Capsule | `header_capsule.png` | 920 x 430 |
| Small Capsule | `small_capsule.png` | 462 x 174 |
| Main Capsule | `main_capsule.png` | 1232 x 706 |
| Vertical Capsule | `vertical_capsule.png` | 748 x 896 |
| Page Background (optional) | `page_background.png` | 1438 x 810 |
| Screenshots | `screenshot_01.png` to `screenshot_12.png` | 1920 x 1080 |

Tick "suitable for all ages" on every screenshot: Steam needs at least four. None of them shows
an ending or a death.

## Library: Steamworks > Store Page > Library Assets

| Steam's name | File | Size |
|---|---|---|
| Library Capsule | `library_capsule.png` | 600 x 900 |
| Library Header | `header_capsule.png` | 920 x 430 |
| Library Hero (no words on it) | `library_hero.png` | 3840 x 1240 |
| Library Logo (transparent) | `library_logo.png` | 1280 x 720 |

Place the logo at the **lower left** of the hero: that side is empty sky.

## Icons: Steamworks > Community and Installation

| Steam's name | File | Size |
|---|---|---|
| App Icon | `community_icon.jpg` | 184 x 184 |
| Shortcut Icon (upload this one first) | `client_icon.ico` | 16 to 256 |

Achievement icons are in `achievements/` (see `achievements.md`).

## Rules to remember

- Capsules may only carry the game's name and art: no quotes, awards, prices or "out now".
- The demo and a playtest use the same graphics, with their own label added by Steam.
