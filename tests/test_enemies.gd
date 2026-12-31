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
		Enemy.Type.SUMMONER: GameConfig.SUMMONER_SPAWN_CHANCE, Enemy.Type.HUNTER: GameConfig.HUNTER_SPAWN_CHANCE,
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
		check_near(player.max_health - player.health, 0.0 if dodges else GameConfig.STALKER_LEAP_DAMAGE * (1.0 - player.armor), 0.01, "daño, esquiva: %s" % dodges)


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
	boss.add_volley(boss.position, 0.0, ScrapperBoss.Pattern.FAN)
	check_equal(boss.shots.size(), GameConfig.SCRAPPER_FAN_SHOTS, "pedazos")
	for i in 150:
		boss._update_shots(FRAME)
	check_near(player.max_health - player.health, GameConfig.SCRAPPER_SHOT_DAMAGE * (1.0 - player.armor), 0.01, "le pega solo el del medio")


func test_bosses_come_back_stronger() -> void:
	check_equal(Boss.type_for_wave(GameConfig.BRUISER_BOSS_WAVE - 1), -1, "sin jefe")
	var again := GameConfig.BRUISER_BOSS_WAVE + GameConfig.BOSS_REPEAT_WAVES
	check_equal(Boss.type_for_wave(again), Enemy.Type.BOSS_BRUISER, "vuelve el Aplastador")
	var boss := Boss.create(again, CENTER)
	add_child(boss)
	check_near(boss.max_health, GameConfig.BRUISER_BOSS_HEALTH * GameConfig.BOSS_REPEAT_HEALTH * GameConfig.BOSS_RANK_HEALTH, 0.01, "vida al volver")
	check_equal(boss.rank, 1, "rango")
	check(boss.title().ends_with(" II"), "el nombre cuenta las veces: " + boss.title())
	boss.take_damage(boss.max_health * 10.0)
	check(boss.alive and boss.enraged and boss.is_guarded(), "un golpe enorme no se saltea la furia")
	var health := boss.health
	boss.take_damage(500.0)
	check_equal(boss.health, health, "recién enfurecido no recibe daño")
	for i in int(GameConfig.BOSS_FURY_GUARD / FRAME) + 2:
		boss.step(FRAME, boss.position + Vector2(300, 0))
	boss.take_damage(500.0)
	check(boss.health < health, "después sí")


func test_boss_grows_with_a_strong_player() -> void:
	for wave: int in Boss.FIRST_WAVES.values():
		check_equal(Boss.level_factor(wave, wave + 5), 1.0, "a nivel normal queda igual")
	check(Boss.level_factor(5, 30) > 1.5, "pasado de nivel aguanta más")
	check_equal(Boss.level_factor(5, 900), GameConfig.BOSS_LEVEL_HEALTH_MAX, "hasta un tope")
	var strong := Boss.create(5, CENTER, 1.0, 30)
	var usual := Boss.create(5, CENTER)
	add_child(strong)
	add_child(usual)
	check(strong.max_health > usual.max_health, "más vida")
	check_near(strong.xp_multiplier, usual.xp_multiplier, 0.001, "sin dar más experiencia")


## Lo que marca en el piso solo pega ahí, y avisa antes.
func test_boss_blasts_hit_only_where_they_warn() -> void:
	for kind: int in Boss.Blast.Kind.values():
		var boss := BruiserBoss.new(CENTER + Vector2(0, 900))
		add_child(boss)
		boss.add_blast(kind as Boss.Blast.Kind, CENTER, 0.5)
		var blast := boss.blasts[0]
		var middle := create_player(CENTER + Vector2(blast.radius / 2.0, 0))
		var outside := create_player(CENTER + Vector2(blast.radius + 5.0, 0))
		boss.players = [middle, outside]
		boss._step_base(0.4)
		check_equal(middle.health, middle.max_health, "todavía avisa")
		boss._step_base(0.2)
		check(middle.health < middle.max_health, "revienta")
		check_equal(outside.health, outside.max_health, "afuera no pega")
		check(boss.blasts.is_empty(), "una sola vez")


## Cuando vuelven traen ataques que la primera vez no tenían. No se los deja llegar a la transformación, que está siempre.
func test_boss_ranks_bring_new_attacks() -> void:
	var player := create_player(CENTER)
	player.god_mode = true
	for first: int in Boss.FIRST_WAVES.values():
		var seen: Array[int] = [0, 0, 0]
		for visit in 3:
			var boss := Boss.create(first + visit * GameConfig.BOSS_REPEAT_WAVES, CENTER + Vector2(480, 0))
			add_child(boss)
			boss.players = [player]
			var tricks := {}
			boss.blast_set.connect(func(kind: int, _center: Vector2, _fuse: float) -> void: tricks[kind] = true)
			if boss is ScrapperBoss:
				boss.volley_thrown.connect(func(_center: Vector2, _angle: float, pattern: int) -> void: tricks["tanda %d" % pattern] = true)
			var pools := 0
			for i in 2400:
				boss.step(FRAME, player.position)
				if boss is InfectorBoss:
					pools = maxi(pools, boss.pools.size())
				elif boss is ScrapperBoss and i == 1200:
					boss.take_damage(boss.max_health)
				elif boss is ScrapperBoss and i > 1400 and i % 60 == 0 and boss.health > boss.max_health * GameConfig.SCRAPPER_PLATES_HEALTH:
					boss.take_damage(boss.max_health * 0.1)
			if boss is ScrapperBoss and boss._has_covered:
				tricks["chapas"] = true
			seen[visit] = tricks.size() + int(boss is InfectorBoss and pools > 4)
		check(seen[0] < seen[1] and seen[1] <= seen[2], "oleada %d: cada vuelta suma ataques %s" % [first, seen])


## Ningún golpe se saltea una fase, ni la primera vez que viene: se enfurece, se transforma y recién ahí se lo puede matar.
func test_boss_phases_cannot_be_skipped() -> void:
	for which: Enemy.Type in Boss.FIRST_WAVES:
		var boss := Boss.create(Boss.FIRST_WAVES[which], CENTER)
		add_child(boss)
		boss.take_damage(1e9)
		check(boss.alive and boss.enraged and not boss.unleashed, "%s: primero se enfurece" % boss.title())
		var usual := boss.title()
		boss.take_damage(1e9)
		check(boss.alive and boss.unleashed and boss.is_guarded(), "%s: después se transforma" % usual)
		check(boss.title() != usual, "y cambia de nombre: " + boss.title())
		check(boss.health < boss.max_health * GameConfig.BOSS_LAST_HEALTH, "con un cuarto de la vida")
		var health := boss.health
		var place := boss.position
		boss.take_damage(1e9)
		check_equal(boss.health, health, "mientras cambia no recibe daño")
		while boss.is_guarded():
			boss.step(FRAME, CENTER + Vector2(400, 0))
		check(boss.position.distance_to(place) < 5.0, "y se queda quieto")
		for i in 2:
			boss.step(FRAME, CENTER + Vector2(400, 0))
		check(boss.special_time >= 0.0, "%s: apenas termina estrena su ataque" % boss.title())
		boss.take_damage(1e9)
		check(not boss.alive and boss.special_time < 0.0, "y ya se lo puede matar")


## Un jefe ya transformado y listo para su último ataque.
func _unleashed(which: Enemy.Type, center: Vector2, player: Player) -> Boss:
	var boss := Boss.create(Boss.FIRST_WAVES[which], center)
	add_child(boss)
	boss.position = center
	boss.take_damage(1e9)
	boss.take_damage(1e9)
	boss._guard = 0.0
	boss.players = [player]
	boss.prey = [player]
	for i in 3:
		if boss.special_time < 0.0:
			boss.step(FRAME, player.position)
	check(boss.special_time >= 0.0, boss.title() + " empieza")
	return boss


## Los cuatro últimos ataques: al que se queda quieto le pegan, pero no lo matan; el que maneja se salva.
func test_last_attacks_hit_and_can_be_dodged() -> void:
	for which: Enemy.Type in Boss.FIRST_WAVES:
		for dodges: bool in [false, true]:
			var player := create_player(CENTER)
			var boss := _unleashed(which, CENTER + Vector2(-230, 30), player)
			var warning := 0.0
			for i in 60 * 12:
				if dodges:
					player.set_movement(_way_out(boss, player.position))
					player.step(FRAME)
				boss.step(FRAME, player.position)
				if player.health == player.max_health:
					warning += FRAME
				if boss.special_time < 0.0:
					break
			check(boss.special_time < 0.0, "%s termina" % boss.title())
			var lost := player.max_health - player.health
			if dodges:
				check_equal(lost, 0.0, "%s: daño al que esquiva" % boss.title())
			else:
				check(lost > 0.0, "%s: le pega al que se queda" % boss.title())
				check(lost < player.max_health * 0.75, "%s: no lo mata: %.0f" % [boss.title(), lost])
				check(warning > 0.75, "%s: avisa antes: %.2f s" % [boss.title(), warning])


## Hacia dónde se maneja para salvarse de cada uno, mirando solo lo que se ve en el piso.
func _way_out(boss: Boss, here: Vector2) -> Vector2:
	var best := Vector2.ZERO
	var best_gap := -INF
	for i in 9:
		var way := Vector2.ZERO if i == 8 else Vector2.from_angle(i * PI / 4.0)
		var worst := INF
		for ahead: float in [0.15, 0.35, 0.6]:
			var next := Player.clamped_to_world(here + way * GameConfig.PLAYER_SPEED * ahead)
			for blast in boss.blasts:
				worst = minf(worst, next.distance_to(blast.position) - blast.radius)
			if boss is BruiserBoss:
				for leg in range(boss._leg, mini(boss._leg + 2, boss._route.size() - 1)):
					var from: Vector2 = boss.position if leg == boss._leg else boss._route[leg]
					worst = minf(worst, Boss.distance_to_line(next, from, boss._route[leg + 1]) - GameConfig.BRUISER_ROUTE_REACH)
			elif boss is StalkerBoss:
				if boss.special_time > GameConfig.STALKER_SPLIT_HIDE:
					worst = minf(worst, Boss.distance_to_line(next, boss.copy_start(0), boss.copy_end(0)) - GameConfig.STALKER_SPLIT_WIDTH)
			elif boss is InfectorBoss:
				worst = minf(worst, next.distance_to(boss.position) - 130.0)
				for arm in GameConfig.INFECTOR_ARMS:
					for drop in GameConfig.INFECTOR_ARMS_DROPS:
						if not InfectorBoss.is_gap(arm, drop):
							worst = minf(worst, next.distance_to(boss.drop_place(arm, drop, boss.special_time + ahead)) - GameConfig.INFECTOR_ARMS_RADIUS - 8.0)
			else:
				worst = minf(worst, next.distance_to(boss.position) - GameConfig.SCRAPPER_MAGNET_RADIUS - 60.0)
		if minf(worst, 80.0) > best_gap + 0.01:
			best_gap = minf(worst, 80.0)
			best = way.round()
	return best


## La corrida que rebota no se sale del mapa, aunque arranque en una esquina o derecho contra un borde.
func test_bouncing_run_stays_inside() -> void:
	for place: Vector2 in [Vector2(40, 40), CENTER, Vector2(Arena.size.x - 40, 500)]:
		for i in 16:
			var boss := BruiserBoss.new(place)
			add_child(boss)
			boss.begin_special(boss.position, i * TAU / 16.0)
			var length := 0.0
			for j in boss._route.size():
				check(boss._route[j].distance_to(boss.clamped_to_world(boss._route[j])) < 2.0, "adentro: %s" % boss._route[j])
				length += boss._route[j].distance_to(boss._route[j - 1]) if j > 0 else 0.0
			check_near(length, GameConfig.BRUISER_ROUTE_LENGTH, 2.0, "recorre lo que dice")
			check(boss._route.size() <= 12, "sin quedar temblando en una esquina: %d" % boss._route.size())


