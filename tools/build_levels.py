#!/usr/bin/env python3
"""Builds data/missions/<planet>_level_0N.json from authored level plans.

    python3 tools/build_levels.py              # rebuild every planet defined here
    python3 tools/build_levels.py terra_virex  # one planet

Each planet is a function that returns its three levels as lists of phases.
A phase is a name plus events made with the pattern helpers below, laid out
on a clock. The builder keeps each level's existing header (music, texture,
name) and its completion triggers (end message, story handoff), writes a
`phases` summary for design review, and replaces `events`.

Design sources: the original Protektor docs (Protektor_Arcade_Mode_Planetary_
Design.txt, data/planet_types.json, pattern_primitives.json). Level rules:
beatable with the standard kit; L1 ~90 s, L2 ~120 s (ends on a mini-boss),
L3 ~150 s (ends on the planet boss); check with tools/level_report.py and the
levelcheck autotest.

Enemies: levels always name the shared base ids from data/enemies.json
(drone_basic, charger_drone, asteroid, ...). Each planet's look and tuning
for them lives in data/enemy_rosters.json and is applied when the mission
spawns them; the move_speed written here is scaled by the roster's speed
ratio, so RAMP still applies on top.

Angles are compass degrees: 0 top, 90 right, 180 bottom, 270 left.

Flow: build() compacts the clock so the arena is never quiet for long. Any
gap between one arrival (spawn or boss) and the next longer than the
level's max_gap is closed up, and everything after it moves earlier
(freeze release times too). The only long quiet is one you ask for with
breather(sec), meant for just before a hard, constant-pressure stretch.

Variety: every pattern call is turned to a fresh angle (a multiple of 15
degrees) and, half the time, mirrored, from a generator seeded per level,
so a pattern that comes back never comes from the same places; the build
is still the same every run. Rule of thumb when writing a level: no helper
more than twice in one level, and mix the planet's signature with the
shared vocabulary (pincer, fan_sweep, cluster, feint, stutter, orbiters).

Difficulty: the scripts below are written at level-1 intensity; RAMP turns
levels 2 and 3 up without rewriting them. Per level index it sets
  speed   - every threat's move_speed is multiplied by it,
  escort  - the chance each arrival brings a drone from the far side,
  max_gap - the longest quiet allowed between arrivals.
Level 1 is the baseline and is left exactly as written. A planet can keep
escorts off (Umbra Vacua: its threats are few on purpose).
"""
import json
import os
import random
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ENEMIES = json.load(open(os.path.join(ROOT, "data", "enemies.json")))

## level index -> (speed, escort chance, max_gap). Level 1 is the baseline.
RAMP = {1: (1.0, 0.0, 2.2), 2: (1.12, 0.2, 1.8), 3: (1.24, 0.34, 1.5)}
## planets whose threats stay few on purpose: no escorts, longer quiets
SPARSE = {"umbra_vacua": 3.2}

## Planet tiers, on top of RAMP: Terra Virex is the easiest; Ignara Prime and
## Glacien IX are harder; Umbra Vacua, Viscera Nova, Mechanon Ascens and
## Tempestris are the hardest. tier -> (extra speed, extra escort chance,
## seconds off max_gap). Level 1s get half of it, so their designs stay as
## written but still sit in tier order.
TIERS = {1: (0.0, 0.0, 0.0), 2: (0.05, 0.08, 0.1), 3: (0.10, 0.14, 0.2)}
## Per-level nudges where a planet's own vocabulary sits off its tier:
## Glacien's slow freeze-and-thaw reads easier than its density, and
## Ignara's fast lanes read harder (its L3 should be quite challenging, not
## top-tier). (planet, level) -> (speed, escort)
NUDGE = {("glacien_ix", 1): (0.03, 0.06), ("glacien_ix", 2): (0.04, 0.08), ("glacien_ix", 3): (0.05, 0.10),
         ("ignara_prime", 3): (-0.04, -0.06)}
PLANET_TIER = {"terra_virex": 1, "ignara_prime": 2, "glacien_ix": 2,
               "umbra_vacua": 3, "viscera_nova": 3, "mechanon_ascens": 3, "tempestris": 3}


## Seconds from a belt's first rock entering to it standing between its side
## and the planet, less the time a drone takes to fly in behind it.
BELT_LEAD = 2.6
## Seconds for a belt to stretch over the whole of its side.
BELT_ACROSS = 6.4
## A belt's clumps, (size, size) in flight order: a big rock with a smaller
## companion, never two alike side by side.
CLUMPS = [(52, 26), (30, 44), (46, 22), (24, 50), (40, 32)]


