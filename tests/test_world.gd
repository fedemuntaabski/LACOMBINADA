extends TestCase
## Día y noche, partículas y tablero.

const CENTER := Vector2(800, 500)


func test_the_day_goes_around() -> void:
	var day := DayCycle.new()
	add_child(day)
	check(not day.is_night(), "arranca de día")
	var nights := 0
	var was_night := false
	for i in 240:
		day.step(GameConfig.DAY_LENGTH / 240.0)
		if day.is_night() and not was_night:
			nights += 1
		was_night = day.is_night()
	check_equal(nights, 1, "noches en un ciclo")
	check_equal(day.day, 2, "día")
	check_near(day.moment, GameConfig.DAY_START, 0.001, "momento después de un día entero")


func test_light_changes_without_jumps() -> void:
	var day := DayCycle.new()
	add_child(day)
	var before := day.ambient
	var biggest := 0.0
	for i in 2400:
		day.step(GameConfig.DAY_LENGTH / 2400.0)
		biggest = maxf(biggest, absf(day.ambient.r - before.r) + absf(day.ambient.g - before.g) + absf(day.ambient.b - before.b))
		before = day.ambient
	check(biggest < 0.02, "el salto de luz más grande fue %f" % biggest)


func test_particles_reuse_their_place() -> void:
	var pool := ParticlePool.new(4)
	add_child(pool)
	for i in 50:
		pool.emit(ParticlePool.Kind.SPARK, Vector2.ZERO, Vector2.ZERO, Vector2.ONE, 0.5, Color.WHITE)
	check_equal(pool.multimesh.instance_count, 4, "lugares")
	pool.step(0.1)
	check(pool.visible, "se ven mientras viven")
	pool.step(0.5)
	check(pool.is_idle() and not pool.visible, "se dejan de dibujar cuando terminan")


func test_shake_has_a_limit_and_stops() -> void:
	var effects := EffectLayer.new()
	add_child(effects)
	for i in 30:
		effects.add_explosion(Vector2.ZERO, 90.0)
	check(effects.shake <= EffectLayer.MAX_EXPLOSION_SHAKE, "temblor de %f" % effects.shake)
	effects.add_shake(100.0)
	check_near(effects.shake, EffectLayer.MAX_SHAKE, 0.001, "tope del temblor")
	effects.add_explosion(Vector2.ZERO, 90.0)
	check_near(effects.shake, EffectLayer.MAX_SHAKE, 0.001, "una explosión no corta un temblor más fuerte")
	for i in 120:
		effects.step(FRAME)
	check_equal(effects.shake_offset(), Vector2.ZERO, "temblor después de dos segundos")


func test_shake_can_be_turned_down() -> void:
	var before: float = Settings.shake
	var effects := EffectLayer.new()
	add_child(effects)
	effects.add_shake(8.0)
	effects.step(FRAME)
	Settings.shake = 1.0
	var full := effects.shake_offset()
	Settings.shake = 0.5
	check_near(effects.shake_offset().length(), full.length() / 2.0, 0.001, "a la mitad")
	Settings.shake = 0.0
	check_equal(effects.shake_offset(), Vector2.ZERO, "apagado")
	Settings.shake = before


func test_hud_only_redraws_what_changed() -> void:
	var game := create_game()
	var hud: GameHUD = game.hud
	hud._process(FRAME)
	var texts := hud._texts_state
	hud._process(FRAME)
	check_equal(hud._texts_state, texts, "sin cambios")
	game.enemies.total_kills += 1
	hud._process(FRAME)
	check(hud._texts_state != texts, "se entera de una baja nueva")


func test_vehicles_are_different_and_fit() -> void:
	check_equal(Vehicle.ALL.size(), Vehicle.Type.size(), "están todos")
	var weapons := {}
	for vehicle in Vehicle.ALL:
		check(vehicle.half_hitbox.length() <= Player.REACH, "%s: la cuenta rápida de los choques lo cubre entero" % vehicle.name)
		check(vehicle.health <= Vehicle.TOP_HEALTH and vehicle.speed <= Vehicle.TOP_SPEED and vehicle.armor <= Vehicle.TOP_ARMOR and vehicle.tank <= Vehicle.TOP_TANK,
				"%s: las barras no se pasan" % vehicle.name)
		check(vehicle.fuel_range() >= 29.9, "%s: no hay que parar a cargar a cada rato" % vehicle.name)
		weapons[vehicle.weapon] = true
		var player := create_player(CENTER)
		player.vehicle = vehicle
		check_equal(player.health, vehicle.health, "%s: sale con la vida entera" % vehicle.name)
		check_equal([player.fuel, player.max_fuel], [vehicle.tank, vehicle.tank], "%s: y con su tanque lleno" % vehicle.name)
		player.specials.clear()
		player.damage(20.0)
		check_near(vehicle.health - player.health, 20.0 * (1.0 - vehicle.armor), 0.01, "%s: la chapa frena su parte" % vehicle.name)
		player.vehicle = vehicle
		check_equal(player.specials.size(), int(vehicle.special != Vehicle.NO_SPECIAL), "%s: su especial" % vehicle.name)
		check_equal(vehicle.own.size(), 3, "%s: tiene tres mejoras propias" % vehicle.name)
		for type in vehicle.own:
			check(type in UpgradeOption.OWN_SPECIALS, "%s: con su tarjeta" % vehicle.name)
			check_equal(Vehicle.owner_of(type), vehicle, "%s: y de nadie más" % vehicle.name)
	check_equal(weapons.size(), Vehicle.ALL.size(), "cada uno sale con otra arma")


