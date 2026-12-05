#!/usr/bin/env python3
"""starbox_duel: "Grid Duel" (recipes/retro_console_cartridge.md). The DUEL
STRIDERS cartridge: cocky, punchy, competitive. Two pulse voices duel: you on
a thin nasal lead (p1, duty .125), the CPU answering on a rounder one (p2,
duty .5), trading calls bar by bar, finishing in unison stabs. A syncopated
triangle bass and a punchy kit under it.
D Dorian, 144 BPM, 4/4. Intro 2 | A 8 | B 8 | A' 6, ending on Am back into
the intro's Dm. 24 bars = 40 s.
"""
from console_kit import Song, main, root_in

SECTIONS = [("Intro", 0, 2), ("A", 2, 10), ("B", 10, 18), ("A'", 18, 24)]
I0, A0, B0, A1 = (s[1] for s in SECTIONS)

I_CH = ["Dm", "Dm"]
A_CH = ["Dm", "G", "Dm", "G", "F", "C", "Am", "Dm"]
B_CH = ["F", "G", "Am", "Dm", "F", "G", "Em", "Am"]
A1_CH = ["Dm", "G", "Dm", "G", "C", "Am"]
PROG = I_CH + A_CH + B_CH + A1_CH

song = Song(144, 4, 24, PROG, SECTIONS)
you = song.part("p1")
cpu = song.part("p2")
tri = song.part("tri")
drums = song.part("noise", "kit", kit=True)

YOU = "wave=sq duty=.125 vol=.10 attack=.002 decay=.1 sus=.5 release=.04 vib=.004 vib_rate=6"
CPU = "wave=sq duty=.5 vol=.07 attack=.002 decay=.1 sus=.5 release=.04"
BASS = "wave=tri vol=.17 attack=.002 decay=.08 sus=.6 release=.03"


def groove(b, fill=False):
    """Syncopated bass (root, root on the 'and' of 2, fifth, octave) and a
    punchy kick/snare with 8th hats."""
    ch, t = PROG[b], song.t(b)
    r = root_in(ch, 38)
    for x, off, v in [(0, 0, 1.0), (.75, 0, .75), (1.5, 7, .8), (2, 0, .95), (2.75, 12, .75), (3.5, 7, .8)]:
        tri.note(r + off, t + x, .3, v)
    for x in (0, .75, 2):
        drums.hit("kick", t + x, .85)
    for x in (1, 3):
        drums.hit("snare", t + x, .7)
    for k in range(8):
        drums.hit("hat", t + k * .5, .5 if k % 2 else .35)
    if fill:
        for k in range(4):
            drums.hit("tom", t + 3 + k * .25, .5 + k * .1)


def section_intro():
    for b in (I0, I0 + 1):
        groove(b, fill=b == I0 + 1)
    # face-off: both voices stab the tonic, then a three-note count-in
    you.melody(["D6:.5 r:3.5", "r:3 A5:.25 A5:.25 A5:.5"], song.t(I0), 1.0, hold=.5)
    cpu.melody(["D5:.5 r:3.5", "r:3 A4:.25 A4:.25 A4:.5"], song.t(I0), 1.0, hold=.5)


## Section A: (you, cpu) per bar. You call in beats 1-2, the CPU answers in
## 3-4; by bar 6 it tops you, in bar 7 it leads, bar 8 is a unison stab.
A_YOU = ["D5:.5 F5:.25 A5:.25 C6:.5 A5:.5 r:2", "B5:.5 G5:.5 D6:1 r:2",
         "F5:.5 E5:.5 D5:.5 A5:.5 r:2", "G5:.25 A5:.25 B5:.5 D6:.5 r:.5 r:2",
         "C6:.5 A5:.5 F5:.5 A5:.5 r:2", "G5:.5 E5:.5 C5:1 r:2",
         "r:2 E6:.5 C6:.5 A5:.5 E5:.5", "D6:.5 r:.5 D6:.5 r:.5 A5:.5 r:.5 D6:.5 r:.5"]
A_CPU = ["r:2 A4:.5 F4:.25 D4:.25 C5:.5 r:.5", "r:2 D5:.5 B4:.5 G4:1",
         "r:2 A4:.5 D5:.5 E5:.5 F5:.5", "r:2 D5:.25 B4:.25 G4:.5 r:1",
         "r:2 F4:.5 A4:.5 C5:.5 r:.5", "r:2 E5:.5 G5:.5 C6:.5 r:.5",
         "A4:.5 C5:.5 E5:1 r:2", "D5:.5 r:.5 D5:.5 r:.5 A4:.5 r:.5 D5:.5 r:.5"]


def section_a():
    you.melody(A_YOU, song.t(A0), 1.0, hold=.6)
    cpu.melody(A_CPU, song.t(A0), 1.0, hold=.6)
    for b in range(A0, B0):
        groove(b, fill=b == B0 - 1)
    drums.hit("crash", song.t(A0), .7)


## Section B: you take a long, cocky line; the CPU keeps the beat with
## staccato off-beat stabs (root / fifth), then answers back in the last bar.
B_YOU = ["A5:1 r:.5 C6:.5 F6:1 E6:1", "D6:1.5 B5:.5 G5:2",
         "C6:.5 B5:.5 A5:.5 E5:.5 A5:1 C6:1", "D6:2 r:1 A5:.5 C6:.5",
         "F6:1 r:.5 E6:.5 C6:1 A5:1", "B5:.5 D6:.5 G6:1 D6:.5 B5:.5 G5:1",
         "E6:1 B5:1 G5:1 E5:1", "A5:.5 C6:.5 E6:.5 A6:.5 r:2"]


def section_b():
    you.melody(B_YOU, song.t(B0), 1.0, hold=.75)
    for b in range(B0, A1):
        ch, t = PROG[b], song.t(b)
        groove(b, fill=b == A1 - 1)
        if b == A1 - 1:
            cpu.melody(["r:2 E5:.5 C5:.5 A4:1"], t, 1.0, hold=.6)
            continue
        r = root_in(ch, 62)
        for k in range(4):
            cpu.note(r + (7 if k % 2 else 0), t + k + .5, .15, .8)
    drums.hit("crash", song.t(B0), .7)


def section_a1():
    you.melody(A_YOU[:4] + ["E6:.5 C6:.5 G5:.5 E5:.5 r:2", "A5:.5 r:.5 C6:.5 r:.5 E6:.5 r:.5 A6:1"],
               song.t(A1), 1.0, hold=.6)
    cpu.melody(A_CPU[:4] + ["r:2 G4:.5 C5:.5 E5:.5 G5:.5", "A4:.5 r:.5 C5:.5 r:.5 E5:.5 r:.5 A5:1"],
               song.t(A1), 1.0, hold=.6)
    for b in range(A1, A1 + 6):
        groove(b, fill=b == A1 + 5)
    drums.hit("crash", song.t(A1), .7)


def build(out):
    section_intro()
    section_a()
    section_b()
    section_a1()
    return song.write(out, "Grid Duel", "D Dorian",
                      "Starbox DUEL STRIDERS cartridge (protektor-jrpg), recipes/retro_console_cartridge.md. "
                      "Call and response between two pulses (you vs. the CPU), staccato stabs.",
                      voice_over={"p1": YOU, "p2": CPU, "tri": BASS}, kit_vol=.55)


if __name__ == "__main__":
    main(build, "starbox_duel", post_db=2.5)  # level: recipe §6 mix target
