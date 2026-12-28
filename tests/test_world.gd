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
		check(vehicle.health <= Vehicle.TOP_HEALTH and vehicle.speed <= Vehicle.TOP_SPEED and vehicle.fuel_range() <= Vehicle.TOP_RANGE,
				"%s: las barras no se pasan" % vehicle.name)
		weapons[vehicle.weapon] = true
		var player := create_player(CENTER)
		player.vehicle = vehicle
		check_equal(player.health, vehicle.health, "%s: sale con el blindaje entero" % vehicle.name)
		check_equal(player.specials.size(), int(vehicle.special != Vehicle.NO_SPECIAL), "%s: su especial" % vehicle.name)
	check_equal(weapons.size(), Vehicle.ALL.size(), "cada uno sale con otra arma")


func test_station_is_built_then_fills_and_rests() -> void:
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
	check(station.is_ready(), "se armó")
	for i in ceili(GameConfig.STATION_FUEL / GameConfig.STATION_FLOW * 60.0) + 2:
		station.step(FRAME, [player])
	check_near(player.fuel, minf(GameConfig.STATION_FUEL, player.max_fuel), 0.5, "lo que cargó")
	check(station.resting, "queda vacío")
	player.fuel = 0.0
	station.step(FRAME, [player])
	check_equal(player.fuel, 0.0, "vacío no carga")
	for i in ceili(GameConfig.STATION_COOLDOWN * 60.0) + 2:
		station.step(FRAME, [])
	check(station.is_ready(), "vuelve a andar")


func test_stations_fit_in_every_arena() -> void:
	for crew in range(1, CoopSession.MAX_CREW + 1):
		Arena.fit(crew)
		var loot := LootManager.new()
		add_child(loot)
		check_equal(loot.stations.size(), GameConfig.STATION_COUNT + (crew - 1) * GameConfig.STATION_PER_TRUCK, "cuántos hay")
		for station in loot.stations:
			check(Rect2(Vector2.ZERO, Arena.size).grow(-60.0).has_point(station.position), "adentro del mapa")
	Arena.fit(1)
