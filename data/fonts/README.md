# CJK fallback font

`cjk_<variant>.json` holds glyphs from **Fusion Pixel Font** 10px proportional
(v2026.11.10) by TakWolf: https://github.com/TakWolf/fusion-pixel-font

Copyright (c) 2022, TakWolf (https://takwolf.com).
Licensed under the SIL Open Font License, Version 1.1 (https://openfontlicense.org).
The full licence text is inside each JSON file (`"license"`), so it ships with
the font in every export.

The files are generated, not edited: `python3 tools/subset_fonts.py` keeps only
the characters the game uses (the CJK translations in `locale/*.po`, CJK
punctuation, the language names, and the debug test languages). The export
scripts run it. `scripts/pixfont.gd` (`build_cjk`) turns a file into a bitmap
font behind PixFont. Hanzi are 9x9 on PixFont's 10px line, so layouts keep
their line pitch.
