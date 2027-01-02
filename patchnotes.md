# Patch Notes

## 2027-01-01 01:41 EST — `bugfix_hud_threat_waves_label_clipped` (v0.99.0, no version change)

The mission panel's wave label no longer runs into its frame.

- "THREAT WAVES" is now "WAVES", which fits its box like the labels around it. The Chinese label is the same as before.
- Six Steam screenshots and the trailer's fight scenes were made again with the new label. The trailer is also encoded at a higher bitrate, as Steam asks.
- Filming a clip no longer freezes when another window takes the focus (`Display.focus_changed`, development only).
- Steam system requirements, checked against the Windows build: `docs/steam/store_page.md`.
- The demo's end screen now has its "Wishlist on Steam" button (`steam_store_url` in `data/store.json`), and the demo has its own Steam app ID.
- `tools/steam_upload.sh demo|full|playtest` builds the Windows version and uploads it to Steam from Linux. `--check` and `--preview` send nothing. Only Windows goes to Steam for now.

## 2026-12-31 23:55 EST — `feature_soundtrack_dlc` (v0.99.0, no version change)

A Music Room, and the soundtrack ready to release.

- **Music Room:** after you reach any ending, it appears on the title menu. It plays all 24 songs, with their titles and the Suno credit, by keyboard, gamepad or touch.
- `tools/build_ost.sh` makes the release: 24 tagged MP3s in order, a cover and a track list, in `exports/soundtrack/` (not in git).
- **Don't release it yet:** the rights aren't fully confirmed. Suno's current terms need each song to have been downloaded on a paid plan, and don't allow selling remixes. The two checks left are in `docs/steam/soundtrack.md`.
- Code: `scripts/music_room.gd`; the title menu now goes by row names, not positions. Tests: `PK_TEST=musicroom`.
- The new lines aren't translated into Chinese yet.

## 2026-12-31 23:54 EST — `feature_steam_playtest_and_feedback` (v0.99.0, no version change)

Report a problem from inside the game, and a Steam Playtest build.

- **Feedback** is in both pause menus. Picking it copies your version, where you are and the end of the game's log; confirm opens the place to paste it (Steam discussions, the itch.io page or the site). Computer user names, Steam names and pilot names are taken out. The game sends nothing itself.
- **Add my progress** in the same window is off by default. Turned on, it adds one line with your chapter and missions won.
- `./export_steam --playtest` builds the Steam Playtest edition for Windows and Linux. It needs its own app ID in `data/store.json` (`steam_playtest_app_id`) before Steam features work in it. Steps are in `docs/steam/playtest.md`.
- Code: `scripts/feedback.gd`, `Build.is_playtest()`. Tests: `PK_TEST=feedback`.
- The new lines aren't translated into Chinese yet.
- **Not checked:** opening the discussions in the real Steam overlay.

## 2026-12-31 23:52 EST — `feature_store_page_copy` (v0.99.0, no version change)

Text for the Steam store page.

- `docs/steam/store_page.md` has every field ready to paste: short and long descriptions, tags, languages, controller support, system requirements, mature content answers, the AI disclosure and the demo's own page.
- Lines marked **Your call** need a decision before publishing: price, release date, the AI disclosure wording, and the Chinese translation.
- System requirements are estimates. Memory and disk use were measured on one laptop; no low-end computer was tested.
- Nothing in the game changes.

## 2026-12-31 23:51 EST — `feature_steam_trailer_capture` (v0.99.0, no version change)

One command cuts the Steam trailer.

- `tools/make_trailer.sh` films the scenes and cuts a 48-second 1920x1080 trailer with sound, plus four GIFs for the store description, into `exports/trailers/steam/` (not in git). It opens on a boss fight, tells how a pilot is drafted, and ends on "Wishlist on Steam". No ending or death is shown.
- The cut is a shot list, `tools/trailers/steam.json`, so scenes can be changed or filmed again one at a time. It uses the trailer-creator skill.
- Nothing in the game changes.

## 2026-12-31 23:36 EST — `feature_steam_store_assets` (v0.99.0, no version change)

Graphics for the Steam store page and library.

- `tools/make_steam_assets.sh` builds everything into `tools/steam_assets/` at Steam's exact sizes: capsules, library art, transparent logo, page background, icons and twelve 1920x1080 screenshots. The title stays readable with the small capsule shrunk to 120 pixels wide.
- The pictures are drawn by the game's own art code (`tools/make_steam_art.gd`): Terra Virex, a Protektor, and the four children. Where each file goes on Steam is in `docs/steam/store_assets.md`.
- Screenshots are real moments from missions, bosses and the story, with no ending or death shown. Fights keep the busiest moment of a stretch (`PK_BEST`). New capture scenes: `boss`, `stargaze`, `choice`, `starbox`.
- Nothing in the game changes.

## 2026-12-31 23:26 EST — `feature_credits_and_licenses` (v0.99.0, no version change)

A credits roll and a licenses page.

- **Credits** play after every ending, and can be opened from the title menu. Hold confirm to roll faster; back skips. They cover the studio, the soundtrack with its song titles (music created with Suno), and the tools the game is made with.
- **Licenses:** press Right in the credits, or tap the bottom line on a phone, to read the full notices for the engine, its libraries and the font. Steam builds list GodotSteam and Steamworks too.
- Code: `CreditsScreen`, `LicensesScreen`, `main.credits()`. Song titles are in `data/soundtrack.json`, extra notices in `data/licenses.json`. Sources and rights are in `docs/steam/licenses.md`. Tests: `PK_TEST=credits` (`PK_PART=title` or `ending`).
- **Before release:** two music files and two sounds have no recorded source (`mellow_loop.wav`, `mission_complete.ogg`, `gasp.ogg`, `shield_up.wav`). They're listed in `docs/steam/licenses.md`.
- The new lines aren't translated into Chinese yet.

## 2026-12-31 23:22 EST — `feature_steam_deck_ready` (v0.99.0, no version change)

Ready for the Steam Deck.

- **On a Steam Deck:** the game starts fullscreen and shows Deck buttons from the first screen. Naming your pilot opens Steam's keyboard, and backing out of it leaves the letter grid. The trackpad no longer switches prompts to keyboard keys.
- **After sleep:** if the computer wakes from sleep during a mission, the pause menu opens instead of dropping you straight back into the fight. This works on any desktop or laptop with pausing in the background turned on, which is the default.
- Code: `Build.on_deck()` (dev: `PK_DECK=1`), `Display.watch_sleep()`, `SteamService.ask_text()`. Valve's checklist, and what still needs a real Deck, is in `docs/steam/deck.md`.
- `PK_TEST=steam` can run in parts: `PK_PART=saves`, `ranks` or `deck`.
- **Not checked:** on an actual Steam Deck.

## 2026-12-31 23:19 EST — `feature_steam_leaderboards` (v0.99.0, no version change)

Steam leaderboards for every mission.

- **On Steam:** winning a mission shows a ranking beside the results: your place, your friends' scores, and the top of the world. Up and Down switch between the two lists. There's also a board for your total across all missions. If Steam doesn't answer, the results work as usual and your best score goes up the next time you win that mission.
- Missions flown with Assist on, training drills and the demo aren't ranked. Without Steam, the results screen hasn't changed.
- Code: `SteamService.submit_score()` and `RankPanel` (`scripts/rank_panel.gd`); `Game.record_best()` keeps each mission's best in the profile. Boards, score details and limits are in `docs/steam/leaderboards.md`. Tests are in `PK_TEST=steam`, with screenshots.
- **Not checked:** real boards on Steam.

## 2026-12-31 23:15 EST — `feature_steam_rich_presence` (v0.99.0, no version change)

Steam friends can see what you're up to.

- **On Steam:** your status in the friends list follows the game: "Defending Terra Virex, level 2", "Fighting the Aegis Relay on Terra Virex", "Playing DUEL STRIDERS on the Starbox", and so on. Endings are never named.
- Code: `RichPresence` (`scripts/rich_presence.gd`) reads the state off whatever is on screen, and `SteamService.update_presence()` checks it once a second and sends changes. `tools/export_rich_presence.gd` writes `docs/steam/rich_presence.vdf`, in English and draft Chinese, to upload at Steamworks under Community > Rich Presence Localization.
- Tests in `PK_TEST=steam` check the full wording of every kind of status.
- **Not checked:** how it looks in a real friends list. The file has to be uploaded and published first.

## 2026-12-31 23:14 EST — `feature_steam_cloud_saves` (v0.99.0, no version change)

Saves are safer everywhere, and ready for Steam Cloud.

- **Safer saves:** a save is written in full before it replaces the old one, and the previous save is kept as a backup. If a save file is damaged or missing, the game loads the backup instead of showing an empty slot.
- **On Steam:** saves, unlocks, achievements and options can follow you between computers. Window size, fullscreen, VSync and the frame cap stay with each computer, so a Steam Deck never takes on a desktop's window.
- Code: `Game._write` / `Game._read` handle every save file; `user://protektor_machine.json` holds the settings that belong to one computer, and older settings files still load. What to enter in Steamworks is in `docs/steam/cloud_saves.md`. Tests are in `PK_TEST=steam`.
- **Not checked:** an actual sync between two computers, which needs the Steamworks settings published.

## 2026-12-31 23:12 EST — `feature_steam_achievements` (v0.99.0, no version change)

All 66 achievements are ready for Steam.

- **On Steam:** earning an achievement in the game unlocks it on Steam too. Anything earned earlier or offline, or carried over from the demo, is sent the next time the game starts. Counters such as shot streaks and flawless missions show their progress.
- Code: `SteamService.sync_achievements()`, called when progress is loaded and saved. `tools/export_steam_achievements.gd` writes the 132 icons, text and stats to enter on the partner site (`tools/steam_assets/achievements/`); the steps are in `docs/steam/achievements.md`.
- `PK_TEST=steam` also checks that every achievement can be earned.
- **Not checked:** the real Steam pop-up. The achievements have to be entered and published on the partner site first.

## 2026-12-31 23:11 EST — `feature_steamworks_integration` (v0.99.0, no version change)

Groundwork for the Steam version. Nothing changes in the other builds.

- **On Steam:** opening the Steam overlay pauses the game, and closing it during a mission brings up the pause menu. A new pilot's name starts as your Steam name, cut down to what the registry can spell.
- Without Steam (client closed, Android, web, itch, the site) the game plays exactly as before.
- Code: new autoload `SteamService` (`scripts/steam_service.gd`); app ID 6057630 in `data/store.json`; `Display.overlay_changed`. `tools/get_godotsteam.sh` fetches the pinned GodotSteam 4.24 plug-in, which isn't committed, and `./export_steam` runs it. `tools/preset_features.sh` keeps Steam files out of every other preset, and the ticket JSON and docs out of all of them. Test: `PK_TEST=steam`, against `tools/fake_steam.gd`.
- **Not checked:** the real overlay and a real Steam login, which need the Steam client. The demo's own app ID isn't set yet, so the Steam demo runs without Steam features.

## 2026-12-30 16:48 EST — `feature_cross_traffic_terra_virex` (v0.99.0)

Not everything flies at you any more. Terra Virex's three missions now have threats that cross the sky and never close in.

- **Asteroid belts.** Big, cold grey rocks drift past the planet in a line. They never hit you, but they stop every shot, yours and the enemy's, so ships use them as cover. Shoot through the gaps. The Beam Shot goes straight through them.
- **Rocks that look like rocks.** Belts mix big and small asteroids, lumpy and cratered, with loose rubble around them and a motion-blur trail behind. Incoming asteroids get the same uneven shapes, and every asteroid now turns the full way round while it's on screen.
- **Virex Corsairs.** A new gunboat that crosses at long range, or patrols back and forth, firing as it goes. Its turret stays on the planet and glows green before a shot. Lead your shots, or turn your back and block. One that gets away scores nothing.
- **Aim help.** Keyboard and stick aim now leads a ship that is flying past.
- **How they arrive.** Mission 1 shows each on its own, mission 2 pairs them with rocks to block and Corsairs hiding behind a belt, mission 3 layers them. Mission lengths, the Relay Sentinel and the Aegis Relay haven't changed.
- Code: `behavior_type` `flyby` in `Threat` (`is_passing`, `is_cover`, `lead_point`), spawn side `pass` and `Mission.covered()`; base enemies `asteroid_drift` and `strafer_drone`, with Terra Virex versions in `data/enemy_rosters.json`; `belt`, `belt_cover`, `strafers`, `convoy` and `crossfire` in `tools/build_levels.py`. All of it works on any planet. Rocks are drawn by `ArtMission.meteor()` (`HAZARD_FRAMES` steps a turn), the trail is `Threat.BLUR_SHADER`, and belt sizes are `CLUMPS` in `build_levels.py`. Tests: `PK_TEST=traffic`; `levelcheck` now really runs at `PK_SPEED` and takes `PK_FROM=<seconds>`.

## 2026-12-28 15:13 EST — `bugfix_relay_sentinel_off_theme` (v0.98.1)

The Relay Sentinel, the mini-boss of Terra Virex level 2, now looks like part of the Virex fleet and hints at the Aegis Relay in level 3. It used to be a plain blue ball with a big red eye.

- **A relay escort ship.** A small armoured gunmetal ship with a signal dish on its prow, swept slate wings, green running lights and twin green engines. Its prow stays on the planet all the way round its orbit.
- **Block to expose.** Two shutters cover the reactor core. Block a shot and they slide apart over a blazing green core, instead of an eye opening.
- **Green pulses.** It fires the same signal pulses as the Aegis Relay, and its dish lights up green just before a shot. Colour assist still turns them yellow.
- The fight is the same: health, size, attack timing and shot speeds haven't changed.
- Code: `ArtEnemyTerra.escort()` and `Art.escort()`; the `escort` art shape in `Boss`; `shot_max_speed` in `data/bosses.json` lifts the 190 speed cap on styled shots for one boss (this one keeps its 200 and 220). Autotest: `PK_TEST=shipsheet` draws escort bosses, and `PK_TEST=bosscheck` takes `PK_ASSIST=1`.

## 2026-12-25 07:05 EST — `feature_story_guided_orientation` (v0.98.0)

The calibration drill before the badge is now a guided orientation. It used to open the full training module list before anyone had explained the rules.

- **Six short lessons:** aim, block rocks with the shield at your back, shoot drones, do both at once, beat a charger to its strike, and catch a tank's shot on the shield. Each one moves on once you've done it, in about 40 seconds altogether.
- **Help while you play:** the Instructor explains each lesson on the comms and gives a hint after a hit. A marker by the planet shows where to face and turns yellow when you're on it. The control you need is shown at the bottom, for keyboard, gamepad or touch.
- **No penalty:** hits in a lesson cost no integrity, and "Leave the sim pod" in the pause menu takes you back to the story. The orientation pays no credits.
- The full training modules are unchanged in the Commons sim pod and the training gym.
- Code: new `scripts/orientation.gd` (`Orientation`, run by a training `Mission` through `Mission.lessons`), `Main.orientation()`, `Threat.steady` (keeps moving and firing through hits). Autotest: `PK_TEST=orientation` with `PK_MODE=idle|leave|story`.
- **Not done:** the new lines aren't in the Chinese draft yet, so they show in English until the next translation pass.

## 2026-12-17 11:23 EST — `feature_translation_pipeline` (v0.97.0)

The game now has a full Simplified Chinese draft: choose 简体中文 in Options > Language. The translation was drafted with AI (Claude) from a glossary and a style guide, and native speakers haven't reviewed it yet.

- **Chinese draft.** All 2,096 strings in `locale/zh_CN.po` are drafted. Every line carries a `# draft:` comment until a person reviews it, and the CJK font subset grows to 1,740 characters (107 KB).
- **Glossary** (`docs/localization/glossary.csv`). Fixed Chinese and Korean terms for the pilots, planets, bosses, places, the Protektor, sync and integrity. A do-not-translate list covers the studio and store names and key names.
- **Style guide** (`docs/localization/style.md`). Tone, a voice note per character (narrator, Pala, Hiro, Midas, the instructors, the parents, the TV shows), the gender-neutral player, and punctuation rules for Chinese and Korean.
- **`tools/translate_draft.py <locale>`.** Drafts only the empty and fuzzy entries, batched by source file in order, with the translated lines of the same file sent as context. Each string carries its speaker, mood, width budget and glossary terms; fuzzy entries send their old translation as a hint. Each draft is checked, and a failure is sent back once. A draft that still fails is kept as fuzzy (the game shows English for it) with a `# draft-check:` note. The .po is saved after every batch, and the font subset is rebuilt at the end. Backends: the Anthropic SDK (`--backend api`) or the Claude Code CLI (`--backend claude`).
- **`l10n.py check`** now also fails on a glossary term translated inconsistently and on English words left in a non-Latin translation (exceptions: `# glossary-ok` / `# english-ok`). New: `l10n.py glossary [-v]` lists where each term is used. `translate_draft.py` also turns away characters the pixel font lacks, and `--recheck` redrafts translations that fail today's checks.
- The crash screen's version line is no longer picked up as text to translate (`crash_guard.gd`). The autotest `lang` scenario now checks that zh_CN is translated and that every character it uses has a glyph.

## 2026-12-17 09:54 EST — `feature_cjk_font_support` (v0.96.0)

The game can now draw Chinese, Japanese and Korean: a pixel CJK font sits behind the hand-drawn PixFont, and text breaks between characters. English looks the same.

- **CJK font:** CJK text is drawn in Fusion Pixel Font 10px by TakWolf (SIL OFL 1.1). Latin text stays in PixFont. Its hanzi and hangul are 9×9 on PixFont's 10px line, so every menu, list and box keeps its spacing. No antialiasing, integer scaling only, like PixFont. The language list names Chinese in its own script (简体中文).
- **Line breaking:** all text wrapped in code now goes through one `Art.wrap()`: dialog pages, mission comms, TV captions and achievement cards. It breaks at spaces or between any two CJK characters, and keeps closing punctuation (。，！？）) off the start of a line and opening punctuation off the end of one. The dialog typewriter pauses on 。！？ and ，、；： like it does on . and ,. Lines packed tighter than 10px (achievement card names, the mission planet name) use full spacing for CJK. A CJK planet name wraps inside its HUD box instead of splitting at spaces.
- **Small exports:** new `tools/subset_fonts.py` keeps only the characters the game uses: the CJK translations in `locale/*.po`, CJK punctuation, the language names and the test languages' characters. It writes `data/fonts/cjk_<variant>.json` with the copyright and full licence inside. It runs in every export script. Today the font adds 20 KB; a full Chinese translation (~3,500 characters) would add about 250 KB. `l10n.py check` now reports any translated character missing from the font (it would show as a box).
- **New test languages (debug only):** **CJK (test)** turns every string into common hanzi about as wide as Chinese, with no spaces and full-width punctuation. **Hangul (test)** turns it into syllables between spaces. Use them to check the font, line breaking and box sizes.
- Code: `PixFont.build_cjk()` / `cjk_fallbacks()`; `Lang.apply()` sets `Art.font.fallbacks`; `Art.wrap()`, `Art.raw_width()`, `Art.is_cjk()`, `Art.has_cjk()`. `docs/localization/README.md` gains a fonts and line-breaking section, and `data/fonts/README.md` credits the font.
- Checked under CJK: 22 UI screens, the prologue, Midas' breakdown comms, a TV broadcast and the residential wing. There were no boxes, wrapping happens between characters, no line starts with 。, and no list loses its 10px rows. The same 22 UI screens were also checked under Hangul. `lang` 16/16 (now with the CJK font, wrapping and both test languages) and `padplay` 24/24 pass. English screens are unchanged.
- **Not done:** the 12px size the card suggested. Its 11px glyphs don't fit the game's 10px rows, so every list and menu would need re-spacing. The 10px font is the same family's UI size. If dialog should get bigger text later, the dialog box alone could use the 12px font. Rows look tight with hangul (a 1px gap, as with hanzi). Korean isn't a target language yet. There is no in-game credits screen to name the font on; the credit lives in `data/fonts/README.md` and inside the font file.

## 2026-12-17 08:52 EST — `feature_l10n_dialog_strings` (v0.95.0)

Story dialog, NPC talk, pilot comms and TV broadcasts are now ready for translation. Nothing changes in English.

- **Translated where shown:** `Dialog.say/ask` translate each line before wrapping, so typing speed, page breaks and auto-advance timing follow the translated text. Story scripts keep their plain English. Speaker names are translated in `Story.speaker()` (the actor ids stay English). The player's name is never translated: the dialog's name and text Labels are `Lang.raw`. Pilot comms translate in `_comms` before wrapping. The comms name plate shows translated SYSTEM/HELION and pilot names. The TV caption band (`TvStage.say`) translates its line and speaker.
- **Wrapped lines translate first:** thought lines get their ( ) after translation, and overheard lines use a new `Story.say_quoted()`, which translates and then adds the quotes. Lines whose text is already translated pass `{"raw": true}`.
- **No more sentences built from fragments:** the dorm-door knock is two whole sentences, one picked by the condition. The sealed-door, pilot-roster, badge-warm, memorial-wall, save-overwrite, TV bulletin and "back after this" lines, and the ending's SYNCHRONIZATION counter and "Endings seen", are now `tr()` templates with the name or number filled in afterwards.
- **Extraction:** `tools/l10n.py extract` now takes every text literal in the story and TV scripts (`story*.gd`, `tv_serial.gd`, `tv_shows.gd`, see STORY_SCRIPTS), so lines kept in local arrays, picked at run time and in title cards are found without markers. Ids, debug output and string tests are left out. Midas' breakdown lines, Hiro's late-game comms and the mission pause menu are marked `# l10n`. The building's stairwell and hall signs (`"text"` in building.gd) are extracted too. The catalog grew from 1,897 to 2,098 strings (zh_CN.po merged, `check` clean).
- Checked under Pseudo: in the prologue, academy, Midas' breakdown comms, the residential wing and hub talk, a TV broadcast and the ending, every line of story, speaker name, comms and TV caption shows bracketed. The only plain text is the player's name and channel numbers. `pilotcomms` and `npctalk` print every data line with no errors. `lang` 13/13 and `padplay` 24/24 pass in English. **Not done:** CJK line breaking (dialog/comms/TV wrap only at spaces) and box sizes are for feature cjk_font_support. No translations are written yet (feature translation_pipeline).

## 2026-12-17 08:33 EST — `feature_l10n_ui_strings` (v0.94.0)

Every screen outside the story is now ready for translation. Nothing changes in English.

- **Translatable screens:** title, options (all pages), pause/field menu, save slots, name entry, achievements, star map, training, workshop, Files (propaganda), Starbox console and its three games, the Commons minigames, mission HUD, intro cards and results, boss name cards, demo end card, escape, crash notices, building signs and room names, and the TV serial's title cards. Their text now goes through translation, so a translated language will show on all of them. Text built from parts (`"Stage: " + name`, `"LEVEL %02d"`, `"Held by %s"`) became whole templates with the name or number filled in after translating. Labels showing player names, numbers or the version are kept out of translation, so a pilot named "Stay" never gets translated.
- **Centring follows the language:** `Art.text_width` measures text as it is shown (translated), so centred titles, menus sized to their entries and the minigame captions stay centred in any language.
- **Control prompts:** `Prompts.text`/`press` translate their English template before the button glyphs go in, and watched prompts refresh when the language changes. `press()` now takes a whole phrase ("Press {accept} %s").
- **Pseudo test language reworked:** it is now built from the string catalog, like Catalog, as `[text~~~]` about 35% longer, instead of Godot's built-in pseudolocalization. The built-in version wrapped every string a Label shows, so text translated in code and again by its Label came out wrapped two to four times. Text outside the catalog now stays plain in Pseudo too. New debug-only test language **Catalog (test)** shows every known string as `<text>`: anything on screen without angle brackets can't be translated. Both need `locale/messages.pot` (editor and debug runs).
- Code: `Lang.t()` (tr() for static code), `Lang.raw()` (a Label kept out of translation). Achievement names and descriptions are translated when `Achievements.defs()` builds them, and changing language clears the cache. `tools/l10n.py extract` now understands a `# l10n` marker: on a statement it takes that statement's text (a const table of labels, an `opts.append(...)`); `# l10n: name, desc` takes only those keys (data tables with ids); on a `func` line it covers the whole body. Plain lowercase words in marked tables are taken as ids and left out. It also covers `Lang.t`, `Prompts.watch/watch_press`, the screens' own text helpers (`_centered`, `_text`, `_big`, `_banner`, `_say`, `_name_card`, `show_area_name`), and the map `"name"` fields in maps.gd/building.gd. The catalog grew from 1,412 to 1,897 strings (zh_CN.po merged).
- New `PK_TEST=uiscreens` (optionally `PK_SCREEN=<name>`) shoots 25 screens for checking under `PK_LANG=catalog` / `pseudo`. `PK_TEST=lang` now checks both test languages (13/13).
- Checked: under Catalog, every UI string on the 25 screens is bracketed except names, numbers, the version, and the story/comms/TV dialog, which is feature l10n_dialog_strings. English screenshots are unchanged. `padplay` 24/24, `access` 21/21, `rebind` 12/12, `demo` (PK_DEMO=1) 10/10, `achscreen` and `slots` without errors. **Not done:** Pseudo at +35% shows boxes too small for longer languages: options rows (label runs into value), field menu "Quit game", achievement tabs past the screen edge, star map / training / workshop title boxes, mission HUD panel labels (INTEGRITY, THREAT WAVES, LEVEL) and results rows. These are left for the layout pass with real CJK widths (feature cjk_font_support, devtool localization_qa).

## 2026-12-16 20:41 EST — `feature_l10n_runtime` (v0.93.0)

Options has a new Language setting, the first step toward a Simplified Chinese version.

