extends TestCase
## Lo que se ofrece cuando se terminan las mejoras: topes, reliquias y premios.

const CENTER := Vector2(900, 500)


## Una partida quieta, con esa reliquia puesta.
func _with_relic(type: UpgradeOption.Type) -> Game:
	var game := create_game()
	game.weapons.weapons.clear()
	game.loot.scrap.clear()
	game.player.position = CENTER
	game.player.xp_to_next_level = 1_000_000
	UpgradeManager.apply(UpgradeOption.new(type, "", ""), game.player, game.weapons)
	return game


func _add(game: Game, offset: Vector2, health := 1e6) -> Enemy:
	var enemy := SlowZombie.new(Vector2.ZERO)
	enemy.position = game.player.position + offset
	enemy.max_health = health
	enemy.health = health
	enemy.speed = 0.0
	enemy._base_speed = 0.0
	game.enemies.add_enemy(enemy)
	return enemy


func _step(game: Game, seconds: float, direction := Vector2.ZERO) -> void:
	for i in ceili(seconds / FRAME):
		game.step(FRAME, direction)


func _titles(options: Array[UpgradeOption]) -> Array[String]:
	var titles: Array[String] = []
	for option in options:
		titles.append(option.title)
	return titles


## Una partida entera de elecciones, con cada vehículo: siempre tres distintas, los topes se respetan y al final no queda nada.
func test_cards_run_out_without_filler() -> void:
	for vehicle in Vehicle.ALL:
		var player := create_player(CENTER)
		player.vehicle = vehicle
		var manager := WeaponManager.new()
		add_child(manager)
		var levels := 0
		while not UpgradeManager.is_finished(player, manager) and levels < 200:
			levels += 1
			player.level += 1
			var options := UpgradeManager.generate_options(player, manager)
			check_equal(options.size(), UpgradeManager.OPTION_COUNT, "siempre tres")
			var titles := _titles(options)
			for title in titles:
				check_equal(titles.count(title), 1, "no se repite en la misma oferta: %s" % title)
			check(options.any(func(option: UpgradeOption) -> bool:
				return option.type != UpgradeOption.Type.VEHICLE_HEALTH and option.type != UpgradeOption.Type.VEHICLE_SPEED and not option.is_prize()), "nunca es todo relleno: %s" % [titles])
			var relics := options.filter(func(option: UpgradeOption) -> bool: return option.is_relic()).size()
			check(relics == 0 or relics == 3, "las reliquias vienen de a tres")
			check(options.all(func(option: UpgradeOption) -> bool: return option.type not in UpgradeOption.TEAM_RELICS), "jugando solo no salen las de equipo")
			check(UpgradeManager.apply(options.pick_random(), player, manager), "se aplica")
		check(UpgradeManager.is_finished(player, manager), "%s: en algún momento se termina" % vehicle.name)
		check(levels > 40 and levels < 85, "%s: en %d niveles" % [vehicle.name, levels])
		check_equal(player.relics.size(), GameConfig.MAX_RELICS, "con todas sus reliquias")
		check(player.health_upgrades <= GameConfig.MAX_HEALTH_UPGRADES and player.speed_upgrades <= GameConfig.MAX_SPEED_UPGRADES, "sin pasarse de los topes")
		for weapon in manager.weapons:
			check(weapon.evolved, "todas las armas terminadas")
		check_equal(UpgradeManager.specials_taken(player), GameConfig.MAX_VEHICLE_SPECIALS, "el vehículo, con sus lugares llenos")
		check_equal(UpgradeManager.generate_options(player, manager).size(), 3, "si igual se abriera, habría tres premios")


func test_common_upgrades_have_a_limit() -> void:
	var player := create_player(CENTER)
	var manager := WeaponManager.new()
	add_child(manager)
	for i in 10:
		UpgradeManager.apply(UpgradeOption.new(UpgradeOption.Type.VEHICLE_HEALTH, "", ""), player, manager)
		UpgradeManager.apply(UpgradeOption.new(UpgradeOption.Type.VEHICLE_SPEED, "", ""), player, manager)
	check_near(player.max_health, GameConfig.PLAYER_MAX_HEALTH + GameConfig.MAX_HEALTH_UPGRADES * GameConfig.UPGRADE_HEALTH_AMOUNT, 0.01, "tope de vida")
	check_near(player.speed, GameConfig.PLAYER_SPEED + GameConfig.MAX_SPEED_UPGRADES * GameConfig.UPGRADE_SPEED_AMOUNT, 0.01, "tope de motor")
	for i in 60:
		for option in UpgradeManager.generate_options(player, manager):
			check(option.type != UpgradeOption.Type.VEHICLE_HEALTH and option.type != UpgradeOption.Type.VEHICLE_SPEED, "ya no salen")


