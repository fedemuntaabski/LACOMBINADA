class_name OptionsScreen
extends Screen
## Volumen de las armas y de la música.

enum Bar { NONE, WEAPONS, MUSIC }

const SLIDER_SIZE := Vector2(400, 20)
const HANDLE_SIZE := 30.0
const SLIDER_X := (SCREEN_SIZE.x - SLIDER_SIZE.x) / 2.0

var _dragging := Bar.NONE
var _hovered := Bar.NONE


func _slider_y(slider: Bar) -> float:
	return SCREEN_SIZE.y / 2.0 + (-80.0 if slider == Bar.WEAPONS else 40.0)


func _volume(slider: Bar) -> float:
	return Settings.weapon_volume if slider == Bar.WEAPONS else Settings.music_volume


func _slider_at(point: Vector2) -> Bar:
	for slider: Bar in [Bar.WEAPONS, Bar.MUSIC]:
		var area := Rect2(Vector2(SLIDER_X, _slider_y(slider)), SLIDER_SIZE)
		if area.grow_individual(0, HANDLE_SIZE / 2.0, 0, HANDLE_SIZE / 2.0).has_point(point):
			return slider
	return Bar.NONE


func _handle_at(point: Vector2) -> Bar:
	for slider: Bar in [Bar.WEAPONS, Bar.MUSIC]:
		var x := SLIDER_X + _volume(slider) * SLIDER_SIZE.x
		var y := _slider_y(slider) + SLIDER_SIZE.y / 2.0
		if absf(point.x - x) <= HANDLE_SIZE / 2.0 and absf(point.y - y) <= (HANDLE_SIZE + SLIDER_SIZE.y) / 2.0:
			return slider
	return Bar.NONE


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _dragging != Bar.NONE:
			_set_volume(event.position.x)
		else:
			_hovered = _handle_at(event.position)
			queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging = _slider_at(event.position)
			if _dragging != Bar.NONE:
				_set_volume(event.position.x)
		elif _dragging != Bar.NONE:
			_dragging = Bar.NONE
			Settings.save_to()
			queue_redraw()


func _set_volume(mouse_x: float) -> void:
	var volume := clampf((mouse_x - SLIDER_X) / SLIDER_SIZE.x, 0.0, 1.0)
	if _dragging == Bar.WEAPONS:
		Settings.weapon_volume = volume
	else:
		Settings.music_volume = volume
	Sound.apply_volumes()
	queue_redraw()


func _draw() -> void:
	_draw_title("OPCIONES", 64, 120.0, 4.0, 0.55)
	DrawUtil.plate(self, Rect2(360, 200, 560, 310))
	_draw_slider(Bar.WEAPONS, "Volumen de Armas")
	_draw_slider(Bar.MUSIC, "Volumen de Música")
	_draw_back_hint()


func _draw_slider(slider: Bar, label: String) -> void:
	var volume := _volume(slider)
	var track := Rect2(Vector2(SLIDER_X, _slider_y(slider)), SLIDER_SIZE)
	var center := SCREEN_SIZE.x / 2.0
	DrawUtil.text_centered(self, Fonts.plate, center, track.position.y - 24, label.to_upper(), 24, TEXT)
	DrawUtil.window(self, track.grow(4))
	DrawUtil.rect(self, Rect2(track.position, Vector2(volume * SLIDER_SIZE.x, SLIDER_SIZE.y)), GameHUD.AMBER.darkened(0.25))
	var handle := track.position + Vector2(volume * SLIDER_SIZE.x, SLIDER_SIZE.y / 2.0)
	var active := slider == _hovered or slider == _dragging
	DrawUtil.plate(self, Rect2(handle - Vector2(17, 20), Vector2(34, 40)), active)
	DrawUtil.text_centered(self, Fonts.plate, center, track.end.y + 38, "%d%%" % int(volume * 100.0 + 0.001), 20, GameHUD.AMBER)
