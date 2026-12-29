extends TestCase
## Los eventos, la noche y lo propio de cada vehículo.


func _quiet_game() -> Game:
	var game := create_game()
	game.enemies.spawn_enabled = false
	game.enemies.current_wave = 1
	game.weapons.weapons.clear()
	return game


func _zombie(game: Game, place: Vector2) -> Enemy:
	var zombie := game.enemies.create(Enemy.Type.SLOW, Vector2.ZERO)
	zombie.position = game.player.position + place
	zombie.max_health = 1e6
	zombie.health = 1e6
	game.enemies.add_enemy(zombie)
	return zombie


func test_events_come_one_at_a_time() -> void:
	var events := EventManager.new()
	events.set_seed(5)
	add_child(events)
	var kinds: Array[int] = []
	events.started.connect(func(kind: EventManager.Kind, _place: Vector2) -> void: kinds.append(kind))
	events.step(GameConfig.EVENT_FIRST_WAIT - 0.1, false)
	check(kinds.is_empty(), "el primero tarda")
	for i in 20:
		events.step(0.2, false)
		check(events.current != EventManager.NONE, "empezó")
		events.step(GameConfig.EVENT_TIME, false)
		check_equal(events.current, EventManager.NONE, "terminó")
		events.step(GameConfig.EVENT_WAIT - 0.1, false)
	check_equal(kinds.size(), 20, "cuántos hubo")
	for i in range(1, kinds.size()):
		check(kinds[i] != kinds[i - 1], "no se repite el mismo dos veces seguidas")


func test_frenzy_hurts_everyone_more() -> void:
	var game := _quiet_game()
	var zombie := _zombie(game, Vector2(600, 0))
	game.events.start(EventManager.Kind.FRENZY)
	game.step(FRAME, Vector2.ZERO)
	zombie.take_damage(100.0)
	check_near(1e6 - zombie.health, 100.0 * GameConfig.EVENT_FRENZY_DAMAGE, 0.1, "al zombi")
	game.player.damage(10.0)
	check_near(game.player.max_health - game.player.health, 10.0 * GameConfig.EVENT_FRENZY_DAMAGE, 0.01, "a la camioneta")
	game.events.time_left = 0.0
	game.step(FRAME, Vector2.ZERO)
	game.step(FRAME, Vector2.ZERO)
	check_equal(Enemy.weakness, 1.0, "al terminar vuelve todo a la normalidad")


func test_rush_speeds_up_everyone() -> void:
	var game := _quiet_game()
	var before := game.player.current_speed()
	game.events.start(EventManager.Kind.RUSH)
	game.step(FRAME, Vector2.ZERO)
	check_near(game.player.current_speed(), before * GameConfig.EVENT_RUSH_SPEED, 0.01, "la camioneta")
	check_equal(game.enemies.pace, GameConfig.EVENT_RUSH_SPEED, "los zombis")


func test_lightning_warns_then_hits() -> void:
	var game := _quiet_game()
	var zombie := _zombie(game, Vector2(GameConfig.EVENT_STORM_RADIUS * 1.05, 0))
	game.events.warn(EventManager.Strike.LIGHTNING, game.player.position, 0.5)
	for i in 28:
		game.step(FRAME, Vector2.ZERO)
	check_equal(game.player.health, game.player.max_health, "primero avisa")
	for i in 4:
		game.step(FRAME, Vector2.ZERO)
	check(game.player.health < game.player.max_health and zombie.health < 1e6, "después cae sobre todos")


func test_bombs_spare_the_truck() -> void:
	var game := _quiet_game()
	var zombie := _zombie(game, Vector2(500, 0))
	game.events.warn(EventManager.Strike.BOMB, game.player.position, 0.01)
	game.events.warn(EventManager.Strike.BOMB, zombie.position, 0.01)
	game.step(FRAME, Vector2.ZERO)
	check_equal(game.player.health, game.player.max_health, "a la camioneta no")
	check(zombie.health < 1e6, "al zombi sí")


