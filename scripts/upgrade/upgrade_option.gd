class_name UpgradeOption
extends RefCounted
## Una de las mejoras que se ofrecen al subir de nivel.

enum Type {
	VEHICLE_HEALTH, VEHICLE_SPEED, NEW_WEAPON, WEAPON_DAMAGE, WEAPON_FIRE_RATE,
	WEAPON_IMPACT_AREA, WEAPON_MULTI_TARGET, WEAPON_CONE_ANGLE,
}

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
	return type == Type.VEHICLE_HEALTH or type == Type.VEHICLE_SPEED
