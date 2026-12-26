class_name AcidPuddle
extends RefCounted
## Charco de ácido: daña mientras el centro de la camioneta está encima.

const PULSE_RATE := 0.3
const RADIUS := GameConfig.SPITTER_PUDDLE_RADIUS
const DURATION := GameConfig.SPITTER_PUDDLE_DURATION

var position: Vector2
var lifetime := 0.0


func _init(center: Vector2) -> void:
	position = center


func step(delta: float) -> void:
	lifetime += delta


func is_expired() -> bool:
	return lifetime >= DURATION


func contains_point(point: Vector2) -> bool:
	return position.distance_to(point) <= RADIUS


func draw_on(item: CanvasItem) -> void:
	var alpha := clampf(1.0 - lifetime / DURATION, 0.0, 1.0) * 150.0 / 255.0
	DrawUtil.disc(item, position, RADIUS, Color(Color.from_rgba8(100, 180, 30), alpha))
	var pulse := sin(fmod(lifetime, PULSE_RATE) / PULSE_RATE * PI)
	DrawUtil.disc(item, position, RADIUS * (0.5 + pulse * 0.2), Color(Color.from_rgba8(180, 255, 50), alpha * 0.7))
	var bubble := Color(Color.from_rgba8(200, 255, 100), alpha * 0.8)
	var offset := fmod(lifetime * 20.0, RADIUS * 0.5)
	DrawUtil.disc(item, position + Vector2(-RADIUS / 3.0 + offset + 3.0, -RADIUS / 4.0 + 3.0), 3.0, bubble)
	DrawUtil.disc(item, position + Vector2(RADIUS / 4.0 - offset + 2.0, RADIUS / 4.0 + 2.0), 2.0, bubble)
