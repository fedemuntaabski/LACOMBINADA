class_name DebugConsole
extends Control
## Consola de comandos (F1).

const MAX_HISTORY := 100
const VISIBLE_LINES := 20
const LINE_HEIGHT := 16.0
const PADDING := 10.0
const GREEN := Color(0, 1, 0)
const ERROR := Color(1, 100 / 255.0, 100 / 255.0)

var _input := ""
var _history: Array[String] = []
var _history_index := -1
## Lo más nuevo primero: [texto, color].
var _messages: Array[Array] = []
## Nombre -> [descripción, función que recibe los argumentos].
var _commands := {}
var _candidates: Array[String] = []
var _candidate_index := -1


func _init() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	register("help", "Lista todos los comandos disponibles", _print_help)
	register("clear", "Limpia la consola", func(_args: PackedStringArray) -> void: _messages.clear())
	print_line("Debug System Initialized")
	print_line("Press F3 to toggle debug overlay")
	print_line("Press F1 to open console")
	print_line("Type 'help' for available commands")


func register(command: String, description: String, action: Callable) -> void:
	_commands[command] = [description, action]


func print_line(text: String, color := GREEN) -> void:
	_messages.push_front([text, color])
	if _messages.size() > MAX_HISTORY:
		_messages.pop_back()
	queue_redraw()


func toggle() -> void:
	visible = not visible
	_input = ""
	_history_index = -1
	_reset_candidates()
	queue_redraw()


func handle_event(event: InputEventKey) -> void:
	match event.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			_execute()
		KEY_BACKSPACE:
			_input = _input.left(-1)
			_reset_candidates()
		KEY_TAB:
			_autocomplete()
		KEY_UP:
			_browse_history(1)
		KEY_DOWN:
			_browse_history(-1)
		KEY_ESCAPE:
			toggle()
		_:
			if event.unicode >= 32:
				_input += char(event.unicode)
				_reset_candidates()
	queue_redraw()


func _execute() -> void:
	var parts := _input.strip_edges().split(" ", false)
	if parts.is_empty():
		return
	_history.push_front(_input.strip_edges())
	if _history.size() > MAX_HISTORY:
		_history.pop_back()
	print_line("> " + _history[0], Color.WHITE)
	var command := parts[0].to_lower()
	if _commands.has(command):
		_commands[command][1].call(parts.slice(1))
	else:
		print_line("Unknown command: " + command, ERROR)
		print_line("Type 'help' for available commands")
	_input = ""
	_history_index = -1
	_reset_candidates()


func _print_help(_args: PackedStringArray) -> void:
	print_line("Available commands:")
	for command in _command_names():
		print_line("  %s - %s" % [command, _commands[command][0]])


func _command_names() -> Array[String]:
	var names: Array[String] = []
	names.assign(_commands.keys())
	names.sort()
	return names


func _autocomplete() -> void:
	if _candidate_index == -1:
		_candidates = _command_names().filter(func(command: String) -> bool:
			return command.begins_with(_input.strip_edges().to_lower()))
	if not _candidates.is_empty():
		_candidate_index = (_candidate_index + 1) % _candidates.size()
		_input = _candidates[_candidate_index]


func _reset_candidates() -> void:
	_candidate_index = -1
	_candidates.clear()


func _browse_history(direction: int) -> void:
	_history_index = clampi(_history_index + direction, -1, _history.size() - 1)
	_input = _history[_history_index] if _history_index >= 0 else ""
	_reset_candidates()


func _draw() -> void:
	var height := (VISIBLE_LINES + 2) * LINE_HEIGHT + PADDING * 2.0
	var panel := Rect2(0, size.y - height, size.x, height)
	draw_rect(panel, Color(0, 0, 0, 0.78))
	draw_rect(panel, GREEN, false, 1.0)
	var y := size.y - PADDING
	draw_string(Fonts.mono, Vector2(PADDING, y), "> %s_" % _input, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
	y -= LINE_HEIGHT * 2.0
	for message in _messages.slice(0, VISIBLE_LINES):
		draw_string(Fonts.mono, Vector2(PADDING, y), message[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, message[1])
		y -= LINE_HEIGHT
