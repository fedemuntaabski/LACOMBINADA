class_name SniperShot
extends Projectile
## Bala del francotirador: atraviesa varios enemigos y daña una sola vez a cada uno.

## Desde dónde falta dibujar la estela.
var trail_start: Vector2

## Si el primer impacto revienta en área.
var explosive := false

var _hits_left: int
var _damaged: Array[Enemy] = []


func _init(start: Vector2, target: Vector2, shot_damage: float, max_range: float, penetration: int) -> void:
	super(start, target, shot_damage, max_range, GameConfig.SNIPER_PROJECTILE_SPEED, GameConfig.SNIPER_RAY_WIDTH)
	_hits_left = penetration
	trail_start = start + velocity.normalized() * MUZZLE_DISTANCE


func check_hits(enemies: Array[Enemy]) -> bool:
	var hit := false
	for enemy in enemies:
		if not enemy.alive or enemy in _damaged \
				or position.distance_to(enemy.position) > (size + enemy.size) / 2.0:
			continue
		enemy.take_damage(damage)
		_damaged.append(enemy)
		last_hit = enemy
		hit = true
		if explosive:
			explosive = false
			_blast(enemies)
		_hits_left -= 1
		if _hits_left == 0:
			active = false
			break
	return hit


## Le hace la mitad del daño a los que están alrededor del primero.
func _blast(enemies: Array[Enemy]) -> void:
	exploded.emit(position, GameConfig.SNIPER_BLAST_RADIUS)
	for enemy in enemies:
		if enemy.alive and enemy != last_hit and position.distance_to(enemy.position) <= GameConfig.SNIPER_BLAST_RADIUS:
			enemy.take_damage(damage * 0.5)


func draw_on(item: CanvasItem) -> void:
	_draw_tracer(item, Vector2(90, 10))
