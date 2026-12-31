class_name UpgradeManager
## Arma las opciones de cada nivel y aplica la elegida.

const OPTION_COUNT := 3


## Las tres tarjetas: la evolución de un arma, si alguna puede; un arma nueva o la especial de una, mientras queden; y
## siempre una del vehículo. Lo propio del vehículo es seguro a partir de ciertos niveles, y la especial de un arma que ya
## subió bastante, también. Si queda lugar se completa con las comunes de las armas, y si no alcanza, con premios.
##
## En algunos niveles, y cuando ya no queda nada de eso, las tres son reliquias.
static func generate_options(player: Player, weapons: WeaponManager) -> Array[UpgradeOption]:
	if _is_relic_due(player) or (has_relic_room(player) and not _has_upgrades(player, weapons)):
		return _relic_options(player)
	var unique := _unique_weapon_options(weapons)
	unique.shuffle()
	for i in unique.size():
		if unique[i].type == UpgradeOption.Type.WEAPON_SPECIAL and weapons.get_weapon(unique[i].weapon_type).level >= GameConfig.SPECIAL_WEAPON_SURE_LEVEL:
			unique.push_front(unique.pop_at(i))
			break
	var options := unique.slice(0, 1)
	var evolutions := _evolution_options(weapons)
	if not evolutions.is_empty():
		options.append(evolutions.pick_random())
	var own := _own_specials(player)
	var specials := own if _is_own_due(player) else own + _vehicle_specials(player)
	# Las comunes del vehículo; las que sobran rellenan cuando las armas ya están todas al máximo
	var spare := _common_vehicle_options(player)
	spare.shuffle()
	if not specials.is_empty() and (_is_own_due(player) or randf() < GameConfig.VEHICLE_SPECIAL_CHANCE or spare.is_empty()):
		options.append(specials.pick_random())
	elif not spare.is_empty():
		options.append(spare.pop_front())
	var others := _common_weapon_options(weapons) + unique.slice(1)
	others.shuffle()
	options.append_array(others.slice(0, OPTION_COUNT - options.size()))
	# Con las armas terminadas, lo que le falte al vehículo aparece seguro
	if options.size() < OPTION_COUNT and not specials.is_empty() and not options.any(func(option: UpgradeOption) -> bool: return option.is_special() and option.is_vehicle_upgrade()):
		options.append(specials.pick_random())
	if options.size() < OPTION_COUNT:
		spare.append_array(_prize_options())
	while options.size() < OPTION_COUNT:
		options.append(spare.pop_front())
	options.shuffle()
	return options


## Si ya consiguió todo, reliquias incluidas: subir de nivel no abre las tarjetas y le da un premio en el acto.
static func is_finished(player: Player, weapons: WeaponManager) -> bool:
	return not has_relic_room(player) and not _has_upgrades(player, weapons)


## Si le queda algo por conseguir. Las comunes del vehículo solas no cuentan: son relleno.
static func _has_upgrades(player: Player, weapons: WeaponManager) -> bool:
	return weapons.can_add_weapon() or weapons.weapons.any(func(weapon: Weapon) -> bool: return not weapon.evolved) \
			or not _own_specials(player).is_empty() or not _vehicle_specials(player).is_empty()


static func has_relic_room(player: Player) -> bool:
	return player.relics.size() < GameConfig.MAX_RELICS


## Si por el nivel ya le toca elegir una reliquia más.
static func _is_relic_due(player: Player) -> bool:
	return has_relic_room(player) and player.level >= GameConfig.RELIC_FIRST_LEVEL + player.relics.size() * GameConfig.RELIC_LEVEL_GAP


static func _relic_options(player: Player) -> Array[UpgradeOption]:
	var options: Array[UpgradeOption] = []
	for type in UpgradeOption.RELICS:
		if player.has_relic(type) or (Arena.crew == 1 and type in UpgradeOption.TEAM_RELICS):
			continue
		var option := _titled(type, UpgradeOption.RELICS[type])
		option.note = "LA %d DE %d" % [player.relics.size() + 1, GameConfig.MAX_RELICS]
		options.append(option)
	options.shuffle()
	return options.slice(0, OPTION_COUNT)


static func _prize_options() -> Array[UpgradeOption]:
	var options: Array[UpgradeOption] = []
	for type in UpgradeOption.PRIZES:
		options.append(_titled(type, UpgradeOption.PRIZES[type]))
	options.shuffle()
	return options


## El premio que más le sirve ahora mismo. A una camioneta caída no se la arregla: hay que rescatarla.
static func best_prize(player: Player) -> UpgradeOption:
	var type := UpgradeOption.Type.PRIZE_RAGE
	if player.alive and player.health < player.max_health * GameConfig.PRIZE_REPAIR_BELOW:
		type = UpgradeOption.Type.PRIZE_REPAIR
	elif player.fuel < player.max_fuel * GameConfig.PRIZE_FUEL_BELOW:
		type = UpgradeOption.Type.PRIZE_FUEL
	return _titled(type, UpgradeOption.PRIZES[type])


