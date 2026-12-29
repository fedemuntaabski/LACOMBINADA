class_name DayCycle
extends Node2D
## El paso del día y la noche: tiñe el mundo según la hora y de noche prende los faroles y las luces de la camioneta.

const SHADER := preload("res://shaders/night.gdshader")
## Lo que se ve, con lugar de sobra para el temblor de la cámara.
const VIEW := Rect2(-20, -20, 1320, 760)
## Momento del ciclo (0 a 1), color de la luz y hora del reloj.
const PHASES: Array[Array] = [
	[0.00, Color(1.0, 0.98, 0.94), 7.0],
	[0.40, Color(1.0, 0.98, 0.94), 18.0],
	[0.48, Color(1.0, 0.7, 0.46), 19.5],
	[0.54, Color(0.56, 0.42, 0.56), 20.5],
	[0.60, Color(0.35, 0.4, 0.62), 21.5],
	[0.88, Color(0.35, 0.4, 0.62), 29.0],
	[0.94, Color(0.72, 0.58, 0.62), 30.0],
	[1.00, Color(1.0, 0.98, 0.94), 31.0],
]

## La luz que queda en un apagón.
const GLOOM := Color(0.2, 0.23, 0.36)

## De 0 a 1: en qué momento del ciclo está.
var moment := GameConfig.DAY_START
## Días empezados.
var day := 1
var ambient := Color.WHITE
## De 0 (día) a 1 (noche cerrada).
var darkness := 0.0
## De 0 a 1: cuánto oscurece todo el Sereno. Apaga los faroles, pero no las luces de la camioneta.
var gloom := 0.0

var _shader := ShaderMaterial.new()
var _hour := 0.0


func _init(arena := Arena.size) -> void:
	_shader.shader = SHADER
	Ground.set_world_map(_shader, arena)
	material = _shader
	_update_light()


func step(delta: float) -> void:
	moment += delta / GameConfig.DAY_LENGTH
	if moment >= 1.0:
		moment -= 1.0
		day += 1
	_update_light()


## Pasa la luz a la pantalla. De día no hay nada que oscurecer y no se dibuja.
func update_view(camera: Vector2, truck: Vector2, truck_rotation: float, lights: PackedVector4Array) -> void:
	visible = darkness > 0.0 or gloom > 0.0 or ambient.b < 0.93
	if not visible:
		return
	position = camera
	_shader.set_shader_parameter("camera", camera)
	_shader.set_shader_parameter("truck", truck)
	_shader.set_shader_parameter("truck_direction", Vector2.UP.rotated(truck_rotation))
	_shader.set_shader_parameter("lights", lights)


func is_night() -> bool:
	return darkness > 0.5


## Decenas de minutos desde la medianoche: lo que cambia en el reloj.
func clock_tens() -> int:
	return int(_hour * 6.0)


func clock_text() -> String:
	var tens := clock_tens()
	return "%02d:%d0" % [tens / 6 % 24, tens % 6]


func _update_light() -> void:
	var i := 1
	while moment > PHASES[i][0]:
		i += 1
	var before := PHASES[i - 1]
	var after := PHASES[i]
	var t := inverse_lerp(before[0], after[0], moment)
	ambient = before[1].lerp(after[1], t)
	_hour = lerpf(before[2], after[2], t)
	darkness = clampf((0.85 - ambient.r) / 0.45, 0.0, 1.0)
	ambient = ambient.lerp(GLOOM, gloom)
	_shader.set_shader_parameter("ambient", Vector3(ambient.r, ambient.g, ambient.b))
	_shader.set_shader_parameter("lamps", maxf(darkness, gloom))
	_shader.set_shader_parameter("street", 1.0 - gloom)


func _draw() -> void:
	draw_rect(VIEW, Color.WHITE)
