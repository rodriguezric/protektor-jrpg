#!/usr/bin/env python3
"""Re-add exported ktui cards to the board, in their original order.

Usage (from the project root):
    python3 future_tickets/import_tickets.py future_tickets/steam_release_tickets.json [--db kanban.sqlite3]

Each card is added with `ktui add` (title, description, status). Cards get new ids;
the original ids and timestamps stay in the JSON for reference. A card whose title
is already on the board is skipped, so running it twice doesn't duplicate cards.
"""
import json, subprocess, sys

args = sys.argv[1:]
if not args:
    sys.exit(__doc__)
path = args[0]
db = ["--db", args[args.index("--db") + 1]] if "--db" in args else []

existing = subprocess.run(["ktui", *db, "list"], capture_output=True, text=True, check=True).stdout
for card in json.load(open(path))["cards"]:
    if card["title"] in existing:
        print(f"skip (already on board): {card['title']}")
        continue
    subprocess.run(["ktui", *db, "add", "--title", card["title"], "--desc", card["description"],
                    "--status", card["status"]], check=True)
    print(f"added: {card['title']}")
