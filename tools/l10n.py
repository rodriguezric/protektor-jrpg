#!/usr/bin/env python3
"""Localization tooling: collect the game's English text, merge it into each
locale, and check the translations.

Usage (from the project root):
    python3 tools/l10n.py extract            # write locale/messages.pot
    python3 tools/l10n.py update             # merge the .pot into every locale/*.po
    python3 tools/l10n.py stats [--areas]    # translated / fuzzy / missing per locale
    python3 tools/l10n.py check [LOCALE...]  # placeholders, tags, width budgets, glyphs, glossary terms,
                                             # English left behind; exit 1 on errors
    python3 tools/l10n.py glossary [-v]      # where each glossary term is used
    python3 tools/l10n.py lint [--strict]    # code patterns that break translation (warnings), then stats

Options: --locale-dir DIR (default locale/), --root DIR (default the project).

How the game is translated (see scripts/lang.gd): English is written in code
and data as usual, and the English text itself is the gettext msgid. Strings
with no translation show in English. So feature work never touches locale/:
run `extract && update` when you start a translation pass, then fill the empty
and fuzzy entries.

`extract` finds text in two places:
  GDScript (scripts/*.gd): string literals passed to tr/atr/tr_n and to the
  text sinks: Story/Dialog say() and ask(), tv_stage say/big_text/ticker_text,
  Art.label/shadow_label, Prompts.text/press, Art.press_prompt, Menu.make /
  set_entries, draw_string, and `.text = ...` assignments. A statement whose
  first line ends in `# l10n` gives all its shown literals (a const list or
  dict of labels); `# l10n: name, desc` gives only the values of those keys
  (a table of records whose other fields are ids); on a `func` line it
  covers the whole function body. Inside an argument
  it takes the literals that are shown, not the ones used as keys: it skips
  call arguments, subscripts, dictionary keys, ternary conditions and
  comparisons, strings with no letters, and snake_case ids. Text built at run
  time from variables isn't seen; the l10n_ui_strings / l10n_dialog_strings
  cards move such text to tr() templates.
  Data (data/*.json, data/missions/*.json): npc_talk and pilot_comms lines
  (with speaker and mood), and the display fields of bosses, enemy rosters,
  missions and planet types (DATA_FIELDS).
Each entry carries its source references, a "#." comment with the speaker /
mood for dialog, and a "width: Npx" budget where the sink draws one line in a
known box (ask() choices). Identical English shares one entry.

`update` works like gettext's msgmerge (not needed; this is pure Python):
new strings come in empty, an entry whose English changed is matched to its
closest old translation and marked fuzzy with the old English kept as
"#| msgid", and strings no longer used become obsolete "#~" entries (kept
so a string that comes back gets its translation back). Godot skips fuzzy
entries, so a changed line shows in English until someone confirms it.
"""
import csv, difflib, fnmatch, glob, json, os, re, sys
from collections import OrderedDict, defaultdict

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# Files with developer-only text, never shown to players.
SKIP_SCRIPTS = {"scripts/dev_panel.gd"}

# data file glob -> keys whose string values are shown to players
DATA_FIELDS = {
    "data/bosses.json": {"name", "subtitle", "warning", "caption"},
    "data/enemy_rosters.json": {"name"},
    "data/planet_types.json": {"display_name"},
    "data/missions/*.json": {"text", "message_text", "title", "planet_name"},
}

# Scripts whose whole text is scanned for the values of these dictionary keys
# (map definitions: {"name": "Pilot Commons", ...} passed to helpers).
SCRIPT_KEYS = {"scripts/maps.gd": {"name"}, "scripts/building.gd": {"name", "text"}}

# Scripts that are all story: every text literal in them is shown (lines kept
# in local arrays and picked at run time, title cards, TV scripts), so writers
# never mark anything. Left out: ids (no capital letter and no space), and the
# arguments of debug output and string tests (DEBUG_CALLS).
STORY_SCRIPTS = ["scripts/story*.gd", "scripts/tv_serial.gd", "scripts/tv_shows.gd"]
DEBUG_CALLS = {"print", "prints", "printerr", "print_debug", "push_warning", "push_error", "assert",
               "dev_env", "begins_with", "ends_with", "contains", "find", "has", "trim_prefix", "trim_suffix"}

# Screens' own text helpers (they make Labels): function name -> text args.
LOCAL_SINKS = {"_text": [0], "_centered": [0], "_big": [0], "_banner": [0], "_name_card": [0, 1], "_say": [0, 1],
               "show_area_name": [0]}

# Width budgets (px) for sinks that draw a single line in a known box.
ASK_OPTION_W = 280   # Dialog.ask: the choice box grows left from x=312

# Placeholders a translation must keep: printf (%s, %d, %.1f), {name}
# (control-prompt glyphs), and BBCode-style [tags].
PRINTF = re.compile(r"%(?:\d+\$)?[-+ 0#]*(?:\d+|\*)?(?:\.\d+)?[sdifxXoceEgGv]")
BRACE = re.compile(r"\{[A-Za-z0-9_]*\}")
TAG = re.compile(r"\[/?([a-z_]+)(?:[= ][^\]]*)?\]")

# ------------------------------------------------------------- tokenizer ---

_ESC = {"n": "\n", "t": "\t", "r": "\r", '"': '"', "'": "'", "\\": "\\", "0": "\0", "a": "\a", "b": "\b", "f": "\f", "v": "\v"}
_OPS = ["==", "!=", "<=", ">=", "**", "<<", ">>", "->", ":=", "+=", "-=", "*=", "/=", "%=", "&&", "||"]


