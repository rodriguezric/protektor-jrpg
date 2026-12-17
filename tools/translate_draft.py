#!/usr/bin/env python3
"""Draft a locale's missing translations with Claude.

Usage (from the project root):
    python3 tools/translate_draft.py zh_CN               # draft every empty and fuzzy entry
    python3 tools/translate_draft.py zh_CN --dry-run     # show the batches, call nothing
    python3 tools/translate_draft.py zh_CN --max-batches 1 --only 'scripts/story_home*'

Options:
    --backend auto|api|claude  api: the Anthropic Python SDK (pip install anthropic;
                               `ant auth login` or ANTHROPIC_API_KEY). claude: the
                               Claude Code CLI (`claude -p`), on its own login.
                               auto (default): api if the SDK is installed, else claude.
    --model M                  default claude-opus-5-5
    --effort E                 low|medium|high|xhigh|max (default high)
    --batch N                  strings per request (default 40)
    --jobs N                   requests in flight at once (default 4)
    --max-batches N            stop after N batches (a trial run)
    --only GLOB                only entries whose first source reference matches
    --recheck                  also redraft translated entries that fail today's checks
                               (after a glossary change, or a character the font lacks)
    --no-subset                don't rebuild the CJK font subset afterwards

What it does. It fills only the entries that need work: empty ones, and
fuzzy ones (their English changed since they were translated: the old
English and old translation go along as a hint). So a pass costs only what
changed since the last one. Entries are batched by their source file in
line order, so a conversation or a screen is translated together, with the
already translated lines of the same file sent as context. Every request
carries docs/localization/style.md and glossary.csv, and each string its
speaker / mood / width budget from the extract comments.

Each draft is checked like `l10n.py check` does (placeholders and tags,
glossary terms, English left behind, width budget, and for CJK that the
pixel font has every character). A failed one is sent
back once with the problems listed; if it still fails it is written but
marked fuzzy, so the game keeps showing English for it and the next run
tries again. Drafts get a "# draft: <model> <date>" translator comment;
remove it when a person has reviewed the line. The .po is saved after
every batch, so an interrupted run loses nothing. At the end the CJK font
subset is rebuilt (tools/subset_fonts.py) so every drafted character has
a glyph. Then run `python3 tools/l10n.py check <locale>`.
"""
import argparse, datetime, fnmatch, json, os, shutil, subprocess, sys, tempfile, threading
from concurrent.futures import ThreadPoolExecutor, as_completed

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import l10n  # noqa: E402

ROOT = l10n.ROOT
LANGUAGE_NAMES = {"zh_CN": "Simplified Chinese (zh-Hans, mainland China)", "zh_TW": "Traditional Chinese (Taiwan)",
                  "ko": "Korean", "ja": "Japanese", "ru": "Russian", "es": "Spanish", "pt_BR": "Brazilian Portuguese",
                  "de": "German", "fr": "French", "it": "Italian"}
SCHEMA = {
    "type": "object",
    "properties": {"items": {"type": "array", "items": {
        "type": "object",
        "properties": {"id": {"type": "integer"}, "text": {"type": "string"}},
        "required": ["id", "text"], "additionalProperties": False}}},
    "required": ["items"], "additionalProperties": False,
}
CONTEXT_LINES = 12   # already translated lines of the same file sent along


def system_prompt(locale, glossary):
    lang = LANGUAGE_NAMES.get(locale, locale)
    style = open(os.path.join(ROOT, "docs/localization/style.md"), encoding="utf-8").read()
    rows = ["| English | kind | %s | note |" % locale, "|---|---|---|---|"]
    for r in sorted(glossary, key=lambda r: r["en"].lower()):
        want = l10n.glossary_want(r, locale) or "(no fixed term yet)"
        rows.append("| %s | %s | %s | %s |" % (r["en"], r.get("kind", ""), want, r.get("note", "").replace("|", "/")))
    return (
        "You translate the text of a video game from English into %s.\n\n"
        "You get a JSON list of strings from one part of the game, in the order they appear. Each has an id, "
        "the English (`en`), where it is used (`where`, a source file:line), and may have: `note` (who speaks, "
        "their mood, what kind of line it is), `max_px` and `max_chars` (the box it must fit; a CJK character "
        "is about 12 px), `terms` (glossary terms in this string and the translation that must appear), "
        "`old_en` and `old_translation` (this string was translated before its English changed: reuse what "
        "still fits) and `problems` (your earlier draft failed these checks: fix them). `context` lists lines "
        "near them that are already translated: match their wording and voice.\n\n"
        "Return every id exactly once, with the translation in `text`. Translate each string whole; don't merge "
        "or split them. Output only the translation, with no notes or alternatives.\n\n"
        "# Style guide\n\n%s\n\n# Glossary\n\n%s\n" % (lang, style, "\n".join(rows)))


