extends TestCase

const CENTER := Vector2(900, 500)


func test_grenade_explodes_on_arrival() -> void:
	var enemies: Array[Enemy] = []
	var zombie := SlowZombie.new(CENTER)
	add_child(zombie)
	var grenade := Grenade.new(CENTER - Vector2(300, 0), CENTER, 50.0, 1000.0, 100.0)
	var explosions := []
	grenade.exploded.connect(func(center: Vector2, _radius: float) -> void: explosions.append(center))
	for i in 600:
		grenade.step(FRAME)
		if not grenade.active:
			grenade.finish(enemies)
			break
	check_equal(explosions.size(), 1, "explosiones")
	check(explosions[0].distance_to(CENTER) < 20.0, "explota donde estaba el objetivo")


func test_grenade_damages_the_group() -> void:
	var manager := WeaponManager.new()
	add_child(manager)
	manager.weapons = [GrenadeLauncher.new()]
	var enemies: Array[Enemy] = []
	for i in 3:
		var zombie := SlowZombie.new(CENTER + Vector2(60, i * 30.0))
		zombie.max_health = 9999.0
		zombie.health = 9999.0
		add_child(zombie)
		enemies.append(zombie)
	for i in 120:
		manager.step(FRAME, CENTER, enemies)
	for zombie in enemies:
		check(zombie.health < zombie.max_health, "la explosión alcanza a todos")


func test_machine_gun_beats_the_pistol() -> void:
	var gun := LightMachineGun.new()
	var pistol := Pistol.new()
	check(gun.damage < pistol.damage, "pega menos por bala")
	check(gun.damage / gun.fire_delay > pistol.damage / pistol.fire_delay, "pega más por segundo")


func test_sniper_pierces_each_enemy_once() -> void:
	var enemies: Array[Enemy] = []
	for i in GameConfig.SNIPER_PENETRATION + 2:
		var zombie := SlowZombie.new(CENTER + Vector2(80 + i * 60.0, -30))
		zombie.max_health = 99999.0
		zombie.health = 99999.0
		add_child(zombie)
		enemies.append(zombie)
	var target := Vector2(CENTER.x + 1000.0, enemies[0].position.y)
	var shot := SniperShot.new(Vector2(CENTER.x, target.y), target, 10.0, 1000.0, GameConfig.SNIPER_PENETRATION)
	for i in 200:
		shot.step(1.0 / 240.0)
		if shot.active:
			shot.check_hits(enemies)
	var damaged := enemies.filter(func(enemy: Enemy) -> bool: return enemy.health < enemy.max_health)
	check_equal(damaged.size(), GameConfig.SNIPER_PENETRATION, "enemigos atravesados")
	for enemy: Enemy in damaged:
		check_near(enemy.health, 99989.0, 0.01, "un solo impacto por enemigo")


func test_piercing_bullet_stops_at_a_shield() -> void:
	var armored := ArmoredZombie.new(CENTER + Vector2(80, -19))
	add_child(armored)
	armored.step(1.0 / 60.0, CENTER)
	var bullet := Projectile.new(CENTER, CENTER + Vector2(400, 0), 10.0, 400.0)
	bullet.pierce = 3
	for i in 60:
		bullet.step(1.0 / 240.0)
		if bullet.active and bullet.check_hits([armored]):
			break
	check(bullet.blocked and not bullet.active, "rebota y se termina")
	check_equal(armored.health, armored.max_health, "vida del blindado")
	check(armored.shield < armored.max_shield, "le pega al escudo")


func test_shotgun_fires_every_pellet() -> void:
	var enemies: Array[Enemy] = [SlowZombie.new(CENTER)]
	add_child(enemies[0])
	var shots := Shotgun.new().step(FRAME, CENTER - Vector2(50, 0), enemies)
	check_equal(shots.size(), GameConfig.SHOTGUN_PROJECTILE_COUNT, "perdigones")


