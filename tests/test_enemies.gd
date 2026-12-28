extends TestCase

const CENTER := Vector2(900, 500)


## Un contador de los golpes que recibe la camioneta.
func _count_hits(player: Player) -> Array:
	var hits := [0]
	player.hurt.connect(func(_amount: float, _source: StringName) -> void: hits[0] += 1)
	return hits


func test_boss_contact_does_not_kill_at_once() -> void:
	var player := create_player(CENTER)
	var manager := create_manager(player)
	manager.add_enemy(BruiserBoss.new(CENTER))
	for i in 180:
		manager._check_player_contact()
		for enemy in manager.enemies:
			enemy._cool_down(FRAME)
	check(player.alive, "tres segundos pegado al jefe no matan")
	check(player.health < player.max_health, "el contacto lastima")


func test_boss_contact_cooldown_recovers() -> void:
	for type: Enemy.Type in Boss.FIRST_WAVES:
		var boss := Boss.of_type(type, CENTER)
		add_child(boss)
		boss.reset_damage_cooldown()
		check(not boss.can_damage(), "recién golpeó")
		for i in int(GameConfig.BOSS_DAMAGE_COOLDOWN * 60) + 2:
			boss.step(FRAME, CENTER + Vector2(900, 0))
		check(boss.can_damage(), "ya puede volver a golpear")


func test_bosses_walk_straight() -> void:
	for boss: Enemy in [BruiserBoss.new(Vector2(500, 500)), InfectorBoss.new(Vector2(500, 500))]:
		add_child(boss)
		var y := boss.position.y
		for i in 60:
			boss.step(FRAME, Vector2(2000, y))
		check_near(boss.position.y, y, 0.01, "altura del jefe")
		check(boss.position.x > 500.0 + boss.size / 2.0, "avanzó")


func test_bosses_stay_inside_the_world() -> void:
	for type: Enemy.Type in Boss.FIRST_WAVES:
		var boss := Boss.of_type(type, Vector2(5, 5))
		add_child(boss)
		for i in 600:
			boss.step(FRAME, Vector2(-500, -500))
		check(boss.position.x >= boss.size / 2.0 and boss.position.y >= boss.size / 2.0, "no se sale del mapa")


func test_boss_bar_is_above_the_sprite() -> void:
	var boss := BruiserBoss.new(CENTER)
	add_child(boss)
	check(boss.bar_top() + 8.0 <= boss.figure.head, "la barra no tapa la cabeza")
	boss.position.y = boss.size / 2.0
	check(boss.position.y + boss.bar_top() >= 18.0, "la barra entra en el mapa")


func test_toxic_cloud_is_measured_from_the_center() -> void:
	var radius := GameConfig.INFECTOR_TOXIC_CLOUD_RADIUS
	for angle: float in [0.0, PI / 2.0, PI, 3.0 * PI / 2.0]:
		for inside: bool in [true, false]:
			var boss := InfectorBoss.new(CENTER)
			add_child(boss)
			var player := create_player(boss.position + Vector2.from_angle(angle) * (radius + (-2.0 if inside else 2.0)))
			boss.players = [player]
			var hits := _count_hits(player)
			boss.step(0.001, player.position)
			check_equal(hits[0] > 0, inside, "golpe de la nube a %d grados" % rad_to_deg(angle))


func test_aura_does_not_stack_and_expires() -> void:
	var zombie := FastZombie.new(CENTER)
	add_child(zombie)
	var speed := zombie.speed
	var damage := zombie.contact_damage()
	for i in 5:
		zombie.apply_buff(GameConfig.BUFFER_SPEED_BONUS, GameConfig.BUFFER_DAMAGE_BONUS, 1.0)
	check_near(zombie.speed, speed * (1.0 + GameConfig.BUFFER_SPEED_BONUS), 0.001, "velocidad potenciada")
	check_near(zombie.contact_damage(), damage * (1.0 + GameConfig.BUFFER_DAMAGE_BONUS), 0.001, "daño potenciado")
	for i in 70:
		zombie.update_buff(FRAME)
	check_near(zombie.speed, speed, 0.001, "velocidad normal")
	check_near(zombie.contact_damage(), damage, 0.001, "daño normal")


