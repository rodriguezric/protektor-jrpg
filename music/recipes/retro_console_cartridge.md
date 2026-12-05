# Recipe: Retro console cartridge

Music for a game *inside* the game: a cheap 8-bit home console (the Starbox)
and the cartridges played on it. It should sound like a machine one or two
generations older than the game around it. A few hard-panned square waves, a
triangle bass, a noise drum and nothing else. The songs are short, catchy,
loop tightly, and every cartridge has its own instantly recognisable hook.

Reference songs (this project, `music/`):
- `starbox_boot` — the power-on sting, a one-shot (F major, 112, 2 bars) that hands over to the menu loop.
- `starbox_menu` "Shelf of Stars" — the shelf loop (F major, 112, A 8 | B 6).
- `starbox_protektor` "Steel That Never Sleeps" — PROTEKTOR (A minor, 160, Riff 8 | Stabs 8 | Hook 8 | Peak 8):
  a driven pulse bass riff carries it and the lead joins in stages; no intro.
- `starbox_duel` "Grid Duel" — DUEL STRIDERS (D Dorian, 144, Intro 2 | A 8 | B 8 | A' 6): two pulses trade calls.
- `starbox_sword` "A Hero's Blade" — SWORD STORY (E minor, 132, A 8 | B 8 | A' 6): a western, after the
  opening of The Caravan Thief's "Draw!" (twang + half-beat twang echo, gallop); no intro, no slides.

Build kit: `music/console_kit.py` (Song/Part helpers, the four channel voices,
the noise kit, `arp()`, `echo()`, `ship()`). The general mechanics (Part,
melody tokens, `mt` usage, `soften()`) follow the Mischief Road kits
(`~/gamedev/sword_stories/03_the_mischief_road/music/story_kit.py`,
`western_kit.py`).

## How it differs from the other recipes

- **Four channels, honestly.** At most two pulse voices (`p1`, `p2`), one
  triangle (`tri`) and one noise kit (`noise`) sound at once, the way a cheap
  console would play them. A third "echo" pulse is allowed only as a delayed,
  quieter copy of `p1` (a fake reverb, as real cartridges did with a spare
  channel). No pads, choirs, saws or sine bells.
- **Chords are arpeggiated, not held.** Harmony comes from fast arpeggios
  (16ths or 32nds) on `p2` and from the bass line, never from stacked notes.
- **Short loops.** 16–32 bars, 20–50 s. The player hears the loop many times
  in a session, so the hook must come back within 8 bars, and the turnaround
  must land cleanly on bar 1.
- **Softer than the main score.** Mix at -17 to -19 dB RMS (the game's own
  tracks are about -15) so the toy console sounds like a toy, through a TV.
- **One idea per cartridge.** Each song is named after its game's mechanic and
  should "sound like the game plays": a shooter's driving 16ths, a duel's
  call-and-response, an adventure's march.

## §1 Prompt sheet

Ask these for each song (defaults first). Flag any answer that makes the song
close to an existing reference song (same key *and* tempo *and* hook shape),
or close to a famous real console tune: the hook must be original.

| # | Question | Default | Examples |
|---|---|---|---|
| 1 | File name (in `music/`) | `starbox_<game id>` | `starbox_menu`, `starbox_duel` |
| 2 | Title | after the cartridge | "Shelf of Stars", "Steel That Never Sleeps" |
| 3 | Where it plays / what the player does | the cartridge's gameplay | shelf browsing, endless shooter, duel ladder |
| 4 | Mood in three words | per game | bright, cocky, nervous |
| 5 | Key and mode | per game, all four different | A minor, D Dorian, F major, E minor |
| 6 | Tempo | menu 112, shooter 160, duel 144, adventure 132 | 90–180 |
| 7 | Length (bars) and loop shape | 24 bars: Intro 2 \| A 8 \| B 8 \| A' 6 → loop to A | 16 bars A/B; 32 bars A/B/A/C |
| 8 | Lead colour (`p1` duty) | .25 (bright) | .125 (thin, nasal), .5 (round, hollow) |
| 9 | Hook idea | written by Claude from 3–4 | "a rising fourth that answers itself", "a fanfare cut short" |
| 10 | Special trick | one per song | pitch-slide drops, octave-jumping bass, a 3/4 bar, a key lift in A' |
| 11 | Drums | four-on-floor noise kick + snare | half-time, march, none in intro |

## §2 Form

Default 24 bars, looping back to bar 3 (A) through the intro's 2-bar
pickup written so that bar 24 resolves into bar 1 as well:

| Section | Bars | What happens |
|---|---|---|
| Intro | 2 | the hook's first motif alone on `p1` (or a drum fill), the cartridge "starting up" |
| A | 8 | the hook, stated twice (4 + 4), second time answered or varied |
| B | 8 | contrast: new register or relative key, arpeggios busier, bass moves more |
| A' | 6 | the hook once more, then a 2-bar turnaround (V or a bVI–bVII climb) back to bar 1 |

Menus and shelf music can be shorter (16 bars, A/B) and calmer; action
cartridges may add a C section (8 bars) of pure drive (bass + arps + drums,
lead resting or doubling the bass) for 32 bars.

## §3 Harmony

- Diatonic triads, mostly i–bVI–bVII (minor) or I–IV–V–vi (major). One chord
  per bar, two in turnarounds.
- The arpeggio on `p2` plays the bar's chord tones in a fixed shape
  (root-3-5-8 up, or up-down), 16ths at 140+ BPM, 32nds below.
- The bass (`tri`) walks root–octave–fifth patterns; in drive sections it
  pumps 8ths on the root with octave jumps.
- The lead uses chord tones on strong beats; passing tones are fine on weak
  8ths. `mt check` "out of key" warnings must be zero; "clash" warnings only
  on deliberate passing tones.

## §4 Tracks and voices

| Track | Voice | Role | Level (`--only` RMS) |
|---|---|---|---|
| `p1` | pulse, duty per §1 #8, vol .10, short decay, sus .6 | lead / hook | -22 to -25 dB |
| `p1echo` | same as `p1`, vol .04, delayed 3/16 beat | fake reverb on the lead (optional) | -30 to -34 dB |
| `p2` | pulse duty .125 or .5 (the other from `p1`), vol .06, very short | arpeggios, counter-lines | -25 to -28 dB |
| `tri` | triangle, vol .16, sus .7 | bass | -21 to -24 dB |
| `noise` | kit: `kick` (low tone + noise), `snare` (noise), `hat` (very short noise), `crash` | drums | -24 to -28 dB |

Voices are fixed in `console_kit.VOICES`/`KIT`; a song may override duty or
decay but not change the wave.

## §5 Writing guide by section

- **Intro.** Two bars. Either a drum fill + the hook's first three notes, or a
  quick "power-on" arpeggio sweep. It also has to work as the bar the loop
  passes through.
- **A.** Write the hook first, in 2-bar phrases. A strong rhythm (dotted 8ths,
  syncopation) matters more than range; keep it within a ninth. Bar 4's phrase
  ends open (on 2 or 5), bar 8's closes (on 1).
- **B.** Move the lead up a fourth or down to the low register; let `p2`
  answer the lead in the gaps (call and response). Bass more active.
- **A'.** The hook again, varied in its last two bars into the turnaround.
  The very last bar must lead into bar 1 (dominant, or a rising run).
- **Echo.** If used, the `p1echo` copy is 3/16 of a beat late (at 140+ BPM)
  and softened so it never clashes with the next chord.

## §5b What the user asked for while making the reference songs

- **Intros:** a start-up intro is either split into its own one-shot (the
  menu's power-on, `loop=False`, listed in `Sfx.ONE_SHOTS`) or dropped. Don't
  keep a once-only intro inside a looping cue.
- **"Distorted bass":** put the bass on the pulse (`duty .125`, vol .15),
  double it on the triangle, and push the master into the soft-clip
  (`gain 1.4, drive 1.8`). That is far over the level target, so the song's
  sound stays as approved and `ship(post_db=...)` turns the OGG down.
- **Westerns:** the twang + twang-echo sound is liked; the downward slides
  on phrase ends were not.

## §6 Build, checks and pitfalls

Build: `python3 music/<name>.py` (`--no-ship` builds the `.chipwave` only).
Ship writes `music/<name>.ogg` through a temp WAV; then run
`godot --headless --path . --import` so `music/<name>.ogg.import` exists.

Checks:
1. `mt check` clean (no out-of-key notes; peaks under 1.5 estimated).
2. `python3 music/console_measure.py music/<name>.chipwave "Intro:0-2,A:2-10,..."`:
   track levels within §4, sections within 3 dB of each other (an intro may
   be 6 dB softer). The mix target (-17 to -19 dB RMS, peak under -1 dBFS) is
   checked on the shipped OGG
   (`ffmpeg -i music/<name>.ogg -af volumedetect -f null -`), and set with
   `main(build, name, post_db=...)`. Shipped: menu, duel, sword, protektor
   -18.0 to -18.4 dB; the boot sting -20.7 dB.
3. Loop: play with `--loops 2`; the seam must not click or stumble.

Pitfalls:
- Two pulses on the same pitch phase-cancel: keep `p2`'s arpeggio out of the
  lead's octave, or a different duty.
- Arpeggios at 32nds above 150 BPM turn into buzz; use 16ths.
- The triangle is quiet at low pitch: a bass under E2 disappears.
- The noise snare is loud for its size: keep its velocity at .6–.8.
- Loop `loop_offset` isn't needed: these songs loop whole.
