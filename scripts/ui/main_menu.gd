class_name MainMenu
extends Screen
## Menú principal.

signal play_requested
signal instructions_requested
signal options_requested
signal exit_requested

const BUTTON_SIZE := Vector2(300, 60)
const BUTTON_SPACING := 15.0

var _labels: Array[String] = ["Jugar", "Instrucciones", "Opciones", "Salir"]
var _hovered := -1


func _init() -> void:
	super()
	# Una página web no se puede cerrar desde el juego
	if OS.has_feature("web"):
		_labels.pop_back()


func handle_key(_key: Key) -> void:
	pass


func _button_rect(index: int) -> Rect2:
	var center := Vector2(SCREEN_SIZE.x / 2.0, SCREEN_SIZE.y / 2.0 - 40.0 + index * (BUTTON_SIZE.y + BUTTON_SPACING))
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
		match _button_at(event.position):
			0:
				play_requested.emit()
			1:
				instructions_requested.emit()
			2:
				options_requested.emit()
			3:
				exit_requested.emit()


func _draw() -> void:
	_draw_title("LA COMBINADA", 80, 140.0, 5.0)
	DrawUtil.text_centered(self, Fonts.bold_italic, SCREEN_SIZE.x / 2.0, 185.0, "~ Survivor Game ~", 22, MUTED_TEXT)
	for i in _labels.size():
		_draw_button(_button_rect(i), _labels[i], i == _hovered)


func _draw_button(rect: Rect2, label: String, hovered: bool) -> void:
	DrawUtil.round_rect(self, Rect2(rect.position + Vector2(4, 4), rect.size), 6, Color.from_rgba8(10, 5, 10, 150))
	DrawUtil.round_rect(self, rect, 6, Color.from_rgba8(70, 50, 50) if hovered else Color.from_rgba8(40, 35, 45),
			Color.from_rgba8(150, 60, 60) if hovered else Color.from_rgba8(100, 40, 40), 3)
	DrawUtil.round_rect(self, rect.grow(-3), 4, Color.TRANSPARENT, Color.from_rgba8(80, 70, 80, 100), 3)
	var center := rect.get_center()
	DrawUtil.text_centered(self, Fonts.black, center.x + 2, center.y + 10, label, 24, Color.from_rgba8(20, 10, 10))
	DrawUtil.text_centered(self, Fonts.black, center.x, center.y + 8, label, 24, Color.from_rgba8(255, 220, 200) if hovered else TEXT)
