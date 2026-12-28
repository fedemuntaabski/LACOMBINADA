class_name AcidPuddle
extends RefCounted
## Charco de ácido: daña mientras el centro de la camioneta está encima.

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
	DrawUtil.puddle(item, position, RADIUS, lifetime, clampf((1.0 - lifetime / DURATION) * 1.6, 0.0, 1.0))