static func _titled(type: UpgradeOption.Type, texts: Array) -> UpgradeOption:
	return UpgradeOption.new(type, texts[0], texts[1])


## Las que todavía no llegaron a su tope.
static func _common_vehicle_options(player: Player) -> Array[UpgradeOption]:
	var options: Array[UpgradeOption] = []
	if player.health_upgrades < GameConfig.MAX_HEALTH_UPGRADES:
		options.append(UpgradeOption.new(UpgradeOption.Type.VEHICLE_HEALTH, "Vida +", "+%d Salud Máxima" % GameConfig.UPGRADE_HEALTH_AMOUNT))
		options[-1].note = "LA %d DE %d" % [player.health_upgrades + 1, GameConfig.MAX_HEALTH_UPGRADES]
	if player.speed_upgrades < GameConfig.MAX_SPEED_UPGRADES:
		options.append(UpgradeOption.new(UpgradeOption.Type.VEHICLE_SPEED, "Motor Mejorado", "+%d Velocidad" % GameConfig.UPGRADE_SPEED_AMOUNT))
		options[-1].note = "LA %d DE %d" % [player.speed_upgrades + 1, GameConfig.MAX_SPEED_UPGRADES]
	return options


static func _common_weapon_options(weapons: WeaponManager) -> Array[UpgradeOption]:
	var options: Array[UpgradeOption] = []
	for weapon in weapons.weapons:
		if weapon.can_improve():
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


## Las propias del vehículo que todavía no tiene.
static func _own_specials(player: Player) -> Array[UpgradeOption]:
	var options: Array[UpgradeOption] = []
	if not has_room(player):
		return options
	for type in player.vehicle.own:
		if not player.has_special(type):
			var texts: Array = UpgradeOption.OWN_SPECIALS[type]
			options.append(UpgradeOption.new(type, texts[0], texts[1]))
	return options


## Si ya le toca que le ofrezcan una propia sí o sí.
static func _is_own_due(player: Player) -> bool:
	var taken := _own_count(player)
	return has_room(player) and taken < player.vehicle.own.size() and ((taken == 0 and player.level >= GameConfig.OWN_FIRST_LEVEL)
			or (taken == 1 and player.level >= GameConfig.OWN_SECOND_LEVEL))


## Cuántas especiales eligió, propias o comunes. La que el vehículo trae puesta no cuenta.
static func specials_taken(player: Player) -> int:
	return player.specials.size() - int(player.vehicle.special != Vehicle.NO_SPECIAL and player.has_special(player.vehicle.special as UpgradeOption.Type))


static func has_room(player: Player) -> bool:
	return specials_taken(player) < GameConfig.MAX_VEHICLE_SPECIALS


static func _own_count(player: Player) -> int:
	var count := 0
	for type in player.vehicle.own:
		count += int(player.has_special(type))
	return count


static func _vehicle_specials(player: Player) -> Array[UpgradeOption]:
	var options: Array[UpgradeOption] = []
	if not has_room(player):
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
			if player.health_upgrades >= GameConfig.MAX_HEALTH_UPGRADES:
				return false
			player.health_upgrades += 1
			player.upgrade_max_health(GameConfig.UPGRADE_HEALTH_AMOUNT)
			return true
		UpgradeOption.Type.VEHICLE_SPEED:
			if player.speed_upgrades >= GameConfig.MAX_SPEED_UPGRADES:
				return false
			player.speed_upgrades += 1
			player.upgrade_speed(GameConfig.UPGRADE_SPEED_AMOUNT)
			return true
		UpgradeOption.Type.NEW_WEAPON:
			return weapons.add_weapon(option.weapon_type)
		UpgradeOption.Type.PRIZE_REPAIR:
			player.heal(player.max_health * GameConfig.PRIZE_REPAIR_PART)
			return true
		UpgradeOption.Type.PRIZE_FUEL:
			player.add_fuel(GameConfig.PRIZE_FUEL_AMOUNT)
			return true
		UpgradeOption.Type.PRIZE_RAGE:
			player.rage_time = GameConfig.PRIZE_RAGE_TIME
			return true
	if option.is_relic():
		if not has_relic_room(player) or player.has_relic(option.type):
			return false
		player.add_relic(option.type)
		if option.type == UpgradeOption.Type.RELIC_ALL_IN:
			weapons.strengthen(GameConfig.RELIC_ALL_IN_DAMAGE)
		return true
	if option.is_special() and option.is_vehicle_upgrade():
		if not has_room(player) or player.has_special(option.type) or (option.is_own() and option.type not in player.vehicle.own):
			return false
		player.add_special(option.type)
		if option.type == UpgradeOption.Type.VEHICLE_TURRET:
			weapons.room += GameConfig.TURRET_WEAPONS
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
