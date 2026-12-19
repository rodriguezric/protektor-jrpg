class_name Lang
## The game's language (Options > Language), kept in Game.settings.language.
##
## English is the source language: the text is written in English in code and
## data, and the English text itself is the gettext msgid. Translations live in
## locale/<locale>.po, registered in project.godot. A string with no
## translation yet falls back to English, so a half-done locale never breaks
## anything. Labels translate their own text (auto-translate); other text goes
## through tr() where it is drawn.
##
##   en      English (the source)
##   zh_CN   Simplified Chinese, the first target language.
##   Languages are named in their own script. CJK text is drawn by the
##   fallback font behind PixFont (PixFont.build_cjk, set up in apply()).
##   The test languages only show when the game runs from the project with
##   the editor binary (the editor, godot --path ., autotests), never in an
##   exported build, debug or release; they also need locale/messages.pot. Both are
##   built from it at run time: every string tools/l10n.py extract found is
##   "translated", anything else shows as it is.
##   pseudo  each string as [like this~~~], about 35% longer, in ASCII so
##           PixFont can draw it: a clipped "]" means the box is too small for
##           a longer language. (Godot's own pseudolocalization isn't used: it
##           wraps every string that passes a Label, catalog or not, so text
##           translated in code and again by its Label came out wrapped twice.)
##   catalog each string as <like this>, its own length. Text on screen without
##           the brackets isn't in the catalog, so it can't be translated: text
##           built at run time, or a literal extract can't see.
##   cjk     each string as common hanzi, about as wide as Chinese would be:
##           no spaces, full-width punctuation, placeholders kept. Checks the
##           CJK font (no tofu boxes), line breaking between characters and
##           the 10px line in every box.
##   hangul  each string as hangul syllables between spaces, like Korean.
##
## The first launch picks the language from the OS (any zh_* -> zh_CN, else
## en). PK_LANG=<id> overrides it for a run from the project without touching settings.

const LANGS := ["en", "zh_CN"]
const NAMES := {"en": "English", "zh_CN": "简体中文", "pseudo": "Pseudo (test)", "catalog": "Catalog (test)",
	"cjk": "CJK (test)", "hangul": "Hangul (test)"}
const POT := "res://locale/messages.pot"
## locale codes the test languages run under (never real targets of this game)
const TEST_LOCALES := {"pseudo": "la", "catalog": "eo", "cjk": "ia", "hangul": "vo"}
static var _tests := {}


static func choices() -> Array:
	## The languages the Options row cycles through. Exports (debug ones too)
	## offer only the real languages.
	if not OS.has_feature("editor"):
		return LANGS
	return LANGS + (["pseudo", "catalog", "cjk", "hangul"] if FileAccess.file_exists(POT) else [])


static func detect() -> String:
	return "zh_CN" if OS.get_locale_language() == "zh" else "en"


static func clean_settings(s: Dictionary) -> void:
	## A missing, unknown or (in an export) test language becomes the
	## OS's language.
	if not s.has("language") or str(s.language) not in choices():
		s.language = detect()


static func current() -> String:
	var forced := Build.dev_env("PK_LANG")
	if forced in choices():
		return forced
	return str(Game.settings.get("language", "en"))


static func t(text: String, ctx: String = "") -> String:
	## tr() for static functions and classes that aren't Objects. Extracted
	## like tr(): pass a literal (or mark the table it comes from # l10n).
	return String(TranslationServer.translate(text, ctx))


static func raw(c: Node) -> Node:
	## A Label (or other Control) showing a name, a number or other text that
	## is never translated: it must not match a msgid by accident (a pilot
	## named "Stay") or get pseudo brackets.
	c.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return c


static func display_name(id: String) -> String:
	return NAMES.get(id, id)


static func apply() -> void:
	## Switches the locale; Labels on screen re-translate themselves at once.
	var id := current()
	if TEST_LOCALES.has(id):
		_load_test(id)
		TranslationServer.set_locale(TEST_LOCALES[id])
	else:
		TranslationServer.set_locale(id)
	# CJK glyphs come from the fallback font (also for the language names in
	# Options, whatever the language)
	if Art.font:
		Art.font.fallbacks = PixFont.cjk_fallbacks(id)
	# text built with Lang.t() and cached
	for key in ["pk_achievement_defs"]:
		if Engine.has_meta(key):
			Engine.remove_meta(key)
	print("[lang] %s (locale %s)" % [id, TranslationServer.get_locale()])


static func _load_test(id: String) -> void:
	## Builds a test language from the .pot (see above).
	if _tests.has(id):
		return
	var test_tr := Translation.new()
	test_tr.locale = TEST_LOCALES[id]
	var ctx := ""
	for line in FileAccess.get_file_as_string(POT).split("\n"):
		if line.begins_with("msgctxt "):
			ctx = line.substr(9, line.length() - 10).c_unescape()
		elif line.begins_with("msgid "):
			var msg := line.substr(7, line.length() - 8).c_unescape()
			if msg != "":
				test_tr.add_message(msg, _test_text(id, msg), ctx)
			ctx = ""
	_tests[id] = test_tr
	TranslationServer.add_translation(test_tr)


static func _test_text(id: String, msg: String) -> String:
	if id == "catalog":
		return "<" + msg + ">"
	if id == "cjk" or id == "hangul":
		return _cjk_text(msg, id == "hangul")
	return "[" + msg + "~".repeat(ceili(msg.length() * 0.35)) + "]"


const _CJK_PUNCT := {".": "。", ",": "，", "!": "！", "?": "？", ":": "：", ";": "；", "(": "（", ")": "）"}
static var _keep_re: RegEx


static func _cjk_text(msg: String, hangul: bool) -> String:
	## A word becomes about half its length in hanzi (Chinese is about as wide
	## as English in a 10px CJK font next to a 5px Latin one), or syllables
	## between spaces for hangul. Placeholders, {glyphs}, [tags], digits and
	## line breaks stay; punctuation goes full-width for hanzi.
	var data := PixFont.cjk_data()
	var pool: String = data.get("test_hangul" if hangul else "test_hanzi", "")
	if pool == "":
		return msg
	if _keep_re == null:
		_keep_re = RegEx.create_from_string("%%|%[-+ 0#]*\\d*(?:\\.\\d+)?[sdifxXc]|\\{[A-Za-z0-9_]*\\}|\\[/?[a-z_]+(?:=[^\\]]*)?\\]|\\.\\.\\.|[A-Za-z]+(?:'[A-Za-z]+)*|\\d+|\\s+|.")
	var out := ""
	for m in _keep_re.search_all(msg):
		var t := m.get_string()
		var c := t.unicode_at(0)
		if (c >= 65 and c <= 90) or (c >= 97 and c <= 122):
			var n := maxi(1, ceili(t.length() / (2.5 if hangul else 2.0)))
			var h := t.to_lower().hash()
			for k in n:
				out += pool[absi(h + k * 7919) % pool.length()]
		elif t.strip_edges() == "" and t != "\n" and not t.contains("\n"):
			if hangul:
				out += " "
		elif t == "...":
			out += "..." if hangul else "…"
		elif not hangul and _CJK_PUNCT.has(t):
			out += _CJK_PUNCT[t]
		else:
			out += t
	return out