func test_aura_boosts_acid_and_explosion() -> void:
	var spitter := SpitterZombie.new(CENTER)
	add_child(spitter)
	spitter.apply_buff(0.0, 1.0, 100.0)
	var shots: Array[AcidShot] = []
	spitter.acid_spat.connect(func(shot: AcidShot) -> void: shots.append(shot))
	for i in int(GameConfig.SPITTER_FIRE_RATE * 60) + 2:
		spitter.step(FRAME, spitter.position + Vector2(150, 0))
	check(not shots.is_empty(), "escupió")
	check_near(shots[0].damage, GameConfig.SPITTER_PROJECTILE_DAMAGE * 2.0, 0.001, "ácido potenciado")
	var damages: Array[float] = []
	for bonus: float in [0.0, 0.3]:
		var player := create_player(CENTER)
		var manager := create_manager(player)
		var zombie := ExplosiveZombie.new(CENTER)
		manager.add_enemy(zombie)
		zombie.apply_buff(0.0, bonus, 10.0)
		player.max_health = 1000.0
		player.health = 1000.0
		zombie.take_damage(9999.0)
		damages.append(1000.0 - player.health)
	check_near(damages[1], damages[0] * 1.3, 0.01, "explosión potenciada")


func test_buffer_boosts_allies_through_the_manager() -> void:
	var manager := create_manager()
	var ally := FastZombie.new(CENTER + Vector2(40, 0))
	manager.add_enemy(BufferZombie.new(CENTER))
	manager.add_enemy(ally)
	var speed := ally.speed
	for i in int(GameConfig.BUFFER_AURA_PULSE_RATE * 60) + 2:
		manager.step(FRAME, CENTER)
	check(ally.speed > speed, "el aura llega a los que se sumaron después")


func test_brood_bursts_into_six() -> void:
	var manager := create_manager()
	var carrier := BroodCarrier.new(CENTER)
	manager.add_enemy(carrier)
	carrier.take_damage(99999.0)
	for i in 40:
		manager.step(FRAME, Vector2(200, 200))
	check_equal(manager.enemies.size(), GameConfig.BROOD_CARRIER_SPAWN_COUNT, "zombis que salieron")
	check_equal(manager.total_kills, 1, "bajas")


func test_type_frequencies() -> void:
	var manager := create_manager()
	var chances := {
		Enemy.Type.FAST: GameConfig.FAST_ZOMBIE_SPAWN_CHANCE, Enemy.Type.SLOW: GameConfig.SLOW_ZOMBIE_SPAWN_CHANCE,
		Enemy.Type.EXPLOSIVE: GameConfig.EXPLOSIVE_ZOMBIE_SPAWN_CHANCE, Enemy.Type.SPITTER: GameConfig.SPITTER_ZOMBIE_SPAWN_CHANCE,
		Enemy.Type.BUFFER: GameConfig.BUFFER_ZOMBIE_SPAWN_CHANCE, Enemy.Type.BROOD_CARRIER: GameConfig.BROOD_CARRIER_SPAWN_CHANCE,
		Enemy.Type.LEAPER: GameConfig.LEAPER_ZOMBIE_SPAWN_CHANCE, Enemy.Type.ARMORED: GameConfig.ARMORED_ZOMBIE_SPAWN_CHANCE,
	}
	for wave: int in [1, 31]:
		var types: Array = chances.keys() if wave == 31 else [Enemy.Type.FAST, Enemy.Type.SLOW, Enemy.Type.EXPLOSIVE]
		var total: float = types.reduce(func(sum: float, type: int) -> float: return sum + chances[type], 0.0)
		var counts := {}
		for i in 400000:
			var type := manager.random_type(wave)
			counts[type] = counts.get(type, 0) + 1
		check_equal(counts.size(), types.size(), "tipos distintos en la oleada %d" % wave)
		for type: int in types:
			check_near(counts.get(type, 0) / 400000.0, chances[type] / total, 0.005, "frecuencia del tipo %d en la oleada %d" % [type, wave])


