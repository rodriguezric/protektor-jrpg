# Steam leaderboards

Winning a mission sends its score to Steam and shows the ranking beside the results: your rank, your
friends, and the top of the world. Steam keeps each player's best.

Steam creates a board the first time a score is sent, so there is nothing to enter beforehand. They then
appear on the partner site under **Stats & Achievements > Leaderboards**, where they can be given display
names.

| Board | What it holds |
|---|---|
| `LEVEL_<PLANET>_<NN>`, such as `LEVEL_TERRA_VIREX_01` | best score on that mission, story or Free Missions (21 boards) |
| `TOTAL_SCORE` | the sum of a player's best score on every mission |

All are sorted highest first and shown as numbers.

- **Not ranked:** missions flown with Assist on, training drills, and the demo.
- **Score details** (six whole numbers kept with each mission score): format version (1), weapon (0 basic,
  1 wave, 2 auto, 3 beam), Cannon Cycler level, armor level, missile level, extended shield (0 or 1).
- **Ties:** a mission's score is the value of everything destroyed or blocked, so two clean runs of the same
  mission can score the same. Steam ranks whoever got there first higher.
- **Offline:** the best score is kept on the computer and goes up the next time that mission is won.
- **Trust:** scores are sent by the game itself, so a determined cheater can fake one. Entries can be removed
  on the partner site.
