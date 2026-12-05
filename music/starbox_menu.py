#!/usr/bin/env python3
"""starbox_menu: "Shelf of Stars" (recipes/retro_console_cartridge.md). The
Starbox's cartridge-shelf loop: a round, friendly pulse hook over a bouncy
octave bass. The power-on sweep that leads into it is its own one-shot,
starbox_boot.py.
F major, 112 BPM, 4/4. A 8 | B 6, ending on C7 back into A.
14 bars = 30 s.
"""
from console_kit import Song, arp, main, root_in

SECTIONS = [("A", 0, 8), ("B", 8, 14)]
A0, B0 = (s[1] for s in SECTIONS)

A_CH = ["Fmaj7", "Dm", "Bb", "C", "Fmaj7", "Am7", "C7", "F"]
B_CH = ["Bb", "C", "Am", "Dm", "Gm", "C7"]
PROG = A_CH + B_CH

song = Song(112, 4, 14, PROG, SECTIONS)
p1 = song.part("p1")
p2 = song.part("p2")
tri = song.part("tri")
drums = song.part("noise", "kit", kit=True)


HOOK_A = ["C5:.75 A4:.25 C5:.5 F5:.5 E5:1 C5:1", "D5:.75 F5:.25 A5:.5 G5:.5 F5:1.5 r:.5",
          "D5:.5 F5:.5 Bb5:.5 A5:.5 F5:1 D5:.5 F5:.5", "E5:1.5 G5:.5 C5:2",
          "C5:.75 A4:.25 C5:.5 F5:.5 E5:1 C5:1", "E5:.75 C5:.25 E5:.5 A5:.5 G5:1 E5:1",
          "G5:.5 E5:.5 G5:.5 C6:.5 Bb5:1 G5:1", "A5:1.5 G5:.5 F5:2"]


def groove(b0, b1, kick_only=False):
    """Bouncy octave bass (8ths, root / octave), 16th arps on p2, a light beat."""
    for b in range(b0, b1):
        ch, t = PROG[b], song.t(b)
        r = root_in(ch, 41)
        for k in range(8):
            tri.note(r + (12 if k % 2 else 0), t + k * .5, .3, .9 if k % 2 == 0 else .7)
        arp(p2, ch, t, 4, low=60, step=.25, shape=(0, 1, 2, 3, 2, 1), v=.55)
        for k in range(4):
            drums.hit("kick" if k % 2 == 0 else "snare", t + k, .8 if k % 2 == 0 else .6)
            drums.hit("hat", t + k + .5, .6)


def section_a():
    p1.melody(HOOK_A, song.t(A0), .9)
    groove(A0, B0)


LEAD_B = ["F5:1 D5:.5 F5:.5 Bb5:2", "G5:1 E5:.5 G5:.5 C6:2", "A5:.5 G5:.5 E5:.5 C5:.5 E5:1 A5:1",
          "F5:1.5 E5:.5 D5:2", "D5:.5 G5:.5 Bb5:.5 D6:.5 Bb5:.5 A5:.5 G5:1", "C6:.5 Bb5:.5 G5:.5 E5:.5 C5:1 r:1"]
# p2 answers in the lead's held notes (beats 3-4 of bars 1, 2 and 4)
ANSWER_B = {0: "Bb4:.25 D5:.25 F5:.25 D5:.25 Bb4:.5 r:.5", 1: "C5:.25 E5:.25 G5:.25 E5:.25 C5:.5 r:.5",
            3: "A4:.25 D5:.25 F5:.25 A5:.25 F5:.5 r:.5"}


def section_b():
    p1.melody(LEAD_B, song.t(B0), .9)
    for b in range(B0, B0 + 6):
        ch, t = PROG[b], song.t(b)
        r = root_in(ch, 41)
        if b - B0 in ANSWER_B:
            p2.melody([ANSWER_B[b - B0]], t + 2, .7, hold=.7)
        else:
            arp(p2, ch, t, 4, low=60, step=.25, shape=(0, 1, 2, 3, 2, 1), v=.45)
        # a walking bass: root, octave, fifth, octave, with the next chord's fifth leading in
        nxt = root_in(PROG[(b + 1) % len(PROG)], 41)
        line = [r, r + 12, r + 7, r + 12, r, r + 12, r + 7, nxt - 5 if nxt - 5 >= 40 else nxt + 7]
        for k, n in enumerate(line):
            tri.note(n, t + k * .5, .3, .9 if k % 2 == 0 else .7)
        for k in range(4):
            drums.hit("kick" if k % 2 == 0 else "snare", t + k, .8 if k % 2 == 0 else .6)
            drums.hit("hat", t + k + .5, .6)
            drums.hit("hat", t + k + .75, .35)
    drums.hit("crash", song.t(B0), .7)
    for k in range(4):
        drums.hit("tom", song.t(B0 + 5, 2 + k * .5), .5 + k * .1)


def build(out):
    section_a()
    section_b()
    return song.write(out, "Shelf of Stars", "F major",
                      "Starbox shelf loop (protektor-jrpg), recipes/retro_console_cartridge.md. "
                      "Power-on sweep, round pulse hook, bouncy octave bass.", voice_over={"p1": "wave=sq duty=.5 vol=.10 attack=.003 decay=.15 sus=.6 release=.08 vib=.004 vib_rate=6"})


if __name__ == "__main__":
    main(build, "starbox_menu", post_db=1.5)  # level: recipe §6 mix target