## El imán arrastra, pero hasta el vehículo más lento le gana.
func test_magnet_pulls_less_than_any_vehicle() -> void:
	var player := create_player(CENTER)
	player.god_mode = true
	var boss := _unleashed(Enemy.Type.BOSS_SCRAPPER, CENTER + Vector2(-400, 0), player)
	while boss.special_time >= 0.0:
		boss.step(FRAME, player.position)
	check_near(CENTER.x - player.position.x, GameConfig.SCRAPPER_MAGNET_PULL * GameConfig.SCRAPPER_MAGNET_TIME, 5.0, "lo arrastra")
	for type: Vehicle.Type in Vehicle.Type.values():
		check(Vehicle.of(type).speed > GameConfig.SCRAPPER_MAGNET_PULL * 1.5, "%d se puede escapar" % type)


## Dos camionetas contra un jefe en su primera visita, para mirar un solo ataque.
func _duel(boss: Boss, first: Vector2, second: Vector2) -> Array[Player]:
	add_child(boss)
	var crew: Array[Player] = [create_player(first), create_player(second)]
	boss.players = crew
	boss.prey = crew
	return crew


## Las grietas del salto corren hacia cada camioneta: avisan, pegan una vez al que se queda, queman al que las cruza y se cierran.
func test_bruiser_rifts_warn_hit_and_close() -> void:
	var boss := BruiserBoss.new(CENTER)
	var crew := _duel(boss, CENTER + Vector2(300, 0), CENTER + Vector2(0, 250))
	boss.position = CENTER
	boss._split_ground(crew[0].position)
	check_equal(boss.rifts.size(), GameConfig.BRUISER_RIFTS, "grietas")
	var walker := SlowZombie.new(CENTER + Vector2(200, 0))
	walker.position = CENTER + Vector2(200, 0)
	add_child(walker)
	boss.allies = [walker]
	var clear := CENTER + Vector2(300, 120)
	check(boss.threatens(crew[0].position) and not boss.threatens(clear), "se ve por dónde va a pasar")
	for i in roundi(BruiserBoss.SLAM_TIME * 60.0) - 1:
		boss._step_thrown(FRAME)
	check_equal(crew[0].health, crew[0].max_health, "todavía avisa")
	for i in 45:
		boss._step_thrown(FRAME)
	for player in crew:
		check_near(player.max_health - player.health, GameConfig.BRUISER_RIFT_DAMAGE * (1.0 - player.armor), 0.01, "le pega a cada una, una vez")
	check(not walker.alive, "y se lleva puesto al zombi que estaba en el medio")
	var health := crew[0].health
	crew[0].position = clear
	boss._cool_down(1.0)
	for i in 30:
		boss._step_thrown(FRAME)
	check_equal(crew[0].health, health, "al que se corrió no le hace nada")
	crew[0].position = boss.rifts[0].points[4]
	boss._step_thrown(FRAME)
	check_near(health - crew[0].health, GameConfig.BRUISER_RIFT_BURN * (1.0 - crew[0].armor), 0.01, "cruzarla quema")
	for i in roundi(GameConfig.BRUISER_RIFT_TIME * 60.0):
		boss._step_thrown(FRAME)
	check(boss.rifts.is_empty(), "y se cierra")


## El auto va para la camioneta más lejana. Sigue de largo rodando: hay que salir para el costado.
func test_bruiser_throws_a_car_at_the_farthest() -> void:
	for dodges: bool in [false, true]:
		var boss := BruiserBoss.new(CENTER)
		var crew := _duel(boss, CENTER + Vector2(0, 160), CENTER + Vector2(500, 0))
		boss.position = CENTER
		boss._start_lifting()
		while boss.cars.is_empty():
			boss._lift(FRAME, crew[0].position)
		check(boss.cars[0].landing.distance_to(crew[1].position) < 6.0, "cae donde está la lejana")
		check(boss.threatens(crew[1].position), "se ve dónde cae")
		var warned := 0.0
		while not boss.cars.is_empty():
			if dodges:
				crew[1].position.y -= GameConfig.PLAYER_SPEED * 0.8 * FRAME
			boss._cool_down(FRAME)
			boss._step_thrown(FRAME)
			warned += FRAME if crew[1].health == crew[1].max_health else 0.0
		check_near(crew[1].max_health - crew[1].health, 0.0 if dodges else GameConfig.BRUISER_CAR_DAMAGE * (1.0 - crew[1].armor), 0.01, "daño, esquiva: %s" % dodges)
		check(warned > 0.5, "da tiempo: %.2f" % warned)
		check_equal(crew[0].health, crew[0].max_health, "a la otra nada")


## Marca a la que está más sola. Al que se le tira encima lo descubre, y queda quieto y más blando.
func test_stalker_hunts_the_loneliest_and_can_be_found() -> void:
	var boss := StalkerBoss.new(CENTER)
	var crew := _duel(boss, CENTER + Vector2(300, 0), CENTER + Vector2(350, 60))
	var far := create_player(CENTER + Vector2(-500, 0))
	crew.append(far)
	boss.position = CENTER
	boss._hunt_cooldown = 0.0
	boss.step(FRAME, far.position)
	check_equal(boss.state, StalkerBoss.State.HUNTING, "empieza cazando")
	check(boss.marked() == far, "a la que está sola")
	var health := boss.health
	boss.take_damage(100.0)
	check_near(health - boss.health, 100.0 * GameConfig.STALKER_HIDDEN_DAMAGE, 0.01, "escondido le duele menos")
	for i in 60:
		boss.step(FRAME, far.position)
	check_equal(boss.state, StalkerBoss.State.HUNTING, "sigue escondido")
	crew[0].position = boss.position + Vector2(60, 0)
	boss.step(FRAME, far.position)
	check_equal(boss.state, StalkerBoss.State.TIRED, "una compañera lo descubre")
	check(not boss.airborne and boss._state_timer > 2.0, "y queda atontado")
	health = boss.health
	boss.take_damage(100.0)
	check_near(health - boss.health, 100.0 * GameConfig.STALKER_CAUGHT_DAMAGE, 0.01, "y más blando")


## Si nadie lo encuentra, aparece por la espalda, avisa y cruza: una vez a cada una.
func test_stalker_pounces_from_behind() -> void:
	for dodges: bool in [false, true]:
		var boss := StalkerBoss.new(CENTER)
		var crew := _duel(boss, CENTER + Vector2(-350, 0), CENTER + Vector2(350, 0))
		boss.position = CENTER
		boss._hunt_cooldown = 0.0
		var pounces := 0
		var warned := 0.0
		var before := boss.state
		for i in 60 * 9:
			if dodges and boss.state >= StalkerBoss.State.LURKING:
				# Hacia el costado de la franja que se ve
				var side := (boss.landing - boss._takeoff).orthogonal().normalized()
				for player in crew:
					player.position += side * GameConfig.PLAYER_SPEED * 0.8 * FRAME
			boss.step(FRAME, crew[0].position)
			warned += FRAME if boss.state == StalkerBoss.State.LURKING and pounces == 0 else 0.0
			if boss.state == StalkerBoss.State.POUNCING and before != StalkerBoss.State.POUNCING:
				pounces += 1
			before = boss.state
			if boss.state == StalkerBoss.State.TIRED:
				break
		check_equal(boss.state, StalkerBoss.State.TIRED, "termina")
		check_equal(pounces, 2, "un zarpazo para cada una")
		check(warned > 0.85, "avisa: %.2f" % warned)
		for player in crew:
			check_near(player.max_health - player.health, 0.0 if dodges else GameConfig.STALKER_POUNCE_DAMAGE * (1.0 - player.armor), 0.01, "daño, esquiva: %s" % dodges)


## El parásito se contagia por cercanía. Cuando madura queda en el piso y revienta ahí: el que se va se salva.
func test_infector_contagion() -> void:
	for together: bool in [false, true]:
		var boss := InfectorBoss.new(CENTER)
		var crew := _duel(boss, CENTER + Vector2(400, 0), CENTER + Vector2(400, 100 if together else 420))
		boss.position = CENTER
		boss._infect()
		check(boss.is_carrier(0) and not boss.is_carrier(1), "lo lleva una sola")
		for i in 90:
			boss._step_fever(FRAME)
		check_equal(boss.is_carrier(1), together, "se contagia si están juntas")
		check_equal(boss.blasts.size(), 0, "todavía no")
		while boss._carriers != 0:
			boss._step_fever(FRAME)
		check_equal(boss.blasts.size(), 2 if together else 1, "se despega donde estaba cada una")
		var walker := SlowZombie.new(CENTER)
		add_child(walker)
		walker.position = crew[0].position + Vector2(-90, 0)
		boss.allies = [walker]
		crew[1].position += Vector2(0, 400)
		for i in roundi(GameConfig.INFECTOR_SPORE_FUSE * 60.0) - 2:
			boss._step_base(FRAME)
		check_equal(crew[0].health, crew[0].max_health, "avisa")
		for i in 4:
			boss._step_base(FRAME)
		check(crew[0].health < crew[0].max_health, "le pega al que se quedó")
		check_equal(crew[1].health, crew[1].max_health, "no al que se fue")
		check(not walker.alive, "revienta también a los zombis")
		check(boss.pools.size() > 0, "y deja un charco")


## Los capullos aparecen repartidos. Rotos a tiempo no sale nadie; si no, nacen todos. Con el jefe, mueren.
func test_infector_cocoons() -> void:
	for breaks: bool in [false, true]:
		var player := create_player(CENTER)
		player.god_mode = true
		var manager := create_manager(player)
		manager.spawn_enabled = false
		var boss := InfectorBoss.new(CENTER + Vector2(300, 0))
		manager.boss = boss
		manager.add_enemy(boss)
		boss.position = CENTER + Vector2(300, 0)
		boss._lay_cocoons()
		check_equal(boss.blasts.size(), GameConfig.INFECTOR_COCOONS, "jugando solo")
		var places := boss.blasts.map(func(blast: Boss.Blast) -> Vector2: return blast.position)
		boss._cocoon_cooldown = 99.0
		boss._contagion_cooldown = 99.0
		boss._bomb_cooldown = 99.0
		for i in 70:
			manager.step(FRAME, player.position)
		var cocoons := manager.enemies.filter(func(enemy: Enemy) -> bool: return enemy is Cocoon)
		check_equal(cocoons.size(), GameConfig.INFECTOR_COCOONS, "capullos")
		for cocoon: Cocoon in cocoons:
			check(places.any(func(place: Vector2) -> bool: return place.distance_to(cocoon.position) < 2.0), "donde avisó, y no se mueve")
			check_near(cocoon.max_health, boss.max_health * GameConfig.INFECTOR_COCOON_HEALTH, 0.01, "lo que aguanta")
			if breaks:
				cocoon.take_damage(1e9)
		for i in roundi(GameConfig.INFECTOR_COCOON_TIME * 60.0) + 5:
			manager.step(FRAME, player.position)
		check_equal(manager.enemies.size() - 1, 0 if breaks else GameConfig.INFECTOR_COCOONS * GameConfig.INFECTOR_COCOON_BROOD, "nacidos, rotos: %s" % breaks)
		manager.free()


