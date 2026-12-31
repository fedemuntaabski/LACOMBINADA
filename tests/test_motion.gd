extends TestCase
## El movimiento del dibujo de los vehículos: es solo para verlo, tiene límites y vuelve a la calma.

const WAYS: Array[Vector2] = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2(-1, -1), Vector2.ZERO, Vector2.LEFT, Vector2(1, 1)]


func _drive(player: Player, seconds: float, direction: Vector2, delta := FRAME) -> void:
	for i in roundi(seconds / delta):
		player.set_movement(direction)
		player.step(delta)
		player.animate(delta)


func _create(type: Vehicle.Type) -> Player:
	var player := create_player(Arena.size / 2.0)
	player.vehicle = Vehicle.of(type)
	player.fuel = 100.0
	return player


func test_it_never_touches_the_game() -> void:
	for vehicle in Vehicle.ALL:
		var moving := _create(vehicle.type)
		var plain := _create(vehicle.type)
		seed(3)
		var expected := randi()
		seed(3)
		for i in 140:
			var way := WAYS[i / 20 % WAYS.size()]
			for player: Player in [moving, plain]:
				player.set_movement(way)
				player.step(FRAME)
			moving.animate(FRAME)
			moving.motion.kick(Vector2.RIGHT, 80.0)
		check_equal(moving.position, plain.position, "lugar (%s)" % vehicle.name)
		check_equal(moving.rotation, plain.rotation, "giro (%s)" % vehicle.name)
		check_equal(moving.fuel, plain.fuel, "nafta (%s)" % vehicle.name)
		check_equal(randi(), expected, "no gasta la suerte de la partida (%s)" % vehicle.name)


func test_it_turns_late_and_calms_down() -> void:
	for vehicle in Vehicle.ALL:
		var player := _create(vehicle.type)
		var motion := player.motion
		_drive(player, 1.0, Vector2.UP)
		_drive(player, FRAME, Vector2.RIGHT)
		check(motion.swing < -1.0, "el dibujo todavía mira para arriba (%s): %.2f" % [vehicle.name, motion.swing])
		_drive(player, 0.4, Vector2.RIGHT)
		check(absf(motion.swing) < 0.45, "en menos de medio segundo ya miró para el costado (%s): %.2f" % [vehicle.name, motion.swing])
		_drive(player, 0.05, Vector2.ZERO)
		check(motion._brake > 0.8, "al frenar prende las luces (%s)" % vehicle.name)
		motion.kick(Vector2.LEFT, 100.0)
		_drive(player, 3.0, Vector2.ZERO)
		check_near(motion.swing, 0.0, 0.01, "deja de girar (%s)" % vehicle.name)
		check_near(motion._shift.length(), 0.0, 0.05, "se endereza (%s)" % vehicle.name)
		check_near(motion._cargo.length(), 0.0, 0.1, "se aquieta la carga (%s)" % vehicle.name)
		check_near(motion._slide.length(), 0.0, 0.05, "vuelve a su lugar (%s)" % vehicle.name)
		check_equal(motion._brake, 0.0, "apaga las luces (%s)" % vehicle.name)


## Ni a los volantazos, ni con cuadros largos, ni con golpes seguidos se despega de donde está de verdad.
func test_it_stays_within_limits() -> void:
	for vehicle in Vehicle.ALL:
		var player := _create(vehicle.type)
		var motion := player.motion
		var limit: float = motion._feel.limit
		for i in 600:
			_drive(player, 0.05, WAYS[i * 5 % WAYS.size()], 0.05 if i % 3 else FRAME)
			motion.kick(Vector2.from_angle(i), 400.0)
			var tail := 0.0
			for point in motion._tail:
				tail = maxf(tail, point.length())
			if absf(motion.swing) > PI + 0.01 or motion._shift.length() > limit + 0.01 or motion._cargo.length() > limit + 0.01 \
					or absf(motion._bounce) > 0.051 or motion._slide.length() > 50.0 or not tail < 140.0:
				check(false, "%s se pasó: giro %.2f, carrocería %s, carga %s, rebote %.3f, corrimiento %s, tela %.0f" % [
						vehicle.name, motion.swing, motion._shift, motion._cargo, motion._bounce, motion._slide, tail])
				break


func test_appearing_elsewhere_is_not_driving() -> void:
	var player := _create(Vehicle.Type.CAR)
	_drive(player, 0.5, Vector2.ZERO)
	player.position += Vector2(700, 0)
	player.animate(FRAME)
	check_near(player.motion._pace, 0.0, 0.01, "saltar de un lado al otro no cuenta como andar")
	check(player.motion._shift.length() < 1.0, "ni la sacude")


func test_blows_and_shots_shake_it() -> void:
	var game := create_game()
	var motion := game.player.motion
	for i in 30:
		game.step(FRAME, Vector2.ZERO)
	game.player.damage(20.0)
	game.step(FRAME, Vector2.ZERO)
	check(motion._shift_speed.length() > 10.0, "un golpe la sacude: %s" % motion._shift_speed)
	for i in 120:
		game.step(FRAME, Vector2.ZERO)
	var zombie := game.enemies.create(Enemy.Type.SLOW, game.player.position + Vector2(180, 0))
	zombie.max_health = 9000.0
	zombie.health = 9000.0
	game.enemies.add_enemy(zombie)
	var most := 0.0
	for i in 60:
		game.step(FRAME, Vector2.ZERO)
		most = maxf(most, motion._shift_speed.length())
	check(most > 5.0, "un disparo la patea: %.1f" % most)
	check_near(motion.aim, PI / 2.0, 0.5, "la torreta mira hacia donde tira")


func test_ramming_shakes_it() -> void:
	var game := create_game()
	game.player.god_mode = true
	game.weapons.weapons.clear()
	for i in 40:
		game.step(FRAME, Vector2.UP)
	var zombie := game.enemies.create(Enemy.Type.SLOW, game.player.position + Vector2(0, -110))
	zombie.max_health = 9000.0
	zombie.health = 9000.0
	game.enemies.add_enemy(zombie)
	var bumped := false
	for i in 40:
		game.step(FRAME, Vector2.UP)
		bumped = bumped or game.player.motion._bump_wait > 0.0
	check(bumped, "llevarse a uno por delante se siente")