func test_no_more_than_the_maximum_weapons() -> void:
	var manager := WeaponManager.new()
	add_child(manager)
	for type: Weapon.Type in Weapon.Type.values():
		manager.add_weapon(type)
	check_equal(manager.weapons.size(), GameConfig.MAX_WEAPONS, "armas")
	check(not manager.add_weapon(Weapon.Type.PISTOL), "no se repite un arma")


func test_descriptions_match_the_balance() -> void:
	check(str(GameConfig.SHOTGUN_PROJECTILE_COUNT) in Weapon.DESCRIPTIONS[Weapon.Type.SHOTGUN], "perdigones")
	check(str(GameConfig.SNIPER_PENETRATION) in Weapon.DESCRIPTIONS[Weapon.Type.SNIPER_RAILGUN], "penetración")


func test_every_upgrade_does_what_its_card_says() -> void:
	for type: Weapon.Type in Weapon.Type.values():
		var player := create_player(CENTER)
		var manager := WeaponManager.new()
		add_child(manager)
		manager.weapons = [Weapon.create(type)]
		for option in UpgradeManager._weapon_options(manager.weapons[0]):
			var weapon := manager.weapons[0]
			var before := _stat(weapon, option.type)
			var level := weapon.level
			check(UpgradeManager.apply(option, player, manager), "se aplica " + option.title)
			check_equal(weapon.level, level + 1, "nivel después de " + option.title)
			var after := _stat(weapon, option.type)
			var number := option.description.to_int()
			var gain := roundi((after / before - 1.0) * 100.0) if "%" in option.description else roundi(after - before)
			check_equal(gain, number, option.title)


func _stat(weapon: Weapon, type: UpgradeOption.Type) -> float:
	match type:
		UpgradeOption.Type.WEAPON_DAMAGE:
			return weapon.damage
		UpgradeOption.Type.WEAPON_FIRE_RATE:
			return 1.0 / weapon.fire_delay
		UpgradeOption.Type.WEAPON_IMPACT_AREA:
			return weapon.attack_range if weapon is Flamethrower else weapon.impact_area
		UpgradeOption.Type.WEAPON_CONE_ANGLE:
			return weapon.cone_angle
		_:
			return weapon.target_count


## Dispara un arma con su mejora especial contra zombis que no se mueren.
func _fire_special(type: Weapon.Type, places: Array[Vector2], seconds: float) -> Array[Enemy]:
	var manager := WeaponManager.new()
	add_child(manager)
	manager.weapons = [Weapon.create(type)]
	manager.weapons[0].special = true
	var enemies: Array[Enemy] = []
	for place in places:
		var enemy := SlowZombie.new(Vector2.ZERO)
		enemy.position = CENTER + place
		enemy.max_health = 1e6
		enemy.health = 1e6
		add_child(enemy)
		enemies.append(enemy)
	for i in int(seconds * 60):
		manager.step(FRAME, CENTER, enemies)
	check(manager.accuracy() <= 100.0, "puntería")
	return enemies


func _hurt(enemy: Enemy) -> bool:
	return enemy.health < enemy.max_health


func test_special_upgrades_of_each_weapon() -> void:
	var bounced := _fire_special(Weapon.Type.PISTOL, [Vector2(100, 0), Vector2(100, 150)], 0.8)
	check(_hurt(bounced[0]) and _hurt(bounced[1]), "la bala rebota al segundo")
	var cold := _fire_special(Weapon.Type.LIGHT_MACHINE_GUN, [Vector2(100, 0)], 0.5)
	check(cold[0]._chill_timer > 0.0, "queda congelado")
	var cluster := _fire_special(Weapon.Type.GRENADE_LAUNCHER, [Vector2(150, 0), Vector2(200, 78)], 1.5)
	check(_hurt(cluster[1]), "el racimo llega más lejos")
	var burnt := _fire_special(Weapon.Type.FLAMETHROWER, [Vector2(80, 0)], 0.3)
	check(burnt[0]._burn_timer > 0.0, "se sigue quemando")
	var pushed := _fire_special(Weapon.Type.SHOTGUN, [Vector2(60, 0), Vector2(125, 0)], 0.6)
	check(pushed[0].position.x > CENTER.x + 65.0 and _hurt(pushed[1]), "empuja y atraviesa")
	var blast := _fire_special(Weapon.Type.SNIPER_RAILGUN, [Vector2(200, 0), Vector2(200, 70)], 0.8)
	check(_hurt(blast[0]) and _hurt(blast[1]), "la bala revienta en área")
	var sawed := _fire_special(Weapon.Type.SAW_LAUNCHER, [Vector2(80, 0), Vector2(150, 0)], GameConfig.SAW_FIRE_DELAY * 0.95)
	var both_ways := GameConfig.SAW_DAMAGE * (1.0 + GameConfig.SAW_SPECIAL_RETURN_FACTOR)
	for enemy in sawed:
		check_near(enemy.max_health - enemy.health, both_ways, 0.1, "la sierra pega a la ida y a la vuelta")
	var nailed := _fire_special(Weapon.Type.SCRAP_MINES, [Vector2(150, 0)], 1.0)
	check(_hurt(nailed[0]) and nailed[0].is_chilled(), "la mina revienta y frena")


