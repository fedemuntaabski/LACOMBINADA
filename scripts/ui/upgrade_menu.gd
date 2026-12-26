class_name UpgradeMenu
extends Control
## Las tres tarjetas que aparecen al subir de nivel.

signal option_chosen(option: UpgradeOption)

const ICONS := preload("res://assets/img/upgrade_icons.png")
const ICON_FRAME := 144.0
const ICON_SIZE := 48.0
const CARD_SIZE := Vector2(280, 150)
const CARD_SPACING := 30.0
const MAX_LINES := 2
const GOLD := Color(1.0, 215 / 255.0, 0.0)
const GRAY := Color(180 / 255.0, 180 / 255.0, 180 / 255.0)

var _options: Array[UpgradeOption] = []
var _selected := 0
var _level := 0


func _init() -> void:
	hide()


func open(options: Array[UpgradeOption], new_level: int) -> void:
	_options = options
	_level = new_level
	_selected = 0
	show()
	queue_redraw()


func handle_key(key: Key) -> void:
	match key:
		KEY_LEFT, KEY_A:
			_selected = maxi(0, _selected - 1)
		KEY_RIGHT, KEY_D:
			_selected = mini(_options.size() - 1, _selected + 1)
		KEY_ENTER, KEY_SPACE:
			_choose(_selected)
		KEY_1, KEY_2, KEY_3:
			_choose(key - KEY_1)
	queue_redraw()


func _choose(index: int) -> void:
	hide()
	option_chosen.emit(_options[index])


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color.from_rgba8(0, 0, 0, 220))
	DrawUtil.text_centered(self, Fonts.bold, 642, 102, "¡SUBISTE DE NIVEL!", 36, Color.BLACK)
	DrawUtil.text_centered(self, Fonts.bold, 640, 100, "¡SUBISTE DE NIVEL!", 36, GOLD)
	DrawUtil.text_centered(self, Fonts.bold, 640, 140, "Nivel %d" % _level, 24, Color.WHITE)
	DrawUtil.text_centered(self, Fonts.italic, 640, 170, "Usa ← → o A/D para navegar, ENTER o 1-2-3 para seleccionar", 14, GRAY)
	var total := CARD_SIZE.x * _options.size() + CARD_SPACING * (_options.size() - 1)
	for i in _options.size():
		_draw_card(i, Vector2((1280.0 - total) / 2.0 + i * (CARD_SIZE.x + CARD_SPACING), (720.0 - CARD_SIZE.y) / 2.0))


func _draw_card(index: int, corner: Vector2) -> void:
	var option := _options[index]
	var selected := index == _selected
	DrawUtil.round_rect(self, Rect2(corner, CARD_SIZE), 7.5, Color.from_rgba8(60, 60, 80) if selected else Color.from_rgba8(40, 40, 50),
			GOLD if selected else Color.from_rgba8(100, 100, 120), 1)
	if selected:
		DrawUtil.round_rect(self, Rect2(corner, CARD_SIZE).grow(1), 7.5, Color.TRANSPARENT, GOLD, 1)
	draw_string(Fonts.bold, corner + Vector2(10, 25), "[%d]" % (index + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, GOLD if selected else GRAY)
	draw_texture_rect_region(ICONS, Rect2(corner + Vector2(CARD_SIZE.x - ICON_SIZE - 10, 8), Vector2(ICON_SIZE, ICON_SIZE)),
			Rect2(_icon_index(option) * ICON_FRAME, 0, ICON_FRAME, ICON_FRAME))
	var center := corner.x + CARD_SIZE.x / 2.0
	var max_width := CARD_SIZE.x - 20.0
	var title := option.title
	if Fonts.bold.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x > max_width:
		title = _ellipsize(title, Fonts.bold, 18, max_width)
	DrawUtil.text_centered(self, Fonts.bold, center, corner.y + 75, title, 18, Color.WHITE)
	var baseline := corner.y + 100
	for line in wrap_text(option.description, Fonts.regular, 14, max_width):
		DrawUtil.text_centered(self, Fonts.regular, center, baseline, line, 14, GRAY)
		baseline += 18
	var kind := "⚔ Mejora de Arma"
	var color := Color.from_rgba8(255, 100, 100)
	if option.type == UpgradeOption.Type.NEW_WEAPON:
		kind = "★ Nueva Arma"
		color = GOLD
	elif option.is_vehicle_upgrade():
		kind = "🚗 Mejora de Vehículo"
		color = Color.from_rgba8(100, 200, 255)
	DrawUtil.text_centered(self, Fonts.italic, center, corner.y + CARD_SIZE.y - 15, kind, 12, color)


## En la tira van primero los íconos de las mejoras y después los de las armas.
func _icon_index(option: UpgradeOption) -> int:
	if option.type == UpgradeOption.Type.NEW_WEAPON:
		return UpgradeOption.Type.size() - 1 + option.weapon_type
	return option.type if option.type < UpgradeOption.Type.NEW_WEAPON else option.type - 1


## Reparte el texto en dos renglones como mucho; lo que no entra termina en puntos suspensivos.
static func wrap_text(text: String, font: Font, font_size: int, max_width: float) -> Array[String]:
	var lines: Array[String] = []
	var line := ""
	for word in text.split(" "):
		var longer := word if line.is_empty() else line + " " + word
		if line.is_empty() or font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= max_width:
			line = longer
		else:
			lines.append(line)
			line = word
	lines.append(line)
	var truncated := lines.size() > MAX_LINES
	lines = lines.slice(0, MAX_LINES)
	for i in lines.size():
		var cut := truncated and i == lines.size() - 1
		if cut or font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > max_width:
			lines[i] = _ellipsize(lines[i], font, font_size, max_width)
	return lines


static func _ellipsize(line: String, font: Font, font_size: int, max_width: float) -> String:
	while not line.is_empty() and font.get_string_size(line + "...", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > max_width:
		line = line.left(-1)
	return line.strip_edges(false, true) + "..."
