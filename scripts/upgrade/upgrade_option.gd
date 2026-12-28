class_name UpgradeOption
extends RefCounted
## Una de las mejoras que se ofrecen al subir de nivel.

enum Type {
	VEHICLE_HEALTH, VEHICLE_SPEED, NEW_WEAPON, WEAPON_DAMAGE, WEAPON_FIRE_RATE,
	WEAPON_IMPACT_AREA, WEAPON_MULTI_TARGET, WEAPON_CONE_ANGLE,
	VEHICLE_BUMPER, VEHICLE_MAGNET, VEHICLE_FIRE_TRAIL, VEHICLE_SHIELD, VEHICLE_TESLA, VEHICLE_ADRENALINE, VEHICLE_GAS_ENGINE,
	WEAPON_SPECIAL,
}

## Equipo de la camioneta que se consigue una sola vez: título y qué hace.
const VEHICLE_SPECIALS: Dictionary[Type, Array] = {
	Type.VEHICLE_BUMPER: ["Paragolpes con púas", "Atropellar de frente lastima a los zombis, y a vos la mitad"],
	Type.VEHICLE_MAGNET: ["Electroimán", "La experiencia viene sola desde el triple de lejos"],
	Type.VEHICLE_FIRE_TRAIL: ["Escape en llamas", "Dejás un rastro de fuego que quema a los que te siguen"],
	Type.VEHICLE_SHIELD: ["Chapa reactiva", "Frena un golpe entero cada %d segundos" % GameConfig.SHIELD_COOLDOWN],
	Type.VEHICLE_TESLA: ["Batería de alto voltaje", "Cada %d segundos, un rayo que salta entre %d zombis" % [GameConfig.TESLA_COOLDOWN, GameConfig.TESLA_JUMPS]],
	Type.VEHICLE_ADRENALINE: ["Motor al límite", "Con menos de %d %% de blindaje disparás y andás más rápido" % (GameConfig.ADRENALINE_HEALTH * 100)],
	Type.VEHICLE_GAS_ENGINE: ["Motor a gas", "La camioneta gasta la mitad de combustible"],
}
## Lo mismo para cada arma, en el orden de Weapon.Type.
const WEAPON_SPECIALS: Array[Array] = [
	["Balas con rebote", "Cada bala salta a otros %d zombis" % GameConfig.PISTOL_BOUNCES],
	["Balas de nitrógeno", "Los que reciben un tiro quedan congelados y lentos"],
	["Granadas de racimo", "Cada explosión suelta %d granadas más chicas" % GameConfig.GRENADE_CLUSTER_COUNT],
	["Napalm", "Los zombis se siguen quemando %d segundos" % GameConfig.NAPALM_DURATION],
	["Postas pesadas", "Los perdigones empujan y atraviesan al primero"],
	["Bala explosiva", "El primer zombi al que le pega revienta en área"],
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
	return type == Type.VEHICLE_HEALTH or type == Type.VEHICLE_SPEED or type in VEHICLE_SPECIALS


## Las que se consiguen una sola vez y cambian la forma de jugar.
func is_special() -> bool:
	return type == Type.WEAPON_SPECIAL or type in VEHICLE_SPECIALS