class Level:
    """A clock plus the events laid on it."""

    def __init__(self, planet: str, index: int):
        self.planet = planet
        self.index = index
        self.t = 0.0
        self.events = []
        self.phases = []
        self._n = 0
        ## longest quiet between arrivals before build() closes it up
        self._breathers = []
        self.rng = random.Random("%s:%d" % (planet, index))
        self._rot = 0.0
        self._flip = 1.0
        self._depth = 0
        speed, escort, gap = RAMP[index]
        if planet in SPARSE:
            escort, gap = 0.0, SPARSE[planet] - (index - 1) * 0.4
        t_speed, t_escort, t_gap = TIERS[PLANET_TIER.get(planet, 1)]
        share = 0.5 if index == 1 else 1.0
        self.speed = round(speed + t_speed * share, 3)
        self.escort = 0.0 if planet in SPARSE else escort + t_escort * share
        self.max_gap = gap - t_gap * share
        n_speed, n_escort = NUDGE.get((planet, index), (0.0, 0.0))
        self.speed = round(self.speed + n_speed, 3)
        self.escort = max(0.0, self.escort + n_escort) if planet not in SPARSE else 0.0

    # -- clock ---------------------------------------------------------------
    def phase(self, phase_id: str, message: str = ""):
        self.phases.append({"phase_id": phase_id, "start_sec": round(self.t, 2)})
        if message:
            self.msg(message)
        return self

    def wait(self, sec: float):
        self.t += sec
        return self

    def _ev(self, e: dict, at: float = None):
        self._n += 1
        e["id"] = "%s_level_%02d_%03d" % (self.planet, self.index, self._n)
        e["time"] = round(self.t if at is None else at, 2)
        self.events.append(e)

    # -- primitives ----------------------------------------------------------
    def _deg(self, deg: float) -> int:
        """A pattern's angle after this call's turn and mirror."""
        return int(round(deg * self._flip + self._rot)) % 360

    def spawn(self, kind: str, deg: float, dt: float = 0.0, **extra):
        e = {"type": "spawn_enemy", "enemy_type": kind, "spawn_side": "degrees", "degrees": self._deg(deg)}
        e.update(extra)
        self._ev(e, self.t + dt)
        return self

    def msg(self, text: str, hold: float = 1.4):
        self._ev({"type": "fx_async_message", "text": text, "type_speed_cps": 24, "hold_sec": hold})
        return self

    def gate(self):
        """Hold the timeline until the arena is empty."""
        self._ev({"type": "wait_until_clear"})
        self.t += 0.5
        return self

    def breather(self, sec: float = 3.0):
        """A deliberate quiet the flow pass keeps: use it once, right before
        a stretch of constant pressure, so the player can reset and brace."""
        self._breathers.append((self.t, self.t + sec))
        self.t += sec
        return self

    def boss(self, boss_id: str, deg: float = 0, mini: bool = False):
        self._ev({"type": "spawn_miniboss" if mini else "spawn_boss", "boss_id": boss_id, "degrees": int(deg) % 360})
        self.t += 0.5
        return self

    # -- patterns (pattern_primitives vocabulary) ----------------------------
    def single_lane_block(self, deg: float, n: int, gap: float, kind: str = "asteroid"):
        """Rocks down one lane: turn your back to it and hold."""
        for i in range(n):
            self.spawn(kind, deg, i * gap)
        self.t += n * gap
        return self

    def drone_cleanup(self, degs: list, gap: float, kind: str = "drone_basic"):
        """Drones one at a time from the given angles: face and shoot."""
        for i, d in enumerate(degs):
            self.spawn(kind, d, i * gap)
        self.t += len(degs) * gap
        return self

    def block_then_shoot(self, degs: list, gap: float, lag: float = 0.6, drone: str = "drone_basic", rock: str = "asteroid"):
        """A rock from each angle with a drone from the opposite side just after:
        block the rock, then turn and shoot the drone."""
        for i, d in enumerate(degs):
            self.spawn(rock, d, i * gap)
            self.spawn(drone, d + 180, i * gap + lag)
        self.t += len(degs) * gap
        return self

    def alternating_lanes(self, degs: list, n: int, gap: float, kinds: list):
        """Threats alternate between lanes, cycling the kinds."""
        for i in range(n):
            self.spawn(kinds[i % len(kinds)], degs[i % len(degs)], i * gap)
        self.t += n * gap
        return self

    def slow_encircle(self, start: float, step: float, n: int, gap: float, kinds: list):
        """One threat at a time, each a step further round the circle."""
        for i in range(n):
            self.spawn(kinds[i % len(kinds)], start + i * step, i * gap)
        self.t += n * gap
        return self

    def staggered_lane_freeze(self, degs: list, gap: float, hold: float, dist: float = 150, kind: str = "asteroid"):
        """Each threat stops at dist for `hold` seconds, then comes on: wait
        for the thaw, then block."""
        for i, d in enumerate(degs):
            self.spawn(kind, d, i * gap, hold_dist=dist, hold_sec=hold)
        self.t += len(degs) * gap
        return self

    def accumulation_wall(self, centre: float, width: float, n: int, release_after: float, rock: str = "asteroid",
                          drones: int = 0, drone: str = "drone_basic", dist: float = 150, gap: float = 0.35):
        """n rocks fan across an arc and freeze at dist, then all thaw at
        once `release_after` seconds after the first appears. `drones` frozen
        drones sit on the far side: shoot them in the quiet window, then turn
        your back on the wall before it thaws."""
        release = round(self.t + release_after, 2)
        for i in range(n):
            frac = 0.5 if n == 1 else i / (n - 1)
            self.spawn(rock, centre - width / 2 + width * frac, i * gap, hold_dist=dist, release_at=release)
        for i in range(drones):
            frac = 0.5 if drones == 1 else i / (drones - 1)
            self.spawn(drone, centre + 180 - 40 + 80 * frac, n * gap + i * gap, hold_dist=dist + 20, release_at=release + 1.2)
        self.t += release_after + 1.0
        return self

    def lane(self, deg: float, dt: float = 0.0, dur: float = 0.6):
        """A lane ignites (telegraph streak) without spawning anything."""
        self._ev({"type": "fx_lane", "degrees": self._deg(deg), "duration_sec": dur}, self.t + dt)
        return self

    def chain_ignition(self, start: float, step: float, n: int, gap: float, kinds: list, warn: float = 0.6):
        """Lanes ignite one after another round the planet; each fires a
        fast threat `warn` seconds after its streak. Rotate with it."""
        for i in range(n):
            d = start + i * step
            self.lane(d, i * gap, warn)
            self.spawn(kinds[i % len(kinds)], d, i * gap + warn)
        self.t += n * gap + warn
        return self

    def double_lane_rush(self, deg: float, n: int, gap: float, rock: str = "asteroid", drone: str = "drone_fast"):
        """Rocks down one lane while fast drones come down the opposite one:
        your back takes the rocks while your front shoots the drones."""
        for i in range(n):
            self.spawn(rock, deg, i * gap)
            self.spawn(drone, deg + 180, i * gap + gap * 0.5)
        self.t += n * gap
        return self

    def rapid_burst(self, deg: float, n: int, gap: float, spread: float = 30, kind: str = "asteroid"):
        """A quick salvo from one side, fanned a little: one block holds it."""
        for i in range(n):
            self.spawn(kind, deg + (i % 3 - 1) * spread / 2, i * gap)
        self.t += n * gap
        return self

    def alternating_sides(self, degs: list, n: int, gap: float, kind: str = "drone_fast"):
        """Fast threats flipping between sides: turn, shoot, turn back."""
        for i in range(n):
            self.spawn(kind, degs[i % len(degs)], i * gap)
        self.t += n * gap
        return self

    def flash(self, dt: float = 0.0, alpha: float = 0.35, dur: float = 0.15, color: str = "white"):
        self._ev({"type": "fx_flash", "color": color, "duration_sec": dur, "alpha": alpha}, self.t + dt)
        return self

    def storm_front(self, centre: float, beats: int, beat: float, step: float, per_beat: int, spread: float = 40,
                    drones: list = None, seed: int = 1):
        """A storm of rocks from one quadrant, scattered and jittered so it
        looks random; the quadrant steps round by `step` every `beat`
        seconds (lightning on each step). A drone comes from the opposite
        side each beat. Read the beat and you can turn before the front does."""
        rng = random.Random(seed)
        drones = drones or ["drone_basic"]
        for b in range(beats):
            c = centre + b * step
            self.flash(b * beat)
            for k in range(per_beat):
                self.spawn("asteroid", c + rng.uniform(-spread, spread), b * beat + 0.6 + rng.uniform(0, beat - 1.0))
            self.spawn(drones[b % len(drones)], c + 180 + rng.uniform(-20, 20), b * beat + 0.4)
        self.t += beats * beat
        return self

    def false_scramble(self, n: int, window: float, kinds: list, seed: int = 2):
        """A burst from all over that looks like chaos, then a clean gap."""
        rng = random.Random(seed)
        for i in range(n):
            self.spawn(kinds[i % len(kinds)], rng.choice([0, 45, 90, 135, 180, 225, 270, 315]) + rng.uniform(-10, 10),
                       rng.uniform(0, window))
        self.t += window + 3.0
        return self

    def mirrored_arcs(self, deg: float, n: int, gap: float):
        """Spiral drones in mirrored pairs from opposite sides."""
        for i in range(n):
            d = deg + i * 30
            self.spawn("spiral_drone_clock", d, i * gap)
            self.spawn("spiral_drone_counter", d + 180, i * gap)
        self.t += n * gap
        return self

    def chargers(self, degs: list, gap: float):
        """color_tell_lunge: chargers flash before they lunge. Read the flash."""
        for i, d in enumerate(degs):
            self.spawn("charger_drone", d, i * gap)
        self.t += len(degs) * gap
        return self

    def retaliators(self, degs: list, gap: float, kind: str = "drone_basic"):
        """retaliate_on_shot: hit one without killing it and it fires back.
        Kill it in one burst, or be ready to turn and block."""
        for i, d in enumerate(degs):
            self.spawn(kind, d, i * gap, retaliate=True)
        self.t += len(degs) * gap
        return self

    def watchers(self, degs: list, wake: str, dist: float = 170, hold: float = 8.0, kind: str = "drone_basic",
                 lunge: float = 2.2, gap: float = 0.4):
        """Drones that hover and watch. wake 'block' (calm_until_blocked):
        they lunge the moment you block anything. wake 'turn'
        (bait_on_rotation): they lunge when you turn. Shoot them while
        they wait, or keep still."""
        for i, d in enumerate(degs):
            self.spawn(kind, d, i * gap, hold_dist=dist, hold_sec=hold, hold_style="watch", wake_on=wake, lunge_mult=lunge)
        self.t += len(degs) * gap
        return self

    def turn_sentries(self, degs: list, hold: float = 10.0, dist: float = 160, kind: str = "drone_basic", gap: float = 0.5):
        """punish_on_rotation: drones that hold and fire every time you turn.
        Shoot them without turning (they're in front), or turn as little as
        you can."""
        for i, d in enumerate(degs):
            self.spawn(kind, d, i * gap, hold_dist=dist, hold_sec=hold, hold_style="watch", fire_on_turn=True)
        self.t += len(degs) * gap
        return self

    def void(self, sec: float):
        """empty_gap: nothing at all. The void is part of the level."""
        self.t += sec
        return self

    def echo(self, kind: str, delay: float = 0.8, offset: float = 0.0, dt: float = 0.0):
        """delayed_rotation_echo: arrives from where you faced `delay` seconds
        ago (offset 180: from behind that)."""
        self._ev({"type": "spawn_enemy", "enemy_type": kind, "spawn_side": "echo", "delay": delay, "offset": offset}, self.t + dt)
        return self

    def echo_wave(self, n: int, gap: float, kinds: list, delay: float = 0.8):
        """Drones in front of where you were, rocks behind where you were:
        keep a rhythm and they line up; change it and they don't."""
        for i in range(n):
            k = kinds[i % len(kinds)]
            self.echo(k, delay, 180 if k.startswith("asteroid") else 0, i * gap)
        self.t += n * gap
        return self

    def symmetric_pairs(self, degs: list, gap: float, lag: float = 0.5):
        """close_range_mirror_spawn: a rock and a drone from mirrored sides."""
        for i, d in enumerate(degs):
            self.spawn("asteroid", d, i * gap)
            self.spawn("drone_basic", d + 180, i * gap + lag)
        self.t += len(degs) * gap
        return self

    def symmetry_break(self, a: float, b: float, n: int, gap: float, kind: str = "asteroid", break_to: float = None):
        """symmetry_break_test: a steady a-b-a-b rhythm whose last beat comes
        from somewhere else. Don't play the rhythm; read the threat."""
        for i in range(n):
            d = a if i % 2 == 0 else b
            if i == n - 1:
                d = break_to if break_to is not None else d + 90
            self.spawn(kind, d, i * gap)
        self.t += n * gap
        return self

    def pressure_wave(self, start: float, step: float, n: int, gap: float, kind: str = "drone_fast"):
        """zoom_shift_pressure_wave: fast drones round all the lanes in turn."""
        for i in range(n):
            self.spawn(kind, start + i * step, i * gap)
        self.t += n * gap
        return self

    def _flow(self):
        """Close every quiet between arrivals that is longer than max_gap
        (plus any breather inside it); returns old time -> new time."""
        arrivals = sorted({e["time"] for e in self.events if e["type"] in ("spawn_enemy", "spawn_boss", "spawn_miniboss")})
        cuts = []  # (time from which the cut applies, seconds removed)
        for a, b in zip(arrivals, arrivals[1:]):
            kept = sum(max(0.0, min(b, hi) - max(a, lo)) for lo, hi in self._breathers)
            extra = (b - a) - self.max_gap - kept
            if extra > 0.0:
                cuts.append((b, extra))

        def remap(t: float) -> float:
            return round(t - sum(sec for at, sec in cuts if t >= at - 1e-6), 2)
        return remap

    # -- shared vocabulary -----------------------------------------------------
    def pincer(self, degs: list, gap: float, split: float = 180, kinds: tuple = ("drone_basic", "asteroid"), lag: float = 0.0):
        """Two at once from opposite (or split-apart) sides: shoot the one in
        front while your back takes the other."""
        for i, d in enumerate(degs):
            self.spawn(kinds[0], d, i * gap)
            self.spawn(kinds[1], d + split, i * gap + lag)
        self.t += len(degs) * gap
        return self

    def fan_sweep(self, centre: float, width: float, n: int, gap: float, kind: str = "asteroid"):
        """Rocks walk across an arc one after another: sweep the shield with
        them."""
        for i in range(n):
            frac = 0.5 if n == 1 else i / (n - 1)
            self.spawn(kind, centre - width / 2 + width * frac, i * gap)
        self.t += n * gap
        return self

    def cluster(self, deg: float, n: int, spread: float = 24, kind: str = "asteroid", after: float = 1.6):
        """A tight knot arriving together: one well-placed block."""
        for i in range(n):
            frac = 0.5 if n == 1 else i / (n - 1)
            self.spawn(kind, deg - spread / 2 + spread * frac, i * 0.12)
        self.t += after
        return self

    def feint(self, degs: list, gap: float, kind: str = "drone_fast", warn: float = 0.8, turn: float = 180):
        """A lane lights up, but the threat comes from `turn` degrees round
        from it. Read the arrival, not the warning."""
        for i, d in enumerate(degs):
            self.lane(d, i * gap, warn)
            self.spawn(kind, d + turn, i * gap + warn * 0.5)
        self.t += len(degs) * gap
        return self

    def stutter(self, degs: list, gaps: list, kinds: list):
        """An uneven rhythm: the beats come at the given gaps, so you can't
        just tap along."""
        at = 0.0
        for i, d in enumerate(degs):
            self.spawn(kinds[i % len(kinds)], d, at)
            at += gaps[i % len(gaps)]
        self.t += at
        return self

    def orbiters(self, degs: list, gap: float, kind: str = "circle_shooter_drone"):
        """Drones that hold off and circle while they shoot: blocks while you
        line up the kill."""
        for i, d in enumerate(degs):
            self.spawn(kind, d, i * gap)
        self.t += len(degs) * gap
        return self

    # -- cross traffic: threats that pass the planet and never close on it ----
    def _pass(self, kind: str, deg: float, dist: float, sense: int, dt: float = 0.0, **extra):
        """One threat on a straight line past the planet: deg is the side it
        passes on, dist its nearest approach (the arena's edge is 240), sense
        1 flies clockwise. A mirrored pattern flies the other way."""
        e = {"type": "spawn_enemy", "enemy_type": kind, "spawn_side": "pass", "degrees": self._deg(deg),
             "pass_dist": dist, "sense": int(sense * self._flip)}
        e.update(extra)
        self._ev(e, self.t + dt)

    def belt(self, deg: float, n: int, sense: int = 1, dist: float = 105, clump: int = 2, hole: float = 62,
             speed: float = 62, dt: float = 0.0, advance: float = None):
        """An asteroid belt drifts across one side of the sky. Its rocks stop
        every shot, yours and theirs; shoot through the holes. n rocks in
        clumps of `clump`, `hole` px of open sky between clumps. The head
        reaches the middle about BELT_LEAD seconds after it enters."""
        # its own dice, so the rest of the level doesn't change with it
        rng = random.Random("belt:%s:%d:%d" % (self.planet, self.index, self._n))
        order = rng.sample(CLUMPS, len(CLUMPS))
        sizes = [order[i // 2 % len(order)][i % 2] for i in range(n)]
        at = 0.0
        for i, size in enumerate(sizes):
            # small rocks stray off the line, big ones hold it
            off = rng.uniform(-1, 1) * (52 - size) * 0.6
            self._pass("asteroid_drift", deg, round(dist + off), sense, dt + at / speed, move_speed=speed, size=size)
            near = (size + sizes[(i + 1) % n]) / 2
            at += near + (rng.uniform(10, 15) if (i + 1) % clump else 12 + hole)
        self.t += at / speed if advance is None else advance
        return self

    def belt_cover(self, deg: float, n: int, degs: list, gap: float, kinds: list, sense: int = 1, hole: float = 62,
                   speed: float = 62, early: float = 0.0):
        """A belt with threats coming in behind it: they are covered until a
        hole passes or they come out in front. degs are offsets from the
        belt's side. early: seconds the belt starts before this pattern's
        clock, under the end of the one before."""
        self.belt(deg, n, sense, hole=hole, speed=speed, dt=-early, advance=BELT_LEAD - early)
        for i, d in enumerate(degs):
            self.spawn(kinds[i % len(kinds)], deg + d, i * gap)
        self.t += len(degs) * gap
        return self

    def strafers(self, degs: list, gap: float, passes: int = 1, dist: float = 178, sense: int = 1):
        """Gunships cross at range, firing at the planet, and leave. They
        never come to you: lead them, or turn your back when they charge.
        Every other one flies the other way."""
        for i, d in enumerate(degs):
            self._pass("strafer_drone", d, dist, sense if i % 2 == 0 else -sense, i * gap, passes=passes)
        self.t += len(degs) * gap
        return self

    def convoy(self, deg: float, rocks: int, ships: int, gap: float, sense: int = 1, passes: int = 1, hole: float = 62,
               early: float = 0.0):
        """Gunships strafe from behind a belt drifting the other way: the
        same rocks that hide them stop their shots. Fire when a hole lines
        up. The ships enter once the belt stretches right across; early
        starts it that much sooner, under the end of the pattern before."""
        self.belt(deg, rocks, -sense, hole=hole, dt=-early, advance=BELT_ACROSS - early)
        for i in range(ships):
            self._pass("strafer_drone", deg, 178, sense, i * gap, passes=passes)
        self.t += ships * gap
        return self

    def crossfire(self, deg: float, n: int, gap: float, passes: int = 2, kind: str = "asteroid"):
        """A gunship patrols one side while rocks come in from the other:
        your back takes the rocks while your cannon tracks the ship."""
        self._pass("strafer_drone", deg, 178, 1, 0.0, passes=passes)
        for i in range(n):
            self.spawn(kind, deg + 180 + (i % 3 - 1) * 20, 1.6 + i * gap)
        self.t += 1.6 + n * gap
        return self

    def _escorts(self):
        """Ramped levels: some arrivals bring a basic drone from the far
        side, so there's always something to turn for. Frozen, watching and echo
        threats keep their staging and get none."""
        if self.escort <= 0.0:
            return
        kind = "drone_basic"
        rng = random.Random("escort:%s:%d" % (self.planet, self.index))
        for e in list(self.events):
            if e["type"] != "spawn_enemy" or e.get("spawn_side") != "degrees":
                continue
            if any(k in e for k in ("hold_dist", "release_at", "wake_on", "fire_on_turn")):
                continue
            if rng.random() < self.escort:
                self._ev({"type": "spawn_enemy", "enemy_type": kind, "spawn_side": "degrees",
                          "degrees": int(e["degrees"] + 180 + rng.uniform(-40, 40)) % 360}, e["time"] + rng.uniform(0.3, 0.9))

    def _speed_up(self):
        if self.speed == 1.0:
            return
        for e in self.events:
            if e["type"] == "spawn_enemy" and "move_speed" not in e and e["enemy_type"] in ENEMIES:
                base = float(ENEMIES[e["enemy_type"]]["move_speed"])
                # the already-fast (rocks, fast drones, chargers) get half the ramp
                k = self.speed if base < 250.0 else 1.0 + (self.speed - 1.0) * 0.5
                e["move_speed"] = round(base * k, 1)

    def build(self) -> dict:
        self._escorts()
        self._speed_up()
        remap = self._flow()
        for e in self.events:
            e["time"] = remap(e["time"])
            if "release_at" in e:
                e["release_at"] = remap(e["release_at"])
        for ph in self.phases:
            ph["start_sec"] = remap(ph["start_sec"])
        return {"events": sorted(self.events, key=lambda e: e["time"]), "phases": self.phases,
                "timeline_sec": round(max([e["time"] for e in self.events] or [0]), 1)}


PATTERNS = ["single_lane_block", "drone_cleanup", "block_then_shoot", "alternating_lanes", "slow_encircle",
            "staggered_lane_freeze", "accumulation_wall", "chain_ignition", "double_lane_rush", "rapid_burst",
            "alternating_sides", "storm_front", "false_scramble", "mirrored_arcs", "chargers", "retaliators", "watchers",
            "turn_sentries", "symmetric_pairs", "symmetry_break", "pressure_wave", "pincer", "fan_sweep", "cluster",
            "feint", "stutter", "orbiters", "belt", "belt_cover", "strafers", "convoy", "crossfire"]


def _varied(fn):
    def call(self, *a, **k):
        self._depth += 1
        if self._depth == 1:  # nested calls keep the outer call's turn
            self._rot = self.rng.choice(range(0, 360, 15))
            self._flip = -1.0 if self.rng.random() < 0.5 else 1.0
        try:
            return fn(self, *a, **k)
        finally:
            self._depth -= 1
            if self._depth == 0:
                self._rot, self._flip = 0.0, 1.0
    call.__doc__ = fn.__doc__
    return call


for _name in PATTERNS:
    setattr(Level, _name, _varied(getattr(Level, _name)))


# ============================================================ Terra Virex ===
# Earth-descendant baseline defense. Core skill: block_then_shoot.
# Pool: asteroid, drone_basic, charger_drone, drone_sine.
# Rhythm: L1 teach_cleanly, L2 steady_layering, L3 compressed_but_readable.
# Cross traffic (belts and strafing Corsairs that pass and never close in):
# L1 shows each on its own, L2 pairs them with the core skill, L3 layers them.
# Signature: block_then_shoot. Mini-boss: Relay Sentinel (opens after you
# block its shot). Boss: The Aegis Relay.

def terra_virex():
    out = []
    # ---- L1: First Watch (~90 s), teach cleanly ----
    L = Level("terra_virex", 1)
    L.phase("intro_teach", "Pattern initialization in progress.").wait(2.0)
    L.single_lane_block(0, 4, 2.4)
    L.drone_cleanup([180, 270, 0, 90], 2.8)
    L.fan_sweep(90, 90, 4, 2.2)
    L.phase("development", "Threat complexity rising.")
    L.block_then_shoot([0, 90, 180, 270, 45], 3.4, lag=0.8)
    L.stutter([30, 210, 120, 300], [2.0, 3.2, 2.0, 3.2], ["drone_basic", "drone_sine"])
    L.phase("cross_traffic", "Debris field. Shoot through the gaps.")
    L.belt_cover(0, 6, [0, 12, -10], 2.6, ["drone_basic"], hole=84)
    L.phase("signature", "Opposing vectors detected.")
    L.block_then_shoot([135, 315, 45, 225, 0, 180], 3.0, lag=0.7)
    L.spawn("charger_drone", 270).wait(3.0)
    L.msg("Gunship at range. It won't close in.")
    L.strafers([90], 5.0, passes=2)
    L.spawn("charger_drone", 90).wait(3.0)
    L.strafers([0], 4.0)
    L.phase("final_clear", "Final contact sweep.")
    L.slow_encircle(0, 60, 4, 1.8, ["drone_basic", "drone_sine"])
    out.append(L)

    # ---- L2: Crossfire Watch (~120 s), steady layering, mini-boss ----
    L = Level("terra_virex", 2)
    L.phase("intro_teach", "Pattern initialization in progress.").wait(2.0)
    L.alternating_lanes([0, 180], 6, 1.8, ["asteroid"])
    L.stutter([90, 270, 0, 180, 45], [1.6, 2.6, 1.6, 2.6], ["drone_basic", "drone_basic", "drone_sine"])
    L.phase("development", "Threat complexity rising.")
    L.block_then_shoot([0, 90, 180, 270], 3.2, lag=0.7)
    L.belt_cover(225, 7, [0, 14, -14, 0], 1.9, ["drone_basic", "drone_sine"], early=2.0)
    L.crossfire(45, 4, 1.5)
    L.orbiters([300], 1.0, "circle_shooter_drone").wait(3.0)
    L.phase("compression", "Pressure increasing.")
    L.alternating_lanes([0, 90, 180, 270], 10, 1.4, ["asteroid", "asteroid", "drone_basic"])
    L.convoy(90, 8, 2, 3.0, early=5.0)
    L.spawn("charger_drone", 225).wait(2.0)
    L.breather(3.0)  # brace: the signature is constant pressure
    L.phase("signature", "Opposing vectors detected.")
    L.block_then_shoot([0, 180, 90, 270, 45, 225], 2.6, lag=0.6, drone="drone_sine")
    L.gate()
    L.phase("mini_boss", "Relay signal hardening. Block to expose its core.")
    L.boss("relay_sentinel", 0, mini=True)
    L.gate()
    out.append(L)

    # ---- L3: Aegis Drill (~150 s), compressed but readable, boss ----
    L = Level("terra_virex", 3)
    L.phase("intro_teach", "Pattern initialization in progress.").wait(2.0)
    L.single_lane_block(180, 3, 1.6)
    L.block_then_shoot([0, 90, 180, 270], 2.8, lag=0.6)
    L.phase("development", "Threat complexity rising.")
    L.alternating_lanes([45, 225, 135, 315], 6, 1.4, ["asteroid", "drone_basic"])
    L.stutter([0, 180, 90], [1.2, 2.2], ["charger_drone", "drone_sine"])
    L.belt_cover(0, 8, [0, 15, -15, 0], 1.6, ["charger_drone", "drone_basic"], early=2.4)
    L.phase("compression", "Pressure increasing.")
    L.pincer([0, 90, 180, 270], 1.8, split=150, kinds=("drone_basic", "asteroid"))
    L.crossfire(135, 4, 1.2)
    L.convoy(315, 8, 2, 2.2, early=5.0)
    L.alternating_lanes([0, 90, 180, 270], 4, 1.2, ["asteroid", "drone_sine", "asteroid", "charger_drone"])
    L.breather(3.0)  # brace: the signature is constant pressure
    L.phase("signature", "Opposing vectors detected.")
    L.block_then_shoot([0, 180, 45, 225, 90, 270], 2.3, lag=0.5)
    L.gate()
    L.phase("boss", "")
    L.boss("aegis_relay", 0)
    L.gate()
    out.append(L)
    return out


# ============================================================= Glacien IX ===
# Frozen silence and delayed danger. Core skill: calm_under_accumulation.
# Pool: asteroid, drone_basic, drone_tank, drone_sine.
# Rhythm: L1 slow_and_readable, L2 crowding_build, L3 oppressive_accumulation.
# Signature: accumulation_wall / delayed_release_window (threats freeze round
# the planet and thaw together). Mini-boss: Frost Sentinel. Boss: Boreal
# Colossus (long dormant spells, sudden bursts).

def glacien_ix():
    out = []
    # ---- L1: Thin Ice (~90 s), slow and readable ----
    L = Level("glacien_ix", 1)
    L.phase("intro_teach", "Cold front holding. Hold your nerve.").wait(2.0)
    L.slow_encircle(0, 45, 6, 2.6, ["drone_basic", "drone_sine"])
    L.fan_sweep(180, 80, 3, 2.4, "asteroid_slow")
    L.phase("development", "Signals stalling in orbit.")
    L.staggered_lane_freeze([0, 90, 180, 270], 3.4, 1.6)
    L.stutter([45, 225, 135], [2.2, 3.4], ["drone_sine", "drone_basic"])
    L.staggered_lane_freeze([60, 240, 150, 330], 3.0, 2.0)
    L.phase("signature", "Ice wall forming. Thin it before the thaw.")
    L.accumulation_wall(180, 35, 2, 5.0, drones=2)
    L.spawn("drone_tank", 270).wait(3.0)
    L.accumulation_wall(90, 47, 3, 5.0, drones=2)
    L.pincer([0, 120], 3.2, kinds=("drone_basic", "asteroid_slow"))
    L.cluster(0, 2, 18, kind="asteroid_slow", after=2.4)
    L.drone_cleanup([135, 315, 45], 2.6)
    L.alternating_lanes([90, 270], 4, 2.2, ["asteroid_slow", "drone_basic"])
    L.phase("final_clear", "Final contact sweep.")
    L.spawn("drone_tank", 0).wait(3.5)
    L.slow_encircle(90, 90, 4, 1.8, ["drone_sine"])
    out.append(L)

    # ---- L2: Crowding (~120 s), crowding build, mini-boss ----
    L = Level("glacien_ix", 2)
    L.phase("intro_teach", "Cold front holding. Hold your nerve.").wait(2.0)
    L.slow_encircle(0, 60, 6, 2.2, ["drone_basic", "drone_sine", "drone_basic"])
    L.staggered_lane_freeze([90, 270, 0, 180], 2.6, 2.2)
    L.phase("development", "Signals stalling in orbit.")
    L.accumulation_wall(0, 53, 3, 5.0, drones=2)
    L.cluster(180, 3, 22, kind="asteroid_slow", after=2.0)
    L.spawn("drone_tank", 90).wait(2.5)
    L.fan_sweep(270, 120, 5, 1.5, "asteroid_slow")
    L.phase("compression", "Pressure accumulating.")
    L.staggered_lane_freeze([0, 120, 240, 60, 180, 300], 1.9, 2.4)
    L.orbiters([45], 1.0).wait(2.0)
    L.stutter([135, 315, 225, 45], [1.4, 2.4], ["drone_tank", "drone_sine"])
    L.breather(3.0)  # brace: the signature is constant pressure
    L.phase("signature", "Ice wall forming. Thin it before the thaw.")
    L.accumulation_wall(135, 68, 4, 4.6, drones=3).wait(0.5)
    L.pincer([0, 180], 1.8, split=90, kinds=("drone_basic", "asteroid"))
    L.accumulation_wall(315, 68, 4, 4.6, drones=3)
    L.gate()
    L.phase("mini_boss", "Frost sentinel inbound. Shoot it while it rebuilds.")
    L.boss("frost_sentinel", 0, mini=True)
    L.gate()
    out.append(L)

    # ---- L3: Deep Freeze (~150 s), oppressive accumulation, boss ----
    L = Level("glacien_ix", 3)
    L.phase("intro_teach", "Cold front holding. Hold your nerve.").wait(2.0)
    L.staggered_lane_freeze([0, 180, 90, 270], 2.2, 2.0)
    L.phase("development", "Signals stalling in orbit.")
    L.accumulation_wall(90, 68, 4, 4.6, drones=2)
    L.slow_encircle(0, 45, 6, 1.5, ["drone_sine", "drone_basic"])
    L.fan_sweep(225, 140, 6, 1.1, "asteroid_slow")
    L.orbiters([0, 180], 1.5).wait(2.0)
    L.phase("compression", "Pressure accumulating.")
    L.pincer([45, 225, 135], 1.6, split=180, kinds=("drone_tank", "asteroid"))
    L.staggered_lane_freeze([0, 90, 180, 270, 45, 135, 225, 315], 1.4, 2.6)
    L.cluster(300, 3, 22, after=1.2).cluster(120, 3, 22, after=1.6)
    L.breather(3.0)  # brace: the signature is constant pressure
    L.phase("signature", "The ice is listening.")
    L.accumulation_wall(0, 60, 4, 4.4, drones=3).wait(0.5)
    L.stutter([90, 270, 0], [1.0, 1.8], ["drone_tank", "drone_sine"])
    L.accumulation_wall(180, 60, 4, 4.4, drones=3)
    L.gate()
    L.phase("boss", "")
    L.boss("boreal_colossus", 0)
    L.gate()
    out.append(L)
    return out


# =========================================================== Ignara Prime ===
# Heat, aggression, overload. Core skill: rapid_defensive_rotation.
# Pool: asteroid, drone_fast, drone_basic.
# Rhythm: L1 burst_with_breathers, L2 reduced_recovery, L3 relentless_pressure.
# Signature: chain_lane_ignition (lanes light up in sequence round the planet).
# Mini-boss: Flare Carrier (dashes between lanes). Boss: Solar Crucible.

def ignara_prime():
    out = []
    # ---- L1: Kindling (~90 s), bursts with breathers ----
    L = Level("ignara_prime", 1)
    L.phase("intro_teach", "Thermal spikes detected. Turn fast.").wait(2.0)
    L.rapid_burst(0, 4, 0.7)
    L.alternating_sides([90, 270], 6, 1.6)
    L.cluster(180, 3, 30)
    L.phase("development", "Heat rising.")
    L.double_lane_rush(270, 5, 1.6)
    L.stutter([45, 225, 135, 315, 0], [1.2, 2.4], ["drone_fast", "drone_basic"])
    L.fan_sweep(90, 120, 5, 1.0)
    L.phase("signature", "Lanes igniting. Follow the fire.")
    L.chain_ignition(0, 90, 8, 1.6, ["drone_fast", "asteroid"])
    L.pincer([0, 90], 2.6, kinds=("drone_fast", "asteroid"))
    L.chain_ignition(180, -45, 8, 1.4, ["drone_fast", "asteroid"])
    L.drone_cleanup([45, 225, 135], 1.8)
    L.phase("final_clear", "Final contact sweep.")
    L.alternating_sides([0, 180, 90, 270], 8, 1.1)
    L.rapid_burst(90, 4, 0.7)
    out.append(L)

    # ---- L2: Flashpoint (~120 s), reduced recovery, mini-boss ----
    L = Level("ignara_prime", 2)
    L.phase("intro_teach", "Thermal spikes detected. Turn fast.").wait(2.0)
    L.rapid_burst(90, 5, 0.6)
    L.alternating_sides([0, 180], 8, 1.2)
    L.phase("development", "Heat rising.")
    L.double_lane_rush(45, 6, 1.4)
    L.feint([0, 90, 180, 270], 1.8, "drone_fast", turn=180)
    L.chain_ignition(90, 90, 8, 1.3, ["drone_fast", "asteroid", "drone_fast"])
    L.cluster(270, 4, 34, after=1.6)
    L.stutter([45, 225, 135, 315, 90, 270], [0.9, 1.8], ["drone_basic", "drone_fast"])
    L.phase("compression", "Thermal overload building.")
    L.fan_sweep(0, 180, 7, 0.75)
    L.pincer([0, 60, 120, 180], 1.5, split=180, kinds=("drone_fast", "asteroid"))
    L.double_lane_rush(180, 6, 1.2)
    L.breather(3.0)  # brace: the signature is constant pressure
    L.phase("signature", "Lanes igniting. Follow the fire.")
    L.chain_ignition(0, 45, 12, 1.1, ["drone_fast", "asteroid"])
    L.gate()
    L.phase("mini_boss", "Flare carrier on approach. Track it.")
    L.boss("flare_carrier", 90, mini=True)
    L.gate()
    out.append(L)

    # ---- L3: Crucible (~150 s), relentless pressure, boss ----
    L = Level("ignara_prime", 3)
    L.phase("intro_teach", "Thermal spikes detected. Turn fast.").wait(2.0)
    L.alternating_sides([0, 180, 90, 270], 6, 1.0)
    L.phase("development", "Heat rising.")
    L.double_lane_rush(90, 6, 1.2)
    L.feint([45, 225, 135, 315], 1.5, "drone_fast", turn=90)
    L.chain_ignition(0, 90, 8, 1.1, ["drone_fast", "asteroid"])
    L.phase("compression", "Thermal overload building.")
    L.fan_sweep(270, 200, 8, 0.6)
    L.rapid_burst(0, 6, 0.5)
    L.stutter([0, 90, 180, 270, 45, 135, 225, 315], [0.7, 1.4], ["drone_fast", "drone_basic", "drone_fast"])
    L.breather(3.0)  # brace: the signature is constant pressure
    L.phase("signature", "Every lane is burning.")
    L.chain_ignition(0, 45, 10, 1.0, ["drone_fast", "asteroid"])
    L.pincer([90, 270, 0], 1.2, split=180, kinds=("drone_fast", "asteroid"))
    L.gate()
    L.phase("boss", "")
    L.boss("solar_crucible", 0)
    L.gate()
    out.append(L)
    return out


# ============================================================= Tempestris ===
# Storm chaos with hidden structure. Core skill: implicit_pattern_recognition.
# Pool: asteroid, drone_basic, drone_fast, drone_sine, charger_drone, spirals.
# Rhythm: L1 structured_noise, L2 obscured_cycle, L3 intuitive_safe_zone_reading.
# Signature: rotating_safe_quadrants (storm_front: the rock storm steps round
# on a beat, so the safe facing rotates with it). Mini-boss: Storm Eye.
# Boss: The Cyclarch.

def tempestris():
    out = []
    # ---- L1: Squall Line (~90 s), structured noise ----
    L = Level("tempestris", 1)
    L.phase("intro_teach", "Storm cells forming. Look for the pattern.").wait(2.0)
    L.storm_front(0, 4, 4.5, 0, 3, 35, ["drone_basic"], seed=11)
    L.false_scramble(6, 5.0, ["drone_basic", "drone_sine"], seed=12)
    L.phase("development", "The storm is turning.")
    L.storm_front(90, 4, 4.5, 90, 3, 35, ["drone_basic", "drone_sine"], seed=13)
    L.mirrored_arcs(0, 3, 3.0)
    L.fan_sweep(180, 160, 6, 1.2)
    L.phase("signature", "Find the calm. It moves.")
    L.cluster(45, 3, 30).cluster(225, 3, 30)
    L.storm_front(0, 5, 4.0, 90, 4, 40, ["drone_sine", "drone_basic"], seed=14)
    L.phase("final_clear", "Final contact sweep.")
    L.stutter([0, 180, 90, 270, 45], [1.0, 2.0], ["drone_basic", "spiral_drone_random"])
    out.append(L)

    # ---- L2: Eyewall (~120 s), obscured cycle, mini-boss ----
    L = Level("tempestris", 2)
    L.phase("intro_teach", "Storm cells forming. Look for the pattern.").wait(2.0)
    L.storm_front(180, 4, 4.0, -90, 3, 40, ["drone_basic", "drone_sine"], seed=21)
    L.feint([0, 120, 240], 2.0, "drone_fast", turn=90)
    L.phase("development", "The storm is turning.")
    L.mirrored_arcs(45, 4, 2.6)
    L.false_scramble(8, 5.0, ["drone_basic", "drone_sine", "drone_fast"], seed=22)
    L.pincer([90, 270], 2.0, split=120, kinds=("charger_drone", "asteroid"))
    L.phase("compression", "Pressure dropping. Brace.")
    L.storm_front(45, 4, 3.8, 90, 4, 40, ["drone_sine", "charger_drone"], seed=23)
    L.fan_sweep(0, 270, 9, 0.7)
    L.orbiters([180], 1.0).wait(2.0)
    L.breather(3.0)  # brace: the signature is constant pressure
    L.phase("signature", "Find the calm. It moves.")
    L.storm_front(270, 6, 3.5, 90, 4, 45, ["drone_basic", "drone_fast", "drone_sine"], seed=25)
    L.gate()
    L.phase("mini_boss", "Storm eye closing in. Keep turning.")
    L.boss("storm_eye", 0, mini=True)
    L.gate()
    out.append(L)

    # ---- L3: Cyclone Season (~150 s), safe-zone reading, boss ----
    L = Level("tempestris", 3)
    L.phase("intro_teach", "Storm cells forming. Look for the pattern.").wait(2.0)
    L.storm_front(90, 4, 3.6, 90, 3, 40, ["drone_basic", "drone_sine"], seed=31)
    L.phase("development", "The storm is turning.")
    L.mirrored_arcs(0, 2, 2.2)
    L.false_scramble(10, 6.0, ["drone_fast", "drone_sine", "charger_drone"], seed=32)
    L.feint([45, 225, 135, 315], 1.4, "drone_fast", turn=180)
    L.phase("compression", "Pressure dropping. Brace.")
    L.storm_front(180, 4, 3.2, -90, 4, 45, ["drone_basic", "charger_drone", "drone_fast"], seed=34)
    L.cluster(0, 4, 36, after=1.0).cluster(180, 4, 36, after=1.4)
    L.breather(3.0)  # brace: the signature is constant pressure
    L.phase("signature", "Find the calm. It moves.")
    L.storm_front(45, 5, 3.0, 90, 5, 45, ["drone_fast", "drone_sine"], seed=35)
    L.gate()
    L.phase("boss", "")
    L.boss("cyclarch", 0)
    L.gate()
    out.append(L)
    return out


# =========================================================== Viscera Nova ===
# Living planet, behavioural combat. Core skill: read_enemy_intent.
# Rhythm: L1 clear_behavior_teaching, L2 reactive_mixups, L3 complex_behavioral_pressure.
# Signature: mixed_intent_formation (chargers that flash, retaliators that
# fire back, watchers that wake on a block or a turn, all at once).
# Mini-boss: Pulse Node (fires back if you hit it shut). Boss: The Gestalt
# Heart (its nodes must die before its core opens).

def viscera_nova():
    out = []
    # ---- L1: First Contact (~90 s), teach each behaviour cleanly ----
    L = Level("viscera_nova", 1)
    L.phase("intro_teach", "Biological signatures. They react. Watch them.").wait(2.0)
    L.chargers([0, 180, 90], 4.0)
    L.msg("Pink ones answer fire. Finish them in one burst.")
    L.retaliators([270, 90, 0], 4.0)
    L.slow_encircle(36, 72, 5, 2.0, ["drone_basic", "drone_sine"])
    L.phase("development", "They are learning you.")
    L.msg("Watchers wake when you block.")
    L.watchers([0, 60], "block").wait(4.0)
    L.spawn("asteroid", 180).wait(5.0)
    L.msg("These wake when you turn.")
    L.watchers([90], "turn").wait(3.0)
    L.spawn("drone_basic", 270).wait(4.0)
    L.pincer([45, 225], 3.0, kinds=("drone_tank", "asteroid"))
    L.phase("signature", "Mixed intent detected.")
    L.chargers([0], 1.0).retaliators([120], 1.0).wait(1.0)
    L.spawn("asteroid", 60).wait(3.0)
    L.stutter([270, 30, 150], [2.0, 3.0], ["charger_drone", "drone_basic"])
    L.retaliators([30, 150], 1.5, "drone_tank")
    L.drone_cleanup([300, 60, 180], 2.4)
    L.cluster(270, 2, 18, after=3.0)
    L.alternating_lanes([0, 180], 4, 2.2, ["drone_basic", "drone_sine"])
    L.phase("final_clear", "Final contact sweep.")
    L.fan_sweep(90, 100, 4, 2.0)
    L.chargers([0, 120, 240], 2.6)
    out.append(L)

    # ---- L2: Reflex Arc (~120 s), reactive mix-ups, mini-boss ----
    L = Level("viscera_nova", 2)
    L.phase("intro_teach", "Biological signatures. They react. Watch them.").wait(2.0)
    L.chargers([0, 120, 240], 2.6)
    L.retaliators([90, 270, 180], 2.4)
    L.phase("development", "They are learning you.")
    L.watchers([30, 330], "block").wait(2.5)
    L.cluster(180, 3, 26, after=3.0)
    L.watchers([90, 270], "turn").wait(2.5)
    L.stutter([0, 180, 90], [1.6, 2.8], ["drone_basic", "drone_shifter"])
    L.phase("compression", "The surface is moving.")
    L.pincer([0, 90, 180, 270], 1.8, split=180, kinds=("drone_tank", "asteroid"))
    L.mirrored_arcs(45, 3, 2.4)
    L.orbiters([135], 1.0).wait(2.0)
    L.fan_sweep(270, 120, 5, 1.2)
    L.breather(3.0)  # brace: the signature is constant pressure
    L.phase("signature", "Mixed intent detected.")
    L.chargers([0, 180], 1.0).retaliators([90, 270], 1.0).wait(1.0)
    L.spawn("asteroid", 45).wait(2.5)
    L.retaliators([135, 225], 1.4, "drone_tank").wait(2.0)
    L.gate()
    L.phase("mini_boss", "A node is pulsing. Strike on the beat.")
    L.boss("pulse_node", 0, mini=True)
    L.gate()
    out.append(L)

    # ---- L3: The Heart (~150 s), complex behavioural pressure, boss ----
    L = Level("viscera_nova", 3)
    L.phase("intro_teach", "Biological signatures. They react. Watch them.").wait(2.0)
    L.chargers([0, 90, 180, 270], 2.2)
    L.phase("development", "They are learning you.")
    L.retaliators([45, 225, 135, 315], 1.8, "drone_tank")
    L.watchers([0, 120, 240], "block").wait(2.0)
    L.cluster(60, 3, 26, after=2.5)
    L.stutter([0, 180, 90, 270], [1.2, 2.2], ["drone_shifter", "charger_drone"])
    L.phase("compression", "The surface is moving.")
    L.mirrored_arcs(0, 2, 2.2)
    L.watchers([45, 225], "turn").wait(1.5)
    L.pincer([135, 315], 1.6, split=180, kinds=("drone_basic", "asteroid"))
    L.orbiters([90, 270], 1.6).wait(1.5)
    L.fan_sweep(0, 160, 6, 0.9)
    L.breather(3.0)  # brace: the signature is constant pressure
    L.phase("signature", "Mixed intent detected.")
    L.watchers([45, 135, 225, 315], "block", hold=10.0).wait(1.5)
    L.chargers([0, 180], 1.8).retaliators([90, 270], 1.4, "drone_tank").wait(1.0)
    L.spawn("asteroid", 0).wait(3.0)
    L.gate()
    L.phase("boss", "")
    L.boss("gestalt_heart", 0)
    L.gate()
    out.append(L)
    return out


# ============================================================ Umbra Vacua ===
# Void and restraint. Core skill: disciplined_inaction. Sparse mixed enemies.
# Patterns: empty_gap_feint, punish_on_rotation, sparse_lethal_lane,
# delayed_void_commitment. Long silences; few threats, each one lethal.
# Signature: punish_on_rotation (turn sentries). Mini-boss: Void Sentinel
# (lunges when you turn). Boss: The Observer (attacks only when you turn).

def umbra_vacua():
    out = []
    # ---- L1: Stillness (~90 s), few threats and long gaps ----
    L = Level("umbra_vacua", 1)
    L.phase("intro_teach", "Signal density near zero. Do not waste motion.").wait(3.0)
    L.spawn("drone_basic", 0).void(6.0)
    L.spawn("asteroid", 180).void(5.0)
    L.spawn("drone_sine", 90).void(6.0)
    L.phase("development", "Something is watching the turn of your shield.")
    L.msg("These fire when you turn. Hold still and shoot.")
    L.turn_sentries([0]).void(7.0)
    L.cluster(180, 2, 16, after=4.0)
    L.turn_sentries([0, 30]).wait(3.0)
    L.spawn("asteroid_slow", 180).void(6.0)
    L.phase("signature", "Stillness is the answer.")
    L.watchers([90], "turn", dist=150, hold=9.0).void(2.0)
    L.spawn("asteroid", 270).void(4.0)
    L.stutter([0, 180], [4.0, 2.5], ["drone_basic", "asteroid"])
    L.spawn("drone_basic", 90).spawn("drone_basic", 270, 3.0).void(6.0)
    L.watchers([0], "turn", dist=150, hold=8.0).void(1.0)
    L.spawn("drone_sine", 45).void(4.0)
    L.spawn("asteroid", 180).spawn("asteroid", 200, 2.0).void(6.0)
    L.spawn("drone_fast", 135).void(3.0)
    L.orbiters([200], 1.0).void(4.0)
    L.spawn("asteroid_slow", 300).void(4.0)
    L.spawn("drone_sine", 240).void(4.0)
    L.turn_sentries([120]).void(4.0)
    L.spawn("asteroid", 45).void(3.0)
    L.spawn("drone_basic", 200).void(3.0)
    L.spawn("asteroid_slow", 120).void(3.0)
    L.phase("final_clear", "The void closes.")
    L.spawn("drone_fast", 270).void(4.0)
    L.spawn("charger_drone", 90).void(4.0)
    L.spawn("drone_shifter", 0).void(3.0)
    out.append(L)

    # ---- L2: Commitment (~120 s), delayed commitments, mini-boss ----
    L = Level("umbra_vacua", 2)
    L.phase("intro_teach", "Signal density near zero. Do not waste motion.").wait(3.0)
    L.spawn("drone_basic", 45).spawn("drone_basic", 315, 2.5).void(6.0)
    L.turn_sentries([0, 330]).wait(3.0)
    L.spawn("asteroid", 180).void(5.0)
    L.phase("development", "Something is watching the turn of your shield.")
    L.staggered_lane_freeze([90, 270], 4.0, 4.0, kind="drone_fast").void(3.0)
    L.watchers([180], "turn", dist=150, hold=10.0).void(1.0)
    L.cluster(0, 2, 30, after=5.0)
    L.phase("compression", "The dark is crowding in.")
    L.turn_sentries([90, 120]).wait(2.0)
    L.spawn("charger_drone", 270).void(4.0)
    L.spawn("drone_shifter", 0).spawn("drone_shifter", 180, 1.0).void(5.0)
    L.orbiters([45], 1.0).void(4.0)
    L.spawn("asteroid_slow", 225).void(4.0)
    L.stutter([90, 270, 0], [3.0, 1.5], ["drone_fast", "asteroid"])
    L.watchers([45, 315], "turn", dist=150, hold=9.0).void(3.0)
    L.spawn("charger_drone", 90).void(5.0)
    L.breather(3.0)  # brace: the signature is constant pressure
    L.phase("signature", "Stillness is the answer.")
    L.turn_sentries([0, 30, 330]).wait(1.5)
    L.spawn("asteroid", 180).spawn("asteroid", 150, 2.0).spawn("asteroid", 210, 4.0).void(6.0)
    L.gate()
    L.phase("mini_boss", "A sentinel in the void. It moves when you move.")
    L.boss("void_sentinel", 0, mini=True)
    L.gate()
    out.append(L)

    # ---- L3: The Observer (~150 s), mirrored discipline, boss ----
    L = Level("umbra_vacua", 3)
    L.phase("intro_teach", "Signal density near zero. Do not waste motion.").wait(3.0)
    L.turn_sentries([0]).wait(2.0)
    L.spawn("asteroid", 180).spawn("asteroid", 160, 2.0).void(5.0)
    L.phase("development", "Something is watching the turn of your shield.")
    L.watchers([90, 270], "turn", dist=150, hold=9.0).void(1.0)
    L.spawn("drone_fast", 0).void(3.0)
    L.cluster(180, 3, 20, after=3.0)
    L.mirrored_arcs(0, 2, 3.0).void(3.0)
    L.phase("compression", "The dark is crowding in.")
    L.turn_sentries([45, 75]).wait(1.0)
    L.stutter([225, 255, 135], [1.6, 3.0], ["asteroid", "drone_fast"])
    L.staggered_lane_freeze([135, 315], 3.0, 3.5, kind="drone_fast").void(2.0)
    L.orbiters([0], 1.0).void(3.0)
    L.watchers([0, 180], "turn", dist=150, hold=8.0).void(1.0)
    L.spawn("drone_sine", 90).spawn("drone_sine", 270, 2.5).void(5.0)
    L.breather(3.0)  # brace: the signature is constant pressure
    L.phase("signature", "Stillness is the answer.")
    L.turn_sentries([0, 330, 30]).wait(1.0)
    L.spawn("asteroid", 180).spawn("asteroid", 200, 1.5).spawn("asteroid", 160, 3.0).void(5.0)
    L.gate()
    L.phase("boss", "")
    L.boss("observer", 0)
    L.gate()
    out.append(L)
    return out


# ======================================================== Mechanon Ascens ===
# Machine perfection (Ascended only). Core skill: break_learned_rhythm.
# Pool: drone_basic, drone_fast, drone_tank, drone_shifter, asteroid.
# Rhythm: L1 alien_but_teachable, L2 spatial_disruption, L3 compressed_mirror_pressure.
# Signature: symmetry that breaks (mirrored pairs, a-b rhythms with a wrong
# last beat, threats echoing where you faced). Mini-boss: Mirror Twins.
# Boss: Paragon Protektor (follows your facing on a delay).

def mechanon_ascens():
    out = []
    # ---- L1: Calibration (~90 s), alien but teachable ----
    L = Level("mechanon_ascens", 1)
    L.phase("intro_teach", "Machine symmetry detected. Do not mirror it.").wait(2.0)
    L.symmetric_pairs([0, 90, 180, 270], 3.4)
    L.symmetry_break(0, 180, 6, 1.6, break_to=90)
    L.phase("development", "They are learning your rhythm.")
    L.echo_wave(6, 2.2, ["drone_basic", "asteroid"])
    L.spawn("drone_shifter", 45).spawn("drone_shifter", 225, 1.5).wait(4.0)
    L.stutter([0, 90, 180, 270, 0], [1.4, 1.4, 2.6], ["drone_basic", "asteroid"])
    L.phase("signature", "Break the pattern before it breaks you.")
    L.symmetric_pairs([45, 225, 135, 315, 0], 2.8)
    L.fan_sweep(90, 180, 5, 1.4)
    L.echo_wave(6, 1.8, ["asteroid", "drone_basic"])
    L.phase("final_clear", "Final contact sweep.")
    L.pressure_wave(0, 45, 8, 1.2)
    out.append(L)

    # ---- L2: Disruption (~120 s), spatial disruption, mini-boss ----
    L = Level("mechanon_ascens", 2)
    L.phase("intro_teach", "Machine symmetry detected. Do not mirror it.").wait(2.0)
    L.symmetric_pairs([0, 180, 90, 270, 45, 225], 2.6)
    L.phase("development", "They are learning your rhythm.")
    L.pressure_wave(0, 90, 8, 1.1)
    L.symmetry_break(45, 225, 8, 1.3, break_to=135)
    L.echo_wave(8, 1.7, ["drone_basic", "asteroid", "drone_fast"])
    L.feint([0, 180, 90], 1.8, "drone_fast", turn=90)
    L.phase("compression", "Spatial lock failing.")
    L.spawn("drone_tank", 0).spawn("drone_tank", 180, 1.0).wait(2.5)
    L.pincer([90, 270, 0, 180], 1.5, split=90, kinds=("drone_fast", "asteroid"))
    L.orbiters([45, 225], 1.2).wait(2.0)
    L.breather(3.0)  # brace: the signature is constant pressure
    L.phase("signature", "Break the pattern before it breaks you.")
    L.echo_wave(10, 1.4, ["asteroid", "drone_basic", "drone_fast"])
    L.stutter([135, 315, 45, 225], [0.9, 1.7], ["drone_shifter", "asteroid"])
    L.gate()
    L.phase("mini_boss", "Twin units. They copy you, late.")
    L.boss("mirror_twin_a", 0, mini=True)
    L._ev({"type": "spawn_miniboss", "boss_id": "mirror_twin_b", "degrees": 180, "intro": False}, L.t + 1.0)
    L.t += 1.5
    L.gate()
    out.append(L)

    # ---- L3: Paragon (~150 s), compressed mirror pressure, boss ----
    L = Level("mechanon_ascens", 3)
    L.phase("intro_teach", "Machine symmetry detected. Do not mirror it.").wait(2.0)
    L.symmetric_pairs([0, 90, 180, 270], 2.2)
    L.phase("development", "They are learning your rhythm.")
    L.echo_wave(6, 1.5, ["drone_basic", "asteroid"])
    L.pressure_wave(0, -45, 8, 1.0)
    L.phase("compression", "Spatial lock failing.")
    L.pincer([0, 180, 90], 1.4, split=180, kinds=("drone_tank", "asteroid"))
    L.feint([45, 135, 225, 315], 1.3, "drone_fast", turn=180)
    L.fan_sweep(270, 220, 8, 0.65)
    L.spawn("drone_shifter", 0).spawn("drone_shifter", 180, 0.8).wait(1.0)
    L.breather(3.0)  # brace: the signature is constant pressure
    L.phase("signature", "Break the pattern before it breaks you.")
    L.symmetry_break(0, 180, 10, 1.0, break_to=90)
    L.echo_wave(8, 1.2, ["asteroid", "drone_fast", "drone_basic"])
    L.gate()
    L.phase("boss", "")
    L.boss("paragon_protektor", 0)
    L.gate()
    out.append(L)
    return out


## Each level's name: its clear message reads "<Planet> 0N clear: <Title>."
TITLES = {
    "terra_virex": ["First Watch", "Crossfire Watch", "Aegis Drill"],
    "glacien_ix": ["Thin Ice", "Crowding", "Deep Freeze"],
    "ignara_prime": ["Kindling", "Flashpoint", "Crucible"],
    "tempestris": ["Squall Line", "Eyewall", "Cyclone Season"],
    "viscera_nova": ["First Contact", "Reflex Arc", "The Heart"],
    "umbra_vacua": ["Stillness", "Commitment", "The Observer"],
    "mechanon_ascens": ["Calibration", "Disruption", "Paragon"],
}

PLANET_NAMES = {"terra_virex": "Terra Virex", "glacien_ix": "Glacien IX", "ignara_prime": "Ignara Prime", "tempestris": "Tempestris",
                "viscera_nova": "Viscera Nova", "umbra_vacua": "Umbra Vacua", "mechanon_ascens": "Mechanon Ascens"}

PLANETS = {"terra_virex": terra_virex, "glacien_ix": glacien_ix, "ignara_prime": ignara_prime, "tempestris": tempestris,
           "viscera_nova": viscera_nova, "umbra_vacua": umbra_vacua, "mechanon_ascens": mechanon_ascens}


def write(level: Level) -> str:
    path = os.path.join(ROOT, "data", "missions", "%s_level_%02d.json" % (level.planet, level.index))
    old = json.load(open(path)) if os.path.exists(path) else {}
    built = level.build()
    keep = [e for e in old.get("events", []) if "trigger" in e]
    # the clear message names the level as built
    title = TITLES[level.planet][level.index - 1]
    clear = "%s %02d clear: %s." % (PLANET_NAMES[level.planet], level.index, title)
    for e in keep:
        if e.get("type") == "fx_async_message":
            e["text"] = clear
    completion = dict(old.get("completion", {}))
    completion["message_text"] = clear
    data = {
        "format_version": old.get("format_version", 1),
        "level_id": "%s_level_%02d" % (level.planet, level.index),
        "planet_type": level.planet,
        "level_index": level.index,
        "target_duration_sec": {1: 90, 2: 120, 3: 150}[level.index],
        "title": title,
        "completion": completion,
        "header": old.get("header", {}),
        "phases": built["phases"],
        "authoring": {"built_by": "tools/build_levels.py", "timeline_sec": built["timeline_sec"]},
        "events": built["events"] + keep,
    }
    with open(path, "w") as f:
        json.dump(data, f, indent=2)
        f.write("\n")
    return "%s: %d events, timeline %.1fs" % (os.path.basename(path), len(built["events"]), built["timeline_sec"])


def main():
    want = sys.argv[1:] or list(PLANETS)
    for p in want:
        for level in PLANETS[p]():
            print(write(level))


if __name__ == "__main__":
    main()
