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
	PRIZE_REPAIR,
	VEHICLE_TWIN_BOOM,
	VEHICLE_AIR_INTAKE, VEHICLE_CHAINS, VEHICLE_GRINDER,
	RELIC_DRONE, RELIC_BALLS, RELIC_STORM, RELIC_CHAIN, RELIC_BLOOD, RELIC_ICE, RELIC_WIND, RELIC_ALL_IN, RELIC_REFINERY,
	RELIC_BOND, RELIC_CREW,
	PRIZE_FUEL, PRIZE_RAGE,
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
## Las reliquias: doradas, únicas, y cada jugador se lleva unas pocas en toda la partida.
const RELICS: Dictionary[Type, Array] = {
	Type.RELIC_DRONE: ["Dron guardián", "Te sigue a todos lados y les dispara solo a los que se acercan"],
	Type.RELIC_BALLS: ["Bolas de demolición", "Dos bolas con púas giran a tu alrededor. Pesan: andás un %d %% más lento" % ((1.0 - GameConfig.RELIC_BALLS_SPEED) * 100.0 + 0.5)],
	Type.RELIC_STORM: ["Tormenta propia", "Cada %d zombis que mueren cerca tuyo caen %d rayos del cielo" % [GameConfig.RELIC_STORM_KILLS, GameConfig.RELIC_STORM_BOLTS]],
	Type.RELIC_CHAIN: ["Reacción en cadena", "Uno de cada %d zombis que mueren cerca tuyo explota, y puede hacer explotar a otros" % roundi(1.0 / GameConfig.RELIC_CHAIN_CHANCE)],
	Type.RELIC_BLOOD: ["Tanque de sangre", "Cada %d zombis que mueren cerca tuyo recuperás %d de vida" % [GameConfig.RELIC_BLOOD_KILLS, GameConfig.RELIC_BLOOD_HEAL]],
	Type.RELIC_ICE: ["Corazón de hielo", "Cuando te lastiman congelás a todos los que tenés cerca. Se recarga en %d segundos" % GameConfig.RELIC_ICE_COOLDOWN],
	Type.RELIC_WIND: ["Segundo aliento", "Una sola vez: cuando estás por caer volvés con media vida y una explosión"],
	Type.RELIC_ALL_IN: ["Todo o nada", "Tus armas pegan un %d %% más fuerte, pero te queda la mitad de la vida" % ((GameConfig.RELIC_ALL_IN_DAMAGE - 1.0) * 100.0 + 0.5)],
	Type.RELIC_REFINERY: ["Refinería", "La experiencia de todo el mapa viene sola, y cada orbe que juntás te carga nafta"],
	Type.RELIC_BOND: ["Cable pelado", "Un rayo te une a los compañeros que tenés cerca y quema a los zombis que lo cruzan"],
	Type.RELIC_CREW: ["Buena yunta", "Al lado de un compañero, los dos recuperan %d de vida cada 10 segundos" % (GameConfig.RELIC_CREW_HEAL * 10.0 + 0.5)],
}
## Las que no sirven de nada jugando solo.
const TEAM_RELICS: Array[Type] = [Type.RELIC_BOND, Type.RELIC_CREW]
## Premios que se cobran en el momento. Salen cuando ya no queda nada mejor.
const PRIZES: Dictionary[Type, Array] = {
	Type.PRIZE_REPAIR: ["Arreglo rápido", "Recuperás ahora mismo el %d %% de la vida" % (GameConfig.PRIZE_REPAIR_PART * 100.0 + 0.5)],
	Type.PRIZE_FUEL: ["Bidón lleno", "+%d de nafta ahora mismo" % GameConfig.PRIZE_FUEL_AMOUNT],
	Type.PRIZE_RAGE: ["Furia", "Disparás un %d %% más rápido durante %d segundos" % [(GameConfig.PRIZE_RAGE_RATE - 1.0) * 100.0 + 0.5, GameConfig.PRIZE_RAGE_TIME]],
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
## Un renglón al pie de la tarjeta, si hace falta: cuántas lleva y cuántas entran.
var note := ""


func _init(option_type: Type, option_title: String, option_description: String,
		option_weapon := Weapon.Type.PISTOL) -> void:
	type = option_type
	title = option_title
	description = option_description
	weapon_type = option_weapon


func is_vehicle_upgrade() -> bool:
	return type == Type.VEHICLE_HEALTH or type == Type.VEHICLE_SPEED or type in VEHICLE_SPECIALS or is_own() or is_relic() or is_prize()


## De las que tiene un solo vehículo.
func is_own() -> bool:
	return type in OWN_SPECIALS


func is_relic() -> bool:
	return type in RELICS


func is_prize() -> bool:
	return type in PRIZES


func is_evolution() -> bool:
	return type == Type.WEAPON_EVOLUTION


## Las que se consiguen una sola vez y cambian la forma de jugar.
func is_special() -> bool:
	return type == Type.WEAPON_SPECIAL or type in VEHICLE_SPECIALS or is_own()
