class_name UpgradeManager
## Arma las opciones de cada nivel y aplica la elegida.

const OPTION_COUNT := 3


static func generate_options(weapons: WeaponManager) -> Array[UpgradeOption]:
	var options: Array[UpgradeOption] = [
		UpgradeOption.new(UpgradeOption.Type.VEHICLE_HEALTH, "Blindaje +",
				"+%d Salud Máxima" % GameConfig.UPGRADE_HEALTH_AMOUNT),
		UpgradeOption.new(UpgradeOption.Type.VEHICLE_SPEED, "Motor Mejorado",
				"+%d Velocidad" % GameConfig.UPGRADE_SPEED_AMOUNT),
	]
	if weapons.can_add_weapon():
		for type in weapons.available_types():
			options.append(UpgradeOption.new(UpgradeOption.Type.NEW_WEAPON, Weapon.NAMES[type],
					Weapon.DESCRIPTIONS[type], type))
	for weapon in weapons.weapons:
		options.append_array(_weapon_options(weapon))
	options.shuffle()
	return options.slice(0, OPTION_COUNT)


## Devuelve si la mejora se pudo aplicar.
static func apply(option: UpgradeOption, player: Player, weapons: WeaponManager) -> bool:
	match option.type:
		UpgradeOption.Type.VEHICLE_HEALTH:
			player.upgrade_max_health(GameConfig.UPGRADE_HEALTH_AMOUNT)
			return true
		UpgradeOption.Type.VEHICLE_SPEED:
			player.upgrade_speed(GameConfig.UPGRADE_SPEED_AMOUNT)
			return true
		UpgradeOption.Type.NEW_WEAPON:
			return weapons.add_weapon(option.weapon_type)
	var weapon := weapons.get_weapon(option.weapon_type)
	if weapon == null or not _upgrade_weapon(option.type, weapon):
		return false
	weapon.level += 1
	return true


static func _upgrade_weapon(type: UpgradeOption.Type, weapon: Weapon) -> bool:
	match type:
		UpgradeOption.Type.WEAPON_DAMAGE:
			weapon.upgrade_damage(GameConfig.UPGRADE_WEAPON_DAMAGE_FACTOR)
		UpgradeOption.Type.WEAPON_FIRE_RATE:
			weapon.upgrade_fire_rate(GameConfig.UPGRADE_WEAPON_FIRE_RATE_FACTOR)
		UpgradeOption.Type.WEAPON_IMPACT_AREA:
			weapon.upgrade_impact_area(_area_factor(weapon))
		UpgradeOption.Type.WEAPON_MULTI_TARGET:
			return weapon.upgrade_target_count(GameConfig.UPGRADE_WEAPON_TARGET_COUNT)
		UpgradeOption.Type.WEAPON_CONE_ANGLE:
			return weapon.upgrade_cone_angle(GameConfig.UPGRADE_FLAMETHROWER_CONE_ANGLE)
	return true


static func _weapon_options(weapon: Weapon) -> Array[UpgradeOption]:
	var is_flamethrower := weapon.type == Weapon.Type.FLAMETHROWER
	var options: Array[UpgradeOption] = [_weapon_option(weapon, UpgradeOption.Type.WEAPON_DAMAGE, "Daño +",
			"+%d%% Daño" % _percentage(GameConfig.UPGRADE_WEAPON_DAMAGE_FACTOR))]
	if not is_flamethrower:
		options.append(_weapon_option(weapon, UpgradeOption.Type.WEAPON_FIRE_RATE, "Cadencia +",
				"+%d%% Cadencia" % _percentage(1.0 / GameConfig.UPGRADE_WEAPON_FIRE_RATE_FACTOR)))
	if weapon.type == Weapon.Type.GRENADE_LAUNCHER:
		options.append(_weapon_option(weapon, UpgradeOption.Type.WEAPON_IMPACT_AREA, "Área +",
				"+%d%% Radio" % _percentage(_area_factor(weapon))))
	elif is_flamethrower:
		options.append(_weapon_option(weapon, UpgradeOption.Type.WEAPON_IMPACT_AREA, "Alcance +",
				"+%d%% Alcance" % _percentage(_area_factor(weapon))))
		if weapon.can_upgrade_cone_angle():
			options.append(_weapon_option(weapon, UpgradeOption.Type.WEAPON_CONE_ANGLE, "Ángulo +",
					"+%d° de cono" % GameConfig.UPGRADE_FLAMETHROWER_CONE_ANGLE))
	if not is_flamethrower and weapon.type != Weapon.Type.SHOTGUN and weapon.can_upgrade_multi_target():
		options.append(_weapon_option(weapon, UpgradeOption.Type.WEAPON_MULTI_TARGET, "Multi-Objetivo",
				"+%d Objetivo Simultáneo" % GameConfig.UPGRADE_WEAPON_TARGET_COUNT))
	return options


static func _weapon_option(weapon: Weapon, type: UpgradeOption.Type, title: String, description: String) -> UpgradeOption:
	return UpgradeOption.new(type, "%s: %s" % [weapon.get_name(), title], description, weapon.type)


static func _area_factor(weapon: Weapon) -> float:
	if weapon.type == Weapon.Type.FLAMETHROWER:
		return GameConfig.UPGRADE_FLAMETHROWER_RANGE_FACTOR
	return GameConfig.UPGRADE_WEAPON_AREA_FACTOR


static func _percentage(factor: float) -> int:
	return roundi((factor - 1.0) * 100.0)
