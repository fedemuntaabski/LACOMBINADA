class_name AcidShot
extends RefCounted
## Escupitajo de ácido. Al tocar la camioneta o caer deja un charco.

const MAX_LIFETIME := 3.0
const SIZE := 10.0

var position: Vector2
var velocity: Vector2
var damage: float
var lifetime := 0.0


func _init(start: Vector2, start_velocity: Vector2, shot_damage: float) -> void:
	position = start
	velocity = start_velocity
	damage = shot_damage


func step(delta: float) -> void:
	position += velocity * delta
	lifetime += delta


func is_expired() -> bool:
	return lifetime >= MAX_LIFETIME \
			or position.x < 0.0 or position.x > GameConfig.WORLD_WIDTH \
			or position.y < 0.0 or position.y > GameConfig.WORLD_HEIGHT


func draw_on(item: CanvasItem) -> void:
	DrawUtil.disc(item, position, SIZE / 2.0, Color.from_rgba8(180, 255, 50))
	DrawUtil.disc(item, position, SIZE / 4.0, Color.from_rgba8(220, 255, 100))
	DrawUtil.disc(item, position - velocity * 0.05, SIZE / 3.0, Color.from_rgba8(180, 255, 50, 100))