## Llegan en su nivel, y si a alguien se le termina todo antes, en ese momento.
func test_relics_arrive_on_time_and_only_a_few() -> void:
	var player := create_player(CENTER)
	var manager := WeaponManager.new()
	add_child(manager)
	for i in GameConfig.MAX_RELICS:
		player.level = GameConfig.RELIC_FIRST_LEVEL + i * GameConfig.RELIC_LEVEL_GAP - 1
		check(not UpgradeManager.generate_options(player, manager)[0].is_relic(), "un nivel antes, no")
		player.level += 1
		var options := UpgradeManager.generate_options(player, manager)
		check(options.all(func(option: UpgradeOption) -> bool: return option.is_relic() and not player.has_relic(option.type)), "las tres doradas y ninguna repetida")
		check(UpgradeManager.apply(options[0], player, manager), "se aplica")
		check(not UpgradeManager.apply(options[0], player, manager), "una sola vez")
		check(not UpgradeManager.generate_options(player, manager)[0].is_relic(), "elegida una, vuelven las comunes")
	player.level = 99
	check(not UpgradeManager.generate_options(player, manager)[0].is_relic(), "con el cupo lleno no salen más")
	check(not UpgradeManager.apply(UpgradeOption.new(UpgradeOption.Type.RELIC_CREW, "", ""), player, manager), "ni se aplican")
	var early := create_player(CENTER)
	for type: UpgradeOption.Type in UpgradeOption.VEHICLE_SPECIALS.keys().slice(0, GameConfig.MAX_VEHICLE_SPECIALS):
		early.add_special(type)
	manager.room = 1
	manager.weapons[0].special = true
	manager.weapons[0].evolve()
	check(UpgradeManager.generate_options(early, manager)[0].is_relic(), "al que se le termina todo antes, le salen antes")
	Arena.fit(2)
	var team := 0
	for i in 60:
		for option in UpgradeManager.generate_options(early, manager):
			team += int(option.type in UpgradeOption.TEAM_RELICS)
	Arena.fit(1)
	check(team > 0, "en equipo salen también las de equipo")


func test_relic_texts_fit_the_card() -> void:
	for texts: Array in UpgradeOption.RELICS.values() + UpgradeOption.PRIZES.values():
		check(UpgradeMenu.wrap_text(texts[0], Fonts.plate, 20, UpgradeMenu.CARD_SIZE.x - 36.0, 1)[0] == texts[0], "el título en un renglón: " + texts[0])
		for line in UpgradeMenu.wrap_text(texts[1], Fonts.regular, 15, UpgradeMenu.CARD_SIZE.x - 36.0, UpgradeMenu.RELIC_LINES):
			check(not line.ends_with("..."), "entra completa: " + texts[1])


## Solo y con todo conseguido: subir de nivel da un premio y no abre nada.
func test_finished_player_gets_prizes_without_stopping() -> void:
	var game := _with_relic(UpgradeOption.Type.RELIC_DRONE)
	game.player.add_relic(UpgradeOption.Type.RELIC_BALLS)
	game.player.add_relic(UpgradeOption.Type.RELIC_ICE)
	for type: UpgradeOption.Type in UpgradeOption.VEHICLE_SPECIALS.keys().slice(0, GameConfig.MAX_VEHICLE_SPECIALS):
		game.player.add_special(type)
	game.weapons.room = 0
	game.player.add_xp(game.player.xp_to_next_level)
	check(not game.is_paused() and not game.upgrade_menu.visible, "no se frena")
	check(game.player.rage_time > 0.0, "sano y con nafta: furia")
	check_near(game.player.fire_rate(), GameConfig.PICKUP_FIRE_RATE * GameConfig.PRIZE_RAGE_RATE, 0.001, "dispara más rápido")
	_step(game, GameConfig.PRIZE_RAGE_TIME + 0.1)
	check_near(game.player.fire_rate(), GameConfig.PICKUP_FIRE_RATE, 0.001, "hasta que se le pasa")
	game.player.health = 20.0
	game.player.add_xp(game.player.xp_to_next_level)
	check_near(game.player.health, 20.0 + game.player.max_health * GameConfig.PRIZE_REPAIR_PART, 0.01, "lastimado: arreglo")
	game.player.health = game.player.max_health
	game.player.fuel = 5.0
	game.player.add_xp(game.player.xp_to_next_level)
	check(game.player.fuel >= 5.0 + GameConfig.PRIZE_FUEL_AMOUNT, "seco: nafta")
	game.player.health = 0.0
	game.player.alive = false
	check(UpgradeManager.best_prize(game.player).type != UpgradeOption.Type.PRIZE_REPAIR, "caído no se arregla solo")


