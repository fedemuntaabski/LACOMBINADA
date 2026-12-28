class_name GrenadeLauncher
extends Weapon
## Lanza granadas que explotan en área.


func _init() -> void:
	_setup(Type.GRENADE_LAUNCHER, GameConfig.GRENADE_DAMAGE, GameConfig.GRENADE_RANGE, GameConfig.GRENADE_FIRE_DELAY)
	impact_area = GameConfig.GRENADE_EXPLOSION_RADIUS


func _create_shot(origin: Vector2, target: Vector2) -> Projectile:
	var grenade := Grenade.new(origin, target, damage, attack_range, impact_area)
	grenade.is_cluster = special
	if evolved:
		grenade.cluster_count = GameConfig.GRENADE_EVOLUTION_CLUSTER_COUNT
		grenade.burn = damage * GameConfig.GRENADE_EVOLUTION_BURN_FACTOR
	return grenade
