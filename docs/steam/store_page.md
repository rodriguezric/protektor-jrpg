# Steam store page: Protektor: Children of the Void

Text for every field, in the order Steamworks asks for it, ready to paste.
Graphics: `store_assets.md`. Trailer and GIFs: `tools/make_trailer.sh`.
Lines marked **Your call** need a decision or a check from you before publishing.

---

## Basic info

| Field | Value |
|---|---|
| Type / name | Game / `Protektor: Children of the Void` |
| Developer, publisher | `BAYERIAN` |
| Website | Leave empty until `site_url` in `data/store.json` is set |
| Release date | **Your call.** Until then: "Coming soon" |
| Platforms | Windows only. Steam Deck and Linux players run it through Proton. |
| Supported languages | English: interface, subtitles. Simplified Chinese: interface, subtitles. No full audio (there is no voice acting). |
| Genres | RPG (primary), Action, Indie |
| Players | Single-player |
| Controller | **Full controller support**: Xbox, PlayStation, Switch, Steam Deck. Every screen works by pad. |
| Steam features | Achievements (66), Stats, Cloud, Leaderboards. Tick each only once it's published on the partner site. |
| Price | **Your call.** None is announced. |

The Chinese translation is an AI draft no native speaker has checked. **Your call:** list the
language as it is, or wait for a review. Lines added with the Steam work aren't translated yet.

## Short description (300 characters at most)

    Kids drafted as mech pilots. Swing the shield, aim the cannon and hold the line over seven worlds. Then go back to the Academy and live with it. A pixel-art sci-fi JRPG with arcade missions, friends you can lose, and five endings about how much of yourself you give away.

## About this game

Upload the GIFs from `exports/trailers/steam/` under the description's image manager, then
paste. Steam fills in `{STEAM_APP_IMAGE}`.

    [h2]Steel that never sleeps.[/h2]
    The posters say the colonies are guarded by chrome robots. They aren't. They're guarded by children.

    You are one of them. A letter with the Helion seal arrives. There's a parade, there's a badge, and then a cockpit wired straight into your nerves.

    [b]Protektor: Children of the Void[/b] is a story-driven sci-fi JRPG about the kids who keep a war machine running, and what it costs them.

    [img]{STEAM_APP_IMAGE}/extras/gif_parade.gif[/img]

    [h2]Guard the planet[/h2]
    Missions are short, tense arcade defence. Your Protektor stands over a colony world while the threats close in from every side. Turn the shield to block, aim the cannon to answer, and keep your integrity up until the waves are spent. Unlock new weapons, upgrade your armor, and face a guardian on every world.

    [img]{STEAM_APP_IMAGE}/extras/gif_boss.gif[/img]

    [h2]Live between missions[/h2]
    Back at the Academy, walk the halls and talk to the pilots who sleep next door. Hiro never wants it to stop. Pala is counting the doors. Midas misses the ground. Who you spend your time with, and what you say, shapes who they become.

    [img]{STEAM_APP_IMAGE}/extras/gif_stars.gif[/img]

    [h2]Decide how much of you remains[/h2]
    Every mission syncs you a little deeper with the machine. It makes you better. It also makes you less. Five endings wait on what you do about that.

    [img]{STEAM_APP_IMAGE}/extras/gif_mission.gif[/img]

    [h2]Features[/h2]
    [list]
    [*]Seven worlds, 21 missions, and bosses that change shape as you fight them
    [*]Four weapons, upgrades and special gear to build your loadout
    [*]Three squadmates whose stories turn on your choices
    [*]Five endings
    [*]Minigames, a TV with its own shows, and the Starbox: a toy console with three games of its own
    [*]Pixel art drawn entirely in code
    [*]Accessibility options: screen shake, reduced flashes, colour assist, run toggle, automatic dialog, and an Assist mode for missions
    [*]Keyboard and controller, both fully rebindable
    [/list]

## Tags

Steam weighs the first five most. In this order:

1. JRPG
2. Pixel Graphics
3. Story Rich
4. Mechs
5. Sci-fi
6. Choices Matter
7. Multiple Endings
8. Shooter
9. Arcade
10. Dystopian
11. Singleplayer
12. Emotional
13. Space
14. Anime
15. Minigames
16. Retro
17. Tower Defense
18. Controller

`Tower Defense` is a stretch (you aim the gun yourself): drop it first if players complain.

## Games to name as similar

For your own planning and for press. Don't put them on the page.