func test_mines_land_around_and_never_under() -> void:
	for evolved: bool in [false, true]:
		for corner: Vector2 in [CENTER, Vector2.ZERO, Arena.size, Vector2(0, Arena.size.y)]:
			var origin := Player.clamped_to_world(corner)
			var weapon := ScrapMines.new()
			var reflection := ScrapMines.new()
			weapon.evolved = evolved
			reflection.evolved = evolved
			var enemy := FastZombie.new(Vector2.ZERO)
			add_child(enemy)
			for i in 60:
				# De todos lados, desde encima del vehículo hasta el borde del alcance
				enemy.position = origin + Vector2.from_angle(i * 2.4) * (i * GameConfig.MINE_RANGE / 60.0)
				var mines := weapon._shoot(origin, [enemy])
				var mirrored := reflection._shoot(origin, [enemy])
				check_equal(mines.size(), GameConfig.MINE_EVOLUTION_COUNT if evolved else 1, "cuántas tira")
				for j in mines.size():
					var mine: ScrapMine = mines[j]
					check_equal(mine.position, origin, "sale del vehículo")
					mine.step(GameConfig.MINE_THROW_TIME)
					mirrored[j].step(GameConfig.MINE_THROW_TIME)
					var distance := mine.position.distance_to(origin)
					check(distance >= GameConfig.MINE_THROW_MIN - 0.01, "nunca debajo: a %.0f" % distance)
					check(distance <= GameConfig.MINE_THROW_MAX + GameConfig.MINE_EVOLUTION_GAP + 0.01, "ni lejos: a %.0f" % distance)
					check(Rect2(Vector2.ZERO, Arena.size).has_point(mine.position), "dentro del mapa")
					check_equal(mirrored[j].position, mine.position, "en el mismo lugar para todos")


func test_mine_waits_where_the_zombie_is_going() -> void:
	var manager := WeaponManager.new()
	add_child(manager)
	manager.weapons = [ScrapMines.new()]
	var enemy := FastZombie.new(Vector2.ZERO)
	add_child(enemy)
	enemy.position = CENTER + Vector2(240, 0)
	enemy.max_health = 1e6
	enemy.health = 1e6
	for i in ceili((GameConfig.MINE_THROW_TIME + GameConfig.MINE_ARM_TIME) * 60.0) + 2:
		enemy.step(FRAME, CENTER)
		manager.step(FRAME, CENTER, [enemy])
	check(_hurt(enemy), "le explota apenas se arma")


## El centro de un jefe queda lejos aunque la esté pisando: el daño se cuenta desde el cuerpo.
func test_mine_hurts_the_biggest_boss() -> void:
	var enemy := SlowZombie.new(Vector2.ZERO)
	add_child(enemy)
	enemy.size = GameConfig.FINAL_BOSS_SIZE
	enemy.max_health = 1e6
	enemy.health = 1e6
	enemy.position = CENTER + Vector2(GameConfig.MINE_TRIGGER_RADIUS + enemy.size / 2.0 - 1.0, 0)
	var enemies: Array[Enemy] = [enemy]
	var mine := ScrapMine.new(CENTER + Vector2(-100, 0), CENTER, 50.0, GameConfig.MINE_EXPLOSION_RADIUS)
	for i in 60:
		mine.step(FRAME)
		if mine.active:
			mine.check_hits(enemies)
	check(mine.has_burst(), "la pisa")
	check(mine.finish(enemies) and enemy.max_health - enemy.health >= 25.0, "y le duele")


