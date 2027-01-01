# Steam achievements and stats

The game has 66 achievements. `scripts/steam_service.gd` sends them to Steam by API name, and never
changes a name once it's live. The list, text and icons are generated:

    godot --headless --path . -s tools/export_steam_achievements.gd

It writes `tools/steam_assets/achievements/`: two 256x256 icons per achievement, `achievements.csv`
and `stats.csv`.

## On the partner site (Steamworks Settings > Stats & Achievements)

1. **Stats first.** Add each row of `stats.csv`: API name, type INT, set by Client, Increment Only on,
   default 0, and the display name. Leave Max Change and Max Value empty.
2. **Achievements.** Add each row of `achievements.csv`: API name, name, description, and the two icons.
   Set By is Client.
   - If the row has a `progress_stat`, choose that stat as the achievement's Progress Stat, from 0 to
     `progress_max`.
   - Tick Hidden for the five `ACH_ENDING_*` rows, which give away the endings.
3. Chinese text is in the `_schinese` columns. It's the same unreviewed AI draft the game uses, so have it
   checked or leave it out.
4. **Publish** the changes. Until then the game can't unlock anything.

The demo is a separate Steam app and sends no achievements. A demo save carries over, and the full game
sends whatever was earned the first time it starts.

## Checking it

`PK_TEST=steam` covers the logic without Steam. For the real thing, open the Steam client signed in to an
account that owns the app, and run `PK_STORE=steam godot`. `[steam] app 6057630` in the log means it
connected, and an unlock shows the Steam pop-up. To clear a test account, use the Steam console:
`reset_all_stats 6057630`.
