class_name Pistol
extends Weapon
## Arma inicial.


func _init() -> void:
	_setup(Type.PISTOL, GameConfig.PISTOL_DAMAGE, GameConfig.PISTOL_RANGE, GameConfig.PISTOL_FIRE_DELAY)


## Evolucionada suma balas más flojas; si no hay más blancos, van a los mismos.
func _shoot(origin: Vector2, targets: Array[Enemy]) -> Array[Projectile]:
	if not evolved:
		return super(origin, targets)
	var shots: Array[Projectile] = []
	var main_count := mini(targets.size(), target_count - GameConfig.PISTOL_EVOLUTION_EXTRA_SHOTS)
	for i in main_count:
		shots.append(_create_shot(origin, targets[i].position))
	for i in GameConfig.PISTOL_EVOLUTION_EXTRA_SHOTS:
		var target := targets[(main_count + i) % targets.size()]
		shots.append(Projectile.new(origin, target.position, damage * GameConfig.PISTOL_EVOLUTION_EXTRA_DAMAGE, attack_range))
	return shots


## Los blancos de más no gastan mejoras de multi-objetivo.
func _on_evolved() -> void:
	target_count += GameConfig.PISTOL_EVOLUTION_EXTRA_SHOTS


func _create_shot(origin: Vector2, target: Vector2) -> Projectile:
	var shot := super(origin, target)
	shot.bounces = GameConfig.PISTOL_BOUNCES if special else 0
	if evolved:
		shot.bounces += GameConfig.PISTOL_EVOLUTION_BOUNCES
	return shot
