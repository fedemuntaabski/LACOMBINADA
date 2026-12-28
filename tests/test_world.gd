extends TestCase
## Día y noche, partículas y tablero.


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
	check(effects.shake <= EffectLayer.MAX_SHAKE, "temblor de %f" % effects.shake)
	for i in 120:
		effects.step(FRAME)
	check_equal(effects.shake_offset(), Vector2.ZERO, "temblor después de dos segundos")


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
