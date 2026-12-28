class_name Pistol
extends Weapon
## Arma inicial.


func _init() -> void:
	_setup(Type.PISTOL, GameConfig.PISTOL_DAMAGE, GameConfig.PISTOL_RANGE, GameConfig.PISTOL_FIRE_DELAY)


func _create_shot(origin: Vector2, target: Vector2) -> Projectile:
	var shot := super(origin, target)
	shot.bounces = GameConfig.PISTOL_BOUNCES if special else 0
	return shot
