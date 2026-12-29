class_name UpgradeOption
extends RefCounted
## Una de las mejoras que se ofrecen al subir de nivel.

enum Type {
	VEHICLE_HEALTH, VEHICLE_SPEED, NEW_WEAPON, WEAPON_DAMAGE, WEAPON_FIRE_RATE,
	WEAPON_IMPACT_AREA, WEAPON_MULTI_TARGET, WEAPON_CONE_ANGLE,
	VEHICLE_BUMPER, VEHICLE_MAGNET, VEHICLE_FIRE_TRAIL, VEHICLE_SHIELD, VEHICLE_TESLA, VEHICLE_ADRENALINE, VEHICLE_GAS_ENGINE,
	WEAPON_SPECIAL,
	WEAPON_EVOLUTION,
	VEHICLE_TOOLBOX, VEHICLE_TURRET, VEHICLE_AMMO_BELT, VEHICLE_NITRO, VEHICLE_BOOM, VEHICLE_DODGE, VEHICLE_STREAK,
	VEHICLE_BURST_ARMOR, VEHICLE_BULLDOZER,
	VEHICLE_BOTH,
	VEHICLE_TWIN_BOOM,
	VEHICLE_AIR_INTAKE, VEHICLE_CHAINS, VEHICLE_GRINDER,
}