- **Undertale**: story-first pixel RPG whose fights are an arcade game of their own
- **Into the Breach**: pilots and mechs defending people who can't defend themselves
- **13 Sentinels: Aegis Rim**: children, giant machines, defence battles between story scenes
- **To the Moon**: short, sad, pixel art

## System requirements

Tick **Requires a 64-bit processor and operating system**.

| Field | Windows, minimum | Windows, recommended |
|---|---|---|
| OS | Windows 10 (64-bit) | Windows 11 |
| Processor | Dual-core 2 GHz with SSE4.2 | Quad-core 2.5 GHz |
| Memory | 4 GB RAM | 8 GB RAM |
| Graphics | Integrated graphics with Vulkan 1.0 or Direct3D 12 (Intel HD 510, Radeon R5) | Any with Vulkan 1.2 |
| DirectX | Leave empty (Vulkan comes first) | Leave empty |
| Network | Leave empty: no connection needed to play | Leave empty |
| Storage | 500 MB | 500 MB |
| Sound card | Leave empty | Leave empty |
| Additional notes | Plays with keyboard or controller. | The same |

Leave macOS and Linux + SteamOS empty: only the Windows build is uploaded.

Where these come from: the OS, processor features and graphics are
[Godot 4.6's own minimums](https://docs.godotengine.org/en/4.6/about/system_requirements.html) for exported games.
Memory is rounded up to leave room for the system, and storage for updates. Measured on a
Ryzen 5 5625U laptop with its built-in Radeon graphics, Windows 11, at the title screen:

- up to 617 MB of memory, and 207 MB on disk (Linux: 520 MB and 175 MB);
- it starts and draws correctly with Vulkan, Direct3D 12 and OpenGL 3.3.

The minimum hasn't been tried on hardware that weak. **Your call:** play a mission on the weakest
computer you can borrow, and on a Steam Deck, before you publish these.

## Mature content

Steam shows this text on the page:

    Children serve as soldiers in this story. It deals with propaganda, grief, and the death of a child character, which happens off screen. There is no blood or gore: combat is between machines. Some scenes show a child losing their sense of self. Fights contain flashing lights and screen shake, which can be reduced in the options.

Survey answers, from what the game contains:

| Question | Answer |
|---|---|
| Violence | Mild: robots and ships, seen from far away. A child character's death is told, not shown. |
| Blood or gore | None |
| Nudity or sexual content | None |
| Strong language | None found in a search of the script |
| Alcohol, tobacco, drugs | None found in a search of the script |
| Gambling | No real or simulated money. A card-guessing minigame (High-Low) has no stakes. |
| Online interaction, user content | None. Leaderboards show Steam names. |
| In-game purchases | None |

Read the survey's own wording as you answer: it also produces the age ratings (IARC).

## AI content disclosure

Steam asks about AI-made content that ships in the game and shows your answer on the page.
**Your call:** you know best how each part was made, so check every sentence.

    The soundtrack was generated with Suno. The Simplified Chinese translation was drafted with AI. AI tools were used to write much of the game's code, including the code that draws its pixel art, and to help write its text. No content is generated while you play.

Two reasons to check it: the itch page currently says "Graphics and text: no", and the
repository's history credits an AI assistant on most commits. The two stores should say the
same thing.

## Demo page

A demo is its own app, with its own ID (6067790, `steam_demo_app_id` in `data/store.json`).
Create it under **All Associated Packages, DLC, Demos > Add Demo**. Next Fest needs it published.

| Field | Value |
|---|---|
| Name | `Protektor: Children of the Void Demo` |
| Builds | `tools/steam_upload.sh demo` (Windows; builds, then uploads) |
| Launch option | `Protektor Demo.exe`, Windows |
| Graphics | The same files |
| Requirements, languages, controller | The same as the game |

Short description:

    The opening of Protektor: Children of the Void. Get the letter, march in the parade, train at the Academy, then defend Terra Virex through its three missions and the guardian at the end. Your save carries over to the full game on the same computer.

What the demo has: the prologue, Academy training, Terra Virex's three missions and its boss,
and the Pilot Commons between missions, with its minigames, TV and Starbox.

## Before you press publish

- [ ] Header, small, main and vertical capsules, and the library art
- [ ] At least five screenshots, four marked suitable for all ages
- [ ] Trailer
- [ ] Short and long description, with the GIFs showing
- [ ] Both surveys: mature content and AI
- [ ] Privacy policy and support email or link
- [ ] The page reviewed by Valve (allow several working days), and up for at least two weeks before release
