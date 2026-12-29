class_name SniperShot
extends Projectile
## Bala del francotirador: atraviesa varios enemigos, y también los escudos, y daña una sola vez a cada uno.

## Desde dónde falta dibujar la estela.
var trail_start: Vector2

## Si el primer impacto revienta en área.
var explosive := false

## Evolucionada: atraviesa a todos y revienta en cada impacto.
var _unstoppable := false

var _hits_left: int
var _damaged: Array[Enemy] = []


func _init(start: Vector2, target: Vector2, shot_damage: float, max_range: float, penetration: int) -> void:
	super(start, target, shot_damage, max_range, GameConfig.SNIPER_PROJECTILE_SPEED, GameConfig.SNIPER_RAY_WIDTH)
	_hits_left = penetration
	trail_start = start + velocity.normalized() * MUZZLE_DISTANCE


func pierce_all() -> void:
	explosive = true
	_unstoppable = true


func check_hits(enemies: Array[Enemy]) -> bool:
	var hit := false
	for enemy in enemies:
		if not enemy.alive or enemy in _damaged \
				or position.distance_to(enemy.position) > (size + enemy.size) / 2.0:
			continue
		blocked = not enemy.hit_from(damage, velocity, true)
		_damaged.append(enemy)
		last_hit = enemy
		hit = true
		if explosive:
			explosive = _unstoppable
			_blast(enemies)
		if _unstoppable:
			continue
		_hits_left -= 1
		if _hits_left == 0:
			active = false
			break
	return hit


## Lastima a los que están alrededor del que recibió la bala.
func _blast(enemies: Array[Enemy]) -> void:
	var blast_damage := damage * (GameConfig.SNIPER_EVOLUTION_BLAST_DAMAGE if _unstoppable else 0.5)
	exploded.emit(position, GameConfig.SNIPER_BLAST_RADIUS)
	for enemy in enemies:
		if enemy.alive and enemy != last_hit and position.distance_to(enemy.position) <= GameConfig.SNIPER_BLAST_RADIUS:
			enemy.take_damage(blast_damage)


func draw_on(item: CanvasItem) -> void:
	_draw_tracer(item, Vector2(90, 10))