## Arma una torreta para cada camioneta. Avisan con la mira, y rota a tiempo el tiro no sale.
func test_scrapper_turrets() -> void:
	for breaks: bool in [false, true]:
		var player := create_player(CENTER)
		var manager := create_manager(player)
		manager.spawn_enabled = false
		var boss := ScrapperBoss.new(CENTER + Vector2(-600, 0))
		manager.boss = boss
		manager.add_enemy(boss)
		boss.position = CENTER + Vector2(-600, 0)
		boss._throw_cooldown = 99.0
		boss._recall_cooldown = 99.0
		boss._build(player.position)
		check_equal(boss.blasts.size(), 1, "una para el que juega solo")
		check(boss.blasts[0].position.distance_to(player.position) > boss.blasts[0].radius + 60.0, "no le cae encima")
		for i in 60 * 5:
			manager.step(FRAME, player.position)
			boss.position = CENTER + Vector2(-600, 0)
			if not boss.shots.is_empty():
				break
		check_equal(boss.turrets.size(), 1, "la arma")
		check_equal(boss.shots.size(), 1, "y tira")
		check(boss.shots[0].time < -0.7, "avisando antes")
		if breaks:
			boss.turrets[0].take_damage(1e9)
		var health := player.health
		for i in 85:
			boss._update_shots(FRAME)
		check_near(health - player.health, 0.0 if breaks else GameConfig.SCRAPPER_SHOT_DAMAGE * (1.0 - player.armor), 0.01, "daño, rota: %s" % breaks)
		boss._die()
		check(boss.turrets.all(func(turret: ScrapTurret) -> bool: return not turret.alive), "caen con él")
		manager.free()


## Lo que tiró queda clavado sin lastimar. Con el imán avisa y vuelve hacia él: pega el que está en el camino, y no el que se corrió.
func test_scrapper_recalls_its_scrap() -> void:
	var boss := ScrapperBoss.new(CENTER)
	var crew := _duel(boss, CENTER + Vector2(-2000, 0), CENTER + Vector2(-2000, 300))
	boss.position = CENTER
	boss.add_volley(CENTER, 0.0, ScrapperBoss.Pattern.FAN)
	for i in 60 * 4:
		boss._update_shots(FRAME)
	check_equal(boss.count_landed(), GameConfig.SCRAPPER_FAN_SHOTS, "quedan clavados")
	var piece := boss.shots[GameConfig.SCRAPPER_FAN_SHOTS / 2].position
	crew[0].position = piece
	boss._update_shots(FRAME)
	check_equal(crew[0].health, crew[0].max_health, "clavados no lastiman")
	crew[0].position = piece.lerp(CENTER, 0.5)
	crew[1].position = CENTER + Vector2(-200, 0)
	boss.add_volley(CENTER, 0.0, ScrapperBoss.Pattern.RECALL)
	check(boss.threatens(crew[0].position) and not boss.threatens(crew[1].position), "muestra por dónde vuelve")
	for i in roundi(GameConfig.SCRAPPER_RECALL_AIM * 60.0) - 2:
		boss._update_shots(FRAME)
	check(crew[0].health == crew[0].max_health and boss.count_landed() > 0, "avisa")
	for i in 60 * 3:
		boss._update_shots(FRAME)
	check(crew[0].health < crew[0].max_health, "le pega al que estaba en el medio")
	check_equal(crew[1].health, crew[1].max_health, "no al otro")
	check(boss.shots.is_empty(), "y no queda nada")


## De a varios los jefes de ronda aguantan más que antes, sin cambiar al último.
func test_round_bosses_grow_with_the_crew() -> void:
	check(GameConfig.COOP_ROUND_BOSS_HEALTH > GameConfig.COOP_BOSS_HEALTH, "más que el Sereno")
	var alone := Boss.create(GameConfig.BRUISER_BOSS_WAVE, CENTER)
	var pair := Boss.create(GameConfig.BRUISER_BOSS_WAVE, CENTER, 1.0 + GameConfig.COOP_ROUND_BOSS_HEALTH)
	add_child(alone)
	add_child(pair)
	check_near(pair.max_health / alone.max_health, 1.0 + GameConfig.COOP_ROUND_BOSS_HEALTH, 0.01, "de a dos")


## Las chapas nuevas aguantan los golpes por él, y rotas no vuelven.
func test_scrapper_covers_itself_once() -> void:
	var boss: ScrapperBoss = Boss.create(GameConfig.SCRAPPER_BOSS_WAVE + 2 * GameConfig.BOSS_REPEAT_WAVES, CENTER)
	add_child(boss)
	boss.take_damage(1e9)
	boss._guard = 0.0
	boss.take_damage(boss.health - boss.max_health * GameConfig.SCRAPPER_PLATES_HEALTH + 1.0)
	check_equal(boss._plates, ScrapperBoss.PLATES, "se cubre")
	var health := boss.health
	boss.take_damage(boss.max_health * GameConfig.SCRAPPER_PLATES_AMOUNT * 0.5)
	check_equal(boss.health, health, "las chapas aguantan por él")
	check_equal(boss._plates, ScrapperBoss.PLATES / 2, "y se van cayendo")
	boss.take_damage(boss.max_health * GameConfig.SCRAPPER_PLATES_AMOUNT)
	check_equal(boss._plates, 0, "se rompen")
	boss.take_damage(100.0)
	check_near(health - boss.health, 100.0, 0.01, "y no vuelven")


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


