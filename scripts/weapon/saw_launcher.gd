class_name SawLauncher
extends Weapon
## Tira discos de sierra que van y vuelven.

## Dónde está la camioneta: ahí vuelven las sierras.
var home := Vector2.ZERO


func _init() -> void:
	_setup(Type.SAW_LAUNCHER, GameConfig.SAW_DAMAGE, GameConfig.SAW_RANGE, GameConfig.SAW_FIRE_DELAY)


func step(delta: float, origin: Vector2, enemies: Array[Enemy]) -> Array[Projectile]:
	home = origin
	return super(delta, origin, enemies)


func _shoot(origin: Vector2, targets: Array[Enemy]) -> Array[Projectile]:
	var shots := super(origin, targets)
	if evolved:
		var spread := deg_to_rad(GameConfig.SAW_EVOLUTION_SPREAD_ANGLE)
		for side: float in [-spread, spread]:
			var blade := _create_shot(origin, origin + Vector2.from_angle(aim_angle + side))
			blade.damage *= GameConfig.SAW_EVOLUTION_SIDE_DAMAGE
			shots.append(blade)
	return shots


func _create_shot(origin: Vector2, target: Vector2) -> Projectile:
	var blade_size := GameConfig.SAW_SIZE * (GameConfig.SAW_SPECIAL_SIZE_FACTOR if special else 1.0)
	var blade := SawBlade.new(self, origin, target, damage, attack_range, blade_size)
	if special:
		blade.return_factor = GameConfig.SAW_SPECIAL_RETURN_FACTOR
	return blade
