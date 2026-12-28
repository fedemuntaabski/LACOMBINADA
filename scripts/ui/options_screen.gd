class_name OptionsScreen
extends Screen
## Volumen de las armas y de la música, y temblor de la pantalla.

enum Bar { NONE, WEAPONS, MUSIC, SHAKE }

const SLIDER_SIZE := Vector2(400, 20)
const HANDLE_SIZE := 30.0
const FIRST_SLIDER_Y := 280.0
const SLIDER_GAP := 115.0
const SLIDER_X := (SCREEN_SIZE.x - SLIDER_SIZE.x) / 2.0

var _dragging := Bar.NONE
var _hovered := Bar.NONE


func _slider_y(slider: Bar) -> float:
	return FIRST_SLIDER_Y + (slider - Bar.WEAPONS) * SLIDER_GAP


func _value(slider: Bar) -> float:
	match slider:
		Bar.WEAPONS:
			return Settings.weapon_volume
		Bar.MUSIC:
			return Settings.music_volume
	return Settings.shake


func _slider_at(point: Vector2) -> Bar:
	for slider: Bar in [Bar.WEAPONS, Bar.MUSIC, Bar.SHAKE]:
		var area := Rect2(Vector2(SLIDER_X, _slider_y(slider)), SLIDER_SIZE)
		if area.grow_individual(0, HANDLE_SIZE / 2.0, 0, HANDLE_SIZE / 2.0).has_point(point):
			return slider
	return Bar.NONE


func _handle_at(point: Vector2) -> Bar:
	for slider: Bar in [Bar.WEAPONS, Bar.MUSIC, Bar.SHAKE]:
		var x := SLIDER_X + _value(slider) * SLIDER_SIZE.x
		var y := _slider_y(slider) + SLIDER_SIZE.y / 2.0
		if absf(point.x - x) <= HANDLE_SIZE / 2.0 and absf(point.y - y) <= (HANDLE_SIZE + SLIDER_SIZE.y) / 2.0:
			return slider
	return Bar.NONE


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _dragging != Bar.NONE:
			_set_value(event.position.x)
		else:
			_hovered = _handle_at(event.position)
			queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging = _slider_at(event.position)
			if _dragging != Bar.NONE:
				_set_value(event.position.x)
		elif _dragging != Bar.NONE:
			_dragging = Bar.NONE
			Settings.save_to()
			queue_redraw()


func _set_value(mouse_x: float) -> void:
	var value := clampf((mouse_x - SLIDER_X) / SLIDER_SIZE.x, 0.0, 1.0)
	match _dragging:
		Bar.WEAPONS:
			Settings.weapon_volume = value
		Bar.MUSIC:
			Settings.music_volume = value
		Bar.SHAKE:
			Settings.shake = value
	Sound.apply_volumes()
	queue_redraw()


func _draw() -> void:
	_draw_title("OPCIONES", 64, 120.0, 4.0, 0.55)
	DrawUtil.plate(self, Rect2(360, 200, 560, 392))
	_draw_slider(Bar.WEAPONS, "Volumen de Armas")
	_draw_slider(Bar.MUSIC, "Volumen de Música")
	_draw_slider(Bar.SHAKE, "Temblor de la pantalla")
	_draw_back_hint()


func _draw_slider(slider: Bar, label: String) -> void:
	var value := _value(slider)
	var track := Rect2(Vector2(SLIDER_X, _slider_y(slider)), SLIDER_SIZE)
	var center := SCREEN_SIZE.x / 2.0
	DrawUtil.text_centered(self, Fonts.plate, center, track.position.y - 24, label.to_upper(), 24, TEXT)
	DrawUtil.window(self, track.grow(4))
	DrawUtil.rect(self, Rect2(track.position, Vector2(value * SLIDER_SIZE.x, SLIDER_SIZE.y)), GameHUD.AMBER.darkened(0.25))
	var handle := track.position + Vector2(value * SLIDER_SIZE.x, SLIDER_SIZE.y / 2.0)
	var active := slider == _hovered or slider == _dragging
	DrawUtil.plate(self, Rect2(handle - Vector2(17, 20), Vector2(34, 40)), active)
	DrawUtil.text_centered(self, Fonts.plate, center, track.end.y + 38, "%d%%" % int(value * 100.0 + 0.001), 20, GameHUD.AMBER)