func test_double_plating_stops_more() -> void:
	var player := create_player(CENTER)
	player.vehicle = Vehicle.of(Vehicle.Type.ARMORED)
	player.add_special(UpgradeOption.Type.VEHICLE_PLATING)
	player.damage(20.0)
	check_near(player.max_health - player.health, 20.0 * (1.0 - GameConfig.ARMORED_ARMOR - GameConfig.PLATING_ARMOR), 0.01, "el acero doble")
	# Un golpe de 6 llega como 3,3: igual es un golpe y la chapa reactiva lo frena
	var before := player.health
	player.add_special(UpgradeOption.Type.VEHICLE_SHIELD)
	player.damage(6.0)
	check_equal(player.health, before, "la chapa reactiva mira el golpe antes del blindaje")


func test_station_is_built_then_breaks_when_empty() -> void:
	var station := FuelStation.new(CENTER)
	add_child(station)
	var player := create_player(CENTER)
	player.fuel = 0.0
	player.position = CENTER + Vector2(GameConfig.STATION_REACH + 10.0, 0)
	for i in 300:
		station.step(FRAME, [player])
	check_equal(station.built, 0.0, "de lejos no se arma")
	player.position = CENTER
	for i in ceili(GameConfig.STATION_BUILD_TIME * 60.0) + 1:
		station.step(FRAME, [player])
	check(station.is_built() and not station.is_spent(), "se armó")
	for i in ceili(GameConfig.STATION_FUEL / GameConfig.STATION_FLOW * 60.0) + 2:
		station.step(FRAME, [player])
	check_near(player.fuel, minf(GameConfig.STATION_FUEL, player.max_fuel), 0.5, "lo que cargó")
	check(station.is_spent(), "queda vacío")


func test_station_breaks_when_left() -> void:
	var station := FuelStation.new(CENTER)
	add_child(station)
	var player := create_player(CENTER)
	station.built = 1.0
	for i in 600:
		station.step(FRAME, [])
	check(not station.is_spent(), "sin usar no se rompe")
	player.fuel = 50.0
	station.step(FRAME, [player])
	check(not station.is_spent(), "mientras carga sigue ahí")
	for i in ceili(GameConfig.STATION_LEFT_TIME * 60.0) + 1:
		station.step(FRAME, [])
	check(station.is_spent(), "lo dejaron a medias")


func test_used_station_moves_somewhere_else() -> void:
	var loot := LootManager.new()
	add_child(loot)
	var player := create_player(CENTER)
	loot.players.append(player)
	check_equal(loot.stations.size(), 1, "uno solo")
	var broken := [0]
	loot.station_broken.connect(func(_center: Vector2) -> void: broken[0] += 1)
	var old := loot.stations[0].position
	player.position = old
	player.fuel = 0.0
	for i in ceili((GameConfig.STATION_BUILD_TIME + GameConfig.STATION_FUEL / GameConfig.STATION_FLOW + 1.0) * 60.0):
		loot.step(FRAME)
	check_equal(broken[0], 1, "se rompió")
	check(loot.stations.is_empty() and loot.best_station(old) == null, "no queda ninguno")
	for i in ceili(GameConfig.STATION_RESPAWN_TIME * 60.0) + 1:
		loot.step(FRAME)
	check_equal(loot.stations.size(), 1, "aparece otro")
	check(loot.stations.size() == 1 and loot.stations[0].position.distance_to(old) > 300.0, "en otro lado")


func test_stations_fit_in_every_arena() -> void:
	for crew in range(1, CoopSession.MAX_CREW + 1):
		Arena.fit(crew)
		var loot := LootManager.new()
		add_child(loot)
		check_equal(loot.stations.size(), LootManager.station_count(), "cuántos hay")
		for station in loot.stations:
			check(Rect2(Vector2.ZERO, Arena.size).grow(-60.0).has_point(station.position), "adentro del mapa")
	Arena.fit(1)
