#!/usr/bin/env python3
"""Make icon.ico (Windows app icon) from icon.png, which tools/make_branding.gd
renders with the game's own art code. Pixel art, so every size is a
nearest-neighbour scale of the 256 px icon.
    python3 tools/make_ico.py
"""
import os
from PIL import Image

root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
src = Image.open(os.path.join(root, "icon.png")).convert("RGBA")
sizes = [16, 24, 32, 48, 64, 128, 256]
frames = [src.resize((s, s), Image.NEAREST) for s in sizes]
out = os.path.join(root, "icon.ico")
frames[-1].save(out, format="ICO", sizes=[(s, s) for s in sizes], append_images=frames[:-1])
print("wrote", out)
