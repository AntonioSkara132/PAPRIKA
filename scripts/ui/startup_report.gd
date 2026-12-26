extends CanvasLayer
## A startup screen for phones, where there is no console: it says
## "Loading Paprika…" and the current stage as soon as Main starts. If an
## error is logged while the game starts, or the start takes longer than
## SLOW_SECONDS, it shows the error, the stage, the device and the last log
## lines. Copy puts the whole report on the clipboard, so it can be pasted
## into a message. The same lines also go to the file log (user://logs).
##
## It is an autoload, first in the list, so its logger also sees errors from
## GameState and from loading the main scene. On a desktop it removes itself
## unless the game runs with `-- --startup-report`.

const LAYER := 2000
const SLOW_SECONDS := 12.0
const KEEP_LINES := 60
const SHOW_LINES := 8
const INK := Color(0.07, 0.065, 0.12, 0.96)
const CREAM := Color("f7f1dd")
const GOLD := Color("f5c34c")
const RED := Color("ff7a6b")

var stage_name := "starting"
var finished := false
var _started_ms := 0
var _logger: StartupLogger
var _shown_errors := 0
var _loading: Label
var _panel: PanelContainer
var _text: Label

## Keeps the last log lines. Logger callbacks can come from any thread.
class StartupLogger extends Logger:
	var lines: PackedStringArray = []
	var errors := 0
	var first_error := ""
	var _mutex := Mutex.new()

	func _log_message(message: String, error: bool) -> void:
		_add(("stderr: " if error else "") + message.strip_edges())

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			_add("WARNING: %s (%s:%d)" % [rationale if not rationale.is_empty() else code, file.get_file(), line])
			return
		var kind := "SCRIPT ERROR" if error_type == ERROR_TYPE_SCRIPT else ("SHADER ERROR" if error_type == ERROR_TYPE_SHADER else "ERROR")
		var text := "%s: %s\n   at %s (%s:%d)" % [kind, rationale if not rationale.is_empty() else code, function, file, line]
		for backtrace in script_backtraces:
			if backtrace != null and not backtrace.is_empty():
				text += "\n" + backtrace.format(3, 3)
		_mutex.lock()
		errors += 1
		if first_error.is_empty():
			first_error = text
		_mutex.unlock()
		_add(text)

	func _add(text: String) -> void:
		_mutex.lock()
		lines.append(text)
		if lines.size() > KEEP_LINES:
			lines = lines.slice(lines.size() - KEEP_LINES)
		_mutex.unlock()

	func snapshot() -> Array:
		_mutex.lock()
		var copy := [lines.duplicate(), errors, first_error]
		_mutex.unlock()
		return copy

static func wanted() -> bool:
	return OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--startup-report")

func _init() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_started_ms = Time.get_ticks_msec()
	if wanted():
		_logger = StartupLogger.new()
		OS.add_logger(_logger)

func _ready() -> void:
	if _logger == null:
		queue_free()
		return
	var root := Control.new()
	root.size = Vector2(640, 360)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_loading = Label.new()
	_loading.position = Vector2(0, 160)
	_loading.size = Vector2(640, 40)
	_loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading.add_theme_font_size_override("font_size", 14)
	_loading.add_theme_color_override("font_color", CREAM)
	root.add_child(_loading)
	_panel = PanelContainer.new()
	_panel.position = Vector2(16, 12)
	_panel.size = Vector2(608, 336)
	var style := StyleBoxFlat.new()
	style.bg_color = INK
	style.border_color = RED
	style.set_border_width_all(1)
	style.set_content_margin_all(6)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.visible = false
	root.add_child(_panel)
	var box := VBoxContainer.new()
	_panel.add_child(box)
	var buttons := HBoxContainer.new()
	box.add_child(buttons)
	for pair: Array in [["Copy report", _copy], ["Hide", func() -> void: _panel.visible = false]]:
		var button := Button.new()
		button.text = pair[0]
		button.add_theme_font_size_override("font_size", 12)
		button.pressed.connect(pair[1])
		buttons.add_child(button)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_text.custom_minimum_size = Vector2(596, 0)
	_text.add_theme_font_size_override("font_size", 9)
	_text.add_theme_color_override("font_color", CREAM)
	box.add_child(_text)
	_refresh()

func _exit_tree() -> void:
	if _logger != null:
		OS.remove_logger(_logger)

## Main names each step before it runs it.
func stage(text: String) -> void:
	stage_name = text
	print("[startup %.1fs] %s" % [_elapsed(), text])
	_refresh()

## The game is up: the loading text goes; an error report stays open.
func finish() -> void:
	finished = true
	print("[startup %.1fs] ready" % _elapsed())
	_loading.visible = false
	_refresh()

func _process(_delta: float) -> void:
	if _logger != null:
		_refresh()

func _elapsed() -> float:
	return (Time.get_ticks_msec() - _started_ms) / 1000.0

func _refresh() -> void:
	if _loading == null:
		return
	if not finished:
		_loading.text = "Loading Paprika…  %s  (%.0f s)" % [stage_name, _elapsed()]
	var snap := _logger.snapshot()
	var errors: int = snap[1]
	var slow := not finished and _elapsed() > SLOW_SECONDS
	if errors > _shown_errors or (slow and not _panel.visible and _shown_errors == 0 and not _panel.has_meta("slow_shown")):
		if slow:
			_panel.set_meta("slow_shown", true)
		_shown_errors = errors
		_panel.visible = true
	if _panel.visible:
		var lines: PackedStringArray = snap[0]
		_text.text = _report(errors, String(snap[2]), lines.slice(maxi(0, lines.size() - SHOW_LINES)))

func _report(errors: int, first_error: String, lines: PackedStringArray) -> String:
	var head := "Paprika startup: %s after %.1f s, %d error(s)\n" % ["ready" if finished else "stuck at '%s'" % stage_name, _elapsed(), errors]
	head += "%s | %s | %s | %s | window %s\n" % [Engine.get_version_info()["string"], OS.get_name(), OS.get_model_name(), RenderingServer.get_video_adapter_name() + " " + RenderingServer.get_video_adapter_api_version(), str(DisplayServer.window_get_size())]
	if not first_error.is_empty():
		head += "First error:\n" + first_error + "\n"
	return head + "Last log lines:\n" + "\n".join(lines)

func _copy() -> void:
	var snap := _logger.snapshot()
	DisplayServer.clipboard_set(_report(snap[1], String(snap[2]), snap[0]))
	_loading.visible = true
	_loading.text = "Report copied to the clipboard."
	get_tree().create_timer(2.0, true, false, true).timeout.connect(func() -> void: _loading.visible = not finished)
