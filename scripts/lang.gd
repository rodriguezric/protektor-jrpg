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
##   zh_CN   Simplified Chinese, the first target language. Its name shows as
##           "Chinese (S)" until the CJK font lands (PixFont is ASCII only).
##   pseudo  debug builds only: Godot's pseudolocalization (settings under
##           internationalization/pseudolocalization in project.godot) wraps
##           every translated string as [_like this_], a little longer, in
##           ASCII so PixFont can draw it. Text shown without brackets never
##           went through translation; a clipped "]" means the box is too small.
##
## The first launch picks the language from the OS (any zh_* -> zh_CN, else
## en). PK_LANG=<id> overrides it for a debug run without touching settings.

const LANGS := ["en", "zh_CN"]
const NAMES := {"en": "English", "zh_CN": "Chinese (S)", "pseudo": "Pseudo (test)"}


static func choices() -> Array:
	## The languages the Options row cycles through.
	return LANGS + (["pseudo"] if OS.is_debug_build() else [])


static func detect() -> String:
	return "zh_CN" if OS.get_locale_language() == "zh" else "en"


static func clean_settings(s: Dictionary) -> void:
	## A missing, unknown or (in a release build) pseudo language becomes the
	## OS's language.
	if not s.has("language") or str(s.language) not in choices():
		s.language = detect()


static func current() -> String:
	var forced := Build.dev_env("PK_LANG")
	if forced in choices():
		return forced
	return str(Game.settings.get("language", "en"))


static func display_name(id: String) -> String:
	return NAMES.get(id, id)


static func apply() -> void:
	## Switches the locale; Labels on screen re-translate themselves at once.
	var id := current()
	var pseudo := id == "pseudo"
	if TranslationServer.pseudolocalization_enabled != pseudo:
		TranslationServer.pseudolocalization_enabled = pseudo
		TranslationServer.reload_pseudolocalization()
	TranslationServer.set_locale("en" if pseudo else id)
	print("[lang] %s (locale %s)" % [id, TranslationServer.get_locale()])
