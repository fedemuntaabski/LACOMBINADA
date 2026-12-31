class_name EnemyBullet
extends RefCounted
## Un tiro de un zombi: va derecho, pega una vez y no deja nada.

const SIZE := Vector2(34.0, 9.0)
const COLOR := Color(1.5, 0.75, 0.5)

var position: Vector2
var velocity: Vector2
var damage: float
var left := GameConfig.HUNTER_BULLET_TIME


func _init(from: Vector2, angle: float, shot_damage: float) -> void:
	position = from
	velocity = Vector2.from_angle(angle) * GameConfig.HUNTER_BULLET_SPEED
	damage = shot_damage


## Devuelve si sigue en el aire.
func step(delta: float) -> bool:
	position += velocity * delta
	left -= delta
	return left > 0.0


func draw_on(item: CanvasItem) -> void:
	item.draw_set_transform(position, velocity.angle())
	DrawUtil.disc(item, Vector2.ZERO, 9.0, Color(1.0, 0.25, 0.1, 0.4))
	DrawUtil.sprite(item, Atlas.TRACER, Rect2(-SIZE.x * 0.75, -SIZE.y / 2.0, SIZE.x, SIZE.y), COLOR)
	DrawUtil.disc(item, Vector2.ZERO, 3.5, Color(1.0, 0.95, 0.8))