def item_for(i, e, locale, glossary, problems=None):
    it = {"id": i, "en": e["msgid"], "where": e["refs"][0] if e["refs"] else "?"}
    notes = [n for n in e["notes"]]
    if notes:
        it["note"] = "; ".join(notes)
    if e.get("width"):
        it["max_px"] = e["width"]
        it["max_chars"] = e["width"] // 12 if l10n.non_latin(locale) else None
        if it["max_chars"] is None:
            del it["max_chars"]
    terms = {r["en"]: l10n.glossary_want(r, locale) for r in l10n.glossary_terms(e["msgid"], glossary)
             if l10n.glossary_want(r, locale)}
    if terms:
        it["terms"] = terms
    if "fuzzy" in e["flags"] and l10n.translated(e):
        it["old_en"] = e.get("prev") or ""
        it["old_translation"] = e["msgstr"][0]
    elif problems and l10n.translated(e):   # --recheck: same English, the draft broke a rule
        it["old_translation"] = e["msgstr"][0]
    if problems:
        it["problems"] = problems
    return it


def problems_of(e, s, locale, glossary, widths, chars=None):
    out = []
    if not s.strip():
        return ["empty"]
    if chars is not None:
        lack = sorted({c for c in s if ord(c) > 0x7E and c not in chars})
        if lack:
            out.append("the game's pixel font has no %s: use a more common word" % "".join(lack))
    if l10n.placeholders(s) != l10n.placeholders(e["msgid"]):
        out.append("placeholders/tags must be exactly %s" % (l10n.placeholders(e["msgid"]),))
    if s.count("\n") != e["msgid"].count("\n"):
        out.append("keep the %d line break(s) of the English" % e["msgid"].count("\n"))
    out += l10n.glossary_problems(e, s, glossary, locale)
    out += l10n.english_left(e, s, glossary, locale)
    if e.get("width") and l10n.text_width(s, widths) > e["width"]:
        out.append("%d px, over the %d px box: shorten it" % (l10n.text_width(s, widths), e["width"]))
    return out


def ref_key(e):
    """(source file, position): the file of the entry's first reference, and
    its place in the catalog, which extract writes in source order."""
    r = e["refs"][0] if e["refs"] else "?"
    return (r.split(":")[0], e["_pos"])


