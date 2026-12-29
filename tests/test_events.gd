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
		check(events.boon != EventManager.NONE, "de noche hay una ventaja")
		check((events.experience() > 1.0) != (events.fuel_use() < 1.0), "una sola")
		check_equal([events.weapon_damage(), events.weapon_rate()], [1.0, 1.0], "que nunca es pegar ni disparar más")
		check_near(events.zombie_damage(), GameConfig.NIGHT_ZOMBIE_DAMAGE, 0.001, "los zombis pegan más")
		check_equal(events.zombie_pace(), 1.0, "pero no van más rápido")
		seen[events.boon] = true
		events.step(FRAME, false)
		check_equal(events.boon, EventManager.NONE, "de día no hay nada")
		check_equal(events.zombie_damage(), 1.0, "y los zombis pegan lo de siempre")
		events.current = EventManager.NONE
	check_equal(seen.size(), EventManager.Boon.size(), "salen todas las ventajas")


func test_night_and_frenzy_add_up() -> void:
	var game := _quiet_game()
	game.day.moment = 0.7
	game.events.start(EventManager.Kind.FRENZY)
	# Uno para que oscurezca, otro para que los eventos se enteren y otro para que se note
	for i in 3:
		game.step(FRAME, Vector2.ZERO)
	check(game.events.boon != EventManager.NONE, "es de noche")
	game.player.damage(10.0)
	var expected := 10.0 * (GameConfig.EVENT_FRENZY_DAMAGE + GameConfig.NIGHT_ZOMBIE_DAMAGE - 1.0)
	check_near(game.player.max_health - game.player.health, expected, 0.01, "la furia y la noche se suman")


func test_lightning_ignores_the_night() -> void:
	var game := _quiet_game()
	game.day.moment = 0.7
	game.step(FRAME, Vector2.ZERO)
	game.events.warn(EventManager.Strike.LIGHTNING, game.player.position, 0.01)
	game.step(FRAME, Vector2.ZERO)
	game.step(FRAME, Vector2.ZERO)
	check(game.player.fragility > 1.0, "es de noche")
	check_near(game.player.max_health - game.player.health, GameConfig.EVENT_STORM_DAMAGE, 0.01, "el rayo pega lo mismo que de día")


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
	check_near(player.fire_rate(), GameConfig.PICKUP_FIRE_RATE * GameConfig.AMMO_BELT_RATE, 0.001, "la cinta acelera las armas, además de lo que ya acelera la camioneta")
	player.vehicle = Vehicle.of(Vehicle.Type.MOTORCYCLE)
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
	check_near(near.health, 1e6 - GameConfig.DRIFT_DAMAGE, 0.1, "el derrape barre")
	player.add_special(UpgradeOption.Type.VEHICLE_BURNOUT)
	near.position = player.position + Vector2(0, 110)
	for i in 80:
		game._gear.step(FRAME)
	player.set_movement(Vector2.UP)
	player.step(FRAME)
	game._gear.step(FRAME)
	check_near(near.health, 1e6 - GameConfig.DRIFT_DAMAGE * (1.0 + GameConfig.BURNOUT_DAMAGE), 0.1, "y con la goma quemada pega más")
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
