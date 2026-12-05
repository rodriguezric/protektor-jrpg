"""Build kit for the Starbox console songs (music/recipes/retro_console_cartridge.md).

    from console_kit import Song, VOICES, KIT, arp, echo, main, pitch, root_in, tones

A song script sets up Song(bpm, beats, bars, prog, sections), adds parts
(p1 lead, p2 arpeggio, tri bass, noise drums, optional p1echo), writes events
in absolute beats, and calls song.write(out, ...). Never hand-edit the
.chipwave JSON: everything goes through `mt`.

`python3 <name>.py` builds <name>.chipwave and ships <name>.ogg beside it;
`--no-ship` builds the .chipwave only.
"""
import os
import subprocess
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True
MT_DIR = Path("/home/rohins/2026_gamedev/CLAUDE/music_tracker")
MT = str(MT_DIR / "mt")
sys.path.insert(0, str(MT_DIR / "cli"))
import notation  # noqa: E402

HERE = Path(__file__).resolve().parent
NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
QUAL = {"": [0, 4, 7], "m": [0, 3, 7], "sus2": [0, 2, 7], "sus4": [0, 5, 7], "7": [0, 4, 7, 10],
        "m7": [0, 3, 7, 10], "maj7": [0, 4, 7, 11], "dim": [0, 3, 6], "aug": [0, 4, 8], "5": [0, 7],
        "add9": [0, 4, 7, 14], "madd9": [0, 3, 7, 14]}
OVERRIDES = ("slide", "vib", "sus", "decay", "duty")

## The console's four channels (plus the echo copy of the lead).
VOICES = {
    "p1":     "wave=sq duty=.25 vol=.10 attack=.003 decay=.12 sus=.6 release=.06 vib=.004 vib_rate=6",
    "p1echo": "wave=sq duty=.25 vol=.04 attack=.003 decay=.12 sus=.6 release=.06",
    "p2":     "wave=sq duty=.125 vol=.06 attack=.002 decay=.08 sus=.3 release=.03",
    "tri":    "wave=tri vol=.16 attack=.003 decay=.1 sus=.7 release=.04",
}

KIT = {
    "kick":  "len=.12 tone=1 wave=tri pitch=[160,50] noise=.2 noise_lp=.3 env=quad gain=.55",
    "snare": "len=.11 noise=1 noise_lp=.8 env=quad gain=.3",
    "hat":   "len=.025 noise=1 env=linear gain=.09",
    "ohat":  "len=.09 noise=1 env=linear gain=.07",
    "crash": "len=.9 noise=1 noise_lp=.85 env=quad gain=.14",
    "tom":   "len=.14 tone=1 wave=tri pitch=[260,120] noise=.1 env=quad gain=.4",
}


def pitch(s):
    """'A4' / 'Bb3' / 'C#5' -> MIDI (C4 = 60)."""
    n = NAMES[s[0]]
    i = 1
    while s[i] in "#b":
        n += 1 if s[i] == "#" else -1
        i += 1
    return n + 12 * (int(s[i:]) + 1)


def chord(name):
    root = NAMES[name[0]]
    i = 1
    while i < len(name) and name[i] in "#b":
        root += 1 if name[i] == "#" else -1
        i += 1
    return root % 12, QUAL[name[i:]]


def tones(name):
    r, ivs = chord(name)
    return {(r + iv) % 12 for iv in ivs}


def root_in(name, low):
    """The chord's root at or just above MIDI `low`."""
    return low + (chord(name)[0] - low) % 12


SUFFIX = {"v": -2.0, "V": -12.0, "u": 1.0}


def mtokens(bar):
    """'A4:1 G4:.5v r:1' -> (pitch or None, beats, overrides). Suffix v = small
    drop (slide -2), V = octave dive (slide -12), u = scoop up (slide +1)."""
    for tok in bar.split():
        p, d = tok.split(":")
        ov = {}
        while d and d[-1] in SUFFIX:
            ov["slide"] = SUFFIX[d[-1]]
            d = d[:-1]
        yield (None if p == "r" else pitch(p)), float(d), ov


