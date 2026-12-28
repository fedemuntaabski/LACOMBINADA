class_name Backdrop
extends Node2D
## El fondo de los menús: la camioneta de noche en el estacionamiento, con los faros prendidos.

const CAMERA := Vector2(0, 280)
const TRUCK := Vector2(330, 890)
const TRUCK_ROTATION := 0.62
## Zombis que se acercan: lugar respecto de la camioneta y figura. Van de atrás hacia adelante.
var _crowd: Array[Array] = [
	[Vector2(330, -510), Figure.fast], [Vector2(470, -470), Figure.explosive], [Vector2(760, -420), Figure.slow], [Vector2(-180, -420), Figure.fast],
	[Vector2(560, -330), Figure.slow], [Vector2(640, -190), Figure.fast], [Vector2(700, -20), Figure.spitter], [Vector2(620, 60), Figure.fast],
]

var _actors := Node2D.new()
var _day := DayCycle.new(Arena.SOLO)


func _init() -> void:
	show_behind_parent = true
	position = -CAMERA
	add_child(Ground.new(Arena.SOLO))
	_actors.draw.connect(_draw_actors)
	add_child(_actors)
	_day.moment = 0.75
	add_child(_day)


func _ready() -> void:
	_day.step(0.0)
	_day.update_view(CAMERA, TRUCK, TRUCK_ROTATION, PackedVector4Array())
	_warm_up_particles()


## La primera vez que se dibujan partículas hay que preparar su shader, y eso traba el juego una décima de segundo.
## Una partícula invisible lo hace acá, en el menú, y no en el primer disparo.
func _warm_up_particles() -> void:
	var pool := ParticlePool.new(1)
	add_child(pool)
	pool.emit(ParticlePool.Kind.GLOW, CAMERA + Vector2(640, 360), Vector2.ZERO, Vector2.ONE, 10.0, Color.TRANSPARENT)
	pool.step(0.0)


func _draw_actors() -> void:
	for i in _crowd.size():
		var figure: Figure = _crowd[i][1]
		var place: Vector2 = _crowd[i][0]
		figure.draw_shadow(_actors, TRUCK + place)
		figure.draw(_actors, Figure.direction_of(-place, 0), i % Figure.FRAMES, TRUCK + place)
	_actors.draw_set_transform(TRUCK, TRUCK_ROTATION)
	DrawUtil.sprite(_actors, Atlas.SHADOW, Rect2(-46, -74, 92, 152))
	DrawUtil.sprite(_actors, Atlas.PLAYER, Rect2(-Vector2.ONE * Player.SPRITE_SIZE / 2.0, Vector2.ONE * Player.SPRITE_SIZE))