func test_drone_and_balls_hurt_and_respect_bosses() -> void:
	var game := _with_relic(UpgradeOption.Type.RELIC_DRONE)
	var far := _add(game, Vector2(300, 0))
	_step(game, 1.0)
	check(far.health < 1e6, "el dron dispara solo")
	var zombie := SlowZombie.new(Vector2.ZERO)
	add_child(zombie)
	zombie.health = 1e6
	zombie.max_health = 1e6
	game.trucks[0].relics._strike(zombie, 100.0)
	var common := 1e6 - zombie.health
	zombie.is_boss = true
	game.trucks[0].relics._strike(zombie, 100.0)
	check_near(1e6 - zombie.health - common, common * GameConfig.RELIC_BOSS_DAMAGE, 0.01, "a los jefes, mucho menos")
	game = _with_relic(UpgradeOption.Type.RELIC_BALLS)
	check_near(game.player.speed, GameConfig.PLAYER_SPEED * GameConfig.RELIC_BALLS_SPEED, 0.01, "las bolas pesan")
	var near := _add(game, Vector2(GameConfig.RELIC_BALLS_ORBIT, 0))
	var out := _add(game, Vector2(330, 0))
	_step(game, 2.0)
	check(near.health < 1e6 and near.position.distance_to(CENTER) > GameConfig.RELIC_BALLS_ORBIT, "golpean y empujan")
	check_equal(out.health, 1e6, "solo a los que tocan")


## Los que mueren cerca largan la tormenta, revientan y curan. Los que mueren lejos, no.
func test_relics_that_feed_on_deaths() -> void:
	for is_near: bool in [true, false]:
		var offset := Vector2(200, 0) if is_near else Vector2(GameConfig.RELIC_DEATH_REACH + 60.0, 0)
		var game := _with_relic(UpgradeOption.Type.RELIC_STORM)
		var witness := _add(game, Vector2(0, 250))
		var fired := []
		game.trucks[0].relics.fired.connect(func(type: UpgradeOption.Type, _center: Vector2) -> void: fired.append(type))
		for i in GameConfig.RELIC_STORM_KILLS:
			_add(game, offset, 1.0).take_damage(5.0)
		_step(game, 1.0)
		check_equal(fired.size(), GameConfig.RELIC_STORM_BOLTS if is_near else 0, "rayos")
		check_equal(witness.health < 1e6, is_near, "que lastiman")
		game = _with_relic(UpgradeOption.Type.RELIC_BLOOD)
		game.player.health = 50.0
		for i in GameConfig.RELIC_BLOOD_KILLS * 3:
			_add(game, offset, 1.0).take_damage(5.0)
		_step(game, 0.1)
		check_near(game.player.health, 50.0 + (GameConfig.RELIC_BLOOD_HEAL * 3.0 if is_near else 0.0), 0.01, "cura")
	seed(3)
	var game := _with_relic(UpgradeOption.Type.RELIC_CHAIN)
	var witness := _add(game, Vector2(200, 40))
	for i in 30:
		_add(game, Vector2(200, 0), 1.0).take_damage(5.0)
	_step(game, 0.1)
	check(witness.health < 1e6, "alguno explota y le pega al de al lado")
	check(game.player.health == game.player.max_health, "a vos no")


func test_second_wind_works_once() -> void:
	var game := _with_relic(UpgradeOption.Type.RELIC_WIND)
	var near := _add(game, Vector2(160, 0))
	game.player.damage(9999.0)
	check(game.player.alive, "no cae")
	check_near(game.player.health, game.player.max_health * GameConfig.RELIC_WIND_HEALTH, 0.01, "vuelve con media vida")
	_step(game, 0.1)
	check(near.health < 1e6 and near.position.x > CENTER.x + 200.0, "y barre alrededor")
	game.player.damage(9999.0)
	check(game.player.alive, "un momento sin recibir daño")
	_step(game, GameConfig.RELIC_WIND_GRACE)
	game.player.damage(9999.0)
	check(not game.player.alive, "la segunda vez sí cae")


