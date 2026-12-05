#!/usr/bin/env python3
"""starbox_boot: the Starbox power-on (recipes/retro_console_cartridge.md).
Played once when the console turns on, then starbox_menu ("Shelf of Stars")
loops on the shelf: a 32nd-note sweep up and down through F, then the menu
hook's pickup on C7 over a tom fill. Not looped.
F major, 112 BPM, 4/4. Intro 2. 2 bars = 4.3 s (plus the last note's ring).
"""
from console_kit import Song, arp, main, root_in

SECTIONS = [("Intro", 0, 2)]
PROG = ["F", "C7"]

song = Song(112, 4, 2, PROG, SECTIONS)
p1 = song.part("p1")
p2 = song.part("p2")
tri = song.part("tri")
drums = song.part("noise", "kit", kit=True)


def section_intro():
    arp(p2, "F", song.t(0), 4, low=53, step=.125, shape=tuple(range(9)) + (8, 7, 6, 5, 4, 3, 2), v=.75)
    p1.melody(["r:2 C5:.5 E5:.5 G5:.5 Bb5:.5"], song.t(1), .8)
    for k in range(4):
        drums.hit("tom", song.t(1, 2 + k * .5), .5 + k * .1)
    tri.note(root_in("C", 36), song.t(1), 1.8, .8)


def build(out):
    section_intro()
    return song.write(out, "Starbox Power-On", "F major",
                      "Starbox boot one-shot (protektor-jrpg), recipes/retro_console_cartridge.md. Leads into starbox_menu.",
                      voice_over={"p1": "wave=sq duty=.5 vol=.10 attack=.003 decay=.15 sus=.6 release=.08 vib=.004 vib_rate=6"},
                      loop=False)


if __name__ == "__main__":
    main(build, "starbox_boot", post_db=4.0)  # level: recipe §6 mix target
