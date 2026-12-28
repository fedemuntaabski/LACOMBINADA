class_name SniperRailgun
extends Weapon
## Rifle que atraviesa enemigos. Apunta primero a los más peligrosos.


func _init() -> void:
	_setup(Type.SNIPER_RAILGUN, GameConfig.SNIPER_DAMAGE, GameConfig.SNIPER_RANGE, GameConfig.SNIPER_FIRE_DELAY)


func _create_shot(origin: Vector2, target: Vector2) -> Projectile:
	var shot := SniperShot.new(origin, target, damage, attack_range, GameConfig.SNIPER_PENETRATION)
	shot.explosive = special
	if evolved:
		shot.pierce_all()
	return shot


func _on_evolved() -> void:
	upgrade_damage(GameConfig.SNIPER_EVOLUTION_DAMAGE_FACTOR)


func _find_targets(origin: Vector2, enemies: Array[Enemy]) -> Array[Enemy]:
	var dangerous: Array[Enemy] = []
	var common: Array[Enemy] = []
	for enemy in enemies:
		if origin.distance_squared_to(enemy.position) <= attack_range * attack_range:
			(dangerous if _is_priority(enemy) else common).append(enemy)
	var targets := super(origin, dangerous)
	if targets.size() < target_count:
		targets.append_array(super(origin, common))
	return targets.slice(0, target_count)


func _is_priority(enemy: Enemy) -> bool:
	return enemy.type != Enemy.Type.FAST and enemy.type != Enemy.Type.SLOW