func test_acid_hurts_and_does_not_reach_a_new_game() -> void:
	var player := create_player(CENTER)
	var manager := create_manager(player)
	manager._acid_shots.append(AcidShot.new(CENTER, Vector2.ZERO, 5.0))
	manager.step(FRAME, CENTER)
	check(player.health < player.max_health, "el ácido lastima")
	check_equal(manager._acid_puddles.size(), 1, "charcos")
	check(create_manager()._acid_puddles.is_empty(), "otra partida empieza sin ácido")


func test_explosive_dies_once() -> void:
	var zombie := ExplosiveZombie.new(CENTER)
	add_child(zombie)
	var explosions := [0]
	zombie.exploded.connect(func(_zombie: ExplosiveZombie) -> void: explosions[0] += 1)
	zombie.take_damage(9999.0)
	zombie.take_damage(9999.0)
	check(not zombie.alive, "muere en el acto")
	check_equal(explosions[0], 1, "explosiones")


func test_boss_waves() -> void:
	for wave: int in Boss.FIRST_WAVES.values():
		var manager := create_manager()
		manager.current_wave = wave - 1
		manager._start_next_wave()
		manager._spawn_next()
		manager._spawn_next()
		check(manager.boss != null and manager.enemies[0].is_boss, "aparece el jefe")
		check(not manager.enemies[1].is_boss, "aparece uno solo")


func test_boss_wave_brings_its_kin() -> void:
	var manager := create_manager()
	for boss: Enemy.Type in Boss.FIRST_WAVES:
		var counts := [0, 0]
		for i in 2000:
			for later in 2:
				counts[later] += int(manager.random_type(Boss.FIRST_WAVES[boss] + later) == Boss.KIN[boss])
		check(counts[0] > counts[1] * 1.7, "en su oleada hay más: %s" % [counts])


func test_stalker_leap_can_be_dodged() -> void:
	for dodges: bool in [true, false]:
		var boss := StalkerBoss.new(Vector2(400, 500))
		add_child(boss)
		boss._leap_cooldown = 0.0
		var player := create_player(Vector2(800, 500))
		boss.players = [player]
		boss.step(FRAME, player.position)
		check(boss.is_warning(), "primero avisa")
		for i in roundi((GameConfig.STALKER_AIM_TIME + GameConfig.STALKER_LEAP_TIME) * 60.0) + 5:
			if dodges and boss.state == StalkerBoss.State.LEAPING:
				player.position.x += player.speed * FRAME
			boss.step(FRAME, player.position)
		check_equal(boss.state, StalkerBoss.State.TIRED, "queda agotado")
		check_near(player.max_health - player.health, 0.0 if dodges else GameConfig.STALKER_LEAP_DAMAGE, 0.01, "daño, esquiva: %s" % dodges)


func test_stalker_howl_calls_leapers() -> void:
	var manager := create_manager()
	manager.current_wave = GameConfig.STALKER_BOSS_WAVE
	manager.add_enemy(StalkerBoss.new(CENTER))
	manager.enemies[0].kin_called.emit(2)
	check_equal(manager._pending.size(), 2, "llegan")
	check(manager._pending[0] is LeaperZombie, "son saltadores")


func test_scrapper_throws_and_loses_its_plates() -> void:
	var boss := ScrapperBoss.new(Vector2(400, 500))
	add_child(boss)
	boss.take_damage(100.0)
	check_near(boss.max_health - boss.health, 100.0 * GameConfig.SCRAPPER_ARMOR, 0.01, "las chapas frenan")
	boss.take_damage(boss.max_health * 0.8)
	check(boss.enraged, "se enfurece")
	var before := boss.health
	boss.take_damage(100.0)
	check_near(before - boss.health, 100.0, 0.01, "sin chapas pega entero")
	var player := create_player(boss.position + Vector2(400, 0))
	boss.players = [player]
	boss.add_volley(boss.position, 0.0, false)
	check_equal(boss.shots.size(), GameConfig.SCRAPPER_FAN_SHOTS, "pedazos")
	for i in 150:
		boss._update_shots(FRAME)
	check_near(player.max_health - player.health, GameConfig.SCRAPPER_SHOT_DAMAGE, 0.01, "le pega solo el del medio")