- **Language option:** Options now has a Language row below Text speed, with English and Chinese (S). Changing it takes effect at once and is saved. On first launch the game picks Chinese if your system language is Chinese, and English otherwise. There are no Chinese translations yet, so Chinese (S) still shows English everywhere. Text with no translation always falls back to English, so a half-finished translation never breaks the game. The name shows in English letters because the pixel font can't draw Chinese yet (feature cjk_font_support).
- **Pseudo test language (debug builds only):** a third choice, Pseudo (test), wraps every translated string like `[_Text speed_]` and makes it a little longer. Text that shows without brackets never went through translation, and a clipped `]` means its box is too small. Release builds don't offer it, and a saved Pseudo setting falls back to the system language there.
- Code: new `Lang` (`scripts/lang.gd`) handles the language list, picking a language from the OS, cleaning up the saved setting and applying it (`TranslationServer.set_locale`, plus Godot's built-in pseudolocalization for Pseudo, configured under `[internationalization]` in `project.godot`). This replaces the hand-made pseudo `.po` the card planned, so `tools/l10n.py` won't need a `pseudo` command. Debug runs can force a language with `PK_LANG=<en|zh_CN|pseudo>`. `locale/zh_CN.po` is registered with English as the fallback, and the English text is the gettext msgid. `Game.settings.language` is loaded and saved with the other settings, and `OptionsScreen` has the new row.
- Renamed local variables called `tr`, which hid `Object.tr()`: `boss.gd` `transform_begin`, `main.gd` `training()`, `world.gd` triggers, and two in `mission.gd`. The card listed only the first two.
- Checked with the new `PK_TEST=lang`: 11/11 checks pass (switching locale live, Labels re-translating in place, `%s` kept in pseudo, the setting saved and reloaded, an unknown language cleaned up). Screenshots of Options in English, Chinese (S) and Pseudo look right. `PK_TEST=padplay` passes 24/24, including the options row walk. Pseudo already shows a layout problem for feature l10n_ui_strings: the longer value "[_Pseudo (test)_]" runs into "[_Language_]", and number values such as volume get brackets too. That a release build hides Pseudo was checked by reading the code (`OS.is_debug_build()`), not on a release export.

## 2026-12-15 18:28 EST — `bugfix_marker_step_in_front_of_prop` (v0.92.1)

A marker on the step in front of a desk, bed or console now sits over the middle of it.

- **Markers in front of props:** when the bobbing marker points at the tile just in front of a piece of furniture or equipment, it now sits centred over that whole prop, the same way it already sits between the two tiles of a door. Before, it sat over the one tile named, which could be a prop's corner. None of today's story markers or deploy-route markers is on such a step, so nothing you see moves yet. This makes sure future ones land right.
- Code: `World.marker_x()` (`scripts/world.gd`) has a new step between props on the tile and door runs: a prop whose footprint is on the row just above the tile gives its sprite's centre (godot-jrpg-style 7b3). `prop_spans` entries now also keep their sprite.
- New `PK_TEST=markers`: works out where each marker belongs from the map data and checks it against `marker_x` and the marker shown. It checks every story marker (home, upstairs, parade, the pod corridor, the launch wing), every hub building's deploy-route tile, and the step in front of every prop on those maps.
- Checked with `PK_TEST=markers`: 24 markers and 166 steps in front of props, all centred, no script errors; the screenshots show the markers over the deploy terminal, the parade line and the shuttle. With the fix taken out, the same test fails 72 of the prop steps.

## 2026-12-15 11:11 EST — `feature_instructor_monocle` (v0.92.0)

The Instructor wears a monocle now.

- **Monocle:** the Instructor's glasses are gone. A single gold-rimmed monocle sits over the right eye, with a short gold chain hanging down the cheek, and the other eye and brow are bare. It shows on the field sprite facing down and sideways and in the dialogue portrait, in every mood. Mrs. Okafor and the TV weather forecaster keep their glasses.
- Code: new `monocle` spec flag. `ArtPeople._face()` draws a round gold rim (a square rim with its corners left off) with white glass over the second eye, and a three-pixel chain from the rim's lower outer edge. `ArtPeople._brow()` hides the brow under the monocle only, unless the face is shocked. `Data.CAST.instructor` uses `monocle` in place of `glasses`.
- Checked with `PK_TEST=glasses`: the Instructor's row shows the monocle front and side in every mood (with the brow raised above it on a shocked face) and nothing from behind. The other glasses wearers are unchanged. No script errors.

## 2026-12-15 10:57 EST — `bugfix_glasses_frame_only_top_bottom_lines` (v0.91.4)

Glasses look like glasses now.

- **Proper frames:** the Instructor, Mrs. Okafor and the TV weather forecaster used to have only a dark line over each eye and two dots under it. Now each lens is a square frame of solid white glass that hides the eyes behind it (a shocked face still shows its raised brows above the frame). A bridge runs over the nose, and the arms run back to the ears: both arms from the front, the far one from the side. This shows on the field sprite and in the dialogue portrait. The frame is dark on light skin and light steel on dark skin, so it never blends into the eye.
- Code: `ArtPeople._face()` paints each 2x3 lens `Pal.WHITE` over the eye, whatever the mood, inside a square rim. The bridge and arms are drawn after the eye loop, next to the sunglasses bridge. The new `ArtPeople._frame_col()` picks the frame colour (a spec can set its own with `frame`). Back views and sunglasses are unchanged.
- Checked with the new `PK_TEST=glasses` sheet (every glasses wearer front, side and back in every mood, with sunglasses for comparison) and with `PK_TEST=glassesscene` (the Instructor's welcome in the orientation hall, both sprite and portrait). No script errors.

## 2026-12-15 09:02 EST — `bugfix_bracelet_low_contrast` (v0.91.3)

Juno and Tomas's bracelet is now easy to spot on your wrist.

- **Brighter ribbon:** the bracelet is now a clear ribbon blue with a bright knot on top and a darker underside, a pixel wider than your arm on each side, so it stands out from your sleeve. It reads on the green home clothes, the cream parade and Academy uniforms, and under Block 7's evening light. It sits on the wrist just above the hand instead of over it, and it's still a different colour from the cyan sync badge.
- Code: new `ArtPeople.RIBBON` (`#4f86d9`) is the default `braceletc`. `ArtPeople._bracelet()` now draws a 4x2 band (lit top row, shaded bottom row, a light knot pixel) one row higher.
- Checked with `PK_TEST=bracelet`: the sheet shows the band clearly on all four looks, all three outfits, front, side and back, and on the paddle swing. In the Block 7 evening shot it stands out next to Juno and Tomas. No script errors.

## 2026-12-15 08:10 EST — `bugfix_bracelet_not_drawn_on_player` (v0.91.2)

Juno and Tomas's bracelet now shows on your wrist.

- **The bracelet:** take the gift from Juno and Tomas on Block 7 and the blue ribbon bracelet goes on your left wrist right away, with a soft rustle. It's a blue band with one bright knot, and you can see it facing down, sideways and from behind, and on the paddle swing. From then on it's on every outfit (home clothes, the parade uniform, the Academy jacket) for all four looks, in the field sprite, dialog portraits and pilot status. If you never talk to them, there's no bracelet.
- Code: `Game.player_spec()` sets `spec.bracelet` once `Game.story.bracelet` is true and adds a `b` to the spec id so cached textures stay apart. New `ArtPeople._bracelet()` (`spec.braceletc` recolours it) draws the band on the left wrist in the front and back arms, the side-view near arm and the action-pose hand. `StoryPrologue._friends_gift()` refreshes the player's sprite when the bracelet is given. New `PK_TEST=bracelet` scenario: a sheet with and without the bracelet for every look and outfit, then the gift played on Block 7.
- Checked with `PK_TEST=bracelet`: no bracelet before the gift or without the flag; after it, the bracelet is on the field sprite and in the portrait spec, and the sheet shows it on all looks, outfits and directions. No script errors.

## 2026-12-14 16:14 EST — `bugfix_parade_parents_vanish` (v0.91.1)

Your parents stay in the parade crowd.

- **Look for parents:** at the parade, choosing to look for your parents no longer makes them vanish after the glare flash. Your mother and father stay in the crowd for the rest of the parade, all the way through boarding.
- Code: removed the `s.hide("mother")` / `s.hide("father")` calls after the flash in `StoryPrologue.trigger("lineup")`.

## 2026-12-14 15:57 EST — `feature_mothers_scarf` (v0.91.0)

Mother's scarf: your pilot finally looks like no one else on the plaza.

- **The gift:** the night before the parade, after "Then we'll remind you," your mother lays a red scarf on your quilt. She knitted it from the wool of her old red sweater, the one you used to fall asleep on. Ask whether they'll let you keep it, or tell her it's warm, and she answers in her own way.
- **First worn at the parade:** you leave Block 7 at dawn in your home clothes. At Helion Plaza it's on: "Except the red scarf wrapped twice at your collar. Your mother's. It smells like home." Talk to your mother at the barrier and she's glad you wore it.
- **Never taken off:** from then on the scarf is part of every outfit (the parade uniform, the Academy jacket, and home clothes in later chapters) for all four looks. It's in dialog portraits and the pilot status screen too, so the face you talk as is the face you walk as. Facing down, its tail hangs down your chest. From behind, two tails hang down your back. From the side, they stream out behind you and flap with every step. No recruit, crowd member or neighbour wears one, so you can always pick yourself out of a crowd.
- Code: `ArtPeople` draws `spec.scarf` (`spec.scarfc` to recolour it) in the new `_scarf()`, between the body and the head. `Game.player_spec()` adds it to every outfit except the prologue's home clothes and puts an `s` on the spec id so cached textures stay apart. In the prologue, the default outfit (dialog portraits) now follows the current map's outfit. New `StoryPrologue._scarf_gift()` (sets `Game.story.scarf`). There's a new line in `parade.mother` (tools/build_npc_talk.py), and a new `PK_TEST=scarf` scenario that renders the outfits and plays the night into the parade.
- Checked with `PK_TEST=scarf`: no scarf at home or at dawn, a scarf at the parade and at the Academy for all four looks, the scarf on the parade portrait, and the scene runs from bedtime to the lineup. No script errors.

## 2026-12-12 11:56 EST — `feature_academy_sim_training` (v0.90.0)

Academy Sim Training: drills now look like the Academy's machine, and you can try them before your badge.

- **Sim pod look:** every training drill runs on a dark neon grid with a radar sweep and a scan line, around a wireframe globe, with a boot-up wipe and a blinking SIM tag. Your shots are cyan, and your cannon is a hologram. Enemies are neon outlines only: drones are magenta, boulders orange, and enemy shots are outlined rings. Nothing blends into the grid. Real missions, arcade runs and bosses look the same as before.
- **Train before the badge:** in the Orientation Hall the instructor offers the sim pods before issuance. Run as many calibration drills as you like (clears still pay credits and save), or proceed straight to the badge as before.
- Rolls up `bugfix_training_sim_neon_look` (v0.89.36), `bugfix_orientation_optional_training` (v0.89.37) and `bugfix_training_neon_outline_enemies` (v0.89.38).
- Checked on master: `training_block_1` and `training_combo_3` (sim look, outlined enemies), a levelcheck of `terra_virex_level_02` (WIN, 0 hits) and a runboss of `aegis_relay` (PASS, normal space). No script errors. The orientation pre-badge path was checked both ways in v0.89.37 and is unchanged since.

## 2026-12-12 08:45 EST — `bugfix_training_neon_outline_enemies` (v0.89.38)

Training targets are neon outlines: magenta drones and orange boulders that stand out on the sim grid.

- **Sim pod drills:** every drone is drawn as a thin neon-magenta outline of its shape, with its bright leading edge still lit, so you can see which way it's heading. Boulders are orange outlines. Every shot an enemy fires is an outlined ring too (magenta, or orange for a tank's shot), with a trail of fading rings. Nothing on the enemy side blends into the cyan grid any more. Shapes, hitboxes, warnings and timings are unchanged. Planets that don't have their own enemies yet still show the solid holograms in real missions.
- Code: art kinds prefixed `neon:` (`ArtMission.NEON`) in `ArtMission.drone()` and `hazard()` go through the new `neon_outline()` (silhouette edge in NEON_DRONE / NEON_ROCK, HOLO_EDGE pixels lit). `Threat._refresh_sprite()` asks for them when `m.training` is on. New `ShotLayer._draw_sim_shot()` draws every enemy shot in a drill as a ring (colour assist keeps its yellow).
- Checked: 12 s and 22 s `training_combo_3` clips with the bot off (drones, a tank, circle shooters and their shots, and boulders all readable) and `glacien_ix_level_02` unchanged. No script errors.

## 2026-12-12 07:50 EST — `bugfix_orientation_optional_training` (v0.89.37)

Orientation keeps its promise: you can try the sim pods before your badge is issued, and you can just as easily skip them.

- **Orientation Hall:** after the room empties, the instructor says the sim pods are open until issuance: calibration drills, no link, only the machine. You choose **Run a calibration drill** or **Proceed to issuance**. Training opens the usual module select. Run as many drills as you like (they're in the new neon sim look), and clears pay credits as they always do. When you step back out, the hall is quiet, a door unlocks ahead, and the badge ceremony begins. Proceeding goes straight to the badge, exactly as before.
- Code: new `StoryAcademy.pre_badge_training()`, called at the end of `orientation()` before `badge()`. It reuses `Main.training()` and restores the hall's `low_sync_hum` music afterwards. `Game.vars.pretrained` is set when a drill is cleared there, so later scenes can mention it. A clear saves as usual; a reload replays orientation.
- Checked with a temporary autotest that drove orientation both ways. Train: the choice, the module select, a Blocking I drill cleared by the bot (+20 credits, `training.block` = 1, `pretrained` = true), back out to the hall, then the badge. Skip: straight to the badge with nothing changed. No script errors.

## 2026-12-12 07:44 EST — `bugfix_training_sim_neon_look` (v0.89.36)

Training drills look like what they are: a machine in the Academy's sim pod, drawn in neon lines, not a real planet in space.

- **Sim pod drills:** the nebula and stars are replaced by a dark polar grid with a radar sweep and a rolling scan line. The planet is a turning wireframe globe, in the arena and in the HUD's planet box. Your shots are neon cyan, enemy shots neon magenta, the cannon is hologram cyan and wrecked targets break up in pink instead of fire. When a drill starts, the grid draws in top to bottom behind a scan line, and a blinking SIM tag sits in the arena's corner for the whole drill.
- Gameplay is unchanged: the same hitboxes, warning timings and warning colours, and rocks stay amber against the cyan drones. Real missions, arcade runs and bosses look the same as before.
- Code: `Mission._load()` sets `planet_key` to `ArtMission.SIM_GLOBE` when `training` is on. New `ArtMission.sim_globe()` (wireframe planet) and `sim_grid()` (arena background), reached through `planet()` and `space()`, plus the SIM_* colours. In `mission.gd`: StarLayer draws the sweep and scan line instead of stars, ShotLayer and PlayerCore use the sim colours, `on_threat_died()` uses a pink ring, `_sim_banner()` adds the boot-up wipe, and the new `_add_sim_tag()` adds the tag.
- Checked: `PK_TEST=mission PK_LEVEL=training_combo_3` with the bot on, and a 12 s clip with the bot off (drones, tank and boulders all readable on the grid). `terra_virex_level_02` is unchanged. No script errors.

## 2026-12-11 23:07 EST — `bugfix_enemy_exact_facing` (v0.89.35)

Enemies point their noses straight at the planet, to the degree, instead of snapping to the nearest of eight directions.

- **All planets and the sim pod:** a ship coming in on a slant now faces exactly along its line to the planet and turns smoothly as it moves (weavers, orbiters, shifters). Before, it turned in 45° jumps.
- Code: `Threat._look()` returns whole degrees (0..359) instead of an octant. `ArtMission.drone()` and `ArtEnemyTerra.drone()` take that heading, and the art is cached per degree. The spawn flare uses the same heading. `PK_TEST=enemysheet` now shows 16 headings 22.5° apart, and `tools/sheet.gd` was updated to match.

## 2026-12-11 23:07 EST — `bugfix_terra_virex_enemy_detail` (v0.89.34)

The Virex ships get more surface detail. Their sizes and hitboxes are unchanged.

- **Picket:** green fleet stripes on the wing roots, a lit nose cap, a two-tone canopy, a spine seam and twin nozzles around the engine glow.
- **Lancer:** armour seams across the hull, a green band around each engine pod, dark inner edges on the tines, a ram plate between them, a canopy glint and nozzles.
- **Skimmer:** lit leading edges, dark elevons on the trailing edges and a canopy glint.
- **Gun Platform:** a lit rim on the deck, struts out to the corners, vents behind the turret, a hatch, bands on the barrel and a muzzle brake.
- Code: `scripts/art_enemy_terra.gd` (new `_px` / `_ln` helpers).

## 2026-12-11 23:03 EST — `bugfix_terra_virex_plain_asteroids` (v0.89.33)

Terra Virex goes back to plain asteroids; the Orbital Debris wreckage is gone.

- **Terra Virex:** the threats you block are ordinary tumbling rocks again (the look from before the enemy rework). The Virex ships are unchanged.
- Code: the terra_virex roster's `asteroid` / `asteroid_slow` entries now use art `"rock"`. `ArtMission.hazard()` draws that kind with `asteroid()`, the plain rock. The debris drawing (`ArtEnemyTerra.hazard`, SCORCH colours) was removed.
- Checked: `PK_TEST=enemysheet PK_PLANET=terra_virex` and ten in-play frames of Terra Virex 1 show the plain rocks, with no script errors or `[roster]` warnings.

## 2026-12-11 21:02 EST — `bugfix_terra_virex_enemy_roster_integration` (v0.89.32)

Terra Virex is the first planet with a full set of its own enemies: every threat on it, in all three levels and both boss fights, is now part of the Virex fleet.

- **Terra Virex:** Virex Pickets, Lancers, Skimmers and Gun Platforms, plus Orbital Debris, in place of the shared sim drones and boulders. That includes the escort drones the harder levels add and the drones the Relay Sentinel and Aegis Relay send in; the Aegis bay ships keep their own look. All three levels still play the same way (same wins and times for the test bot).
- Code: `Mission._spawn()` (debug builds only) warns `[roster] <planet> spawned base enemy '<id>'` when a planet that has a roster spawns an enemy it has no entry for. An event that sets its own `look` (the bay ships) is exempt.
- Checked: `PK_TEST=levelcheck PK_LEVEL=terra_virex PK_SPEED=3`: all three levels WIN with no hits and no `[roster]` warnings (97.7 s, 114.2 s and 179.3 s, the same as before the rework). `tools/level_report.py terra`: level 3 is still flagged LONG (190 s against a 150 s target), as it was before this card; the long Aegis Relay fight sets that. Ten in-play screenshots per level.

## 2026-12-11 20:53 EST — `bugfix_virex_orbital_debris_hazard` (v0.89.31)

On Terra Virex the asteroids are now Orbital Debris: scorched wreckage tumbling in from old battles.

- **Orbital Debris:** one of three pieces, each tumbling in on an ember trail: a bent hull plate with a fold across it, a broken antenna mast with a dish fragment, or a shattered solar panel on a stub of strut. Each has a dead running light that flickers green once per tumble. The metal is scorched warm brown, so the things you block never look like the cool gunmetal Virex ships you shoot. When it breaks on your shield it bursts into its own pieces plus a spray of orange sparks. It blocks and hits exactly like the asteroids did.
- Code: `data/enemy_rosters.json` terra_virex.asteroid and .asteroid_slow -> Orbital Debris (`art: virex_debris`, `trail_color`, `break_colors`). New `ArtEnemyTerra.hazard()`; `ArtMission.hazard()` sends it every `virex_*` kind. `threat.gd`: a hazard with `trail_color` trails that colour with slate dust; new roster option `break_colors` (hex list), burst by `Mission.on_threat_died()`. `PK_TEST=enemysheet` hazard rows cycle through the variants (column % 5).
- Checked: enemysheet (all three pieces, next to the Picket for colour) and debris in play in `terra_virex_level_01`.

## 2026-12-11 20:49 EST — `bugfix_virex_gun_platform_enemy` (v0.89.30)

On Terra Virex the ring turret is now the Virex Gun Platform. Its muzzle charges green before every shot it takes.

- **Virex Gun Platform:** a gunmetal hexagonal weapons deck with blinking green corner lights and one long barrel on a squared turret, always aimed at the planet. During a hold that ends in a shot, the muzzle gathers green light, pulsing and then holding steady. When it fires, the barrel kicks back with a white muzzle flash. A hold that won't end in a shot shows no charge, so the warning is never a feint. Timings and the 70% chance to fire are unchanged.
- Code: `data/enemy_rosters.json` terra_virex.circle_shooter_drone -> Virex Gun Platform. `ArtEnemyTerra._gun_platform()` (art kinds `virex_gun_platform`, `_charge` and `_recoil`). `threat.gd`: a circle shooter now rolls its shot chance when its hold starts (`_cs_fire`) instead of when it ends; same odds. `_tell_k()` covers a circle shooter's hold that will fire, so `tell_art` works for them too. New roster option `recoil_art`, shown for 0.16 s after a shot. `PK_TEST=enemysheet` shows a recoil row.
- Checked: enemysheet (normal, charge and recoil rows) and a platform's settle, charge, fire and recoil in `terra_virex_level_02`.

## 2026-12-11 20:47 EST — `bugfix_virex_skimmer_enemy` (v0.89.29)

On Terra Virex the weaving drone is now the Virex Skimmer, which banks into each turn so you can see its next swing coming.

- **Virex Skimmer:** a wide gunmetal chevron flying wing (no fuselage, so it never looks like the Picket's needle), with green wingtip lights that blink tip to tip. As it weaves, the wing on the side it is turning toward dips (shorter and darker) and the other lifts, and it leaves a thin green contrail that traces its weave. Its path and speed are unchanged.
- Code: `data/enemy_rosters.json` terra_virex.drone_sine -> Virex Skimmer. `ArtEnemyTerra._skimmer()` (art kinds `virex_skimmer`, `virex_skimmer_bank_p` and `_n`). New roster options in `threat.gd`: `bank_art` (a sine weaver shows `<bank_art>_p` / `_n` while turning, picked from the weave's turn rate) and `contrail` (hex: a thin trail off the stern). `PK_TEST=enemysheet` shows the banked rows.
- Checked: enemysheet (Picket and Skimmer side by side, both banks) and Skimmers weaving in `terra_virex_level_02` with the bot off.

## 2026-12-11 20:45 EST — `bugfix_virex_lancer_enemy` (v0.89.28)

On Terra Virex the charger is now the Virex Lancer, a ram ship whose wind-up you can read from the ship itself.

- **Virex Lancer:** a squat gunmetal hull with a forked prow of two tines and two heavy engine pods. As it winds up to charge, its tines glow orange-hot and its engines flare into green plumes, pulsing, then holding for the last moment. It shakes as before, but the old red flash over the whole sprite is gone. It charges trailing green after-images. Timings are unchanged (0.7 s wind-up, 0.5 s hold).
- Code: `data/enemy_rosters.json` terra_virex.charger_drone -> Virex Lancer. `ArtEnemyTerra._lancer()` (art kinds `virex_lancer` and `virex_lancer_tell`). New roster options in `threat.gd`: `tell_art` (the art shown, pulsing, while a charger or tank winds up, replacing the colour flash; the shake stays), `ghost_on` ("always" or "charge": after-images like the Aegis bay ships) and `trail_color` (charge trail and after-image colour). New `Threat._tell_k()`. `PK_TEST=enemysheet` adds a wind-up row for any enemy with `tell_art`.
- Checked: enemysheet (normal and wind-up rows) and a Lancer approaching, winding up and charging in `terra_virex_level_02`.

## 2026-12-11 20:42 EST — `bugfix_virex_picket_enemy` (v0.89.27)

Terra Virex gets its first enemy of its own: the Virex Picket replaces the basic drone there.

- **Virex Picket:** a small gunmetal interceptor from the same fleet as the Aegis Relay's bay ships. It has a needle hull nosed at the planet, two swept stub wings, a green running light that blinks wingtip to wingtip and an engine glow at the stern. It lights its engines with a small green flare as it arrives. It moves and takes hits exactly like the basic drone did. Other planets and the training sim are unchanged.
- Code: `data/enemy_rosters.json` terra_virex.drone_basic -> Virex Picket (`art: virex_picket`, `spawn_flare`). New `scripts/art_enemy_terra.gd` (`ArtEnemyTerra`, where Terra's enemy art lives; `ArtMission.drone()` sends it every `virex_*` kind). New shared `ArtMission.lit_poly()` (the bay-ship rounded-body lighting, for planet enemies). New roster option `Threat.spawn_flare` (hex colour): a burst behind the threat as it spawns.
- Checked: `PK_TEST=enemysheet PK_PLANET=terra_virex` and `PK_TEST=mission PK_LEVEL=terra_virex_level_01` (Pickets readable against space at 1x).

## 2026-12-11 20:32 EST — `bugfix_training_sim_enemies_have_big_eyes` (v0.89.26)

The shared enemies no longer have big eyes. They are now the Academy sim pod's training holograms.

- **Sim targets:** every shared enemy is redrawn as a cyan training hologram with a scanline flicker and a bright leading edge that shows which way it is heading. Each keeps a shape that says what it does: the basic drone is a teardrop, the fast drone a dart, the tank a heavy block with a lit front face, the charger an arrowhead, the shifter a diamond with side marks, the sine drone a weaving ribbon, the circle shooter a ring turret with a barrel, and the spiral drone a three-bladed rotor. The rotors sweep the way they spin, so clockwise and counter-clockwise ones look different.
- **Sim boulders:** asteroids are faceted amber holograms, so block-only threats never read as drones to shoot.
- **Where you see them:** the sim pod's block, shoot and combo drills. For now they also stand in on every planet, until each planet gets its own enemies in the next patches. Warning flashes, tints and timings are unchanged. The rocks in the escape scene are still rocks.
- Code: `scripts/art_mission.gd` `drone()` rewritten for the base kinds: flat shapes in HOLO / HOLO_D lit by the new `_holo_finish()` (dome lighting without the highlight band, scanlines that step each frame, then lead pixels and bars, then the outline). The eye code is gone. New `spiral_drone_ccw` art kind; `Threat._refresh_sprite()` uses it when a spiral turns counter-clockwise. New `ArtMission.sim_boulder()` is the default `hazard()`, and `Art.hazard("asteroid")` uses it (`Art.asteroid()` stays the plain rock for scenery). The `aegis_drone` art is unchanged. Header comment updated. `PK_TEST=enemysheet` shows the counter-clockwise rotor on its row.
- Checked: `PK_TEST=enemysheet PK_PLANET=base` (all kinds, 8 directions, both frames); `PK_TEST=mission PK_LEVEL=training_combo_3` with the bot off and `terra_virex_level_02` (charger and tank warnings, ring turret, boulders in play); `levelcheck terra_virex_level_01`.

## 2026-12-11 19:42 EST — `bugfix_enemy_roster_per_planet` (v0.89.25)

Groundwork for giving every planet its own enemies: each planet can now have its own version of every enemy, with its own look, name and tuning. Nothing looks or plays differently yet.

- **Planet rosters:** a mission on a planet now looks up that planet's version of each enemy it spawns, along with the enemies bosses and mini-bosses send in. With no planet entry, the shared enemy is used exactly as before, so this patch changes nothing on screen. The new enemies arrive planet by planet in the next patches.
- Code: new `data/enemy_rosters.json` (planet_type -> base enemy id -> overrides, plus `name` and `art`; empty for all seven planets). `Mission.enemy_rosters()` / `Mission.enemy_config(kind, planet)` merge a roster entry over `data/enemies.json`. `Mission._spawn()` uses it: `art` becomes `Threat.look`, `name` becomes the new `Threat.enemy_name`, and a tuned `move_speed` scales the level's per-event speeds by the same ratio, so the `build_levels.py` RAMP still applies. Boss and mini-boss adds go through `_spawn` and get the roster too; an event's own `look` (the Aegis bay ships) still wins. Hazards: `Art.hazard()` / `ArtMission.hazard()` draw a roster's hazard art for asteroids (falls back to the rock). Missions and `tools/build_levels.py` keep the base ids (documented in its header).
- Dev: `PK_TEST=enemysheet PK_PLANET=<planet>|base|all` saves `enemies_<planet>.png` to PK_OUT: every enemy a planet's missions can spawn, through its roster, in all 8 look octants and both frames on the planet's nebula, labelled with the planet name and the base id it replaces.
- Checked: a temporary Terra Virex roster entry changed only Terra Virex's art, name and speed (level 2 drone 123.2 -> 246.4 with a 2x roster speed); Glacien IX and the Training sim were unchanged; full `PK_TEST=levelcheck PK_LEVEL=all PK_SPEED=3` with the empty roster.

## 2026-12-11 15:28 EST — `bugfix_arrivals_off_door_center` (v0.89.24)

Walking into the Pilot Commons after a mission, or into any room of the building, you arrive lined up with the middle of the door you came through.

- **Pilot Commons:** after each deployment you stand centred in the double doors from the briefing halls, instead of 8 px to the right.
- **Building rooms:** going through a door into Operations, the Concourse, Engineering, the Dormitories, the decks, the rec and upper-deck rooms or a dorm, you step out centred under the door (or above the doorway) instead of half a tile to one side. Arrivals by the stairs, where you step off sideways, are unchanged.
- Code: `scripts/world.gd` `setup()` → new `_door_centred_x()`: when the arrival tile is on an entrance, or one tile above or below one, the player's x snaps to that entrance's centre (`entrance().pos.x`). Doors are two tiles wide, so their centre falls between tiles, where `tile_center()` can never land. Checked every building arrival headlessly (all door arrivals now on the centre line) and with `PK_TEST=storypoint PK_STORY=hub`.

## 2026-12-11 11:00 EST — `bugfix_hall_instructor_starts_off_door_center` (v0.89.23)

In the Orientation Hall, the instructor starts lined up with the middle of the double door.

- **Orientation:** when the hall fades in, the instructor stands centred in the entrance, as if he has just come through it, instead of 8 px to the right. His walk up the aisle and around the lectern is unchanged.
- Code: `scripts/story_academy.gd` `orientation()`: after `place("instructor", (10, 12))`, an 8 px left shift puts him on the door's centre line (x 160, between tiles 9 and 10). Checked with `PK_TEST=storypoint PK_STORY=orientation`.

## 2026-12-11 10:01 EST — `bugfix_pingpong_paddle_floats_at_head` (v0.89.22)

In the Rec Room ping-pong game, the players hold their paddles in hand and swing them the way fighters swing a sword in the Sword Stories battles.

- **Ping-pong:** the paddles no longer float beside the players' heads. Each player holds theirs in a ready stance, cocks it back as the ball comes, strikes forward and follows through, with the same poses as a sword battle and a slash arc on the strike. The table is lower, at hand height, and the ball, its bounce, its shadow and the timing ring all moved down with it, and the small fixed circle marking the hit spot is gone (the closing ring still shows when to swing), so hit timing is unchanged.
- Code: `scripts/art_people.gd`: new side-view action poses `ready` / `windup` / `strike` / `follow` (`ACTION`, from the Sword Stories rig: lean, crouch, stride/lunge legs, hand positions, item angle) and `_held()`, which draws `spec.held` (`paddle:red` / `paddle:blue`) in the near hand like a sword. `scripts/art.gd`: the held item is part of the sprite cache key. `scripts/hub_game.gd`: `_pong_pose()` picks the pose from the swing and ball timers, `_swing_arc()` draws the slash arc, `TABLE_DROP` (18 px) lowers the table, net and `TABLE_Y`, and `CONTACT_H` goes from 10 to 7. The old fixed y 116 paddles and the always-on 3 px sweet-spot circle in `_draw_pong()` are gone. Checked with PK_TEST=hubgame PK_HG=pingpong and a sheet of the four poses.

## 2026-12-10 23:09 EST — `bugfix_rec_room_fan_sits_facing_down` (v0.89.21)

The rec room's TV fan sits on the couch facing into the room, so you see her face and her whole seated body.

- **Rec Room:** she faces you from the couch instead of showing her back, and she's drawn in front of it rather than half hidden behind it. You can still walk up and talk to her.
- Code: `scripts/building.gd` room_rec `fan`: dir 0 and a 6 px downward offset so she sorts in front of the couch. PK_TEST=buildcheck: 0 problems.

## 2026-12-10 23:08 EST — `bugfix_revert_back_seated_sort_shift` (v0.89.20)

Recruits seated with their backs to you sit behind their benches again, as before v0.89.14.

- **Orientation and Briefing Halls:** the bench is drawn over the lower half of anyone sitting with their back to the camera again, so the rows read as people on seats with a back. The v0.89.14 change that drew them in front of the bench looked wrong and is undone.
- Code: reverts the `scripts/actor.gd` sort shift (`BACK_SEAT_SORT`, `_sort_shift`, `set_feet`) and `Story.place` from bugfix_seated_back_view_disembodied_heads. The rec room fan's seat is handled separately.

## 2026-12-10 22:16 EST — `bugfix_night_mother_walks_through_starbox` (v0.89.19)

On the night before you leave, your mother walks around the Starbox to your bed instead of through it.

- **Your bedroom, the night scene:** after 'Can I come in?' she comes through the doorway, up the gap between your bag and the Starbox, and across to the bed.
- Code: `scripts/story_prologue.gd` `_night` gives her walk an L-shaped path through open floor.

## 2026-12-10 22:11 EST — `bugfix_block7_family_walks_through_lamp` (v0.89.18)

On the morning you leave Block 7, your family walks down the middle of the sidewalk instead of through a street lamp, with your parents a step behind you.

- **Block 7, the departure:** you and your parents walk the sidewalk's middle row, clear of the lamps on the kerb row and a tile below the neighbours seeing you off. Your parents start behind you, so you no longer walk through your father on the first stretch; Mrs. Okafor waits beside her chair.
- Code: `scripts/story_prologue.gd` `_departure` (row 3, parents start at (7,3)/(8,3), direct walks so Story.walk's make-way doesn't move the neighbours); `scripts/maps.gd` block7 dawn Okafor at (25,2). Measured: lamp crossing and father/player overlap before, none after.

## 2026-12-10 22:03 EST — `bugfix_hall_instructor_walks_through_lectern` (v0.89.17)

The instructor walks round the lectern to stand behind it, instead of straight through it.

- **Orientation Hall:** he comes up the aisle, steps round the right side of the lectern and in behind it, ending in place without the 8 px hop he used to make.
- Code: `scripts/story_academy.gd` `orientation` instructor walk path.

## 2026-12-10 22:01 EST — `bugfix_hall_exit_recruits_through_benches_pile_at_door` (v0.89.16)

'The room empties in neat lines' now looks like it: the recruits file out of the Orientation Hall one at a time instead of piling up at the door.

- **Orientation Hall, after the speech:** each recruit steps off their bench into the gap, walks along it to the centre aisle and out. The shortest way out goes first and each sets off so they reach the door half a second behind the one ahead, so people on the same bench no longer walk through each other and nobody stacks up in the doorway.
- Code: `scripts/story_academy.gd` `orientation` plans every exit route and schedules departures by arrival time. Measured: 8 overlapping pairs (661 frames) before, none after (apart from a 3-frame brush with seated Midas).

## 2026-12-10 21:56 EST — `bugfix_badge_officer_walks_through_line` (v0.89.15)

The badge officer walks just in front of the line in full view, and leaves through the gap in the line instead of through you and Midas.

- **Orientation Hall, badge distribution:** the officer's walk down the line is lifted 10 px, so the recruits' heads no longer swallow his legs, and when his round is done he goes out through the gap at the centre of the line and down the aisle.
- Code: `scripts/story_academy.gd` `OFFICER_LANE` in `walk_officer` and the officer's `leave` path. Measured: the officer overlapped rec3, Midas and the player before; no overlaps after.

## 2026-12-10 21:48 EST — `bugfix_seated_back_view_disembodied_heads` (v0.89.14)

People seated with their backs to you show their shoulders and back on the bench, instead of a row of heads.

- **Orientation and Briefing Halls, the rec room couch:** anyone sitting facing away from the camera draws over the bench or couch they sit on, so the bench no longer hides everything below the head. The rec room's TV fan now sits on the couch rather than on the floor beside it.
- Code: `scripts/actor.gd` shifts a back-seated person's sort point 6 px down and their picture 6 px up (`BACK_SEAT_SORT`, `_sort_shift`, `set_feet()`), undone when they stand or turn; `Story.place` uses `set_feet`. `scripts/building.gd` moves the fan to the couch tile.

## 2026-12-10 21:44 EST — `bugfix_hiro_ends_up_inside_player` (v0.89.13)

After you talk to Hiro (or any pilot) in the Commons, you step out of their way, so they no longer walk right through you on the way out.

- **Pilot Commons:** you usually stand right below a pilot to talk, which is exactly where their walk to the Concourse door starts; you now take a step aside before they set off.
- Code: `scripts/story.gd` `clear_path` includes the player (their home tile is left alone). Measured: Hiro inside the player for 22 frames before, none after.

## 2026-12-10 21:41 EST — `bugfix_pilots_leave_through_recruits` (v0.89.12)

When the pilots head off after a talk, recruits in the way step aside and the pilots leave one at a time without walking through anyone.

- **Pilot Commons, after the interval conversation:** recruits standing on the row to the Concourse door step off it first. The pilots set off nearest-the-door first, each timed to reach the door at least 0.7 s after the one ahead, so nobody overtakes slow Midas.
- Code: `scripts/story.gd` adds `clear_path(pts, keep)` (people near a route step to the nearest open tile clear of it) and `_dist_to_path`; `scripts/story_hub.gd` `_pilots_leave` plans the departures. Measured: 4 overlapping pairs (156 frames) before, none after.

## 2026-12-10 21:36 EST — `bugfix_ops_pilots_stack_in_doorway` (v0.89.11)

Hiro, Pala and Midas come into Operations single file instead of piling up in the doorway.

- **Operations, the first time you use the deploy terminal:** the pilots come in 0.9 s apart (was 0.35 s), each through the half of the doorway on the side they're heading to, and afterwards leave one after another, nearest the door first.
- Code: `scripts/story_hub.gd` `_terminal`. Measured: overlapping pilots for 19+19 frames before, none after.

## 2026-12-10 21:31 EST — `bugfix_nell_birthday_dov_walks_through_pillar_couch` (v0.89.10)

People in scenes walk around furniture, pillars and walls instead of through them.

- **Nell's birthday (Pilot Commons):** Dov walks around the pillar and the couch to reach Nell, instead of straight through them and over the seat.
- **Every scripted walk** (`Story.walk`, `enter`, `leave`): when a straight leg would cross a solid tile, it takes the shortest way round on open floor, straightened so it doesn't zigzag. Legs that are already clear are unchanged; the tiles a leg starts and ends on may be solid (seats, doors); legs off the map edge stay straight.
- Code: `scripts/story.gd` `route()`, `_leg_clear()`, `_detour()` (BFS on the tile grid). PK_TEST=scenes with PK_TRACE=1: all 9 scenes play, every enter/leave clean.

## 2026-12-10 21:26 EST — `bugfix_transfer_scene_walks_through_player` (v0.89.9)

In Kit's transfer scene you step aside from the Commons doors first, so the instructor and Kit no longer walk in on top of you.

- **Pilot Commons, 'Your transfer has been approved':** you arrive right in front of the double doors; the scene now walks you a few steps off the doorway lane before the instructor comes in, and Kit walks out past you rather than through you.
- Code: `scripts/story_scenes.gd` `_transfer` walks the player out of the lane (tiles 10–14, rows 10–13) to the nearer side before the pan.

## 2026-12-10 21:24 EST — `bugfix_midas_memory_mom_and_kid_pop` (v0.89.8)

Midas's memory plays without anyone jumping across the room.

- **Midas's memory:** Mom finishes each toy trip (in, set it down, back out) before the next morning's trip starts, so she no longer jumps 80 px from the table to the doorway. Young Midas hops down off his chair and walks off instead of popping to the floor, and Mom stops beside his chair rather than over him.
- Code: `scripts/story_hub.gd` `_mom_brings` waits on `_mom_out` and clears it when she has left; `_midas_memory` waits for her before step 4 and walks the kid off the seat. Logged per frame: largest jump 82 px → none over 6 px.

## 2026-12-10 21:13 EST — `bugfix_hubgame_flashes_pingpong_table` (v0.89.7)

High-low and the reflex drill fade in on their own screen; the ping-pong table no longer flashes up first.

- **Rec Room cards, Gym drill:** the minigame screen is set up for its game before it fades in.
- Code: `scripts/hub_game.gd` adds `prepare(kind, opp)` (kind, opponent, title, help line, redraw), called by `run` and by `Main.hub_game` before `fade_in`.

## 2026-12-10 21:12 EST — `bugfix_rec_room_minigame_partners_missing` (v0.89.6)

The Rec Room's game partners are really there: someone waits at the ping-pong table and a dealer at the card table.

- **Rec Room:** the recruit who 'spins a paddle at you' stands at the far end of the ping-pong table (the same face as your opponent in the game), and the high-low dealer stands behind the card table. Talking to either offers their game.
- Code: `scripts/building.gd` room_rec npcs add `paddler` and `dealer`; `scripts/story_wing.gd` `talk` sends them to `hub_minigame`; `scripts/story.gd` the cards opponent uses the dealer's look (EXTRAS[6]) instead of the couch fan's.

## 2026-12-10 21:08 EST — `bugfix_people_overlap_vertical_collision_too_small` (v0.89.5)

Walking straight up or down into someone stops you a body's height away, so your head is no longer drawn inside them.

- **Every field map:** people keep 14 px apart vertically (was 7), and a full tile in front of someone seated. Side by side is unchanged (11 px), and talking still reaches.
- Code: `scripts/world.gd` `blocked()` uses `PERSON_DX` / `PERSON_DY` and `_person_dy()` (seated people). PK_TEST=stuckcheck unchanged from master.

## 2026-12-10 21:04 EST — `bugfix_camera_pan_snaps_and_lurches` (v0.89.4)

Story camera pans glide from start to finish: no jump on the first frame, no snap when the camera goes back to following you.

- **Every scripted pan** (the parade, briefings, Commons scenes, Midas's memory) eases the camera from exactly where it is to its new framing. Before, a pan could leap about 20 px on its first frame and snap 6–10 px when it handed back to the player.
- Code: `scripts/world.gd` `pan_to` drives a 0→1 ease (`_pan_k`, `_pan_from`, a pan id so overlapping pans hand over cleanly) and `_process` places the camera on that curve instead of chasing the focus with a lerp. `story_hub.gd` Midas's memory uses `pan_to` for its last move instead of setting `cam_focus`. Measured on the parade: largest per-frame step 23.3 px → 6.3 px (the ease's top speed), no jerks.

## 2026-12-10 21:02 EST — `bugfix_chairs_have_no_collision` (v0.89.3)

Chairs are solid: you walk around them instead of standing on the seat.

- **Home kitchen, Midas's memory, Pilot Commons and the rec room:** every chair blocks like the table beside it. People who sit in scenes are still placed on their seats.
- Code: the chair props in `scripts/maps.gd` (home, midas_home) and `scripts/building.gd` (commons, rec room) drop their empty `area`, so each takes its own tile as solid. PK_TEST=mapcheck and buildcheck: 0 problems.

## 2026-12-10 20:53 EST — `bugfix_area_name_covers_door_signs` (v0.89.2)

The area name tag and the collectible toast no longer cover the door plaques when you arrive in a hall.

- **Main Concourse, Lower and Upper Deck, Rec Deck:** when a wall plaque (ENGINEERING, DORMITORIES, LOWER DECK...) is on screen, the area name slides in just below it and the 'FILED' toast drops below it too, so you can read where each door goes.
- Code: `scripts/world.gd` adds `sign_band_bottom()` (screen y under the lowest plaque in view, plaques tagged with meta `sign`); `show_area_name` and `Main._show_toasts` use it.
- Dev: `tools/clip.gd` gains `CLIP_SCRIPT` (a staging script run the same way on every version filmed, with `CLIP_ANCHOR=script` / `clip.mark()`) and `CLIP_TALK` (auto-advance dialog), for before/after clips of field fixes.

## 2026-12-10 — `bugfix_marker_centering` (v0.89.1)

The bobbing route marker now sits centred over the whole thing it points at, not over its left-hand tile.

- **Doors, doorways, exits and stairs** that are two tiles wide get the marker between the two tiles. That covers the deploy route through the Academy (Commons → Operations, every room's way back out) and the exits on the home maps.
- **People and props** get the marker over the middle of their sprite.
- Code: `scripts/world.gd` adds `marker_x(tile)` and records each prop's footprint and sprite centre in `prop_spans`. `show_marker` uses `marker_x`, so story scripts still pass a single tile.

## 2026-12-08 15:21 EST — `feature_aegis_relay_iteration` (v0.89.0)

A hands-on polish pass on the Aegis Relay: it looks and fights like one warship from start to finish.

- **Seed lines:** shots no longer just appear at the arena edge. The Aegis throws glowing lines that arch round the planet, stop as pulsing nodes, and drop shots that come in fast.
- **Wave pulses** replace the asteroid-like rock shards, including the shards seed mines burst into. They're pale relay pulses that weave side to side and settle onto their line as they near the planet.
- **After-images:** every Aegis shot leaves a short trail of fading copies.
- **Bay drones:** sleek gunmetal needle ships with slim nacelles and fins. They come up out of the hangar bays behind the hull, small and dark, and grow and brighten as they drift clear. They're smaller and faster than before and leave mint after-images.
- **Bow shield:** while the Aegis can't be damaged, a 90° energy shield covers its bow. It snaps up almost at once, and the guns in its nose (volleys, mines, strafe shots) hold fire until it drops. It winks out before each warp and never shows mid-warp.
- **Facing and distance:** the Aegis turns smoothly to stay nose-on to you and never comes closer than 135 (dives are now short lunges). It no longer pulls in toward the planet during phase transforms.
- **Look:** gunmetal gray hull and slate wings, with Virex green kept to the running lights. Narrower wings sit behind the shield. The exhaust and the drone-phase vent now match: the hull only blushes, with white steam and orange sparks off the core.
- **Death:** no power-down whine. The music cuts fast, the screen flashes and jolts, and the camera zooms in close while the Aegis breaks apart in slow motion. Then a final flash and the victory screen.
- **Music:** the battle theme no longer speeds up each phase (added in v0.87.0, now removed).
- Code: `scripts/boss.gd` adds `seed_lines`/`seed_speed`, `face_lock`, `min_dist`, `front_shield` with the `FrontShield` drawer, `_bow_shot`/`_edge_shot`, smooth heading (`_head_rest`), the warp `drop` stage and `_warping`; it removes `music_step`. `scripts/mission.gd` adds the seeders (`launch_seeder`), the `wave_pulse` style, shot after-images (ghost), and the death cinematic (`_death_zoom`, `DEATH_SLOWMO`). `scripts/threat.gd` adds `look`/`deploy_sec` and the drone after-images. `scripts/art_mission.gd` draws the `aegis_drone` and recolours the warship. `Sfx.music_pitch` is removed. New autotests: `seedlines`, `deploy`, `droneflight`, `bowshield` (PK_PHASE, PK_WARPONLY), `vent`, `deathcine`, `bossintro`.

## 2026-12-08 11:23 EST — `feature_remove_block_popup` (v0.88.0)

Blocking a shot no longer pops 'BLOCK' text up near the planet.

- The floating BLOCK / BLOCK xN popup is gone. Blocks still flash the shield ring, throw sparks, play their sound, and count toward the BLOCK streak in the score panel.
- Code: `scripts/mission.gd` drops `_block_popup` and its merge state from `_block_fx`; the `PK_TEST=blockpop` autotest is removed.

## 2026-12-08 11:14 EST — `bugfix_block_popups_stack_into_garbled_text` (v0.87.1)

Blocking several shots at once now shows one readable popup that counts up, instead of a pile of overlapping 'BLOCK' text.

- When the shield blocks shots close together (within 0.45 s and 40 px), they share one popup that pops and counts up: BLOCK, BLOCK x2, BLOCK x3. This happens most against the Aegis Relay's arc bursts.
- Code: `scripts/mission.gd` adds `_block_popup` (merges into the live popup and restarts its tween); `_popup` now returns its sprite. New autotest: `PK_TEST=blockpop`.

## 2026-12-08 10:59 EST — `feature_aegis_relay_epic_fight_and_fairness` (v0.87.0)

The full Aegis Relay rework comes together: a five-phase warship battle that builds to a finale, and every bullet pattern can be read and reacted to.

- It drops out of warp: light pulls in from all round its arrival point, a ring tightens, and the warship snaps into being with a white flash and its name card.
- Five phases, each opening with its own transformation:
  - Signal: orbits, strafes and weaves, firing relay pulses.
  - DRONE BAYS OPEN: the drone and vent loop.
  - ARRAY LOCKING FOR ASSAULT: dives, broadsides, rock-shard arcs and a sweeping pulse stream.
  - WARP DRIVE ONLINE: warp jumps, rock shards and seed mines.
  - ALL SYSTEMS FIRING: the busiest phase, with strafes, warps and dives, wider pulse arcs and mines.
- It's tougher (80 HP, up from 54), and every phase gives you at least two damage windows. Each phase change hits harder, with stronger shake, and the battle theme picks up speed phase by phase.
- Fair by design: no bullets reach you from opposite sides at once. Whenever shots come from directions more than 90° apart, you get time to turn between them (1.25 s for a full turn-around). There are never more than two directions in play within 1.5 s, and every attack is flagged at least half a second ahead. The boss now plans each attack and holds it a moment if it wouldn't be fair with what's already in the air.
- Its death is a long breakdown: blasts walk up the hull from the engines to the bow, both wings tear off in a spray of solar panels, the hull cracks in two across the core, and the burning halves drift apart and go up one after the other.
- Code: `scripts/boss.gd` documents the fairness rules in its header, adds `fair_violations` and a planner (`_plan`, `_fits`, `_commit`, with aim locked at commit and attacks held during a run; on for bosses with `fair: true`), the warp entrance (`entrance: warp`) and `music_step`; `scripts/mission.gd` adds `fair_ledger`, the `shot_log`/`fight_clock` test log, `_ship_break` and escalating transform shake; `Sfx.music_pitch` lets the theme pick up speed; `data/bosses.json` holds the five-phase Aegis Relay. Autotests: `PK_TEST=bossfair` (fairness per phase; `PK_REPORT=1` to survey other bosses), `warpin`, and `runboss` with `PK_GOD=0` and `PK_DEATHSHOTS=1`.

## 2026-12-08 10:24 EST — `feature_aegis_relay_drone_phase` (v0.86.0)

The Aegis Relay has a new drone phase: it goes frantic and floods the arena with Virex drones, then overheats and vents, wide open.

- Between its opening phase and its assault phase, the warship's hangar bays slam open ("DRONE BAYS OPEN") and the fight turns into a two-step loop.
- Deploy: "DRONES!" It darts wildly around the arena edge with its engines flaring, launching Virex drones out of its bays with a flash of green, so you always see where each one comes from. No more than four are out at once, and they fly a little slower than drones from the edge, since they launch from close in. It's sealed shut and holds its own fire: the drones are the threat.
- Vent: "CORE VENTING". It stops dead, glowing red-hot and pouring steam, and stays open for about five and a half seconds whether or not drones are left. The heat fades as it cools. Clear the drones and then unload, or weave shots at the ship while you fend them off. The vent can take a bigger bite of its HP than its normal windows.
- When the Aegis Relay goes down, any drones it launched go down with it.
- A phase change now also ends the fight's opening armour, so a new phase never opens still sealed.
- Code: `scripts/boss.gd` `drone_phase` (`_drone_phase`, `_dp_enter`, `_launch_drone`, `_bay_drones`, the vent heat glow, and a per-phase `window_cap`); `scripts/mission.gd` spawn side `at`, and `on_boss_died` clears bay drones; `data/bosses.json` adds the Aegis drone phase (HP 60% to 40%). Autotest: `PK_TEST=dronephase`.

## 2026-12-08 10:14 EST — `feature_aegis_relay_virex_projectiles` (v0.85.0)

The Aegis Relay fires its own Terra Virex projectiles now, each with its own shape, instead of generic enemy bolts.

- Relay pulse: a green-white arc of the colony array's signal, bowed toward you. Its main volleys and strafing broadsides fire these.
- Rock shard: a tumbling brown chunk of asteroid flung by its tractor array, with a dark edge so it never looks like a star.
- Seed mine (phase 3): a slow leafy pod that drifts in, stops, and hangs with its light blinking faster and faster, then pops into a fan of three rock shards. You get over a second to turn.
- Drone spark: a small, fast streak, ready for the drones in a later update.
- Your shield blocks every one of them, like every boss shot, with a matching pop. Each is told apart by shape, not just colour, and Colour assist keeps the shapes. None of them flies faster than the old boss bolts.
- The other bosses' shots are unchanged.
- Code: `scripts/mission.gd` `SHOT_STYLES`, `spawn_enemy_shot(..., style)`, `_mine_tick` and `ShotLayer._draw_styled`; `scripts/boss.gd` `_shoot_from(..., style)`, with styled shots capped at `SHOT_MAX_SPEED` 190, and attacks or strafes choosing a style with `shot` in `data/bosses.json`. Autotest: `PK_TEST=shotstyles` (block and hit for each style, mine hang and pop, colour-assist screenshots).

## 2026-12-08 10:10 EST — `feature_aegis_relay_movement_patterns` (v0.84.0)

The Aegis Relay flies like a warship now, not just circling the planet: strafing runs, close passes, warp jumps and broadsides.

- Strafing run: its engines flare white and a dotted green line shows its path, then it swings its nose round and sweeps across the arena, firing a few broadside shots as it passes.
- Close pass: after a warning flash it backs off for a beat, then dives in toward the planet and pulls away, never touching you.
- Warp jump: it fades out, green rings mark where it will appear for most of a second, and it flashes back in. It only arrives in front of where you're facing, never behind you, and it holds fire for a second after.
- Weave: a lazy figure-eight at range. Broadside: it stops and swings its hull side-on to you.
- Each phase flies its own pattern: phase 1 orbits, strafes and weaves; phase 2 dives, weaves, holds broadside and strafes; phase 3 warps, holds broadside, strafes and dives.
- Code: `scripts/boss.gd` flight moves `strafe`, `dive`, `warp`, `weave` and `broadside`, plus a `sequence` move that chains them per phase (`_path_move`, `_strafe`, `_dive`, `_warp`, `_sequence_step`; while warped out it can't be hit or attack). Warships face along a run (`_face`) and their engines burn hotter before a move (`_flare_t`). Any boss can use them from `data/bosses.json`; the other bosses are unchanged. Autotest: `PK_TEST=bossmoves` checks arena bounds, planet clearance, where warps land and telegraph length.

## 2026-12-08 10:01 EST — `feature_boss_phase_transform_cinematic` (v0.83.0)

When the Aegis Relay changes phase, the fight now stops for a short cinematic: the view zooms in and the warship visibly reconfigures for its next attack.

- At each phase change the arena freezes with a hit-stop and a jolt. Any shots in flight burst harmlessly, the camera eases in about 1.3x toward the boss, and the warship pulls in close while it transforms with sparks and three mechanical clanks (unlatch, slide, lock). A caption names the change ("ARRAY LOCKING FOR ASSAULT": wings fold back and the dish stows; "HANGARS OPEN": the bays open and the wings tuck in). Then the view eases back and the fight resumes.
- Nothing can hit you during it, and the fight's clock doesn't move: the boss picks up exactly where it was, with a fresh beat before its next attack.
- Volleys queued just before a phase change no longer fire after it.
- With Screen shake set to Off (Options > Accessibility) the transform plays shorter and without the zoom.
- Code: `scripts/mission.gd` puts the arena's world under a zoomable `view` node and adds `begin_boss_transform` and `_transform_tick` (skipped during dev timeline catch-up); `scripts/boss.gd` adds `transform_begin`/`transform_tick`/`transform_end` (pose easing, sparks, sounds, a pull-in toward the planet, no invulnerability blink during it), plus `_gen`, which drops queued shots from an older phase. Any boss can use it through a phase's `transform` block {sec, zoom, caption, pose} in `data/bosses.json`; bosses without one are unchanged. Autotest: `PK_TEST=bossxf` (`PK_CALM=1` for shake Off).

## 2026-12-08 09:42 EST — `feature_aegis_relay_warship_art` (v0.82.0)

The Aegis Relay, Terra Virex's guardian, is now a huge warship instead of an orb with an eye.

- A long green-and-steel gunship: a colony defence relay refitted for war, with a relay dish and twin glowing emitter prongs at the bow, a lit bridge, swept solar wings with blinking running lights, hangar bays down both flanks and three green engines trailing exhaust.
- You can read when to shoot at a glance: when it's shut, armour shutters cover the reactor core; when it opens, the shutters slide apart and the core blazes green.
- It turns as it moves, bow toward you and banking toward where it's flying, and shows the fight on its hull: scorch marks, then smoke, sparks, torn plating and a wing shot to a stump as its HP runs low.
- Your shots hit where the hull actually is, along its whole length, not inside a circle.
- Code: new `ArtMission.warship` (drawn fresh at 16 headings, lit in the four house bands; poses for wings, bays and dish for later phases) and cached `Art.warship`; `scripts/boss.gd` warship mode (`heading`, `_steer`, `damage_stage`, `pose`, hull-length `hit_point`, `_ship_fx`); `Threat.hit_point`, used by bolts, beam and missiles in `scripts/mission.gd`; `data/bosses.json` aegis_relay art `warship`, size 140, dist 150, green colour. Autotest: `PK_TEST=shipsheet` renders the ship's contact sheet; `runboss` also shoots each boss at low HP.

## 2026-12-07 23:45 EST — `bugfix_void_sentinel_unwinnable_turn_lunge` (v0.81.12)

The Void Sentinel (Umbra Vacua 02) can be beaten now: turn your back to its lunge and the shield stops it cold.

- Its lunge can now be blocked. Keep the shield (your back) toward it when it lunges and it slams into the shield. You hear a big ringing clang and a woozy "wah-wah-wahh" as it reels, the screen freezes for a split second, there's a white pop and a STAGGER popup, and it's knocked back dizzy, opening up for longer than a blocked shot gives. Turn and shoot.
- It no longer lunges while it's open, so you can turn to shoot in the window you earned.
- A single key-press turn while you follow it no longer sets it off. Only a real swing does (about 60° within a third of a second).
- A lunge that does hit you now costs one integrity. Before, it stayed in contact and hit every frame, emptying the whole bar in a blink.
- Code: `scripts/boss.gd` (`_check_rotate` now measures the swing in real time, plus `_handle_target_contact`, `_shield_faces_me`, `_stagger`, `_stagger_move`, the reeling wobble in `_visual_tick`, and a one-hit-per-lunge flag); `scripts/mission.gd` `on_boss_staggered`; a new synthesized `stagger` sound in `scripts/sfx.gd`; a `PK_TEST=sentinel` autotest.

## 2026-12-05 20:17 EST — `bugfix_starbox_pause_no_b` (v0.81.11)

Pausing a Starbox game on a phone now shows a B button, so "B: quit" works.

- On touch, the pause screen said "Tap: resume   B: quit", but there was no B to press: the game's A/B buttons are hidden while paused and the top-right slot stayed empty. B now appears in the top-right slot while a Starbox game is paused, and tapping it quits the game. Tapping the picture still resumes.
- Code: new `Game.touch_paused`, set by `ConsoleScreen._pause` (and cleared on power-off); `TouchControls._slot_mode` returns "b" for the console layout while it is set. `PK_TEST=console PK_GAME=duel PK_TOUCH=1` now pauses, checks the slot is B and quits by tapping it.

## 2026-12-05 03:33 EST — `bugfix_save_confirmation_dialog` (v0.81.10)

Save confirms in the dialog box again, and the map behind the menu still stays put.

- Choosing Save opens the system box with "Game saved." for you to confirm, as before v0.81.8, without the old second line about where loading resumes. Since v0.81.9 the box no longer slides the field behind the pilot menu, so the small fading notice is gone.
- Code: `PilotStatus.run` uses `Game.main.dialog.say(["Game saved."], ...)` again; `_saved_notice` is removed. `PK_TEST=fieldsave`: after Save the dialog is visible with `cam_bias` 0 and the camera unchanged, and the Controls, Title and Quit checks still pass.

## 2026-12-05 03:24 EST — `bugfix_field_menu_dialogs_move_field` (v0.81.9)

The map behind the pilot menu stays still when Title, Quit game or Controls opens its box.

- Title and Quit game still ask "Stay / Return to title" and "Stay / Quit game" in the dialog box, and Controls still shows its help there, but the field behind the menu no longer slides up while the box is open. Conversations on the field still lift the view so the box doesn't cover you.
- Code: `World._process` skips the dialog camera lift (`cam_bias` 34) while `Main.field_menu_open` is set. The `PK_TEST=fieldsave` scenario now also opens Controls, Title and Quit game from a fresh menu: dialog shown, camera and `cam_bias` unchanged (0) for each, while a field conversation still lifts it to 34.

## 2026-12-05 03:19 EST — `bugfix_save_message_moves_field` (v0.81.8)

Saving from the pilot menu no longer moves the map behind it, and just says the game is saved.

- Choosing Save now shows a small "Game saved." box under the menu that fades out on its own, and you can keep using the menu meanwhile. Before, the confirmation opened the dialog box, which slid the field up behind the menu, and it added a line about where loading would put you.
- Code: `PilotStatus.run` calls the new `_saved_notice` instead of `Game.main.dialog.say`, so the dialog box never opens and World's dialog camera lift (`cam_bias`) isn't triggered. New autotest scenario `PK_TEST=fieldsave`: the camera position is the same before, during and after the save (160, 134), no dialog opens, and the notice is gone after 2 s.

## 2026-12-05 03:18 EST — `bugfix_mission_achievement_toast_blocks_play` (v0.81.7)

Achievements no longer cover the action during a mission.

- An achievement unlocked mid-mission is now announced on the comms panel on the left: "Achievement unlocked: <name>" from HELION in the comm box, with the achievement's badge in the picture panel (labelled UNLOCKED) instead of a face. It queues with pilot calls like any other message, and the pilot's face comes back after. Before, a gold card slid across the top of the play area for about three seconds.
- On the field, in menus and on the mission results screen, the card slides in as before.
- Code: `Mission.announce_achievement` queues a comms entry with a badge (pilot `Mission.BADGE`); `_portrait_swap`, `_comms_pump` and `_codec_show` show the badge (`_badge_face`, doubled) without the codec filter or mouth animation. `Main.toast_achievement` hands the achievement to a running mission first. New autotest hook `PK_TEST=mission PK_TOAST=1` sends two unlocks mid-play: checked that both badges show in turn, nothing covers the field, and there are no script errors.

## 2026-12-05 02:55 EST — `bugfix_starbox_unique_music` (v0.81.6)

The Starbox has its own music: a power-on sting, a shelf theme, and a unique track for each cartridge.

- Turning the Starbox on fades out the room's music and plays a short power-on sting. That replaces the old four-blip jingle and hands over to the shelf theme, "Shelf of Stars".
- Each cartridge plays its own loop. PROTEKTOR has "Steel That Never Sleeps", a driven bass riff that the lead joins in stages. DUEL STRIDERS has "Grid Duel", where two voices trade calls like you and the CPU. SWORD STORY has "A Hero's Blade", a galloping western with a twang lead and its echo.
- Pausing a game ducks its music. The high-score table goes back to the shelf theme, and powering off brings the room's music back.
- All of it is chiptune made to sound like a cheaper machine than the game around it: two square waves, a triangle and noise, mixed a little softer than the main score (-18 dB).
- Code: new songs in `music/` (`starbox_boot`, `starbox_menu`, `starbox_protektor`, `starbox_duel`, `starbox_sword`), each a `.py` build script, a `.chipwave` and the shipped `.ogg`. They're built from the new recipe `music/recipes/retro_console_cartridge.md` with the kit `music/console_kit.py`; levels are checked with `music/console_measure.py`. `ConsoleScreen` now handles the music changes (`_boot`, `_shelf_music`, `_play`, `_pause`, `_game_over`, `_power_off`, `run`). `Sfx.ONE_SHOTS` lists the cues that don't loop. Checked with the console autotest for all three games: the music switches at boot, game start, game over and power-off (back to the room's `mellow_loop`), with no script errors.

## 2026-12-05 00:58 EST — `bugfix_side_view_spiky_hair_misaligned` (v0.81.5)

Spiky hair sits properly on the head when a character is seen from the side.

- In the side view the three spikes had been the front view's pattern slid left, so the crown looked lopsided and the back spike stuck out behind the head. In profile the spikes now ride the crown from the forehead to the back of the head, swept backward away from the face. Front and back views are unchanged, and the left-facing view (mirrored) matches.
- Code: `ArtPeople._hair` in `scripts/art_people.gd` has a side-only spike layout for the 'spiky' style. Checked on a contact sheet of every spiky look in all four directions.

## 2026-12-05 00:57 EST — `bugfix_starbox_protektor_four_way` (v0.81.4)

Starbox PROTEKTOR is now a four-lane game: the robot snaps to up/down/left/right and everything comes straight in along those lanes, fast.

- The robot faces the direction you press at once. There's no turning time, and a held stick snaps to its main axis. The gun points down that lane and the shield covers the opposite one.
- Rocks, drones and bolts only come in along the four lanes, and much faster than before. Faint dotted guides mark the lanes, and a blinking chevron at the screen edge warns just before each threat flies in (red for drones, grey for rocks).
- Threats arrive in patterns that ramp steadily over about 3 minutes, from single rocks and short streams to swaps between opposite lanes, spins round the planet, shoot-one-block-the-other pairs, crossfires, mixes and barrages. Speed, spacing and the rest between patterns all tighten as it goes. Firing drones park on their lane and shoot bolts down it (at most one at a time early on, two later).
- Scores, the chain multiplier, Overdrive and the achievement stats (survive, chain, kills) are unchanged.
- Code: `scripts/cg_protektor.gd` has a new `_turn` (instant four-way), `LANES`/`LANE_START`/`LANE_WARN`, a pattern scheduler (`_next_pattern`, `queue`, `beat`) that times each threat to arrive on its beat, `_draw_lanes`, and a lane-based auto bot (`_auto_lane`, `_eta`). Checked with the console autotest: the bot survived 236 s (score 105,600, chain 382), with no input the game ends in about 7 s, and there are no script errors.

## 2026-12-04 07:39 EST — `bugfix_itch_web_tap_to_play_mobile` (v0.81.3)

The itch.io browser version starts on phones: the "Click or tap to play" screen is gone.

- On a phone, tapping "Click or tap to play" did nothing, so the game never started. itch's page already has its own Run game button, so the game now goes straight to the studio card and the title screen. Sound still starts on its own, because the Run game click counts as the player's go-ahead.
- The "your saves stay in this browser" note went with that screen.
- Cause: touches stay with the touch controls (Shell doesn't pass them into the game viewport), which turn a tap into an `accept` action press with no InputEvent, and WebStart only listened for raw events.
- Removed `scripts/web_start.gd` (WebStart) and its call in `Main._ready`, and the `web_note_seen` setting in `Game.settings`. Checked with an itch-style launch on an emulated phone (a Run game button that adds the cross-origin iframe, nothing tapped in the game): studio card, then title, AudioContext running with sound, and a tap moves the title menu.

## 2026-12-04 02:29 EST — `bugfix_itch_web_no_audio` (v0.81.2)

The itch.io browser version plays music and sound again.

- In the itch web build every sound now goes through the engine's own mixer. Before, Godot's default web 'sample' playback left it completely silent: sounds started, with their data and volume set, but nothing reached the output. The site's web build and the desktop and Android builds are unchanged.
- Code: new `Sfx.itch_web_stream(player)` sets `playback_type` to `AudioServer.PLAYBACK_TYPE_STREAM` when the build is web and its store is itch. It's applied to every AudioStreamPlayer the game makes: Sfx's 14 effect players and 2 music players, plus the mission's zoom loop and shield-up sound in `mission.gd`.
- Checked in headless Chromium with the itch demo embedded in a cross-origin frame, as itch embeds it, and an output level meter: before the fix the output stayed at 0; after it, music and sounds peak at about 0.35 from the first click. The desktop game runs a mission with no script errors. Not checked yet: the live itch page in real browsers and on a phone.

## 2026-12-04 02:06 EST — `bugfix_remove_starbox_from_main_menu` (v0.81.1)

The Starbox is no longer on the title menu. You play it in the game, on the consoles by the TVs.

- The title menu is now Continue, New Game, Load Game, Free Missions, Achievements, Options and Quit. The Starbox consoles in your room at home and in the rec room are unchanged.
- Code: `TitleScreen.run()` drops the Starbox entry, and Options and Quit move up to entries 5 and 6. `TitleScreen._starbox()` is removed. Checked with PK_TEST=title: the title menu screenshot shows the new list, with no script errors. No autotest picks a title entry past Load Game, so none needed changing.

## 2026-12-04 01:35 EST — `feature_itch_first_push` (v0.81.0)

The free demo is on itch.io (https://mizzcc.itch.io/protektor-children-of-void), and its end screen now offers Follow on itch.io.

- Uploaded with butler to `mizzcc/protektor-children-of-void`: the browser, Windows and Linux demos (`html5-demo`, `windows-demo`, `linux-demo`), version 0.81.0. Only the demo channels went up; the full game was never pushed to this page.
- A repeat push uploads only what changed: the second Linux push reused 99.95% of the old build and sent a 40 KB patch, even though butler warns about single-file builds.
- Code: `data/store.json` `itch_url` is the page's URL, so itch builds show the button on the demo's end screen (`DemoEnd.buttons`). `docs/itch/page.md` has the real URL and butler target, and records that the Suno soundtrack was made on a paid plan.

## 2026-12-04 01:21 EST — `feature_itch_store_page` (v0.80.0)

Everything the itch.io demo page needs is ready: the cover, banner, background, five screenshots and the page text.

- New `docs/itch/page.md`: the page fields in the order of itch's Edit game form, ready to paste. It covers the title, tagline, classification, upload and browser-embed settings, a description of the game and of what the demo includes, controls, a content note, genre and tags, the AI disclosure (the music was made with Suno), the theme colours from the game's palette, and the first devlog post. Decided: the page is for the free demo, and the full game will be paid, coming later, with no price announced. There's no Steam wishlist link yet, because the Steam page doesn't exist.
- New page art in `tools/itch_assets/`, drawn by the game's own art code and scaled up by whole numbers so the pixels stay square: `cover.png` 630x500 (the PROTEKTOR chrome logo, Terra Virex in its shield ring and a Protektor), `banner.png` 960x240 and `background.png` 1920x1080 (the title screen's sky).
- Five 1920x1080 screenshots of demo-only content: a Terra Virex 3 deployment (twice), the prologue parade, the Pilot Commons with Hiro, and home. Run `tools/make_itch_assets.sh` to rebuild all of it. It needs a display, and the mission shots are bot play, so they vary a little between runs.
- Code: `tools/make_branding.gd` also writes the itch art (`_cover`, `_banner`, `_space_art`, `_logo`, `_planet`). The title's logo letters, planet and clouds moved from `TitleScreen` into a new `ArtTitle` class with no autoloads, so the -s tool script can draw them. `TitleScreen` uses `ArtTitle`, and the title screen looks the same as before. The autotest has a new `PK_TEST=itchshot` scenario: one trailer moment (`PK_SEG`, `PK_AT`) with the captions off, saved at 6x as `PK_NAME`.png.

## 2026-12-04 00:29 EST — `bugfix_commons_entrance_runner_misaligned` (v0.79.4)

The carpet runner in the Pilot Commons now leads straight to the entrance doors.

- The rug and its teal runner sat two tiles to the right of the double doors at the bottom of the Commons, so the runner ran into bare wall and the doors opened onto plain floor. The rug and runner have moved two tiles left so the runner meets the doorway, and the two pillars beside the rug moved with it.
- Code: Building.commons() rows 9-12 shift the rug (now x 9-14) and runner (now x 11-12, the door's tiles), and the pillars move from (9, 9) and (18, 9) to (7, 9) and (16, 9). The doors, their solid tiles and exitdoor events, and the scene walk paths through them are unchanged. PK_TEST=buildcheck reports 19 maps with 0 problems. The PK_TEST=hub screenshot shows the runner lined up with the door.

## 2026-12-03 10:38 EST — `bugfix_parents_window_unreachable_behind_bed` (v0.79.3)

You can now look out of the window in your parents' room. The bed used to block it.

- The big bed sat right under the window, covering both tiles in front of it, so the window could never be examined. The bed now stands against the room's left wall, so you can step up to the window and read its line. The bed and the dresser can still be examined.
- Code: Maps.home_up() bigbed moved from (10, 3) to (8, 3). PK_TEST=mapcheck now reports 0 problems across all 11 field maps, including walking up to both windows at home and pressing OK. homecheck reports no problems, and every room door can still be walked through.

## 2026-12-03 10:31 EST — `bugfix_home_window_unreachable_behind_heater` (v0.79.2)

You can now look out of the living-room window at home. The heater used to block it.

- The heater sat right under the living-room window, covering both tiles in front of it, so pressing OK there always examined the heater. It now sits one tile to the right, so you can step up to the window and read its line (both on the first night and in the evening). The heater can still be examined.
- Code: Maps.home() heater moved from (18, 2) to (19, 2). Test: PK_TEST=mapcheck now also walks up to each window at home and presses OK for real (auto_use takes an optional tile to pick one of two windows). The living-room window passes. The parents' window upstairs still fails, which is card parents_window_unreachable_behind_bed.

## 2026-12-03 10:18 EST — `bugfix_reachability_check_all_field_maps` (v0.79.1)

The automated tests now check that every examinable thing, exit and person on every field map can actually be reached, and the building tour uses doors by walking up and pressing OK.

- No change to play. These are test changes for the house rule that every door and examinable thing can be reached (godot-jrpg-style v1.7.0).
- New PK_TEST=mapcheck: builds every field map outside the hub building (home before and during the evening, upstairs, Block 7 evening and dawn, parade, Pairing Wing, waiting room, recovery, Midas' home, launch wing) and checks that each event, exit and visible person has open floor in front of it, reachable from where the story puts you, and that the stairs and front door land on open floor. The hall and briefing room are left out: you stay seated in those scenes. The building maps stay with buildcheck.
- New auto_use(id) test helper: walks the player over open floor to the event, faces it and sends a real OK press, and push_errors if no floor tile faces it or the press doesn't start it. The wing/building tour now goes through every door this way instead of calling examine() directly (36 doors, all pass).
- Found: the downstairs window behind the heater (filed as home_window_unreachable_behind_heater) and the parents' window behind the bed (parents_window_unreachable_behind_bed). mapcheck reports exactly these 3 problems until those two cards are fixed.
- Code: tools/autotest.gd (_flood, _reach_problems, _mapcheck, auto_use, wing tour).

## 2026-12-03 10:02 EST — `feature_save_resume_exact_location` (v0.79.0)

Loading a save now puts you back exactly where you saved, instead of restarting the chapter's opening scene.

- Save from the pilot menu while walking around (the Commons and the rest of the building between missions, the evening at home and Block 7, the parade lineup, the Pairing Wing) and loading puts you back on the same map, on the same spot, facing the same way, with everyone where they were standing. No intro scene replays. The map fades in with its area name, music and route marker.
- A save made in the middle of a scene, talk, minigame or mission keeps the last spot where you were free to walk, so you never load into half a cutscene. Reaching a new chapter, or a part of the story that can't be resumed (bedtime, the lineup, deploying), starts from that point instead.
- The Save message now says "Loading puts you back right here.", and the Load screen shows where each save is (e.g. "Prologue - Home, Upstairs").
- Saves from earlier versions still load at the chapter start.
- Code: Game.location (saved in the slot file, slot_info.where); Story.phase / set_phase / snapshot / resume, and begin() tries resume first; resume_map / resumed in StoryPrologue, StoryAcademy and StoryHub; set_phase clears at bedtime, the lineup, the pod, deploying, endings and the demo end; World.restore_spot; Main.field_menu_open so a Save from the pilot menu counts as idle; PilotStatus save message; SlotScreen place name. Test: PK_TEST=resume.
- House standard: godot-jrpg-style skills v1.12.0 adds the save-resume rule, hard rule and verify step.

## 2026-12-03 00:36 EST — `bugfix_house_upstairs_doors_stay_shut` (v0.78.8)

The doors upstairs at home open again as you walk through them.

- The fix in v0.78.5 kept doors that go nowhere shut, but it also caught the three room doors off the upstairs hallway (your room, your parents' room, the bathroom): you walk through those inside the same map, with no exit on them. Any door whose doorway you can actually walk across now opens for you; the shut ones stay shut.
- Code: World._mark_player_doors. Test: the homecheck scenario walks up through each upstairs door and checks it opened and you reached the room.

## 2026-12-03 00:27 EST — `bugfix_tv_stage_freed_on_fast_screens` (v0.78.7)

Flipping channels quickly on a phone no longer throws an error, and errors no longer stop the game.

- On 120 Hz phones, flipping past a TV channel before its static cleared could throw "Something went wrong" (it showed up switching to the weather channel). The TV cleaned up a channel you'd flipped away from after 30 frames, which at 120 fps is shorter than the static at the start of each channel. It now waits by the clock, and the channel checks it still exists after every wait.
- The "Something went wrong" panel is now a small notice at the top of the screen that fades after a few seconds. It doesn't pause the game or take your taps; the old panel did, and its buttons didn't respond to touch. It also shows which script and line went wrong, so the report can be passed on. The pause menu still returns to the title if anything is ever stuck.
- Android no longer fills its log with "Not supported by this display server" errors from the button prompts: only desktop builds look up the keyboard layout.
- Code: scripts/tv_screen.gd (_drop_stage, _run_channel, _gone), crash_guard.gd (_show_notice replaces the panel), input_prompts.gd (key_glyph). Tests: the tv scenario's PK_FLIP_GAP and PK_TV_SLOW (game time at a fifth reproduces the phone's timing: 47 errors before, 0 after); the hardening scenario checks the notice.

## 2026-12-03 00:20 EST — `bugfix_rename_pip_to_mike` (v0.78.6)

The Block 7 kid in the cardboard robot costume is now called Mike.

- Pip is renamed Mike everywhere you see it: his name over his lines, the park game with Wren ("What do you tell Mike?", Wren's "MIKE!", the costume line), Wren's talk, and the "Cardboard Robo-Protektor" file ("Mike, in Block 7"). Saves are unaffected.
- Code: scripts/data.gd, story_prologue.gd, propaganda.gd (the internal id stays "pip").

## 2026-12-03 00:19 EST — `bugfix_doors_open_when_not_passable` (v0.78.5)

Doors only open for you when you can actually go through them.

- Walking up to a door that leads nowhere used to swing it open anyway. These now stay shut: the front door at home, Mrs. Okafor's door, the hallway doors upstairs at home, the academy corridor and waiting-room doors, Midas's home door, Engineering's bay door, and the upper-deck rooms that are still sealed (or sealed in the demo). Doors you can use still open as you reach them, and any door still opens for people walking through it in a scene.
- Code: World._mark_player_doors works out which doors the player can use (an exit on the doorway, or a door to a room the story allows, via Story.door_passable). World._update_doors only lets the player open those, unless a cutscene is walking you through.

## 2026-12-02 21:25 EST — `bugfix_name_entry_tip_spoils_badge_reveal` (v0.78.4)

Name entry no longer gives away the badge.

- The pilot registry screen said "Your name will be etched into your badge." under the controls, which spoiled the academy moment when the badge arrives with your name already etched into it. The line is gone; the controls help stays.
- Code: scripts/name_entry.gd.

## 2026-12-02 11:27 EST — `feature_discord_server_icon` (v0.78.3)

A Discord server icon, drawn with the game's own art code.

- No change for players. `branding/discord_icon.png` (512×512) is the app icon's picture without its square gold frame, running to the edges, so it looks right as Discord's circle and as the rounded square it turns into on hover. The helm, visor and core sit well inside the circle.
- Code: tools/make_branding.gd splits the icon picture (`_icon_scene`) from its frame and writes the Discord icon too (icon.png is unchanged). The branding/ folder has a .gdignore so Godot doesn't import it.

## 2026-12-01 17:55 EST — `bugfix_endflow_autotest_flaky_pala_detection` (v0.78.2)

The automated Pala-ending test no longer gives up early.

- No change for players. The `endflow` autotest counted any dialog box with Pala's name as her conversation starting, so when she spoke during the Commons arrival scene it stopped trying and never reached the ending (it passed or failed depending on timing). It now waits until the story has really moved (an ending requested, or a Pala conversation recorded) and keeps walking up to her until then. Three runs in a row all reached the title.
- Code: the `endflow` scenario in tools/autotest.gd.

## 2026-12-01 17:52 EST — `bugfix_demo_autotest_presses_store_buttons` (v0.78.1)

The demo test works whether or not the store links are filled in, and automated runs never open a browser.

- No change for players. The `demo` autotest assumed data/store.json was empty: with links filled in it chose the first store button instead of Back to title, failed, and opened the link in the system browser. It now checks there's one button per filled-in link, picks Back to title by position, and in automated runs a store button only logs its URL.
- Code: `DemoEnd.card_menu`, and the PK_TEST guard around `OS.shell_open` (scripts/demo_end.gd); the end-card part of `_demo_test` in tools/autotest.gd.

## 2026-12-01 17:16 EST — `feature_itch_release` (v0.78.0)

One command builds every itch.io version, full game and demo, browser, Windows and Linux, and can push them all with butler.

- `./export_itch` builds six itch channels, one folder each: html5, windows, linux, and html5-demo, windows-demo, linux-demo, under exports/itch/. `web` / `windows` / `linux` build one platform, `--full` / `--demo` one edition.
- `./export_itch push` builds and then pushes each folder to ITCH_TARGET:<channel> with the game's version, so the page shows it and later pushes upload only what changed. Before exporting anything it checks that butler is installed and logged in and that ITCH_TARGET is set, and says what's missing.
- Every itch build leaves out Steam-only files (GodotSteam, steam_appid.txt) and reports itself as an itch build; demo builds also leave out the later worlds. The Windows builds carry the icon and version like the Steam ones.
- The script header documents the channels, presets and the itch page settings for each upload.
- Checked: all six channels build; the Linux full and demo builds launch as full/itch and demo/itch; the demo .exe carries v0.78.0's version resource; push stops with a clear message without butler. Not done yet: no upload has been made (no itch page exists yet, butler isn't installed). That first real push is the new card itch_first_push.
- Code: export_itch rewritten for all platforms, editions and push; tools/preset_features.sh adds the Steam-only excludes to itch presets.

## 2026-12-01 17:14 EST — `feature_itch_web_build` (v0.77.0)

A browser version built for itch.io's game page, full game and demo, with a "Click or tap to play" start.

- `./export_itch` builds the itch.io browser version into exports/itch/html5/ (and a zip beside it); `--demo` builds the demo into html5_demo/. 9 files, about 129 MB (107 MB for the demo), within itch.io's limits. Nothing is uploaded.
- It runs single-threaded, so the itch page doesn't need its SharedArrayBuffer option, and has no install-as-app service worker (it only caches stale builds inside itch's frame). The canvas fills the embed.
- itch web builds open on "Click or tap to play": that first click gives the game keyboard focus inside itch's frame and lets the browser start the sound. The first time, it also says saves stay in this browser and don't carry over to the desktop versions.
- The script header lists the itch page settings to use: HTML, played in the browser, 1280x720 viewport, mobile friendly (landscape), fullscreen button on, SharedArrayBuffer off.
- Checked in Chromium, inside a 1280x720 iframe like itch's: the start screen and note, the click into the title, keys working after the click, and the note staying gone after a reload (settings kept in browser storage). Not checked: Firefox, Safari, phones, and itch.io itself.
- The export scripts now put a .gdignore in exports/ so the editor never imports exported files.
- Code: new `WebStart` (scripts/web_start.gd), shown from main.gd before the studio card when `WebStart.needed()` (web + itch; PK_WEBSTART=1 in debug runs); `web_note_seen` joins the settings. tools/ensure_preset.py can make Web presets. New `export_itch` script ("itch Web" with tag itch, "itch Web Demo" with itch,demo).

## 2026-12-01 17:03 EST — `feature_demo_build` (v0.76.0)

The demo edition: the prologue, the academy and all of Terra Virex up to the Aegis Relay, then a short story beat, a look at the six worlds still to come, and a thank-you card. Its save carries straight into the full game.

- What the demo covers: the prologue, the academy (first deployment, Terra Virex 1), the hub intervals after Terra Virex 1 and 2, and the Terra Virex 3 boss. Beating the Aegis Relay ends the demo after the result screen.
- The ending: a beat in the Commons (Pala at the archive console: the Relay was listening, six more worlds, someone has decided who comes back), then "Six worlds still calling" with each locked world and the boss that holds it, then "Thank you for playing" with what the full game has. Accept skips the montage.
- Store buttons come from data/store.json (Steam page, itch.io page, the site). The links are empty for now, so the card shows only "Back to title"; a button appears as soon as its URL is filled in. Steam builds link the Steam page, itch builds the Steam wishlist and itch.io, site builds the site.
- Inside the demo, Glacien IX and Ignara Prime still appear when the story unlocks them, but say "FULL GAME: Available in the full game" on the starmap and in Free Missions; Free Missions only offers Terra Virex. The Observation deck, Memorial and Rooftop say "Available in the full game" instead of their deployment counts.
- Saves carry over: the demo leaves its save at the interval after the boss, and the full game continues from there. Continuing a finished demo save in the demo shows the ending again. Web demo saves stay in the browser, and the card says so.
- The title shows a DEMO badge and the window title says "(Demo)". The demo pack leaves out the later worlds' missions and music (about 23 MB smaller).
- Code: new `Demo` (scripts/demo.gd: allows_planet, cut_reached, room_sealed, links, window_title) and `DemoEnd` (scripts/demo_end.gd). `StoryHub.demo_end()` runs from the terminal after the boss and from `enter()` for a finished demo save. Locks in StarMap._unlocked / _update_info and StoryWing.unlocked / unlock_hint; badge in title_screen.gd; window title in game.gd. New data/store.json; new tools/demo_exclude.txt, applied by tools/preset_features.sh to every preset tagged demo. New `demo` autotest scenario (PK_DEMO=1; PK_DEMO_PHASE=carry loads the save in the full game).

## 2026-12-01 16:38 EST — `feature_steam_desktop_exports` (v0.75.0)

Steam-ready Windows and Linux builds, full game and demo, from one command.

- `./export_steam` builds the Steam Windows (.exe) and Linux (x86_64) versions into exports/steam/<platform>/, one self-contained file per depot folder, ready for SteamPipe. `--demo` builds the demo edition into exports/steam_demo/<platform>/; `windows` / `linux` build one platform; `debug` uses debug templates. Nothing is uploaded.
- The Windows .exe carries the game's icon at every size (16 to 256 px) and its version (0.75.0.0), company and product name in the file properties.
- The builds report themselves as Steam builds (full/steam or demo/steam), start in a 1280x720 resizable window with sharp whole-number scaling, and leave the dev tools out of the pack.
- Checked: the Linux full and demo builds launch from a clean folder; the exported game plays the prologue into the academy and a hub-to-mission-to-hub loop with no errors; the .exe's icon and version resources are present. Not checked: launching the .exe on Windows (wine on this machine fails while setting up its prefix).
- Code: new `export_steam` script; new tools/ensure_preset.py creates the four Steam presets ("Steam Windows" / "Steam Linux" with tag steam, "... Demo" with steam,demo) in the gitignored export_presets.cfg; new tools/make_ico.py writes icon.ico from icon.png. macOS is left for later (signing and notarization).

## 2026-12-01 14:52 EST — `bugfix_starmap_help_overflows_with_keycaps` (v0.74.3)

The starmap's control hint no longer runs off the screen with a keyboard.

- With keyboard keycaps, the four arrow keys made the starmap / Free Missions hint too wide, cutting "back" off at the right edge. The hint now sits right-aligned on the top bar and, when the full line doesn't fit, drops "choose" and keeps "select" and "back". Pad and touch hints show in full as before.
- Code: `StarMap._set_help()` with `HELP_LEFT` / `HELP_RIGHT` (scripts/starmap.gd). The `prompts` autotest checks the starmap hint fits in every scheme.

## 2026-12-01 14:51 EST — `bugfix_assist_mode_banks_combat_achievements` (v0.74.2)

Combat medals can't be collected later from progress made in Assist mode.

- Assist mode already kept combat achievements (shot streaks, block chains, flawless clears) from unlocking, but the streaks and counts still climbed in the background, so switching assist off later handed them all out at the next hit. Now nothing banks while assist is on, and a streak doesn't carry over when it's switched off.
- Code: `Achievements.shot_hit()`, `blocked()` and `mission_cleared()` skip the combat stats while `Access.assist()` is on (scripts/achievements.gd). The `access` autotest checks it.

## 2026-12-01 14:50 EST — `bugfix_toggle_run_resets_on_map_change` (v0.74.1)

Toggled running stays on when you go through a door.

- With Run set to Toggle, running switched off at every door and staircase, and switching the option to Toggle could start you already running. Running now stays on across maps until you press Run again, and always starts off as walking when you pick Toggle.
- Code: the toggle state moved from World (rebuilt on every map change) to `Access.running_on`; it only flips while Toggle is on and resets when the option changes (scripts/world.gd, scripts/access.gd, scripts/options_screen.gd). The `access` autotest checks it across a map change.

## 2026-12-01 14:30 EST — `feature_accessibility_options` (v0.74.0)

New Options > Accessibility page: screen shake, flashes, toggle run, auto-advancing text, colour assist and an assist mode for deployments.

- Screen shake: Off, Low or Full. Every screen shake follows it (deployments, story beats, the escape run), and picking Low or Full gives a small sample shake.
- Flashes: Full or Reduced. Reduced dims full-screen and arena flashes to about a third (white flashes, boss warning pulses, the planet-name flash) and stops the HUD glitch jitter, blinking and the Pilot Status readout glitch.
- Run: Hold (as before) or Toggle, where one press of Run starts running and another stops. Touch keeps push-far-to-run.
- Auto-advance text: dialog pages move on by themselves after a reading pause that grows with the page's length. Choices still wait for you. Instant text was already a text speed.
- Colour assist: enemy shots are drawn bright yellow on a dark rim (instead of dark violet on space), and armor integrity cells turn orange with a light edge.
- Assist mode: deployments deal half damage and threats move at 80% speed. Story, world and ending achievements still unlock; the combat ones (aim, block and flawless streaks) don't while it's on, since they measure unassisted play. The page says so on that row.
- Each row has a one-line explanation under the list. Everything takes effect at once, is saved, and works by pad.
- Not added: a larger dialog font. At twice the size the 10 px pixel font leaves room for one and a half lines in the 320x180 dialog box.
- Code: new `Access` (scripts/access.gd) with the settings defaults and `shake_k()`, `flash_k()`, `glitches()`, `run_toggle()`, `auto_advance()` / `reading_pause()`, `colour_assist()`, `damage_k()`, `pace_k()`, `blocks_achievement()`. `Mission.pace()` (hit-stop times assist) now drives threats, enemy shots and bosses. Hooks in main.gd (shake, flash), mission.gd (shake, arena and intro flashes, boss warning glitch, damage, shot drawing, armor cells), pilot_status.gd, world.gd (`_running()`), dialog.gd (`_wait_page()`), game.gd (achievement gate). New "access" page in OptionsScreen. New `access` autotest scenario (PK_ACCESS_PHASE=check for relaunch).

## 2026-12-01 14:22 EST — `feature_input_rebinding` (v0.73.0)

Rebind your keys and pad buttons: Options > Controls.

- A Controls page lists Confirm / fire, Back / menu, Run, Pause and the four directions, each with its key and pad button. Pick a row, then press the key or button you want; it waits 5 seconds and then gives up, so you can even bind Esc or Start. Reset to defaults puts everything back.
- No double bindings: if the key or button already belonged to another action, that action takes your old one instead (bind Back to K while K is Confirm, and Confirm gets X).
- The usual extras stay unless you take them over (WASD beside the arrows, Space and Enter beside Z). The stick always moves. F11 and Alt+Enter stay reserved for fullscreen.
- Rebinding works everywhere: field, menus, deployments. Every hint shows your new keys straight away. Bindings are saved per machine and come back on the next launch.
- The page works fully by pad. Phones without a pad don't show it.
- Code: new `Controls` (scripts/controls.gd) owns the default tables (moved from main.gd), `table()`, `apply()`, `rebind(action, "keys"|"pads", code)` with swapping, and `reset()`; saved as `Game.settings.bindings`. OptionsScreen gets a "controls" page with key / button capture; sub-pages now hide the page beneath them. New `rebind` autotest scenario (PK_REBIND_PHASE=check for the relaunch).

## 2026-12-01 14:17 EST — `feature_full_controller_navigation` (v0.72.0)

The whole game plays on a gamepad alone, and holding the d-pad or stick now scrolls through lists.

- Holding a direction in a menu or list keeps moving (after a short pause, then quickly): Options values (hold to sweep a volume), menus, save slots, the starmap, training, achievements, the console shelf and name entry. A held direction stops at the end of a list; a fresh press still wraps round. On/off switches (VSync, fullscreen, display mode, vibration) and TV channels still take one press each.
- Name entry: Start jumps the cursor to End (Esc or P on a keyboard), so you don't have to work round the Look and Brows row; the hint line says so.
- Checked screen by screen with a pad only: walking with the stick, Start for the field menu and the Controls page, dialog choices, Options, the starmap, training, the workshop, achievements, a deployment (stick aims, A fires, Start pauses, A resumes, retreat and results), the Starbox console and its pause, the High-Low hub game, the TV, the escape run, and title, New Game, slot and name entry into the prologue. No mouse- or touch-only steps were found.
- Code: new `Nav` autoload (scripts/nav.gd) with `pressed(dir)` (press or held repeat, 0.35 s then every 0.08 s) and `is_repeat(dir)`, used by menu.gd, achievements_screen.gd, console_screen.gd, name_entry.gd, options_screen.gd, slot_screen.gd, starmap.gd and training.gd; Menu doesn't wrap on a repeat. New `padplay` autotest scenario drives every screen with synthetic joypad events only (24 checks).

## 2026-12-01 14:09 EST — `feature_control_scheme_prompts` (v0.71.0)

Every control hint now shows the buttons you're actually using: keycaps on keyboard, the right face buttons on Xbox, PlayStation, Switch and Steam Deck pads, and tap wording on touch, switching the moment you change.

- New pixel-art glyphs drawn inline in the game's font: keyboard keys (letters, digits, arrows, Esc, Shift, Enter, Space and more), pad face buttons (A/B/X/Y, cross/circle/square/triangle), shoulders and triggers (LB/RB, L1/R1, L/R, ZL/ZR), Start/Back (and +/- on Switch), the d-pad with a direction arrow, the stick and the mouse.
- The game watches your last input: press a key and hints show keys, touch a pad and they show its buttons (Switch shows B where Xbox shows A on the same bottom button), touch the screen and they switch to tap wording. Hints already on screen update straight away.
- Hints come from the actual key bindings, so once rebinding lands they'll show your keys.
- Updated everywhere a control was named: "Press Z" lines (mission results, endings), the deployment's pause hint, the field menu's Controls page (separate keyboard, pad and touch versions), Options, the starmap, save slots, training, name entry, the console and its pause and score screens, the hub minigames, and the escape run ("Steer with the stick" on touch).
- Code: new `Glyphs` (scripts/glyphs.gd) builds the glyph bitmaps; `PixFont.build()` packs them as private-use characters (variable-width atlas). New `Prompts` autoload (scripts/input_prompts.gd): `scheme` / `pad`, `changed` signal, `text(keys_text, touch_text)` with tokens ({accept} {cancel} {pause} {run} {up}... {move} {leftright} {updown} {stick} {click}), `press()`, `watch()` / `watch_press()` for labels made once. `Art.press_prompt()` now goes through Prompts; `PilotStatus.controls_lines()`. New `prompts` autotest scenario (glyph sheet, every scheme, live switching from real events).

## 2026-12-01 13:56 EST — `bugfix_endflow_autotest_stale` (v0.70.3)

The automated ending test plays the Pala escape all the way back to the title again.

- No change in the game. The `endflow` autotest used to stop in the Commons ('returned to title: false'), because it pressed talk once at a fixed time while the Commons was still playing its arrival lines. It now waits until the Commons is free, walks up to Pala wherever she stands, retries until her conversation starts, and reaches the title ('returned to title: true chapter=done').
- Code: the `endflow` scenario in tools/autotest.gd.

## 2026-12-01 13:01 EST — `bugfix_fullscreen_sync_reconnect_after_reload` (v0.70.2)

Returning to the title from the "Something went wrong" panel no longer logs a signal error.

- After the crash panel's Return to title reloads the game, the window's fullscreen watcher was connected a second time, logging "Signal 'size_changed' is already connected". It is now connected only once, so the log stays clean and fullscreen keeps syncing as before.
- Code: scripts/shell.gd `_ready` checks `is_connected` before connecting the static `Fullscreen.sync` to the root viewport's `size_changed`.

## 2026-12-01 12:59 EST — `bugfix_title_disabled_row_hidden_by_selection_bar` (v0.70.1)

Greyed-out title options stay readable when the cursor is on them.

- With no saves, moving onto Load Game (or Continue) used to show an empty highlighted row: the grey text was about as bright as the cyan bar behind it. Every title menu row now has a 1-pixel ink shadow, so a disabled row reads as dim but visible text on the highlight.
- Code: `_style_menu()` in scripts/title_screen.gd adds the shadow to the menu's labels.

## 2026-12-01 12:39 EST — `feature_desktop_display_options` (v0.70.0)

Desktop players get a full Display page: window or fullscreen kind, window size, sharp or fill scaling, border colour, VSync, a frame cap, and what happens when the window loses focus.

- Options > Display... (desktop builds: Windows, Linux, macOS, Steam Deck) has:
  - Display mode: Windowed, Borderless (a borderless window over the whole screen) or Fullscreen (exclusive). F11 and Alt+Enter toggle with the kind you chose.
  - Window size: 2x to 6x of 320x180 (640x360 up to 1920x1080), capped to what fits your screen; the window re-centres.
  - Scaling: Sharp (whole-number steps, every pixel the same size) or Fill (as big as fits, keeping the shape).
  - Borders: Ink or Black for the letterbox bars.
  - VSync on/off, and a Frame cap (Off, 30, 60, 120, 144).
  - Unfocused: Keep playing, Pause, or Pause + mute when the window goes to the background. Back in a deployment, the pause menu opens so you resume when ready.
- Everything applies at once and is remembered per machine. On web the Options page still has the single Fullscreen row.
- Clean letterboxing on odd screens, e.g. Steam Deck 1280x800 = 4x with 40 px bars top and bottom, ultrawide 3440x1440 = 8x with 440 px side bars.
- Code: new `Display` helper (scripts/display.gd) owns the settings keys in `Display.DEFAULTS` and applies them (`apply_startup`, `apply_window_size` through the root Window, `apply_vsync`, `apply_fps`, `fullscreen_mode`, `focus_changed`); Game merges its defaults into settings, applies them at startup and forwards focus notifications. `Fullscreen` uses the chosen fullscreen kind and restores the window size when leaving fullscreen. `Shell.scale_for()` picks the scale (Sharp/Fill on desktop, the old near-whole rule on web and phones) and the border colour. OptionsScreen takes a page ("main" / "display"). New `display` autotest scenario (PK_DISP_PHASE=check for relaunch; PK_FOCUS=1 lets focus pausing run in tests); the `fullscreen` scenario uses the Display page on desktop.

## 2026-12-01 12:32 EST — `feature_fullscreen_mode` (v0.69.0)

Fullscreen on desktop and in the browser: from Options, F11, Alt+Enter, or a small button on the title screen, and remembered for next time.

- Options has a Fullscreen On/Off row (desktop and web; native phone apps are always full screen). F11 and Alt+Enter toggle it anywhere, and Alt+Enter no longer also confirms the menu you're on.
- Mouse players get a small fullscreen button in the title screen's top-right corner (corner brackets; hover shows "Fullscreen (F11)" or "Window (F11)"). It hides when you play by touch.
- The choice is remembered per machine: desktop builds start in fullscreen if you left them that way. In a browser, fullscreen can only start from a key press, click or tap, so it comes back on your first input of the visit. Phones in a browser still go fullscreen on the first touch by default; desktop browsers start in a window and offer it.
- Leaving fullscreen another way (Esc in the browser, the OS, an itch.io embed's button) turns the setting off too, and Options shows the real state.
- Pixels stay sharp: in fullscreen the 320x180 picture is scaled by a whole number and centred with flat letterbox bars (checked at 1920x1200: exactly 6x, every pixel a clean 6x6 block).
- Code: new `Fullscreen` helper (scripts/fullscreen.gd) with `available()`, `is_on()`, `set_on()`, `toggle()`, `apply_startup()`, `on_user_input()`, `sync()` and the title's `Fullscreen.CornerButton`. `fullscreen` joins Game.settings (-1 until first decided, then a bool). shell.gd handles F11 / Alt+Enter, passes every press to `on_user_input()` and calls `sync()` on resize; `Fullscreen.guard_alt_enter()` parks the Enter bindings of "accept" while Alt is held, because Godot matches a modifier-less Enter binding for Alt+Enter too. touch_controls.gd's first-touch fullscreen now goes through `Fullscreen`. Options row in scripts/options_screen.gd. New `fullscreen` autotest scenario (PK_FS_PHASE=check / altenter). Not verified in real browsers (Chrome, Firefox, Safari, itch embed); the web export builds cleanly.

## 2026-12-01 12:25 EST — `feature_release_build_hardening` (v0.68.0)

Shipping builds are locked down: no developer switches, errors no longer leave a frozen screen, crashes leave a report, and you can quit from the menus.

- If the game hits an unexpected error, a "Something went wrong" panel now appears instead of the game silently freezing. You can keep playing, return to the title, or quit, and a report is saved in the game's logs folder.
- If the game ever closes unexpectedly, the next launch says so once after the studio splash ("Sorry about that"), saves a report with the end of that session's log, and reassures you that progress up to your last save is safe.
- Quit game is now in the field menu and the mission pause menu (with a confirmation; quitting mid-mission loses that mission). The title's Quit, and these, are hidden in the web version, where quitting would only leave a blank tab.
- The game keeps a rotating log at logs/godot.log in its save folder (last 5 sessions); crash reports keep the newest 10. The version was already on the title screen and is now in every crash report.
- Release builds ignore every developer switch (PK_TEST autotests, PK_DEMO / PK_STORE, PK_SAVE_DIR and the rest, and ./run_mission's flags), and no export ships tools/ any more.
- Code: `Build.dev_env()` and `Build.dev_args()` (scripts/build.gd) read all PK_* variables and command-line flags, returning nothing in release builds; story.gd, game.gd, sfx.gd, main.gd and mission.gd use them, and main.gd only loads tools/autotest.gd when it exists. New `CrashGuard` (scripts/crash_guard.gd), a Godot `Logger` installed by Game: writes user://logs/crash_<time>.txt and shows the panel inside the game's viewport; a session marker (user://logs/session_running.txt) catches hard crashes that release builds turn into segfaults (not on web or in editor runs; Android drops it while backgrounded); `CrashGuard.can_quit()` decides where Quit shows. File logging set in project.godot [debug]. tools/preset_features.sh now also keeps `tools/*` and `exports/*` in every preset's exclude_filter. New `hardening` autotest scenario (PK_CRASH_UI=1 shows the panel in tests). Verified on a release Linux export: PK_* ignored, logs written, hard crash reported on the next launch.

## 2026-12-01 12:13 EST — `feature_build_edition_tags` (v0.67.0)

The game now knows which edition (full or demo) and which store (Steam, itch.io or the site) each build is for, so one codebase can ship to all of them.

- Nothing changes in play yet. This is the groundwork for the demo, Steam and itch.io builds: each export preset declares what it is, and every fix and feature lands in every edition automatically.
- Saves record which edition and store wrote them, so the full game will be able to continue a demo save. Saves stay in the same folder as before; no one loses progress.
- The game logs its version and build kind at startup (e.g. `Protektor v0.67.0, full/site build`).
- Code: new `Build` helper (scripts/build.gd) with `is_demo()`, `edition()`, `store()`, `is_store()` and `describe()`, reading the custom feature tags `demo`, `steam` and `itch`. Debug runs can pretend with `PK_DEMO=1` and `PK_STORE=steam|itch`; release exports ignore them. The preset matrix is documented in scripts/build.gd. Slot saves in scripts/game.gd gain `edition` and `store`. The config name is deliberately not overridden per tag and `use_custom_user_dir` stays off, because either would move the desktop save folder. New tools/preset_features.sh sets a preset's tags; export_web, export_windows and export_android reset their site presets to no tags on every build (export_web also stops on a failed export now). New `edition` autotest scenario prints the build state and checks the save stamp.

## 2026-11-30 21:46 EST — `bugfix_level_loading_intro` (v0.66.1)

The warp into a level fills the whole screen, on the same dark background as everything else.

- The star warp at the start of a level used to stream only inside the square play area, with empty bars on either side. It also faded in from a pure-black square that didn't match the dark ink around it, and the white flash at the planet was a square too. The warp now pours out across the whole screen in the same colored streaks as the story's warp, and the fade-in and flash cover the full screen in the same ink.
- The planet no longer fades in, half see-through, during the warp. It appears solid as a speck at the end of the tunnel and zooms up to fill the view.
- Deploying from the hub no longer cuts from the story's warp (seen through a round vignette) back to black and then warps again. The level's warp carries straight on from the one already running.
- First mission: the story already warps you in and shows Terra Virex up close, so the level no longer warps a second time. It picks up on that same close-up, shows the planet's name, pulls back and forms the Protektor.
- Code: new `Mission.IntroWarp` (full-screen warp) and `intro_from` ("warp" / "planet") with `Mission.intro_close_scale()` in scripts/mission.gd; `start_mission(..., intro_from)` in scripts/main.gd; `StoryHub.deploy` (scripts/story_hub.gd) and the first mission hand-over in scripts/story_academy.gd. The `introcheck` autotest takes `PK_FROM=planet`.

## 2026-11-30 21:25 EST — `feature_juicy_title` (v0.66.0)

The title screen got a visual overhaul.

- New chrome PROTEKTOR logo: chunky letters with a white-to-cyan top, a dark horizon line, a teal lower half, a lit edge, a 3D extrude and an outline. The whole word fades in, in place, over a low hum. After that, a shine sweeps across it every few seconds. The letters never move.
- "CHILDREN OF THE VOID" is now gold, between gold rules that end in diamonds.
- The backdrop has a violet nebula drifting behind the logo, a teal glow around the planet and a dark vignette, all dithered. Two layers of stars drift at different speeds, some twinkle, and a shooting star crosses every few seconds.
- Terra Virex is bigger and more colourful, with a pulsing atmosphere glow and a bright rim on its lit side. The shield ring is tilted, and its near half now passes in front of the planet (before, the whole ring was hidden behind it). Its plates are thicker and glow.
- Terra Virex has a cloud layer of its own: white swirls and streaks that turn faster than the ground, lit by the same sun, fading on the night side and casting soft shadows on the land below.
- The title menu sits in its own panel: dark glass with a cyan rim and bright corners. A glowing cyan bar slides smoothly to the chosen option and pulses.
- The controls hint at the bottom of the title ("Arrows move  Z ok ...") is gone.
- The planet and cloud frames are built on a background thread, so the title stays at a steady 60 fps.
- Code: scripts/title_screen.gd (`backdrop`, `prebuild`, `planet_image`, `cloud_image`, `panel`, `_style_menu`, `logo_letter`, `_draw_ring`, `_draw_back`, `_draw_front`).

## 2026-11-30 16:33 EST — `feature_juicy_icon` (v0.65.0)

A new app icon: a Protektor standing guard in front of its planet.

- The icon was a plain green planet with a thin shield line. It is now a Protektor from the chest up, its V visor and chest core blazing cyan, framed by Terra Virex glowing behind it like a halo, with a teal sunburst, sparkles and a gold bevelled frame. A thick shield arc sweeps round its left side, and an ember bolt bursts into sparks against it. It stays readable at small launcher sizes.
- Code: new `_bust`, `_halo`, `_add` and `_twinkle` and a rewritten `_icon` in tools/make_branding.gd; icon.png regenerated (the boot splash is unchanged).

## 2026-11-25 15:07 EST — `bugfix_mom_door_alignment` (v0.64.12)

Your mother comes through the middle of your bedroom door.

- The night before the parade, your mother came into your room half a tile off to the left of the door, walking through its frame. She now starts in line with the middle of the two-tile doorway and comes straight up through the centre of the door before crossing to your bed.
- Code: her spawn offset and first waypoint in `StoryPrologue._night` (scripts/story_prologue.gd). New autotest `PK_TEST=nightdoor`.

## 2026-11-25 15:06 EST — `bugfix_door_fixes` (v0.64.11)

Every door opens, closes and sounds the same, the front door included.

- Doors in walls (the front door at home and on Block 7, and every door in the Academy buildings) now work like the upstairs bedroom doors: they swing open with the latch sound when you (or anyone else) reach them, showing the frame, the dim room beyond and the door standing open, and close with the latch again once you've moved on. Going out the front door no longer plays a different sound.
- Characters entering or leaving through a door no longer play their own door sound on top of the latch; stairs get a footstep instead.
- Code: new `World._build_wall_doors` (an open-doorway overlay per D run, opened in `_update_doors`) in scripts/world.gd and `ArtTiles.open_door` in scripts/art_tiles.gd; the separate door sounds removed from `StoryPrologue.exit`, `StoryWing` room changes and `Story.enter` / `Story.leave`. New autotest `PK_TEST=walldoor`. doorwalk: 108 checks, 0 stuck.

## 2026-11-25 15:00 EST — `bugfix_animate_father_mother` (v0.64.10)

Your father taking your mother's hand at the parade is shown, not narrated.

- At the parade, after the guard sends your mother back behind the line, the line "Your father takes her hand without looking at it." is gone. Instead your father steps in beside her, still facing the parade, reaches across and takes her hand, and they stand holding hands for the rest of the parade.
- Code: new `reach_l` / `reach_r` poses in `ArtPeople.render` (scripts/art_people.gd); the barrier scene in `StoryScenes.barrier` (scripts/story_scenes.gd).

## 2026-11-25 14:58 EST — `bugfix_parade_field_animations` (v0.64.9)

The parade shows the transport door opening and the Protektor raising its arm instead of describing them.

- The transport door opening is shown instead of narrated: the seals hiss out a puff of steam, the door slides up, and the ramp drops to the ground with a thud and a puff of dust. The line "A transport door opens." is gone.
- If you chose to watch the Protektors, the nearer one now visibly lifts its arm toward the transport in two exact movements and holds it raised with an open hand. The narration keeps only "The gesture is efficient, almost mechanical."
- Code: arm poses in `ArtProps.mech` (v / 2 = pose), a `base` frame offset for animated props in `World._animate`, and the parade's door and arm beats in scripts/story_prologue.gd. The `paradeboard` autotest takes PK_PICK to choose the focus answer.

## 2026-11-25 14:56 EST — `bugfix_parade_transport` (v0.64.8)

Everyone walks up the ramp into the transport before the hatch closes and it takes off.

- At the end of the parade the recruits used to walk to a spot short of the transport and fade out there, and the transport took off on a timer while the last of them were still walking. Now they file to it nearest-first, keeping their places: off the carpet, along the front of the transport to the foot of the ramp, up the ramp and in through the hatch.
- The transport waits until every one of them (you included) is aboard, then the hatch closes (the door slides down and the ramp folds up, with a clunk), and only then does it lift off.
- Code: the boarding block in `StoryPrologue.trigger("lineup")` (scripts/story_prologue.gd); new closing frame `shuttle(2)` in scripts/art_props.gd. New autotest scenario `PK_TEST=paradeboard` (PK_EVERY sets the frame interval).

## 2026-11-25 14:53 EST — `bugfix_richer_graphics_outside_academy` (v0.64.7)

The outside of the Academy is a detailed pixel-art painting instead of flat blocks.

- The Academy exterior that opens chapter 1 ("The Academy doesn't look like a school.") was a few flat grey rectangles over a white gap. It is now a full painting: a stepped concrete block with two wings, a beacon tower and spire, rows of mostly dark windows with a few lit, red banners either side of the seal, a lit gate with steps, a floodlit perimeter wall, searchlights sweeping the sky, a transport crossing overhead, rim-lit mountains, mist along the wall and a lamp-lined plaza leading to the gate.
- The building sits above the dialog box so none of it is hidden while the line is on screen.
- Code: `ArtCine.academy_ext` rewritten with new helpers `_block`, `_glow`, `_beam` in scripts/art_cine.gd.

## 2026-11-25 14:50 EST — `bugfix_orientation_hall_leaving` (v0.64.6)

Recruits leave the orientation hall down the middle aisle instead of through the seats.

- When the orientation hall empties, the recruits no longer walk sideways along their bench rows through the other seats. Each one steps down into the gap below their bench, walks along it to the middle of the hall, then straight down the middle aisle and out the door.
- They leave one at a time, nearest the door first, and the scene waits until the last one is through before the floor rumbles and it fades.
- Code: the exit loop in `StoryAcademy.orientation` (scripts/story_academy.gd). New autotest scenario `PK_TEST=hallexit`.

## 2026-11-23 16:04 EST — `bugfix_stairs_split_into_two_sets` (v0.64.5)

Wide staircases read as one flight all the way up.

- The two-wide stairs up (Concourse to the upper deck, the lower deck to the Concourse) looked like one flight at the bottom and two side-by-side flights where they climbed into the wall: every stairwell tile drew its own banister. The stairwell is now drawn across the whole run, with a banister on each side only, matching the steps below. The home's single-wide stairs also gain their right-hand banister up the wall.
- Code: `ArtTiles._stairwell` takes the run from `_run_x` (scripts/art_tiles.gd). New autotest scenario `PK_TEST=stairshots` photographs every staircase.

## 2026-11-23 16:03 EST — `bugfix_doors_slightly_narrower` (v0.64.4)

Two-tile doors are a little narrower.

- Doors across two-tile doorways were a bit too wide. They are now drawn 3 px in from each side (26 px opening, 22 px door), still wide enough for a character, with the wall filling the edges. Single-tile doors are unchanged.
- The swinging bedroom doors upstairs at home are narrowed to match their frames.
- Code: new `ArtTiles.DOOR_INSET` and `ArtTiles._narrow` (scripts/art_tiles.gd) applied to `_door`, `_doorway` and `_threshold`; the `widedoor` prop in scripts/art_props.gd is `32 - DOOR_INSET * 2` wide. doorwalk: 108 checks, 0 stuck.

## 2026-11-23 16:00 EST — `bugfix_sign_letters_bleed_top_border` (v0.64.3)

Sign letters sit inside the plate instead of over its top border.

- Wall signs (CONCOURSE, ARCHIVE, the dorm names...) had their letters drawn a pixel too high, so the tops ran over the sign's top border. The plate is a pixel taller and the letters sit inside it with a pixel of plate above and below.
- Code: `World._build_signs` in scripts/world.gd (rim 11 px, plate 9 px, label at y 2).

## 2026-11-23 15:59 EST — `bugfix_tempestris_name_overflows_mission_hud` (v0.64.2)

Long planet names fit inside the mission HUD's top-right box.

- TEMPESTRIS was wider than the space beside the planet icon and ran off the right edge of the box. A name whose longest word won't fit beside the icon now gets the whole top row, with the planet and LEVEL beneath it.
- All planet names sit 2 px lower so they clear the box's top border.
- Code: `Mission._build_right` in scripts/mission.gd measures each word with `Art.text_width`.

## 2026-11-23 15:57 EST — `bugfix_npc_under_pala_maintenance_bot_scene` (v0.64.1)

NPCs step out of the way when a cutscene walks you onto their spot.

- In the Commons scene where the maintenance unit rolls toward Pala, the recruit standing where you walk to now steps two tiles aside before you arrive, then turns to watch.
- This works in every scripted walk: anyone standing on (or just above/below) the spot a walk ends on moves to the nearest free tile first, and their wander home moves with them.
- Code: `Story.walk` calls new `Story.make_way` / `Story._free_spot` in scripts/story.gd.

## 2026-11-23 08:21 EST — `feature_stargazing_window_scene` (v0.64.0)

Stargazing with Pala is now a proper scene: you go up to the observation deck's window together, then the view turns to the night sky and her constellations are drawn star by star as she describes them.

- You walk up to the glass; Pala comes in through the door and stands right beside you, both of you looking out.
- The view cuts to a full-screen night sky through the deck's window frame, with the two of you seen from behind, leaning on the sill. The sky pans from one constellation to the next.
- Her stars are already there in the sky; each line she says joins the ones she's describing: the Kitchen Chair (back, seat, legs, and it rocks on its short leg), the Cup My Brother Broke (rim, sides, handle, and the broken-off chip blinks), and a dog (head, back, tail, legs, and the tail wags). Each one's name lights up over it.
- Back on the deck, Pala tells you it's your turn to make one up next time, then leaves through the door.
- Code: `StoryWing._stargazing` rewritten; new `STAR_SHAPES`, `_sky_view`, `_strokes`/`_stroke`/`_draw_stroke` (drawn a pixel at a time: 1 px Line2D loses slanted runs to pixel snapping), `_tilted`/`_set_tilt`, `_star_trick` in scripts/story_wing.gd. New autotest scenario `PK_TEST=stargaze` in tools/autotest.gd.
## 2026-11-23 08:27 EST — `bugfix_single_wide_doors` (v0.63.5)

Every door to a room is now one wide door a person fits through, not two narrow doors side by side.

- Doors in walls (the hub's rooms and dorms, the academy corridor and waiting room, home's front door, Block 7, Midas' home) are drawn as one door across the whole doorway: steel ones are a single panel with a lit glass strip, a pull bar and a kick plate; wooden ones have two inset panels and one knob. The steel doors are no longer split down the middle.
- Open doorways (the Orientation Hall, Recovery Bay and Commons exits, the room doorways) have one frame around the whole opening instead of a post in the middle.
- The three bedroom doors in the upstairs hall at home are each one wide door that swings open as one.
- Code: `ArtTiles._run_x` finds a pixel's place across a run of door tiles; `_door`, `_doorway` and `_threshold` draw across the run (scripts/art_tiles.gd). `ArtProps.door(v, w)` and the new "widedoor" prop (scripts/art_props.gd); home_up uses one widedoor per doorway (scripts/maps.gd); World door props open by their width (scripts/world.gd). New autotest `PK_TEST=doorshots`.

## 2026-11-23 07:14 EST — `bugfix_door_entrances_and_exits` (v0.63.4)

People in scenes come and go through real doors, never through walls or out into the dark around a room, and every door is wide enough to walk through.

- Characters only faded in and out at doors in a room's top wall. Anywhere else they walked in a straight line until they were off camera: through the bottom wall of a room, into the black around small rooms, or through the Commons wall. Now every opening counts as an entrance and gets the fade: doors in a top wall, doorways in a bottom wall, and stairs. Walking off the edge of the screen is only for an open edge, like the plaza or the street. Inside a room, people head for the nearest door.
- Every door someone walks through is now two tiles wide, so a character fits through it: the hub building (Commons, Concourse, both decks, the dorm corridor), the pod wing and staging room at the Academy, the front doors at home and on Block 7, the three bedroom doors upstairs (now pairs of doors), and Midas' kitchen doorway.
- Rooms that people walked out of without a door now have one. The Orientation Hall and the Recovery Bay each have a doorway in the bottom wall, which the player can't use. The Commons' double doors back to the briefing halls are now an actual opening.
- Scene paths go around furniture. The recruits leaving the Orientation Hall step out of their bench row into the centre aisle, the badge officer leaves down the aisle, and the pilots leave the Commons along the open row below the archive console.
- The house standard has these rules now: godot-jrpg-style skill v1.4.0 and jrpg_art_style docs v1.3.0. `.standards.json` is re-stamped.
- Code: `scripts/world.gd` (entrance(), open_edge(), nearest_entrance(); map `solid_tiles`), `scripts/story.gd` (enter()/leave() through _way_in(); PK_TRACE=1 audit _trace()), `scripts/building.gd` (DD doors from DOORS, Commons south doorway, two props off the new sills), `scripts/maps.gd` (home, home_up, midas_home, block7, hall, corridor, waiting, recovery), `scripts/story_prologue.gd` (front-door exit), `scripts/story_academy.gd` (hall paths), `scripts/story_hub.gd` (pilots' walk-out path, exit door line).

## 2026-11-23 06:51 EST — `bugfix_emote_alignment` (v0.63.3)

Emote bubbles sit right on top of whoever is emoting.

- Bubbles used to pop at the same spot above everyone's feet, so they floated off to one side and sat at the wrong height on adults and on anyone sitting or lying down. Each bubble now points down at the middle of the character's head, two pixels above it, standing, sitting or lying and facing any way. It also stays attached through hops and when someone stands up or turns while it's showing.
- Code: `scripts/actor.gd` (head_top() reads the head from the frame on screen and caches it on the texture; _place_bubble(); EMOTE_GAP / EMOTE_TAIL; re-placed from refresh() and _set_lift()). New autotest `PK_TEST=emotecheck` (child and adults, stand/sit/lie, every facing, a mid-hop sample; worst gap error 0.1 px). The house standard now has this rule (godot-jrpg-style skill v1.3.0, jrpg_art_style docs v1.2.0), and `.standards.json` is re-stamped.

## 2026-11-23 06:46 EST — `bugfix_bedroom_console_in_bed` (v0.63.2)

Your bedroom at home is rearranged so nothing is squashed into anything else.

- The Starbox was jammed into the side of the bed. The room now has the bed in the corner (with its whole footprint blocked, since it's wider than one tile), the desk under the window, the wardrobe against the right wall, and the Starbox on the floor facing into the room, with the lamp beside it. The packed bag waits by the door and the toy sits in the open corner.
- The bedroom window moved over the desk, so you can look out of it now. It used to be behind the bed and the console.
- The bedtime scene matches: you're tucked into the bed in its new spot, and your mother comes to its side.
- Code: `scripts/maps.gd` (home_up() bedroom props and window), `scripts/story_prologue.gd` (_night() sleeper and quilt). New autotest `PK_TEST=homecheck` (every upstairs event reachable from the hallway, no two furniture sprites overlapping).

## 2026-11-23 06:43 EST — `bugfix_parade_mother_merges_with_crowd` (v0.63.1)

At the parade, your mother no longer walks into strangers or a look-alike.

- The crowd leaves your parents a patch of their own. Before, one woman in the crowd stood on your mother's own spot, dressed almost like her, so the two read as a copy of each other. Another stood exactly where your mother pushes to the barrier, so she walked into a stranger and back into her double.
- That crowd woman now has honey hair and a teal skirt, so she no longer reads as your mother.
- The guard who tells her to step back now walks along the open pavement in front of the barriers instead of on top of them.
- Code: `scripts/maps.gd` (parade() skips crowd slots around the family), `scripts/data.gd` (CROWD[1] colours), `scripts/story_scenes.gd` (barrier() guard path). New autotest `PK_TEST=paradecheck` (no two parade people stacked or side by side).

## 2026-11-23 06:32 EST — `feature_pilots_after_hours` (v0.63.0)

Once the interval's conversation is spent, the pilots leave the Commons and can be found around the building. Each pilot's room has a one-time scene.

- When the interval ends, Hiro, Pala and Midas walk out of the Commons. They stay out of it until the next interval, including after you reload a save. Before that they're in the Commons as always, so the main conversations are unchanged.
- Where to find them:
  - **Hiro:** in the training gym; in his room in front of his turn times once his sync climbs.
  - **Pala:** on the rec room floor watching channel four; later in her room or the archive.
  - **Midas:** in his room, writing home; lying on his bunk after the memory.
  - Talking to them there gives short, story-aware lines and never uses up the interval's conversation. You knock first, and they answer if they're in.
- New one-time scenes in the pilots' rooms:
  - **Hiro:** asleep sitting up in his flight gloves, still blocking in his sleep. You can take the gloves off for him.
  - **Pala:** she pulls you in, shuts the door, and shows you the pencil map she's drawing of every door without a nameplate.
  - **Midas:** he asks you to post a letter to his mother. If you post it at the Operations comm booth, a forwarded reply from his mother turns up on your desk after his death. If you let him keep it, you find it in his desk drawer afterwards and can still post it late.
- After Midas dies his room stays stripped and empty, except once: Pala sitting on the bare bunk frame.
- Code: `scripts/story_wing.gd` (away_spot(), scene_key(), build() places the pilots and dorm scene casts, _knock() for pilots who are in, their talk lines, post_letter(), _letter_at_desk(), midasdesk). `scripts/story_hub.gd` (_map() leaves the pilots out once the conversation is spent, _pilots_leave() in _close(), the comm booth posts a held letter first). `scripts/story_scenes.gd` (dorm room keys and casts; _hiro_asleep, _pala_map, _midas_letter, _pala_bunk; hiro_alone needs Hiro present). `tools/autotest.gd` (`PK_TEST=afterhours`: the walk-out, every pilot's spot, all four scenes, and every letter branch).

## 2026-11-23 05:26 EST — `feature_hub_building_layout` (v0.62.0)

The between-mission hub is now laid out like a real building, and the dormitories are open.

- The Pilot Commons is just the lounge now: couches, windows, the vending machine, the roster board and the people. Hiro, Pala, Midas and the recruits still hang out there, and that's still where you have your one conversation each interval.
- New Operations room, through the OPERATIONS door in the Commons: the deploy terminal, the comm booth for calls home, the sim pod, a planet hologram and the deployment log. The first time you use the terminal, the other pilots crowd in behind you.
- New Main Concourse, through the CONCOURSE door: a T-shaped hall with a building directory. Off it are the Engineering Bay (the workshop, parts shelves, diagnostics, and the sealed launch-cradle door), the Dormitories, stairs down to the Lower Deck and stairs up to the Upper Deck.
- Lower Deck: the rec room, mess hall and training gym. Upper Deck: the archive, observation deck, memorial hall and roof access. The rooms are no longer all one size: the mess hall is big, the archive narrow and deep, and the observation deck wide with a full window wall. The sealed doors and their unlock rules are unchanged.
- Dormitories: your room (your locker and its drawing moved here, plus your bunk and desk), Hiro's, Pala's and Midas' rooms, and a washroom. You knock before going into someone else's room. Each room shows who lives there and changes with the story: Hiro's doodles get torn down, Pala's binders disappear, and after Midas dies his room is stripped and his nameplate removed.
- Nameplates over every door and stairwell show where they lead. Each area flashes its name when you walk in. Once your conversation is spent, the marker points to the next step back toward the Operations terminal from wherever you are.
- Hiro, when he's far gone, now stands at the Commons window instead of the old sim pod.
- Code: new `scripts/building.gd` (Building: every hub map, PARENT/DOORS/ARRIVE links, arrival(), room sizes, room_door()/room_out()). `scripts/maps.gd`: commons() and wing_room() delegate to Building, and the old wing() corridor is gone. `scripts/world.gd`: _build_signs() for wall plaques. `scripts/story.gd`: routes commons/ops to StoryHub and the rest of the building to StoryWing. `scripts/story_wing.gd`: build(), go(), mark_route(), _knock(), first visits and _building_examine(); replaces enter_wing/_enter_room. `scripts/story_hub.gd`: terminal, comm and sim pod handled in Operations, mark_route() replaces the fixed marker, the pilots walk in for the first terminal visit, exit() and an examine fallthrough to StoryWing. `scripts/story_scenes.gd`: hiro_alone and room-scene positions and exit paths. `tools/autotest.gd`: `PK_TEST=building` (alias `wing`) tours every map through its doors; new `PK_TEST=buildcheck` checks that each map's arrivals are on open floor and that every exit, door, interactable and NPC can be reached. doorwalk, stuckcheck, hub and loop were updated for the new layout.

## 2026-11-19 21:08 EST — `bugfix_free_missions_no_powerups` (v0.61.5)

Free Missions are flown with no power-ups.

- Every Free Mission now deploys the bare Protektor: basic gun, no fire-rate or armor upgrades, no auto missile, no extended shield, whatever your profile has bought. Story missions still use your upgrades (or the bare kit on a stripped run).
- The ./run_mission dev tool keeps its --weapon / --upgrades flags.
- Code: `scripts/game.gd` (BASE_LOADOUT, loadout(free_mission), dev_loadout flag), `scripts/mission.gd` (setup() asks for the free-mission loadout in arcade mode), `scripts/main.gd` (run_mission sets dev_loadout). New autotest `PK_TEST=freeloadout`.

## 2026-11-19 15:08 EST — `bugfix_comms_message_start_scrolls_away` (v0.61.4)

Mission comms show every message in full: long transmissions page instead of scrolling their opening away.

- A message longer than the comms box is shown a box-full at a time. Each page types out, holds long enough to read with a blinking ">" for more, then clears for the next. Before, the box scrolled like a terminal and the first line was gone before you could read it ("Something huge is watching us" read as "huge is watching us").
- A queued message can still cut a hold short, but only after the last page has had a moment on screen (about half a second plus a beat per word), so closing lines aren't swallowed either.
- Code: `scripts/mission.gd` (_comms_pump types page by page via new _comms_pages(); _comms_show takes the end mark; minimum read time on the final hold). `tools/autotest.gd`: the comms test shoots the whole transmission and the hand-off to the next one.

## 2026-11-19 15:03 EST — `bugfix_cards_rank_glyph_clipped` (v0.61.3)

High-Low's card ranks sit fully on the card.

- The big rank letter in the card's corner used to poke two pixels above the card's top edge, which also cut the top off the A so an Ace looked like an H. It now sits three pixels inside the cream face.
- Code: `scripts/hub_game.gd` (_card_face places the rank from the font's ascent).

## 2026-11-19 15:02 EST — `bugfix_cards_banner_covers_card` (v0.61.2)

High-Low's banners no longer cover the card.

- READY?, WRONG and the result banner now sit in the felt strip under the card instead of across its face, so you can always see the card that just turned over. Ping-pong and the drill keep their banners where they were.
- Code: `scripts/hub_game.gd` (_big() picks the banner row per game).

## 2026-11-19 15:02 EST — `bugfix_brow_moods_per_type` (v0.61.1)

Every eyebrow is now one connected stroke in every mood, for both straight and arched brows.

- Arched brows no longer break apart when sad, crying or scared (the tail used to drop two rows below the raised inner end), and no longer kink into a V when angry.
- Angry brows are a clean slant down to the middle, the inner end sitting flush on the narrowed eye. Shock lifts the whole brow a row; arched brows keep their curve. Over glasses, the lifted shock brow stays level and clear of the frame.
- Code: `scripts/art_people.gd` (BROW_SHAPES table of [inner, outer, tail] rows per brow type and mood; _brow() reads it). `tools/autotest.gd`: `PK_TEST=brows PK_BROWS=types` renders both brow types side by side (two looks plus a face in glasses) in every mood, portrait and field, front and side.

## 2026-11-19 14:40 EST — `feature_character_brow_choice` (v0.61.0)

Choose your eyebrows when you register your pilot: straight or arched.

- Name entry has a new brows picker beside Look, labelled with the current choice ("< Straight >" / "< Arched >"). Left/Right or Z on it changes it with keys; tap either half to change it by touch. The portrait and walking preview update at once.
- The choice is saved with your slot and shows on your field sprite, dialog portraits and the save-slot portrait in every mood. Old saves start with straight brows.
- Everyone else's brows are unchanged: arched for feminine faces (a girl's or woman's voice, a skirt, or "fem"), straight otherwise.
- Code: `scripts/art_people.gd` (BROW_TYPES, _brow_type() replaces _feminine(), with a spec's "brows" winning), `scripts/game.gd` (Game.brows, in player_spec, save, load and slot info), `scripts/name_entry.gd` (brows picker, _change_brows()), `scripts/slot_screen.gd`, `tools/autotest.gd` (touch_screens taps the brows picker both ways).

## 2026-11-19 14:32 EST — `feature_brows_flush` (v0.60.0)

Eyebrows sit flush on the eyes and run a pixel longer, with an arched tail on feminine faces.

- Brows now sit in the row directly above the eyes (no gap) and have a third pixel running out past each eye's outer edge, so they read as a longer brow. Moods keep their shapes: inner ends up when sad or scared (the tail droops), inner ends down when angry, and the whole brow lifts a row in shock.
- Feminine faces drop that outer tail a pixel, an arched brow. That's anyone with a girl's or woman's voice, a skirt, or "fem": true in their look (now set on Nell and Sefa among the recruits).
- Code: `scripts/art_people.gd` (_brow() rewritten, new _feminine()), `scripts/data.gd` (fem on two EXTRAS).

## 2026-11-19 14:22 EST — `bugfix_mobile_standards` (v0.59.10)

Touch controls now meet the house mobile standard (jrpg_mobile_controls docs v1.0.1): minigame layouts, swipes, drag-scrolling lists and a setting for arrow games.

- Pilot Wing games each have their own touch layout. Ping-pong is played by tapping anywhere, side bars included. High-Low has big UP / DOWN buttons. The Sync-Reflex Drill follows the new "Arrow games" option: swipe anywhere, four arrow buttons, or both. The stick stays away, B quits, stray taps on the picture do nothing during play, and the help line switches to touch wording, centred clear of the corner buttons. On wide phones the buttons take over the whole side bars as big thumb zones that light while held.
- The Options screen has a new "Arrow games" row (Swipe / Buttons / Both, on touch devices), and tapping along a volume bar sets it directly.
- The Achievements wall is tapped directly: tap a tab to switch, tap a card to select it and again to look at it, and drag the grid to scroll. A flick keeps it gliding, and dragging never selects anything.
- The drill can be quit between arrows as well as during them (keys and touch).
- The house standard stamp is recorded in `.standards.json` (skills v1.1.0, docs v1.0.1).
- Code: `scripts/touch_controls.gd` (MINIGAME_LAYOUTS, swipe / zone / ud / arrows layouts, side-bar hit zones, drag-scroll + fling, _game_tap_allowed), `scripts/art_ui.gd` (arrow button art), `scripts/game.gd` (touch_arrows setting), `scripts/options_screen.gd`, `scripts/hub_game.gd` (TOUCH / TOUCH_KEYS, touch_layout / touch_running), `scripts/achievements_screen.gd` (tap(), scroll_by()). New autotest `PK_TEST=touch_mg` (every hub game by touch, achievements drag and flick, volume bar tap), passing at 1280x720 and 1560x720 along with the existing touch, touch_screens and console touch tests.

## 2026-11-19 14:10 EST — `bugfix_planet_difficulty_order` (v0.59.9)

Planets now sit in difficulty tiers: Terra Virex is the easiest, Ignara Prime and Glacien IX are harder, and Umbra Vacua, Viscera Nova, Mechanon Ascens and Tempestris are the hardest.

- Tier 2 (Ignara, Glacien): threats 5% faster than the level's ramp, 8% more far-side escorts, and quiets 0.1 s shorter. Tier 3 (Umbra, Viscera, Mechanon, Tempestris): 10% faster, 14% more escorts, and quiets 0.2 s shorter (Umbra keeps no escorts and gets faster, tighter silences instead). Level 1s get half of their tier, so they keep their designs but still rank in order.
- Glacien gets an extra nudge on every level (its slow freeze-and-thaw reads easier than its numbers), so it now sits clearly above Terra. Ignara 3 is eased a touch so it stays quite challenging without passing the top tier (in bot runs most of its damage comes in the Solar Crucible fight).
- Speed-weighted threat pressure per minute (L1 / L2 / L3): Terra 38 / 61 / 83, Glacien 38 / 66 / 90, Ignara 63 / 97 / 109, Viscera 43 / 72 / 91, Mechanon 48 / 69 / 95, Tempestris 76 / 109 / 159, Umbra 26 / 40 / 49 (few threats, but each punishes turning). Bot playthroughs at 2x: every level cleared except Umbra 02 (its turn sentries punish the bot's habit of always turning) and, in one of two runs, Ignara 03 (lost in the boss fight, then won with 4 hits).
- Code: `tools/build_levels.py` (TIERS, PLANET_TIER and NUDGE tables applied in Level.__init__ on top of RAMP), rebuilt `data/missions/*.json`.

## 2026-11-19 13:45 EST — `bugfix_level_difficulty_scaling` (v0.59.8)

Difficulty now ramps within each planet: level 1 is unchanged, level 2 is reasonably hard and level 3 is very hard.

- Level 1s are untouched; their rebuilt files are byte-for-byte the same.
- Level 2: threats move 12% faster, one arrival in five brings a drone from the far side (so there's always something to turn for), and quiet stretches cap at 1.8 s.
- Level 3: threats move 24% faster, one arrival in three brings a far-side drone, and quiet stretches cap at 1.5 s.
- Rocks, fast drones and chargers, which are already quick, get half the speed-up, so they stay readable. Escorts are basic drones. Umbra Vacua gets no escorts (its threats are few on purpose); its quiets shorten instead (3.2 / 2.8 / 2.4 s).
- Bot playthroughs (standard kit, no foresight): level 2s take 0-4 hits, level 3s 1-5 (some are bot losses, mostly in boss fights). Before, level 2 and 3 played much like level 1.
- Code: `tools/build_levels.py` (RAMP and SPARSE tables, _escorts() and _speed_up() passes in build(), per-level max_gap), rebuilt `data/missions/*_level_02.json` and `*_level_03.json`.

## 2026-11-19 13:23 EST — `bugfix_wave_pattern_variety` (v0.59.7)

Waves vary much more within a level: patterns come from fresh angles, in new shapes, and rarely repeat.

- Every pattern in a level is now turned to a new angle (and half the time mirrored), so a pattern that returns never comes from the same places. It's seeded per level, so each level still plays the same every run.
- New shared shapes that every planet mixes into its own vocabulary: pincers (two at once from split sides), fan sweeps (rocks walking across an arc), tight clusters (one block takes the knot), feints (a lane lights up but the threat comes from elsewhere), stutter rhythms (uneven beats you can't tap along to) and orbiters (circle-shooter drones that hold off and fire). Enemy types that were never used now appear: slow asteroids, random spirals and circle shooters.
- All 21 levels were rewritten so no pattern is used more than twice in a level, apart from each planet's signature (up to three times, each turned and tuned differently). Ignara's levels 1 and 2 no longer share the same mix. Level 1 intensity is unchanged, and every level stays within its target length.
- Mirror Twins: the front twin opens just after it fires and the back twin opens when you block its shot (then turn on it). Before, the back twin could stay behind you indefinitely.
- Code: `tools/build_levels.py` (pattern variation wrapper with a per-level seeded rng, new helpers pincer / fan_sweep / cluster / feint / stutter / orbiters, all planet scripts), rebuilt `data/missions/*.json`, `data/bosses.json` (mirror twin windows).

## 2026-11-19 12:58 EST — `bugfix_wave_dead_time` (v0.59.6)

Missions keep up the action: the long empty stretches between waves are gone, and the remaining pauses are deliberate.

- The level builder now closes up every quiet between arrivals longer than 2.2 s (3.2 s on Umbra Vacua, whose silences are part of its identity), pulling the rest of the level earlier, freeze release times included. In bot playthroughs the field-empty gaps of 2 s or more dropped from 3-21 per level to none outside the deliberate beats, and total empty time fell on every level (Viscera Nova 02: 52 s to 31 s).
- The one long pause left in a level is a breather placed right before its signature stretch on levels 2 and 3, so the quiet now means "brace yourself".
- Bosses arrive as soon as the arena is clear (the extra 2-3.5 s of waiting before each boss is gone).
- Level 1s got a little more of the same-intensity content to stay near 90 s after the gaps closed (their difficulty is unchanged).
- Code: `tools/build_levels.py` (Level.max_gap, breather(), _flow() compaction in build(), gate/boss waits removed, level 1 additions), all `data/missions/*.json` rebuilt. `tools/autotest.gd` levelcheck now prints idle time and every empty gap of 2 s or more; `tools/level_report.py` counts bosses that arrive together (Mirror Twins) as one fight.

## 2026-11-19 12:32 EST — `bugfix_glacien_frozen_cluster_size` (v0.59.5)

Glacien IX's frozen meteor clusters are about 30% smaller, so they can be blocked fairly.

- Every ice wall in the three Glacien levels has fewer rocks (3 to 2, 4 to 3, 5 to 4, 6 to 4) at the same spacing, so the wall is narrower rather than gappier. The drones behind each wall and all the timings are unchanged.
- The Frost Sentinel calls 2 frozen rocks instead of 3 (4 instead of 3 when hurt), and the Boreal Colossus's ice bursts fire 5-6 shards instead of 7-9, over a proportionally narrower arc.
- Bot playthroughs: Thin Ice, Crowding and Deep Freeze all cleared with 0-1 hits.
- Code: `tools/build_levels.py` (glacien_ix accumulation_wall calls), rebuilt `data/missions/glacien_ix_level_0*.json`, `data/bosses.json` (frost_sentinel adds, boreal_colossus arc_burst).

## 2026-11-19 12:28 EST — `bugfix_boss_vulnerability_windows` (v0.59.4)

Bosses are armored most of the time now and only take damage in short, signalled windows, so they can't be rolled over by holding fire.

- No boss phase is open all the time any more. Each boss opens after its signature attack has played out (Aegis Relay, Boreal Colossus, Cyclarch, Paragon and the Observer after their arc bursts, Solar Crucible and Storm Eye after their spinning streams, the Observer's middle phase after it calls adds, the Gestalt Heart's last phase after its burst), after you block one of its shots (Flare Carrier, Void Sentinel, Mirror Twins), or on short cycles that are shut longer than open (Pulse Node, Aegis Relay phase 1, Crucible and Cyclarch middle phases).
- Every window opens with a green ring, a flash and a chime, and closes with a clank. The HP bar is red only while shots land.
- A window takes at most 12% of a boss's HP (30% for a mini-boss) before it slams shut early, so dumping damage can't skip the fight's rhythm.
- Boss HP is lowered to match (Aegis 54, Colossus 66, Crucible 40, Cyclarch 50, Gestalt 66, Observer 54, Paragon 48, Mirror Twins 9 each). With a perfect-aim bot, bosses take 50-70 s and mini-bosses 15-35 s.
- Code: `scripts/boss.gd` (after_attack `on` filter with recovery wait _attack_len(), _window_edges() cues, per-window damage cap _window_cap() / window_cap in the def), `data/bosses.json` (open rules, HP, fight_sec). The autotest bot now also fires at whatever is in front while its back blocks rocks (as a player would).

## 2026-11-19 11:52 EST — `bugfix_boss_early_damage` (v0.59.3)

Bosses can no longer be shredded before their fight starts: they stay armored until their opening attacks have played.

- After a boss or mini-boss glides in it is shut (HP bar steel, shots spark off) until every one of its first-phase attacks has gone off once, plus a beat. When the armor drops it flashes, a green ring pulses out and a chime plays, and from then on its normal open/shut rules apply. Aegis Relay now first takes damage around 8.5 s in, the Observer around 10 s.
- Bosses can opt out with intro_armor: false in data/bosses.json, or set the length with intro_armor_sec.
- Code: `scripts/boss.gd` (_intro_armor_sec(), _intro_t in tick(), _expose_cue()). New autotest `PK_TEST=bosscheck PK_BOSS=<id>` fights one boss with the bot and logs, every second, whether it can take damage, and when damage first landed.

## 2026-11-19 11:49 EST — `bugfix_pingpong_look_and_feel` (v0.59.2)

Rec-room ping-pong redrawn and retimed so it looks and feels like the rest of the game.

- New scene: a lit rec room (banded wall, wood wainscot, tiled floor, pennants) with a hanging lamp pooling light on a proper table (top face with lines, apron, legs, net with posts and tape) and both players at 2x with red and blue paddles that cock back and sweep through a swing.
- The ball flies a real arc: over the net, one bounce on the receiver's half (with a tick), up to the paddle, with a shadow on the table or floor and a trail once the rally gets fast. On a miss it sails past and bounces on the floor.
- Timing is readable and fair: a ring closes on the sweet spot as the ball comes in and turns lemon when it's time to swing. The window is in seconds (not pixels), generous at the start and tightening over 25 hits, so fast rallies stay playable. A whiff locks the swing briefly, so mashing doesn't work.
- Juice: hit-stop and a little shake on PERFECT, sparks, a knock that climbs in pitch with the rally, a chime every 10, the rally count popping on a wall scoreboard, and your pilot smiles on a perfect and looks sad on a miss.
- Code: `scripts/hub_game.gd` (_pingpong rewritten with a time-based window, _flight_h ball arc, _draw_pong / _draw_rec_room / _draw_table / _draw_paddle). Best score and the Table Tennis Ace achievement are unchanged.

## 2026-11-19 11:44 EST — `bugfix_console_protektor_shield_side` (v0.59.1)

The Protektor cartridge's shield now guards your back instead of your front.

- On the Starbox's PROTEKTOR game the shield arc sits opposite where the robot faces: you shoot drones forward and turn your back to rocks and bolts to block them. The drawn arc and the block check use the same angle, so what you see is what blocks.
- Code: `scripts/cg_protektor.gd` (new _shield_dir(), used by _in_shield() and the arc in _draw(); the test bot now turns its back to incoming rocks).

## 2026-11-18 23:31 EST — `feature_character_eyebrows` (v0.59.0)

Everyone has eyebrows now, and they move with the mood.

- A two-pixel brow over each eye, on the field sprites and so on every dialog portrait, sitting in the row between the hairline and the eyes. They're coloured from the hair and darkened so even light hair (Hiro's) reads against skin.
- The brows act: level when calm or smiling, inner ends lifted when sad, crying or terrified (with a third pixel trailing out so the worry reads), inner ends pulled down when angry, both raised in shock, faint when hollow. The few one-off brow pixels some moods had before are folded in (the old angry brow was tilted the worried way round).
- People in glasses or sunglasses keep their frames as their brows (a brow over a frame doubled the line), except a startled lift in shock. Hiro's patched eye has none.
- Code: `scripts/art_people.gd` (_brow(), called from _face()), `tools/autotest.gd` (`PK_TEST=brows` saves a sheet of the cast in every mood, portrait and field, front and side).

## 2026-11-18 22:09 EST — `bugfix_stuck_after_door` (v0.58.5)

You can't get stuck after a door any more, and walking mode always comes back.

- The likely culprit: coming back from the Pilot Wing put you down inside the archive console's footprint in the Commons, where every step counts as blocked, so you were frozen right after the door. You now arrive in front of the door.
- Safety nets, so it can't happen anywhere else: if you're ever standing inside a wall or a piece of furniture while you have control, you're moved to the nearest open tile (cutscenes that seat people on benches are left alone). And if the field stays locked with nothing going on (no conversation or scene running, no dialog, fade, menu or cutscene picture, nobody walking a scripted path) for a few seconds, control is handed back; an interaction that hangs and goes quiet for 10 seconds is released too.
- Tested by walking every door and exit (the home stairs, the front door, Block 7, the Commons, the Pilot Wing and all seven rooms) twice over, back to back with keys held, checking walking mode and an open direction after each: 40 of 40 clean, plus a deliberately stuck lock that released itself in about 5 seconds.
- Code: `scripts/maps.gd` (the Commons arrival tile from the wing), `scripts/world.gd` (blocked_by_map(), _unstick_player(), _safety_net()), `scripts/story.gd` (active / last_activity / touch() so the field can tell a running scene from a dead lock), `tools/autotest.gd` (`PK_TEST=doorwalk`, `PK_REPS`).

## 2026-11-18 21:41 EST — `bugfix_characters_pop_in_and_out` (v0.58.4)

Nobody pops into or out of view any more: people in field scenes walk in and out through doors or from off-screen, per the house JRPG rule.

- New staging helpers, ported from the house standard: enter() brings someone through a door (they fade in inside the dark opening and step down onto the floor) or walks them in from beyond the camera's view; leave() walks them back out the same way (fading out in a doorway) and only removes them once they're out of sight.
- Fixed scenes: the Instructor who comes for Kit, the medic who asks Sefa her name, and the parade guard now walk in and out instead of appearing and vanishing; Nell, Dov, Kit and the maintenance unit walk to their places instead of teleporting; Midas in the mess hall, Hiro and Pala on the rooftop, Pala at the memorial and Midas with his tomatoes are in the room as it fades in, and leave through the door; Pala arrives at the observation deck through the door behind you and leaves the same way.
- Older scenes: the badge-hall officer walks back out instead of vanishing; recruits file out of the orientation hall and step into the lift doors and fade instead of blinking out; the staging-room Instructor comes in through the door; the recovery-ward Instructor walks in, and you walk over rather than being moved; the recruits boarding the parade shuttle fade into its door.
- Code: `scripts/story.gd` (enter(), leave()), `scripts/world.gd` (view_rect(), door_sill(), offstage(), char_at()), `scripts/story_scenes.gd` (room_cast()/room_key(), all scenes), `scripts/story_wing.gd` (room casts before the fade, Pala, Midas), `scripts/story_academy.gd`, `scripts/story_prologue.gd`, `tools/autotest.gd`.

## 2026-11-18 20:33 EST — `bugfix_field_cutscene_player_stuck` (v0.58.3)

You can no longer get stuck after talking to someone who starts a field cutscene.

- Pinned by people: walking is blocked near anyone standing close, and a cutscene could leave people right beside you (Tomas and Juno after the bracelet scene ended up close enough on both sides to block every direction). Now a person overlapping you can never pin you (any step that doesn't go further into them is allowed), and Tomas and Juno stop a step further away.
- Scenes that change maps: when an interaction moved you to a new map partway through (entering Pilot Wing rooms, the street door, coming back to the Commons, Midas' memory), the new map started unlocked while the scene was still playing, so you could walk off, open the menu or start a second conversation on top of it. Now control stays locked until the interaction finishes and is then handed back on whichever map you ended up on.
- Code: `scripts/world.gd` (blocked() lets you step out of an overlap), `scripts/main.gd` (load_map() keeps a busy world's lock on the new map), `scripts/story.gd` (talk/examine/trigger/exit release the new map when the interaction ends), `scripts/story_prologue.gd` (_friends_gift spacing), `tools/autotest.gd` (`PK_TEST=stuckcheck`).

## 2026-11-18 17:58 EST — `bugfix_rooftop_tomato_not_wilted_on_return` (v0.58.2)

Midas' rooftop planter now stays wilted after he's gone until you water it, instead of springing back to ripe tomatoes on the next visit.

- While Midas is alive his planter has tomatoes; once he's dead it is wilted on every visit until you water it, and then it stays watered-green.
- Code: `scripts/maps.gd` (wing_room('rooftop') picks the planter's look from the story), `tools/autotest.gd` (`PK_TEST=tomato`).

## 2026-11-18 17:58 EST — `bugfix_departure_walks_backward` (v0.58.1)

The dawn send-off in Block 7 walks steadily down the street instead of stepping back a tile to reach Tomas.

- The stops now run in order along the sidewalk: Mr. Hale, Benno, Tomas, Juno, Pip and Mrs. Okafor (Tomas used to come after Juno, one tile behind her).
- Code: `scripts/story_prologue.gd` (_departure() stop order).

## 2026-11-18 17:42 EST — `feature_field_story_scenes_expansion` (v0.58.0)

Nine new staged moments in the field, each played once when the story is ready for it.

- The Commons, when you come back from a deployment (at most one per return): Nell's secret ration-candle birthday behind the couch (sing along or keep watch); Pala copying files at the archive console as the maintenance unit polishes its way toward her (distract it, or stay out of it); Hiro alone at the sim pod in the dim light, blocking things that aren't there and counting ('You made me lose count.'); the Instructor walking in to 'transfer' Kit, who looks back from the door while nobody looks at Kit (Kit is gone from the Commons after); a medic asking Sefa her name ('...Pilot.').
- The Pilot Wing: Midas pocketing a bread roll in the mess hall 'for later, in case' (while he's alive); Hiro and Pala arguing on the rooftop ('I'm the fastest thing in this building.' 'That's what scares me.'); Pala leaving Midas' mother's tomato recipe by his name on the memorial wall (after he's gone).
- The parade: your mother pushes through to the barrier, waving both arms, until a guard steps in front of her.
- Each scene is staged with actors walking in and out, emotes, pans and a choice or two, and is remembered so it never repeats.
- Code: new `scripts/story_scenes.gd` (StoryScenes), `scripts/story.gd` (scenes), `scripts/story_hub.gd` (Commons moment on return; Kit's transfer), `scripts/story_wing.gd` (room moments), `scripts/story_prologue.gd` (the barrier), `tools/autotest.gd` (`PK_TEST=scenes`, `PK_SCENE`).

## 2026-11-18 17:38 EST — `feature_npc_conversation_expansion` (v0.57.0)

Everyone you can walk up to has more to say, it changes with the story, and they move on a line each time you come back.

- Home (the evening before): your mother and father each have a run of lines that reacts to what you said about the letter, whether you went out into Block 7, and Juno's bracelet ('Keep it on. Don't let them take it off you.').
- The parade: Hiro, Pala, Midas, the announcer and your parents in the crowd now talk before you line up, and the crowd and the other recruits have a wider spread of lines ('Which one's yours, sweetheart? Oh, you don't get to pick?').
- The academy corridor: the Instructor, Hiro, Pala, Midas and the recruits each have more than one line ('There are more pods than recruits.').
- The Commons: the background recruits are now people with names and portraits (Nell, who counts the chairs at dinner; Dov, who wants a ping-pong rematch; Sefa, who can't hear her sister's voice any more; Kit, who watches the leaderboard; Bram, who tells the same joke). What they say follows the story: how many deployments you've flown, a win or a loss last time, your sync level, calls home, your rally record, Hiro's state, and Midas' death ('Midas laughed at all my jokes. Even the bad ones.'). As the intake 'transfers', fewer of them are left. The maintenance unit gets a paper smile, then a name.
- The escape: Pala has a few lines in the launch wing.
- Lines never repeat twice in a row; once someone's lines are used up, their last few cycle.
- Code: new `scripts/npc_talk.gd` (NpcTalk: conditions, rotation) and `data/npc_talk.json` (built by `tools/build_npc_talk.py`), `scripts/data.gd` (RECRUITS), `scripts/game.gd` (recruits in cast()), `scripts/story_prologue.gd`, `scripts/story_academy.gd`, `scripts/story_hub.gd` (named recruits; last_result), `scripts/story_endings.gd`, `tools/autotest.gd` (`PK_TEST=npctalk` prints every person's lines under three story states; `PK_TEST=commonstalk`).

## 2026-11-18 17:32 EST — `feature_protektor_propaganda_lore` (v0.56.0)

How they sell us: 13 pieces of Protektor propaganda to find and file, a FILES page to read them, and two scenes where the truth breaks through.

- Helion sells the Protektor as a chrome robot that never sleeps; the program is children in chairs. The pieces: the Block 7 noticeboard poster, the recruitment flyer in the bin, your plastic Protektor, Pip's cardboard costume (from Helion's printed pattern), the Starbox PROTEKTOR cartridge, Helion News's 'brave machines' (watch channel 1 a few seconds), the ROBO-PROTEKTOR! cartoon (channel 2), the hollow display Protektor at the parade (examine it before you line up), the Commons vending machine's robot sticker, PROTEKTOR CRUNCH cereal in the mess hall, and two archive files: 'a deliberate simplification', and the new MARKETING BRIEF 7-C (after four deployments): 'The public must never picture a child.'
- Each find files with a toast (FILED n / 13). The field menu has a new Files page: found pieces with where they were and what they say; missing ones show where to look.
- Reveal 1: reading Marketing Brief 7-C the first time cuts through every robot you grew up with (the poster, the parade machine, the toy, the cartridge) to 'There was never a robot. There was always a child in a chair.'
- Reveal 2: after six deployments, Helion News on the rec room TV runs a special bulletin over your last planet: a robot painted over a defense, the shield swinging wide before each block the way you swing it. Afterwards: 'They painted a robot over me,' and the recruit on the couch: 'Wasn't that robot AMAZING? I want to be just like it.'
- Achievement: Read Between the Lines (file all 13). Finds are kept in the profile.
- Code: new `scripts/propaganda.gd` (Propaganda), `scripts/propaganda_screen.gd` (FILES), `scripts/pilot_status.gd` (Files entry), `scripts/story_prologue.gd`, `scripts/story_hub.gd`, `scripts/story_wing.gd` (finds, brief entry, both reveals), `scripts/tv_shows.gd` (the special bulletin), `scripts/tv_screen.gd`, `scripts/console_screen.gd`, `scripts/maps.gd` (parade mech and cereal events), `scripts/main.gd` (toast headers), `scripts/achievements.gd`, `scripts/art_achieve.gd`, `tools/autotest.gd` (`PK_TEST=propaganda`).

## 2026-11-18 17:27 EST — `feature_hub_room_minigames` (v0.55.0)

Three little games in the Pilot Wing, each under a minute, with best scores, achievements and a few credits for a good result.

- Rec Room ping-pong (the table): a rally against a recruit. Press Z (tap) as the ball reaches your paddle; PERFECT / GOOD / EARLY / WHIFF / MISS calls, the ball speeds up each return, and the rally ends on your first miss.
- Rec Room high-low (the card table): Up if the next card is higher, Down if lower (ties win); cards flip with a little animation. Score: your streak.
- Training Gym sync-reflex drill (the console): ten arrows light up one at a time; press that direction as fast as you can. Score: average reaction in ms (a wrong press costs 250 ms). Beat 300 ms and the system says 'well done' for the first time, and it doesn't feel like praise.
- Each game has a short intro and reacts to how you did; a decent result pays 5 credits, once per game per interval. Best scores are kept in the profile. Achievements (GAMES): Table Tennis Ace (20-hit rally), Card Shark (7 in a row), Too Fast to Feel (drill under 300 ms).
- The games don't change relationships: Midas' fate is tied to his relationship level, so a game with him can't be allowed to move it.
- Touch: the games are arrow screens (the stick steers, a tap is Z, B leaves).
- Code: new `scripts/hub_game.gd` (HubGame), `scripts/story.gd` (hub_minigame(): intros, reactions, credits), `scripts/main.gd` (hub_game()), `scripts/achievements.gd` (hub_result(), three achievements; the Starbox 'played' count now only counts Starbox games), `scripts/art_achieve.gd`, `scripts/touch_controls.gd`, `tools/autotest.gd` (`PK_TEST=hubgame`, `PK_HG`).

## 2026-11-18 17:22 EST — `feature_hub_extra_rooms` (v0.54.0)

The Pilot Wing: seven rooms off the Commons to wander between missions, with lore, games and a few quiet moments. None of it uses up the interval's one conversation.

- A new door in the Commons' top wall (left of the dorm) opens onto the Pilot Wing corridor; each room has a door there (face it and press Z), and you leave a room by walking out of its doorway. Rooms open with seniority: Rec Room, Mess Hall and Training Gym from the start, the Archive after two deployments, the Observation Deck after three, the Memorial Hall after four (or once Midas is gone), the Rooftop Garden after five. Sealed doors say when they'll open.
- Rec Room: the same TV as home (all six channels), a Starbox bolted to the shelf (HIRO WAS HERE), a ping-pong table, a card table, and a recruit glued to the couch who is obsessed with Hearts of the Shield Grid and reacts to whichever episode you've reached. Mess Hall: Nutri-Loaf (three ways, all sliced), water (blue), the calorie allowance by sync tier, and two gossiping recruits. Archive: two lore terminals with six entries that unlock over time (Helion's history, the Initiative, the planet roster, and pilot records for LISE HALE and A. DELACROIX, the children Block 7 lost), the locked transfer-records cabinet, and Pala's hidden printouts. Training Gym: sim pods (training), treadmill, a punching bag that swings, the turn-time board (Hiro, Hiro, Hiro, Hiro), and a reflex-drill station. Observation Deck: a wall of window and a telescope. Memorial Hall: a wall of names that grows with the roster (Lise Hale and Delacroix are on it; Midas, with a tin rocket tucked beside his name), ration candles you can light, and a secret guestbook. Rooftop Garden: hydroponic planters under the open night sky.
- Staged scenes: the first night on the Observation Deck, Pala comes in and shows you the constellations she made up (The Kitchen Chair, The Cup My Brother Broke, and a dog), drawn in light across the window. The first visit to the Rooftop finds Midas tending tomatoes like his mother's, or, once he's gone, his labelled planter going dry, which you can water.
- Art: new props (ping-pong table, telescope, hydroponic planters, candles, punching bag, treadmill).
- Code: new `scripts/story_wing.gd` (StoryWing: unlocks, doors, first-visit scenes, room talk/examines, lore), `scripts/maps.gd` (wing(), wing_room(id); Commons door), `scripts/story.gd` (routing; hub_minigame() stubs for the games), `scripts/story_hub.gd` (the door), `scripts/art_props.gd`, `tools/autotest.gd` (`PK_TEST=wing`, `PK_ROOM`, `PK_DEAD`).

## 2026-11-18 17:10 EST — `feature_neighborhood_opening_area` (v0.53.0)

Block 7: the street outside your front door, with the neighbours and friends you're leaving, and a dawn send-off on the way to the parade.

- In the evening the front door now opens onto Block 7 (step through it; the same door brings you home): tenement fronts with lit windows, your door and Mrs. Okafor's, flickering street lamps and a lazy block cat on the sidewalk, a road, the ration kiosk with its striped awning, the noticeboard papered with a chrome-robot Helion poster (STEEL THAT NEVER SLEEPS), a bench, and a scrap of park with swings and a slide. Everything has something to say when examined (your initials on the swing, the dark Delacroix window, the smoothed-out recruitment flyer in the bin...).
- Neighbours, each with a run of lines that moves on each time you return: Mrs. Okafor (on her chair; they took the Delacroix boy twelve years ago, and the camera pans to his family's dark window), Mr. Hale (his daughter went up six years ago; a form letter every spring), Benno at the kiosk (the free tea tin), childhood friends Tomas (not picked: relieved or jealous?) and Juno, and the little ones Pip (in a cardboard Robo-Protektor costume) and Wren.
- Animated scenes: walk into the park and Pip and Wren are playing Robo-Protektor versus the Slime Lord (KA-POW!, Wren goes down), then Pip runs over: 'Are you gonna be a ROBOT now?!' Talk to Tomas or Juno and they come over from the bench with a bracelet braided from blue parade ribbon.
- Dawn: after the night scene the whole block lines the sidewalk and you walk its length with your parents a step behind; each neighbour sees you off (Hale, Benno's 'free' gift, Juno's 'Wear it!' if you have the bracelet, Tomas, Pip's BEEP BOOP salute, Mrs. Okafor), then on to the parade. The street is optional in the evening; the send-off always plays.
- Art: a new 'block' tile theme (soot brick fronts, lit curtained windows, wooden doors), new props (kiosk, noticeboard, swings, slide, cat, bin, street lamp) and a cardboard-robot costume look for characters.
- Code: `scripts/maps.gd` (block7(time)), `scripts/story_prologue.gd` (front-door exit, BLOCK7_TALK, _neighbour(), _friends_gift(), _kids_game(), _departure(), new examines), `scripts/story.gd` (block7 routed to the prologue), `scripts/data.gd` (the Block 7 cast), `scripts/art_tiles.gd`, `scripts/art_props.gd`, `scripts/art_people.gd` (boxbot), `tools/autotest.gd` (`PK_TEST=block7`).

## 2026-11-18 17:02 EST — `feature_tv_serial_cheesy_drama` (v0.52.0)

HEARTS OF THE SHIELD GRID: channel 4's six-episode soap opera, acted with total commitment and no restraint.

- One new episode each time it airs (with 'Previously on HEARTS OF THE SHIELD GRID...' first), and the place is kept in the profile, so it carries across playthroughs; after the finale it reruns from the top, marked RERUN.
- The cast: Captain Brick Steele (sunglasses, epaulettes, a sash), Lady Veronica (auburn, floral, pink), the villainous Dr. Noir (moustache), Nurse Pearl, a priest, and Brick's evil twin Brack (dark coat, moustache). Episodes: 1 A Love in Orbit (Brick slowly removes his sunglasses... 'Not so fast!'), 2 The Slap Heard Round the Grid (SLAP!, 'How could you not tell me you had a TWIN?' '...I don't.'), 3 Who Is Brick Steele? (amnesia: '...Brick? What a ridiculous name.'), 4 Two Bricks, One Heart (the evil twin arrives; Veronica faints), 5 I Object! (the wedding, both twins burst in), 6 Hearts Forever? ('I am your FATHER.' 'NOOOOO!' ...it was all a dream? 'Or... WAS it?' He takes off his sunglasses: another pair underneath. THE END?).
- Dramatic zooms on every gasp, freeze frames in sepia with TO BE CONTINUED, music stings. Watching the whole run earns Must-See TV (GAMES).
- Art: a new `shades` look (sunglasses) for characters.
- Code: `scripts/tv_serial.gd` (TvSerial: episodes, recaps, cast, progress), `scripts/tv_sets.gd` (observation deck, parlor, hospital, chapel, bedroom sets), `scripts/tv_stage.gd` (freeze_frame), `scripts/art_people.gd` (shades), `scripts/achievements.gd` + `scripts/art_achieve.gd` (Must-See TV, tv icon), `tools/autotest.gd` (`PK_EP`).

## 2026-11-18 16:52 EST — `feature_home_tv_channels` (v0.51.0)

The home TV works: flip through six channels of short animated shows on the family set.

- Examine the TV in the living room (after the first look at the silent parade loop) and choose Watch: the set fills the screen, a wood-cabinet CRT with its picture under scanlines. Up/Right and Down/Left flip channels through a burst of static with a green CH number; X (B) switches it off. Each show is staged with real field actors, props and backdrops inside the picture, with a one-line caption band, and loops with a test-card ident between runs.
- CH1 HELION NEWS: anchor Corvin Vale at his desk, a scrolling red ticker ('SHIELD GRID AT 100% * RATIONS UNCHANGED...'), footage of a Protektor over Terra Virex, proud families cheering 'the brave machines', and 'the Protektor never sleeps... so you can.' CH2 ROBO-PROTEKTOR!: the robot cartoon (the Space Slime Lord, KA-POW!, 'eat your rations... and ENLIST!'). CH3 RATION KITCHEN: Chef Dilly's Nutri-Loaf three ways ('...also sliced.', laugh track). CH4 is held for the serial (stand-by card for now). CH5 PLANET OF THE WEEK: Sunny Rollins' forecast for a planet that changes by the day. CH6: snow... and every so often, for a blink, REMAIN CALM.
- In the evening your parents react to whatever you left it on (your father on the news, your mother on the cartoon you used to punch the air to, and so on). The TV remembers its channel.
- Touch: the TV is an arrow screen (the stick flips, B switches off).
- Code: new `scripts/tv_screen.gd` (TvScreen: set, channel flipping, show runner and safe cancelling), `scripts/tv_stage.gd` (TvStage: actors, props, captions, zoom, flash, shake, stings, ticker), `scripts/tv_shows.gd` (the shows), `scripts/tv_sets.gd` (backdrops and foreground pieces), `scripts/tv_serial.gd` (channel 4 placeholder); `scripts/main.gd` (tv()), `scripts/story_prologue.gd` (_tv(), TV_REACTIONS), `scripts/touch_controls.gd`, `tools/autotest.gd` (`PK_TEST=tv`, `PK_CH`, `PK_EVERY`, `PK_FLIP`).

## 2026-11-18 16:43 EST — `feature_console_sword_story_mini` (v0.50.0)

SWORD STORY, the third Starbox cartridge: a one-screen action RPG on a meadow, wave after wave.

- The hero moves in eight directions (arrows / stick), Z (A) slashes in a short arc in front with knockback, X (B) rolls (a quick dash you can't be hit during). Five hearts; beaten foes sometimes drop a heart.
- Foes: slimes hop at you, bats swoop, knights block from the front (hit them from the side or behind), archers back off and shoot (a slash can knock an arrow away). Every fifth wave is the SLIME KING: it quivers and flashes before charging across the meadow and spits out slimes, with its health bar over its crown.
- Scoring: each foe's value times the combo (+10% per hit while hits keep coming within 1.5 s, shown as 'N HIT'), plus a bonus per wave cleared. WAVE / WAVE CLEAR / KING DEFEATED! / THE END banners and a little fanfare on the title card.
- Achievements (GAMES): Squire (clear wave 5), Knight of the Meadow (wave 10), Hero of the Story (wave 20), Flawless Blade (beat the Slime King untouched), Blade Dancer (30-hit combo).
- Code: new `scripts/cg_sword.gd`; `scripts/achievements.gd` (GAME_ACH sword), `tools/autotest.gd` (`PK_WAVE` to start the console scenario at a later wave).

## 2026-11-18 16:38 EST — `feature_console_duel_striders_mini` (v0.49.0)

DUEL STRIDERS, the second Starbox cartridge: a pocket grid duel against an endless ladder of CPU striders.

- A 6x3 grid, your three blue columns against the CPU's red ones. Step between your panels with the arrows / stick (held stick repeats), Z (A) fires your buster down the row, X (B) plays the card in hand: WIDE SWORD (hits the enemy's whole front column), BOMB (lands three panels ahead) or GUARD (blocks the next hit). Each card reloads on its own timer (bars on the hand at the bottom right) and the hand moves on to the next ready card.
- Opponents (SPARK, BOLT, HEX, VOLT...) come one after another, each with more health, more speed and more moves: shots, then ground waves, column strikes and bombs. Every strike flashes its panels yellow first. VS / FIGHT! / K.O.! banners; your five hearts carry over and heal one per win.
- Scoring: 10 per hit, and per win 1000 + 200 per heart left + a speed bonus.
- Achievements (GAMES): Rookie Strider (3 wins), Grid Champion (10), Legend of the Grid (25), Not a Scratch (win a round untouched), Buster Purist (win a round with the buster alone).
- Code: new `scripts/cg_duel.gd`; `scripts/achievements.gd` (GAME_ACH duel).

## 2026-11-18 16:35 EST — `feature_console_protektor_mini` (v0.48.0)

PROTEKTOR, the first Starbox cartridge: the toy version of the real thing, starring a cartoon tin robot.

- Title card (PROTEKTOR / STEEL THAT NEVER SLEEPS, the robot bobbing over its planet), then an endless run: turn with the arrows / stick, the shield arc in front blocks rocks and enemy bolts, Z (A) fires along the same line at drones, X (B) sets off an Overdrive that clears the screen (three charges, one more every 2000 points). Three hearts; spawns and speed ramp up over about two and a half minutes, and after 30 seconds drones park and shoot.
- Scoring: drone 100, block 50 times a chain multiplier (x2 to x5 for blocks in a row, shown next to the score), bolt block 25, Overdrive kills 50. The robot's face cheers on kills and winces when the planet is hit; at zero hearts it blows up.
- Achievements (GAMES): Rookie Robot (1,000), Ace Robot (5,000), Robot Legend (20,000), Three-Minute Hero (survive 3 minutes), Unbreakable Bot (50-block chain), with cartridge icons.
- Console fix: while a game runs the console leaves the tap-target group, so on touch the stick works and the corner button is MENU (pause), not B.
- Code: new `scripts/cg_protektor.gd`; `scripts/achievements.gd` (GAME_ACH protektor), `scripts/console_screen.gd`, `tools/autotest.gd` (console scenario: the cartridge's bot via `auto`, `PK_SECS`, `PK_TOUCH` stick/A checks).

## 2026-11-18 16:31 EST — `feature_bedroom_game_console` (v0.47.0)

The Starbox: a home game console in the protagonist's room (and on the title screen), with a cartridge shelf, high scores and a GAMES achievements tab.

- Your room now has a little CRT and the Starbox on a cabinet, its attract loop blinking. Examine it to play (first look: the worn A button, the robot-grin PROTEKTOR label, 'Every kid on the block had one. Helion made sure of it.'). The title screen has a new Starbox entry so the games are playable outside the story.
- The console fills the screen as a CRT set: its picture is a low-res 144x80 screen at 2x under scanlines, a roll bar and a curved-tube falloff. It warms up from a bright line, the STARBOX logo bounces in to a jingle ('Helion Toys (c) Licensed Protektor product'), then the cartridge shelf: three slots (Protektor, Duel Striders, Sword Story) with each game's best score. Pause (P / Esc / MENU) in a game; game over shows the top-5 table with your new entry flashing, then Z for another go or X back to the shelf. The tube collapses to a line when you power off.
- High scores (top 5 per game) live in the profile, so they survive new playthroughs.
- Achievements: a new GAMES tab with Player One, Cartridge Collector (play all three) and Name on Every Board (a high score in each), plus room for each game's own.
- Touch: a new console layout: while a game runs the stick steers, A and B sit bottom right and MENU pauses; stray taps on the picture are ignored. The shelf is tapped directly.
- Code: new `scripts/console_screen.gd` (ConsoleScreen: shell, CRT shader, shelf, pause, scores), `scripts/console_game.gd` (ConsoleGame base for cartridges), `scripts/touch_controls.gd` (console layout), `scripts/game.gd` (touch_layout, touch_running), `scripts/main.gd` (console(), new `pause` action), `scripts/achievements.gd` (GAMES category, console stats, console_result()), `scripts/art_achieve.gd`, `scripts/art_props.gd` (starbox prop), `scripts/maps.gd`, `scripts/story_prologue.gd` (_starbox()), `scripts/title_screen.gd` (Starbox entry; menu nudged up to fit), `tools/autotest.gd` (`PK_TEST=console`, `PK_GAME`).

## 2026-11-18 14:59 EST — `feature_codec_transmission_filter` (v0.46.0)

Incoming pilot calls now look like transmissions: a scanline codec filter over the caller's face.

- While Hiro, Pala or Midas is on the codec, their portrait gets dark scanlines on every other row, a bright band rolling down the frame, a tint toward their colour, darkened edges, flicker and the odd row tearing a pixel sideways, plus a channel tag (CH1 Hiro, CH2 Pala, CH3 Midas) and a blinking red REC dot. Your own face stays clean, so incoming vs. local reads at a glance.
- In Midas' breakdown the filter frays as he talks: more and wider tears, faster flicker, the tag stuttering, all the way into SIGNAL LOST.
- Code: `scripts/mission.gd` (`CODEC_SHADER` screen-texture shader on whole pixels, `codec_fx`/`codec_label`/`codec_dot` over the portrait box, `_codec_show()` from `_portrait_swap()`, `_update_codec()`, `_codec_harsh` driven by `_midas_breakdown()`).

## 2026-11-18 14:55 EST — `feature_midas_dies_in_breakdown` (v0.45.0)

Midas' breakdown on the codec is now the moment he dies, instead of a warning he survives.

- Hearing his memory in the Commons no longer kills him off-screen: he stays in the Commons (he only says he's okay if you try to talk again). The first story mission after that plays his breakdown about a fifth of the way in. His last words ('Mom, I c-') cut off, static swallows his face over a flatline tone, the arena reads SIGNAL LOST, then your face returns in shock, play resumes, and SYSTEM logs 'Pilot channel 3 offline. Continue engagement.' The Commons announcement of his death follows that mission as before.
- If that mission ends before the call comes through (a loss or retreat), he is marked dead anyway. The breakdown no longer plays after the first talk.
- Code: `scripts/game.gd` (relationship 2 no longer sets `midas_dead`; `midas_dead()` reads the flag; new `midas_doomed()`), `scripts/mission.gd` (`_arm_breakdown()` keyed on `midas_doomed()`, death ending in `_midas_breakdown()`, `_keep_face`, `_finish` fallback), `scripts/sfx.gd` (`flatline`), `scripts/story_hub.gd` (`_midas()` at relationship 2), `tools/autotest.gd` (`PK_TEST=breakdown`).

## 2026-11-18 14:49 EST — `feature_midas_breakdown_transmission` (v0.44.0)

Once you've talked with Midas, a priority transmission stops the next story mission: Midas, terrified, breaking down on the codec.

- Fires once per story save, in the first story mission after Midas' first Commons talk (relationship 1) while he's alive, about a third of the way into the level. Never in Free Missions or training, never during a boss, never once he's dead. It replaces his ordinary lines for that mission.
- The fight freezes (threats, shots, the level clock and your controls), the arena darkens under a flashing PRIORITY SIGNAL, the music drops out under static, and Midas' face blinks in with a new terrified look (wide eyes, pinprick pupils, sweat, clenched mouth), shaking with stabs of static while he stutters 'I... I c-can't...' / 'It's in my head. It won't stop.' / 'I.. I can't control it.. I can't...'. Then your face blinks back in shock, the music returns and play resumes.
- Code: `scripts/mission.gd` (`_arm_breakdown()`, `_midas_breakdown()`, `_breakdown_ready()`, `_cutin` freeze), `scripts/art_people.gd` + `scripts/art_portraits.gd` (`terrified` mood), `scripts/game.gd` (`story.midas_breakdown_seen`), `tools/autotest.gd` (`PK_TEST=breakdown`).

## 2026-11-18 14:45 EST — `feature_pilot_planet_transmissions` (v0.43.0)

Hiro, Pala and Midas now have their own lines on every story level, and what they say follows how close you've grown to them.

- Each of the 21 story levels has two scripted codec calls (early, middle or late), and every pilot is heard on every planet. Lines change with the pilot's relationship: Hiro goes from cocky to cold to hollow over four tiers, Pala from nervous to trusting to openly suspicious of Helion, and Midas from scared to homesick.
- Once Midas is dead he never transmits again; his slots go to Hiro or Pala remarking on his absence (or stay silent). If Pala has left, she is silent too. Calls wait out boss intros and never start while a boss is on the field. Free Missions and training stay quiet.
- The old random chatter is off on levels with scripted calls.
- Code: `data/pilot_comms.json` (built by `tools/build_pilot_comms.py`), `scripts/mission.gd` (`pilot_comms_data()`, `pilot_line()`, `_build_pilot_script()`, `_pilot_tick()`), `tools/autotest.gd` (`PK_TEST=pilotcomms` prints every level's lines under three story states).

## 2026-11-18 14:39 EST — `feature_mission_codec_portraits` (v0.42.0)

Pilots now call you mid-mission codec-style: their face blinks into your portrait panel while they talk, then blinks back to you.

- When Hiro, Pala or Midas sends a message, the portrait panel cuts to static, their face flickers in with their name under it in their colour, and their mouth moves while the text types. Back-to-back lines from the same pilot keep the face up; when the calls end (or a SYSTEM message comes in) the panel blinks back to the protagonist, with any mood they picked up in the meantime (a hit flinch can't cover the pilot's face).
- The random in-mission chatter uses the new calls. Midas never calls once he is dead.
- Code: `scripts/mission.gd` (`pilot_call()`, `_portrait_swap()`, `_static_tex()`, pilot-aware `_comms`/`_comms_pump`, `_set_mood` held while a pilot is on, new `pilot_comms` mission event: `{type, pilot, text, mood, type_speed_cps, hold_sec}`), `tools/autotest.gd` (`PK_TEST=codec`).

## 2026-11-18 13:20 EST — `feature_midas_toy_memory_field_scene` (v0.41.0)

Midas' memory of his mother and the hidden toys now plays out in his kitchen, in field graphics, instead of over a still painting.

- When Midas tells the memory (Commons, after your first talk with him), the screen fades into a flashback of his mother's kitchen: counters, stove, the table with the chipped blue cup, a warm haze at the edges. Each line of his story has its beat: young Midas alone at the table the evening after his birthday; the next morning Mom steps through the doorway with a toy and hands it over, and he lights up; two more mornings, two more toys lining up on the table; Midas creeping to the dresser and finding the rest; Mom leaning in the doorway with her hair tied up and flour on her cheek; her answer, and hearts. The cut-off last line, the static and "Interaction window closed." still snap you back to the Commons, where you were standing.
- New art: Midas' mother (his hair in a bun, apron, flour smudge), young Midas in home clothes, three more toys (tin rocket, robot dog, patched bear), and a `flour` face detail for people.
- Code: scripts/story_hub.gd `_midas_memory()`, `_next_morning()`, `_mom_brings()`, `_stash_peek()`, `_midas_specs()` (the Commons is rebuilt afterwards and control handed back when the talk ends); scripts/maps.gd `midas_home()`; scripts/art_props.gd `toy(v)`; scripts/art_people.gd `flour`.

## 2026-11-18 12:50 EST — `bugfix_no_system_eye_portrait` (v0.40.3)

The one-eyed machine portrait is gone from dialogue: System lines show only their name and text.

- Academy and hub System announcements no longer show the single-eye machine in the portrait frame, matching the Protektor's own lines.
- scripts/story.gd `speaker()`: `system` joins `system_far` / `system_close` with no portrait; scripts/dialog.gd `_set_portrait()` treats a "system" portrait as none, so it can't come back from anywhere else.

## 2026-11-18 11:56 EST — `bugfix_level_clear_names_outdated` (v0.40.2)

Each redesigned level now ends with its own name instead of the old level's.

- The clear message was still the old level's ("Viscera Nova 01 clear: Meteor Pulse", "Umbra Vacua 02 clear: Rotating Convergence"...). It now names the level as built: Glacien IX Thin Ice / Crowding / Deep Freeze, Ignara Prime Kindling / Flashpoint / Crucible, Tempestris Squall Line / Eyewall / Cyclone Season, Viscera Nova First Contact / Reflex Arc / The Heart, Umbra Vacua Stillness / Commitment / The Observer, Mechanon Ascens Calibration / Disruption / Paragon (Terra Virex unchanged).
- tools/build_levels.py: `TITLES`; `write()` sets each level's `title`, its completion message and `completion.message_text`. All 21 missions rebuilt (only those texts changed).

## 2026-11-18 11:55 EST — `bugfix_touch_pause_button_covers_mission_hud` (v0.40.1)

On 16:9 touch screens the pause button no longer covers the planet name and level in a deployment.

- With no side bars, the deployment's pause button now sits in the empty right half of the SCORE box instead of over "TERRA VIREX / LEVEL 01". Wider phones (button in the side bar) are unchanged. The "Esc pause" hint is hidden while playing by touch.
- scripts/touch_controls.gd `relayout()` + `MISSION_SLOT`; scripts/mission.gd `pause_hint` hidden when `Game.touch_active`.
- A very long block streak label ("BLOCK x12") can still pass under the button for a moment.

## 2026-11-18 11:31 EST — `feature_boss_achievements` (v0.40.0)

Achievements for every planetary boss, and one for beating them all, on a new BOSSES tab.

- Relay Silenced (The Aegis Relay), Thaw (Boreal Colossus), Heat Death (Solar Crucible), Eye of the Storm (The Cyclarch), Still Heart (The Gestalt Heart), Unobserved (The Observer), Imperfect (Paragon Protektor), and Every Shield Broken for all seven (with a 0/7 progress count). Each card shows the boss itself.
- They unlock the moment the boss dies, in story or Free Missions (retreating afterwards doesn't take it back). Mini-bosses and training don't count; test runs never unlock anything.
- Code: scripts/achievements.gd `BOSSES`, the `bosses` category, `boss_defeated()` and the `bosses_defeated` stat; scripts/mission.gd calls it from `on_boss_died`; scripts/art_achieve.gd `boss` / `all_bosses` emblems.

## 2026-11-18 11:29 EST — `feature_mechanon_ascens_level_redesign` (v0.39.0)

Mechanon Ascens rebuilt around breaking your own rhythm: symmetry that breaks, threats that echo where you faced. Mirror Twins mini-boss, Paragon Protektor boss.

- Mirrored rock/drone pairs; steady a-b rhythms whose last beat comes from somewhere else; echo waves that arrive where you were facing a moment ago (drones in front of it, rocks behind it), so a fixed rhythm lines them up and a changed one doesn't; fast pressure waves round all the lanes; lane shifters.
- Level 1 "Calibration" (~90 s), Level 2 "Disruption" (~120 s) ending on the MIRROR TWINS (two units that sit where you faced a second ago, one in front and one behind), Level 3 "Paragon" (~150 s) ending on the PARAGON PROTEKTOR: it drifts in behind wherever you faced, on a delay that shortens each phase, and fires bursts at your front, so turn to it (shield to the bursts) and shoot in the gap before it slides behind you again.
- Standard kit: the levelcheck bot clears all three (98 s, 108 s, 144 s; 1 hit on the boss).
- Fix: a boss's mirror movement used the level clock, which stands still during boss fights; bosses now keep their own clock.
- Code: scripts/mission.gd spawn_side "echo" (facing log); scripts/boss.gd `_clock`; tools/build_levels.py `echo`, `echo_wave`, `symmetric_pairs`, `symmetry_break`, `pressure_wave` and the Mechanon plans; data/bosses.json `mirror_twin_a`, `mirror_twin_b`, `paragon_protektor`.

## 2026-11-18 11:21 EST — `feature_umbra_vacua_level_redesign` (v0.38.0)

Umbra Vacua rebuilt around restraint: long silences, few but lethal threats, and enemies that punish turning. Void Sentinel mini-boss, The Observer boss.

- The old Umbra was dense spiral spam; now it's sparse. New: turn sentries hold position and fire every time you turn; turn-watchers lunge when you turn. Hold still, shoot what's in front, block what's behind.
- Level 1 "Stillness" (~90 s), Level 2 "Commitment" (~120 s) ending on the VOID SENTINEL (it lunges at the planet when you turn), Level 3 (~150 s) ending on THE OBSERVER: it only acts when you do. Every turn sends shots at your back as you now face, so turn once and hold, and the shield takes them; keep turning and they land. It hops quadrants in phase 2-3 and calls turn sentries.
- Standard kit: the levelcheck bot clears all three with no hits (91 s, 110 s, 110 s). The Observer's real length depends on how still you can stay; the bot is a fast, twitchy player.
- Code: scripts/threat.gd `fire_on_turn`; scripts/boss.gd on_rotate `lunge: true` and `from: "behind"`; tools/build_levels.py `turn_sentries`, `void` and the Umbra plans; data/bosses.json `void_sentinel`, `observer`.

## 2026-11-18 11:08 EST — `feature_viscera_nova_level_redesign` (v0.37.0)

Viscera Nova rebuilt around reading intent: enemies that answer fire, wake on a block or lunge when you turn. Pulse Node mini-boss, The Gestalt Heart boss.

- New behaviours: retaliators (pink) fire back 0.45 s after a hit that doesn't kill them, so finish them in one burst; watchers hover, pulsing, and lunge the moment you block anything, or the moment you turn; chargers still flash before they lunge.
- Level 1 "First Contact" (~90 s) teaches each one on its own with a comms line, then mixes them. Level 2 "Reflex Arc" (~120 s) mixes them up, then the PULSE NODE: it opens and shuts on a beat and fires back if you hit it while it's shut. Level 3 "The Heart" (~150 s) ends on THE GESTALT HEART: it is ringed by node drones and stays shut until they're dead; it fires whenever you turn (it mirrors your rhythm), re-grows watcher nodes in phase 2 and sends chargers in phase 3.
- Standard kit: the levelcheck bot clears all three (95 s, 107 s, 121 s; 1 hit on the boss).
- Code: scripts/threat.gd `retaliate`, `hold_style` "watch", `wake_on` block / turn, `lunge_mult`; scripts/mission.gd `block_count`, spawn events take the new keys; scripts/boss.gd open `when_clear`, `punish_shut`, adds pass the intent keys. tools/build_levels.py `chargers`, `retaliators`, `watchers` and the Viscera plans; data/bosses.json `pulse_node`, `gestalt_heart`.

## 2026-11-18 10:51 EST — `feature_tempestris_level_redesign` (v0.36.0)

Tempestris rebuilt as a storm with hidden structure: the rock storm steps round the planet on a beat. Storm Eye mini-boss, The Cyclarch boss.

- Signature, the moving calm: rocks pour from one quadrant, scattered so it looks random, while a drone comes from the opposite side; on a steady beat (with a lightning flash) the storm steps 90 degrees round. Read the beat and turn before it does: shoot forward, let the shield take the storm.
- Level 1 "Squall Line" (~90 s), Level 2 "Eyewall" (~120 s) with false scrambles (a burst from everywhere, then a clean gap) and mirrored spiral pairs, ending on the STORM EYE (an orbiting mini-boss sweeping arcs of fire), Level 3 "Cyclone Season" (~150 s) ending on THE CYCLARCH: orbiting arcs of fire from behind that widen and speed up across three phases, with spiral and sine escorts.
- Standard kit: the levelcheck bot clears all three with no hits (99 s, 112 s, 133 s); the old Tempestris 3 was the one level it couldn't clear.
- Code: tools/build_levels.py `storm_front`, `false_scramble`, `mirrored_arcs`, `flash` (seeded, so every run is the same) and the Tempestris plans; `fx_flash` takes an `alpha`; data/bosses.json `storm_eye`, `cyclarch`.

## 2026-11-18 10:44 EST — `feature_ignara_prime_level_redesign` (v0.35.0)

Ignara Prime rebuilt around fast rotation: lanes ignite in sequence round the planet. Flare Carrier mini-boss, Solar Crucible boss.

- New telegraph: a lane "ignites" with a pulsing heat streak just before something fast comes down it.
- Level 1 "Kindling" (~90 s): rock salvos with breathers, fast drones flipping sides, rocks down one lane while fast drones rush the opposite one, then two chains of igniting lanes to follow round the planet.
- Level 2 "Flashpoint" (~120 s): shorter breathers, a 12-lane chain, then the FLARE CARRIER: a mini-boss that hops between quadrants every couple of seconds firing paired shots.
- Level 3 "Crucible" (~150 s): relentless chains and rushes, then the SOLAR CRUCIBLE: continuous rings of fire sweeping from behind you while its aimed shots force you to turn: shoot, block, shoot. Counter-rotating rings in phase 2, quadrant hops and fast escorts in phase 3.
- Standard kit: the levelcheck bot clears all three (91 s, 114 s, 146 s, 3 hits on the boss).
- Code: mission event `fx_lane` (scripts/mission.gd `_lane_fx`); tools/build_levels.py `lane`, `chain_ignition`, `double_lane_rush`, `rapid_burst`, `alternating_sides` and the Ignara plans; data/bosses.json `flare_carrier`, `solar_crucible`.

## 2026-11-18 10:32 EST — `feature_glacien_ix_level_redesign` (v0.34.0)

Glacien IX rebuilt around patience: threats freeze around the planet and thaw together. Frost Sentinel mini-boss, Boreal Colossus boss.

- New threat behaviour: frozen threats. They stop at a set distance, frost over (they can be shot), shake and flash for 0.8 s, then carry on together.
- Level 1 "Thin Ice" (~90 s): a slow circle of drones, single lanes that pause before coming in, then three small ice walls: rocks freeze in an arc behind you while drones wait in front; shoot the drones in the quiet, turn your back on the wall before it thaws.
- Level 2 "Crowding" (~120 s): bigger walls, tanks, staggered freezes, then the FROST SENTINEL: it calls frozen rock walls behind you and opens for a few seconds after each call.
- Level 3 "Deep Freeze" (~150 s): oppressive walls on opposite sides, then the BOREAL COLOSSUS: long dormant spells broken by sudden 7-9 shot bursts from behind (long red tell), later hopping between quadrants and calling frozen rocks.
- Standard kit: the levelcheck bot clears all three (89 s, 124 s, 124 s). Terra Virex still clears with no hits.
- Code: scripts/threat.gd `hold_dist` / `hold_sec` / `release_at` with a thaw countdown that keeps running behind wait_until_clear gates; spawn events and boss `adds` accept them. tools/build_levels.py: `slow_encircle`, `staggered_lane_freeze`, `accumulation_wall`, Glacien plans. data/bosses.json: `frost_sentinel`, `boreal_colossus`. Test bot blocks toward the centre of all nearby rocks and shots.

## 2026-11-18 10:17 EST — `feature_terra_virex_level_redesign` (v0.33.0)

Terra Virex rebuilt to its design: block-then-shoot teaching, a Relay Sentinel mini-boss and the Aegis Relay boss.

- Level 1 "First Watch" (~90 s): single-lane blocks, then a rock from one side and a drone from the other (block, then turn and shoot), a faster diagonal version, chargers, a drone clean-up.
- Level 2 "Crossfire Watch" (~120 s): alternating lanes, layered block-then-shoot with sine drones, a compression stretch, then the Relay Sentinel mini-boss: it only opens for ~3 s after you block one of its shots.
- Level 3 "Aegis Drill" (~150 s): compressed but readable waves, then THE AEGIS RELAY: an orbiting satellite array whose weak point rotates open and shut; its bursts come from behind you (face it and your shield takes them), aimed volleys force you to turn; three phases ending in hops between quadrants and drone escorts.
- Boss and mini-boss name cards now sit in the upper arena, clear of the planet.
- Standard kit: the levelcheck bot clears all three with no hits (90 s, 116 s, 130 s).
- tools/build_levels.py (new): builds mission JSON from pattern helpers (single_lane_block, block_then_shoot, alternating_lanes, drone_cleanup, gate, boss), keeping each level's header and completion/story-handoff triggers. data/bosses.json: `relay_sentinel`, `aegis_relay` (with `fight_sec`, used by tools/level_report.py for boss-level estimates).
- Test bot fix: it switched to mouse aim to shoot and never back, so the mission kept snapping its facing to the cursor and its blocks failed. With the fix, the old levels' baseline is 20 of 21 cleared (only Tempestris 3 lost), not the 6 reported in v0.29.0. levelcheck gains PK_VERBOSE=1 (logs each hit and what was nearest).

## 2026-11-18 09:57 EST — `feature_ignara_prime_music` (v0.32.0)

Every Ignara Prime level now plays the Ignara Prime track; the boss theme is kept for bosses.

- Ignara Prime level 1 used to open with boss_theme.mp3; it now uses ignara_prime.mp3 like levels 2 and 3. boss_theme is only played by the boss intro.
- data/missions/ignara_prime_level_01.json header.music.

## 2026-11-18 09:56 EST — `feature_boss_intro_staging` (v0.31.0)

Bosses now make an entrance: silence, a WARNING build-up, a flash and the boss theme; and they die in a chain of explosions.

- Boss intro: the arena empties, the level music fades out, a beat of silence, then six WARNING pulses (red screen, alarms, rising shake, the HUD and planet glitching, the pilot's portrait in shock), the boss glides in, a white flash with hit-stop, boss_theme starts and its name card ("<NAME> / PLANETARY THREAT") pops up. Flashes stay at two a second.
- Boss death: hit-stop, six blasts across its body, a white-out, the shatter, music stops, then the normal victory.
- Mini-bosses: a short version over ducked level music (one red flash, "! WARNING !", name card "ELITE THREAT"), music restored when it dies.
- Boss hits now give a quick half-flash so a stream of bolts doesn't keep the boss white.
- scripts/mission.gd: `_boss_entrance`, `_boss_intro`, `_mini_intro`, `_name_card`, `_boss_death`, `_dissolve_threats`, `_staged_wait` (pause-aware); the timeline and the level end hold while staging (`_hold`). Event option `intro: false` skips it; boss defs may set `music`, `warning`, `subtitle`. data/bosses.json gains a `test_mini` placeholder.

## 2026-11-18 09:48 EST — `feature_boss_encounter_runtime` (v0.30.0)

Engine support for bosses and mini-bosses: big multi-phase enemies with an HP bar, plus new mission events.

- Missions can now field bosses: they glide in, hold position around the planet, attack on timers, change behaviour at HP thresholds, and can be shut (hits spark off) until they open. A boss HP bar with its name runs along the top of the arena. No shipped level uses one yet; the planet redesigns will.
- scripts/boss.gd (new `Boss`, a `Threat` subclass so bolts, beam and missiles hit it): movement hold / orbit / hop / mirror / lunge; open always / cycle / after_attack / after_block; attacks volley, arc_burst, spin_stream, adds, on_rotate, each with an optional tell. data/bosses.json holds definitions (a `test_boss` placeholder for now).
- scripts/mission.gd: events `spawn_boss` / `spawn_miniboss`, `music` (play / fade_out / duck / restore), `wait_until_clear` (holds the timeline until the arena is empty), `fx_flash`, `fx_shake`; `boss_spawned` / `boss_defeated` signals; results carry `bosses`; boss shots are drawn red and tell the boss when blocked.
- scripts/art_mission.gd `boss()` + Art.boss(): data-driven boss sprite (shapes orb, relay, colossus, crucible, cyclone, heart, eye, mirror; nodes, spikes; lidded eye while shut).

## 2026-11-18 09:46 EST — `feature_level_test_harness` (v0.29.0)

Tools for checking levels against the redesign rules: a timeline report and a standard-kit play test.

- No player-facing change.
- tools/level_report.py: per mission, timeline length, estimated play time, spawns by type, busiest 10 s, music, bosses; flags levels away from their target (L1 90 s, L2 120 s, L3 150 s, +/-20 s inside 90-150 s). Today all 21 are SHORT.
- tools/autotest.gd `levelcheck` scenario (PK_LEVEL=all|id|substring, PK_SPEED, PK_LIMIT): plays each level with the basic kit and prints WIN/LOSE/TIMEOUT, game time, hits and hp. First run: 6 wins, 15 losses (Terra Virex 2-3 and all of Ignara Prime, Tempestris, Viscera Nova among them).
- The autotest bot now confirms the defeat screen too, so failed runs no longer stall.

## 2026-11-12 20:13 EST — `feature_options_menu` (v0.28.0)

New Options screen: music volume, sound volume, text speed and vibration.

- Options is on the title menu (between Achievements and Quit) and in the X field menu (Close / Save / Options / Controls / Title). Left/Right change a row, Z (or a second tap) cycles it, X or Back leaves. Changes apply immediately (the blip previews the sound level) and are remembered across launches, shared by all save slots.
- Music and Sound: 0-10, 0 mutes. Text speed: Slow / Normal (the old 48 cps) / Fast / Instant. Vibration On/Off appears when playing by touch.
- scripts/options_screen.gd (new `OptionsScreen`); scripts/game.gd `settings`, `load_settings()`, `save_settings()`, `text_cps()` (file user://protektor_settings.json, test-isolated via `_p()`); scripts/sfx.gd creates Music/SFX buses and `apply_volumes()`; mission.gd routes the zoom loop and shield-up players to those buses; dialog.gd types at `Game.text_cps()`; `Game.buzz()` honours the vibration setting; touch_controls.gd lists OptionsScreen as an arrow screen; title menu moved up 6 px to fit the extra row.

## 2026-11-12 20:00 EST — `feature_free_missions_quick_retry` (v0.27.0)

Free Missions results now offer Retry / Next / Star map, so you can go again without the star map.

- Win screen: Retry, Next (the next level of the same world, when unlocked; cursor starts here) and Star map. Defeat screen: Retry and Star map. Retry skips the warp intro; Next plays it. Star map (or X) returns to the map with the same world selected. Story deployments and training are unchanged.
- scripts/mission.gd: new `_arcade_menu()` (one-row Menu, keys and touch) replaces the "Press Z" prompt in arcade mode on victory and defeat; `_result` carries `next`.
- scripts/main.gd `arcade()`: inner loop replays or advances on `next`.

## 2026-11-12 19:40 EST — `feature_dont_show_protektor_portrait` (v0.26.0)

The Protektor speaks without a portrait: a voice with no face.

- When the Protektor talks through the badge (first badge touch, the sync pod link and its follow-up line), the dialog box shows only its name tag and text. Academy System announcements keep their eye portrait.
- scripts/story.gd `speaker()`: `system_far` / `system_close` no longer pass a portrait; plain `system` is unchanged.

## 2026-11-11 16:15 EST — `bugfix_free_missions_overwrites_story_slot` (v0.25.5)

Playing Free Missions no longer wipes your story save.

- Clearing a Free Mission used to overwrite the last-used save slot with an empty prologue, so Continue started a new game. Story slots are now untouched; Free Missions progress is still saved.
- scripts/game.gd: new `in_story` flag (true after `new_game()`, false after `load_meta_only()`); `save()` only writes the profile when no playthrough is live; `mark_completed(..., arcade_mode=true)` calls `save_profile()` instead of `save()`.

## 2026-11-11 16:11 EST — `bugfix_autotest_writes_real_saves` (v0.25.4)

Running the autotest scenarios no longer overwrites the player's real save slots, profile or achievements.

- No player-facing change; normal play still saves to user:// exactly as before.
- scripts/game.gd: new `save_dir` + `_init_save_dir()` / `_p()`. When PK_TEST is set, slots, profile, legacy save and achievements go to user://autotest/ (wiped at launch); PK_SAVE_DIR overrides the folder. PK_ACH still wins for achievements.
- tools/autotest.gd `slotlogic`: only appends the missile special if it isn't already owned (it was duplicating it in the profile).
- Note: `slots`/`slotlogic` used to read whatever was in the real save folder; they now start from an empty one.

## 2026-11-11 16:09 EST — `bugfix_press_z_prompt_on_touch` (v0.25.3)

Mission results and the ending card say "Tap ..." instead of "Press Z" when you're playing by touch.

- Victory and defeat screens show "Tap to continue" on touch; the end card shows "Tap to return to the title". Keyboard/gamepad still read "Press Z ...".
- scripts/art.gd: new `press_prompt(rest)` helper keyed on `Game.touch_active`; used in scripts/mission.gd (`_begin_victory`, defeat screen) and scripts/story_endings.gd (`_end_card`), with labels centred on the chosen text's width.

## 2026-11-11 16:07 EST — `bugfix_recruit_mentions_dead_midas` (v0.25.2)

Recruits in the Commons no longer talk about Midas as if he were alive after his death.

- After Midas dies, the recruit who used to say "You're from the same intake as Midas, right? He's nice." now says "They took Midas's name off the board this morning. Nobody said anything."
- scripts/story_hub.gd `talk()`: the generic recruit line set 2 branches on `Game.midas_dead()`.

## 2026-11-11 16:06 EST — `bugfix_training_info_reward_mismatch` (v0.25.1)

The Training Modules screen now shows the first-clear double reward, matching the tier menu.

- The info box under the module picker showed the next uncleared tier at its base price (e.g. "[III 24c]") while the tier menu and the actual payout were double; it now reads "[III 24c x2]".
- scripts/training.gd `_update_info()`: tag for `k == done` uses "%dc x2".
