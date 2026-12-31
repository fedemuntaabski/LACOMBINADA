class_name VehicleCard
extends RefCounted
## La ficha de un vehículo: su foto, qué tiene de distinto y sus números en barras. La comparten la pantalla de
## elegir y la sala de espera.

const LABELS: Array[String] = ["VIDA", "BLINDAJE", "VELOCIDAD", "TANQUE"]
const MARGIN := 14.0
const BAR_STEP := 20.0
## Con poco lugar van más juntas.
const COMPACT_BAR_STEP := 18.0
## Cuánto de la partida entra en la foto, a lo alto.
const PHOTO_HEIGHT := 146.0


## `area` es toda la chapa. Con poco lugar no entran la descripción ni el nombre del arma: `compact`. Sin `with_vehicle`
## el lugar de la foto queda libre, para ponerle uno con el motor en marcha (LiveVehicle).
static func draw(item: CanvasItem, area: Rect2, vehicle: Vehicle, title: String, paint: Color, highlighted: bool, compact := false, with_vehicle := true) -> void:
	DrawUtil.plate(item, area, highlighted)
	var center := area.get_center().x
	var photo := photo_of(area, compact)
	DrawUtil.window(item, photo)
	# Todos a la misma escala: se ve cuál es más grande
	if with_vehicle:
		vehicle.draw_on(item, photo.get_center(), photo.size.y / PHOTO_HEIGHT, paint)
	var y := photo.end.y + (26.0 if compact else 30.0)
	DrawUtil.text_centered(item, Fonts.plate, center, y, title, 20 if compact else 28, GameHUD.AMBER if highlighted else GameHUD.BONE)
	if not compact:
		DrawUtil.text_centered(item, Fonts.regular, center, y + 21.0, vehicle.trait_text, 15, Screen.TEXT)
		y += 20.0
	y += 12.0
	_draw_bars(item, Rect2(area.position.x + MARGIN + 4.0, y, area.size.x - MARGIN * 2.0 - 8.0, 0), vehicle, compact)
	y += BAR_STEP * LABELS.size() + 5.0
	if not compact:
		var icon := GameHUD.ICON_SIZE * 2.0
		item.draw_texture_rect_region(HUDAtlas.TEXTURE, Rect2(area.position.x + MARGIN + 4.0, y, icon.x, icon.y), GameHUD.weapon_icon(vehicle.weapon))
		var text_x := area.position.x + MARGIN + icon.x + 14.0
		item.draw_string(Fonts.regular, Vector2(text_x, y + 14.0), "Sale con", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Screen.MUTED_TEXT)
		item.draw_string(Fonts.bold, Vector2(text_x, y + 32.0), Weapon.NAMES[vehicle.weapon], HORIZONTAL_ALIGNMENT_LEFT, area.end.x - text_x - 8.0, 15, GameHUD.BONE)


static func photo_of(area: Rect2, compact := false) -> Rect2:
	return Rect2(area.position + Vector2(MARGIN, MARGIN), Vector2(area.size.x - MARGIN * 2.0, area.size.y * (0.42 if compact else 0.34)))


static func _draw_bars(item: CanvasItem, area: Rect2, vehicle: Vehicle, compact: bool) -> void:
	var label_width := 58.0 if compact else 82.0
	var number_width := 38.0 if compact else 48.0
	var step := COMPACT_BAR_STEP if compact else BAR_STEP
	for i in LABELS.size():
		var y := area.position.y + i * step
		item.draw_string(Fonts.plate, Vector2(area.position.x, y + 13.0), LABELS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12 if compact else 16, Screen.TEXT)
		var bar := Rect2(area.position.x + label_width, y + 2.0, area.size.x - label_width - number_width, 12.0)
		DrawUtil.rect(item, bar, Color(0, 0, 0, 0.6))
		var ratio := clampf(_value(vehicle, i), 0.0, 1.0)
		if ratio > 0.0:
			var color := GameHUD.GREEN if ratio > 0.7 else GameHUD.AMBER if ratio > 0.45 else GameHUD.RED
			DrawUtil.rect(item, Rect2(bar.position + Vector2(1, 1), Vector2((bar.size.x - 2.0) * ratio, bar.size.y - 2.0)), color)
		# Rayitas cada diez por ciento, como un medidor
		for notch in range(1, 10):
			DrawUtil.rect(item, Rect2(bar.position.x + bar.size.x * notch / 10.0, bar.position.y, 1.0, bar.size.y), Color(0, 0, 0, 0.55))
		item.draw_string(Fonts.plate, Vector2(bar.end.x, y + 13.0), _number(vehicle, i), HORIZONTAL_ALIGNMENT_RIGHT, number_width,
				12 if compact else 16, GameHUD.BONE if ratio > 0.0 else Screen.MUTED_TEXT)


static func _value(vehicle: Vehicle, bar: int) -> float:
	match bar:
		0:
			return vehicle.health / Vehicle.TOP_HEALTH
		1:
			return vehicle.armor / Vehicle.TOP_ARMOR
		2:
			return vehicle.speed / Vehicle.TOP_SPEED
		_:
			return vehicle.tank / Vehicle.TOP_TANK


static func _number(vehicle: Vehicle, bar: int) -> String:
	match bar:
		0:
			return "%d" % roundi(vehicle.health)
		1:
			return "%d %%" % roundi(vehicle.armor * 100.0)
		2:
			return "%d" % roundi(vehicle.speed)
		_:
			return "%d L" % roundi(vehicle.tank)
