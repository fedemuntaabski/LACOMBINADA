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
		check(events._wait >= GameConfig.EVENT_WAIT and events._wait <= GameConfig.EVENT_WAIT + GameConfig.EVENT_WAIT_EXTRA + 0.3, "la espera es al azar: %s" % events._wait)
		events.step(events._wait - 0.1, false)
	check_equal(kinds.size(), 20, "cuántos hubo")
	for i in range(1, kinds.size()):
		check(kinds[i] != kinds[i - 1], "no se repite el mismo dos veces seguidas")


func test_one_thing_at_a_time() -> void:
	var game := _quiet_game()
	game.missions.start(Mission.Kind.KILLS)
	game.events._wait = 0.0
	for i in 30:
		game.step(FRAME, Vector2.ZERO)
	check_equal(game.events.current, EventManager.NONE, "con una misión en curso no empieza un evento")
	game.missions._finish(true)
	game.step(FRAME, Vector2.ZERO)
	check(game.events._wait > GameConfig.CALM_TIME - 0.1, "y después hay un respiro")
	game.missions._wait = 0.0
	game.events.start(EventManager.Kind.STAMPEDE)
	game.step(FRAME, Vector2.ZERO)
	check(game.missions.current == null and game.enemies.is_wave_paused, "con un enjambre no hay misión ni entra el resto de la oleada")
	game.events.time_left = 0.0
	game.enemies.boss = Boss.create(5, Vector2.ZERO)
	game.enemies.add_enemy(game.enemies.boss)
	game.events._wait = 0.0
	for i in 30:
		game.missions._wait = minf(game.missions._wait, 0.0)
		game.step(FRAME, Vector2.ZERO)
	check(game.missions.current == null and game.events.current == EventManager.NONE, "con un jefe no empieza nada")


func test_banners_wait_their_turn() -> void:
	var hud := _quiet_game().hud
	hud._update_banner(FRAME)
	hud.announce("UNO", "con explicación")
	hud.announce("DOS")
	check_equal(hud._banner_text, "UNO", "no lo tapa")
	hud.announce("TRES", "también explica")
	hud._banner_left = 0.0
	hud._update_banner(FRAME)
	check_equal([hud._banner_text, hud._next_text], ["TRES", ""], "sale después, y gana el que explica")
	hud.announce("JEFE", "", true)
	check_equal(hud._banner_text, "JEFE", "lo urgente no espera")


func test_frenzy_hurts_everyone_more() -> void:
	var game := _quiet_game()
	var zombie := _zombie(game, Vector2(600, 0))
	game.events.start(EventManager.Kind.FRENZY)
	game.step(FRAME, Vector2.ZERO)
	zombie.take_damage(100.0)
	check_near(1e6 - zombie.health, 100.0 * GameConfig.EVENT_FRENZY_WEAPONS, 0.1, "al zombi")
	game.player.damage(10.0)
	check_near(game.player.max_health - game.player.health, 10.0 * GameConfig.EVENT_FRENZY_DAMAGE * (1.0 - game.player.armor), 0.01, "a la camioneta")
	game.events.time_left = 0.0
	game.step(FRAME, Vector2.ZERO)
	game.step(FRAME, Vector2.ZERO)
	check_equal(Enemy.weakness, 1.0, "al terminar vuelve todo a la normalidad")


func test_rush_speeds_up_everyone() -> void:
	var game := _quiet_game()
	var before := game.player.current_speed()
	game.events.start(EventManager.Kind.RUSH)
	game.step(FRAME, Vector2.ZERO)
	check_near(game.player.current_speed(), before * GameConfig.EVENT_RUSH_TRUCK, 0.01, "la camioneta")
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
	check(game.enemies.enemies.size() >= GameConfig.EVENT_STAMPEDE_COUNT, "llega la primera tanda: %d" % game.enemies.enemies.size())
	check_equal(game.enemies.bounty, GameConfig.EVENT_STAMPEDE_XP, "y dejan más experiencia")
	for i in ceili(GameConfig.EVENT_STAMPEDE_GAP * (GameConfig.EVENT_STAMPEDE_GROUPS - 1) * 60.0) + 5:
		game.events.step(FRAME, false)
	game.enemies.step(FRAME, game.player.position)
	check(game.enemies.enemies.size() + game.enemies.total_kills >= GameConfig.EVENT_STAMPEDE_COUNT * GameConfig.EVENT_STAMPEDE_GROUPS,
			"y después las demás: %d" % game.enemies.enemies.size())
	var scrap := game.loot.scrap.size()
	game.events.start(EventManager.Kind.SUPPLIES)
	check_equal(game.loot.scrap.size(), scrap + GameConfig.EVENT_SUPPLIES, "cayó la chatarra")
	check(game.events.has_supplies(), "la flecha los señala")
	game.loot.scrap.clear()
	check(not game.events.has_supplies(), "hasta que se juntan")


