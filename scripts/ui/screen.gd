class_name Screen
extends Control
## Base de las pantallas que ocupan toda la ventana, con los colores que comparten.

signal back_requested

const SCREEN_SIZE := Vector2(1280, 720)
const BACKGROUND := Color(15 / 255.0, 10 / 255.0, 20 / 255.0)
const RED := Color(180 / 255.0, 30 / 255.0, 30 / 255.0)
const DARK_RED := Color(60 / 255.0, 10 / 255.0, 10 / 255.0)
const TEXT := Color(220 / 255.0, 220 / 255.0, 200 / 255.0)
const MUTED_TEXT := Color(150 / 255.0, 150 / 255.0, 130 / 255.0)


func _init() -> void:
	size = SCREEN_SIZE


## Esc vuelve a la pantalla anterior.
func handle_key(key: Key) -> void:
	if key == KEY_ESCAPE:
		back_requested.emit()


func _draw_title(title: String, font_size: int, baseline: float, shadow: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, SCREEN_SIZE), BACKGROUND)
	var center := SCREEN_SIZE.x / 2.0
	DrawUtil.text_centered(self, Fonts.impact, center + shadow, baseline + shadow, title, font_size, DARK_RED)
	DrawUtil.text_centered(self, Fonts.impact, center, baseline, title, font_size, RED)


func _draw_back_hint() -> void:
	DrawUtil.text_centered(self, Fonts.italic, SCREEN_SIZE.x / 2.0, SCREEN_SIZE.y - 40.0,
			"Presiona ESC para volver", 18, MUTED_TEXT)