class Part:
    """Collects events in absolute beats; velocities 0-1.5."""

    def __init__(self, song, name, inst, kit=False):
        self.song, self.name, self.inst, self.kit = song, name, inst, kit
        self.bars = [[] for _ in range(song.bars)]
        song.parts.append(self)

    def _add(self, t, ev, v):
        t = t % (self.song.bars * self.song.beats)
        b = int(t // self.song.beats + 1e-9)
        ev["t"] = round(t - b * self.song.beats, 6)
        if abs(v - 1) > 1e-9:
            ev["v"] = round(max(.05, min(v, 1.5)), 2)
        self.bars[b].append(ev)

    def note(self, p, t, d, v=1.0, **ov):
        ev = {"d": round(d, 4), "n": int(p)}
        ev.update(ov)
        self._add(t, ev, v)

    def hit(self, drum, t, v=1.0):
        self._add(t, {"drum": drum}, v)

    def melody(self, bars, t0, v=1.0, transpose=0, hold=.85, **ov):
        """Melody bars ('A4:1 G4:.5 r:1 ...') from beat t0."""
        t = t0
        for bar in bars:
            for p, d, nov in mtokens(bar):
                if p is not None:
                    o = dict(ov)
                    o.update(nov)
                    self.note(p + transpose, t, d * hold if d < 2 else d - .1, v, **o)
                t += d
        return t

    def clear(self, b0, b1):
        for b in range(b0, b1):
            self.bars[b] = []

    def events(self):
        for b, evs in enumerate(self.bars):
            for e in evs:
                yield b * self.song.beats + e["t"], e

    def soften(self):
        """Pull notes a semitone off their bar's chord down to a chord tone."""
        for b, events in enumerate(self.bars):
            ts = tones(self.song.prog[b])
            for e in events:
                n = e.get("n")
                if n is None or n % 12 in ts:
                    continue
                if any((n - x) % 12 in (1, 11) for x in ts):
                    while n % 12 not in ts:
                        n -= 1
                    e["n"] = n


class Song:
    def __init__(self, bpm, beats, bars, prog, sections):
        assert len(prog) == bars, f"{len(prog)} chords for {bars} bars"
        self.bpm, self.beats, self.bars, self.prog, self.sections = bpm, beats, bars, prog, sections
        self.parts = []

    def t(self, bar, beat=0.0):
        return bar * self.beats + beat

    def part(self, name, inst=None, kit=False):
        return Part(self, name, inst or name, kit)

    def write(self, out, title, key, notes, voice_over=None, kit_over=None, kit_vol=.5, gain=1.3, drive=1.0, seed=7, loop=True):
        out = str(out)
        voices = dict(VOICES)
        for k, v in (voice_over or {}).items():
            voices[k] = v
        used = {p.inst for p in self.parts if not p.kit}
        sec = ", ".join(f"{n} {a}-{b}" for n, a, b in self.sections)
        mt("new", out, "--empty", "--force", "--bpm", str(self.bpm), "--bars", str(self.bars),
           "--beats", str(self.beats), "--title", title, "--key", key)
        mt("set", out, "chords=" + " ".join(self.prog), f"seed={seed}", f"master.gain={gain}",
           f"master.drive={drive}", f"loop={'true' if loop else 'false'}", "notes=" + notes + " sections: " + sec)
        for inst in sorted(used):
            mt("inst", "set", out, inst, *voices[inst].split())
        if any(p.kit for p in self.parts):
            kit = dict(KIT, **(kit_over or {}))
            used_drums = {e["drum"] for p in self.parts if p.kit for evs in p.bars for e in evs}
            mt("inst", "set", out, "kit", "type=kit", f"vol={kit_vol}")
            for drum in sorted(used_drums):
                mt("drum", "set", out, "kit", drum, *kit[drum].split())
        for part in self.parts:
            mt("track", "add", out, part.name, part.inst)
            text = " | ".join(notation.format_bar(sorted(bar, key=lambda e: e["t"]), self.beats, kit=part.kit,
                                                  names=notation.SHARPS, overrides=OVERRIDES)
                              for bar in part.bars)
            mt("bar", "put", out, part.name, f"1-{self.bars}", text)
        print(mt("check", out))
        return out


def mt(*args):
    r = subprocess.run([MT, *args], capture_output=True, text=True)
    if r.returncode:
        sys.exit(f"mt {' '.join(args[:4])} failed:\n{r.stdout}{r.stderr}")
    return r.stdout


def arp(part, name, t, beats, low=60, step=.25, shape=(0, 1, 2, 3), v=.8, hold=.8):
    """Arpeggiate chord `name` from MIDI `low` up: chord tones in `shape` order
    (indexes into root, 3rd, 5th, octave, 10th, ...), one every `step` beats."""
    r, ivs = chord(name)
    base = root_in(name, low)
    ladder = []
    for o in range(3):
        for iv in sorted(set(i % 12 for i in ivs)):
            ladder.append(base + iv + 12 * o)
    k = 0
    x = 0.0
    while x < beats - 1e-9:
        part.note(ladder[shape[k % len(shape)]], t + x, step * hold, v)
        x += step
        k += 1


def echo(src, dst, delay=.1875, v=1.0):
    """Copy src's notes into dst `delay` beats later (wrapping round the loop)."""
    for t, e in list(src.events()):
        if "n" not in e:
            continue
        ov = {k: e[k] for k in OVERRIDES if k in e}
        dst.note(e["n"], t + delay, e["d"], e.get("v", 1.0) * v, **ov)


def ship(chipwave, quality=4, post_db=0.0):
    """Render <name>.chipwave to <name>.ogg beside it (WAV only in a temp dir).
    post_db sets the shipped level without touching the song's sound (a song
    pushed into the soft-clip for grit is turned down here, not before)."""
    chipwave = Path(chipwave)
    fd, wav = tempfile.mkstemp(suffix=".wav")
    os.close(fd)
    try:
        mt("render", str(chipwave), "-o", wav)
        ogg = chipwave.with_suffix(".ogg")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-af", f"volume={post_db}dB",
                        "-c:a", "libvorbis", "-q:a", str(quality), str(ogg)], check=True)
        print(f"shipped {ogg.name}: {ogg.stat().st_size // 1024} KB")
    finally:
        os.unlink(wav)


def main(build, out_name, post_db=0.0):
    """Shared __main__: python3 <name>.py [--no-ship]."""
    out = HERE / f"{out_name}.chipwave"
    build(out)
    if "--no-ship" not in sys.argv:
        ship(out, post_db=post_db)