func test_bosses_come_back_stronger() -> void:
	check_equal(Boss.type_for_wave(GameConfig.BRUISER_BOSS_WAVE - 1), -1, "sin jefe")
	var again := GameConfig.BRUISER_BOSS_WAVE + GameConfig.BOSS_REPEAT_WAVES
	check_equal(Boss.type_for_wave(again), Enemy.Type.BOSS_BRUISER, "vuelve el Aplastador")
	var boss := Boss.create(again, CENTER)
	add_child(boss)
	check_near(boss.max_health, GameConfig.BRUISER_BOSS_HEALTH * GameConfig.BOSS_REPEAT_HEALTH, 0.01, "vida al volver")


func test_boss_gets_furious_once_and_calls_help() -> void:
	var manager := create_manager()
	var boss := InfectorBoss.new(CENTER)
	manager.add_enemy(boss)
	var speed := boss.speed
	boss.take_damage(boss.max_health * 0.6)
	boss.take_damage(1.0)
	check_near(boss.speed, speed * GameConfig.BOSS_FURY_SPEED, 0.01, "velocidad furioso")
	check_equal(manager._pending.size(), GameConfig.BOSS_FURY_HELP, "zombis que llama")


func test_charge_warns_and_can_be_dodged() -> void:
	var boss := BruiserBoss.new(Vector2(300, 500))
	add_child(boss)
	boss._charge_cooldown = 0.0
	var player := create_player(CENTER)
	boss.players = [player]
	var hits := _count_hits(player)
	boss.step(FRAME, CENTER)
	check_equal(boss.state, BruiserBoss.State.AIMING, "primero avisa")
	for i in 120:
		var dodged := boss._state_timer < BruiserBoss.LOCK_TIME or boss.state != BruiserBoss.State.AIMING
		player.position = CENTER + Vector2(0, 300 if dodged else 0)
		boss.step(FRAME, player.position)
	check_equal(hits[0], 0, "golpes al que se corre")


func test_chemical_bomb_hurts_only_after_landing() -> void:
	var boss := InfectorBoss.new(Vector2(300, 500))
	add_child(boss)
	boss._bomb_cooldown = 0.0
	var target := boss.position + Vector2(400, 0)
	var player := create_player(target)
	boss.players = [player]
	var hits := _count_hits(player)
	for i in int(GameConfig.INFECTOR_BOMB_FUSE * 60) - 2:
		boss.step(FRAME, target)
	check_equal(hits[0], 0, "golpes con la bomba en el aire")
	for i in 10:
		boss.step(FRAME, target)
	check(hits[0] > 0, "la poza lastima")


func test_leap_warns_and_can_be_dodged() -> void:
	for dodges: bool in [true, false]:
		var player := create_player(CENTER)
		var manager := create_manager(player)
		var leaper := LeaperZombie.new(CENTER - Vector2(150, 0))
		manager.add_enemy(leaper)
		var warnings := [0]
		manager.leapt.connect(func(_enemy: Enemy, _target: Vector2) -> void: warnings[0] += 1)
		var hits := _count_hits(player)
		manager.step(FRAME, CENTER)
		check_equal(leaper.state, LeaperZombie.State.CROUCHING, "primero avisa")
		check(leaper.marks_ground and warnings[0] == 1, "marca el piso y avisa una vez")
		if dodges:
			player.position = CENTER + Vector2(0, GameConfig.LEAPER_LEAP_RADIUS + 40.0)
		for i in int((GameConfig.LEAPER_CROUCH_TIME + GameConfig.LEAPER_LEAP_TIME) * 60) + 4:
			check(not leaper.airborne or hits[0] == 0, "en el aire no lastima")
			manager.step(FRAME, player.position)
		check_equal(leaper.state, LeaperZombie.State.TIRED, "queda agotado")
		check_equal(hits[0], 0 if dodges else 1, "golpes del salto")
		check_near(leaper.landing.distance_to(CENTER), 0.0, 0.01, "cae donde avisó")
		for i in int(GameConfig.LEAPER_TIRED_TIME * 60) + 4:
			leaper.step(FRAME, CENTER + Vector2(800, 0))
		check_equal(leaper.state, LeaperZombie.State.RUNNING, "vuelve a correr")


