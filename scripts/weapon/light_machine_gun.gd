class_name LightMachineGun
extends Weapon
## Dispara rápido y pega poco por bala.


func _init() -> void:
	_setup(Type.LIGHT_MACHINE_GUN, GameConfig.LMG_DAMAGE, GameConfig.LMG_RANGE, GameConfig.LMG_FIRE_DELAY)


func _create_shot(origin: Vector2, target: Vector2) -> Projectile:
	var shot := Projectile.new(origin, target, damage, attack_range, GameConfig.PROJECTILE_SPEED * 1.2, 6.0)
	shot.chill = GameConfig.LMG_CHILL_TIME if special else 0.0
	return shot