func test_saw_bites_big_ones_more_than_once() -> void:
	var small := SlowZombie.new(Vector2.ZERO)
	var big := SlowZombie.new(Vector2.ZERO)
	big.size = GameConfig.BRUISER_BOSS_SIZE
	var launcher := SawLauncher.new()
	launcher.home = CENTER
	for enemy: Enemy in [small, big]:
		add_child(enemy)
		enemy.position = CENTER + Vector2(100, 0)
		enemy.max_health = 1e6
		enemy.health = 1e6
		var enemies: Array[Enemy] = [enemy]
		var blade := launcher._create_shot(CENTER, enemy.position)
		for i in 180:
			blade.step(FRAME)
			if blade.active:
				blade.check_hits(enemies)
		check(not blade.active, "vuelve")
	check_near(small.max_health - small.health, GameConfig.SAW_DAMAGE * 2.0, 0.1, "a uno común, una vez de ida y otra de vuelta")
	check(big.max_health - big.health >= GameConfig.SAW_DAMAGE * 4.0 - 0.1, "a uno grande, más veces")


func test_mine_does_nothing_in_the_air() -> void:
	var place := CENTER + Vector2(120, 0)
	var mine := ScrapMine.new(CENTER, place, 50.0, 100.0)
	var enemy := SlowZombie.new(Vector2.ZERO)
	add_child(enemy)
	enemy.position = place
	var enemies: Array[Enemy] = [enemy]
	mine.step(GameConfig.MINE_THROW_TIME * 0.9)
	mine.chain_from(place, 500.0)
	mine.check_hits(enemies)
	check(mine.active and mine.is_flying(), "en el aire ni explota ni encadena")
	mine.step(GameConfig.MINE_THROW_TIME * 0.2)
	check_equal(mine.position, place, "cayó en su lugar")
	mine.step(GameConfig.MINE_ARM_TIME * 0.9)
	mine.check_hits(enemies)
	check(mine.active, "todavía no está armada")
	mine.step(GameConfig.MINE_ARM_TIME * 0.2)
	mine.check_hits(enemies)
	check(not mine.active, "recién ahí revienta")


func test_mines_chain_once_and_have_a_limit() -> void:
	var weapon := ScrapMines.new()
	weapon.evolve()
	var target := SlowZombie.new(CENTER + Vector2(150, 0))
	add_child(target)
	var thrown: Array[Projectile] = []
	for i in 6:
		thrown.append_array(weapon._shoot(CENTER, [target]))
	check_equal(thrown.filter(func(mine: Projectile) -> bool: return mine.active).size(), GameConfig.MINE_MAX_COUNT, "máximo de minas")
	var manager := WeaponManager.new()
	add_child(manager)
	manager.weapons.clear()
	for mine in weapon._shoot(CENTER, [target]):
		manager._add_projectile(mine)
	for i in 60:
		manager.step(FRAME, CENTER, [])
	check_equal(manager.projectile_count(), GameConfig.MINE_EVOLUTION_COUNT, "esperan en el piso")
	# Al lado de la primera, del lado de afuera: las otras dos no lo alcanzan a ver
	var first: Vector2 = manager._projectiles[0].position
	var middle := (manager._projectiles[0].position + manager._projectiles[1].position + manager._projectiles[2].position) / 3.0
	var enemy := SlowZombie.new(Vector2.ZERO)
	add_child(enemy)
	enemy.position = first + middle.direction_to(first) * (GameConfig.MINE_TRIGGER_RADIUS + enemy.size / 2.0 - 2.0)
	enemy.max_health = 1e6
	enemy.health = 1e6
	manager.step(FRAME, CENTER, [enemy])
	check_equal(manager.projectile_count(), GameConfig.MINE_EVOLUTION_COUNT - 1, "revienta solo la que tocó")
	for i in ceili(GameConfig.MINE_CHAIN_DELAY * 60.0) + 1:
		manager.step(FRAME, CENTER, [enemy])
	check_equal(manager.projectile_count(), 0, "y las vecinas la siguen")