func test_mirrored_leap_does_not_hurt() -> void:
	var player := create_player(CENTER)
	var manager := create_manager(player)
	var leaper := LeaperZombie.new(CENTER - Vector2(150, 0))
	leaper.mirrored = true
	manager.add_enemy(leaper)
	var hits := _count_hits(player)
	leaper.mirror_leap(CENTER)
	check(leaper.is_warning(), "el invitado ve el aviso")
	var flew := false
	for i in int((GameConfig.LEAPER_CROUCH_TIME + GameConfig.LEAPER_LEAP_TIME) * 60) + 4:
		leaper.follow(FRAME, CENTER, 0.2)
		flew = flew or leaper.airborne
	check(flew, "el invitado ve el salto")
	check_equal(leaper.state, LeaperZombie.State.TIRED, "queda agotado")
	check_equal(hits[0], 0, "golpes del reflejo")


func test_armor_reduces_each_hit_until_it_breaks() -> void:
	var zombie := ArmoredZombie.new(CENTER)
	add_child(zombie)
	zombie.take_damage(50.0)
	check_near(zombie.max_health - zombie.health, 50.0 - GameConfig.ARMORED_ARMOR, 0.01, "golpe pesado")
	var before := zombie.health
	zombie.take_damage(1.0)
	check_near(before - zombie.health, GameConfig.ARMORED_MIN_DAMAGE_PART, 0.01, "golpe chico")
	var place := zombie.position
	zombie.push(Vector2(50, 0))
	check_equal(zombie.position, place, "lugar con la coraza puesta")
	zombie.take_damage(zombie.health - zombie.max_health * GameConfig.ARMORED_BREAK_HEALTH + GameConfig.ARMORED_ARMOR + 1.0)
	check(not zombie.has_armor and zombie.alive, "la coraza se rompe")
	before = zombie.health
	zombie.take_damage(5.0)
	check_near(before - zombie.health, 5.0, 0.01, "golpe sin coraza")
	zombie.push(Vector2(50, 0))
	check(zombie.position != place, "sin coraza lo empujan")


func test_cold_and_fire_wear_off() -> void:
	var zombie := SlowZombie.new(CENTER)
	add_child(zombie)
	var speed := zombie.speed
	zombie.chill(1.0)
	zombie.ignite(10.0, 2.0)
	check_near(zombie.speed, speed * GameConfig.CHILLED_SPEED, 0.01, "velocidad congelado")
	for i in 150:
		zombie.update_buff(FRAME)
	check_near(zombie.speed, speed, 0.01, "velocidad normal")
	check_near(zombie.max_health - zombie.health, 20.0, 3.1, "quemadura")
	check(not zombie.timers_running and zombie.modulate == Color.WHITE, "vuelve a la normalidad")


func test_zombies_appear_out_of_sight() -> void:
	var game := create_game()
	for center: Vector2 in [Vector2(100, 100), CENTER, Vector2(1700, 900)]:
		game.player.position = center
		game._update_camera()
		var screen := Rect2(game.camera_offset, Game.VIEW_SIZE)
		for i in 60:
			check(not screen.has_point(game.enemies._random_edge_point()), "aparece fuera de la pantalla")
	Enemy.view = Rect2(0, 0, GameConfig.WORLD_WIDTH, GameConfig.WORLD_HEIGHT)