def tokenize(src):
    """GDScript -> [(kind, value, line)]. kinds: str, sname (&"" / ^""),
    id, num, op, nl (end of a statement: a newline outside brackets)."""
    out, i, n, line, depth = [], 0, len(src), 1, 0
    while i < n:
        c = src[i]
        if c == "\n":
            if depth == 0:
                out.append(("nl", "", line))
            line += 1
            i += 1
        elif c in " \t\r":
            i += 1
        elif c == "\\" and src[i + 1:i + 2] == "\n":
            i += 2
            line += 1
        elif c == "#":
            while i < n and src[i] != "\n":
                i += 1
        elif c in "\"'" or (c in "&^r" and src[i + 1:i + 2] in ("\"", "'")):
            kind = "str"
            raw = False
            if c in "&^":
                kind, i = "sname", i + 1
            elif c == "r":
                raw, i = True, i + 1
            q = src[i]
            triple = src[i:i + 3] == q * 3
            end = q * 3 if triple else q
            i += 3 if triple else 1
            start_line, buf = line, []
            while i < n and not src.startswith(end, i):
                ch = src[i]
                if ch == "\\" and not raw and i + 1 < n:
                    e = src[i + 1]
                    if e == "u":
                        buf.append(chr(int(src[i + 2:i + 6], 16)))
                        i += 6
                        continue
                    if e == "\n":
                        line += 1
                        i += 2
                        continue
                    buf.append(_ESC.get(e, "\\" + e))
                    i += 2
                    continue
                if ch == "\n":
                    line += 1
                buf.append(ch)
                i += 1
            i += len(end)
            out.append((kind, "".join(buf), start_line))
        elif c.isalpha() or c == "_":
            j = i
            while j < n and (src[j].isalnum() or src[j] == "_"):
                j += 1
            out.append(("id", src[i:j], line))
            i = j
        elif c.isdigit():
            j = i
            while j < n and (src[j].isalnum() or src[j] in "._"):
                j += 1
            out.append(("num", src[i:j], line))
            i = j
        else:
            op = next((o for o in _OPS if src.startswith(o, i)), c)
            if op in "([{":
                depth += 1
            elif op in ")]}":
                depth = max(0, depth - 1)
            out.append(("op", op, line))
            i += len(op)
    return out


def split_args(toks, open_i):
    """Arguments of the call whose '(' is toks[open_i] -> ([arg tokens], index after ')')."""
    args, cur, depth, i = [], [], 0, open_i + 1
    while i < len(toks):
        k, v, _ = toks[i]
        if k == "op" and v in "([{":
            depth += 1
        elif k == "op" and v in ")]}":
            if depth == 0:
                if cur:
                    args.append(cur)
                return args, i + 1
            depth -= 1
        elif k == "op" and v == "," and depth == 0:
            args.append(cur)
            cur = []
            i += 1
            continue
        if k != "nl":
            cur.append(toks[i])
        i += 1
    return args, i


_CMP = {"==", "!=", "<", ">", "<=", ">=", "in"}
# words before a bracket that make it a literal or a group, not a call or subscript
_KEYWORDS = {"return", "in", "and", "or", "not", "if", "elif", "else", "match", "when", "await", "var", "const", "for", "while", "is", "as"}


def shown_literals(expr, into_calls=False):
    """The string literals in an expression that end up on screen. Call
    arguments are skipped (keys, ids, art names), unless into_calls (a marked
    statement such as `opts.append("Quit")  # l10n`)."""
    out, i, n = [], 0, len(expr)
    while i < n:
        k, v, ln = expr[i]
        if k == "op" and v in "([{":
            prev = expr[i - 1] if i else None
            # a call's arguments or a subscript: skip to the matching bracket
            named = prev and prev[0] == "id" and prev[1] not in _KEYWORDS
            if v == "(" and named and not into_calls or v == "[" and prev and (named or prev[0] == "str" or prev[1] in (")", "]")):
                depth = 0
                while i < n:
                    if expr[i][0] == "op" and expr[i][1] in "([{":
                        depth += 1
                    elif expr[i][0] == "op" and expr[i][1] in ")]}":
                        depth -= 1
                        if depth == 0:
                            break
                    i += 1
            i += 1
            continue
        if k == "nl":
            i += 1
            continue
        if k == "id" and v == "if" and i and expr[i - 1][0] != "nl" and expr[i - 1][1] != ":":
            # ternary condition: skip to its 'else' at the same depth
            depth = 0
            while i < n and not (depth == 0 and expr[i][:2] == ("id", "else")):
                if expr[i][0] == "op" and expr[i][1] in "([{":
                    depth += 1
                elif expr[i][0] == "op" and expr[i][1] in ")]}":
                    depth -= 1
                i += 1
            i += 1
            continue
        if k == "str":
            nxt = expr[i + 1] if i + 1 < n else None
            prev = expr[i - 1] if i else None
            is_key = nxt and nxt[:2] == ("op", ":")
            compared = (nxt and nxt[1] in _CMP) or (prev and prev[1] in _CMP)
            if not is_key and not compared:
                out.append((v, ln))
        i += 1
    return out


def is_text(s):
    """Worth translating: has a letter outside its placeholders, isn't a
    snake_case id or a path."""
    bare = BRACE.sub("", PRINTF.sub("", s.replace("%%", "")))
    if not any(ch.isalpha() for ch in bare):
        return False
    if re.fullmatch(r"[a-z0-9_]+", s) and "_" in s:
        return False
    if re.match(r"(res|user)://", s) or re.fullmatch(r"#?[0-9a-fA-F]{6,8}", s):
        return False
    return True


def lit(arg):
    """The value of an argument that is a single string literal, else None."""
    return arg[0][1] if len(arg) == 1 and arg[0][0] == "str" else None


