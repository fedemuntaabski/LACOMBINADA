class_name VehicleDetails
extends RefCounted
## Qué quiere decir el blindaje, cuánto dura el tanque y qué hace cada mejora propia de un vehículo. Los textos de las
## mejoras salen siempre de UpgradeOption.

## El golpe que se usa de ejemplo para explicar el blindaje.
const SAMPLE_HIT := 20.0
const MARGIN := 14.0
const INFO_WIDTH := 268.0
const CELL := Vector2(422, 66)
const COLUMN_GAP := 14.0
const ICON_WIDTH := 60.0
const TITLE_SIZE := 17
const TEXT_SIZE := 14
const TEXT_STEP := 17.0
## En la sala de espera va todo en una fila, con la letra más chica y un renglón más.
const COMPACT_ICON_WIDTH := 46.0
const COMPACT_TITLE_SIZE := 15
const COMPACT_TEXT_SIZE := 13
const COMPACT_TEXT_STEP := 15.0
const COMPACT_LINES := 3


## Una mejora, o lo que trae de fábrica, lista para dibujar.
class Entry:
	var icon: Rect2
	var title: String
	var text: String


static func armor_title(vehicle: Vehicle) -> String:
	return "BLINDAJE %d %%" % roundi(vehicle.armor * 100.0)


static func armor_text(vehicle: Vehicle) -> String:
	if vehicle.armor <= 0.0:
		return "No frena nada: un golpe de %d saca %d" % [SAMPLE_HIT, SAMPLE_HIT]
	var left := ("%.1f" % (SAMPLE_HIT * (1.0 - vehicle.armor))).trim_suffix(".0").replace(".", ",")
	return "La chapa frena parte de cada golpe: uno de %d te saca %s" % [SAMPLE_HIT, left]


static func tank_title(vehicle: Vehicle) -> String:
	return "TANQUE %d L" % roundi(vehicle.tank)


static func tank_text(vehicle: Vehicle) -> String:
	return "Lleno alcanza para andar %d segundos" % roundi(vehicle.fuel_range())


## Lo que ya tiene puesto al salir: una mejora, o que dispara más seguido. Null si no trae nada.
static func factory(vehicle: Vehicle) -> Entry:
	if vehicle.special != Vehicle.NO_SPECIAL:
		var built_in := upgrade(vehicle.special as UpgradeOption.Type)
		if vehicle.ram_repair > 0.0:
			built_in.text = "Atropellar de frente aplasta a los zombis: cada uno te cura %d de vida, hasta un tope" % vehicle.ram_repair
		return built_in
	if vehicle.fire_rate <= 1.0:
		return null
	var entry := Entry.new()
	entry.icon = GameHUD.weapon_icon(vehicle.weapon)
	entry.title = "Gatillo rápido"
	entry.text = "Todas las armas disparan un %d %% más rápido" % roundi((vehicle.fire_rate - 1.0) * 100.0)
	return entry


static func upgrade(type: UpgradeOption.Type) -> Entry:
	var texts: Array = UpgradeOption.OWN_SPECIALS[type] if type in UpgradeOption.OWN_SPECIALS else UpgradeOption.VEHICLE_SPECIALS[type]
	var entry := Entry.new()
	entry.icon = UpgradeMenu.special_icon(type)
	entry.title = texts[0]
	entry.text = texts[1]
	return entry


static func title_lines(entry: Entry, compact := false) -> Array[String]:
	return UpgradeMenu.wrap_text(entry.title, Fonts.plate, COMPACT_TITLE_SIZE if compact else TITLE_SIZE, _title_width(compact), 1)


static func text_lines(entry: Entry, compact := false) -> Array[String]:
	if compact:
		return UpgradeMenu.wrap_text(entry.text, Fonts.regular, COMPACT_TEXT_SIZE, _text_width(true), COMPACT_LINES)
	return UpgradeMenu.wrap_text(entry.text, Fonts.regular, TEXT_SIZE, _text_width(false))


static func info_lines(text: String, compact := false) -> Array[String]:
	if compact:
		return UpgradeMenu.wrap_text(text, Fonts.regular, COMPACT_TEXT_SIZE, _compact_width() - COLUMN_GAP, COMPACT_LINES)
	return UpgradeMenu.wrap_text(text, Fonts.regular, TEXT_SIZE, INFO_WIDTH - COLUMN_GAP)


static func _text_width(compact: bool) -> float:
	return _compact_width() - COMPACT_ICON_WIDTH - COLUMN_GAP if compact else CELL.x - ICON_WIDTH - COLUMN_GAP


## Al lado del título va el cartelito que dice si ya lo trae.
static func _title_width(compact: bool) -> float:
	return _text_width(compact) if compact else _text_width(false) - 120.0