## Equipo de la camioneta que se consigue una sola vez: título y qué hace.
const VEHICLE_SPECIALS: Dictionary[Type, Array] = {
	Type.VEHICLE_BUMPER: ["Paragolpes con púas", "Atropellar de frente lastima a los zombis, y a vos la mitad"],
	Type.VEHICLE_MAGNET: ["Electroimán", "La experiencia viene sola desde el triple de lejos"],
	Type.VEHICLE_FIRE_TRAIL: ["Escape en llamas", "Dejás un rastro de fuego que quema a los que te siguen"],
	Type.VEHICLE_SHIELD: ["Chapa reactiva", "Frena un golpe entero cada %d segundos" % GameConfig.SHIELD_COOLDOWN],
	Type.VEHICLE_TESLA: ["Batería de alto voltaje", "Cada %d segundos, un rayo que salta entre %d zombis" % [GameConfig.TESLA_COOLDOWN, GameConfig.TESLA_JUMPS]],
	Type.VEHICLE_ADRENALINE: ["Motor al límite", "Con menos de %d %% de vida disparás y andás más rápido" % (GameConfig.ADRENALINE_HEALTH * 100)],
	Type.VEHICLE_GAS_ENGINE: ["Motor a gas", "Gastás la mitad de combustible"],
}
## Las que le salen a un solo vehículo (Vehicle.own). El estampido no sale: el auto ya lo trae puesto.
const OWN_SPECIALS: Dictionary[Type, Array] = {
	Type.VEHICLE_TOOLBOX: ["Taller a bordo", "Recuperás %d de vida cada 10 segundos" % (GameConfig.TOOLBOX_REPAIR * 10.0 + 0.5)],
	Type.VEHICLE_TURRET: ["Torreta en la caja", "Te entra %d arma más y todas disparan un %d %% más rápido" % [GameConfig.TURRET_WEAPONS, (GameConfig.TURRET_FIRE_RATE - 1.0) * 100.0 + 0.5]],
	Type.VEHICLE_AMMO_BELT: ["Cinta de munición", "Todas las armas disparan un %d %% más rápido" % ((GameConfig.AMMO_BELT_RATE - 1.0) * 100.0 + 0.5)],
	Type.VEHICLE_NITRO: ["Nitro", "Cada %d segundos, un envión %d %% más rápido en el que nada te lastima" % [GameConfig.NITRO_COOLDOWN, (GameConfig.NITRO_SPEED - 1.0) * 100.0 + 0.5]],
	Type.VEHICLE_BOOM: ["Estampido", "Cada %d segundos, una onda hacia adelante: %d de daño y abre camino" % [GameConfig.BOOM_WAIT, GameConfig.BOOM_DAMAGE]],
	Type.VEHICLE_TWIN_BOOM: ["Doble escape", "El estampido también sale para atrás y pega un %d %% más" % ((GameConfig.TWIN_BOOM_DAMAGE - 1.0) * 100.0 + 0.5)],
	Type.VEHICLE_AIR_INTAKE: ["Toma de aire", "El estampido te da combustible y %d de vida por zombi que agarra" % (GameConfig.AIR_INTAKE_FUEL * GameConfig.AIR_INTAKE_REPAIR)],
	Type.VEHICLE_DODGE: ["Esquive", "El %d %% de los golpes pasa de largo" % (GameConfig.DODGE_CHANCE * 100.0 + 0.5)],
	Type.VEHICLE_STREAK: ["Racha", "Con %d segundos sin golpes llegás a disparar un %d %% más rápido" % [GameConfig.STREAK_TIME, GameConfig.STREAK_RATE * 100.0 + 0.5]],
	Type.VEHICLE_CHAINS: ["Cadenas", "Andando, %d de daño por segundo a los zombis que pasás rozando" % (GameConfig.CHAINS_DAMAGE / GameConfig.CHAINS_TICK + 0.5)],
	Type.VEHICLE_BURST_ARMOR: ["Coraza explosiva", "Cuando te pegan estalla: %d de daño alrededor, cada %d segundos" % [GameConfig.BURST_ARMOR_DAMAGE, GameConfig.BURST_ARMOR_COOLDOWN]],
	Type.VEHICLE_BULLDOZER: ["Topadora", "Atropellar pega un %d %% más y recibís solo el %d %% del golpe" % [(GameConfig.BULLDOZER_DAMAGE - 1.0) * 100.0 + 0.5, GameConfig.BULLDOZER_PROTECTION * 100.0 + 0.5]],
	Type.VEHICLE_GRINDER: ["Trituradora", "Cada zombi que aplastás te cura %d de vida en vez de %d" % [GameConfig.ARMORED_RAM_REPAIR * GameConfig.GRINDER_REPAIR, GameConfig.ARMORED_RAM_REPAIR]],
}
## Lo mismo para cada arma, en el orden de Weapon.Type.
const WEAPON_SPECIALS: Array[Array] = [
	["Balas con rebote", "Cada bala salta de un zombi a otro"],
	["Balas de nitrógeno", "Los que reciben un tiro quedan congelados y lentos"],
	["Granadas de racimo", "Cada explosión suelta %d granadas más chicas" % GameConfig.GRENADE_CLUSTER_COUNT],
	["Napalm", "Los zombis se siguen quemando %d segundos" % GameConfig.NAPALM_DURATION],
	["Postas pesadas", "Los perdigones empujan y atraviesan al primero"],
	["Bala explosiva", "El primer zombi al que le pega revienta en área"],
	["Sierra dentada", "Sierra más grande, y a la vuelta pega mucho más"],
	["Clavos", "La explosión pega más y deja lentos a los zombis"],
]
## En qué se transforma cada arma, en el orden de Weapon.Type. El nombre es el de Weapon.EVOLVED_NAMES.
const WEAPON_EVOLUTIONS: Array[Array] = [
	[Weapon.EVOLVED_NAMES[0], "Dispara una bala más y las principales rebotan más veces"],
	[Weapon.EVOLVED_NAMES[1], "Cada tiro son dos balas que atraviesan a un zombi"],
	[Weapon.EVOLVED_NAMES[2], "El racimo suelta %d granadas y prende fuego a los que toca" % GameConfig.GRENADE_EVOLUTION_CLUSTER_COUNT],
	[Weapon.EVOLVED_NAMES[3], "Quema en círculo a tu alrededor y llega más lejos"],
	[Weapon.EVOLVED_NAMES[4], "También dispara hacia atrás"],
	[Weapon.EVOLVED_NAMES[5], "Atraviesa a todos y cada impacto revienta"],
	[Weapon.EVOLVED_NAMES[6], "Tira tres sierras en abanico"],
	[Weapon.EVOLVED_NAMES[7], "Tira %d minas juntas y las vecinas explotan en cadena" % GameConfig.MINE_EVOLUTION_COUNT],
]

var type: Type
var title: String
var description: String
## Solo vale para las armas nuevas y las mejoras de arma.
var weapon_type: Weapon.Type


func _init(option_type: Type, option_title: String, option_description: String,
		option_weapon := Weapon.Type.PISTOL) -> void:
	type = option_type
	title = option_title
	description = option_description
	weapon_type = option_weapon


func is_vehicle_upgrade() -> bool:
	return type == Type.VEHICLE_HEALTH or type == Type.VEHICLE_SPEED or type == Type.VEHICLE_BOTH or type in VEHICLE_SPECIALS or is_own()


## De las que tiene un solo vehículo.
func is_own() -> bool:
	return type in OWN_SPECIALS


func is_evolution() -> bool:
	return type == Type.WEAPON_EVOLUTION


## Las que se consiguen una sola vez y cambian la forma de jugar.
func is_special() -> bool:
	return type == Type.WEAPON_SPECIAL or type in VEHICLE_SPECIALS or is_own()
