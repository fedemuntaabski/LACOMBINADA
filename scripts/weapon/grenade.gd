class_name Grenade
extends Projectile
## Granada: explota al tocar un enemigo o al llegar a donde estaba el objetivo.

signal exploded(center: Vector2, radius: float)

var _radius: float


func _init(start: Vector2, target: Vector2, shot_damage: float, max_range: float, radius: float) -> void:
	super(start, target, shot_damage, minf(max_range, start.distance_to(target)),
			GameConfig.GRENADE_PROJECTILE_SPEED, 20.0)
	_radius = radius


func check_hits(enemies: Array[Enemy]) -> bool:
	for enemy in enemies:
		if enemy.alive and position.distance_to(enemy.position) <= (size + enemy.size) / 2.0:
			active = false
			return true
	return false


## En el borde de la explosión el daño es la mitad.
func finish(enemies: Array[Enemy]) -> bool:
	exploded.emit(position, _radius)
	var hit := false
	for enemy in enemies:
		var distance := position.distance_to(enemy.position)
		if enemy.alive and distance <= _radius:
			enemy.take_damage(damage * (1.0 - distance / _radius * 0.5))
			hit = true
	return hit


func draw_on(item: CanvasItem) -> void:
	var dark := Color.from_rgba8(40, 60, 30)
	DrawUtil.disc(item, position, 6.0, Color.from_rgba8(60, 80, 40))
	DrawUtil.line(item, position + Vector2(-6, 0), position + Vector2(6, 0), dark, 1.0)
	DrawUtil.line(item, position + Vector2(0, -6), position + Vector2(0, 6), dark, 1.0)
	DrawUtil.rect(item, Rect2(position + Vector2(-2, -9), Vector2(4, 3)), Color.from_rgba8(100, 100, 100))
	DrawUtil.ring(item, position + Vector2(0, -9), 2.5, Color.from_rgba8(150, 150, 150), 1.0)
	DrawUtil.ring(item, position, 6.0, dark, 1.0)
	DrawUtil.disc(item, position + Vector2(-1, -2), 2.0, Color.from_rgba8(80, 100, 60, 100))
