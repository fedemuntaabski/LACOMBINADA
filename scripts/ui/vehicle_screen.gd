class_name VehicleScreen
extends Screen
## Elegir con qué salir a jugar.

signal chosen

const CARD := Vector2(278, 306)
const GAP := 18.0
const TOP := 116.0
const DETAILS := Rect2(57, 432, 1166, 172)
const PLAY_BUTTON := Rect2(490, 610, 300, 50)

var _selected := Settings.vehicle
var _is_over_play := false
var _play_label := ""
## El elegido, con el motor en marcha.
var _live := LiveVehicle.new()


func _init(play_label := "SALIR A JUGAR") -> void:
	super()
	_play_label = play_label
	add_child(_live)
	_select(_selected)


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
	var photo := VehicleCard.photo_of(_card_rect(index))
	_live.position = photo.get_center()
	_live.start(Vehicle.ALL[index], photo.size.y / VehicleCard.PHOTO_HEIGHT)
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
	_draw_title("¿CON QUÉ SALÍS?", 46, 70.0, 3.0, 0.6)
	DrawUtil.text_centered(self, Fonts.plate, SCREEN_SIZE.x / 2.0, 101.0, "Cada uno maneja distinto y arranca con otra arma", 18, TEXT)
	for i in Vehicle.ALL.size():
		var vehicle := Vehicle.ALL[i]
		VehicleCard.draw(self, _card_rect(i), vehicle, vehicle.name, Color.WHITE, i == _selected, false, i != _selected)
	VehicleDetails.draw(self, DETAILS, Vehicle.ALL[_selected])
	DrawUtil.button(self, PLAY_BUTTON, _play_label, _is_over_play, 26)
	_draw_back_hint()
