# Steam Playtest and feedback

## The playtest build

A Steam Playtest is its own app: people ask to join on the game's store page, and you let them in.

1. Steamworks: on the game's app, **All Associated Packages, DLC, Demos > Add Playtest**.
2. Put its app ID in `data/store.json` as `steam_playtest_app_id`. Until then the build runs without Steam features.
3. `./export_steam --playtest`. Output: `exports/steam_playtest/windows` and `linux`, one depot each.
4. Upload to the playtest's own depots. Use its `default` branch for testers, and a password-protected `next` branch for builds you want to try first.
5. Store page of the main game: turn on **Request Access**.

It's the full game with the tag `playtest`, so reports say `playtest/steam`. Saves go in the same folder as
the full game's: testers keep their progress on that computer. Achievements, leaderboards and Cloud belong
to each app, so they need setting up on the playtest too, or stay silent there.

## How testers report

Pause, pick **Feedback**, confirm. Choosing Feedback copies a report to the clipboard; confirm opens the page:

| Build | Opens |
|---|---|
| Steam (game, demo, playtest) | The game's Steam discussions, in the overlay |
| itch.io | The itch.io page (`itch_url`) |
| Site, Android, web | `site_url`, or the itch.io page while that's empty |

Make a pinned "Bug reports" thread in the discussions so the pastes land in one place.

The report holds the version, system, graphics card, language, the map or mission, and the last 30 log
lines. Folder paths, the computer's user name, the Steam name and the pilot's name are taken out.

**Add my progress** is off by default. When a player turns it on, one line is added to the report, and to the
log at each save: chapter, missions won, sync, Assist on or off, and keyboard, pad or touch. The game never
sends anything itself: players paste it if they want to.
