class_name Pistol
extends Weapon
## Arma inicial.


func _init() -> void:
	_setup(Type.PISTOL, GameConfig.PISTOL_DAMAGE, GameConfig.PISTOL_RANGE, GameConfig.PISTOL_FIRE_DELAY)
