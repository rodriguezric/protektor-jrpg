# Localization

How text in Protektor gets translated, and the few rules that keep it
translatable without slowing feature work. The first target language is
Simplified Chinese (`zh_CN`).

## The model

- **Write English, in code and data, as usual.** The English text itself is the
  gettext msgid. There are no string keys and no string tables to edit.
- **Translations live in `locale/<locale>.po`** (registered in project.godot).
  A string with no translation shows in English, so a half-done locale never
  breaks anything.
- **Text is translated where it is shown (the sinks):**
  - Labels translate their own `.text` (auto-translate). That covers
    `Art.label`, `Menu` entries, and option values from tables.
  - `Dialog.say/ask` and `Story.say/ask` (story lines, questions, choices),
    `NpcTalk`, mission comms (`_comms` / `pilot_call`) and `TvStage.say`
    translate each line before wrapping it.
  - `Prompts.text/press/watch` translate the template before the button
    glyphs go in.
  - `draw_string`, and anything else that isn't a Label, needs an explicit
    `tr()`.
- **`tools/l10n.py extract`** finds the English (see its docstring):
  - literals passed to sinks and `tr()`;
  - tables marked `# l10n`;
  - every text literal in the story and TV scripts;
  - the display fields of `data/*.json`.

  Each entry carries its speaker and, where the box is fixed, a width budget.

## Fonts and line breaking

- PixFont draws ASCII. CJK characters come from the fallback font behind it:
  Fusion Pixel Font 10px (SIL OFL 1.1), subset into `data/fonts/` by
  `tools/subset_fonts.py` (see `data/fonts/README.md`). Its hanzi are 9x9 and
  sit on PixFont's 10px line, so no layout changes its line pitch for Chinese.
- **Wrap with `Art.wrap(text, width)`**, never with `split(" ")`. It breaks at
  spaces, or between any two CJK characters. Closing punctuation (。，！）)
  never starts a line, and opening punctuation never ends one. Autowrap
  Labels already break CJK correctly.
- Measure translated text with `Art.raw_width()`. `Art.text_width()`
  translates first, for English text.

## Rules for new code

1. **Never assemble a sentence.** No `"Hi " + name`, no `"%s's door. " + clause`.
   Write each sentence whole. If the wording depends on a condition, pick
   between whole sentences:
   ```gdscript
   var line := "You knock on %s's door. Nobody answers. They're probably in the Commons."
   if away:
       line = "You knock on %s's door. Nobody answers. Nobody has answered for a while."
   await s.say("", tr(line) % tr(name), "", {"raw": true})
   ```
   Other languages put the name, the number and the clauses in different places.
2. **Translate the template, then fill it in:** `tr("LEVEL %02d") % n`, never
   `tr("LEVEL %02d" % n)` and never `"LEVEL %02d" % n` handed to a sink. Once
   the string is formatted, it no longer matches any msgid.
   - A sink that translates (`say`) can't translate an already-formatted line.
     Pass `{"raw": true}` so it isn't translated twice.
   - Static functions use `Lang.t()` in place of `tr()`.
3. **Translate data names where they are shown:** `tr(Data.CAST[id].name)`,
   `Lang.t(info.name)`. Translate before `to_upper()`. `tr(variable)` is fine
   when the variable holds text that extract finds (a marked table, a data
   field).
4. **Keep ids out of translated text.** Compare ids, not display strings.
   Labels that show a name, a number or the version are `Lang.raw(...)`, so a
   pilot named "Stay" is never translated.
5. **Tables of labels get a `# l10n` marker** on their first line:
   - `# l10n: name, desc` takes only those keys of a table of records.
   - On a `func` line it covers the whole body.
   - Plain lowercase words in a marked table are taken as ids and skipped.
6. **Measure what is shown.** `Art.text_width(text)` measures the translated
   text, so centring follows the language. Don't hard-code widths for English.

## Checking your work

- `python3 tools/l10n.py lint` warns about patterns that break translation:
  - **concat:** a literal joined with `+` in a sink or `.text = ...`;
  - **format:** a literal formatted with `%` before it is translated;
  - **tr-built:** `tr()` of a built string;
  - **draw:** a bare literal in `draw_string`.

  It runs in the verify step of feature and bugfix work (warnings only). It
  ends with `stats`, so you can see how many strings a change adds. A warning
  that is fine (a symbol like `"x%d"`, a channel number, dev-only text) is
  silenced with `# l10n-ok: why` on its line. `--strict` exits 1 on any
  warning.
- **Debug test languages** (Options > Language, debug runs only; or
  `PK_LANG=pseudo|catalog`):
  - **Catalog** shows every known string as `<text>`. Anything on screen
    without brackets can't be translated.
  - **Pseudo** shows each string as `[text~~~]`, about 35% longer. A clipped
    `]` means the box is too small for a longer language.
  - **CJK** shows each string as hanzi about as wide as Chinese, with no
    spaces and full-width punctuation. **Hangul** shows syllables between
    spaces. Use these to check the font (no tofu boxes), line breaking and
    box sizes.
- `PK_TEST=uiscreens` films 25 UI screens. Run it under either test language.

## A translation pass

Don't regenerate the catalog on every feature. When it's time to translate:

```sh
python3 tools/l10n.py extract   # English from code and data -> locale/messages.pot
python3 tools/l10n.py update    # merge into every locale/*.po
# ... fill the empty and fuzzy entries (feature translation_pipeline drafts them) ...
python3 tools/subset_fonts.py   # add the new characters to the CJK font
python3 tools/l10n.py check     # placeholders, tags, width budgets, missing glyphs
python3 tools/l10n.py stats --areas
```

`update` works like msgmerge:

- New strings come in empty.
- A string whose English changed becomes **fuzzy**, keeping its old
  translation as a hint. Godot shows a fuzzy entry in English until someone
  confirms it.
- Strings no longer used are kept as obsolete `#~` entries, so they come back
  if the text returns.