## Los enjambres traen lo que dicen: el común, algunos escupidores; la muralla, pocos zombis con escudo y más débiles.
func test_swarms_bring_what_they_say() -> void:
	for wave: int in [GameConfig.SPITTER_MIN_WAVE - 1, 12]:
		var game := _quiet_game()
		game.enemies.current_wave = wave
		game.enemies.send_stampede(40)
		var spitters := 0
		for enemy in game.enemies._pending:
			spitters += int(enemy.type == Enemy.Type.SPITTER)
			check(enemy.type in [Enemy.Type.SPITTER, Enemy.Type.FAST] and enemy.xp == GameConfig.XP_FAST_ZOMBIE, "deja lo mismo que un rápido")
		check_equal(spitters, 0 if wave < GameConfig.SPITTER_MIN_WAVE else 40 / GameConfig.EVENT_STAMPEDE_SPITTER_EVERY, "escupidores en la oleada %d" % wave)
	var game := _quiet_game()
	game.enemies.current_wave = 12
	var model: ArmoredZombie = game.enemies.create(Enemy.Type.ARMORED, Vector2.ZERO)
	game.events.start(EventManager.Kind.SHIELDS)
	check_equal(game.enemies._pending.size(), GameConfig.EVENT_SHIELDS_COUNT, "la primera fila")
	for i in ceili(GameConfig.EVENT_SHIELDS_GAP * GameConfig.EVENT_SHIELDS_GROUPS * 60.0) + 5:
		game.events.step(FRAME, false)
	check_equal(game.enemies._pending.size(), GameConfig.EVENT_SHIELDS_COUNT * GameConfig.EVENT_SHIELDS_GROUPS, "y después las demás")
	for enemy: ArmoredZombie in game.enemies._pending:
		check(enemy.max_health < model.max_health and enemy.max_shield < model.max_shield * 0.6 and enemy.damage < model.damage and enemy.xp < model.xp, "más débiles")
	for i in GameConfig.EVENT_SHIELDS_COUNT - 1:
		check_near(game.enemies._pending[i].position.distance_to(game.enemies._pending[i + 1].position), GameConfig.EVENT_SHIELDS_SPREAD, 20.0, "en fila")
	check_equal(game.events.experience(), 1.0, "sin experiencia de más")
	model.free()


## Con el mapa lleno, la muralla espera su lugar sin pasarse del máximo.
func test_shields_wait_for_room() -> void:
	var game := _quiet_game()
	game.enemies.current_wave = 12
	game.enemies.max_enemies = 0
	game.events.start(EventManager.Kind.SHIELDS)
	game.events.step(FRAME, false)
	check_equal(game.enemies._pending.size(), 0, "no entra ninguno")
	game.enemies.max_enemies = 3
	game.events.step(FRAME, false)
	check_equal(game.enemies._pending.size(), 3, "entran los que caben")


func test_supplies_are_guarded() -> void:
	for i in 10:
		var game := _quiet_game()
		game.enemies.current_wave = 6
		game.enemies.crowd = 1.5
		game.events.set_seed(i)
		game.events.start(EventManager.Kind.SUPPLIES)
		var expected := roundi(int(GameConfig.EVENT_SUPPLIES_GUARDS + GameConfig.EVENT_SUPPLIES_GUARDS_PER_WAVE * 5) * 1.5)
		check_equal(game.enemies._pending.size(), expected, "cuántos los cuidan")
		for guard in game.enemies._pending:
			check(guard.position.distance_to(game.player.position) >= GameConfig.EVENT_SUPPLIES_GUARDS_GAP - 40.0, "ninguno encima de la camioneta")
			check(guard.position.distance_to(game.events.place) >= GameConfig.EVENT_SUPPLIES_GUARDS_NEAR - 40.0, "ni encima de la chatarra")
	var full := _quiet_game()
	full.enemies.max_enemies = 3
	full.events.start(EventManager.Kind.SUPPLIES)
	check_equal(full.enemies._pending.size(), 3, "sin pasarse del máximo")


func test_events_wait_for_their_wave() -> void:
	var game := _quiet_game()
	for wave: int in [GameConfig.EVENT_HUNT_MIN_WAVE - 1, GameConfig.EVENT_HUNT_MIN_WAVE]:
		game.enemies.current_wave = wave
		var seen := {}
		game.events._last = EventManager.Kind.RUSH
		for i in 300:
			seen[game.events._pick()] = true
		check_equal(seen.has(EventManager.Kind.HUNT), wave >= GameConfig.EVENT_HUNT_MIN_WAVE, "la cacería en la oleada %d" % wave)
		check_equal(seen.has(EventManager.Kind.SHIELDS), wave >= GameConfig.EVENT_SHIELDS_MIN_WAVE, "la muralla en la oleada %d" % wave)
		check(not seen.has(EventManager.Kind.RUSH) and seen.has(EventManager.Kind.FRENZY) and seen.has(EventManager.Kind.SUPPLIES), "los demás, menos el que acaba de pasar")


