#!/usr/bin/env python3
"""Story point index for ./run_story (from tools/story_points.json).

  tools/story_index.py          print the story points in story order
  tools/story_index.py <id>     exit 0 if it is a known story point, else 1
  tools/story_index.py --progress   print the progress presets
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def table():
    with open(os.path.join(ROOT, "tools", "story_points.json"), encoding="utf-8") as f:
        return json.load(f)


def main():
    t = table()
    points = t["points"]
    if len(sys.argv) > 1 and sys.argv[1] == "--progress":
        for name, p in t["progress"].items():
            lv = ", ".join("%s %d" % (k, v) for k, v in p.get("levels", {}).items()) or "no missions"
            print("  %-14s %s" % (name, lv))
        return 0
    if len(sys.argv) > 1:
        return 0 if any(p["id"] == sys.argv[1] for p in points) else 1
    w = max(len(p["id"]) for p in points)
    for p in points:
        print("  %-*s  %-9s %-14s %s" % (w, p["id"], p["chapter"], p.get("progress", "new"), p.get("desc", "")))
    return 0


if __name__ == "__main__":
    sys.exit(main())
