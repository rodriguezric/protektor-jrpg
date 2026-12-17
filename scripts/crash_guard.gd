class_name CrashGuard
extends Logger
## Catches script errors so the player never sits in front of a frozen screen.
##
## Godot keeps running after a GDScript error: only the function that hit it
## stops, and most of the time the game carries on fine. On the first script
## error this writes a crash report to user://logs/crash_<time>.txt (version,
## build, platform, error, backtrace) and shows a small notice at the top of
## the screen for a few seconds: that something went wrong, where the report
## is, and the script and line, so a player can pass it on. The notice never
## pauses the game or takes input (a blocking panel stopped a phone player
## who was playing fine, and its menu missed their taps). If something really
## is stuck, the pause menu still returns to the title. Later errors in the
## same session are appended to the same report without another notice.
##
## Everything else (warnings, engine errors) already goes to Godot's own
## rotating log, user://logs/godot.log (debug/file_logging in project.godot).
##
## Hard crashes: release builds skip most script checks, so some errors
## (calling a method on null, for one) end the process instead of reaching
## this logger. For those, a marker file (user://logs/session_running.txt) is
## written at launch and removed on a clean exit. If it is still there at the
## next launch, the last session crashed: a report is saved with the end of
## that session's log, and main.gd shows a short notice after the splash.
## No marker on web (closing the tab is never a clean exit) or in editor runs
## (the stop button kills the game); Android removes it while in background.
##
## Autotest runs (PK_TEST) don't show the notice or use the marker, unless
## PK_CRASH_UI=1.

const LOG_DIR := "user://logs/"
const KEEP_REPORTS := 10

const MARKER := LOG_DIR + "session_running.txt"

## Set at launch when the previous session ended in a hard crash: the report.
static var previous_crash := ""

var report_path := ""
var _shown := false
var _errors := 0
var _lock := Mutex.new()


static func install() -> void:
	OS.add_logger(CrashGuard.new())
	if _marker_enabled():
		_check_previous_session()
		session_started()


static func _marker_enabled() -> bool:
	if OS.has_feature("web") or OS.has_feature("editor"):
		return false
	return Build.dev_env("PK_TEST") == "" or Build.dev_env("PK_CRASH_UI") != ""


static func session_started() -> void:
	if not _marker_enabled():
		return
	DirAccess.make_dir_recursive_absolute(LOG_DIR)
	var f := FileAccess.open(MARKER, FileAccess.WRITE)
	if f:
		f.store_string("v%s (%s build), started %s\n" % [ProjectSettings.get_setting("application/config/version", "?"), Build.describe(), Time.get_datetime_string_from_system()])


static func session_ended() -> void:
	## A clean exit (or Android going to the background): no crash to report.
	if FileAccess.file_exists(MARKER):
		DirAccess.remove_absolute(MARKER)


static func _check_previous_session() -> void:
	if not FileAccess.file_exists(MARKER):
		return
	var info := FileAccess.get_file_as_string(MARKER).strip_edges()
	# Godot has already rotated the logs: the previous session's is the newest
	# godot<time>.log.
	var logs := Array(DirAccess.get_files_at(LOG_DIR)).filter(func(f): return f.begins_with("godot") and f != "godot.log")
	logs.sort()
	var tail := ""
	if not logs.is_empty():
		var lines := FileAccess.get_file_as_string(LOG_DIR + logs[-1]).split("\n")
		tail = "\n".join(lines.slice(maxi(0, lines.size() - 60)))
	_prune()
	previous_crash = LOG_DIR + "crash_%s.txt" % Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var f := FileAccess.open(previous_crash, FileAccess.WRITE)
	if f:
		f.store_string("Protektor: Children of the Void: the previous session ended without closing (hard crash).\n")
		f.store_string("That session: %s\n" % info)
		f.store_string("This launch: v%s (%s build), %s %s, %s\n\n" % [ProjectSettings.get_setting("application/config/version", "?"), Build.describe(), OS.get_name(), OS.get_version(), Time.get_datetime_string_from_system()])
		f.store_string("--- end of that session's log (%s) ---\n%s\n" % [logs[-1] if not logs.is_empty() else "none", tail])
	session_ended()


func _log_message(_message: String, _error: bool) -> void:
	pass