func test_events_do_not_repeat_until_all_came() -> void:
	var game := _quiet_game()
	game.enemies.current_wave = 20
	for turn in 4:
		var seen := {}
		for i in EventManager.Kind.size():
			var kind := game.events._pick()
			seen[kind] = true
			game.events.begin(kind, Vector2.ZERO)
			game.events.current = EventManager.NONE
		check_equal(seen.size(), EventManager.Kind.size(), "en cada vuelta pasan todos")


func test_armored_flame_reaches_past_its_nose() -> void:
	var weapons := WeaponManager.new()
	var armored := Vehicle.of(Vehicle.Type.ARMORED)
	weapons.start_with(armored.weapon, armored.weapon_reach)
	check_near(weapons.weapons[0].attack_range, GameConfig.FLAMETHROWER_RANGE * GameConfig.ARMORED_WEAPON_REACH, 0.01, "la llama del blindado llega más lejos")
	weapons.free()


func test_anger_does_not_heal() -> void:
	var game := _quiet_game()
	for type in Enemy.ELITES:
		var elite := game.enemies.create_elite(type, Vector2(300, 300))
		game.enemies.add_enemy(elite)
		elite.health *= 0.5
		if elite is ArmoredZombie:
			elite.shield = 0.0
		var before := Vector2(elite.health, elite.speed)
		game.enemies.anger(elite)
		check_near(elite.speed, before.y * GameConfig.EVENT_HUNT_ANGER, 0.01, "%s va más rápido" % Enemy.NAMES[type])
		check_equal(elite.health, before.x, "con la misma vida")
		check(not elite is ArmoredZombie or not elite.has_shield(), "y sin recuperar el escudo")


func test_hunt_pays_or_gets_angry() -> void:
	for caught: bool in [true, false]:
		var game := _quiet_game()
		game.enemies.current_wave = GameConfig.EVENT_HUNT_MIN_WAVE
		var endings: Array[bool] = []
		game.events.hunt_ended.connect(func(success: bool) -> void: endings.append(success))
		game.events.start(EventManager.Kind.HUNT)
		var prey := game.events._prey
		check(prey.is_elite and game.events.has_prey(), "llega un mini jefe y la flecha lo señala")
		var scrap := game.loot.scrap.size()
		var speed := prey.speed
		prey.health = prey.max_health * 0.5
		var health := prey.health
		game.events.step(1.0, false)
		check(endings.is_empty(), "todavía no terminó")
		if caught:
			prey.position = Vector2(700, 500)
			prey.take_damage(1e9)
			game.events.step(FRAME, false)
			check_equal(game.loot.scrap.size(), scrap + GameConfig.EVENT_HUNT_SCRAP, "deja chatarra")
			check_near(game.loot.scrap[-1].distance_to(Vector2(700, 500)), EventManager.SUPPLY_GAP, 0.1, "donde cayó")
		else:
			game.events.step(GameConfig.EVENT_TIME, false)
			check(prey.alive, "sigue vivo")
			check_near(prey.speed, speed * GameConfig.EVENT_HUNT_ANGER, 0.01, "y va más rápido")
			check_equal(prey.health, health, "sin curarse")
			check_equal(game.loot.scrap.size(), scrap, "y no deja nada")
		check_equal(endings, [caught] as Array[bool], "avisa una sola vez")
		check_equal(game.events.current, EventManager.NONE, "termina el evento")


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
	var expected := 10.0 * (1.0 - game.player.armor) * (GameConfig.EVENT_FRENZY_DAMAGE + GameConfig.NIGHT_ZOMBIE_DAMAGE - 1.0)
	check_near(game.player.max_health - game.player.health, expected, 0.01, "la furia y la noche se suman")


