class_name UpgradeManager
## Arma las opciones de cada nivel y aplica la elegida.

const OPTION_COUNT := 3


## Al menos dos de las tres son de las armas, y una es un arma nueva o la especial de un arma mientras quede alguna.
## Si un arma puede evolucionar, una de las tres es seguro esa.
## Las especiales de la camioneta aparecen de vez en cuando.
static func generate_options(player: Player, weapons: WeaponManager) -> Array[UpgradeOption]:
	var unique := _unique_weapon_options(weapons)
	unique.shuffle()
	var options := unique.slice(0, 1)
	var evolutions := _evolution_options(weapons)
	if not evolutions.is_empty():
		options.append(evolutions.pick_random())
	var specials := _vehicle_specials(player)
	var has_vehicle := not specials.is_empty() and randf() < GameConfig.VEHICLE_SPECIAL_CHANCE
	if has_vehicle:
		options.append(specials.pick_random())
	var others := _common_options(weapons) + unique.slice(1)
	others.shuffle()
	for option: UpgradeOption in others:
		if options.size() == OPTION_COUNT:
			break
		if option.is_vehicle_upgrade():
			if has_vehicle:
				continue
			has_vehicle = true
		options.append(option)
	options.shuffle()
	return options


static func _common_options(weapons: WeaponManager) -> Array[UpgradeOption]:
	var options: Array[UpgradeOption] = [
		UpgradeOption.new(UpgradeOption.Type.VEHICLE_HEALTH, "Blindaje +",
				"+%d Salud Máxima" % GameConfig.UPGRADE_HEALTH_AMOUNT),
		UpgradeOption.new(UpgradeOption.Type.VEHICLE_SPEED, "Motor Mejorado",
				"+%d Velocidad" % GameConfig.UPGRADE_SPEED_AMOUNT),
	]
	for weapon in weapons.weapons:
		options.append_array(_weapon_options(weapon))
	return options


static func _unique_weapon_options(weapons: WeaponManager) -> Array[UpgradeOption]:
	var options: Array[UpgradeOption] = []
	if weapons.can_add_weapon():
		for type in weapons.available_types():
			options.append(UpgradeOption.new(UpgradeOption.Type.NEW_WEAPON, Weapon.NAMES[type],
					Weapon.DESCRIPTIONS[type], type))
	for weapon in weapons.weapons:
		if weapon.level >= GameConfig.SPECIAL_WEAPON_LEVEL and not weapon.special:
			var texts: Array = UpgradeOption.WEAPON_SPECIALS[weapon.type]
			options.append(_weapon_option(weapon, UpgradeOption.Type.WEAPON_SPECIAL, texts[0], texts[1]))
	return options


static func _evolution_options(weapons: WeaponManager) -> Array[UpgradeOption]:
	var options: Array[UpgradeOption] = []
	for weapon in weapons.weapons:
		if weapon.can_evolve():
			var texts: Array = UpgradeOption.WEAPON_EVOLUTIONS[weapon.type]
			options.append(UpgradeOption.new(UpgradeOption.Type.WEAPON_EVOLUTION, texts[0], texts[1], weapon.type))
	return options


static func _vehicle_specials(player: Player) -> Array[UpgradeOption]:
	var options: Array[UpgradeOption] = []
	if player.specials.size() >= GameConfig.MAX_VEHICLE_SPECIALS:
		return options
	for type in UpgradeOption.VEHICLE_SPECIALS:
		if not player.has_special(type):
			var texts: Array = UpgradeOption.VEHICLE_SPECIALS[type]
			options.append(UpgradeOption.new(type, texts[0], texts[1]))
	return options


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
	if option.type in UpgradeOption.VEHICLE_SPECIALS:
		if player.has_special(option.type):
			return false
		player.add_special(option.type)
		return true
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
		UpgradeOption.Type.WEAPON_SPECIAL:
			if weapon.special:
				return false
			weapon.special = true
		UpgradeOption.Type.WEAPON_EVOLUTION:
			return weapon.can_evolve() and weapon.evolve()
	return true


static func _weapon_options(weapon: Weapon) -> Array[UpgradeOption]:
	var is_flamethrower := weapon.type == Weapon.Type.FLAMETHROWER
	var options: Array[UpgradeOption] = [_weapon_option(weapon, UpgradeOption.Type.WEAPON_DAMAGE, "Daño +",
			"+%d%% Daño" % _percentage(GameConfig.UPGRADE_WEAPON_DAMAGE_FACTOR))]
	if not is_flamethrower:
		options.append(_weapon_option(weapon, UpgradeOption.Type.WEAPON_FIRE_RATE, "Cadencia +",
				"+%d%% Cadencia" % _percentage(1.0 / GameConfig.UPGRADE_WEAPON_FIRE_RATE_FACTOR)))
	if weapon.type == Weapon.Type.GRENADE_LAUNCHER or weapon.type == Weapon.Type.SCRAP_MINES:
		options.append(_weapon_option(weapon, UpgradeOption.Type.WEAPON_IMPACT_AREA, "Área +",
				"+%d%% Radio" % _percentage(_area_factor(weapon))))
	elif is_flamethrower:
		options.append(_weapon_option(weapon, UpgradeOption.Type.WEAPON_IMPACT_AREA, "Alcance +",
				"+%d%% Alcance" % _percentage(_area_factor(weapon))))
		if weapon.can_upgrade_cone_angle():
			options.append(_weapon_option(weapon, UpgradeOption.Type.WEAPON_CONE_ANGLE, "Ángulo +",
					"+%d° de cono" % GameConfig.UPGRADE_FLAMETHROWER_CONE_ANGLE))
	if not is_flamethrower and weapon.type != Weapon.Type.SHOTGUN and weapon.type != Weapon.Type.SCRAP_MINES and weapon.can_upgrade_multi_target():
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
