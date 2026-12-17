#!/usr/bin/env python3
"""Subset the CJK pixel font to the characters the game uses.

PixFont (scripts/pixfont.gd) is a hand-drawn ASCII font. Chinese, Japanese and
Korean text falls back to Fusion Pixel Font 10px (SIL OFL 1.1,
https://github.com/TakWolf/fusion-pixel-font), whose glyphs fit PixFont's 10px
line: hanzi are 9x9 with a 1px gap. Its bitmaps (BDF) are subset here to:

  - every character in the msgstrs of locale/<locale>.po, for each CJK locale
    (LOCALE_VARIANT maps a locale to its glyph variant: zh_CN -> zh_hans);
  - CJK punctuation (PUNCT) and the language names shown in Options;
  - the test languages' characters (TEST_HANZI, TEST_HANGUL; see lang.gd).

and written to data/fonts/cjk_<variant>.json, which pixfont.gd turns into a
bitmap FontFile at startup (no antialiasing, pixel-snapped, integer scaling
like PixFont). JSON, not BDF, because Godot exports .json data. The copyright
notice and the full licence travel inside the file ("copyright", "license"),
as the OFL allows.

Usage (from the project root):
    python3 tools/subset_fonts.py          # rebuild if anything changed
    python3 tools/subset_fonts.py --check  # exit 1 if a file is out of date

The source zip is downloaded once into ~/.cache/pk_fonts. Run it after a
translation pass (new characters) and before exporting: the export_* scripts
run it.
"""
import glob, hashlib, io, json, os, re, sys, urllib.request, zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
VERSION = "2026.11.10"
SIZE = "10px"
ZIP = "fusion-pixel-font-%s-proportional-bdf-v%s.zip" % (SIZE, VERSION)
URL = "https://github.com/TakWolf/fusion-pixel-font/releases/download/%s/%s" % (VERSION, ZIP)
CACHE = os.path.expanduser("~/.cache/pk_fonts")
OUT = os.path.join(ROOT, "data", "fonts")

# locale -> glyph variant (Han characters are drawn differently per region)
LOCALE_VARIANT = {"zh_CN": "zh_hans", "zh_TW": "zh_hant", "zh_HK": "zh_hk", "ja": "ja", "ko": "ko"}
# variants always built: zh_hans carries the test languages (hanzi + hangul)
ALWAYS = ["zh_hans"]

PUNCT = "。，、；：？！…—～·“”‘’（）《》〈〉「」『』【】〔〕［］｛｝＂＇％＋－／＝＜＞＿｜＃＆＊＠　"
NAMES = "简体中文繁體中文日本語한국어"
# Test languages (debug only): common characters for the "cjk" and "hangul"
# test languages in lang.gd, which read them back from the font file.
TEST_HANZI = ("的一是不了人我在有他这为之大来以个中上们到说国和地也子时道出而要于就下得可生自会那后能对着事其里所去行过家"
              "十用发天如然作方成者多日都三小军二无同么经法当起与好看学进种将还分此心前面又定见只主没公从已向关回知"
              "样现电高长开意战全星机门问物把车外体实工期合加通信飞行器动力手声明号防护卫队员任务完成失败攻击敌舰"
              "能量盾牌射击训练设置选项语言音乐音效返回继续开始游戏保存读取退出确定取消")
TEST_HANGUL = "가나다라마바사아자차카타파하게임우주로봇방패공격임무시작설정언어음악저장계속돌아가기확인취소성공실패"


def fetch():
    os.makedirs(CACHE, exist_ok=True)
    path = os.path.join(CACHE, ZIP)
    if not os.path.exists(path):
        print("downloading", URL)
        with urllib.request.urlopen(URL, timeout=120) as r, open(path + ".part", "wb") as f:
            f.write(r.read())
        os.replace(path + ".part", path)
    return zipfile.ZipFile(path)


def po_msgstrs(path):
    """The text of every translated msgstr in a .po."""
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import l10n
    return "".join("".join(e["msgstr"]) for e in l10n.parse_po(path)[1] if not e["obsolete"])


