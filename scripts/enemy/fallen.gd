class_name Fallen
extends Node2D
## Los que acaban de morir: caen de costado con el último cuadro de su caminata y se desvanecen.
##
## Son siempre los mismos lugares, que se van reusando: no se crea nada al morir uno. Va debajo de todos los vivos.

const CAPACITY := 32
## Cuánto tarda en llegar al piso y cuánto dura en total, en segundos.
const FALL_TIME := 0.26
const TOTAL_TIME := 0.8
## Con qué ángulo queda tirado, y cuánto se arrastra, en píxeles.
const LYING := 1.45
const SLIDE := 16.0
const DEAD_COLOR := Color(0.72, 0.66, 0.66)

var _figures: Array[Figure] = []
var _places := PackedVector2Array()
var _scales := PackedFloat32Array()
var _colors := PackedColorArray()
## El cuadro de su caminata, y para qué lado cae: -1 a la izquierda y 1 a la derecha.
var _frames := PackedInt32Array()
var _sides := PackedFloat32Array()
var _ages := PackedFloat32Array()
var _next := 0
var _is_empty := true


func _init() -> void:
	_figures.resize(CAPACITY)
	_places.resize(CAPACITY)
	_scales.resize(CAPACITY)
	_colors.resize(CAPACITY)
	_frames.resize(CAPACITY)
	_sides.resize(CAPACITY)
	_ages.resize(CAPACITY)
	_ages.fill(TOTAL_TIME)


## `side`: para qué lado cae, -1 o 1. `frame` es dirección por Figure.FRAMES más el cuadro.
func add(figure: Figure, place: Vector2, size: float, frame: int, side: float, color: Color) -> void:
	_figures[_next] = figure
	_places[_next] = place
	_scales[_next] = size
	_frames[_next] = frame
	_sides[_next] = side
	_colors[_next] = color * DEAD_COLOR
	_ages[_next] = 0.0
	_next = (_next + 1) % CAPACITY
	_is_empty = false


func step(delta: float) -> void:
	if _is_empty:
		return
	_is_empty = true
	for i in CAPACITY:
		if _ages[i] < TOTAL_TIME:
			_ages[i] += delta
			_is_empty = false
	# Al vaciarse se redibuja una vez más, y borra al último
	queue_redraw()


func _draw() -> void:
	for i in CAPACITY:
		var age := _ages[i]
		if age >= TOTAL_TIME:
			continue
		var figure := _figures[i]
		# Cae cada vez más rápido, rebota apenas y queda
		var fall := minf(1.0, age / FALL_TIME)
		fall *= fall
		if age > FALL_TIME:
			fall -= 0.09 * maxf(0.0, sin((age - FALL_TIME) * 22.0)) * maxf(0.0, 1.0 - (age - FALL_TIME) * 6.0)
		var feet := figure.feet * _scales[i]
		draw_set_transform(_places[i] + Vector2(_sides[i] * SLIDE * (1.0 - exp(age * -8.0)), feet), fall * LYING * _sides[i], Vector2.ONE * _scales[i])
		var frame := _frames[i]
		var color := _colors[i]
		color.a *= 1.0 - smoothstep(0.42, TOTAL_TIME, age)
		figure.draw(self, frame / Figure.FRAMES, frame % Figure.FRAMES, Vector2(0, -figure.feet), color)