func test_cards_offer_something_unique_once() -> void:
	var player := create_player(CENTER)
	var manager := WeaponManager.new()
	add_child(manager)
	manager.weapons[0].level = GameConfig.SPECIAL_WEAPON_LEVEL
	var taken := {}
	for i in 300:
		var options := UpgradeManager.generate_options(player, manager)
		check_equal(options.size(), 3, "tarjetas")
		for option in options:
			if option.is_special() or option.type == UpgradeOption.Type.NEW_WEAPON:
				check(not taken.has(option.title), "no se repite " + option.title)
				check(UpgradeManager.apply(option, player, manager), "se aplica " + option.title)
				taken[option.title] = true
				break
	check_equal(UpgradeManager.specials_taken(player), GameConfig.MAX_VEHICLE_SPECIALS, "especiales de la camioneta, propias y comunes juntas")
	var turret := GameConfig.TURRET_WEAPONS if player.has_special(UpgradeOption.Type.VEHICLE_TURRET) else 0
	check_equal(manager.weapons.size(), GameConfig.MAX_WEAPONS + turret, "la torreta suma un arma")
	check(manager.weapons.all(func(weapon: Weapon) -> bool: return weapon.special or weapon.level < GameConfig.SPECIAL_WEAPON_LEVEL), "especiales de las armas")


func test_always_a_weapon_and_a_vehicle_card() -> void:
	var player := create_player(CENTER)
	var manager := WeaponManager.new()
	add_child(manager)
	var with_special := 0
	for i in 1000:
		var vehicle := 0
		var weapon_unique := 0
		for option in UpgradeManager.generate_options(player, manager):
			vehicle += int(option.is_vehicle_upgrade())
			weapon_unique += int(option.type == UpgradeOption.Type.NEW_WEAPON)
			with_special += int(option.type in UpgradeOption.VEHICLE_SPECIALS or option.is_own())
		check_equal(vehicle, 1, "siempre una tarjeta de la camioneta")
		check(weapon_unique >= 1, "siempre un arma nueva mientras entren más")
	check_near(with_special / 1000.0, GameConfig.VEHICLE_SPECIAL_CHANCE, 0.06, "cada cuánto aparece una especial de la camioneta")


func test_special_descriptions_fit_the_card() -> void:
	for texts: Array in UpgradeOption.VEHICLE_SPECIALS.values() + UpgradeOption.OWN_SPECIALS.values() + UpgradeOption.WEAPON_SPECIALS:
		for line in UpgradeMenu.wrap_text(texts[1], Fonts.regular, 15, UpgradeMenu.CARD_SIZE.x - 36.0):
			check(not line.ends_with("..."), "entra completa: " + texts[1])
	for type in UpgradeOption.WEAPON_SPECIALS.size():
		for line in UpgradeMenu.wrap_text("%s: %s" % [Weapon.NAMES[type], UpgradeOption.WEAPON_SPECIALS[type][0]], Fonts.plate, 20, UpgradeMenu.CARD_SIZE.x - 36.0):
			check(not line.ends_with("..."), "entra el título: " + UpgradeOption.WEAPON_SPECIALS[type][0])


