class_name VehicleScreen
extends Screen
## Elegir con qué salir a jugar.

signal chosen

const CARD := Vector2(272, 372)
const GAP := 20.0
const TOP := 174.0
const PLAY_BUTTON := Rect2(490, 590, 300, 62)

var _selected := Settings.vehicle
var _is_over_play := false


func handle_key(key: Key) -> void:
	match key:
		KEY_ESCAPE:
			back_requested.emit()
		KEY_LEFT, KEY_A:
			_select(posmod(_selected - 1, Vehicle.ALL.size()))
		KEY_RIGHT, KEY_D:
			_select((_selected + 1) % Vehicle.ALL.size())
		KEY_1, KEY_2, KEY_3, KEY_4:
			_select(key - KEY_1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_play()


func _select(index: int) -> void:
	_selected = index
	queue_redraw()


func _play() -> void:
	if Settings.vehicle != _selected:
		Settings.vehicle = _selected
		Settings.save_to()
	chosen.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _is_over_play != PLAY_BUTTON.has_point(event.position):
			_is_over_play = not _is_over_play
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if PLAY_BUTTON.has_point(event.position):
			_play()
			return
		for i in Vehicle.ALL.size():
			if _card_rect(i).has_point(event.position):
				# Un segundo clic en el elegido ya sale a jugar
				if i == _selected and event.double_click:
					_play()
				else:
					_select(i)


func _card_rect(index: int) -> Rect2:
	var width := CARD.x * Vehicle.ALL.size() + GAP * (Vehicle.ALL.size() - 1)
	return Rect2(Vector2((SCREEN_SIZE.x - width) / 2.0 + index * (CARD.x + GAP), TOP), CARD)


func _draw() -> void:
	_draw_title("¿CON QUÉ SALÍS?", 60, 112.0, 4.0, 0.6)
	DrawUtil.text_centered(self, Fonts.plate, SCREEN_SIZE.x / 2.0, 152.0, "Cada uno maneja distinto y arranca con otra arma", 20, TEXT)
	for i in Vehicle.ALL.size():
		var vehicle := Vehicle.ALL[i]
		VehicleCard.draw(self, _card_rect(i), vehicle, vehicle.name, Color.WHITE, i == _selected)
	var names := PackedStringArray()
	for type in Vehicle.ALL[_selected].own:
		names.append(UpgradeOption.OWN_SPECIALS[type][0])
	DrawUtil.text_centered(self, Fonts.plate, SCREEN_SIZE.x / 2.0, 572.0, "Mejoras que solo le salen a este:  " + "  ·  ".join(names), 18, UpgradeMenu.OWN_COLOR)
	DrawUtil.button(self, PLAY_BUTTON, "SALIR A JUGAR", _is_over_play, 28)
	_draw_back_hint()
