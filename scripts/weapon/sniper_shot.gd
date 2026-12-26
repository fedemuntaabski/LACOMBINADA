class_name SniperShot
extends Projectile
## Bala del francotirador: atraviesa varios enemigos y daña una sola vez a cada uno.

const TRAIL_LENGTH := 25.0

var _hits_left: int
var _damaged: Array[Enemy] = []


func _init(start: Vector2, target: Vector2, shot_damage: float, max_range: float, penetration: int) -> void:
	super(start, target, shot_damage, max_range, GameConfig.SNIPER_PROJECTILE_SPEED, GameConfig.SNIPER_RAY_WIDTH)
	_hits_left = penetration


func check_hits(enemies: Array[Enemy]) -> bool:
	var hit := false
	for enemy in enemies:
		if not enemy.alive or enemy in _damaged \
				or position.distance_to(enemy.position) > (size + enemy.size) / 2.0:
			continue
		enemy.take_damage(damage)
		_damaged.append(enemy)
		hit = true
		_hits_left -= 1
		if _hits_left == 0:
			active = false
			break
	return hit


func draw_on(item: CanvasItem) -> void:
	var tail := position - velocity.normalized() * TRAIL_LENGTH
	DrawUtil.line(item, tail, position, Color.from_rgba8(255, 200, 100, 150), 2.0)
	_draw_bullet(item, 40.0)
