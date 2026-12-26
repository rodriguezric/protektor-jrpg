#!/usr/bin/env python3
"""Builds assets/protektor.woff (the game's UI font) from scripts/pixfont.gd.

Every "#" in a glyph grid becomes a square. One font pixel is 100 units of a
1000-unit em, so the font is crisp at multiples of 10px (20px, 30px, 40px...).
Needs fonttools (pip install fonttools).
"""
import re, sys
from pathlib import Path
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

site = Path(__file__).resolve().parent.parent
src = (site.parent / "scripts/pixfont.gd").read_text(encoding="utf-8")
body = src.split("const GLYPHS := {")[1].split("\n}")[0]
glyphs = {}
for key, grid in re.findall(r'^\t"((?:\\.|[^"\\])+)": "([^"]*)"', body, re.M):
    glyphs[key.replace('\\"', '"').replace("\\\\", "\\")] = grid.split("|")
# typographic characters the page uses, drawn from the ones the game has
glyphs["\u2019"] = glyphs["\u2018"] = glyphs["'"]
glyphs["\u201c"] = glyphs["\u201d"] = glyphs['"']
glyphs["\u2013"] = ["...."] * 3 + ["####"]
glyphs["\u2026"] = ["....."] * 6 + ["#.#.#"]
glyphs["\u00b7"] = ["."] * 3 + ["#"]
glyphs["\u00d7"] = ["...", "...", "#.#", ".#.", "#.#"]
glyphs["\u00a9"] = [".###.", "#...#", "#.###", "#.#.#", "#.###", "#...#", ".###."]
glyphs["\u2190"] = ["...", "..#", ".##", "###", ".##", "..#"]
glyphs["\u2192"] = ["...", "#..", "##.", "###", "##.", "#.."]
P, ASC = 100, 7

def draw(rows):
    pen = TTGlyphPen(None)
    for r, row in enumerate(rows):
        c = 0
        while c < len(row):
            if row[c] != "#":
                c += 1
                continue
            c0 = c
            while c < len(row) and row[c] == "#":
                c += 1
            x0, x1, y1 = c0 * P, c * P, (ASC - r) * P
            pen.moveTo((x0, y1)); pen.lineTo((x1, y1)); pen.lineTo((x1, y1 - P)); pen.lineTo((x0, y1 - P)); pen.closePath()
    return pen.glyph()

order, cmap, table, adv = [".notdef", "space"], {32: "space", 160: "space"}, {}, {}
table[".notdef"] = draw(["####", "#..#", "#..#", "#..#", "#..#", "#..#", "####"]); adv[".notdef"] = (500, 0)
table["space"] = TTGlyphPen(None).glyph(); adv["space"] = (300, 0)
for ch, rows in glyphs.items():
    if len(ch) != 1:
        continue
    n = "u%04X" % ord(ch)
    order.append(n); cmap[ord(ch)] = n
    table[n] = draw(rows)
    left = min((r.index("#") for r in rows if "#" in r), default=0)
    adv[n] = ((max(map(len, rows)) + 1) * P, left * P)
fb = FontBuilder(1000, isTTF=True)
fb.setupGlyphOrder(order); fb.setupCharacterMap(cmap); fb.setupGlyf(table); fb.setupHorizontalMetrics(adv)
fb.setupHorizontalHeader(ascent=800, descent=-200)
fb.setupNameTable({"familyName": "Protektor Pixel", "styleName": "Regular"})
fb.setupOS2(sTypoAscender=800, sTypoDescender=-200, usWinAscent=800, usWinDescent=200, sxHeight=500, sCapHeight=700)
fb.setupPost()
fb.font.flavor = "woff"
fb.save(site / "assets/protektor.woff")
print("font:", len(order), "glyphs")
