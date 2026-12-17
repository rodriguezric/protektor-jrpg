# Translation style guide

This guide is for anyone translating *Protektor: Children of the Void*, people and
`tools/translate_draft.py` alike. The drafting tool sends this whole file to the
model with every batch, so keep it short and concrete.

## The game

The game is a story-driven sci-fi JRPG about children drafted to pilot giant
mechs (Protektors) that guard colony worlds. The tone is quiet, restrained and
sad, with warmth between the kids. The adults and the program talk in calm
propaganda. Nothing is graphic, and the horror lives in what people don't say.
Missions are short arcade defence: shield, gun and threat waves.

Translate for players aged about 13 and up. Write natural, modern speech, not
literary prose and not internet slang.

## Rules for every language

- **Meaning over form.** Rewrite a sentence if a literal translation sounds
  translated. Keep the length close to the English. Boxes are small (320×180
  pixels), and many strings carry a width budget in pixels.
- **Keep every placeholder and tag exactly**: `%s`, `%d`, `%02d`, `%%`,
  `{accept}`-style names and `[b]`, `[color=...]` BBCode. You may move them
  within the sentence, but don't translate or drop them.
- **Keep `\n` line breaks** where the English has them, because they separate
  menu rows and stacked labels.
- **Use the glossary terms** (`glossary.csv`) every time the English term
  appears. Leave the `dnt` rows (key names, store and studio names) in
  English.
- **ALL CAPS** English (HUD labels, signs, boss names, the roster) is just
  emphasis. In Chinese or Korean, use the normal glossary form. Don't add
  quotation marks or brackets to stand in for the capitals.
- **Thought lines** are shown in parentheses by the game, so don't add your
  own.
- **Ellipses and trailing dashes** show hesitation and interruptions. Keep
  them; in Chinese use `……` and `——`.
- **Choices** (strings noted "a choice") are what the player says or does.
  Keep them short, because they sit in a 280 px box.
- **"(Say nothing)"-style stage directions** keep their parentheses.
- **The player character** has no fixed gender. Use wording that doesn't
  reveal one: avoid 他/她 for the player in Chinese, and avoid gendered
  forms in other languages.

## Voices

| Speaker | Voice |
|---|---|
| **Narrator** | Second person ("You step out of the pod."), present tense, plain and observant, with short sentences. Never explains feelings. In Chinese use 你; in Korean, plain written narration (`-다`), no honorifics. |
| **Pala** | A pilot and the player's closest friend. Quiet, perceptive and grown-up too soon. Speaks in complete, careful sentences, then cuts to the point. Suspects the program and says so in a low voice. Korean: casual speech (`반말`) with the player. |
| **Hiro** | A pilot and the top scorer. Fast, bright and competitive, and loves the link a little too much. Short punchy lines and exclamations in battle; later lines go flat and hollow as the program takes him over. Korean: casual (`반말`). |
| **Midas** | A pilot. Gentle and frightened, and talks about home and Mom. Trails off and stammers ("I-I'm here."). Keep the stammer. Korean: casual and soft. |
| **The player** | Few words, sincere. The player's thoughts (shown in brackets) are short fragments. |
| **Instructor / system** | The program's voice. Calm, clinical, bureaucratic euphemism ("Side effects are normal."). Formal register: Chinese uses a neutral official tone with no 您 overload; Korean uses `합니다`-style formal speech. |
| **Mother / father / parent** | Warm and tired, saying less than they feel. Everyday home speech. Korean: the parents speak casually to the child. |
| **Other recruits** | Ordinary kids, informal. |
| **TV shows** | Parody: an overwrought soap opera (Veronica, Brick Steele), a cooking show, a kids' cartoon and propaganda ads. Lean into the genre's clichés in the target language. |

## UI text

- Use the terms the platform's games already use for menus (Chinese:
  选项 / 继续 / 返回 / 退出; Korean: 옵션 / 계속 / 뒤로 / 종료).
- Buttons and labels have no final punctuation, the same as the English.
- Achievement names are short titles and their descriptions are imperative
  ("Escape with Pala.").

## Chinese (zh_CN)

Use Simplified Chinese with full-width punctuation (，。！？：；「」), except
around placeholders and inside the English `dnt` terms. Use 「」 for quoted
speech inside a line, unless the English line itself is wrapped in quotes, in
which case use “”. Use Arabic numerals.

## Korean (ko)

Put spaces between words (띄어쓰기) as normal. Use half-width punctuation.
Speech levels are set per voice above.
