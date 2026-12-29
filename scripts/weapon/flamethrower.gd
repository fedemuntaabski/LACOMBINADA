class_name Flamethrower
extends Weapon
## Quema en forma de cono, sin proyectiles, a todo lo que esté cerca.

## Distancia del centro de la camioneta a la que sale la llama.
const NOZZLE_DISTANCE := 50.0

## Apertura del cono, en grados.
var cone_angle := GameConfig.FLAMETHROWER_CONE_ANGLE
## Apertura en la que quema con toda la fuerza: evolucionada, alrededor quema menos.
var _core_angle := 0.0
var active := false
var nozzle := Vector2.ZERO

var _tick_timer := 0.0


func _init() -> void:
	_setup(Type.FLAMETHROWER, GameConfig.FLAMETHROWER_DAMAGE, GameConfig.FLAMETHROWER_RANGE,
			GameConfig.FLAMETHROWER_TICK_RATE)


func step(delta: float, origin: Vector2, enemies: Array[Enemy]) -> Array[Projectile]:
	var targets := _find_targets(origin, enemies)
	active = not targets.is_empty()
	if not quiet:
		Sound.set_flame(active)
	if active:
		aim_angle = origin.angle_to_point(targets[0].position)
		nozzle = origin if evolved else origin + Vector2.from_angle(aim_angle) * NOZZLE_DISTANCE
		_tick_timer += delta
		if _tick_timer >= fire_delay:
			_tick_timer = 0.0
			_burn(origin, enemies)
	return []


## La mejora de área alarga la llama.
func upgrade_impact_area(factor: float) -> void:
	attack_range *= factor


func can_upgrade_cone_angle() -> bool:
	return cone_angle < GameConfig.FLAMETHROWER_MAX_CONE_ANGLE


func upgrade_cone_angle(amount: float) -> bool:
	if not can_upgrade_cone_angle():
		return false
	cone_angle = minf(cone_angle + amount, GameConfig.FLAMETHROWER_MAX_CONE_ANGLE)
	return true


## Quema en círculo completo.
func _on_evolved() -> void:
	_core_angle = cone_angle
	cone_angle = 360.0
	attack_range *= GameConfig.FLAMETHROWER_EVOLUTION_RANGE_FACTOR


func _burn(origin: Vector2, enemies: Array[Enemy]) -> void:
	for enemy in enemies:
		var distance := origin.distance_to(enemy.position)
		if not enemy.alive or distance > attack_range:
			continue
		var turn := absf(angle_difference(aim_angle, origin.angle_to_point(enemy.position)))
		if evolved or turn <= deg_to_rad(cone_angle / 2.0):
			var side := 1.0
			if evolved and turn > deg_to_rad(_core_angle / 2.0):
				side = GameConfig.FLAMETHROWER_EVOLUTION_SIDE_DAMAGE
			var reached := enemy.hit_from(damage * side * (1.0 - distance / attack_range * 0.2), enemy.position - origin)
			if special and reached:
				enemy.ignite(damage * side * GameConfig.NAPALM_DAMAGE_FACTOR, GameConfig.NAPALM_DURATION)