def batches_of(todo, size, max_chars=5000):
    """Group entries by source file in line order, then cut into batches."""
    key = ref_key
    count = {}
    for e in todo:
        count[key(e)[0]] = count.get(key(e)[0], 0) + 1
    # files with only a few strings to do (menus, mission names) share
    # batches with the rest of their folder instead of a request each
    group = {f: (f if n >= size // 3 else os.path.dirname(f) + "/*") for f, n in count.items()}
    by_file = {}
    for e in sorted(todo, key=lambda e: (group[key(e)[0]],) + key(e)):
        by_file.setdefault(group[key(e)[0]], []).append(e)
    out = []
    for f, ents in by_file.items():
        cur, chars = [], 0
        for e in ents:
            if cur and (len(cur) >= size or chars + len(e["msgid"]) > max_chars):
                out.append((f, cur))
                cur, chars = [], 0
            cur.append(e)
            chars += len(e["msgid"])
        if cur:
            out.append((f, cur))
    return out


def context_for(f, batch, done_by_file):
    lines = [ref_key(e)[1] for e in batch]
    mid = sum(lines) / len(lines) if lines else 0
    near = sorted(done_by_file.get(f, []), key=lambda p: abs(p[0] - mid))[:CONTEXT_LINES]
    return [{"en": e["msgid"], "translation": e["msgstr"][0]} for _, e in sorted(near, key=lambda p: p[0])]


# ------------------------------------------------------------- backends ---

def call_api(model, effort, system, user):
    import anthropic
    client = anthropic.Anthropic()
    resp = client.beta.messages.create(
        model=model, max_tokens=16000,
        betas=["server-side-fallback-2026-07-01"], fallbacks="default",
        output_config={"effort": effort, "format": {"type": "json_schema", "schema": SCHEMA}},
        system=[{"type": "text", "text": system, "cache_control": {"type": "ephemeral"}}],
        messages=[{"role": "user", "content": user}])
    if resp.stop_reason == "refusal":
        raise RuntimeError("the model declined this batch (%s)" % (resp.stop_details,))
    if resp.stop_reason == "max_tokens":
        raise RuntimeError("the reply was cut off at max_tokens; use a smaller --batch")
    return json.loads(next(b.text for b in resp.content if b.type == "text"))


def call_claude(model, effort, system, user):
    exe = shutil.which("claude")
    if not exe:
        raise RuntimeError("no `claude` on PATH; install Claude Code or use --backend api")
    with tempfile.TemporaryDirectory(prefix="pk_draft_") as cwd:   # away from the project's settings
        p = subprocess.run(
            [exe, "-p", "--model", model, "--effort", effort, "--tools", "", "--strict-mcp-config",
             "--no-session-persistence", "--system-prompt", system,
             "--output-format", "json", "--json-schema", json.dumps(SCHEMA)],
            input=user, capture_output=True, text=True, cwd=cwd, timeout=900)
    if p.returncode != 0:
        raise RuntimeError("claude -p failed (%d): %s" % (p.returncode, (p.stderr or p.stdout)[-500:]))
    out = json.loads(p.stdout)
    if out.get("is_error"):
        raise RuntimeError("claude -p: %s" % out.get("result"))
    data = out.get("structured_output")
    return data if data is not None else json.loads(out["result"])


def backend(name):
    if name == "auto":
        try:
            import anthropic  # noqa: F401
            name = "api"
        except ImportError:
            name = "claude"
    return name, {"api": call_api, "claude": call_claude}[name]


# ----------------------------------------------------------------- main ---

def main(argv):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("locale")
    ap.add_argument("--backend", default="auto", choices=["auto", "api", "claude"])
    ap.add_argument("--model", default="claude-opus-5-5")
    ap.add_argument("--effort", default="high", choices=["low", "medium", "high", "xhigh", "max"])
    ap.add_argument("--batch", type=int, default=40)
    ap.add_argument("--jobs", type=int, default=4)
    ap.add_argument("--max-batches", type=int, default=0)
    ap.add_argument("--only", default="")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--recheck", action="store_true")
    ap.add_argument("--no-subset", action="store_true")
    a = ap.parse_args(argv)

    path = os.path.join(ROOT, "locale", a.locale + ".po")
    if not os.path.exists(path):
        sys.exit("no %s: add the locale first (copy the header of zh_CN.po, then `l10n.py update`)" % os.path.relpath(path, ROOT))
    header, ents = l10n.parse_po(path)
    for n, e in enumerate(ents):
        e["_pos"] = n
    comments = l10n._po_comments(path)
    glossary = l10n.load_glossary(ROOT)
    widths = l10n.pixfont_widths(ROOT)
    import subset_fonts
    chars = subset_fonts.font_chars(a.locale)   # what the CJK font can draw

    first_problems = {}
    for e in ents:
        if a.recheck and not e["obsolete"] and l10n.translated(e) and "fuzzy" not in e["flags"]:
            p = problems_of(e, e["msgstr"][0], a.locale, glossary, widths, chars)
            if p:
                first_problems[id(e)] = p
    todo = [e for e in ents if not e["obsolete"] and not e.get("plural")
            and (not l10n.translated(e) or "fuzzy" in e["flags"] or id(e) in first_problems)
            and (not a.only or fnmatch.fnmatch(e["refs"][0] if e["refs"] else "", a.only))]
    done_by_file = {}
    for e in ents:
        if not e["obsolete"] and l10n.translated(e) and "fuzzy" not in e["flags"] and e["refs"] and id(e) not in first_problems:
            f, ln = ref_key(e)
            done_by_file.setdefault(f, []).append((ln, e))
    batches = batches_of(todo, a.batch)
    if a.max_batches:
        batches = batches[:a.max_batches]
    system = system_prompt(a.locale, glossary)
    print("%s: %d entries to draft in %d batches (%d chars of English)" %
          (a.locale, sum(len(b) for _, b in batches), len(batches), sum(len(e["msgid"]) for _, b in batches for e in b)))
    if a.dry_run:
        for f, b in batches:
            print("  %-40s %3d strings" % (f, len(b)))
        print("system prompt: %d chars" % len(system))
        return
    if not batches:
        return
    bname, call = backend(a.backend)
    print("backend: %s, model %s, effort %s" % (bname, a.model, a.effort))
    stamp = "draft: %s %s" % (a.model, datetime.date.today().isoformat())
    lock = threading.Lock()
    tally = {"ok": 0, "fuzzy": 0, "failed_batches": 0}

    def run(f, batch, problems=None):
        problems = problems or {i: first_problems[id(e)] for i, e in enumerate(batch) if id(e) in first_problems}
        items = [item_for(i, e, a.locale, glossary, problems.get(i)) for i, e in enumerate(batch)]
        user = json.dumps({"file": f, "context": context_for(f, batch, done_by_file), "strings": items},
                          ensure_ascii=False, indent=1)
        got = {it["id"]: it["text"] for it in call(a.model, a.effort, system, user).get("items", [])}
        return {i: got.get(i, "") for i in range(len(batch))}

    def work(f, batch):
        texts = run(f, batch)
        bad = {i: problems_of(e, texts[i], a.locale, glossary, widths, chars) for i, e in enumerate(batch)}
        bad = {i: p for i, p in bad.items() if p}
        if bad:   # one retry for the drafts that failed, with what was wrong
            sub = [batch[i] for i in sorted(bad)]
            remap = {j: i for j, i in enumerate(sorted(bad))}
            again = run(f, sub, {j: bad[i] for j, i in remap.items()})
            for j, i in remap.items():
                if again[j].strip():
                    texts[i] = again[j]
            bad = {i: problems_of(batch[i], texts[i], a.locale, glossary, widths, chars) for i in bad}
            bad = {i: p for i, p in bad.items() if p}
        return texts, bad

    def apply(batch, texts, bad):
        for i, e in enumerate(batch):
            s = texts[i]
            if not s.strip():
                continue
            e["msgstr"] = [s]
            e["comments"] = [c for c in e["comments"] if not c.startswith("draft:") and not c.startswith("draft-check:")]
            e["comments"].append(stamp)
            e["flags"] = [x for x in e["flags"] if x != "fuzzy"]
            e["prev"] = None
            if i in bad:
                e["flags"].append("fuzzy")
                e["comments"].append("draft-check: " + "; ".join(bad[i]))
                tally["fuzzy"] += 1
            else:
                tally["ok"] += 1
                f, ln = ref_key(e)
                done_by_file.setdefault(f, []).append((ln, e))

    with ThreadPoolExecutor(max_workers=max(1, a.jobs)) as pool:
        futs = {pool.submit(work, f, b): (n, f, b) for n, (f, b) in enumerate(batches)}
        for fut in as_completed(futs):
            n, f, b = futs[fut]
            try:
                texts, bad = fut.result()
            except Exception as ex:   # one bad batch doesn't stop the run; its entries stay as they were
                with lock:
                    tally["failed_batches"] += 1
                print("  [%d/%d] %s: FAILED: %s" % (n + 1, len(batches), f, ex), flush=True)
                continue
            with lock:
                apply(b, texts, bad)
                l10n.write_po(path, header, comments, ents)
            print("  [%d/%d] %s: %d drafted%s" % (n + 1, len(batches), f, len(b),
                  ", %d left fuzzy" % len(bad) if bad else ""), flush=True)

    print("%s: %d drafted, %d left fuzzy (see their '# draft-check:' comments), %d batches failed" %
          (a.locale, tally["ok"], tally["fuzzy"], tally["failed_batches"]))
    if not a.no_subset and a.locale in subset_fonts.LOCALE_VARIANT:
        subprocess.run([sys.executable, os.path.join(ROOT, "tools", "subset_fonts.py")], cwd=ROOT, check=False)
    print("next: python3 tools/l10n.py check %s" % a.locale)
    if tally["failed_batches"]:
        sys.exit(1)


if __name__ == "__main__":
    main(sys.argv[1:])
