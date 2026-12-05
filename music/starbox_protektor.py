#!/usr/bin/env python3
"""starbox_protektor: "Steel That Never Sleeps" (recipes/retro_console_cartridge.md).
The PROTEKTOR cartridge's loop, from the first frame of play. A gritty, driven bass riff carries the whole
track; the lead joins in stages: none, then stabs, then the hook, then a
high peak that dives and drops back to the bare riff at the loop.
Bass: a thin pulse pushed into the master soft-clip, doubled by the triangle.
A minor, 160 BPM, 4/4. Riff 8 | Stabs 8 | Hook 8 | Peak 8, on
Am Am F G Am Am F E throughout. 32 bars = 48 s.
"""
from console_kit import Song, main, root_in

SECTIONS = [("Riff", 0, 8), ("Stabs", 8, 16), ("Hook", 16, 24), ("Peak", 24, 32)]
R0, S0, H0, P0 = (s[1] for s in SECTIONS)

CH = ["Am", "Am", "F", "G", "Am", "Am", "F", "E"]
PROG = CH * 4

song = Song(160, 4, 32, PROG, SECTIONS)
p1 = song.part("p1")
bass = song.part("p2")
sub = song.part("tri")
drums = song.part("noise", "kit", kit=True)

## The gritty bass: a thin, loud pulse (it's what clips) and a triangle under it.
FUZZ = "wave=sq duty=.125 vol=.15 attack=.002 decay=.05 sus=.9 release=.02"
SUB = "wave=tri vol=.18 attack=.002 decay=.06 sus=.8 release=.03"
LEAD = "wave=sq duty=.25 vol=.09 attack=.003 decay=.12 sus=.6 release=.06 vib=.005 vib_rate=6"

## The riff, as offsets from the bar's root, one per 8th: it throbs on the
## root and kicks up to the octave and fifth.
RIFF = [0, 0, 12, 0, 7, 0, 12, 7]
RIFF_TURN = [0, 0, 12, 0, 7, 7, 12, 12]


def riff(b, stop_at=8):
    ch, t = PROG[b], song.t(b)
    r = root_in(ch, 40)
    pat = RIFF_TURN if b % 8 == 7 else RIFF
    for k, off in enumerate(pat[:stop_at]):
        v = 1.0 if k % 2 == 0 else .75
        bass.note(r + off, t + k * .5, .4, v)
        sub.note(r + off, t + k * .5, .4, v)


def beat(b, snare=True, hats=8, crash=False):
    t = song.t(b)
    for k in range(4):
        drums.hit("kick", t + k, .85)
        if snare and k % 2:
            drums.hit("snare", t + k, .65)
    step = 4 / hats
    for k in range(hats):
        drums.hit("hat", t + k * step, .5 if hats == 8 or k % 2 == 0 else .3)
    if crash:
        drums.hit("crash", t, .75)


def section_riff():
    for b in range(R0, S0):
        riff(b)
        beat(b, snare=b >= R0 + 4)


STABS = ["r:2 E5:.25 A5:.25 r:1.5", "r:2 E5:.25 C6:.25 r:.5 B5:.5 r:.5",
         "r:2 F5:.25 C6:.25 r:1.5", "r:2 G5:.25 D6:.25 r:.5 B5:1v",
         "r:2 E5:.25 A5:.25 r:1.5", "r:1 A5:.25 C6:.25 E6:.5 r:2",
         "r:2 C6:.25 A5:.25 F5:.5 r:1", "r:2 E5:.25 G#5:.25 B5:.5 E6:1V"]


def section_stabs():
    p1.melody(STABS, song.t(S0), .85, hold=.8)
    for b in range(S0, H0):
        riff(b)
        beat(b, crash=b == S0)


HOOK = ["A5:.75 E5:.25 A5:.5 B5:.5 C6:.5 B5:.5 A5:1", "E5:1.5 r:.5 C5:.5 E5:.5 A5:1v",
        "F5:.75 C5:.25 F5:.5 G5:.5 A5:1 C6:1v", "D6:.5 B5:.5 G5:.5 D5:.5 G5:1 B5:1",
        "A5:.75 E5:.25 A5:.5 B5:.5 C6:.5 D6:.5 E6:1", "E6:1.5 D6:.5 C6:.5 B5:.5 A5:1",
        "C6:.5 A5:.5 F5:.5 A5:.5 C6:1 F6:1", "E6:1 B5:1 G#5:1 E5:1v"]


def section_hook():
    p1.melody(HOOK, song.t(H0), .95)
    for b in range(H0, P0):
        riff(b)
        beat(b, crash=b in (H0, H0 + 4))


PEAK = ["A5:.25 C6:.25 E6:.25 A6:.25 E6:.5 C6:.5 A5:.5 E6:.5 A6:1v", "E6:1.5 C6:.5 A5:1 E6:1V",
        "F5:.25 A5:.25 C6:.25 F6:.25 C6:.5 A5:.5 F5:.5 C6:.5 F6:1v", "G6:1.5 D6:.5 B5:1 G5:1",
        "A5:.25 C6:.25 E6:.25 A6:.25 E6:.5 C6:.5 A5:.5 E6:.5 A6:1v", "C6:.5 B5:.5 A5:.5 B5:.5 C6:.5 E6:.5 A6:1",
        "A6:1 F6:.5 C6:.5 A5:1 F5:1", "E6:2V r:2"]


def section_peak():
    p1.melody(PEAK, song.t(P0), .95)
    for b in range(P0, P0 + 8):
        last = b == P0 + 7
        riff(b, stop_at=4 if last else 8)   # the last bar drops out for the loop
        beat(b, hats=16, crash=b in (P0, P0 + 4))
    t = song.t(P0 + 7, 2)
    for k in range(8):
        drums.hit("snare", t + k * .25, .3 + k * .06)


def build(out):
    section_riff()
    section_stabs()
    section_hook()
    section_peak()
    return song.write(out, "Steel That Never Sleeps", "A minor",
                      "Starbox PROTEKTOR cartridge loop (protektor-jrpg), recipes/retro_console_cartridge.md. "
                      "Driven pulse bass riff; the lead joins in stages.",
                      voice_over={"p2": FUZZ, "tri": SUB, "p1": LEAD}, kit_vol=.55, gain=1.4, drive=1.8)


if __name__ == "__main__":
    main(build, "starbox_protektor", post_db=-9.5)  # level: recipe §6 mix target
