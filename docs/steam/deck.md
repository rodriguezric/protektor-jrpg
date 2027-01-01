# Steam Deck

What the game does for Valve's Deck Verified review, and what only a real Deck can show.
Checked with `PK_TEST=steam PK_PART=deck`, which runs at 1280x800 with `PK_DECK=1`.

| Valve's check | Status |
|---|---|
| Works with the Deck's controls, no setup | Yes. Everything is reachable by pad. Use the **Gamepad** template as the default (Steamworks > Application > Steam Input). |
| Button pictures match the Deck | Yes, from the first screen, even though Steam presents the Deck as an Xbox 360 pad. Shoulder buttons show as L1 and R1. |
| Text entry brings up a keyboard | Yes. The pilot name is the only text entry. It opens Steam's keyboard, and the game's own letter grid also works by pad. |
| No launcher | Yes, there is none. |
| Supports 1280x800 or 1280x720 | Yes. 4x scale with 40-pixel bars above and below. |
| Starts at the right resolution | Yes. First run is fullscreen on a Deck. |
| Text is readable (at least 9 pixels tall, 12 preferred) | Yes. The one font size is 7 pixels tall, drawn 4x: 28 pixels. |
| Default graphics settings run well | Not measured on a Deck. It draws a 320x180 picture, so this should be easy. |
| No unsupported anti-cheat or middleware | Yes. GodotSteam is the only library added, and it's a native Linux build. |
| Sleep and wake | A running mission wakes up in its pause menu. Opening the Steam menu pauses too. |

## To do on a real Deck

1. Play the Linux build for a few minutes: frame rate, heat, battery.
2. Name a new pilot with the Steam keyboard, then back out of it once to see the letter grid.
3. Sleep and wake during a mission, and check the music comes back.
4. Plug in to a TV: the picture should be sharp, with the same buttons shown.

Then submit under **Steamworks > Application > Steam Deck compatibility review**.