func test_lightning_ignores_the_night() -> void:
	var game := _quiet_game()
	game.day.moment = 0.7
	game.step(FRAME, Vector2.ZERO)
	game.events.warn(EventManager.Strike.LIGHTNING, game.player.position, 0.01)
	game.step(FRAME, Vector2.ZERO)
	game.step(FRAME, Vector2.ZERO)
	check(game.player.fragility > 1.0, "es de noche")
	check_near(game.player.max_health - game.player.health, GameConfig.EVENT_STORM_DAMAGE * (1.0 - game.player.armor), 0.01, "el rayo pega lo mismo que de día")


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
	player.add_special(UpgradeOption.Type.VEHICLE_TURRET)
	check_near(player.fire_rate(), GameConfig.PICKUP_FIRE_RATE * GameConfig.AMMO_BELT_RATE * GameConfig.TURRET_FIRE_RATE, 0.001, "y la torreta también")
	player.vehicle = Vehicle.of(Vehicle.Type.MOTORCYCLE)
	player.specials.clear()
	player.add_special(UpgradeOption.Type.VEHICLE_STREAK)
	player.unhurt_time = GameConfig.STREAK_TIME
	check_near(player.fire_rate(), GameConfig.MOTORCYCLE_FIRE_RATE * (1.0 + GameConfig.STREAK_RATE), 0.001, "la racha al máximo")
	player.damage(1.0)
	check_equal(player.fire_rate(), GameConfig.MOTORCYCLE_FIRE_RATE, "un golpe la corta")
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
	_check_boom(game, near)
	player.add_special(UpgradeOption.Type.VEHICLE_CHAINS)
	near.position = player.position + Vector2(70, 0)
	var place := near.position
	var whole := near.health
	for i in ceili(GameConfig.CHAINS_TICK * 60.0) + 1:
		game._gear.step(FRAME)
	check_near(near.health, whole - GameConfig.CHAINS_DAMAGE, 0.1, "las cadenas lastiman al que pasa rozando")
	check_equal(near.position, place, "sin empujarlo")
	player.set_movement(Vector2.ZERO)
	for i in 60:
		game._gear.step(FRAME)
	check_near(near.health, whole - GameConfig.CHAINS_DAMAGE, 0.1, "y quieta no hacen nada")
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


## Una vuelta del estampido: sale con alguien adelante y se espera a que termine.
func _boom(game: Game) -> void:
	game._gear._boom_charge = GameConfig.BOOM_WAIT
	for i in ceili(GameConfig.BOOM_LENGTH / GameConfig.BOOM_SPEED * 60.0) + 3:
		game._gear.step(FRAME)
	game._gear._boom_charge = 0.0


func _check_boom(game: Game, near: Enemy) -> void:
	var player := game.player
	player.add_special(UpgradeOption.Type.VEHICLE_BOOM)
	player.set_movement(Vector2.UP)
	player.step(FRAME)
	near.health = 1e6
	near.position = player.position + Vector2(0, 200)
	_boom(game)
	check_equal(near.health, 1e6, "sin nadie adelante no sale")
	near.position = player.position + Vector2(20, -200)
	_boom(game)
	check_near(near.health, 1e6 - GameConfig.BOOM_DAMAGE, 0.1, "el estampido pega una sola vez")
	check_near(near.position.x, player.position.x + 20.0 + GameConfig.BOOM_PUSH, 0.1, "y lo corre al costado")
	near.position = player.position + Vector2(GameConfig.BOOM_FAR + 40.0, -200)
	_boom(game)
	check_near(near.health, 1e6 - GameConfig.BOOM_DAMAGE, 0.1, "al que está al costado no lo toca")
	player.add_special(UpgradeOption.Type.VEHICLE_TWIN_BOOM)
	var behind := _zombie(game, Vector2(0, 200))
	near.position = player.position + Vector2(0, -200)
	_boom(game)
	check_near(behind.health, 1e6 - GameConfig.BOOM_DAMAGE * GameConfig.TWIN_BOOM_DAMAGE, 0.1, "con el doble escape también sale para atrás")
	player.add_special(UpgradeOption.Type.VEHICLE_AIR_INTAKE)
	for swept: int in [2, 12]:
		while game.enemies.enemies.size() < swept:
			_zombie(game, Vector2.ZERO)
		for mirrored: bool in [false, true]:
			for i in game.enemies.enemies.size():
				game.enemies.enemies[i].position = player.position + Vector2(0, -100 - i * 15)
			game._gear.mirrored = mirrored
			player.fuel = 10.0
			player.health = 50.0
			player.salvaged = 0.0
			_boom(game)
			var gained := 0.0 if mirrored else minf(swept * GameConfig.AIR_INTAKE_FUEL, GameConfig.AIR_INTAKE_MAX)
			check_near(player.fuel, 10.0 + gained, 0.01, "la toma de aire con %d zombis, reflejo: %s" % [swept, mirrored])
			check_near(player.health, 50.0 + gained * GameConfig.AIR_INTAKE_REPAIR, 0.01, "y repara")
			check_near(player.salvaged, gained * GameConfig.AIR_INTAKE_REPAIR, 0.01, "y lo muestra")
	game._gear.mirrored = false
	player.specials.clear()
