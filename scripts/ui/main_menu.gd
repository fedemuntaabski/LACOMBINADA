class_name MainMenu
extends Screen
## Menú principal.

signal play_requested
signal team_requested
signal instructions_requested
signal options_requested
signal credits_requested
signal exit_requested

const BUTTON_SIZE := Vector2(300, 60)
const BUTTON_SPACING := 15.0

var _labels: Array[String] = ["Jugar", "Jugar en equipo", "Instrucciones", "Opciones", "Créditos", "Salir"]
var _hovered := -1


func _init() -> void:
	super()
	# Una página web no se puede cerrar desde el juego
	if OS.has_feature("web"):
		_labels.erase("Salir")
	else:
		# Las conexiones las hace el navegador
		_labels.erase("Jugar en equipo")


func handle_key(_key: Key) -> void:
	pass


func _button_rect(index: int) -> Rect2:
	var center := Vector2(SCREEN_SIZE.x / 2.0, SCREEN_SIZE.y / 2.0 - 60.0 + index * (BUTTON_SIZE.y + BUTTON_SPACING))
	return Rect2(center - BUTTON_SIZE / 2.0, BUTTON_SIZE)


func _button_at(point: Vector2) -> int:
	for i in _labels.size():
		if _button_rect(i).has_point(point):
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var hovered := _button_at(event.position)
		if hovered != _hovered:
			_hovered = hovered
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var pressed := _button_at(event.position)
		match _labels[pressed] if pressed >= 0 else "":
			"Jugar":
				play_requested.emit()
			"Jugar en equipo":
				team_requested.emit()
			"Instrucciones":
				instructions_requested.emit()
			"Opciones":
				options_requested.emit()
			"Créditos":
				credits_requested.emit()
			"Salir":
				exit_requested.emit()


func _draw() -> void:
	_draw_title("LA COMBINADA", 80, 140.0, 5.0)
	DrawUtil.text_centered(self, Fonts.bold_italic, SCREEN_SIZE.x / 2.0, 185.0, "~ Survivor Game ~", 22, TEXT)
	for i in _labels.size():
		DrawUtil.button(self, _button_rect(i), _labels[i].to_upper(), i == _hovered, 28)
