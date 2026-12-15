# itch.io page: Protektor: Children of the Void (demo)

Everything the itch.io project page needs, ready to paste, in the order of
itch's **Edit game** form. The images are in `tools/itch_assets/`; rebuild
them with `tools/make_itch_assets.sh`. Uploading the builds is a separate step
(`./export_itch --demo push`, card `itch_first_push`).

Decided: the page is for the **free demo**. The full game will be **paid**
and is **coming later, with no price announced**. Push only the four demo
channels to this page, never the full-game ones.

---

## Title

    Protektor: Children of the Void

## Project URL

    protektor-children-of-void

The page is `https://mizzcc.itch.io/protektor-children-of-void` (butler
target `mizzcc/protektor-children-of-void`). That URL is `itch_url` in
`data/store.json`, so the itch builds' demo end screen shows Follow on
itch.io.

## Short description or tagline

The line under the title in browse grids. At most 140 characters:

    Kids drafted as mech pilots. Guard a planet, live between missions, and decide how much of yourself to give. Free demo.

(Backup, shorter: `Steel that never sleeps. Pilots who still have to.`)

## Classification

| Field | Value |
|---|---|
| Classification | Games |
| Kind of project | HTML (the browser upload is the one people play on the page; the downloads sit under it) |
| Release status | In development |
| Pricing | No payments (the demo is free). Leave donations off so nobody confuses the demo with the paid game. |

## Uploads

Set these up once `./export_itch --demo push` has created the channels
(details in the `export_itch` header):

| Channel | Settings |
|---|---|
| `html5-demo` | Tick **This file will be played in the browser**. |
| `windows-demo` | Platform: Windows. Display name: `Protektor Demo (Windows)` |
| `linux-demo` | Platform: Linux. Display name: `Protektor Demo (Linux)` |
| `android-demo` | Platform: Android. Display name: `Protektor Demo (Android APK)` |

## Embed options (browser version)

