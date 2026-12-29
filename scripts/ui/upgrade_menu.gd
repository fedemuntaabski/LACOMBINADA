class_name UpgradeMenu
extends FadeIn
## Las tres tarjetas que aparecen al subir de nivel.

signal option_chosen(option: UpgradeOption)

const CARD_SIZE := Vector2(290, 210)
const CARD_SPACING := 26.0
const ICON_WINDOW := Rect2(16, 16, 112, 72)
const MAX_LINES := 2
## Desde cuánto más abajo sube cada tarjeta, y cuánto espera a la anterior (parte de la animación).
const RISE := 46.0
const STAGGER := 0.2
## Color de la tarjeta de una evolución.
const GOLD := Color(1.0, 0.8, 0.25)
## Color de las que tiene un solo vehículo.
const OWN_COLOR := Color(0.36, 0.86, 0.72)
const GRAY := Color(180 / 255.0, 180 / 255.0, 180 / 255.0)

## Segundos para elegir. Al terminarse queda la marcada. Jugando solo no hay apuro.
var time_left := INF

var _options: Array[UpgradeOption] = []
var _selected := 0
var _level := 0
## Cuántas especiales lleva el vehículo: entran pocas, y la tarjeta lo dice.
var _specials_taken := 0
## Van aparte para que los píxeles de los íconos queden nítidos.
var _icons := Control.new()


func _init() -> void:
	_icons.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icons.draw.connect(_draw_icons)
	add_child(_icons)
	hide()


func open(options: Array[UpgradeOption], new_level: int, specials_taken := 0) -> void:
	_options = options
	_specials_taken = specials_taken
	_level = new_level
	_selected = 0
	appear()
	_redraw()


func _process(delta: float) -> void:
	super(delta)
	if is_finite(time_left):
		# La animación se apaga sola al terminar, y con ella este reloj
		set_process(true)
		time_left -= delta
		if visible and time_left <= 0.0:
			choose_selected()
	_redraw()


func _redraw() -> void:
	queue_redraw()
	_icons.queue_redraw()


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


func choose_selected() -> void:
	_choose(_selected)


func _choose(index: int) -> void:
	hide()
	time_left = INF
	option_chosen.emit(_options[index])


func _corner(index: int) -> Vector2:
	var total := CARD_SIZE.x * _options.size() + CARD_SPACING * (_options.size() - 1)
	var late := index * STAGGER
	var rise := RISE * ease(1.0 - clampf((shown - late) / (1.0 - 2.0 * STAGGER), 0.0, 1.0), 3.0)
	return Vector2((1280.0 - total) / 2.0 + index * (CARD_SIZE.x + CARD_SPACING), 260.0 + rise)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.78))
	DrawUtil.text_centered(self, Fonts.impact, 643, 133, "¡SUBISTE DE NIVEL!", 50, Color.BLACK)
	DrawUtil.text_centered(self, Fonts.impact, 640, 130, "¡SUBISTE DE NIVEL!", 50, GameHUD.AMBER)
	DrawUtil.text_centered(self, Fonts.plate, 640, 178, "NIVEL %d" % _level, 26, GameHUD.BONE)
	if is_finite(time_left):
		DrawUtil.text_centered(self, Fonts.plate, 640, 530, "TODO EL EQUIPO ESTÁ ELIGIENDO · %d" % maxi(0, ceili(time_left)), 22, GameHUD.AMBER)
	DrawUtil.text_centered(self, Fonts.italic, 640, 214, "Elegí con ← → o A/D y ENTER, o directamente con 1, 2 y 3", 15, GRAY)
	for i in _options.size():
		_draw_card(i, _corner(i))


func _draw_icons() -> void:
	for i in _options.size():
		var area := ICON_WINDOW
		area.position += _corner(i)
		var region := _icon(_options[i])
		var icon_size := region.size * 4.0
		_icons.draw_texture_rect_region(HUDAtlas.TEXTURE, Rect2(area.get_center() - icon_size / 2.0, icon_size), region)


