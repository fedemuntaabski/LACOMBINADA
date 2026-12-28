class_name LightMachineGun
extends Weapon
## Dispara rápido y pega poco por bala.


func _init() -> void:
	_setup(Type.LIGHT_MACHINE_GUN, GameConfig.LMG_DAMAGE, GameConfig.LMG_RANGE, GameConfig.LMG_FIRE_DELAY)


## Evolucionada, cada tiro son dos balas a la par.
func _shoot(origin: Vector2, targets: Array[Enemy]) -> Array[Projectile]:
	if not evolved:
		return super(origin, targets)
	var shots: Array[Projectile] = []
	for target in targets:
		var side := origin.direction_to(target.position).orthogonal() * GameConfig.LMG_EVOLUTION_GAP / 2.0
		shots.append(_create_shot(origin + side, target.position + side))
		shots.append(_create_shot(origin - side, target.position - side))
	return shots


func _create_shot(origin: Vector2, target: Vector2) -> Projectile:
	var shot := Projectile.new(origin, target, damage, attack_range, GameConfig.PROJECTILE_SPEED * 1.2, 6.0)
	shot.chill = GameConfig.LMG_CHILL_TIME if special else 0.0
	if evolved:
		shot.damage *= GameConfig.LMG_EVOLUTION_DAMAGE
		shot.pierce = GameConfig.LMG_EVOLUTION_PIERCE
	return shot