| Field | Value |
|---|---|
| Embed in page | Manually set size: **1280 x 720** (the game's 320x180 picture at 4x) |
| Mobile friendly | On, orientation **Landscape** |
| Automatically start on page load | Off (the browser blocks sound until a click, and Click to launch fits) |
| Fullscreen button | On |
| Enable scrollbars | Off |
| SharedArrayBuffer support | **Off** (the itch web build is single-threaded and doesn't need it) |

## Description

Paste into the description editor. Headings are itch's Heading style, the
lists are bullet lists, and the images are the screenshots inserted inline,
or left to the screenshot column on the right.

> ### Steel that never sleeps.
>
> The posters say the colonies are guarded by chrome robots. They aren't.
> They're guarded by children.
>
> You are one of them. A letter with the Helion seal arrives, there's a
> parade, there's a badge, and then a cockpit wired straight into your
> nerves. **Protektor: Children of the Void** is a story-driven sci-fi JRPG
> about the kids who keep a war machine running, and what it costs them.
>
> ### Guard the planet
>
> Missions are short, tense arcade defence. Your Protektor stands over a
> colony world. Swing its shield to stop asteroids and fire, aim the gun at
> everything else, and keep your integrity up until the threat waves are
> spent. Build sync with the machine, unlock new weapons and upgrades, and
> train in the sim pods between deployments.
>
> ### Live between missions
>
> Back at the Academy, the war waits outside. Walk the halls, talk to the
> other pilots, play ping-pong in the rec room, watch whatever is on TV, and
> sit down at the Starbox console. Who you spend your time with, and what you
> say to them, shapes who they become, and who you become.
>
> ### The free demo includes
>
> * The prologue: home, the letter, the parade
> * Training at the Academy and your first deployments on **Terra Virex**
> * The Pilot Commons between missions: your squadmates, minigames, TV and
>   the Starbox
> * Terra Virex's guardian boss
>
> In the full game: six more worlds, their bosses, the rest of the Academy,
> and **five endings**. Downloaded demo saves carry over to the full game on
> the same computer.
>
> ### Features
>
> * Hand-made pixel art, every sprite drawn in code
> * Arcade shield-and-gun missions that grow with your loadout
> * Relationships with the other pilots, shaped by what you choose
> * Minigames, a TV with its own shows, and a home console with its own
>   games
> * Keyboard, gamepad and touch controls (the browser version plays on
>   phones too)
>
> ### Controls
>
> | | Keyboard | Gamepad |
> |---|---|---|
> | Move / aim | Arrow keys or WASD | Left stick or d-pad |
> | Confirm / fire | Z, Enter or Space | A |
> | Back / menu | X or Esc | B |
> | Run | Shift | X |
>
> Every key and button can be changed in Options > Controls.
>
> ### Content note
>
> Children serve as soldiers in this story. It deals with propaganda, loss
> and death, without graphic violence.
>
> *The full game is in development. Follow the page to hear when it's out.*

## Details

| Field | Value |
|---|---|
| Genre | Role Playing |
| Tags (up to 10) | `jrpg`, `pixel-art`, `story-rich`, `mechs`, `sci-fi`, `dystopian`, `multiple-endings`, `minigames`, `singleplayer`, `demo` |
| AI generation disclosure | **Yes**, music: the soundtrack was generated with Suno. Graphics and text: no. |
| App store links | None yet. Add the Steam page here when it exists (Wishlist on Steam). |
| Custom noun | Leave blank |
| Community | Comments: on (feedback on the demo is the point) |
| Visibility & access | **Draft** while setting up, then **Restricted** to check it with a few people, **Public** only when you say so |

Tag notes: `jrpg`, `pixel-art` and `story-rich` do most of the work in
search. `demo` helps people browsing for demos; drop it once the full game
replaces the demo on this page.

Music rights: confirmed by the developer on 2026-12-04 that every Suno track
was made on a paid Suno plan, which allows commercial use, so the demo can
ship the soundtrack. Card `credits_and_licenses` still records the plan
details and adds the in-game credit.

## Images

| itch field | File | Size |
|---|---|---|
| Cover image | `tools/itch_assets/cover.png` | 630 x 500 |
| Screenshots (in this order) | `tools/itch_assets/screenshot_1.png` to `screenshot_5.png` | 1920 x 1080 each |
| Theme > Banner | `tools/itch_assets/banner.png` | 960 x 240 |
| Theme > Background | `tools/itch_assets/background.png` | 1920 x 1080 |

The screenshots, in order:

1. A Terra Virex deployment: the beam firing, the shield turning
2. The send-off parade in the prologue
3. The Pilot Commons, Hiro talking
4. Home, the night before
5. Terra Virex: a wave closing in on the shield

Everything they show is in the demo.

## Theme (Edit theme)

The colours are the game's own palette (`scripts/pal.gd`):

| Theme field | Colour | Palette name |
|---|---|---|
| Background | `#16131f` | INK |
| Inner background | `#383148` | INK2 |
| Text | `#e6e1d3` | TEXT |
| Links | `#7fe4ee` | SYNC |
| Buttons | `#3d7672` | TEAL |
| Button text | `#e6e1d3` | TEXT |
| Header / title text | `#d6cf72` | LEMON |
| Background image | `background.png`, **no repeat**, centred, fixed |
| Banner | `banner.png`, aligned centre; hide the page title text (the banner carries the logo) |
| Layout | Narrow / default column (960 wide, which the banner is drawn for) |
| Font | Header: a pixel-style font if offered (e.g. *Press Start 2P* or *Silkscreen*); body: the default sans |

---

## First devlog post

Post it under **Devlogs > New post** when the page goes public.
Type: **Release**.

> ## The Protektor demo is out
>
> Protektor: Children of the Void is a story-driven sci-fi JRPG about kids
> drafted to pilot war machines, and the free demo is playable now, in the
> browser or as a download for Windows and Linux.
>
> **What's in it:** the prologue, from the letter at home to the parade and
> the badge; training at the Academy; your first deployments on Terra
> Virex, ending with its guardian boss; and the Pilot Commons between
> missions, with your squadmates, ping-pong, the TV and the Starbox console.
>
> **What's next:** the full game adds six more worlds, each with its own boss,
> the rest of the Academy, and five endings depending on who you've become.
> Your demo save (downloaded versions) carries straight into it.
>
> **Tell me what you think.** Comments are open. Anything that confused you,
> broke, or stuck with you is worth hearing. If the browser version
> misbehaves on your phone or browser, say which one.
>
> Thanks for playing.
