class_name SniperRailgun
extends Weapon
## Rifle que atraviesa enemigos. Apunta primero a los más peligrosos.


func _init() -> void:
	_setup(Type.SNIPER_RAILGUN, GameConfig.SNIPER_DAMAGE, GameConfig.SNIPER_RANGE, GameConfig.SNIPER_FIRE_DELAY)


func _create_shot(origin: Vector2, target: Vector2) -> Projectile:
	return SniperShot.new(origin, target, damage, attack_range, GameConfig.SNIPER_PENETRATION)


func _find_targets(origin: Vector2, enemies: Array[Enemy]) -> Array[Enemy]:
	var dangerous := enemies.filter(_is_priority)
	var common := enemies.filter(func(enemy: Enemy) -> bool: return not _is_priority(enemy))
	var targets := super(origin, dangerous)
	targets.append_array(super(origin, common))
	return targets.slice(0, target_count)


func _is_priority(enemy: Enemy) -> bool:
	return enemy.type != Enemy.Type.FAST and enemy.type != Enemy.Type.SLOW
