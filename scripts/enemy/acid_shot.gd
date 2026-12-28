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
	# Gotas cada vez más chicas atrás, y un reflejo adelante
	for i in 4:
		DrawUtil.disc(item, position - velocity * 0.022 * (4 - i), SIZE * (0.2 + i * 0.08), Color(0.42, 0.66, 0.12, 0.25 + i * 0.16))
	DrawUtil.disc(item, position, SIZE * 0.55, Color(0.45, 0.7, 0.12))
	DrawUtil.disc(item, position - Vector2(1.5, 1.8), SIZE * 0.2, Color(0.88, 1.0, 0.6))