func test_stampede_and_supplies() -> void:
	var game := _quiet_game()
	game.events.start(EventManager.Kind.STAMPEDE)
	game.step(FRAME, Vector2.ZERO)
	check(game.enemies.enemies.size() >= GameConfig.EVENT_STAMPEDE_COUNT, "llegan todos juntos: %d" % game.enemies.enemies.size())
	check_equal(game.enemies.bounty, GameConfig.EVENT_STAMPEDE_XP, "y dejan más experiencia")
	var scrap := game.loot.scrap.size()
	game.events.start(EventManager.Kind.SUPPLIES)
	check_equal(game.loot.scrap.size(), scrap + GameConfig.EVENT_SUPPLIES, "cayó la chatarra")
	check(game.events.has_supplies(), "la flecha los señala")
	game.loot.scrap.clear()
	check(not game.events.has_supplies(), "hasta que se juntan")


func test_night_gives_and_takes() -> void:
	var events := EventManager.new()
	add_child(events)
	var seen := {}
	for i in 60:
		events.step(FRAME, true)
		check(events.boon != EventManager.NONE and events.bane != EventManager.NONE, "de noche hay una de cada una")
		var better := [events.weapon_damage(), events.weapon_rate(), events.experience(), 1.0 / events.fuel_use()].filter(func(value: float) -> bool: return value > 1.0)
		var worse := [events.zombie_damage(), events.zombie_pace(), events.horde()].filter(func(value: float) -> bool: return value > 1.0)
		check_equal([better.size(), worse.size()], [1, 1], "una ventaja y una desventaja")
		seen[Vector2i(events.boon, events.bane)] = true
		events.step(FRAME, false)
		check(events.boon == EventManager.NONE and events.bane == EventManager.NONE, "de día no hay nada")
		events.current = EventManager.NONE
	check(seen.size() > 6, "van cambiando: %d" % seen.size())


func test_own_gear_of_each_vehicle() -> void:
	var game := _quiet_game()
	var player := game.player
	var near := _zombie(game, Vector2(110, 0))
	player.health = 50.0
	player.add_special(UpgradeOption.Type.VEHICLE_TOOLBOX)
	for i in 60:
		game._gear.step(FRAME)
	check_near(player.health, 50.0 + GameConfig.TOOLBOX_REPAIR, 0.01, "el taller repara")
	player.add_special(UpgradeOption.Type.VEHICLE_AMMO_BELT)
	check_near(player.fire_rate(), GameConfig.AMMO_BELT_RATE, 0.001, "la cinta acelera las armas")
	player.specials.clear()
	player.add_special(UpgradeOption.Type.VEHICLE_STREAK)
	player.unhurt_time = GameConfig.STREAK_TIME
	check_near(player.fire_rate(), 1.0 + GameConfig.STREAK_RATE, 0.001, "la racha al máximo")
	player.damage(1.0)
	check_equal(player.fire_rate(), 1.0, "un golpe la corta")
	player.specials.clear()
	player.add_special(UpgradeOption.Type.VEHICLE_NITRO)
	player.set_movement(Vector2.UP)
	player.step(GameConfig.NITRO_COOLDOWN)
	check_near(player.current_speed(), player.speed * GameConfig.NITRO_SPEED, 0.01, "el nitro empuja")
	var health := player.health
	player.damage(20.0)
	check_equal(player.health, health, "y mientras dura no le pegan")
	player.step(GameConfig.NITRO_TIME)
	player.specials.clear()
	near.position = player.position + Vector2(110, 0)
	player.add_special(UpgradeOption.Type.VEHICLE_DRIFT)
	for way: Vector2 in [Vector2.UP, Vector2.RIGHT]:
		player.set_movement(way)
		player.step(FRAME)
		game._gear.step(FRAME)
	check(near.health < 1e6, "el derrape barre")
	player.specials.clear()
	var before := near.health
	near.position = player.position + Vector2(110, 0)
	player.add_special(UpgradeOption.Type.VEHICLE_BURST_ARMOR)
	player.damage(10.0)
	game._gear.step(FRAME)
	check(near.health < before, "la coraza revienta")
	player.specials.clear()
	player.add_special(UpgradeOption.Type.VEHICLE_DODGE)
	player.max_health = 1e6
	player.health = 1e6
	for i in 1000:
		player.damage(10.0)
	check_near((1e6 - player.health) / 10000.0, 1.0 - GameConfig.DODGE_CHANCE, 0.06, "el esquive deja pasar los demás")
