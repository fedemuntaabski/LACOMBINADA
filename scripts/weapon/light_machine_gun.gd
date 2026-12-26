class_name LightMachineGun
extends Weapon
## Dispara rápido. Su sonido es un bucle que dura mientras haya enemigos al alcance.


func _init() -> void:
	_setup(Type.LIGHT_MACHINE_GUN, GameConfig.LMG_DAMAGE, GameConfig.LMG_RANGE, GameConfig.LMG_FIRE_DELAY)


func step(delta: float, origin: Vector2, enemies: Array[Enemy]) -> Array[Projectile]:
	Sound.set_weapon_loop(type, not _find_targets(origin, enemies).is_empty())
	return super(delta, origin, enemies)


func _create_shot(origin: Vector2, target: Vector2) -> Projectile:
	return Projectile.new(origin, target, damage, attack_range, GameConfig.PROJECTILE_SPEED * 1.2, 6.0)


func _play_shot() -> void:
	pass
