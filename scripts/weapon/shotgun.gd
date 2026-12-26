class_name Shotgun
extends Weapon
## Perdigones en abanico hacia el enemigo más cercano.


func _init() -> void:
	_setup(Type.SHOTGUN, GameConfig.SHOTGUN_DAMAGE, GameConfig.SHOTGUN_RANGE, GameConfig.SHOTGUN_FIRE_DELAY)


func _shoot(origin: Vector2, targets: Array[Enemy]) -> Array[Projectile]:
	var shots: Array[Projectile] = []
	var spread := deg_to_rad(GameConfig.SHOTGUN_SPREAD_ANGLE)
	var first := origin.angle_to_point(targets[0].position) - spread / 2.0
	for i in GameConfig.SHOTGUN_PROJECTILE_COUNT:
		var angle := first + spread * i / (GameConfig.SHOTGUN_PROJECTILE_COUNT - 1)
		shots.append(Projectile.new(origin, origin + Vector2.from_angle(angle), damage, attack_range,
				GameConfig.SHOTGUN_PROJECTILE_SPEED, 6.0))
	return shots