func _draw_card(index: int, corner: Vector2) -> void:
	var option := _options[index]
	var selected := index == _selected
	var card := Rect2(corner, CARD_SIZE)
	if selected:
		draw_rect(card.grow(5), GameHUD.AMBER)
	DrawUtil.plate(self, card, selected)
	DrawUtil.window(self, Rect2(corner + ICON_WINDOW.position, ICON_WINDOW.size))
	draw_string(Fonts.plate, corner + Vector2(CARD_SIZE.x - 40, 52), str(index + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 36,
			GameHUD.AMBER if selected else GRAY)
	var kind := "MEJORA DE ARMA"
	var color := Color(0.95, 0.45, 0.36)
	if option.is_evolution():
		kind = "EVOLUCIÓN"
		color = GOLD
		draw_rect(card.grow(-3), Color(GOLD, 0.14))
		draw_rect(card.grow(-3), GOLD, false, 4.0)
	elif option.is_own():
		kind = "SOLO " + Vehicle.owner_of(option.type).name
		color = OWN_COLOR
		draw_rect(card.grow(-3), Color(OWN_COLOR, 0.12))
		draw_rect(card.grow(-3), OWN_COLOR, false, 3.0)
	elif option.is_special():
		kind = "ESPECIAL"
		color = Color(0.82, 0.62, 1.0)
		draw_rect(card.grow(-3), Color(color, 0.8), false, 2.0)
	elif option.type == UpgradeOption.Type.NEW_WEAPON:
		kind = "ARMA NUEVA"
		color = GameHUD.AMBER
	elif option.is_vehicle_upgrade():
		kind = "VEHÍCULO"
		color = Color(0.5, 0.76, 0.95)
	draw_string(Fonts.plate, corner + Vector2(140, 84), kind, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, color)
	var text_width := CARD_SIZE.x - 36.0
	# "Arma: mejora" va en dos renglones
	var baseline := corner.y + 120.0
	for line in wrap_text(option.title, Fonts.plate, 20, text_width):
		_draw_shadowed(Fonts.plate, Vector2(corner.x + 18, baseline), line, 20, Color.WHITE)
		baseline += 25.0
	for line in wrap_text(option.description, Fonts.regular, 15, text_width):
		_draw_shadowed(Fonts.regular, Vector2(corner.x + 18, baseline), line, 15, GameHUD.BONE)
		baseline += 19.0
	if option.is_special() and option.is_vehicle_upgrade():
		draw_string(Fonts.plate, Vector2(corner.x + 18, card.end.y - 12.0), "OCUPA EL LUGAR %d DE %d" % [_specials_taken + 1, GameConfig.MAX_VEHICLE_SPECIALS],
				HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color)


func _draw_shadowed(font: Font, at: Vector2, text: String, font_size: int, color: Color) -> void:
	draw_string(font, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, 0.8))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


static func _icon(option: UpgradeOption) -> Rect2:
	if option.type == UpgradeOption.Type.NEW_WEAPON:
		return GameHUD.weapon_icon(option.weapon_type)
	if option.is_evolution():
		return Rect2(HUDAtlas.EVOLUTIONS.position + Vector2(option.weapon_type * GameHUD.ICON_SIZE.x, 0), GameHUD.ICON_SIZE)
	return special_icon(option.type, option.weapon_type if option.type == UpgradeOption.Type.WEAPON_SPECIAL else 0)


## Los íconos están en el orden de UpgradeOption.Type, sin el arma nueva. Las especiales de las armas y las propias de
## cada vehículo van en otras tiras.
static func special_icon(type: UpgradeOption.Type, weapon_type := 0) -> Rect2:
	if type == UpgradeOption.Type.WEAPON_SPECIAL:
		return Rect2(HUDAtlas.SPECIALS.position + Vector2(weapon_type * GameHUD.ICON_SIZE.x, 0), GameHUD.ICON_SIZE)
	if type >= UpgradeOption.Type.VEHICLE_TOOLBOX:
		return Rect2(HUDAtlas.OWN.position + Vector2((type - UpgradeOption.Type.VEHICLE_TOOLBOX) * GameHUD.ICON_SIZE.x, 0), GameHUD.ICON_SIZE)
	var index := type if type < UpgradeOption.Type.NEW_WEAPON else type - 1
	return Rect2(HUDAtlas.UPGRADES.position + Vector2(index * GameHUD.ICON_SIZE.x, 0), GameHUD.ICON_SIZE)


## Reparte el texto en `max_lines` renglones como mucho; lo que no entra termina en puntos suspensivos.
static func wrap_text(text: String, font: Font, font_size: int, max_width: float, max_lines := MAX_LINES) -> Array[String]:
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
	var truncated := lines.size() > max_lines
	lines = lines.slice(0, max_lines)
	for i in lines.size():
		var cut := truncated and i == lines.size() - 1
		if cut or font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > max_width:
			lines[i] = _ellipsize(lines[i], font, font_size, max_width)
	return lines


static func _ellipsize(line: String, font: Font, font_size: int, max_width: float) -> String:
	while not line.is_empty() and font.get_string_size(line + "...", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > max_width:
		line = line.left(-1)
	return line.strip_edges(false, true) + "..."
