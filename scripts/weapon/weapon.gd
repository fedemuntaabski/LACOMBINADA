class_name Weapon
extends RefCounted
## Base de las armas: apuntan y disparan solas.

enum Type { PISTOL, LIGHT_MACHINE_GUN, GRENADE_LAUNCHER, FLAMETHROWER, SHOTGUN, SNIPER_RAILGUN, SAW_LAUNCHER, SCRAP_MINES }

const NAMES: Array[String] = [
	"Pistola", "Ametralladora Ligera", "Lanzagranadas", "Lanzallamas", "Escopeta", "Rifle de Francotirador",
	"Lanzasierras", "Minas de chatarra",
]
const DESCRIPTIONS: Array[String] = [
	"Arma básica con disparo preciso",
	"Alta cadencia de fuego, daño bajo",
	"Explosión sobre el enemigo más cercano",
	"Daño continuo en área cercana",
	"Alto daño, rango corto, %d proyectiles" % GameConfig.SHOTGUN_PROJECTILE_COUNT,
	"Daño extremo, atraviesa %d enemigos" % GameConfig.SNIPER_PENETRATION,
	"Una sierra que atraviesa todo y vuelve",
	"Tira minas alrededor, que revientan al acercarse un zombi",
]
## Cómo se llaman después de evolucionar.
const EVOLVED_NAMES: Array[String] = [
	"Mano de Dios", "Tormenta de hielo", "Lluvia de fuego", "Aliento del infierno", "Perdigonada total", "Rayo del juicio",
	"Molino de carne", "Campo minado",
]
const MIN_FIRE_DELAY := 0.05

var type: Type
var damage: float
var attack_range: float
## Segundos entre disparos.
var fire_delay: float
## Radio de la explosión, si la tiene.
var impact_area := 0.0
var target_count := 1
var multi_target_upgrades := 0
var level := 1
## Ya tiene su mejora especial (UpgradeOption.WEAPON_SPECIALS).
var special := false
## Ya evolucionó (UpgradeOption.WEAPON_EVOLUTIONS). Se cambia con evolve().
var evolved := false
## La lleva otra camioneta: con las de todos sonando no se entendería nada.
var quiet := false
## Hacia dónde apuntó por última vez.
var aim_angle := 0.0

var _cooldown := 0.0


static func create(weapon_type: Type) -> Weapon:
	match weapon_type:
		Type.LIGHT_MACHINE_GUN:
			return LightMachineGun.new()
		Type.GRENADE_LAUNCHER:
			return GrenadeLauncher.new()
		Type.FLAMETHROWER:
			return Flamethrower.new()
		Type.SHOTGUN:
			return Shotgun.new()
		Type.SNIPER_RAILGUN:
			return SniperRailgun.new()
		Type.SAW_LAUNCHER:
			return SawLauncher.new()
		Type.SCRAP_MINES:
			return ScrapMines.new()
		_:
			return Pistol.new()


func _setup(weapon_type: Type, base_damage: float, base_range: float, delay: float) -> void:
	type = weapon_type
	damage = base_damage
	attack_range = base_range
	fire_delay = delay


func get_name() -> String:
	return EVOLVED_NAMES[type] if evolved else NAMES[type]


## La evolución es el último nivel: la tarjeta aparece cuando falta solo ese.
func can_evolve() -> bool:
	return special and not evolved and level >= GameConfig.EVOLUTION_WEAPON_LEVEL - 1


## Si todavía le sirven las mejoras comunes. Guarda lugar para la especial y para la evolución, que también suman nivel.
func can_improve() -> bool:
	return not evolved and level < GameConfig.EVOLUTION_WEAPON_LEVEL - (1 if special else 2)


## La transforma, una sola vez. Devuelve si se pudo.
func evolve() -> bool:
	if evolved:
		return false
	evolved = true
	_on_evolved()
	return true


## Lo que cambia de una vez al evolucionar; el resto lo mira cada arma al disparar.
func _on_evolved() -> void:
	pass


## Avanza el arma y devuelve lo que disparó en este cuadro.
func step(delta: float, origin: Vector2, enemies: Array[Enemy]) -> Array[Projectile]:
	_cooldown -= delta
	var shots: Array[Projectile] = []
	if _cooldown > 0.0:
		return shots
	var targets := _find_targets(origin, enemies)
	if targets.is_empty():
		return shots
	aim_angle = origin.angle_to_point(targets[0].position)
	shots = _shoot(origin, targets)
	if not quiet:
		Sound.play_weapon(type)
	_cooldown = fire_delay
	return shots


func upgrade_damage(factor: float) -> void:
	damage *= factor


func upgrade_fire_rate(factor: float) -> void:
	fire_delay = maxf(fire_delay * factor, MIN_FIRE_DELAY)


func upgrade_impact_area(factor: float) -> void:
	impact_area *= factor


func can_upgrade_multi_target() -> bool:
	return multi_target_upgrades < GameConfig.MAX_MULTI_TARGET_UPGRADES


func upgrade_target_count(amount: int) -> bool:
	if not can_upgrade_multi_target():
		return false
	target_count += amount
	multi_target_upgrades += 1
	return true


func upgrade_cone_angle(_amount: float) -> bool:
	return false


func _shoot(origin: Vector2, targets: Array[Enemy]) -> Array[Projectile]:
	var shots: Array[Projectile] = []
	for target in targets:
		shots.append(_create_shot(origin, target.position))
	return shots


func _create_shot(origin: Vector2, target: Vector2) -> Projectile:
	return Projectile.new(origin, target, damage, attack_range)


## Los más cercanos al alcance, hasta `target_count`.
func _find_targets(origin: Vector2, enemies: Array[Enemy]) -> Array[Enemy]:
	var targets: Array[Enemy] = []
	var distances: Array[float] = []
	var reach := attack_range * attack_range
	# El más lejano de los elegidos, cuando ya no queda lugar: casi todos se descartan acá, sin buscarles un puesto
	var farthest := INF
	for enemy in enemies:
		var distance := origin.distance_squared_to(enemy.get_position())
		if distance > reach or distance >= farthest or not enemy.alive:
			continue
		var place := distances.bsearch(distance, false)
		if place < target_count:
			distances.insert(place, distance)
			targets.insert(place, enemy)
			if targets.size() > target_count:
				distances.pop_back()
				targets.pop_back()
			if targets.size() == target_count:
				farthest = distances[-1]
	return targets