func test_evolution_needs_level_and_special_and_comes_once() -> void:
	var player := create_player(CENTER)
	for type: Weapon.Type in Weapon.Type.values():
		var manager := WeaponManager.new()
		add_child(manager)
		var weapon := Weapon.create(type)
		manager.weapons = [weapon]
		weapon.level = GameConfig.EVOLUTION_WEAPON_LEVEL
		check(_offered_evolution(player, manager) == null, "sin la especial no aparece")
		weapon.special = true
		weapon.level = GameConfig.EVOLUTION_WEAPON_LEVEL - 2
		check(_offered_evolution(player, manager) == null, "sin el nivel no aparece")
		weapon.level = GameConfig.EVOLUTION_WEAPON_LEVEL - 1
		for i in 30:
			check(_offered_evolution(player, manager) != null, "aparece asegurada")
		var option := _offered_evolution(player, manager)
		var multi := weapon.multi_target_upgrades
		check(UpgradeManager.apply(option, player, manager), "se aplica " + option.title)
		check_equal(weapon.level, GameConfig.EVOLUTION_WEAPON_LEVEL, "queda en el último nivel")
		check_equal(weapon.get_name(), option.title, "cambia de nombre")
		check_equal(weapon.multi_target_upgrades, multi, "no gasta multi-objetivo")
		check(not UpgradeManager.apply(option, player, manager), "no se repite")
		check(_offered_evolution(player, manager) == null, "no vuelve a aparecer")


## Con todo conseguido solo quedan vida y velocidad.
func test_only_stats_when_everything_is_done() -> void:
	var player := create_player(CENTER)
	var manager := WeaponManager.new()
	add_child(manager)
	var stats: Array[UpgradeOption.Type] = [UpgradeOption.Type.VEHICLE_HEALTH, UpgradeOption.Type.VEHICLE_SPEED, UpgradeOption.Type.VEHICLE_BOTH]
	var is_done := false
	for i in 200:
		player.level += 1
		var options := UpgradeManager.generate_options(player, manager)
		check_equal(options.size(), 3, "siempre tres")
		if options.all(func(option: UpgradeOption) -> bool: return option.type in stats):
			is_done = true
			break
		for option in options:
			if option.type not in stats:
				check(UpgradeManager.apply(option, player, manager), "se aplica %s" % option.title)
				break
	check(is_done, "en algún momento se consigue todo")
	for weapon in manager.weapons:
		check(weapon.evolved, "todas las armas terminadas")
	check_equal(UpgradeManager.specials_taken(player), GameConfig.MAX_VEHICLE_SPECIALS, "el vehículo, con sus lugares llenos")
	var health := player.max_health
	var speed := player.speed
	UpgradeManager.apply(UpgradeOption.new(UpgradeOption.Type.VEHICLE_BOTH, "", ""), player, manager)
	check(player.max_health > health and player.speed > speed, "la puesta a punto suma las dos cosas")


func test_only_three_vehicle_specials() -> void:
	for vehicle in Vehicle.ALL:
		var player := create_player(CENTER)
		player.vehicle = vehicle
		var manager := WeaponManager.new()
		add_child(manager)
		var taken := 0
		for i in 120:
			player.level += 1
			var options := UpgradeManager.generate_options(player, manager)
			for option in options:
				if option.is_special() and option.is_vehicle_upgrade():
					taken += int(UpgradeManager.apply(option, player, manager))
		check_equal(taken, GameConfig.MAX_VEHICLE_SPECIALS, "%s: tres especiales y ninguna más" % vehicle.name)
		check_equal(player.specials.size(), taken + int(vehicle.special != Vehicle.NO_SPECIAL), "%s: además de la de fábrica" % vehicle.name)
		for type in vehicle.own:
			if not player.has_special(type):
				check(not UpgradeManager.apply(UpgradeOption.new(type, "", ""), player, manager), "%s: la cuarta no entra" % vehicle.name)


func test_weapon_special_is_sure_after_a_while() -> void:
	var player := create_player(CENTER)
	var manager := WeaponManager.new()
	add_child(manager)
	manager.weapons[0].level = GameConfig.SPECIAL_WEAPON_SURE_LEVEL
	for i in 40:
		var options := UpgradeManager.generate_options(player, manager)
		check(options.any(func(option: UpgradeOption) -> bool: return option.type == UpgradeOption.Type.WEAPON_SPECIAL), "aparece segura")


