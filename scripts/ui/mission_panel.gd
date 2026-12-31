class_name MissionPanel
extends Control
## El cartelito de la misión: qué hay que hacer, cuánto falta, el tiempo y el premio. También las flechas que llevan al
## lugar de la misión, a los suministros y a la zona caliente.

const AREA := Rect2(16, 120, 270, 88)
const BAR := Rect2(28, 160, 246, 14)
const RESULT_TIME := 2.6
## Hasta dónde llegan las flechas del borde, y lo que ocupan los carteles de arriba a la izquierda.
const GUIDE_AREA := Rect2(90, 165, 1100, 350)
const TAKEN_CORNER := Vector2(320, 345)
## Cuántos píxeles son un metro: la camioneta mide unos cinco.
const METER := 30.0
## Del centro de la camioneta a la flecha que la acompaña.
const ORBIT := 104.0
const SUPPLY_COLOR := Color(0.55, 0.9, 0.45)
const OUTLINE := Color(0.05, 0.03, 0.03, 0.9)

var missions: MissionManager:
	set(value):
		missions = value
		missions.started.connect(_on_started)
		missions.finished.connect(_on_finished)
## La camioneta de esta pantalla, para saber hacia dónde apunta la flecha.
var player: Player
var events: EventManager

var _state := 0
var _result: Mission
var _success := false
var _result_left := 0.0
var _pointer := Control.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.draw.connect(_draw_guides)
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
	_pointer.visible = player != null and player.alive and ((mission != null and mission.has_place()) or (events != null and (events.has_supplies() or events.has_hotspot())))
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


func _draw_guides() -> void:
	var mission := missions.current
	if mission != null and mission.has_place():
		_draw_guide(mission.place, mission.place_text(), MissionManager.TARGET_COLOR if mission.kind == Mission.Kind.TARGET else GameHUD.AMBER)
	if events != null and events.has_supplies():
		_draw_guide(events.place, "SUMINISTROS", SUPPLY_COLOR)
	elif events != null and events.has_hotspot() and events.spot_rate(player.position) == 1.0:
		_draw_guide(events.place, "ZONA CALIENTE", EventManager.HOTSPOT_COLOR)


## Lleva hasta un lugar del mapa: una flecha que gira alrededor de la camioneta y, si no se ve, otra en el borde con el
## nombre y la distancia. Si se ve, un señalador que salta encima.
func _draw_guide(place: Vector2, label: String, color: Color) -> void:
	var camera := Game.camera_for(player.position)
	var point := place - camera
	var truck := player.position - camera
	var gap := truck.distance_to(point)
	if gap < GameConfig.MISSION_ZONE_RADIUS:
		return
	var bob := 6.0 * sin(Time.get_ticks_msec() * 0.008)
	var way := truck.direction_to(point)
	_draw_arrow(truck + way * (ORBIT + bob), way, 0.8, color)
	if GUIDE_AREA.grow(60.0).has_point(point):
		_draw_arrow(point + Vector2(0, -84 + bob), Vector2.DOWN, 1.0, color)
		_draw_label(point + Vector2(0, -122 + bob), label, 18, color)
		return
	var edge := GUIDE_AREA.position.max(point.min(GUIDE_AREA.end))
	# Que no tape el cartel de la misión
	if edge.x < TAKEN_CORNER.x and edge.y < TAKEN_CORNER.y:
		if absf(way.x) > absf(way.y):
			edge.y = TAKEN_CORNER.y
		else:
			edge.x = TAKEN_CORNER.x
	_draw_arrow(edge + way * bob, way, 1.5, color)
	var below := edge.y < GUIDE_AREA.get_center().y
	_draw_label(edge + Vector2(0, 52 if below else -56), label, 20, color)
	_draw_label(edge + Vector2(0, 74 if below else -34), "%d m" % roundi(gap / METER), 18, GameHUD.BONE)


## `tip` es el medio de la flecha y `way` hacia dónde apunta.
func _draw_arrow(tip: Vector2, way: Vector2, size: float, color: Color) -> void:
	var side := way.orthogonal()
	for grow: float in [4.0, 0.0]:
		var long := 22.0 * size + grow
		var wide := 17.0 * size + grow
		_pointer.draw_colored_polygon(PackedVector2Array([tip + way * (long + grow), tip - way * long * 0.7 + side * wide, tip - way * long * 0.25,
				tip - way * long * 0.7 - side * wide]), OUTLINE if grow > 0.0 else color)


func _draw_label(at: Vector2, text: String, font_size: int, color: Color) -> void:
	var width := Fonts.plate.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var corner := Vector2(clampf(at.x - width / 2.0, 12.0, Game.VIEW_SIZE.x - width - 12.0), at.y)
	_pointer.draw_string_outline(Fonts.plate, corner, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, OUTLINE)
	_pointer.draw_string(Fonts.plate, corner, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _text(at: Vector2, text: String, font_size: int, color: Color) -> void:
	draw_string(Fonts.plate, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, 0.8))
	draw_string(Fonts.plate, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