func _log_error(function: String, file: String, line: int, code: String, rationale: String,
		_editor_notify: bool, error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
	if error_type != ERROR_TYPE_SCRIPT:
		return
	var bt := ""
	for b in script_backtraces:
		bt += b.format() + "\n"
	var text := "%s%s\n  at %s (%s:%d)\n%s" % [code, (" - " + rationale) if rationale != "" else "", function, file, line, bt]
	# May be called from any thread: do the file and UI work on the main thread.
	_handle.call_deferred(text, "%s:%d" % [file.get_file(), line])


func _handle(text: String, where: String = "") -> void:
	_lock.lock()
	_errors += 1
	var first := report_path == ""
	if first:
		report_path = LOG_DIR + "crash_%s.txt" % Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	_lock.unlock()
	if first:
		CrashGuard._prune()
	_write(text, first)
	if not _shown and _ui_enabled():
		_shown = true
		_show_notice(where)


static func _ui_enabled() -> bool:
	return Build.dev_env("PK_TEST") == "" or Build.dev_env("PK_CRASH_UI") != ""


func _write(text: String, header: bool) -> void:
	DirAccess.make_dir_recursive_absolute(LOG_DIR)
	var f: FileAccess
	if header or not FileAccess.file_exists(report_path):
		f = FileAccess.open(report_path, FileAccess.WRITE)
		if f == null:
			return
		var v: Dictionary = Engine.get_version_info()
		f.store_string("Protektor: Children of the Void v%s (%s build)\n" % [ProjectSettings.get_setting("application/config/version", "?"), Build.describe()])
		f.store_string("Godot %s, %s %s, %s\n" % [v.get("string", "?"), OS.get_name(), OS.get_version(), Time.get_datetime_string_from_system()])
		f.store_string("Full log: %s\n\n" % ProjectSettings.get_setting("debug/file_logging/log_path", "user://logs/godot.log"))
	else:
		f = FileAccess.open(report_path, FileAccess.READ_WRITE)
		if f == null:
			return
		f.seek_end()
	f.store_string("--- error %d ---\n%s\n" % [_errors, text])


static func _prune() -> void:
	## Keep the newest KEEP_REPORTS - 1 old reports; this session adds one.
	var old := Array(DirAccess.get_files_at(LOG_DIR)).filter(func(f): return f.begins_with("crash_") and f.ends_with(".txt"))
	old.sort()
	while old.size() >= KEEP_REPORTS:
		DirAccess.remove_absolute(LOG_DIR + old.pop_front())


static func notice_previous(parent: Node) -> void:
	## After the splash: tell the player once that the last session crashed.
	if previous_crash == "":
		return
	previous_crash = ""
	var layer := CanvasLayer.new()
	layer.layer = 100
	parent.add_child(layer)
	var dim := ColorRect.new()
	dim.color = Pal.INK
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var head := Art.shadow_label("SORRY ABOUT THAT", Pal.EMBER, 2)
	head.position = Vector2(160 - Art.text_width("SORRY ABOUT THAT", 2) / 2.0, 40)
	layer.add_child(head)
	var lines := ["The game closed unexpectedly last time.",  # l10n
		"A report was saved in the game's logs folder.", "Progress up to your last save is safe."]
	for i in lines.size():
		var l := Art.label(lines[i], Pal.TEXT)
		l.position = Vector2(160 - Art.text_width(lines[i]) / 2.0, 68 + i * 11)
		layer.add_child(l)
	var m := Menu.make(layer, ["Continue"], Vector2(124, 116), Vector2(72, 17))
	m.cancellable = false
	await m.ask()
	layer.queue_free()


static func can_quit() -> bool:
	## Quitting makes sense on desktop and Android, not in a browser tab.
	return not OS.has_feature("web") and not OS.has_feature("ios")


## The notice under test, while it is up.
static var notice: Control

const NOTICE_SECS := 6.0


func _show_notice(where: String) -> void:
	## A strip at the top of the game picture; it fades by itself and lets
	## every click, tap and key through.
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	# Inside the game's own 320x180 viewport (the shell's SubViewport), not
	# the window root, so it is drawn at the game's scale.
	var host: Node = Game.main if is_instance_valid(Game.main) and Game.main.is_inside_tree() else tree.root
	host.add_child(layer)
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.position = Vector2(40, 3)
	box.size = Vector2(240, 30)
	layer.add_child(box)
	notice = box
	var bg := ColorRect.new()
	bg.color = Color(Pal.INK, 0.9)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.size = box.size
	box.add_child(bg)
	var rim := ColorRect.new()
	rim.color = Pal.EMBER
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rim.size = Vector2(box.size.x, 1)
	rim.position.y = box.size.y - 1
	box.add_child(rim)
	var report := "Details are in the browser console." if OS.has_feature("web") else "A report was saved in the logs folder."  # l10n
	var ver := "v%s  %s  %s" % [ProjectSettings.get_setting("application/config/version", "?"), Build.describe(), where]  # l10n-ok: version and build ids
	var lines := [["Something went wrong (the game carries on).", Pal.EMBER.lerp(Pal.WHITE, 0.3)], [report, Pal.TEXT],  # l10n
		[ver, Pal.TEXT_DIM]]
	for i in lines.size():
		var l := Art.label(lines[i][0], lines[i][1])
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.position = Vector2(120 - Art.text_width(lines[i][0]) / 2.0, 1 + i * 9)
		box.add_child(l)
	box.modulate.a = 0.0
	var tw := box.create_tween()
	tw.tween_property(box, "modulate:a", 1.0, 0.2)
	tw.tween_interval(NOTICE_SECS)
	tw.tween_property(box, "modulate:a", 0.0, 0.6)
	tw.tween_callback(layer.queue_free)