## Jugando de verdad: cualquier arma llega a evolucionar, en el último nivel, y ahí no se le ofrece nada más.
func test_weapons_end_evolved_at_the_last_level() -> void:
	var player := create_player(CENTER)
	var manager := WeaponManager.new()
	add_child(manager)
	for i in 400:
		var options := UpgradeManager.generate_options(player, manager)
		check_equal(options.size(), 3, "siempre hay tres tarjetas")
		for option in options:
			var weapon := manager.get_weapon(option.weapon_type)
			if weapon != null and not option.is_vehicle_upgrade():
				check(not weapon.evolved, "al máximo no se mejora más")
		player.level += 1
		UpgradeManager.apply(options.pick_random(), player, manager)
	for weapon in manager.weapons:
		check(weapon.evolved and weapon.level == GameConfig.EVOLUTION_WEAPON_LEVEL, "%s terminó en el nivel %d" % [weapon.get_name(), weapon.level])


func test_own_upgrades_only_for_their_vehicle() -> void:
	for vehicle in Vehicle.ALL:
		var player := create_player(CENTER)
		player.vehicle = vehicle
		var manager := WeaponManager.new()
		add_child(manager)
		player.level = GameConfig.OWN_FIRST_LEVEL
		for i in 40:
			var own := UpgradeManager.generate_options(player, manager).filter(func(option: UpgradeOption) -> bool: return option.is_own())
			check_equal(own.size(), 1, "%s: segura en el nivel %d" % [vehicle.name, player.level])
			check(own.is_empty() or own[0].type in vehicle.own, "%s: y es suya" % vehicle.name)
		var strange: UpgradeOption.Type = UpgradeOption.Type.VEHICLE_NITRO if vehicle.type != Vehicle.Type.CAR else UpgradeOption.Type.VEHICLE_DODGE
		check(not UpgradeManager.apply(UpgradeOption.new(strange, "", ""), player, manager), "%s: la de otro no se puede" % vehicle.name)


func _offered_evolution(player: Player, manager: WeaponManager) -> UpgradeOption:
	var options := UpgradeManager.generate_options(player, manager)
	check_equal(options.size(), 3, "tarjetas")
	for option in options:
		if option.is_evolution():
			return option
	return null


func test_evolved_weapons_hit_harder() -> void:
	for type: Weapon.Type in Weapon.Type.values():
		var gain := _crowd_damage(type, true) / _crowd_damage(type, false)
		check(gain >= 1.4 and gain <= 1.8, "%s mejora x%.2f" % [Weapon.EVOLVED_NAMES[type], gain])


## Daño a zombis repartidos alrededor de la camioneta, con todas las armas en su versión especial.
func _crowd_damage(type: Weapon.Type, evolved: bool) -> float:
	var manager := WeaponManager.new()
	add_child(manager)
	manager.weapons = [Weapon.create(type)]
	manager.weapons[0].special = true
	if evolved:
		manager.weapons[0].evolve()
	var enemies: Array[Enemy] = []
	var places: Array[Vector2] = []
	for i in 24:
		var enemy := SlowZombie.new(Vector2.ZERO)
		# En espiral, para que haya cerca y lejos en todas las direcciones
		enemy.position = CENTER + Vector2.from_angle(i * 2.4) * (65.0 + i * 7.0)
		places.append(enemy.position)
		enemy.max_health = 1e6
		enemy.health = 1e6
		add_child(enemy)
		enemies.append(enemy)
	for i in 60 * 20:
		manager.step(FRAME, CENTER, enemies)
		for j in enemies.size():
			enemies[j].update_buff(FRAME)
			# El empujón no los saca: la horda vuelve
			enemies[j].position = places[j]
	check(manager.accuracy() <= 100.0, "puntería")
	var total := 0.0
	for enemy in enemies:
		total += enemy.max_health - enemy.health
	return total


func test_evolution_texts_fit_the_card() -> void:
	for texts: Array in UpgradeOption.WEAPON_EVOLUTIONS:
		check_equal(UpgradeMenu.wrap_text(texts[0], Fonts.plate, 20, UpgradeMenu.CARD_SIZE.x - 36.0).size(), 1, "título en un renglón")
		for line in UpgradeMenu.wrap_text(texts[1], Fonts.regular, 15, UpgradeMenu.CARD_SIZE.x - 36.0):
			check(not line.ends_with("..."), "entra completa: " + texts[1])