def wanted():
    """variant -> set of characters to keep (ASCII is PixFont's)."""
    sets = {v: set(PUNCT + NAMES) for v in ALWAYS}
    sets["zh_hans"] |= set(TEST_HANZI + TEST_HANGUL)
    for po in sorted(glob.glob(os.path.join(ROOT, "locale", "*.po"))):
        loc = os.path.basename(po)[:-3]
        v = LOCALE_VARIANT.get(loc)
        if v:
            sets.setdefault(v, set(PUNCT + NAMES)).update(po_msgstrs(po))
    return {v: {c for c in s if ord(c) > 0x7E} for v, s in sets.items()}


def parse_bdf(text, keep):
    """-> (ascent, descent, {codepoint: [dwidth, w, h, xoff, yoff, hexrows]})"""
    ascent = int(re.search(r"^FONT_ASCENT (\d+)", text, re.M).group(1))
    descent = int(re.search(r"^FONT_DESCENT (\d+)", text, re.M).group(1))
    glyphs = {}
    for block in text.split("STARTCHAR ")[1:]:
        cp = int(re.search(r"^ENCODING (-?\d+)", block, re.M).group(1))
        if cp < 0 or chr(cp) not in keep:
            continue
        dw = int(re.search(r"^DWIDTH (\d+)", block, re.M).group(1))
        w, h, xo, yo = map(int, re.search(r"^BBX (-?\d+) (-?\d+) (-?\d+) (-?\d+)", block, re.M).groups())
        rows = block.split("BITMAP\n", 1)[1].split("ENDCHAR", 1)[0].split()
        glyphs[cp] = [dw, w, h, xo, yo, "".join(rows)]
    return ascent, descent, glyphs


def font_chars(locale):
    """Every character the full font has for this locale's variant (None if
    the locale doesn't use it), cached next to the download."""
    v = LOCALE_VARIANT.get(locale)
    if not v:
        return None
    cache = os.path.join(CACHE, "chars_%s_%s.txt" % (VERSION, v))
    if not os.path.exists(cache):
        z = fetch()
        name = next(n for n in z.namelist() if n.endswith("-%s.bdf" % v))
        cps = re.findall(r"^ENCODING (\d+)", z.read(name).decode("utf-8"), re.M)
        open(cache, "w", encoding="utf-8").write("".join(chr(int(c)) for c in cps))
    return set(open(cache, encoding="utf-8").read())


def build(check=False):
    z = None
    stale = []
    for v, keep in sorted(wanted().items()):
        out = os.path.join(OUT, "cjk_%s.json" % v)
        digest = hashlib.sha1(("%s %s %s" % (VERSION, SIZE, "".join(sorted(keep)))).encode()).hexdigest()
        if os.path.exists(out):
            try:
                if json.load(open(out, encoding="utf-8")).get("digest") == digest:
                    continue
            except ValueError:
                pass
        stale.append(v)
        if check:
            continue
        z = z or fetch()
        name = next(n for n in z.namelist() if n.endswith("-%s.bdf" % v))
        ascent, descent, glyphs = parse_bdf(z.read(name).decode("utf-8"), keep)
        lic = next(n for n in z.namelist() if n.endswith("OFL.txt"))
        missing = sorted(c for c in keep if ord(c) not in glyphs)
        os.makedirs(OUT, exist_ok=True)
        data = {
            "font": "Fusion Pixel Font %s proportional (%s), v%s" % (SIZE, v, VERSION),
            "copyright": "Copyright (c) 2022, TakWolf (https://takwolf.com). Licensed under the SIL Open Font License, Version 1.1.",
            "source": "https://github.com/TakWolf/fusion-pixel-font",
            "license": z.read(lic).decode("utf-8"),
            "digest": digest,
            "ascent": ascent, "descent": descent,
            "test_hanzi": TEST_HANZI if v == "zh_hans" else "",
            "test_hangul": TEST_HANGUL if v == "zh_hans" else "",
            "glyphs": {str(cp): g for cp, g in sorted(glyphs.items())},
        }
        with open(out, "w", encoding="utf-8") as f:
            json.dump(data, f, ensure_ascii=False, separators=(",", ":"))
        print("cjk_%s.json: %d glyphs, %d KB%s" % (v, len(glyphs), os.path.getsize(out) // 1024,
              (", not in the font: " + "".join(missing)) if missing else ""))
    if check:
        print("fonts: " + ("out of date: %s (run tools/subset_fonts.py)" % ", ".join(stale) if stale else "up to date"))
        sys.exit(1 if stale else 0)
    if not stale:
        print("fonts: up to date")


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] in ("-h", "--help"):
        sys.exit(__doc__)
    build("--check" in sys.argv)
