class_name EffectLayer
extends Node2D
## Dibuja las explosiones y la llama por encima de los enemigos.

var flame := FlameEffect.new()

var _explosions: Array[ExplosionEffect] = []


func add_explosion(center: Vector2, radius: float) -> void:
	_explosions.append(ExplosionEffect.new(center, radius))


func step(delta: float) -> void:
	for explosion in _explosions:
		explosion.step(delta)
	_explosions = _explosions.filter(func(explosion: ExplosionEffect) -> bool: return explosion.is_alive())
	flame.step(delta)
	queue_redraw()


func active_count() -> int:
	return _explosions.size() + int(flame.active)


func _draw() -> void:
	for explosion in _explosions:
		explosion.draw_on(self)
	flame.draw_on(self)
