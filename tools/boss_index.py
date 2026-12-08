#!/usr/bin/env python3
"""Boss index for ./run_boss: which planet and mission each boss in
data/bosses.json comes from (found from the spawn_boss / spawn_miniboss events
in data/missions/*.json).

  tools/boss_index.py            print the boss list
  tools/boss_index.py <boss_id>  exit 0 if it is a known boss, else 1
"""
import glob
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def planets():
    """Planet ids in story order -> display names, from scripts/data.gd's planet table."""
    text = open(os.path.join(ROOT, "scripts", "data.gd"), encoding="utf-8").read()
    out = {}
    for pid, name in re.findall(r'^\s*"(\w+)": \{"name": "([^"]+)", "tex"', text, re.M):
        out.setdefault(pid, name)
    return out


def index():
    bosses = json.load(open(os.path.join(ROOT, "data", "bosses.json"), encoding="utf-8"))
    where = {}   # boss_id -> (planet_id, mission, partners)
    for path in sorted(glob.glob(os.path.join(ROOT, "data", "missions", "*.json"))):
        d = json.load(open(path, encoding="utf-8"))
        mission = os.path.basename(path)[:-5]
        planet = d.get("planet_type", mission.split("_level_")[0])
        spawns = [e for e in d.get("events", [])
                  if isinstance(e, dict) and e.get("type") in ("spawn_boss", "spawn_miniboss")]
        for e in spawns:
            bid = e.get("boss_id", "")
            # bosses spawned within a few seconds of each other fight together
            partners = [o.get("boss_id", "") for o in spawns if o is not e
                        and abs(float(o.get("time", 0)) - float(e.get("time", 0))) <= 3.0]
            where.setdefault(bid, (planet, mission, partners))
    return bosses, where


def main():
    bosses, where = index()
    if len(sys.argv) > 1:
        sys.exit(0 if sys.argv[1] in bosses else 1)
    names = planets()
    order = list(names)
    rows = []
    for bid, b in bosses.items():
        mini = bool(b.get("mini", False))
        if bid in where:
            planet, mission, partners = where[bid]
            pname = names.get(planet, planet)
            key = (order.index(planet) if planet in order else 99, 0 if mini else 1, mission, bid)
        else:
            pname, mission, partners = "(test)", "-", []
            key = (100, 0 if mini else 1, "", bid)
        note = ("with " + ", ".join(partners)) if partners else ""
        rows.append((key, bid, b.get("name", bid), "MINI" if mini else "BOSS", pname, mission, note))
    rows.sort()
    w = [max(len(r[i]) for r in rows) for i in range(1, 6)]
    print(("  %-*s  %-*s  %-*s  %-*s  %-*s" % (w[0], "boss_id", w[1], "name", w[2], "kind", w[3], "planet", w[4], "mission")).rstrip())
    for r in rows:
        line = "  %-*s  %-*s  %-*s  %-*s  %-*s  %s" % (w[0], r[1], w[1], r[2], w[2], r[3], w[3], r[4], w[4], r[5], r[6])
        print(line.rstrip())


if __name__ == "__main__":
    main()