func test_ice_heart_freezes_when_hurt() -> void:
	var game := _with_relic(UpgradeOption.Type.RELIC_ICE)
	var near := _add(game, Vector2(150, 0))
	var far := _add(game, Vector2(500, 0))
	_step(game, 0.1)
	check(not near.is_chilled(), "si no te pegan, nada")
	game.player.damage(10.0)
	_step(game, 0.1)
	check(near.is_chilled() and not far.is_chilled(), "congela a los de cerca")
	_step(game, GameConfig.RELIC_ICE_TIME + 0.1)
	game.player.damage(10.0)
	_step(game, 0.1)
	check(not near.is_chilled(), "tarda en recargarse")


func test_all_or_nothing_hits_harder_with_half_the_health() -> void:
	var game := create_game()
	var before := game.weapons.weapons[0].damage
	UpgradeManager.apply(UpgradeOption.new(UpgradeOption.Type.RELIC_ALL_IN, "", ""), game.player, game.weapons)
	check_near(game.weapons.weapons[0].damage, before * GameConfig.RELIC_ALL_IN_DAMAGE, 0.01, "las que ya tiene")
	game.weapons.add_weapon(Weapon.Type.SHOTGUN)
	check_near(game.weapons.weapons[1].damage, Weapon.create(Weapon.Type.SHOTGUN).damage * GameConfig.RELIC_ALL_IN_DAMAGE, 0.01, "y las que consiga después")
	check_near(game.player.max_health, GameConfig.PLAYER_MAX_HEALTH * GameConfig.RELIC_ALL_IN_HEALTH, 0.01, "la mitad de la vida")
	check(game.player.health <= game.player.max_health, "sin pasarse")


func test_refinery_brings_everything_and_loads_fuel() -> void:
	var game := _with_relic(UpgradeOption.Type.RELIC_REFINERY)
	game.player.fuel = 20.0
	for corner: Vector2 in [Vector2(40, 40), Arena.size - Vector2(40, 40)]:
		game.loot.orbs.append(XPOrb.new(corner, 1, XPOrb.Rarity.NORMAL))
	_step(game, 5.0)
	check(game.loot.orbs.is_empty(), "llegan solos desde las puntas del mapa")
	check_near(game.player.fuel, 20.0 + GameConfig.RELIC_REFINERY_FUEL * 2.0, 0.01, "y cargan nafta")


## Las de equipo: el cable quema a los del medio y la yunta cura a los dos, mientras estén cerca.
func test_team_relics() -> void:
	Arena.fit(2)
	var game: Game = preload("res://scenes/game.tscn").instantiate()
	game.crew.assign([0, 1])
	add_child(game)
	game.set_process(false)
	game.enemies.spawn_enabled = false
	for truck in game.trucks:
		truck.weapons.weapons.clear()
		truck.player.god_mode = true
		truck.player.health = 50.0
	game.loot.scrap.clear()
	game.player.position = CENTER
	game.trucks[1].player.position = CENTER + Vector2(300, 0)
	game.player.add_relic(UpgradeOption.Type.RELIC_BOND)
	game.player.add_relic(UpgradeOption.Type.RELIC_CREW)
	var between := _add(game, Vector2(150, 20))
	var aside := _add(game, Vector2(150, 200))
	_step(game, 1.0)
	check(between.health < 1e6, "el cable quema al que lo cruza")
	check_equal(aside.health, 1e6, "y al de al lado no")
	check_near(game.player.health, 50.0 + GameConfig.RELIC_CREW_HEAL, 0.1, "se cura")
	check_near(game.trucks[1].player.health, 50.0 + GameConfig.RELIC_CREW_HEAL, 0.1, "y el compañero también")
	game.trucks[1].player.position = CENTER + Vector2(0, -450)
	between.position = CENTER + Vector2(0, -100)
	game.trucks[1].player.position.y = CENTER.y - GameConfig.RELIC_BOND_REACH - 40.0
	var before := between.health
	var health := game.player.health
	_step(game, 0.5)
	check(is_equal_approx(between.health, before) and is_equal_approx(game.player.health, health), "lejos se corta")
	Arena.fit(1)
