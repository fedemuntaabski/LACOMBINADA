class_name Shotgun
extends Weapon
## Perdigones en abanico hacia el enemigo más cercano.


func _init() -> void:
	_setup(Type.SHOTGUN, GameConfig.SHOTGUN_DAMAGE, GameConfig.SHOTGUN_RANGE, GameConfig.SHOTGUN_FIRE_DELAY)


func _shoot(origin: Vector2, _targets: Array[Enemy]) -> Array[Projectile]:
	var shots: Array[Projectile] = []
	_add_fan(shots, origin, aim_angle, GameConfig.SHOTGUN_PROJECTILE_COUNT)
	if evolved:
		_add_fan(shots, origin, aim_angle + PI, GameConfig.SHOTGUN_EVOLUTION_BACK_PELLETS)
	return shots


func _add_fan(shots: Array[Projectile], origin: Vector2, center: float, count: int) -> void:
	var spread := deg_to_rad(GameConfig.SHOTGUN_SPREAD_ANGLE)
	var first := center - spread / 2.0
	for i in count:
		var angle := first + spread * i / (count - 1)
		var shot := Projectile.new(origin, origin + Vector2.from_angle(angle), damage, attack_range,
				GameConfig.SHOTGUN_PROJECTILE_SPEED, 6.0)
		if special:
			shot.push = GameConfig.SHOTGUN_PUSH
			shot.pierce = 1
		shots.append(shot)