def speaker_note(arg):
    if arg is None:
        return "speaker: narrator"
    v = lit(arg)
    if v is None:
        return "speaker: (set at run time)"
    return "speaker: " + {"": "narrator", "~": "thought (the player)", "you": "the player"}.get(v, v)


class Catalog:
    def __init__(self):
        self.entries = OrderedDict()   # (ctx, msgid) -> entry dict

    def add(self, msgid, ref, ctx=None, note=None, width=None, plural=None):
        if not is_text(msgid):
            return
        key = (ctx, msgid)
        e = self.entries.get(key)
        if e is None:
            e = self.entries[key] = {"ctx": ctx, "msgid": msgid, "plural": plural, "refs": [], "notes": [], "width": None}
        if ref not in e["refs"]:
            e["refs"].append(ref)
        if note and note not in e["notes"]:
            e["notes"].append(note)
        if width:
            e["width"] = width if e["width"] is None else min(e["width"], width)


MARKER = re.compile(r"#\s*l10n(?::\s*([A-Za-z0-9_, ]+?))?\s*$")


def marked_literals(toks, line, keys, end_line=None):
    """Text of the statement that starts on `line` (marked `# l10n`), or of
    the lines up to end_line (a marked func): every shown literal of its
    value, or only the values of dictionary `keys`. Plain lowercase words
    ("score", "wins") are ids in these tables, not text, and are left out."""
    start = next((i for i, t in enumerate(toks) if t[2] >= line and t[0] != "nl"), None)
    if start is None:
        return []
    stmt = []
    for t in toks[start:]:
        if end_line is None and t[0] == "nl":
            break
        if end_line is not None and t[2] > end_line:
            break
        stmt.append(t)
    rhs = stmt
    for j, t in enumerate(stmt):
        if end_line is None and t[1] in ("=", ":=", "return"):
            rhs = stmt[j + 1:]
            break
    found = _marked_values(rhs, keys)
    return [(v, ln) for v, ln in found if not re.fullmatch(r"[a-z0-9]+", v)]


def _marked_values(rhs, keys):
    if not keys:
        return shown_literals(rhs, into_calls=True)
    out = []
    for j, t in enumerate(rhs):
        if t[0] == "str" and t[1] in keys and j + 1 < len(rhs) and rhs[j + 1][1] == ":":
            depth, val = 0, []
            for u in rhs[j + 2:]:
                if u[0] == "op" and u[1] in "([{":
                    depth += 1
                elif u[0] == "op" and u[1] in ")]}":
                    if depth == 0:
                        break
                    depth -= 1
                elif u[1] == "," and depth == 0:
                    break
                val.append(u)
            out += shown_literals(val)
    return out


def scan_gd(cat, path, rel):
    src = open(path, encoding="utf-8").read()
    toks = tokenize(src)
    n = len(toks)
    if rel in SCRIPT_KEYS:
        for s, l2 in _marked_values([t for t in toks if t[0] != "nl"], SCRIPT_KEYS[rel]):
            if not re.fullmatch(r"[a-z0-9_]+", s):
                cat.add(s, "%s:%d" % (rel, l2))
    lines = src.split("\n")
    for ln, text in enumerate(lines, 1):
        m = MARKER.search(text)
        if m:
            keys = {k.strip() for k in (m.group(1) or "").split(",") if k.strip()}
            end = None
            if re.match(r"\s*(static\s+)?func\b", text):
                # the whole body: up to the next line back at the func's indent
                ind = len(text) - len(text.lstrip())
                end = len(lines)
                for k in range(ln, len(lines)):
                    t = lines[k]
                    if t.strip() and not t.strip().startswith("#") and len(t) - len(t.lstrip()) <= ind:
                        end = k
                        break
            for s, l2 in marked_literals(toks, ln, keys, end):
                cat.add(s, "%s:%d" % (rel, l2))

    def add_all(arg, note=None, width=None):
        for s, ln in shown_literals(arg or []):
            cat.add(s, "%s:%d" % (rel, ln), note=note, width=width)

    for i, (k, v, ln) in enumerate(toks):
        # `<x>.text = <expr>`
        if k == "id" and v == "text" and i and toks[i - 1][1] == "." and i + 1 < n and toks[i + 1][1] == "=":
            j, expr = i + 2, []
            while j < n and toks[j][0] != "nl":
                expr.append(toks[j])
                j += 1
            add_all(expr)
            continue
        if k != "id" or i + 1 >= n or toks[i + 1][1] != "(":
            continue
        recv = toks[i - 2][1] if i >= 2 and toks[i - 1][1] == "." else ""
        if i and toks[i - 1][1] == "." and toks[i - 2][0] != "id":
            recv = "?"
        args, _ = split_args(toks, i + 1)
        arg = lambda j: args[j] if j < len(args) else None
        ref = "%s:%d" % (rel, ln)
        if (v in ("tr", "atr") and recv in ("", "TranslationServer")) or (v == "translate" and recv == "TranslationServer") or (v == "t" and recv == "Lang"):
            m = lit(arg(0) or [])
            if m is not None:
                cat.add(m, ref, ctx=lit(arg(1) or []))
        elif v in ("tr_n", "atr_n"):
            m, p = lit(arg(0) or []), lit(arg(1) or [])
            if m is not None and p is not None:
                cat.add(m, ref, ctx=lit(arg(3) or []), plural=p)
        elif v == "say" and recv != "NpcTalk" and args:
            if args[0] and args[0][0][1] == "[":
                add_all(args[0], speaker_note(arg(1)))
            elif len(args) >= 2:
                note = speaker_note(args[0])
                mood = lit(arg(2) or [])
                if mood:
                    note += ", mood: " + mood
                add_all(args[1], note)
        elif v == "ask" and args:
            note = speaker_note(arg(2))
            add_all(args[0], note + ", a question")
            add_all(arg(1), note + ", a choice", ASK_OPTION_W)
        elif v in ("big_text", "ticker_text", "freeze_frame"):
            add_all(arg(0), "TV broadcast " + v.replace("_", " "))
        elif v in LOCAL_SINKS:
            for j in LOCAL_SINKS[v]:
                add_all(arg(j))
        elif v in ("label", "shadow_label") and recv == "Art":
            add_all(arg(0))
        elif v == "press_prompt" or (v in ("text", "press") and recv == "Prompts"):
            note = "control prompt: {name} is a button glyph, keep it as is"
            if v == "text":
                add_all(arg(0), note)
                add_all(arg(1), "touch prompt")
            else:
                add_all(arg(0), "follows \"Press [button]\" / \"Tap\"")
        elif v in ("watch", "watch_press") and recv == "Prompts":
            note = "control prompt: {name} is a button glyph, keep it as is"
            if v == "watch":
                add_all(arg(1), note)
                add_all(arg(2), "touch prompt")
            else:
                add_all(arg(1), "follows \"Press [button]\" / \"Tap\"")
        elif v == "make" and recv == "Menu":
            add_all(arg(1), "menu entry")
        elif v == "set_entries":
            add_all(arg(0), "menu entry")
        elif v == "draw_string":
            add_all(arg(2))

    if any(fnmatch.fnmatch(rel, g) for g in STORY_SCRIPTS):
        skip = set()
        for i, (k, v, ln) in enumerate(toks):
            if k == "id" and v in DEBUG_CALLS and i + 1 < n and toks[i + 1][1] == "(":
                args, _ = split_args(toks, i + 1)
                for a in args:
                    skip.update(id(t) for t in a)
        for j, t in enumerate(toks):
            k, v, ln = t
            if k != "str" or id(t) in skip or (j + 1 < n and toks[j + 1][1] == "."):
                continue  # debug text, string tests, "abc".method()
            if " " not in v and (len(v) < 2 or "_" in v or not re.search(r"[A-Z]", v)):
                continue  # ids: env vars, tile chars, snake_case keys
            cat.add(v, "%s:%d" % (rel, ln))