func test_shield_stops_what_comes_from_the_front() -> void:
	var zombie := ArmoredZombie.new(CENTER)
	add_child(zombie)
	zombie.step(FRAME, zombie.position + Vector2(300, 0))
	check(not zombie.hit_from(20.0, Vector2.LEFT), "de frente no pasa")
	check_equal(zombie.health, zombie.max_health, "vida después del golpe de frente")
	check_near(zombie.max_shield - zombie.shield, 20.0, 0.01, "desgaste del escudo")
	var place := zombie.position
	zombie.push(Vector2(50, 0))
	check_equal(zombie.position, place, "lugar con el escudo puesto")
	var shield := zombie.shield
	for way: Vector2 in [Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var before := zombie.health
		check(zombie.hit_from(5.0, way), "de costado y de atrás pasa")
		check_near(before - zombie.health, 5.0, 0.01, "golpe en el cuerpo")
	check_equal(zombie.shield, shield, "escudo después de los golpes al cuerpo")
	var body := zombie.health
	zombie.take_damage(10.0)
	check_near(shield - zombie.shield, 10.0 * GameConfig.ARMORED_SHIELD_SPLASH, 0.01, "lo que frena de una explosión")
	check_near(body - zombie.health, 10.0 * (1.0 - GameConfig.ARMORED_SHIELD_SPLASH), 0.01, "lo que pasa de una explosión")
	body = zombie.health
	check(zombie.hit_from(10.0, Vector2.LEFT, true) and zombie.health < body, "el francotirador lo atraviesa")


func test_broken_shield_stuns_and_then_enrages() -> void:
	var zombie := ArmoredZombie.new(CENTER)
	add_child(zombie)
	var player_position := zombie.position + Vector2(400, 0)
	zombie.step(FRAME, player_position)
	var calm_speed := zombie.speed
	zombie.hit_from(zombie.shield + 1.0, Vector2.LEFT)
	check(not zombie.has_shield() and zombie.is_stunned() and zombie.alive, "se rompe y queda aturdido")
	check_equal(zombie.health, zombie.max_health, "lo que sobra del golpe no pasa")
	var place := zombie.position
	zombie.step(FRAME, player_position)
	check_equal(zombie.position, place, "lugar mientras está aturdido")
	for i in int(GameConfig.ARMORED_STUN_TIME * 60) + 2:
		zombie.step(FRAME, player_position)
	check(not zombie.is_stunned() and zombie.position.x > place.x, "vuelve a la carga")
	check_near(zombie.speed, calm_speed * GameConfig.ARMORED_FURY_SPEED, 0.01, "velocidad furioso")
	check(zombie.hit_from(5.0, Vector2.LEFT), "sin escudo entra de frente")


func test_shield_turns_slowly_and_grows_with_the_waves() -> void:
	var zombie := ArmoredZombie.new(CENTER)
	add_child(zombie)
	zombie.step(FRAME, zombie.position + Vector2(300, 0))
	for i in 60:
		zombie.step(FRAME, zombie.position + Vector2(-300, 0))
	check_near(absf(zombie.facing), GameConfig.ARMORED_TURN_SPEED, 0.05, "giro en un segundo")
	var manager := create_manager()
	var last := 0.0
	var levels: Array[int] = []
	for wave: int in [GameConfig.ARMORED_MIN_WAVE, GameConfig.ARMORED_SHIELD_UPGRADE_WAVE,
			GameConfig.ARMORED_SHIELD_UPGRADE_WAVE + GameConfig.ARMORED_SHIELD_UPGRADE_EVERY]:
		manager.current_wave = wave
		var armored: ArmoredZombie = manager.create(Enemy.Type.ARMORED, CENTER)
		check(armored.max_shield / armored.max_health > last, "el escudo crece más que la vida")
		last = armored.max_shield / armored.max_health
		levels.append(armored.shield_level)
		armored.free()
	check_equal(levels, [0, 1, 2] as Array[int], "escudos")


func test_witch_spell_ends_when_she_dies() -> void:
	var manager := create_manager()
	var witch := BufferZombie.new(CENTER)
	var ally := FastZombie.new(CENTER + Vector2(40, 0))
	manager.add_enemy(witch)
	manager.add_enemy(ally)
	var speed := ally.speed
	for i in int(GameConfig.BUFFER_AURA_PULSE_RATE * 60) + 2:
		manager.step(FRAME, CENTER)
	check(ally.is_buffed() and ally.tint == Enemy.BUFFED_COLOR, "se ve hechizado")
	witch.take_damage(9999.0)
	check(not ally.is_buffed() and not ally.is_frenzied(), "se le corta en el acto")
	check_near(ally.speed, speed * GameConfig.CHILLED_SPEED, 0.001, "y queda atontado")
	for i in roundi(GameConfig.WITCH_BACKLASH / FRAME) + 2:
		ally.update_buff(FRAME)
	check_near(ally.speed, speed, 0.001, "velocidad normal")
	check_equal(ally.tint, Color.WHITE, "y su color")


## La onda cura de golpe a los heridos de su círculo: ni a los de afuera, ni a ella misma, ni a los jefes; a un mini jefe, menos.
func test_witch_wave_heals() -> void:
	var manager := create_manager()
	var witch := BufferZombie.new(CENTER)
	var ally := SlowZombie.new(CENTER + Vector2(40, 0))
	var far := SlowZombie.new(CENTER + Vector2(900, 0))
	var chief := Boss.of_type(Enemy.Type.BOSS_BRUISER, CENTER + Vector2(0, 60))
	var elite := manager.create_elite(Enemy.Type.ARMORED, CENTER + Vector2(-60, 0))
	var wounded: Array[Enemy] = [witch, ally, far, chief, elite]
	for enemy in wounded:
		manager.add_enemy(enemy)
		enemy.health = enemy.max_health * 0.5
	var cast := func() -> void:
		witch.release_wave()
		for i in roundi(GameConfig.BUFFER_WAVE_SPREAD / FRAME) + 2:
			witch._spread(FRAME)
	cast.call()
	check_near(ally.health / ally.max_health, 0.5 + GameConfig.BUFFER_HEAL, 0.001, "el que está adentro, una sola vez")
	check_near(elite.health / elite.max_health, 0.5 + GameConfig.BUFFER_HEAL * GameConfig.BUFFER_HEAL_ELITE, 0.001, "el mini jefe, menos")
	check(ally.is_frenzied() and not chief.is_frenzied() and not far.is_frenzied(), "y lo pone frenético; a los jefes no")
	for enemy: Enemy in [witch, far, chief]:
		check_near(enemy.health / enemy.max_health, 0.5, 0.001, "%s: no se cura" % Enemy.NAMES[enemy.type])
	for i in 5:
		ally._frenzy_timer = 0.0
		cast.call()
	check_equal(ally.health, ally.max_health, "no pasa del máximo")


## La onda sale sola cada tanto, llega antes a los de cerca, acelera un momento y espera si no tiene a nadie.
func test_witch_wave_runs_through_the_circle() -> void:
	var manager := create_manager()
	var waves := [0]
	manager.summoned.connect(func(_witch: Enemy) -> void: waves[0] += 1)
	var witch := BufferZombie.new(CENTER)
	manager.add_enemy(witch)
	for i in roundi(GameConfig.BUFFER_WAVE_TIME * 1.5 / FRAME):
		manager.step(FRAME, CENTER + Vector2(400, 0))
	check_equal(waves[0], 0, "sin nadie en el círculo la guarda")
	var near := SlowZombie.new(witch.position)
	var edge := SlowZombie.new(witch.position)
	near.position = witch.position + Vector2(20, 0)
	edge.position = witch.position + Vector2(0, witch.radius * 0.9)
	manager.add_enemy(near)
	manager.add_enemy(edge)
	var speed := near.speed
	var firsts := [-1, -1]
	var most := 0.0
	for i in roundi(2.5 / FRAME):
		manager.step(FRAME, CENTER + Vector2(400, 0))
		most = maxf(most, near.speed)
		for j in 2:
			if firsts[j] < 0 and [near, edge][j].is_frenzied():
				firsts[j] = i
	check_equal(waves[0], 1, "apenas llega alguien, sale")
	check(firsts[0] >= 0 and firsts[1] > firsts[0] + 5, "corre del centro al borde: %s" % [firsts])
	check_near(most, speed * (1.0 + GameConfig.BUFFER_SPEED_BONUS) * GameConfig.BUFFER_FRENZY_SPEED, 0.01, "frenético")
	check_near(near.speed, speed * (1.0 + GameConfig.BUFFER_SPEED_BONUS), 0.01, "y después vuelve a lo del hechizo")


## Con varias brujas encima, cada zombi es de una sola: ni el hechizo ni la cura se suman.
func test_witch_spells_do_not_stack() -> void:
	var healed := []
	for count: int in [1, GameConfig.WITCH_MAX_ALIVE]:
		var manager := create_manager()
		manager.current_wave = 60
		var ally := manager.create(Enemy.Type.SLOW, CENTER)
		ally.errand = CENTER
		ally.position = CENTER
		var speed := ally.speed
		manager.add_enemy(ally)
		for i in count:
			var witch: BufferZombie = manager.create_elite(Enemy.Type.BUFFER, CENTER)
			witch.attack._timer = 1e9
			witch.speed = 0.0
			witch._base_speed = 0.0
			witch.position = CENTER + Vector2(10 + i, 0)
			manager.add_enemy(witch)
		ally.max_health = 1e6
		ally.health = 1.0
		var top: float = 0.0
		for i in roundi(20.0 / FRAME):
			manager.step(FRAME, CENTER + Vector2(400, 0))
			top = maxf(top, ally.speed)
		healed.append(roundf(ally.health / 1e4))
		var limit := (1.0 + GameConfig.BUFFER_SPEED_BONUS * GameConfig.BUFFER_GROWTH_MAX) * GameConfig.BUFFER_FRENZY_SPEED
		check(top <= speed * limit + 0.01, "con %d: no pasa del tope" % count)
		manager.free()
	check(healed[0] > 0.0, "cura")
	check_equal(healed[1], healed[0], "cinco curan lo mismo que una")


## El hechizo crece con las oleadas hasta un tope, y se ve más intenso.
func test_witch_spell_grows_with_the_waves() -> void:
	var manager := create_manager()
	var last := Vector4.ZERO
	for wave: int in [GameConfig.BUFFER_MIN_WAVE, 12, 20, 60]:
		manager.current_wave = wave
		var witch: BufferZombie = manager.create(Enemy.Type.BUFFER, CENTER)
		var now := Vector4(witch.speed_bonus, witch.damage_bonus, witch.healing, witch.radius)
		check(now.x > last.x and now.y >= last.y and now.z > last.z and now.w >= last.w, "oleada %d: más fuerte que antes" % wave)
		if wave == GameConfig.BUFFER_MIN_WAVE:
			check_equal(now, Vector4(GameConfig.BUFFER_SPEED_BONUS, GameConfig.BUFFER_DAMAGE_BONUS, GameConfig.BUFFER_HEAL, GameConfig.BUFFER_AURA_RADIUS), "la primera")
			check_equal(witch.power, 0.0, "y se ve como siempre")
		last = now
		var ally := FastZombie.new(CENTER)
		manager.add_enemy(ally)
		ally.apply_buff(witch.speed_bonus, witch.damage_bonus, 1.0)
		check_near(ally._buff_power(), witch.power, 0.001, "la flecha es tan intensa como el círculo")
		witch.free()
	check_near(last.x, GameConfig.BUFFER_SPEED_BONUS * GameConfig.BUFFER_GROWTH_MAX, 0.0001, "tope de velocidad")
	check_near(last.y, GameConfig.BUFFER_DAMAGE_BONUS * GameConfig.BUFFER_GROWTH_MAX, 0.0001, "tope de daño")
	check_near(last.z, GameConfig.BUFFER_HEAL * GameConfig.BUFFER_GROWTH_MAX, 0.0001, "tope de curación")
	check_equal(last.w, GameConfig.BUFFER_RADIUS_MAX, "tope del círculo")


## Trae tandas hasta su tope, repone las que caen, respeta el máximo del mapa y al morir no nacen más.
func test_summoner_brood_has_a_limit() -> void:
	var manager := create_manager()
	manager.current_wave = 10
	var summoner := SummonerZombie.new(CENTER)
	manager.add_enemy(summoner)
	var kills := [0]
	manager.enemy_killed.connect(func(_type: int, _heavy: bool) -> void: kills[0] += 1)
	var run := func(seconds: float) -> void:
		for i in roundi(seconds / FRAME):
			manager.step(FRAME, CENTER + Vector2(400, 0))
	run.call(GameConfig.SUMMONER_TIME - 0.1)
	check_equal(manager.enemies.size(), 1, "todavía está cargando")
	run.call(0.2)
	check_equal(manager.enemies.size(), 1 + GameConfig.SUMMONER_BROOD, "la primera tanda")
	check(manager.enemies.all(func(enemy: Enemy) -> bool: return enemy == summoner or (enemy.is_summoned and enemy.speed == 0.0 and not enemy.can_damage())),
			"salen de la tierra: todavía no caminan ni lastiman")
	run.call(GameConfig.SUMMONER_RISE + 0.1)
	check(manager.enemies[1].speed > 0.0 and manager.enemies[1].scale == Vector2.ONE, "ya salieron")
	run.call(GameConfig.SUMMONER_TIME * 5.0)
	check_equal(manager.enemies.size(), 1 + GameConfig.SUMMONER_MAX_BROOD, "no pasa de su tope")
	var cub := manager.enemies[1]
	var fast := manager.create(Enemy.Type.FAST, CENTER)
	check(cub.max_health < fast.max_health * 0.5 and cub.damage < fast.damage and cub.xp * 5 < fast.xp, "son débiles y casi no dejan experiencia")
	fast.free()
	check(manager._is_almost_clear(), "la oleada siguiente no espera a las crías")
	for i in 3:
		manager.enemies[1 + i].take_damage(1e9)
	run.call(0.1)
	check_equal(kills[0], 0, "no suman para las misiones")
	run.call(GameConfig.SUMMONER_TIME + 0.5)
	check_equal(manager.enemies.size(), 1 + GameConfig.SUMMONER_MAX_BROOD, "repone las que cayeron")
	manager.max_enemies = GameConfig.SUMMONER_MAX_BROOD - 1
	for i in 3:
		manager.enemies[1 + i].take_damage(1e9)
	run.call(GameConfig.SUMMONER_TIME * 2.0)
	check_equal(manager.enemies.size(), manager.max_enemies, "ni del máximo del mapa")
	summoner.take_damage(1e9)
	manager.max_enemies = GameConfig.MAX_ENEMIES_ON_MAP
	run.call(GameConfig.SUMMONER_TIME * 3.0)
	check_equal(manager.enemies.size(), 0, "sus crías se deshacen con ella, y no nacen más")


## Las tumbas se marcan antes, entre ella y la camioneta, y si cae en ese rato no sale ninguna.
func test_tombs_warn_before_the_brood() -> void:
	for dies: bool in [false, true]:
		var truck := CENTER + Vector2(400, 0)
		var manager := create_manager()
		var opened := []
		manager.tombs_opened.connect(func(_witch: Enemy, center: Vector2) -> void: opened.append(center))
		var summoner := SummonerZombie.new(CENTER)
		manager.add_enemy(summoner)
		for i in roundi((GameConfig.SUMMONER_TIME - GameConfig.SUMMONER_WARNING + 0.1) / FRAME):
			manager.step(FRAME, truck)
		check(opened.size() == 1 and summoner.is_open and manager.enemies.size() == 1, "se abren, y todavía no salió nadie")
		check_near(summoner.tombs.distance_to(truck), GameConfig.SUMMONER_TOMB_GAP, 1.0, "cerca de la camioneta, pero no encima")
		if dies:
			summoner.take_damage(1e9)
		var places: Array[Vector2] = []
		for i in GameConfig.SUMMONER_BROOD:
			places.append(summoner.tomb_place(i))
		for i in roundi((GameConfig.SUMMONER_WARNING + 0.1) / FRAME):
			manager.step(FRAME, truck)
		check_equal(manager.enemies.size(), 0 if dies else 1 + GameConfig.SUMMONER_BROOD, "si la matan a tiempo, ninguna" if dies else "salen todas")
		if not dies:
			for i in places.size():
				check(manager.enemies[1 + i].position.distance_to(places[i]) < 1.0, "cada una de su tumba")
		manager.free()


func test_summoners_are_rare() -> void:
	var manager := create_manager()
	manager.current_wave = 20
	for i in 6:
		manager.add_enemy(manager.create(Enemy.Type.SUMMONER, CENTER))
	for i in 2000:
		check(manager._next_type() != Enemy.Type.SUMMONER, "con las que hay alcanza")
	manager.clear_all()
	var seen := false
	for i in 2000:
		seen = seen or manager._next_type() == Enemy.Type.SUMMONER
	check(seen, "sin ninguna, puede venir")


## Las dos pelean de lejos, con la horda en el medio.
func test_witches_stay_behind_the_horde() -> void:
	for type: Enemy.Type in [Enemy.Type.BUFFER, Enemy.Type.SUMMONER]:
		for start: Vector2 in [Vector2(0, 500), Vector2(900, 0), Vector2(1792, 1008), Vector2(900, 700)]:
			var manager := create_manager()
			manager.max_enemies = 0  # que no traiga crías
			var witch: Witch = manager.create(type, start)
			manager.add_enemy(witch)
			for i in 8:
				var wall := SlowZombie.new(CENTER + CENTER.direction_to(start).rotated(-0.5 + i * 0.14) * 230.0)
				manager.add_enemy(wall)
				wall.errand = wall.position
			for i in roundi(16.0 / FRAME):
				manager.step(FRAME, CENTER)
			var gap := witch.position.distance_to(CENTER)
			check(gap > GameConfig.WITCH_NEAR - 70.0 and gap < GameConfig.WITCH_FAR + 70.0, "%s desde %s: queda a %.0f" % [Enemy.NAMES[type], start, gap])
			var covered := 0
			for enemy in manager.enemies:
				covered += int(enemy != witch and Geometry2D.get_closest_point_to_segment(enemy.position, CENTER, witch.position).distance_to(enemy.position) < 90.0)
			check(covered >= 2, "%s desde %s: la tapan %d" % [Enemy.NAMES[type], start, covered])
			manager.free()


## Arrinconada se escapa de costado, y el vehículo más lento la alcanza salga de donde salga.
func test_witches_flee_and_get_caught() -> void:
	var slowest := INF
	for vehicle in Vehicle.ALL:
		slowest = minf(slowest, vehicle.speed)
	check(GameConfig.WITCH_TOP_SPEED < slowest * (1.0 - GameConfig.NO_FUEL_SPEED_PENALTY), "más lentas que cualquier vehículo, aun sin nafta")
	for corner: Vector2 in [Vector2(20, 20), Vector2(1770, 990), Vector2(20, 500), Vector2(900, 990)]:
		var manager := create_manager()
		manager.current_wave = GameConfig.FINAL_WAVE
		var witch: Witch = manager.create(Enemy.Type.BUFFER, corner)
		witch.apply_buff(1.0, 0.0, 999.0)
		manager.add_enemy(witch)
		var truck := corner.move_toward(CENTER, 260.0)
		for i in roundi(9.0 / FRAME):
			manager.step(FRAME, truck)
		check(witch.position.distance_to(corner) > 120.0 and witch.position.distance_to(truck) > GameConfig.WITCH_NEAR - 40.0, "sale de %s: quedó en %s" % [corner, witch.position])
		var time := 0.0
		var before := witch.position
		while truck.distance_to(witch.position) > 60.0 and time < 20.0:
			truck = truck.move_toward(witch.position, slowest * FRAME)
			manager.step(FRAME, truck)
			time += FRAME
		check(before.distance_to(witch.position) > 40.0, "se aleja de la camioneta")
		check(time < 8.0, "se la alcanza en %.1f s" % time)
		manager.free()


## Varias brujas, aunque nazcan pegadas, se reparten alrededor de la camioneta sin irse lejos.
func test_witches_spread_out() -> void:
	for count: int in [2, 3, GameConfig.WITCH_MAX_ALIVE]:
		var manager := create_manager()
		manager.max_enemies = 0
		var witches: Array[Enemy] = []
		for i in count:
			witches.append(manager.create(Enemy.Type.SUMMONER if i == 1 else Enemy.Type.BUFFER, CENTER + Vector2(400 + i * 10, i * 10)))
			manager.add_enemy(witches[i])
		for i in 24:
			var zombie := SlowZombie.new(CENTER + Vector2.from_angle(i * TAU / 24.0) * (150.0 + i % 3 * 50.0))
			manager.add_enemy(zombie)
			zombie.errand = zombie.position
		for i in roundi(16.0 / FRAME):
			manager.step(FRAME, CENTER)
		for witch in witches:
			var gap := witch.position.distance_to(CENTER)
			check(gap > GameConfig.WITCH_NEAR - 70.0 and gap < GameConfig.WITCH_FAR + 70.0, "de a %d: una queda a %.0f de la camioneta" % [count, gap])
			for other in witches:
				var apart := witch.position.distance_to(other.position)
				check(other == witch or apart > GameConfig.WITCH_GAP * 0.55, "de a %d: dos quedan a %.0f" % [count, apart])
		manager.free()


## Entre comunes, invocadoras y mini jefes nunca hay más de las permitidas, vengan de donde vengan.
func test_witches_have_a_limit() -> void:
	var manager := create_manager()
	manager.current_wave = 20
	manager.max_enemies = 100000
	manager._remaining_in_wave = 100000
	manager._elites_left = 40
	for i in 700:
		manager._elites_left = maxi(manager._elites_left, 1)
		manager._remaining_in_wave = 4
		manager._spawn_next()
		if i % 40 == 0:
			manager.send_guards(CENTER, 10)
			manager._on_help_called(2, Enemy.Type.BUFFER)
			for enemy in manager._pending:
				manager.add_enemy(enemy)
			manager._pending.clear()
	var witches := manager._count_alive(Enemy.Type.BUFFER) + manager._count_alive(Enemy.Type.SUMMONER)
	check_equal(witches, GameConfig.WITCH_MAX_ALIVE, "brujas vivas entre %d zombis" % manager.enemies.size())
	check(manager._count_alive(Enemy.Type.SUMMONER) <= GameConfig.SUMMONER_MAX_ALIVE, "y las invocadoras, su propio tope")
	for enemy in manager.enemies:
		if enemy is Witch:
			enemy.alive = false
			break
	var came := false
	for i in 500:
		came = came or manager._next_type() == Enemy.Type.BUFFER
	check(came, "si cae una puede venir otra")


## El hechizo sigue unos segundos afuera del círculo, y cada vez más.
func test_witch_spell_lasts_outside() -> void:
	var last := 0.0
	for wave: int in [GameConfig.BUFFER_MIN_WAVE, 14, 60]:
		var manager := create_manager()
		manager.current_wave = wave
		var witch: BufferZombie = manager.create(Enemy.Type.BUFFER, CENTER)
		var ally := FastZombie.new(CENTER)
		manager.add_enemy(ally)
		witch.allies = manager.enemies
		witch._buff_allies()
		ally.position = CENTER + Vector2(800, 0)
		var time := 0.0
		while ally.is_buffed() and time < 20.0:
			ally.update_buff(FRAME)
			time += FRAME
		check(time > last + 0.5, "oleada %d: dura %.1f s" % [wave, time])
		if wave == GameConfig.BUFFER_MIN_WAVE:
			check_near(time, GameConfig.BUFFER_BUFF_DURATION, 0.05, "la primera")
		last = time
		witch.free()
		manager.free()
	check_near(last, GameConfig.BUFFER_DURATION_MAX, 0.05, "hasta su tope")


## La mayor trae zombis con escudo y escupidores, más débiles, sin pasarse de su tope ni regalar experiencia.
func test_great_summoner_brings_her_own() -> void:
	var manager := create_manager()
	manager.current_wave = 14
	manager.max_enemies = 100
	var great: SummonerZombie = manager.create(Enemy.Type.SUMMONER, CENTER)
	var common_health := great.max_health
	great.mutate()
	manager.add_enemy(great)
	check(great.max_health > common_health and great.size > GameConfig.SUMMONER_SIZE and great.xp > GameConfig.XP_SUMMONER and great.skin != SummonerZombie.SKIN,
			"más grande, más dura, de otro color y con mejor premio")
	var kinds := {}
	var armored := manager.create(Enemy.Type.ARMORED, CENTER)
	var spitter := manager.create(Enemy.Type.SPITTER, CENTER)
	var run := func(seconds: float) -> void:
		for i in roundi(seconds / FRAME):
			manager.step(FRAME, CENTER + Vector2(400, 0))
	run.call(GameConfig.GREAT_SUMMONER_TIME - 0.1)
	check_equal(manager.enemies.size(), 1, "todavía está cargando")
	run.call(0.2)
	check_equal(manager.enemies.size(), 1 + GameConfig.GREAT_SUMMONER_BROOD, "la primera tanda")
	for i in 12:
		run.call(GameConfig.GREAT_SUMMONER_TIME + 0.1)
		check(manager.enemies.size() <= 1 + GameConfig.GREAT_SUMMONER_MAX_BROOD, "no pasa de su tope")
		for enemy in manager.enemies.duplicate():
			if enemy == great:
				continue
			kinds[enemy.type] = true
			var model: Enemy = armored if enemy is ArmoredZombie else spitter
			check(enemy.type == model.type and enemy.max_health < model.max_health * 0.6 and enemy.damage < model.damage and enemy.xp * 5 < model.xp,
					"%s: débil y casi sin experiencia" % Enemy.NAMES[enemy.type])
			check(not enemy is ArmoredZombie or (enemy.max_shield < armored.max_shield * 0.5 and enemy.shield_level == 0), "con el escudo más simple")
			enemy.alive = false
	check_equal(kinds.size(), 2, "de los dos tipos")
	run.call(0.1)
	manager.max_enemies = 2
	run.call(GameConfig.GREAT_SUMMONER_TIME * 3.0)
	check(manager.enemies.size() <= 2, "ni del máximo del mapa")
	var guarded := manager.enemies[1]
	var before := guarded.health
	guarded.take_damage(10.0)
	check(before - guarded.health <= 10.0 * GameConfig.GREAT_SUMMONER_WARD + 0.001 and guarded.is_warded(), "la coraza dorada frena los golpes")
	great.take_damage(1e9)
	check(not guarded.is_warded() and guarded.is_chilled() and guarded.alive, "al caer ella se rompe, y queda atontado")
	armored.free()
	spitter.free()


## Sale de vez en cuando en lugar de una común, desde su oleada, y nunca dos a la vez.
func test_great_summoners_are_rarer() -> void:
	for wave: int in [GameConfig.GREAT_SUMMONER_MIN_WAVE - 1, GameConfig.GREAT_SUMMONER_MIN_WAVE + 1]:
		var manager := create_manager()
		manager.current_wave = wave
		manager._boss_spawned = true
		var most := 0
		for i in 1500:
			manager._spawn_next()
			var greats := 0
			for enemy in manager.enemies:
				greats += int(enemy is SummonerZombie and enemy.is_variant)
			most = maxi(most, greats)
			# Las que no son mayores caen, para que vengan más
			for enemy in manager.enemies.duplicate():
				if not enemy is SummonerZombie or not enemy.is_variant:
					manager.enemies.erase(enemy)
					enemy.free()
		check_equal(most, 1 if wave >= GameConfig.GREAT_SUMMONER_MIN_WAVE else 0, "en la oleada %d" % wave)
		manager.free()


## Cada mini jefe marca su ataque: al que se queda le pega, y al que se corre no.
func test_elite_attacks_can_be_dodged() -> void:
	for type: Enemy.Type in [Enemy.Type.ARMORED, Enemy.Type.BROOD_CARRIER, Enemy.Type.BUFFER]:
		for dodges: bool in [false, true]:
			var player := create_player(CENTER)
			var manager := create_manager(player)
			var warnings := [0]
			manager.elite_warned.connect(func(_enemy: Enemy, _target: Vector2) -> void: warnings[0] += 1)
			var elite := manager.create_elite(type, CENTER + Vector2(-330, 0))
			manager.add_enemy(elite)
			var before := player.health
			var was_threatened := false
			for i in roundi((GameConfig.ELITE_ATTACK_FIRST + 2.2) / FRAME):
				manager.step(FRAME, player.position)
				was_threatened = was_threatened or elite.attack.threatens(CENTER, 0.0)
				if dodges and elite.attack.is_warning():
					player.position.y += 230.0 * FRAME
			check(warnings[0] == 1 and was_threatened, "%s: avisa una vez" % Enemy.NAMES[type])
			check_equal(player.health < before, not dodges, "%s: %s" % [Enemy.NAMES[type], "al que se corre no le pega" if dodges else "al que se queda sí"])
			check(elite.attack.state == EliteAttack.State.RESTING or type == Enemy.Type.ARMORED, "y vuelve a esperar")
			manager.free()
			player.free()


## El carnicero engancha al que se queda en la franja, lo arrastra y le baja la cuchilla. Al que se corre, nada.
func test_butcher_hooks_and_drags() -> void:
	for dodges: bool in [false, true]:
		var player := create_player(CENTER)
		var manager := create_manager(player)
		var butcher := manager.create_elite(Enemy.Type.BUTCHER, CENTER + Vector2(-380, 0))
		manager.add_enemy(butcher)
		var full := player.health
		var after_hook := 0.0
		var closest := INF
		for i in roundi((GameConfig.ELITE_ATTACK_FIRST + 4.0) / FRAME):
			manager.step(FRAME, player.position)
			if dodges and butcher.attack.state == EliteAttack.State.WARNING:
				player.position.y += 230.0 * FRAME
			if after_hook == 0.0 and player.health < full:
				after_hook = player.health
				check(player.position.distance_to(CENTER) < 1.0, "lo agarra donde estaba")
			closest = minf(closest, player.position.distance_to(butcher.position))
			if butcher.attack.state == EliteAttack.State.RESTING and butcher.attack._timer > 1.0 and i > 120:
				break
		check_equal(after_hook > 0.0, not dodges, "engancha solo al que se queda")
		if not dodges:
			check(closest < GameConfig.HOOK_END_GAP + 15.0, "lo trae hasta él")
			check(player.health < after_hook, "y le baja la cuchilla")
		check_equal(butcher.attack.state, EliteAttack.State.RESTING, "y vuelve a esperar")
		manager.free()
		player.free()


## El electricista encierra: el que se queda adentro termina electrocutado; por el lado apagado se sale sin daño.
func test_electrician_fence_has_a_way_out() -> void:
	for escapes: bool in [false, true]:
		var player := create_player(CENTER)
		var manager := create_manager(player)
		var electrician := manager.create_elite(Enemy.Type.ELECTRICIAN, CENTER + Vector2(-440, 0))
		manager.add_enemy(electrician)
		var fence: FenceAttack = electrician.attack
		var full := player.health
		var walked := 0.0
		for i in roundi((GameConfig.ELITE_ATTACK_FIRST + GameConfig.FENCE_WARNING + GameConfig.FENCE_TIME + 0.2) / FRAME):
			manager.step(FRAME, player.position)
			electrician.position = CENTER + Vector2(-440, 0)
			if fence.state == EliteAttack.State.RUSHING:
				var from := electrician.position
				if escapes and player.position.distance_to(fence.target) < 400.0:
					var side := fence._open_side()
					var exit := (fence._post(side) + fence._post((side + 1) % FenceAttack.POSTS)) / 2.0
					player.position += fence.target.direction_to(exit) * 230.0 * FRAME
				walked += from.distance_to(electrician.position)
		check_equal(player.health < full, not escapes, "sale sin daño por el lado apagado" if escapes else "al que se queda lo alcanza")
		check_equal(fence.state, EliteAttack.State.RESTING, "y se apaga")
		manager.free()
		player.free()


## El sepulturero va por abajo hasta la camioneta, avisa dónde sale y trae compañía. Bajo tierra casi no se lastima.
func test_digger_comes_from_below() -> void:
	for dodges: bool in [false, true]:
		var player := create_player(CENTER)
		var manager := create_manager(player)
		var digger := manager.create_elite(Enemy.Type.DIGGER, CENTER + Vector2(-450, 0))
		manager.add_enemy(digger)
		var full := player.health
		var was_buried := false
		for i in roundi((GameConfig.ELITE_ATTACK_FIRST + 4.0) / FRAME):
			manager.step(FRAME, player.position)
			if digger.attack.is_buried() and not was_buried:
				was_buried = true
				var before := digger.health
				digger.take_damage(40.0)
				check_near(before - digger.health, 40.0 * GameConfig.DIGGER_BURIED_DAMAGE, 0.01, "bajo tierra le llega poco")
			if dodges and digger.attack.state == EliteAttack.State.SPENT:
				player.position.y += 230.0 * FRAME
			if was_buried and digger.attack.state == EliteAttack.State.RESTING:
				break
		check(was_buried and digger.position.distance_to(CENTER) < 40.0 and not digger.airborne, "sale donde estaba la camioneta")
		check_equal(player.health < full, not dodges, "le pega solo al que se queda")
		manager.step(FRAME, player.position)
		check(manager.enemies.size() >= 1 + GameConfig.DIGGER_BROOD, "con compañía")
		manager.free()
		player.free()


## El cazador apunta, tira una ráfaga por la línea y no deja charcos.
func test_hunter_shoots_along_its_line() -> void:
	for dodges: bool in [false, true]:
		var player := create_player(CENTER)
		var manager := create_manager(player)
		var hunter := manager.create(Enemy.Type.HUNTER, CENTER + Vector2(-330, 0))
		manager.add_enemy(hunter)
		var full := player.health
		var shots := 0
		for i in roundi((GameConfig.ELITE_ATTACK_FIRST + GameConfig.HUNTER_AIM_TIME + 1.6) / FRAME):
			manager.step(FRAME, player.position)
			shots = maxi(shots, manager._bullets.size())
			if dodges and hunter.attack.is_warning():
				player.position.y += 230.0 * FRAME
		check(shots > 0, "dispara")
		check_equal(player.health < full, not dodges, "le pega solo al que se queda en la línea")
		check(manager._acid_puddles.is_empty(), "sin charcos")
		check(hunter.position.distance_to(CENTER) > 300.0, "tira plantado, de lejos")
		manager.free()
		player.free()


func test_elite_leaper_chains_its_leaps() -> void:
	for is_elite: bool in [false, true]:
		var player := create_player(CENTER)
		player.god_mode = true
		var manager := create_manager(player)
		var leaps := [0]
		manager.leapt.connect(func(_enemy: Enemy, _target: Vector2) -> void: leaps[0] += 1)
		var leaper := manager.create(Enemy.Type.LEAPER, CENTER + Vector2(-150, 0))
		if is_elite:
			leaper.promote()
		manager.add_enemy(leaper)
		var total: float = GameConfig.LEAPER_CROUCH_TIME + GameConfig.LEAPER_LEAP_TIME
		if is_elite:
			total += (GameConfig.ELITE_LEAPS - 1) * (GameConfig.ELITE_LEAP_CROUCH + GameConfig.LEAPER_LEAP_TIME)
		for i in roundi((total + 0.5) / FRAME):
			manager.step(FRAME, player.position)
		check_equal(leaps[0], GameConfig.ELITE_LEAPS if is_elite else 1, "saltos seguidos")
		check_equal(leaper.state, LeaperZombie.State.TIRED, "y queda agotado")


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
	check(not zombie.timers_running and zombie.tint == Color.WHITE, "vuelve a la normalidad")


func test_zombies_appear_out_of_sight() -> void:
	var game := create_game()
	game.enemies._random.seed = 3
	for center: Vector2 in [Vector2(100, 100), CENTER, Vector2(1700, 900)]:
		game.player.position = center
		game._update_camera()
		var screen := Rect2(game.camera_offset, Game.VIEW_SIZE)
		for i in 3000:
			check(not screen.has_point(game.enemies._random_edge_point()), "aparece fuera de la pantalla")
	Enemy.view = Rect2(0, 0, GameConfig.WORLD_WIDTH, GameConfig.WORLD_HEIGHT)


func test_elites_are_bigger_and_pay_more() -> void:
	check(Enemy.Type.size() <= GameSync.TYPE_MASK + 1, "los tipos entran en cinco bits")
	check_equal(EnemyManager.elite_count(GameConfig.ELITE_MIN_WAVE - 1), 0, "al principio no hay")
	check_equal(EnemyManager.elite_count(GameConfig.ELITE_MIN_WAVE), 1, "el primero")
	check_equal(EnemyManager.elite_count(GameConfig.BRUISER_BOSS_WAVE + 10), 0, "con un jefe no salen")
	var game := create_game()
	game.enemies.spawn_enabled = false
	game.enemies.current_wave = GameConfig.ELITE_MIN_WAVE
	game.player.god_mode = true
	game.weapons.weapons.clear()
	for type in Enemy.ELITES:
		var common := game.enemies.create(type, CENTER)
		var elite := game.enemies.create_elite(type, CENTER)
		check(elite.size > common.size and elite.max_health > common.max_health * 3.0 and elite.damage > common.damage, "%s: más de todo" % Enemy.NAMES[type])
		game.loot.orbs.clear()
		game.enemies.add_enemy(elite)
		game.enemies.add_enemy(common)
		elite.take_damage(1e9)
		for i in 60:
			game.enemies.step(FRAME, game.player.position)
		check_equal(game.loot.orbs.size(), GameConfig.ELITE_ORBS, "%s: deja varios orbes" % Enemy.NAMES[type])
		game.enemies.clear_all()


## Lo que suma cada mini jefe.
func test_elites_have_their_own_trick() -> void:
	var player := create_player(CENTER)
	var manager := create_manager(player)
	var armored: ArmoredZombie = manager.create_elite(Enemy.Type.ARMORED, CENTER + Vector2(100, 0))
	manager.add_enemy(armored)
	var before := player.health
	armored._wear_shield(1e9)
	check(player.health < before, "al rompérsele el escudo golpea al que está cerca")
	player.position = CENTER + Vector2(600, 0)
	before = player.health
	armored._break_shield()
	check_equal(player.health, before, "y al que está lejos no")
	var witch: BufferZombie = manager.create_elite(Enemy.Type.BUFFER, CENTER)
	check(witch.healing > GameConfig.BUFFER_HEAL and witch.radius > GameConfig.BUFFER_AURA_RADIUS, "la bruja cura más y más lejos")
	witch.attack.players = manager.players
	for has_shield: bool in [true, false]:
		player.shield_ready = has_shield
		witch.attack.target = player.position
		witch.attack._fire()
		check_equal(player.curse_left > 0.0, not has_shield, "la maldición la engrilla, salvo que la frene la chapa")
	var normal := player.speed
	check_near(player.current_speed(), normal * GameConfig.ELITE_HEX_SPEED, 0.01, "y anda más lento")
	for i in roundi(GameConfig.ELITE_HEX_TIME / FRAME) + 2:
		player.step(FRAME)
	check_near(player.current_speed(), normal, 0.01, "un rato")
	player.health = player.max_health
	witch.free()
	manager.clear_all()
	for is_elite: bool in [false, true]:
		manager._acid_puddles.clear()
		var leaper: LeaperZombie = manager.create(Enemy.Type.LEAPER, CENTER)
		var carrier := manager.create(Enemy.Type.BROOD_CARRIER, CENTER)
		if is_elite:
			leaper.promote()
			carrier.promote()
		manager.add_enemy(leaper)
		manager.add_enemy(carrier)
		leaper.mirror_leap(CENTER)
		leaper._land()
		check_equal(manager._acid_puddles.size(), 1 if is_elite else 0, "charco del saltador")
		carrier.take_damage(1e9)
		for i in 40:
			manager.step(FRAME, player.position)
		check_equal(manager._acid_puddles.size(), 2 if is_elite else 0, "y del portador")
		manager.clear_all()


func test_variants_are_different() -> void:
	var manager := create_manager()
	manager.current_wave = 8
	for type in Enemy.VARIANTS:
		var common := manager.create(type, CENTER)
		var variant := manager.create(type, CENTER)
		variant.mutate()
		check(variant.tint != common.tint and variant.size != common.size and variant.xp > common.xp, "%s: se distingue y deja más" % Enemy.NAMES[type])
		manager.add_enemy(common)
		manager.add_enemy(variant)
		variant.apply_buff(0.2, 0.1, 1.0)
		variant.end_buff()
		variant.take_damage(0.0)
		variant.update_buff(1.0)
		check_equal(variant.tint, variant.skin, "vuelve a su color")
		variant.take_damage(1e9)
		manager._remove_dead()
		check_equal(manager._acid_puddles.size(), 1 if type == Enemy.Type.EXPLOSIVE else 0, "%s: charco" % Enemy.NAMES[type])
		manager.clear_all()


## Salen desde su oleada, y más o menos uno de cada siete.
func test_waves_bring_variants() -> void:
	var manager := create_manager()
	for wave: int in [3, 5, 21]:
		manager.current_wave = wave
		manager._boss_spawned = true
		manager._elites_left = 0
		var able := 0
		var changed := 0
		for i in 3000:
			manager._spawn_next()
			var enemy := manager.enemies[0]
			var index := Enemy.VARIANTS.find(enemy.type)
			if index >= 0 and wave >= Enemy.VARIANT_WAVES[index]:
				able += 1
				changed += int(enemy.is_variant)
			else:
				# La invocadora tiene su propia prueba
				check(not enemy.is_variant or enemy is SummonerZombie, "todavía no le toca")
			manager.enemies.clear()
			enemy.free()
		if able > 0:
			check_near(changed / float(able), GameConfig.VARIANT_CHANCE, 0.04, "variantes en la oleada %d" % wave)


func test_waves_bring_their_elites() -> void:
	var game := create_game()
	game.player.god_mode = true
	game.enemies.spawn_enabled = true
	game.enemies.current_wave = 6
	game.enemies._wave_in_progress = false
	var seen := {}
	for i in 60 * 60:
		game.enemies._update_wave(FRAME)
		for enemy in game.enemies.enemies:
			if enemy.is_elite:
				seen[enemy] = true
		if game.enemies._remaining_in_wave == 0:
			break
	check_equal(seen.size(), EnemyManager.elite_count(7), "mini jefes en la oleada 7")


## La última oleada: aparece el Sereno, solo él, con pocos zombis; pasa por todas sus partes, y cuando cae se gana.
func test_final_wave_is_won() -> void:
	var game := create_game()
	game.player.god_mode = true
	game.weapons.weapons.clear()
	game.enemies.spawn_enabled = true
	game.enemies.current_wave = GameConfig.FINAL_WAVE - 1
	game.enemies._wave_in_progress = false
	var phases: Array[int] = []
	var crowd := 0
	for i in 60 * 120:
		game.enemies.step(FRAME, game.player.position)
		if game.is_won:
			break
		crowd = maxi(crowd, game.enemies.enemies.size())
		check(game.enemies.elites.is_empty(), "sin mini jefes")
		var boss := game.enemies.boss as NightGuard
		if boss == null:
			check(game.enemies.boss == null, "no viene ningún otro jefe")
			continue
		if boss.phase not in phases:
			phases.append(boss.phase)
		# Un golpe enorme cada tanto, y los generadores rotos a mano
		if i % 30 == 0 and boss.alive:
			boss.generators = 0
			boss.take_damage(1e9)
	check_equal(phases, [0, 1, 2, 3] as Array[int], "pasa por las cuatro partes")
	check(crowd <= GameConfig.FINAL_ENEMIES, "lo acompañan pocos: %d" % crowd)
	check(game.loot.scrap.size() >= GameConfig.FINAL_SCRAP * 3, "deja chatarra en cada cambio")
	check(game.is_won and game.is_over() and not game.is_lost(), "se gana la partida")
	check_equal(game.enemies.current_wave, GameConfig.FINAL_WAVE, "no hay más oleadas")
	for i in 30:
		game.step(FRAME, Vector2.ZERO)
	check(game.is_won, "queda en el cartel")


## Un Sereno solo, en la parte que se pida y sin nada que lo frene.
func _night_guard(phase: NightGuard.Phase, center: Vector2, players: Array[Player]) -> NightGuard:
	var boss := NightGuard.create_final(center, 1.0, 1)
	add_child(boss)
	boss.position = center
	boss.players = players
	boss.prey = players
	boss.phase = phase
	boss._guard = 0.0
	return boss


func test_night_guard_phases_cannot_be_skipped() -> void:
	var boss := _night_guard(NightGuard.Phase.ROUND, CENTER, [])
	for next in [NightGuard.Phase.POWER, NightGuard.Phase.BLACKOUT, NightGuard.Phase.LAST]:
		boss._guard = 0.0
		boss.generators = 0
		boss.take_damage(1e9)
		check(boss.alive and boss.phase == next, "de a una parte: %s" % boss.stage_title())
		check_near(boss.health, boss.max_health * GameConfig.FINAL_PHASES[next - 1], boss.max_health * 0.02, "y con la vida justa")
		var health := boss.health
		boss.take_damage(1e9)
		check_equal(boss.health, health, "mientras cambia no recibe daño")
	boss._guard = 0.0
	boss.take_damage(1e9)
	check(not boss.alive and not boss.can_be_removed(), "cae de a poco")
	for i in 60 * 4:
		boss.step(FRAME, CENTER)
	check(boss.can_be_removed(), "y termina de caer")


## Cada ataque le pega al que se queda quieto sin matarlo, avisando antes, y cualquier vehículo lo puede esquivar.
func test_night_guard_attacks_can_be_dodged() -> void:
	seed(5)
	for vehicle: Vehicle.Type in Vehicle.Type.values():
		for phase: int in NightGuard.ROUTINES.size():
			for turn in NightGuard.ROUTINES[phase].size():
				if NightGuard.ROUTINES[phase].find(NightGuard.ROUTINES[phase][turn]) < turn:
					continue
				for place: Vector2 in [CENTER, Vector2(300, 250), Vector2(1500, 850)]:
					for dodges: bool in [false, true]:
						var player := create_player(place)
						player.vehicle = Vehicle.of(vehicle)
						player.armor = 0.0
						if phase == NightGuard.Phase.LAST:
							# Con el alambrado ya cerrado
							player.position = place.lerp(Arena.size / 2.0, 0.5)
						var boss := _night_guard(phase as NightGuard.Phase, player.position + Vector2(260, 90) * (1.0 if place.x < 900.0 else -1.0), [player])
						boss._zone_time = GameConfig.FINAL_ZONE_TIME
						boss._attacks = turn
						boss._attack(player.position)
						var what := "%s, ataque %d de la parte %d" % [player.vehicle.name, boss.attack_kind(), phase]
						var warning := 0.0
						while boss.special_time >= 0.0:
							if dodges:
								player.set_movement(_guard_way_out(boss, player))
								player.step(FRAME)
							elif boss.attack_kind() == NightGuard.Attack.SIGNAL:
								# Con el semáforo es al revés: el distraído es el que sigue andando
								player.set_movement(_roaming(boss, player))
								player.step(FRAME)
							boss.step(FRAME, player.position)
							if player.health == player.max_health:
								warning += FRAME
						var lost := player.max_health - player.health
						if dodges:
							check_equal(lost, 0.0, what + ": daño al que esquiva desde %s" % place)
						else:
							check(lost > 0.0 or place != CENTER, what + ": le pega al que se queda")
							check(lost < player.max_health * 0.75, what + ": no lo mata: %.0f" % lost)
							check(warning > 0.9, what + ": avisa antes: %.2f s" % warning)
						boss.free()
						player.free()


## Va adonde le piden y, si no le piden nada, a lo más libre que tenga a mano.
func _guard_way_out(boss: NightGuard, player: Player) -> Vector2:
	if boss.attack_kind() == NightGuard.Attack.BANDS:
		return _way_to_cold_band(boss, player)
	# Frena un rato después de que se pone en rojo, como cualquiera
	if boss.forbids_moving() and boss.forbids_moving(-0.25):
		return Vector2.ZERO
	if boss.attack_kind() == NightGuard.Attack.SIGNAL:
		return _roaming(boss, player)
	if boss.attack_kind() == NightGuard.Attack.SPOTS:
		return _way_from_spots(boss, player)
	var goal := boss.goal_for(player.position)
	if boss.attack_kind() == NightGuard.Attack.TICKETS and player.position.distance_to(goal) < 160.0:
		return player.position.direction_to(goal).round()
	var best := Vector2.ZERO
	var best_score := -INF
	for i in 9:
		var way := Vector2.ZERO if i == 8 else Vector2.from_angle(i * PI / 4.0)
		var score := 0.0
		for ahead: float in [0.03, 0.1, 0.25, 0.45, 0.7, 1.0]:
			var next := Player.clamped_to_world(player.position + way * player.speed * ahead)
			if boss.threatens(next, ahead, 8.0):
				score -= 100.0
			if goal != Vector2.INF:
				score -= next.distance_to(goal) * 0.1
			score -= maxf(0.0, 150.0 - next.distance_to(boss.position)) * 0.05
		if score > best_score + 0.01:
			best_score = score
			best = way.round()
	return best


## Da vueltas sin irse contra el alambrado.
func _roaming(boss: NightGuard, player: Player) -> Vector2:
	if player.position.distance_to(Arena.size / 2.0) > 200.0:
		return player.position.direction_to(Arena.size / 2.0).round()
	return Vector2.from_angle(floorf(boss.special_time / 0.5) * PI / 2.0).round()


## Para donde el reflector lo tenga menos tiempo adentro, aunque haya que pasarle por el medio.
func _way_from_spots(boss: NightGuard, player: Player) -> Vector2:
	var best := Vector2.ZERO
	var best_score := -INF
	for i in 8:
		var way := Vector2.from_angle(i * PI / 4.0)
		var here := player.position
		var spot := boss.marks[0]
		var score := 0.0
		for step in 12:
			here = Player.clamped_to_world(here + way * player.speed * 0.15)
			spot = spot.move_toward(here, player.speed * GameConfig.FINAL_SPOT_CHASE * 0.15)
			score -= 100.0 if here.distance_to(spot) < GameConfig.FINAL_SPOT_RADIUS else 0.0
		score += minf(here.distance_to(spot), 400.0) * 0.2 - here.distance_to(Arena.size / 2.0) * 0.03
		if score > best_score + 0.01:
			best_score = score
			best = way.round()
	return best


## Derecho a la franja sin descarga más cercana, como haría una persona que las ve pintadas en el piso.
func _way_to_cold_band(boss: NightGuard, player: Player) -> Vector2:
	var pulse := int(boss.special_time / GameConfig.FINAL_BAND_FUSE)
	for step in range(0, 400, 10):
		for i in 8:
			var way := Vector2.from_angle(i * PI / 4.0)
			var place := player.position + way * step
			if place == Player.clamped_to_world(place) and not boss.is_hot(place, pulse, 8.0) \
					and (boss.phase != NightGuard.Phase.LAST or place.distance_to(Arena.size / 2.0) < boss.zone_radius(0.0) - 60.0):
				return way.round() if step > 0 else Vector2.ZERO
	return Vector2.ZERO


## Con corriente no recibe daño; al chocar los generadores, con cualquier vehículo, queda aturdido.
func test_night_guard_generators() -> void:
	for crew in range(1, 5):
		Arena.fit(crew)
		var player := create_player(Vector2(100, 100))
		player.god_mode = true
		player.vehicle = Vehicle.of(crew - 1)
		var fallen := create_player(NightGuard.generator_place(0))
		fallen.fall()
		var boss := _night_guard(NightGuard.Phase.ROUND, Arena.size / 2.0, [player, fallen])
		boss.take_damage(1e9)
		check_equal(boss._generators_left(), GameConfig.FINAL_GENERATORS + crew - 1, "generadores para %d" % crew)
		boss._guard = 0.0
		var health := boss.health
		boss.take_damage(500.0)
		check_equal(boss.health, health, "la corriente lo protege")
		check(boss.is_guarded(), "y se ve")
		var time := 0.0
		while boss.generators != 0 and time < 90.0:
			player.set_movement(player.position.direction_to(boss.goal_for(player.position)))
			player.step(FRAME)
			boss.step(FRAME, player.position)
			time += FRAME
		check(time < 25.0 + 15.0 * crew, "uno solo los rompe a todos, aunque haya un caído: %.0f s" % time)
		check(boss.is_stunned(), "queda aturdido")
		boss.take_damage(100.0)
		check_near(health - boss.health, 100.0 * GameConfig.FINAL_STUN_WEAKNESS, 0.01, "y recibe más daño")
	Arena.fit(1)


## Desde cualquier rincón del mapa, el vehículo más lento llega a un círculo de luz.
func test_night_guard_lamps_are_at_hand() -> void:
	for crew in [1, 4]:
		Arena.fit(crew)
		var boss := _night_guard(NightGuard.Phase.BLACKOUT, Arena.size / 2.0, [])
		for i in 40:
			boss.special_center = Vector2(randf() * Arena.size.x, randf() * Arena.size.y)
			boss.special_angle = randf() * TAU
			for j in 25:
				var here := Player.clamped_to_world(Vector2(j % 5, j / 5) / 4.0 * Arena.size)
				var way := here.distance_to(boss.closest_lamp(here)) - GameConfig.FINAL_LAMP_RADIUS
				check(way < GameConfig.ARMORED_SPEED * (GameConfig.FINAL_SCREAM_TIME - 0.9), "queda a mano: a %.0f píxeles" % way)
	Arena.fit(1)


## La multa se paga pasando por la cabina, y sirve que la pague un compañero. La que no se paga cae encima y salpica.
func test_night_guard_tickets() -> void:
	seed(3)
	Arena.fit(2)
	var payer := create_player(CENTER)
	var mate := create_player(CENTER + Vector2(90, 0))
	for pays: bool in [true, false]:
		var boss := _night_guard(NightGuard.Phase.ROUND, CENTER + Vector2(0, 300), [payer, mate])
		boss._attacks = NightGuard.ROUTINES[0].find(NightGuard.Attack.TICKETS)
		boss._attack(CENTER)
		check_equal(boss.marks.size(), 2, "una cabina para cada uno")
		for i in 2:
			var gap := boss.marks[i].distance_to(boss.players[i].position)
			check(gap > 200.0 and gap < payer.speed * GameConfig.FINAL_TICKET_TIME * 0.7, "queda a mano: a %.0f píxeles" % gap)
		var time := 0.0
		while boss.special_time >= 0.0:
			if pays and time > 1.0:
				payer.position = boss.marks[0 if time < 1.5 else 1]
			boss.step(FRAME, CENTER)
			time += FRAME
		if pays:
			check(time < 2.0, "con todas pagas no se espera")
			check_equal(payer.health + mate.health, payer.max_health + mate.max_health, "y no lastima a nadie")
			payer.position = CENTER
		else:
			var expected := (GameConfig.FINAL_TICKET_DAMAGE + GameConfig.FINAL_TICKET_SPLASH) * (1.0 - payer.armor)
			check_near(payer.max_health - payer.health, expected, 0.1, "la suya y lo que salpica la del compañero")
			check_equal(boss.zaps, 3, "y se cuenta a quién le cayó")
	Arena.fit(1)


## Con el semáforo en rojo solo le pega al que se mueve, y perdona al que está frenando.
func test_night_guard_red_light() -> void:
	var still := create_player(CENTER)
	var moving := create_player(CENTER + Vector2(200, 0))
	var boss := _night_guard(NightGuard.Phase.ROUND, CENTER + Vector2(0, 400), [still, moving])
	boss._attacks = NightGuard.ROUTINES[0].find(NightGuard.Attack.SIGNAL)
	boss._attack(CENTER)
	moving.set_movement(Vector2.RIGHT)
	var hits := 0
	while boss.special_time >= 0.0:
		var before := moving.health
		still.set_movement(Vector2.ZERO if boss.forbids_moving(-GameConfig.FINAL_SIGNAL_GRACE * 0.8) else Vector2.LEFT)
		boss.step(FRAME, CENTER)
		if moving.health < before:
			hits += 1
			check(boss.forbids_moving(), "solo pega en rojo")
	check_equal(hits, GameConfig.FINAL_SIGNAL_ROUNDS, "una vez por cada rojo")
	check_equal(still.health, still.max_health, "al que frena, no")


## De cada tres carriles hay uno libre, que se corre en cada tanda, y a nadie le queda lejos.
func test_night_guard_traffic_leaves_a_lane() -> void:
	for crew in [1, 4]:
		Arena.fit(crew)
		var boss := _night_guard(NightGuard.Phase.POWER, Arena.size / 2.0, [])
		for i in 60:
			boss._start_special(Vector2(randf(), randf()) * Arena.size, i % 4 * PI / 2.0, NightGuard.Attack.TRAFFIC | (NightGuard.REVERSED if i % 8 > 3 else 0))
			check(not boss.is_free_lane(0, 0), "el que tenía adelante hay que dejarlo")
			for wave in GameConfig.FINAL_TRAFFIC_WAVES:
				# Justo cuando la tanda anterior ya le pasó por al lado
				boss.special_time = GameConfig.FINAL_TRAFFIC_AIM + (wave - 1) * GameConfig.FINAL_TRAFFIC_GAP
				var here := Player.clamped_to_world(Vector2(randf(), randf()) * Arena.size)
				var lane := boss.free_lane(here)
				check(lane != NightGuard.NOWHERE, "siempre hay un carril libre")
				var arrives := (boss._traffic_way().dot(lane - boss.special_center) - boss.traffic_front(0, 0.0)) / GameConfig.FINAL_TRAFFIC_SPEED
				check(not boss.traffic_reaches(lane, arrives, NightGuard.TOUCH) or wave > 0, "y ahí no pega")
				check(lane.distance_to(here) < GameConfig.FINAL_TRAFFIC_LANE * 2.5, "queda a mano: a %.0f píxeles" % lane.distance_to(here))
	Arena.fit(1)


## Dos camionetas en el mismo reflector lo cargan al doble: conviene separarse.
func test_night_guard_spots_punish_crowds() -> void:
	var times: Array[float] = []
	for crew in [1, 2]:
		var players: Array[Player] = []
		for i in crew:
			players.append(create_player(CENTER + Vector2(i * 40, 0)))
		var boss := _night_guard(NightGuard.Phase.BLACKOUT, CENTER + Vector2(0, 400), players)
		boss._attacks = NightGuard.ROUTINES[2].find(NightGuard.Attack.SPOTS)
		boss._attack(CENTER)
		boss.marks[0] = CENTER
		while boss.special_time >= 0.0 and players[0].health == players[0].max_health:
			boss.step(FRAME, CENTER)
		times.append(boss.special_time - GameConfig.FINAL_SPOT_AIM)
	check_near(times[0], GameConfig.FINAL_SPOT_CHARGE, 0.05, "solo, hay tiempo de salir")
	check_near(times[1], times[0] / 2.0, 0.05, "juntos, la mitad")


## El faro lo deja agotado, y ahí recibe más.
func test_night_guard_is_spent_after_the_lighthouse() -> void:
	var boss := _night_guard(NightGuard.Phase.LAST, CENTER + Vector2(300, 0), [])
	boss._attacks = NightGuard.ROUTINES[3].find(NightGuard.Attack.LIGHTHOUSE)
	boss._attack(CENTER)
	var arms := 0
	while boss.special_time >= 0.0:
		arms = maxi(arms, boss.arm_count(boss.special_time))
		boss.step(FRAME, CENTER)
	check_equal(arms, NightGuard.HOUSE_ARMS.size(), "se van sumando haces")
	check(boss.is_stunned(), "queda agotado")
	check(boss.position.distance_to(Arena.size / 2.0) < 1.0, "en el medio del estacionamiento")


## Al final afuera del alambrado se pierde vida, y adentro no.
func test_night_guard_fence_closes() -> void:
	var inside := create_player(CENTER)
	var outside := create_player(Vector2(60, 60))
	var boss := _night_guard(NightGuard.Phase.LAST, CENTER + Vector2(0, 200), [inside, outside])
	boss._rest = 1e9
	for i in 60:
		boss.step(FRAME, CENTER)
	check_equal(outside.health, outside.max_health, "al principio llega a todo el mapa")
	boss._zone_time = GameConfig.FINAL_ZONE_TIME
	for i in 60:
		boss.step(FRAME, boss.position)
	check_near(outside.max_health - outside.health, GameConfig.FINAL_ZONE_DAMAGE * (1.0 - outside.armor), 0.5, "afuera lastima")
	check_equal(inside.health, inside.max_health, "adentro no")


func test_experience_jumps_every_few_waves() -> void:
	check_equal(EnemyManager.xp_step(GameConfig.XP_STEP_WAVES - 1), 1.0, "antes no")
	check_near(EnemyManager.xp_step(GameConfig.XP_STEP_WAVES), 1.0 + GameConfig.XP_STEP_BONUS, 0.001, "el primer salto")
	check_near(EnemyManager.xp_step(GameConfig.XP_LATE_WAVE + 1), (1.0 + (GameConfig.XP_LATE_WAVE + 1) / GameConfig.XP_STEP_WAVES * GameConfig.XP_STEP_BONUS) * GameConfig.XP_LATE_GROWTH ** 2, 0.001, "desde la 10 crece en cada una")


## Lo que viaja en la transparencia tiene que salir igual del otro lado: es la cuenta que hace el shader.
func test_lively_code_survives_the_trip() -> void:
	for bend: Vector2 in [Vector2.ZERO, Vector2(-7, 4), Vector2(15, -12), Vector2(500, 500), Vector2(-500, -500)]:
		for time: float in [0.0, 3.3, 7.999]:
			Lively.clock = time
			var trip := PackedFloat32Array([Lively.pack(bend)])  # 32 bits, como en la placa
			var code := int(trip[0] + 0.5) - 4
			var seen := bend.clamp(-Lively.LIMIT, Lively.LIMIT)
			check(trip[0] >= 4.0, "no se confunde con un dibujo común")
			check_near(((code >> 10) & 127) - 64.0, seen.x, 0.5, "de costado")
			check_near(((code >> 17) & 63) * 2.0 - 64.0, seen.y, 1.0, "de alto")
			check_near((code & 1023) / 128.0, time, 0.01, "cuándo")
	Lively.clock = 0.0


func test_hits_and_bites_bend_and_settle() -> void:
	var enemy := FastZombie.new(CENTER)
	add_child(enemy)
	enemy._lively(Color.WHITE)
	Lively.step(1.0)
	enemy._direction = 2  # mira a la derecha
	enemy.take_damage(enemy.max_health * 0.3)
	enemy._lively(Color.WHITE)
	check(enemy._bend.x < -5.0, "el golpe lo dobla para atrás: %s" % enemy._bend)
	Lively.step(1.0)
	enemy.bite()
	enemy._lively(Color.WHITE)
	check(enemy._bend.x > 5.0, "muerde para adelante: %s" % enemy._bend)
	Lively.step(1.0)
	enemy._lively(Color.WHITE)
	check(enemy._bend.length() < 0.5, "y vuelve a su lugar: %s" % enemy._bend)


## Los muertos caen, se van solos y no se acumulan.
func test_fallen_bodies_fade_away() -> void:
	var fallen := Fallen.new()
	add_child(fallen)
	for i in Fallen.CAPACITY * 2:
		fallen.add(Figure.fast, CENTER, 1.0, i % 48, 1.0, Color.WHITE)
	fallen.step(FRAME)
	check(not fallen._is_empty, "se los ve caer")
	for i in int(Fallen.TOTAL_TIME * 60) + 2:
		fallen.step(FRAME)
	check(fallen._is_empty, "y se van")
	check_equal(fallen.get_child_count(), 0, "sin crear nada")
