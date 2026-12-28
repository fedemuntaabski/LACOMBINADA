class_name MissionPanel
extends Control
## El cartelito de la misión: qué hay que hacer, cuánto falta, el tiempo y el premio. También la flecha hacia la zona.

const AREA := Rect2(16, 120, 270, 88)
const BAR := Rect2(28, 160, 246, 14)
const RESULT_TIME := 2.6

var missions: MissionManager:
	set(value):
		missions = value
		missions.started.connect(_on_started)
		missions.finished.connect(_on_finished)
## La camioneta de esta pantalla, para saber hacia dónde apunta la flecha.
var player: Player

var _state := 0
var _result: Mission
var _success := false
var _result_left := 0.0
var _pointer := Control.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.draw.connect(_draw_zone_pointer)
	_pointer.hide()
	add_child(_pointer)


func _process(delta: float) -> void:
	if missions == null:
		return
	_result_left = maxf(0.0, _result_left - delta)
	var mission := missions.current
	var state := 0
	if mission != null:
		state = hash(Vector4i(mission.kind + mission.reward * 10, int(mission.goal) * 1000 + int(mission.progress),
				ceili(mission.time_left), int(mission.ratio() * BAR.size.x)))
	elif _result_left > 0.0:
		state = 1 + int(_success)
	if state != _state:
		_state = state
		queue_redraw()
	_pointer.visible = player != null and mission != null and mission.kind == Mission.Kind.ZONE
	if _pointer.visible:
		_pointer.queue_redraw()


func _on_started(_mission: Mission) -> void:
	_result_left = 0.0


func _on_finished(mission: Mission, success: bool) -> void:
	_result = mission
	_success = success
	_result_left = RESULT_TIME


func _draw() -> void:
	if missions == null:
		return
	if missions.current != null:
		_draw_mission(missions.current)
	elif _result_left > 0.0:
		_draw_result()


func _draw_mission(mission: Mission) -> void:
	DrawUtil.plate(self, AREA)
	_text(Vector2(28, 149), mission.text(), 17, GameHUD.AMBER)
	DrawUtil.window(self, BAR.grow(3))
	DrawUtil.rect(self, Rect2(BAR.position, Vector2(BAR.size.x * mission.ratio(), BAR.size.y)), GameHUD.GREEN)
	DrawUtil.text_centered(self, Fonts.plate, BAR.get_center().x, BAR.end.y - 2, mission.progress_text(), 12, GameHUD.BONE)
	_text(Vector2(28, 197), mission.reward_text(), 14, GameHUD.BONE)
	var seconds := ceili(mission.time_left)
	var time := "%d s" % seconds
	var width := Fonts.plate.get_string_size(time, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	_text(Vector2(BAR.end.x - width, 197), time, 16, GameHUD.RED.lightened(0.25) if seconds <= 10 else GameHUD.BONE)


func _draw_result() -> void:
	DrawUtil.plate(self, AREA, _success)
	var center := AREA.get_center().x
	DrawUtil.text_centered(self, Fonts.plate, center, 162, "¡MISIÓN CUMPLIDA!" if _success else "MISIÓN FALLIDA", 24,
			GameHUD.AMBER if _success else GameHUD.RED.lightened(0.25))
	DrawUtil.text_centered(self, Fonts.plate, center, 190, _result.reward_text() if _success else "Ya viene otra", 16, GameHUD.BONE)


func _draw_zone_pointer() -> void:
	if missions.current != null:
		draw_pointer(_pointer, missions.current.place - Game.camera_for(player.position))


## Flecha en el borde hacia un punto de la pantalla que quedó afuera.
func draw_pointer(layer: Control, place: Vector2) -> void:
	if Rect2(Vector2.ZERO, Game.VIEW_SIZE).has_point(place):
		return
	var area := GameHUD.POINTER_AREA
	var edge := area.position.max(place.min(area.end))
	var way := edge.direction_to(place)
	var side := way.orthogonal() * 13.0
	layer.draw_colored_polygon(PackedVector2Array([edge + way * 24.0, edge + side, edge - side]), GameHUD.AMBER)


func _text(at: Vector2, text: String, font_size: int, color: Color) -> void:
	draw_string(Fonts.plate, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, 0.8))
	draw_string(Fonts.plate, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
