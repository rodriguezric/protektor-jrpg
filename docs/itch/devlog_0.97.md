# itch.io devlog: 简体中文 / Simplified Chinese (v0.97.0)

Ready to paste into itch's **New devlog** form. Covers `patchnotes.md` after
v0.91.2 (the last devlog): the localization work (v0.93.0 to v0.97.0), the
Instructor's monocle (v0.92.0) and the small fixes in between (v0.91.3,
v0.91.4, v0.92.1). Suggested type: **Update**. Suggested tags: update,
localization, chinese.

The Chinese paragraph in the body is itself an unreviewed AI draft, like the
game's translation. It uses the glossary terms (守护者：虚空之子, 选项, 语言).
Have a Chinese speaker look at it before posting if you can.

Screenshots: in `exports/patch_shots/0.97.0/` (alt text and captions in its
`shots.md`). Use `05_dialog_en_zh.png` (the same line in English and Chinese)
as the cover, then `01_title_zh.png`, `02_options_zh.png` and
`03_dialog_zh.png`.

Before uploading: export from master with the change that hides the test
languages in every build (`scripts/lang.gd`), so the Language row offers only
English and 简体中文.

---

## Title

    v0.97: 简体中文 — The Game Now Speaks Chinese

## Body

**Protektor: Children of the Void** can now be played in Simplified Chinese. Open **Options > Language** and pick **简体中文**. If your computer is set to Chinese, the game starts in Chinese on its own.

> **中文玩家请注意：** 《守护者：虚空之子》现已支持简体中文。在「选项 > 语言」中选择「简体中文」即可。本作的中文翻译由 AI 起草，尚未经过母语译者审校，可能有不自然或错误的地方。如果你发现任何问题，欢迎在评论区留言，我们会逐一修正。感谢游玩！

### A Chinese translation, start to finish

- **Everything is translated.** All 2,096 lines of the game: the menus, the prologue and the Academy, every conversation, the pilots' comms during missions, the TV broadcasts, the workshop, the star map, achievements and the ending.
- **A pixel font for Chinese.** Chinese text is drawn in a crisp pixel font (Fusion Pixel by TakWolf) sized to sit on the same rows as the game's hand-drawn English letters, so every menu and dialog box keeps its spacing. English looks exactly the same as before.
- **Line breaks that read right.** Text now wraps between characters, keeps 。and ，off the start of a line, and the dialog typewriter pauses on Chinese punctuation the way it pauses on English.
- **Switch any time.** Changing the language takes effect at once, with no restart, and it's saved with your settings.

### About the translation

The Chinese was drafted with AI (Claude), not by a professional translator. To keep it consistent, it works from a glossary of the game's names and terms (the pilots, the planets, the bosses, the Protektor itself) and a style guide with a voice for each character: Pala quiet and careful, Hiro fast and competitive, Midas soft and stammering, the Instructor cold and official. Every line was checked for missing characters, broken names and text that doesn't fit its box.

It still needs a native speaker's eye, and that review comes next. If you read Chinese and something sounds wrong, stiff or just odd, please tell us in the comments. Every report helps.

### Also in this update

- **The Instructor's monocle.** The Instructor traded their glasses for a gold-rimmed monocle on a little chain.
- **Glasses that look like glasses.** Mrs. Okafor and the TV weather forecaster now have proper frames instead of two lines and some dots.
- **An easier-to-spot bracelet.** Juno and Tomas's ribbon bracelet is a brighter blue and stands out from your sleeve in every outfit.
- **Markers in the right place.** A marker pointing at the step in front of a desk or console now sits over the middle of it.

### What's next

A native review of the Chinese, starting with the first fifteen minutes of the game, and an in-game note that tells Chinese players the translation is still a work in progress.

Thanks for playing!