## Lo que le toca a cada una de las cuatro columnas de la sala.
static func _compact_width() -> float:
	return (LobbyScreen.DETAILS.size.x - MARGIN * 2.0) / 4.0


## A la izquierda los números explicados; a la derecha lo que trae puesto y sus tres mejoras, de a dos.
static func draw(item: CanvasItem, area: Rect2, vehicle: Vehicle) -> void:
	DrawUtil.plate(item, area)
	var corner := area.position + Vector2(MARGIN + 4.0, MARGIN)
	_draw_info(item, corner + Vector2(0, 16), armor_title(vehicle), info_lines(armor_text(vehicle)))
	_draw_info(item, corner + Vector2(0, 92), tank_title(vehicle), info_lines(tank_text(vehicle)))
	DrawUtil.rect(item, Rect2(corner.x + INFO_WIDTH - 6.0, corner.y, 2.0, area.size.y - MARGIN * 2.0), Color(0, 0, 0, 0.45))
	corner.x += INFO_WIDTH + 8.0
	item.draw_string(Fonts.plate, corner + Vector2(0, 14), "LO QUE YA TRAE, Y LAS TRES MEJORAS QUE SOLO LE SALEN A ESTE AL SUBIR DE NIVEL", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, GameHUD.BONE)
	corner.y += 24.0
	var index := 0
	var built_in := factory(vehicle)
	if built_in != null:
		_draw_cell(item, corner, built_in, true)
		index = 1
	for type in vehicle.own:
		_draw_cell(item, corner + Vector2(index % 2, index / 2) * (CELL + Vector2(COLUMN_GAP, 0)), upgrade(type), false)
		index += 1


## En una fila: el blindaje y las tres mejoras propias.
static func draw_compact(item: CanvasItem, area: Rect2, vehicle: Vehicle) -> void:
	DrawUtil.plate(item, area)
	var width := _compact_width()
	var corner := area.position + Vector2(MARGIN, 11)
	_draw_text(item, corner + Vector2(4, 16), armor_title(vehicle), COMPACT_TITLE_SIZE, GameHUD.AMBER)
	_draw_lines(item, corner + Vector2(4, 33), info_lines(armor_text(vehicle), true), COMPACT_TEXT_SIZE, COMPACT_TEXT_STEP)
	for type in vehicle.own:
		corner.x += width
		var entry := upgrade(type)
		_draw_icon(item, Rect2(corner + Vector2(0, 4), Vector2(COMPACT_ICON_WIDTH - 8.0, 32)), entry.icon, 1.5)
		var text_at := corner + Vector2(COMPACT_ICON_WIDTH, 16)
		_draw_text(item, text_at, title_lines(entry, true)[0], COMPACT_TITLE_SIZE, UpgradeMenu.OWN_COLOR)
		_draw_lines(item, text_at + Vector2(0, 17), text_lines(entry, true), COMPACT_TEXT_SIZE, COMPACT_TEXT_STEP)


static func _draw_info(item: CanvasItem, at: Vector2, title: String, lines: Array[String]) -> void:
	_draw_text(item, at, title, 19, GameHUD.AMBER)
	_draw_lines(item, at + Vector2(0, 21), lines, TEXT_SIZE, TEXT_STEP)


static func _draw_cell(item: CanvasItem, corner: Vector2, entry: Entry, is_built_in: bool) -> void:
	_draw_icon(item, Rect2(corner + Vector2(0, 5), Vector2(ICON_WIDTH - 8.0, 46)), entry.icon, 2.0)
	var at := corner + Vector2(ICON_WIDTH, 18)
	var title := title_lines(entry)[0]
	_draw_text(item, at, title, TITLE_SIZE, GameHUD.AMBER if is_built_in else UpgradeMenu.OWN_COLOR)
	if is_built_in:
		var width := Fonts.plate.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE).x
		_draw_text(item, at + Vector2(width + 10.0, 0), "YA LO TRAE PUESTO", 13, Screen.MUTED_TEXT)
	_draw_lines(item, at + Vector2(0, 19), text_lines(entry), TEXT_SIZE, TEXT_STEP)


static func _draw_icon(item: CanvasItem, window: Rect2, region: Rect2, scale: float) -> void:
	DrawUtil.window(item, window)
	var size := region.size * scale
	item.draw_texture_rect_region(HUDAtlas.TEXTURE, Rect2(window.get_center() - size / 2.0, size), region)


static func _draw_lines(item: CanvasItem, at: Vector2, lines: Array[String], font_size: int, step: float) -> void:
	for line in lines:
		item.draw_string(Fonts.regular, at, line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Screen.TEXT)
		at.y += step


static func _draw_text(item: CanvasItem, at: Vector2, text: String, font_size: int, color: Color) -> void:
	item.draw_string(Fonts.plate, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, 0.8))
	item.draw_string(Fonts.plate, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