def _walk_fields(o, fields, found):
    if isinstance(o, dict):
        for k, v in o.items():
            if k in fields and isinstance(v, str):
                found.append(v)
            else:
                _walk_fields(v, fields, found)
    elif isinstance(o, list):
        for v in o:
            _walk_fields(v, fields, found)


def _line(x):
    """npc/comms lines are [text, mood] or a plain string."""
    if isinstance(x, list):
        return (x[0] if x else ""), (x[1] if len(x) > 1 else "")
    return str(x), ""


def scan_data(cat, root):
    p = os.path.join(root, "data/npc_talk.json")
    if os.path.exists(p):
        for key, conv in json.load(open(p, encoding="utf-8")).items():
            if not isinstance(conv, dict):
                continue
            who = conv.get("speaker", "")
            for g in conv.get("groups", []):
                for ln in g.get("lines", []):
                    text, mood = _line(ln)
                    note = "speaker: %s%s, NPC talk %s" % (who or "narrator", ", mood: " + mood if mood else "", key)
                    cat.add(text, "data/npc_talk.json:" + key, note=note)
    p = os.path.join(root, "data/pilot_comms.json")
    if os.path.exists(p):
        for planet, levels in json.load(open(p, encoding="utf-8")).items():
            if not isinstance(levels, dict):
                continue
            for lvl, msgs in levels.items():
                for m in msgs if isinstance(msgs, list) else []:
                    lines = m.get("lines", {})
                    for idx, ln in (lines.items() if isinstance(lines, dict) else enumerate(lines)):
                        text, mood = _line(ln)
                        note = "speaker: %s%s, pilot comms (a narrow panel, wraps)" % (m.get("pilot", "?"), ", mood: " + mood if mood else "")
                        cat.add(text, "data/pilot_comms.json:%s/%s/%s" % (planet, lvl, m.get("at", "")), note=note)
    for pattern, fields in DATA_FIELDS.items():
        for p in sorted(glob.glob(os.path.join(root, pattern))):
            rel = os.path.relpath(p, root)
            found = []
            _walk_fields(json.load(open(p, encoding="utf-8")), fields, found)
            for s in found:
                cat.add(s, rel)


def extract(root):
    cat = Catalog()
    for p in sorted(glob.glob(os.path.join(root, "scripts/*.gd"))):
        rel = os.path.relpath(p, root)
        if rel not in SKIP_SCRIPTS:
            scan_gd(cat, p, rel)
    scan_data(cat, root)
    return cat

# --------------------------------------------------------------- PO files ---


