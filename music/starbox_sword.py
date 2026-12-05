#!/usr/bin/env python3
"""starbox_sword: "A Hero's Blade" (recipes/retro_console_cartridge.md). The
SWORD STORY cartridge, scored like a western movie. Its sound follows the
opening of "Draw!" (The Caravan Thief's battle theme): a low twang lead (thin
pulse, long decay, little sustain) with a quieter twang echo half a beat
behind. A galloping beat (8th + two 16ths) and a galloping triangle bass, a
big trumpet-like call in B with the second pulse a third below, and the
melody an octave up in A', turning on B7 back into A.
E minor, 132 BPM, 4/4. A 8 | B 8 | A' 6. 22 bars = 40 s.
"""
from console_kit import Song, echo, main, mtokens, root_in, tones

SECTIONS = [("A", 0, 8), ("B", 8, 16), ("A'", 16, 22)]
A0, B0, A1 = (s[1] for s in SECTIONS)

A_CH = ["Em", "Em", "C", "D", "Em", "Am", "B7", "Em"]
B_CH = ["Am", "Em", "D", "G", "C", "Am", "B7", "B7"]
A1_CH = ["Em", "Em", "C", "D", "C", "B7"]
PROG = A_CH + B_CH + A1_CH

song = Song(132, 4, 22, PROG, SECTIONS)
twang = song.part("p1")
techo = song.part("p1echo")
p2 = song.part("p2")
tri = song.part("tri")
drums = song.part("noise", "kit", kit=True)

TWANG = "wave=sq duty=.125 vol=.11 attack=.002 decay=.45 sus=.12 release=.35 vib=.004 vib_rate=6"
TWANG_ECHO = "wave=sq duty=.125 vol=.045 attack=.002 decay=.45 sus=.12 release=.35 vib=.004 vib_rate=6"
P2 = "wave=sq duty=.5 vol=.06 attack=.01 decay=.2 sus=.6 release=.1"
BASS = "wave=tri vol=.16 attack=.003 decay=.1 sus=.7 release=.04"
KIT_OVER = {
    "whip":  "len=.12 tone=.3 wave=sq pitch=[2600,900] noise=1 noise_lp=.95 env=quad gain=.35",
    "clop":  "len=.05 tone=.9 wave=tri pitch=[780,620] noise=.25 noise_lp=.5 env=quad gain=.3",
    "clop2": "len=.06 tone=.9 wave=tri pitch=[560,440] noise=.25 noise_lp=.4 env=quad gain=.3",
}

HOOK = ["E4:1.5 B3:.5 E4:.5 G4:.5 B4:1", "G4:.5 F#4:.5 E4:.5 D4:.5 E4:2",
        "C4:1.5 E4:.5 G4:.5 A4:.5 G4:1", "F#4:1 A4:1 D5:1.5 C5:.5",
        "B4:1.5 G4:.5 E4:.5 G4:.5 B4:1", "C5:1.5 B4:.5 A4:.5 E4:.5 A4:1",
        "B4:.5 A4:.5 F#4:.5 D#4:.5 F#4:1 A4:1", "G4:1 F#4:.5 D#4:.5 E4:2"]


def gallop(b, roll=False, whip=False):
    """The gallop: hooves (8th + two 16ths per beat), kick on 1 and 3, a soft
    snare on 2 and 4, and the bass galloping root / fifth / octave."""
    ch, t = PROG[b], song.t(b)
    r = root_in(ch, 40)
    for k in range(4):
        drums.hit("clop", t + k, .75)
        drums.hit("clop2", t + k + .5, .5)
        drums.hit("clop2", t + k + .75, .55)
        drums.hit("kick" if k % 2 == 0 else "snare", t + k, .8 if k % 2 == 0 else .5)
        tri.note(r, t + k, .4, .95)
        tri.note(r + (12 if k % 2 else 7), t + k + .5, .2, .6)
        tri.note(r + (7 if k % 2 else 12), t + k + .75, .2, .6)
    if roll:
        for k in range(8):
            drums.hit("snare", t + 2 + k * .25, .3 + k * .06)
    if whip:
        drums.hit("whip", t + 3.5, .85)


def section_a():
    twang.melody(HOOK, song.t(A0), .85, hold=.85)
    for b in range(A0, B0):
        gallop(b, whip=b == B0 - 1)
    drums.hit("crash", song.t(A0), .8)


B_LEAD = ["E5:2 A5:1 C6:1", "B5:3 r:1", "A5:1 F#5:1 D5:1 A5:1", "B5:2 D6:1 B5:1",
          "G5:1 E5:1 C5:1 E5:1", "A5:1.5 C6:.5 E6:2", "D#6:1 B5:1 A5:1 F#5:1", "B5:3 r:1"]


def under(p, name, gap=3):
    """The highest tone of chord `name` at least `gap` semitones below p."""
    ts = tones(name)
    q = p - gap
    while q % 12 not in ts:
        q -= 1
    return q


def section_b():
    twang.melody(B_LEAD, song.t(B0), .85, hold=.9)
    # p2 holds a third-ish below, like a second trumpet
    t = song.t(B0)
    for i, bar in enumerate(B_LEAD):
        for n, d, ov in mtokens(bar):
            if n is not None:
                p2.note(under(n, PROG[B0 + i]), t, d * .9 if d < 2 else d - .1, .85, **ov)
            t += d
    for b in range(B0, A1):
        gallop(b, roll=b == A1 - 1)
    drums.hit("crash", song.t(B0), .8)


def section_a1():
    # the melody an octave up, then a B7 call back into A
    end = twang.melody(HOOK[:4], song.t(A1), .85, transpose=12, hold=.85)
    twang.melody(["E5:1 G5:1 C6:1 E6:1", "D#6:1 B5:1 F#5:1 B4:1"], end, .85, hold=.85)
    for b in range(A1, A1 + 6):
        gallop(b, whip=b == A1 + 5)
    drums.hit("crash", song.t(A1), .9)


def build(out):
    section_a()
    section_b()
    section_a1()
    echo(twang, techo, .5, .7)
    techo.soften()
    return song.write(out, "A Hero's Blade", "E minor",
                      "Starbox SWORD STORY cartridge (protektor-jrpg), recipes/retro_console_cartridge.md. "
                      "Western: twang lead + half-beat twang echo (after Draw!'s opening), gallop, trumpet-like call in B.",
                      voice_over={"p1": TWANG, "p1echo": TWANG_ECHO, "p2": P2, "tri": BASS},
                      kit_over=KIT_OVER, kit_vol=.55)


if __name__ == "__main__":
    main(build, "starbox_sword")
