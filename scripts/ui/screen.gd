class_name Screen
extends FadeIn
## Base de las pantallas que ocupan toda la ventana, con los colores que comparten. El fondo (Backdrop) va aparte.

signal back_requested

const SCREEN_SIZE := Vector2(1280, 720)
const BACKGROUND := Color(15 / 255.0, 10 / 255.0, 20 / 255.0)
const RED := Color(180 / 255.0, 30 / 255.0, 30 / 255.0)
const DARK_RED := Color(60 / 255.0, 10 / 255.0, 10 / 255.0)
const TEXT := Color(220 / 255.0, 220 / 255.0, 200 / 255.0)
const MUTED_TEXT := Color(150 / 255.0, 150 / 255.0, 130 / 255.0)


func _init() -> void:
	size = SCREEN_SIZE
	appear()


## Esc vuelve a la pantalla anterior.
func handle_key(key: Key) -> void:
	if key == KEY_ESCAPE:
		back_requested.emit()


## Se está escribiendo: las letras van a `write` y no son atajos.
func is_writing() -> bool:
	return false


func write(_letter: String) -> void:
	pass


## `dim` oscurece el fondo para que se lea lo que va encima.
func _draw_title(title: String, font_size: int, baseline: float, shadow: float, dim := 0.0) -> void:
	draw_rect(Rect2(Vector2.ZERO, SCREEN_SIZE), Color(BACKGROUND, dim))
	draw_texture_rect_region(HUDAtlas.TEXTURE, Rect2(Vector2.ZERO, SCREEN_SIZE), HUDAtlas.VIGNETTE.grow(-0.5), Color.BLACK)
	var center := SCREEN_SIZE.x / 2.0
	DrawUtil.text_centered(self, Fonts.impact, center + shadow, baseline + shadow, title, font_size, DARK_RED)
	DrawUtil.text_centered(self, Fonts.impact, center, baseline, title, font_size, RED)


## Un título con renglones abajo. Devuelve dónde sigue el texto.
func _draw_section(title: String, lines: Array[String], baseline: float) -> float:
	draw_string(Fonts.plate, Vector2(100, baseline), title.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, GameHUD.AMBER)
	baseline += 50.0
	for line in lines:
		draw_string(Fonts.regular, Vector2(120, baseline), "• " + line, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, TEXT)
		baseline += 35.0
	return baseline


func _draw_back_hint() -> void:
	DrawUtil.text_centered(self, Fonts.italic, SCREEN_SIZE.x / 2.0, SCREEN_SIZE.y - 40.0,
			"Presioná ESC para volver", 18, MUTED_TEXT)