def po_quote(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n").replace("\t", "\\t") + '"'


def po_unquote(s):
    s = s.strip()[1:-1]
    return re.sub(r'\\(.)', lambda m: {"n": "\n", "t": "\t", "r": "\r"}.get(m.group(1), m.group(1)), s)


def new_entry():
    return {"ctx": None, "msgid": "", "plural": None, "msgstr": [""], "flags": [], "refs": [], "notes": [],
            "comments": [], "prev": None, "obsolete": False, "width": None}


def parse_po(path):
    """-> (header msgstr, [entry]). Handles msgctxt, plurals, flags, #| and #~."""
    entries, e, field = [], new_entry(), None
    header = ""

    def flush():
        nonlocal e, header
        if e["msgid"] or e["msgstr"] != [""] or e["ctx"]:
            if e["msgid"] == "" and e["ctx"] is None:
                header = e["msgstr"][0]
            else:
                entries.append(e)
        e = new_entry()

    started = False
    for raw in open(path, encoding="utf-8"):
        line = raw.rstrip("\n")
        obs = line.startswith("#~")
        if obs:
            line = line[2:].lstrip()
        if not line.strip():
            if started:
                flush()
                started = False
            field = None
            continue
        if line.startswith("#") and not obs:
            if started and field is not None:
                flush()
                started = False
                field = None
            if line.startswith("#,"):
                e["flags"] += [f.strip() for f in line[2:].split(",") if f.strip()]
            elif line.startswith("#:"):
                e["refs"] += line[2:].split()
            elif line.startswith("#."):
                t = line[2:].strip()
                m = re.fullmatch(r"width: (\d+)px", t)
                if m:
                    e["width"] = int(m.group(1))
                else:
                    e["notes"].append(t)
            elif line.startswith("#|"):
                m = re.match(r'#\|\s*msgid\s+(".*")', line)
                if m:
                    e["prev"] = po_unquote(m.group(1))
            else:
                e["comments"].append(line[1:].strip())
            continue
        started = True
        e["obsolete"] = e["obsolete"] or obs
        m = re.match(r'(msgctxt|msgid_plural|msgid|msgstr(?:\[(\d+)\])?)\s+(".*")$', line)
        if m:
            kw, idx, val = m.group(1), m.group(2), po_unquote(m.group(3))
            if kw == "msgctxt":
                if e["msgid"] or e["msgstr"] != [""]:
                    flush()
                    started = True
                e["ctx"], field = val, ("ctx", None)
            elif kw == "msgid":
                if e["msgid"]:
                    flush()
                    started = True
                e["msgid"], field = val, ("msgid", None)
            elif kw == "msgid_plural":
                e["plural"], field = val, ("plural", None)
            else:
                i = int(idx or 0)
                while len(e["msgstr"]) <= i:
                    e["msgstr"].append("")
                e["msgstr"][i], field = val, ("msgstr", i)
        elif line.startswith('"') and field:
            val = po_unquote(line)
            if field[0] == "msgstr":
                e["msgstr"][field[1]] += val
            else:
                e[field[0]] = (e[field[0]] or "") + val
    flush()
    return header, entries


def format_entry(e, pot=False):
    out = []
    for c in e.get("comments", []):
        out.append("# " + c if c else "#")
    for nt in e["notes"]:
        out.append("#. " + nt)
    if e.get("width"):
        out.append("#. width: %dpx" % e["width"])
    for r in e["refs"]:
        out.append("#: " + r)
    if e.get("flags"):
        out.append("#, " + ", ".join(e["flags"]))
    if e.get("prev") is not None:
        out.append("#| msgid " + po_quote(e["prev"]))
    pre = "#~ " if e.get("obsolete") else ""
    if e["ctx"] is not None:
        out.append(pre + "msgctxt " + po_quote(e["ctx"]))
    out.append(pre + "msgid " + po_quote(e["msgid"]))
    strs = [""] * 2 if pot and e.get("plural") else (e.get("msgstr") or [""])
    if e.get("plural"):
        out.append(pre + "msgid_plural " + po_quote(e["plural"]))
        for i, s in enumerate(strs):
            out.append(pre + "msgstr[%d] %s" % (i, po_quote(s)))
    else:
        out.append(pre + "msgstr " + po_quote(strs[0]))
    return "\n".join(out)


def header_block(header, comments):
    return "\n".join(["# " + c for c in comments] + ['msgid ""', 'msgstr ""'] +
                     [po_quote(l + "\n") for l in header.split("\n") if l])


POT_HEADER = ("Project-Id-Version: Protektor\nMIME-Version: 1.0\n"
              "Content-Type: text/plain; charset=UTF-8\nContent-Transfer-Encoding: 8bit\n")


def write_pot(cat, path):
    parts = [header_block(POT_HEADER, ["Protektor: Children of the Void, English source text.",
                                       "Generated by tools/l10n.py extract. Don't edit; edit the locale .po files."])]
    for e in cat.entries.values():
        parts.append(format_entry(e, pot=True))
    open(path, "w", encoding="utf-8").write("\n\n".join(parts) + "\n")


def write_po(path, header, comments, entries):
    parts = [header_block(header, comments)] + [format_entry(e) for e in entries]
    open(path, "w", encoding="utf-8").write("\n\n".join(parts) + "\n")


def _po_comments(path):
    out = []
    for line in open(path, encoding="utf-8"):
        if not line.startswith("#"):
            break
        out.append(line[1:].strip())
    return out


def translated(e):
    return any(s for s in e["msgstr"])

# ---------------------------------------------------------------- commands ---


def cmd_extract(root, locale_dir):
    cat = extract(root)
    os.makedirs(locale_dir, exist_ok=True)
    path = os.path.join(locale_dir, "messages.pot")
    write_pot(cat, path)
    print("extract: %d strings -> %s" % (len(cat.entries), os.path.relpath(path, root)))


def locales(locale_dir):
    return sorted(glob.glob(os.path.join(locale_dir, "*.po")))


def cmd_update(root, locale_dir):
    pot = os.path.join(locale_dir, "messages.pot")
    if not os.path.exists(pot):
        sys.exit("update: no %s; run extract first" % pot)
    _, src = parse_po(pot)
    for path in locales(locale_dir):
        header, old = parse_po(path)
        live = {(e["ctx"], e["msgid"]): e for e in old if not e["obsolete"]}
        obsolete = {(e["ctx"], e["msgid"]): e for e in old if e["obsolete"]}
        by_text = {}
        for e in old:
            if translated(e):
                by_text.setdefault(e["msgid"], e)
        used, out, counts = set(), [], defaultdict(int)
        for s in src:
            key = (s["ctx"], s["msgid"])
            prev = live.get(key) or obsolete.get(key)
            e = new_entry()
            e.update({k: s[k] for k in ("ctx", "msgid", "plural", "refs", "notes", "width")})
            if prev:
                used.add(key)
                e["msgstr"], e["comments"] = prev["msgstr"], prev["comments"]
                e["flags"] = [f for f in prev["flags"] if f != "fuzzy"] + (["fuzzy"] if "fuzzy" in prev["flags"] else [])
                e["prev"] = prev["prev"] if "fuzzy" in prev["flags"] else None
                counts["kept"] += 1
            else:
                near = difflib.get_close_matches(s["msgid"], list(by_text), n=1, cutoff=0.6)
                if near:
                    o = by_text[near[0]]
                    e["msgstr"], e["comments"] = list(o["msgstr"]), list(o["comments"])
                    e["flags"], e["prev"] = ["fuzzy"], o["msgid"]
                    used.add((o["ctx"], o["msgid"]))
                    counts["fuzzy"] += 1
                else:
                    e["msgstr"] = ["", ""] if s.get("plural") else [""]
                    counts["new"] += 1
            out.append(e)
        src_keys = {(s["ctx"], s["msgid"]) for s in src}
        for e in old:
            key = (e["ctx"], e["msgid"])
            if key not in src_keys and key not in used and translated(e):
                e = dict(e, obsolete=True, refs=[], notes=[], width=None)
                out.append(e)
                counts["obsolete"] += 1
        write_po(path, header, _po_comments(path), out)
        print("update %s: %d kept, %d new, %d fuzzy (English changed), %d obsolete" %
              (os.path.basename(path), counts["kept"], counts["new"], counts["fuzzy"], counts["obsolete"]))


def area(ref):
    f = ref.split(":")[0]
    if f.startswith("scripts/story"):
        return "story:" + os.path.basename(f)[:-3]
    if f.endswith("npc_talk.json"):
        return "npc"
    if f.endswith("pilot_comms.json"):
        return "comms"
    if f.startswith("data/"):
        return "data"
    if f.endswith("tv_stage.gd") or f.endswith("tv_shows.gd"):
        return "tv"
    return "ui"


def cmd_stats(root, locale_dir, areas):
    for path in locales(locale_dir):
        _, ents = parse_po(path)
        rows = defaultdict(lambda: [0, 0, 0])
        for e in ents:
            if e["obsolete"]:
                continue
            col = 1 if "fuzzy" in e["flags"] else (0 if translated(e) else 2)
            rows["total"][col] += 1
            rows[area(e["refs"][0]) if e["refs"] else "?"][col] += 1
        print("%s" % os.path.basename(path))
        keys = ["total"] + (sorted(k for k in rows if k != "total") if areas else [])
        for k in keys:
            t, f, m = rows[k]
            all_ = t + f + m
            print("  %-22s %5d translated  %5d fuzzy  %5d missing  (%3d%%)" % (k, t, f, m, 100 * t // all_ if all_ else 100))

# ----------------------------------------------------------------- check ---




def pixfont_widths(root):
    """Advance in px per character of PixFont (scripts/pixfont.gd GLYPHS)."""
    src = open(os.path.join(root, "scripts/pixfont.gd"), encoding="utf-8").read()
    w = {" ": 3}
    for ch, rows in re.findall(r'^\t"(.)": "([.#|]+)"', src, re.M):
        w[ch] = max(len(r) for r in rows.split("|")) + 1
    return w


def text_width(s, widths):
    # Characters PixFont doesn't have are drawn by the CJK fallback font
    # (feature cjk_font_support, 12 px pixel fonts): count 12 px each.
    return sum(widths.get(ch, 12) for ch in s)


def placeholders(s):
    return sorted(PRINTF.findall(s.replace("%%", ""))), sorted(BRACE.findall(s)), sorted(TAG.findall(s))


# ------------------------------------------------------------- glossary ---
# docs/localization/glossary.csv: en,kind,<locale>...,note. A row's locale
# column is the fixed translation of the English term; kind "dnt" (do not
# translate) means the term stays as written in every language.

GLOSSARY = "docs/localization/glossary.csv"
NON_LATIN = {"zh", "ja", "ko", "ru", "uk", "el", "th"}   # language codes whose script isn't Latin


def load_glossary(root):
    path = os.path.join(root, GLOSSARY)
    if not os.path.exists(path):
        return []
    rows = list(csv.DictReader(open(path, encoding="utf-8")))
    for r in rows:
        r["en"] = r["en"].strip()
        dnt = r.get("kind") == "dnt"
        # dnt key names are case-sensitive (Space the key, not "space");
        # translated terms match any case (PALA, Pala)
        r["re"] = re.compile(r"(?<![A-Za-z])" + re.escape(r["en"]) + r"(?![A-Za-z])", 0 if dnt else re.I)
    # longest first, so "Paragon Protektor" claims its words before "Protektor"
    return sorted(rows, key=lambda r: -len(r["en"]))


def glossary_terms(msgid, glossary):
    """-> [row] whose English term is in msgid. A longer term masks the
    shorter ones inside it."""
    hits, text = [], msgid
    for r in glossary:
        if r["re"].search(text):
            hits.append(r)
            text = r["re"].sub(lambda m: "\0" * len(m.group(0)), text)
    return hits


def glossary_want(row, locale):
    """The text a translation must contain for this term, or None (no fixed
    translation for this locale yet)."""
    if row.get("kind") == "dnt":
        return row["en"]
    return (row.get(locale) or "").strip() or None


def glossary_problems(e, s, glossary, locale):
    out = []
    for r in glossary_terms(e["msgid"], glossary):
        want = glossary_want(r, locale)
        if want and want.lower() not in s.lower():
            out.append("glossary: %r should be %r" % (r["en"], want))
    return out


def non_latin(locale):
    return locale.split("_")[0] in NON_LATIN


_LATIN_WORD = re.compile(r"[A-Za-z][A-Za-z'\-]*[A-Za-z]")


def english_left(e, s, glossary, locale):
    """Words of the English source still in the translation. Non-Latin
    scripts: any Latin word of 2+ letters that isn't a placeholder, tag or
    dnt term. Latin scripts: a sentence left identical to the English."""
    if not non_latin(locale):
        return ["English left untranslated"] if s == e["msgid"] and len(e["msgid"].split()) > 2 else []
    keep = [r["en"] for r in glossary if r.get("kind") == "dnt"] + [
        glossary_want(r, locale) or "" for r in glossary]
    t = TAG.sub(" ", BRACE.sub(" ", PRINTF.sub(" ", s.replace("%%", ""))))
    for k in sorted(filter(None, keep), key=len, reverse=True):
        t = t.replace(k, " ")
    words = [w for w in _LATIN_WORD.findall(t)]
    return ["English left: %s" % " ".join(words)] if words else []


def cmd_glossary(root, locale_dir, args):
    """Where each glossary term is used, to review the list."""
    glossary = load_glossary(root)
    _, src = parse_po(os.path.join(locale_dir, "messages.pot"))
    uses = defaultdict(list)
    for e in src:
        for r in glossary_terms(e["msgid"], glossary):
            uses[r["en"]].append(e["msgid"])
    for r in sorted(glossary, key=lambda r: r["en"].lower()):
        ex = uses[r["en"]]
        print("%-32s %-9s %4d  %s" % (r["en"], r.get("kind", ""), len(ex), po_quote(ex[0])[:70] if ex else "(unused)"))
        if "-v" in args:
            for m in ex[1:]:
                print("%48s%s" % ("", po_quote(m)[:70]))


def cmd_check(root, locale_dir, only):
    widths = pixfont_widths(root)
    glossary = load_glossary(root)
    pot = os.path.join(locale_dir, "messages.pot")
    src_keys = {(e["ctx"], e["msgid"]) for e in parse_po(pot)[1]} if os.path.exists(pot) else None
    errors = 0
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import subset_fonts
    for path in locales(locale_dir):
        name = os.path.basename(path)[:-3]
        if only and name not in only:
            continue
        _, ents = parse_po(path)
        problems, warns = [], 0
        # CJK text is drawn by the subset font: a character it lacks is a box
        glyphs = None
        variant = subset_fonts.LOCALE_VARIANT.get(name)
        if variant:
            fp = os.path.join(root, "data", "fonts", "cjk_%s.json" % variant)
            glyphs = set(json.load(open(fp, encoding="utf-8"))["glyphs"]) if os.path.exists(fp) else set()
        for e in ents:
            if e["obsolete"]:
                continue
            if src_keys is not None and (e["ctx"], e["msgid"]) not in src_keys:
                warns += 1
            if not translated(e) or "fuzzy" in e["flags"]:
                continue
            where = e["refs"][0] if e["refs"] else "?"
            srcs = [e["msgid"]] + ([e["plural"]] if e["plural"] else [])
            for s in e["msgstr"]:
                if not s:
                    continue
                want = placeholders(srcs[0])
                if placeholders(s) != want and not any(placeholders(x) == placeholders(s) for x in srcs):
                    problems.append("%s: placeholders/tags differ: %s -> %s" % (where, po_quote(e["msgid"]), po_quote(s)))
                if glyphs is not None:
                    lack = sorted({c for c in s if ord(c) > 0x7E and str(ord(c)) not in glyphs})
                    if lack:
                        problems.append("%s: no glyph for %s in data/fonts/cjk_%s.json (run tools/subset_fonts.py): %s" % (where, "".join(lack), variant, po_quote(s)))
                if e["width"] and text_width(s, widths) > e["width"]:
                    problems.append("%s: %dpx, over its %dpx budget: %s" % (where, text_width(s, widths), e["width"], po_quote(s)))
                # a translator comment "glossary-ok" / "english-ok" accepts a
                # deliberate exception (a pun, a name spelled out in English)
                if "glossary-ok" not in e["comments"]:
                    for p in glossary_problems(e, s, glossary, name):
                        problems.append("%s: %s: %s -> %s" % (where, p, po_quote(e["msgid"]), po_quote(s)))
                if "english-ok" not in e["comments"]:
                    for p in english_left(e, s, glossary, name):
                        problems.append("%s: %s: %s" % (where, p, po_quote(s)))
        for p in problems:
            print("%s: %s" % (name, p))
        print("check %s: %d problems%s" % (name, len(problems), ", %d entries not in messages.pot (run update)" % warns if warns else ""))
        errors += len(problems)
    sys.exit(1 if errors else 0)


# ------------------------------------------------------------------ lint ---

LINT_OK = re.compile(r"#\s*l10n-ok\b")
# calls whose arguments aren't shown text (looked inside only for tr())
_TR_CALLS = {"tr", "atr", "tr_n", "atr_n"}


def _sink_args(toks, i, v, recv, args):
    """The argument token lists of a text sink call (as extract sees them)."""
    arg = lambda j: args[j] if j < len(args) else None
    if v == "say" and recv != "NpcTalk" and args:
        return [args[0]] if args[0] and args[0][0][1] == "[" else [arg(1)]
    if v == "ask":
        return [arg(0), arg(1)]
    if v in ("big_text", "ticker_text", "freeze_frame"):
        return [arg(0)]
    if v in LOCAL_SINKS:
        return [arg(j) for j in LOCAL_SINKS[v]]
    if v in ("label", "shadow_label") and recv == "Art":
        return [arg(0)]
    if v == "press_prompt" or (v in ("text", "press") and recv == "Prompts"):
        return [arg(0), arg(1)] if v == "text" else [arg(0)]
    if v in ("watch", "watch_press") and recv == "Prompts":
        return [arg(1), arg(2)] if v == "watch" else [arg(1)]
    if v == "make" and recv == "Menu":
        return [arg(1)]
    if v == "set_entries":
        return [arg(0)]
    if v == "draw_string":
        return [arg(2)]
    return []


def _bare_literals(expr):
    """(index, token) of the text literals in an expression that are not
    inside a call's arguments (a tr("..."), a Color("..."), a lookup)."""
    out, depth_call, stack = [], 0, []
    for i, t in enumerate(expr):
        k, v, _ = t
        if k == "op" and v in "([{":
            prev = expr[i - 1] if i else None
            call = v == "(" and prev is not None and prev[0] == "id" and prev[1] not in _KEYWORDS
            sub = v == "[" and prev is not None and (prev[0] in ("id", "str") or prev[1] in (")", "]")) and (prev[0] != "id" or prev[1] not in _KEYWORDS)
            stack.append(call or sub)
            depth_call += call or sub
        elif k == "op" and v in ")]}":
            if stack:
                depth_call -= stack.pop()
        elif k == "str" and depth_call == 0 and is_text(v):
            out.append((i, t))
    return out


def _lint_expr(expr, ref_line, rel, out, draw=False):
    if not expr:
        return
    for i, (k, v, ln) in _bare_literals(expr):
        prev = expr[i - 1][1] if i else ""
        nxt = expr[i + 1][1] if i + 1 < len(expr) else ""
        short = v if len(v) <= 40 else v[:37] + "..."
        if prev == "+" or nxt == "+":
            out.append((rel, ln, "concat", "text joined with + (%r): write one whole template, tr(\"... %%s ...\") %% [value]" % short))
        elif nxt == "%":
            out.append((rel, ln, "format", "%r is formatted before it is translated, so it never matches: tr(%r) %% ..." % (short, short)))
        elif draw:
            out.append((rel, ln, "draw", "draw_string doesn't translate: draw tr(%r)" % short))


def lint_gd(path, rel):
    src = open(path, encoding="utf-8").read()
    lines = src.split("\n")
    toks = tokenize(src)
    n, out = len(toks), []
    for i, (k, v, ln) in enumerate(toks):
        if k == "id" and v == "text" and i and toks[i - 1][1] == "." and i + 1 < n and toks[i + 1][1] == "=":
            j, expr = i + 2, []
            while j < n and toks[j][0] != "nl":
                expr.append(toks[j])
                j += 1
            _lint_expr(expr, ln, rel, out)
            continue
        if k != "id" or i + 1 >= n or toks[i + 1][1] != "(":
            continue
        recv = toks[i - 2][1] if i >= 2 and toks[i - 1][1] == "." else ""
        args, _ = split_args(toks, i + 1)
        if (v in _TR_CALLS and recv in ("", "TranslationServer")) or (v == "t" and recv == "Lang") or (v == "translate" and recv == "TranslationServer"):
            a0 = args[0] if args else []
            if any(t[0] == "op" and t[1] in ("+", "%") for t in a0) and any(t[0] == "str" and is_text(t[1]) for t in a0):
                out.append((rel, ln, "tr-built", "%s() of a built string never matches a msgid: translate the template, then fill it in" % v))
            continue
        for a in _sink_args(toks, i, v, recv, args):
            _lint_expr(a, ln, rel, out, draw=(v == "draw_string"))
    return [o for o in out if not LINT_OK.search(lines[o[1] - 1] if o[1] - 1 < len(lines) else "")]


def cmd_lint(root, locale_dir, strict):
    found = []
    for p in sorted(glob.glob(os.path.join(root, "scripts/*.gd"))):
        rel = os.path.relpath(p, root)
        if rel not in SKIP_SCRIPTS:
            found += lint_gd(p, rel)
    for rel, ln, kind, msg in sorted(set(found)):
        print("%s:%d: [%s] %s" % (rel, ln, kind, msg))
    print("lint: %d warning%s%s" % (len(found), "" if len(found) == 1 else "s",
          "" if found else " (silence one that is fine with '# l10n-ok' on its line)"))
    cmd_stats(root, locale_dir, False)
    if strict and found:
        sys.exit(1)


def main(argv):
    root, locale_dir, rest = ROOT, None, []
    i = 0
    while i < len(argv):
        if argv[i] in ("--root", "--locale-dir") and i + 1 < len(argv):
            if argv[i] == "--root":
                root = os.path.abspath(argv[i + 1])
            else:
                locale_dir = os.path.abspath(argv[i + 1])
            i += 2
            continue
        rest.append(argv[i])
        i += 1
    locale_dir = locale_dir or os.path.join(root, "locale")
    if not rest or rest[0] in ("-h", "--help"):
        sys.exit(__doc__)
    cmd, args = rest[0], rest[1:]
    if cmd == "extract":
        cmd_extract(root, locale_dir)
    elif cmd == "update":
        cmd_update(root, locale_dir)
    elif cmd == "stats":
        cmd_stats(root, locale_dir, "--areas" in args)
    elif cmd == "lint":
        cmd_lint(root, locale_dir, "--strict" in args)
    elif cmd == "glossary":
        cmd_glossary(root, locale_dir, args)
    elif cmd == "check":
        cmd_check(root, locale_dir, [a for a in args if not a.startswith("-")])
    else:
        sys.exit("unknown command %r\n%s" % (cmd, __doc__))


if __name__ == "__main__":
    main(sys.argv[1:])
