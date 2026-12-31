extends Node
## Arma situaciones del juego y les saca una foto. Se usa con: python herramientas/fotos.py [nombres]

const DT := 1.0 / 60.0
const CENTER := Vector2(GameConfig.WORLD_WIDTH, GameConfig.WORLD_HEIGHT) / 2.0
const NOON := 0.2
const SUNSET := 0.49
const NIGHT := 0.75

var _folder := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_folder = args[0]
	FadeIn.instant = true
	var scenes := {
		"menu": _screen.bind(MainMenu), "vehiculos": _vehicles.bind(Vehicle.Type.PICKUP), "vehiculos_auto": _vehicles.bind(Vehicle.Type.CAR), "vehiculos_moto": _vehicles.bind(Vehicle.Type.MOTORCYCLE), "vehiculos_blindado": _vehicles.bind(Vehicle.Type.ARMORED), "sala": _lobby, "gestos": _emotes, "surtidores": _stations, "mision": _mission,
		"flechas": _guides, "marcado": _target, "minijefes": _elites, "variantes": _variants, "tormenta": _event.bind(EventManager.Kind.STORM), "furia": _event.bind(EventManager.Kind.FRENZY), "camiones": _runaway, "zona": _event.bind(EventManager.Kind.HOTSPOT), "estampida": _stampede, "muralla": _shields, "suministros": _event.bind(EventManager.Kind.SUPPLIES), "ventajas": _night_deal,
		"propias": _own_cards, "propias_camioneta": _own.bind(Vehicle.Type.PICKUP), "estampido": _boom, "propias_auto": _own.bind(Vehicle.Type.CAR),
		"propias_moto": _own.bind(Vehicle.Type.MOTORCYCLE), "propias_blindado": _own.bind(Vehicle.Type.ARMORED), "aplastar": _crush,
		"saltador": _leapers, "acechador": _stalker, "chatarrero": _scrapper, "blindado": _armored, "bruja": _witch.bind(8), "bruja_final": _witch.bind(25), "invocadora": _summoner, "invocadora_mayor": _great_summoner, "brujas": _coven, "minijefe_embiste": _elite_strikes.bind(Enemy.Type.ARMORED, Vector2(-330, 60), 38),
		"minijefe_corre": _elite_strikes.bind(Enemy.Type.ARMORED, Vector2(-330, 60), 74), "minijefe_escupe": _elite_strikes.bind(Enemy.Type.BROOD_CARRIER, Vector2(340, -90), 54),
		"minijefe_maldice": _elite_strikes.bind(Enemy.Type.BUFFER, Vector2(420, 40), 50), "minijefe_revienta": _elite_strikes.bind(Enemy.Type.BUFFER, Vector2(420, 40), 84),
		"minijefe_engancha": _elite_strikes.bind(Enemy.Type.BUTCHER, Vector2(-330, -40), 76), "minijefe_arrastra": _elite_strikes.bind(Enemy.Type.BUTCHER, Vector2(-330, -40), 95),
		"minijefe_encierra": _elite_strikes.bind(Enemy.Type.ELECTRICIAN, Vector2(-300, -40), 200), "minijefe_cava": _elite_strikes.bind(Enemy.Type.DIGGER, Vector2(-420, 40), 62),
		"minijefe_sale": _elite_strikes.bind(Enemy.Type.DIGGER, Vector2(-420, 40), 138), "cazadores": _hunters,
		"minijefe_salta": _elite_strikes.bind(Enemy.Type.LEAPER, Vector2(170, 60), 95), "evolucion": _evolution, "evoluciones": _evolved, "instrucciones": _screen.bind(InstructionsScreen), "opciones": _screen.bind(OptionsScreen), "creditos": _screen.bind(CreditsScreen),
		"dia": _battle.bind(NOON), "atardecer": _battle.bind(SUNSET), "noche": _battle.bind(NIGHT),
		"pistola": _weapon.bind(Weapon.Type.PISTOL, 3, 230), "ametralladora": _weapon.bind(Weapon.Type.LIGHT_MACHINE_GUN, 36, 205),
		"escopeta": _weapon.bind(Weapon.Type.SHOTGUN, 5, 140), "francotirador": _weapon.bind(Weapon.Type.SNIPER_RAILGUN, 12, 230),
		"granada": _weapon.bind(Weapon.Type.GRENADE_LAUNCHER, 42, 190), "lanzallamas": _weapon.bind(Weapon.Type.FLAMETHROWER, 60, 125),
		"sierra": _weapon.bind(Weapon.Type.SAW_LAUNCHER, 30, 170), "minas": _weapon.bind(Weapon.Type.SCRAP_MINES, 188, 120),
		"jefes": _bosses, "embestida": _charge, "terremoto": _earthquake, "infectador": _infector, "grietas": _crack_trail, "zarpazos": _claws, "sombras": _shadows, "cerco": _bomb_ring, "espiral": _spiral, "chapas": _new_plates, "furia_jefe": _guard, "transformacion": _unleashing, "desatado": _bouncing, "desatado_corre": _bouncing_run, "dividido": _splitting, "dividido_delatado": _split_told, "desbordado": _arms, "desbordado_aviso": _arms_warning, "imantado": _magnet, "reventon": _infector_death, "mejoras": _upgrades, "especiales": _specials, "pausa": _pause, "sin_combustible": _no_fuel, "derrota": _defeat, "revancha": _rematch, "victoria": _victory, "sereno_llega": _guard_arrives,
		"sereno_linterna": _guard_fight.bind(NightGuard.Phase.ROUND, NightGuard.Attack.BEAM, 2.0), "sereno_barrera": _guard_fight.bind(NightGuard.Phase.ROUND, NightGuard.Attack.RING, 1.7),
		"sereno_generadores": _guard_generators, "sereno_descarga": _guard_fight.bind(NightGuard.Phase.POWER, NightGuard.Attack.BANDS, 1.1), "sereno_rayo": _guard_fight.bind(NightGuard.Phase.POWER, NightGuard.Attack.BANDS, 1.58),
		"sereno_apagon": _guard_fight.bind(NightGuard.Phase.BLACKOUT, NightGuard.Attack.SCREAM, 2.2), "sereno_alambrado": _guard_fight.bind(NightGuard.Phase.LAST, NightGuard.Attack.CROSS, 2.3), "sereno_cae": _guard_falls,
		"cadenas": _chains.bind(NOON), "cadenas_noche": _chains.bind(NIGHT),
		"reliquias": _relic_cards.bind([UpgradeOption.Type.RELIC_DRONE, UpgradeOption.Type.RELIC_ALL_IN, UpgradeOption.Type.RELIC_STORM]), "reliquias_2": _relic_cards.bind([UpgradeOption.Type.RELIC_CHAIN, UpgradeOption.Type.RELIC_ICE, UpgradeOption.Type.RELIC_WIND]), "reliquias_3": _relic_cards.bind([UpgradeOption.Type.RELIC_BALLS, UpgradeOption.Type.RELIC_BLOOD, UpgradeOption.Type.RELIC_REFINERY]), "reliquias_4": _relic_cards.bind([UpgradeOption.Type.RELIC_BOND, UpgradeOption.Type.RELIC_CREW, UpgradeOption.Type.PRIZE_RAGE]), "topes": _last_cards, "reliquias_puestas": _relics_on, "reliquia_tormenta": _relic_fires.bind(UpgradeOption.Type.RELIC_STORM, 20), "reliquia_cadena": _relic_fires.bind(UpgradeOption.Type.RELIC_CHAIN, 13), "reliquia_hielo": _relic_fires.bind(UpgradeOption.Type.RELIC_ICE, 12), "reliquia_aliento": _relic_fires.bind(UpgradeOption.Type.RELIC_WIND, 14), "reliquias_equipo": _team_relics, "reliquias_pausa": _relic_pause, "furia_nivel": _prize,
		"bruja_onda": _witch_wave, "bruja_muere": _witch_falls, "invocadora_tumbas": _tombs.bind(false, 130), "invocadora_tanda": _tombs.bind(false, 187), "mayor_tanda": _tombs.bind(true, 246), "mayor_protege": _tombs.bind(true, 330), "invocadora_muere": _summoner_falls, "aquelarre": _great_coven, "maldita": _elite_strikes.bind(Enemy.Type.BUFFER, Vector2(420, 40), 120),
		"jefe_grietas": _boss_rifts, "jefe_levanta_auto": _boss_car.bind(0.75), "jefe_auto_vuela": _boss_car.bind(1.45), "jefe_auto_rueda": _boss_car.bind(2.0), "jefe_caza": _boss_hunt.bind(2.2), "jefe_acecha": _boss_hunt.bind(3.95), "jefe_zarpazo": _boss_hunt.bind(4.27), "jefe_descubierto": _boss_unmasked,
		"jefe_contagio": _boss_contagion.bind(3.4), "jefe_contagiados": _boss_contagion.bind(4.6, 120.0), "jefe_parasito": _boss_contagion.bind(6.5), "jefe_capullos": _boss_cocoons, "jefe_torretas": _boss_turrets, "jefe_imana": _boss_recall.bind(0.75), "jefe_vuelve": _boss_recall.bind(1.5),
		"sereno_multas": _guard_fight.bind(NightGuard.Phase.ROUND, NightGuard.Attack.TICKETS, 1.2), "sereno_semaforo": _guard_fight.bind(NightGuard.Phase.ROUND, NightGuard.Attack.SIGNAL, 2.05), "sereno_autos": _guard_fight.bind(NightGuard.Phase.POWER, NightGuard.Attack.TRAFFIC, 2.55), "sereno_autos_aviso": _guard_fight.bind(NightGuard.Phase.POWER, NightGuard.Attack.TRAFFIC, 1.0),
		"sereno_fogonazo": _guard_fight.bind(NightGuard.Phase.POWER, NightGuard.Attack.SHADE, 2.6), "sereno_grua": _guard_fight.bind(NightGuard.Phase.POWER, NightGuard.Attack.SHADE, 0.36), "sereno_aparece": _guard_fight.bind(NightGuard.Phase.BLACKOUT, NightGuard.Attack.AMBUSH, 1.1), "sereno_farolazo": _guard_fight.bind(NightGuard.Phase.BLACKOUT, NightGuard.Attack.AMBUSH, 1.47),
		"sereno_reflectores": _guard_fight.bind(NightGuard.Phase.BLACKOUT, NightGuard.Attack.SPOTS, 3.1), "sereno_laberinto": _guard_fight.bind(NightGuard.Phase.LAST, NightGuard.Attack.GATES, 1.9), "sereno_faro": _guard_fight.bind(NightGuard.Phase.LAST, NightGuard.Attack.LIGHTHOUSE, 7.3), "sereno_farol_final": _guard_fight.bind(NightGuard.Phase.LAST, NightGuard.Attack.LIGHTHOUSE, 1.1),
		"sereno_cambia": _guard_changes, "sereno_estalla": _guard_bursts,
		"completo": _all_done, "mapa": _map, "arena": _arena, "equipo": _crew,
		"vehiculos_vivos": _alive,
	}
	if args.size() > 1 and args[1] == "lista":
		print("FOTOS ", " ".join(scenes.keys()))
		get_tree().quit()
		return
	var wanted := args.slice(1) if args.size() > 1 else PackedStringArray(scenes.keys())
	for scene_name in wanted:
		if not scenes.has(scene_name):
			print("No existe la foto «%s». Opciones: %s" % [scene_name, ", ".join(scenes.keys())])
			continue
		seed(11)  # la misma suerte, se saque sola o con las demás
		Arena.fit(1)
		var node: Node = scenes[scene_name].call()
		await _save(scene_name)
		node.free()
	get_tree().quit()


func _save(photo_name: String) -> void:
	for i in 3:
		await get_tree().process_frame
	Lively.step(1.0)  # que no salgan a medio brotar del piso
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_folder.path_join(photo_name + ".png"))


func _screen(type: GDScript) -> Node:
	var backdrop := Backdrop.new()
	add_child(backdrop)
	backdrop.add_child(type.new())
	backdrop.get_child(-1).position = -backdrop.position
	return backdrop


func _vehicles(which: Vehicle.Type) -> Node:
	var backdrop := _screen(VehicleScreen)
	(backdrop.get_child(-1) as VehicleScreen)._select(which)
	return backdrop


func _game(moment: float, wave := 1) -> Game:
	var game: Game = preload("res://scenes/game.tscn").instantiate()
	add_child(game)
	game.set_process(false)
	game.day.moment = moment
	game.enemies.spawn_enabled = false
	game.enemies.current_wave = wave
	game.player.god_mode = true
	game.player.position = CENTER
	return game


func _add(game: Game, type: Enemy.Type, center: Vector2, health := 0.0) -> Enemy:
	var enemy: Enemy = Boss.of_type(type, center) if type in Boss.FIRST_WAVES else game.enemies.create(type, center)
	if enemy is Boss:
		game.enemies.boss = enemy
	enemy.position = center
	if health > 0.0:
		enemy.max_health = health
		enemy.health = health
	game.enemies.add_enemy(enemy)
	return enemy


func _run(game: Game, frames: int, direction := Vector2.ZERO) -> void:
	for i in frames:
		game.step(DT, direction)


## Una pelea completa, con varias armas y zombis de todos los tipos.
func _battle(moment: float) -> Game:
	var game := _game(moment, 7)
	game.enemies.total_kills = 143
	for type: Weapon.Type in [Weapon.Type.SHOTGUN, Weapon.Type.GRENADE_LAUNCHER, Weapon.Type.FLAMETHROWER]:
		game.weapons.add_weapon(type)
	for i in 34:
		var type: Enemy.Type = [Enemy.Type.FAST, Enemy.Type.SLOW, Enemy.Type.FAST, Enemy.Type.EXPLOSIVE, Enemy.Type.SPITTER, Enemy.Type.SLOW][i % 6]
		_add(game, type, CENTER + Vector2.from_angle(i * 2.4) * Vector2(230 + i * 15, 190 + i * 8))
	game.player.xp_to_next_level = 100000
	game.player.current_xp = 62000
	game.player.level = 9
	_run(game, 60, Vector2.RIGHT)
	_run(game, 48, Vector2(1, -1))
	game.player.health = 71.0
	game.player.fuel = 58.0
	return game


## Un arma sola contra blancos que no se mueren; `frames` elige el momento más vistoso.
func _weapon(type: Weapon.Type, frames: int, distance: float) -> Game:
	var game := _game(SUNSET)
	game.weapons.weapons.clear()
	game.weapons.add_weapon(type)
	for i in 3:
		_add(game, Enemy.Type.SLOW, CENTER + Vector2(distance + i * 62, -30 + i * 34), 5000.0)
	_run(game, frames)
	return game


func _lobby() -> Node:
	var session := CoopSession.new(NetLink.new())
	session.set_process(false)
	session.state = CoopSession.State.WAITING
	session.code = "K7M2P"
	session.crew = [0, 1, 2]
	session.vehicles = PackedByteArray([0, 2, 3, 1])
	session.chat = ["¡Hola! ¿Arrancamos?", "Dale, yo voy con la moto así junto toda la experiencia", "Banquen que cambio el vehículo"]
	session.chat_slots = [0, 1, 2]
	session.ready_mask = 0b101
	var backdrop := Backdrop.new()
	backdrop.add_child(session)
	add_child(backdrop)
	backdrop.add_child(LobbyScreen.new(session))
	backdrop.get_child(-1).position = -backdrop.position
	return backdrop


func _emotes() -> Game:
	var game := _crew()
	game.trucks[2].player.position = game.player.position + Vector2(-230, 60)
	game._bubbles[2].position = game.trucks[2].player.position
	for i in 3:
		game.show_emote(i, i * 2)
		game._bubbles[i]._age = 0.6
		game._bubbles[i].set_process(false)
	game._emote_wheel.open()
	return game


## Uno sin armar, uno andando y uno a medio vaciar.
func _stations() -> Game:
	var game := _battle(NOON)
	game.loot.stations[0].position = game.player.position + Vector2(-330, 150)
	game.loot.stations[0].built = 0.4
	for i in 2:
		game.loot.add_item(LootManager.Kind.STATION, game.player.position + Vector2(i * 330, -190 + i * 340))
		game.loot.stations[-1].built = 1.0
	game.loot.stations[2].charge = 0.35
	game.player.fuel = 22.0
	game.loot.queue_redraw()
	return game


func _mission() -> Game:
	var game := _battle(SUNSET)
	game.missions.start(Mission.Kind.ZONE)
	game.missions.current.place = game.player.position + Vector2(60, 40)
	game.missions.current.progress = game.missions.current.goal * 0.4
	return game


## Lejos de todo lo que hay que hacer: las flechas llevan.
func _guides() -> Game:
	var game := _battle(NOON)
	game.missions.start(Mission.Kind.ZONE)
	game.player.position = Vector2(700, 380)
	game.missions.current.place = Vector2(1560, 800)
	game.events.start(EventManager.Kind.SUPPLIES)
	game.events.place = Vector2(240, 860)
	game.loot.scrap = [Vector2(240, 860), Vector2(290, 860)]
	_run(game, 40)
	return game


func _target() -> Game:
	var game := _battle(SUNSET)
	game.missions.start(Mission.Kind.TARGET)
	game.missions._target.position = game.player.position + Vector2(330, 60)
	_run(game, 20)
	return game


## Con cuatro tandas ya adentro.
func _stampede() -> Game:
	var game := _battle(NOON)
	game.events.start(EventManager.Kind.STAMPEDE)
	for i in 21:
		game.player.health = game.player.max_health
		_run(game, 20, Vector2.LEFT.rotated(i * 0.5))
	return game


## Con las dos primeras filas ya adentro.
func _shields() -> Game:
	var game := _game(NOON, 12)
	game.weapons.weapons.clear()
	for i in 10:
		_add(game, [Enemy.Type.FAST, Enemy.Type.SLOW][i % 2], CENTER + Vector2.from_angle(i * 2.4) * (240.0 + i * 20.0), 900.0)
	game.events.start(EventManager.Kind.SHIELDS)
	_run(game, 480)
	game.hud._announced_wave = 12
	game.hud.announce(EventManager.NAMES[EventManager.Kind.SHIELDS], EventManager.DETAILS[EventManager.Kind.SHIELDS])
	game.hud._banner_left = 3.0
	return game


func _event(kind: EventManager.Kind) -> Game:
	var game := _battle(NOON)
	game.enemies.send_stampede(12)
	game.events.start(kind)
	for i in 5:
		_run(game, 20, Vector2.LEFT if i % 2 else Vector2.RIGHT)
	return game


## Un camión cruzando y otro por venir.
func _runaway() -> Game:
	var game := _battle(NOON)
	game.enemies.send_stampede(20)
	_run(game, 60)
	game.events.current = EventManager.Kind.RUNAWAY
	game.events.time_left = 9.0
	game.events._storm_timer = 99.0
	game.events.warn(EventManager.Strike.TRUCK_RIGHT, game.player.position + Vector2(0, -170), 0.2)
	game.events.warn(EventManager.Strike.TRUCK_UP, game.player.position + Vector2(330, 0), 1.6)
	_run(game, 74)
	return game


func _night_deal() -> Game:
	var game := _battle(NIGHT)
	game.events.set_night(EventManager.Boon.XP)
	game.events.damage_time = 12.0
	_run(game, 30)
	return game


## Cada vehículo con sus mejoras propias puestas.
func _own(type: Vehicle.Type) -> Game:
	var game := _game(NOON, 7)
	game.player.vehicle = Vehicle.of(type)
	game.player.god_mode = false
	for own in game.player.vehicle.own:
		game.player.add_special(own)
	for i in 14:
		_add(game, Enemy.Type.FAST, game.player.position + Vector2.from_angle(i * 0.45) * 150.0, 4000.0)
	game.player.nitro_wait = 0.1
	_run(game, 14, Vector2.UP)
	seed(4)
	game.player.damage(6.0)
	_run(game, 5, Vector2.RIGHT)
	return game


## Las cadenas en la moto que se maneja y, de día, en otras cuatro: quieta y en distintos momentos del giro.
func _chains(moment: float) -> Game:
	var game := _game(moment, 7)
	game.player.vehicle = Vehicle.of(Vehicle.Type.MOTORCYCLE)
	game.player.add_special(UpgradeOption.Type.VEHICLE_CHAINS)
	for i in 8:
		_add(game, Enemy.Type.FAST, game.player.position + Vector2.from_angle(i * 0.8) * 120.0, 4000.0)
	_run(game, 24, Vector2.UP)
	for i in 4 if moment == NOON else 0:
		var moto := Player.new()
		moto.vehicle = game.player.vehicle
		moto.add_special(UpgradeOption.Type.VEHICLE_CHAINS)
		moto.position = game.player.position + Vector2([-390, -195, 195, 390][i], 0)
		moto.rotation = 0.0 if i < 3 else PI / 2.0
		if i > 0:
			moto.chain_swing = 1.0
			moto.chain_angles = Vector2(i * 1.1, i * 1.1 + PI)
		game.add_child(moto)
	return game


## El blindado se lleva puestos a unos cuantos y se cura: el número verde.
func _crush() -> Game:
	var game := _game(NOON, 7)
	game.player.vehicle = Vehicle.of(Vehicle.Type.ARMORED)
	game.player.add_special(UpgradeOption.Type.VEHICLE_GRINDER)
	game.player.god_mode = false
	game.player.health = 90.0
	for i in 9:
		_add(game, Enemy.Type.FAST, game.player.position + Vector2(100 + i % 5 * 42, -44 + i % 3 * 40), 30.0)
	_run(game, 24, Vector2.RIGHT)
	return game


## La onda del auto a mitad de camino, con el doble escape.
func _boom() -> Game:
	var game := _own(Vehicle.Type.CAR)
	for i in 30:
		_add(game, Enemy.Type.FAST, game.player.position + Vector2(110 + i % 6 * 55, -110 + i / 6 * 55), 4000.0)
	game._gear._boom_run = -1.0
	game._gear._boom_charge = GameConfig.BOOM_WAIT
	_run(game, 17, Vector2.RIGHT)
	return game


func _own_cards() -> Game:
	var game := _battle(NOON)
	var cards: Array[UpgradeOption] = []
	for type: UpgradeOption.Type in [UpgradeOption.Type.VEHICLE_AIR_INTAKE, UpgradeOption.Type.VEHICLE_CHAINS, UpgradeOption.Type.VEHICLE_GRINDER]:
		cards.append(UpgradeOption.new(type, UpgradeOption.OWN_SPECIALS[type][0], UpgradeOption.OWN_SPECIALS[type][1]))
	game.upgrade_menu.open(cards, 4)
	return game


func _leapers() -> Game:
	var game := _game(NOON, 6)
	for i in 4:
		_add(game, Enemy.Type.LEAPER, CENTER + Vector2(-260 + i * 40, -120 + i * 80), 9000.0)
		_add(game, Enemy.Type.ARMORED, CENTER + Vector2(170 + i * 45, -150 + i * 85), 9000.0)
	_run(game, 46)
	return game


func _elites() -> Game:
	var game := _game(SUNSET, 7)
	for i in Enemy.ELITES.size():
		var elite := game.enemies.create_elite(Enemy.ELITES[i], CENTER + Vector2(-420 + i * 280, 170 if i % 2 else -170))
		game.enemies.add_enemy(elite)
		_add(game, Enemy.ELITES[i], elite.position + Vector2(95, 30), 9000.0)
		_add(game, Enemy.Type.FAST, elite.position + Vector2(-70, 50), 9000.0)
	_run(game, 40)
	return game


## Cada común al lado de su versión distinta, y abajo hechizados y con frío.
func _variants() -> Game:
	var game := _game(NOON, 8)
	game.weapons.weapons.clear()
	for i in Enemy.VARIANTS.size() * 2:
		for is_variant: bool in [false, true]:
			var enemy := _add(game, Enemy.VARIANTS[i % 3], CENTER + Vector2(-420 + i % 3 * 340 + (90 if is_variant else 0), 130 if i > 2 else -110), 900.0)
			if is_variant:
				enemy.mutate()
			enemy.health *= 0.7
			if i > 2:
				enemy.apply_buff(0.2, 0.15, 9.0)
	_run(game, 20)
	return game


func _victory() -> Game:
	var game := _battle(NOON)
	game.enemies.current_wave = GameConfig.FINAL_WAVE
	game.is_won = true
	_run(game, 70)
	return game


## La oleada final con el Sereno y los zombis que lo acompañan.
func _with_guard() -> Game:
	var game := _game(NOON, GameConfig.FINAL_WAVE)
	game.weapons.weapons.clear()
	var boss := NightGuard.create_final(CENTER + Vector2(280, -70), 1.0, 1)
	game.enemies.boss = boss
	game.enemies.add_enemy(boss)
	for i in GameConfig.FINAL_ENEMIES - 1:
		_add(game, game.enemies.random_type(1), CENTER + Vector2.from_angle(i * 2.4) * Vector2(300 + i * 24, 210 + i * 14))
	return game


func _guard_arrives() -> Game:
	var game := _with_guard()
	_run(game, 24)
	return game


## `seconds` de un ataque del Sereno, en la parte de la pelea en la que va.
func _guard_fight(phase: NightGuard.Phase, attack: NightGuard.Attack, seconds: float) -> Game:
	var game := _with_guard()
	var boss: NightGuard = game.enemies.boss
	_run(game, 5)
	boss.phase = phase
	boss.health = boss.max_health * (0.9 - 0.25 * phase)
	boss._guard = 0.0
	boss._zone_time = GameConfig.FINAL_ZONE_TIME * 0.8
	boss.gloom = 0.0
	boss._attacks = NightGuard.ROUTINES[phase].find(attack)
	boss._attack(game.player.position)
	game.hud._announced_stage = boss.stage()
	game.hud._announced_wave = GameConfig.FINAL_WAVE
	_run(game, roundi(seconds * 60.0))
	return game


func _guard_generators() -> Game:
	var game := _with_guard()
	var boss: NightGuard = game.enemies.boss
	_run(game, 5)
	boss._guard = 0.0
	boss.take_damage(1e9)
	_run(game, 125, Vector2.UP)
	return game


## Recién pasó a la última parte.
func _guard_changes() -> Game:
	var game := _with_guard()
	var boss: NightGuard = game.enemies.boss
	_run(game, 5)
	boss.phase = NightGuard.Phase.BLACKOUT
	boss._guard = 0.0
	boss.take_damage(1e9)
	_run(game, 30)
	return game


## El instante en el que termina de caer.
func _guard_bursts() -> Game:
	var game := _guard_falls()
	while game.enemies.boss != null and game.enemies.boss._dying > 0.0:
		_run(game, 1)
	_run(game, 9)
	return game


func _guard_falls() -> Game:
	var game := _with_guard()
	var boss: NightGuard = game.enemies.boss
	_run(game, 5)
	boss.phase = NightGuard.Phase.LAST
	boss._guard = 0.0
	boss.take_damage(1e9)
	game.hud._announced_stage = boss.stage()
	game.hud._announced_wave = GameConfig.FINAL_WAVE
	_run(game, 100)
	return game


## Las tarjetas cuando ya no queda nada por conseguir.
func _all_done() -> Game:
	var game := _battle(NOON)
	while not UpgradeManager.is_finished(game.player, game.weapons):
		game.player.level += 1
		UpgradeManager.apply(UpgradeManager.generate_options(game.player, game.weapons).pick_random(), game.player, game.weapons)
	game.player.health = game.player.max_health
	game.player.fuel = game.player.max_fuel
	game.player.add_xp(game.player.xp_to_next_level)
	_run(game, 20, Vector2.RIGHT)
	return game


func _relic_cards(types: Array) -> Game:
	var game := _battle(NOON)
	var cards: Array[UpgradeOption] = []
	for type: UpgradeOption.Type in types:
		var texts: Array = UpgradeOption.RELICS[type] if type in UpgradeOption.RELICS else UpgradeOption.PRIZES[type]
		cards.append(UpgradeOption.new(type, texts[0], texts[1]))
		if cards[-1].is_relic():
			cards[-1].note = "LA 1 DE %d" % GameConfig.MAX_RELICS
	game.upgrade_menu.open(cards, GameConfig.RELIC_FIRST_LEVEL)
	return game


## Casi sin nada por conseguir: una de arma, una común con su tope y un premio.
func _last_cards() -> Game:
	var game := _battle(NOON)
	for i in GameConfig.MAX_RELICS:
		game.player.add_relic(UpgradeOption.RELICS.keys()[i])
	for type: UpgradeOption.Type in UpgradeOption.VEHICLE_SPECIALS.keys().slice(0, GameConfig.MAX_VEHICLE_SPECIALS):
		game.player.add_special(type)
	game.weapons.room = 0
	for weapon in game.weapons.weapons.slice(1):
		weapon.special = true
		weapon.evolve()
	game.weapons.weapons[0].special = true
	game.weapons.weapons[0].level = GameConfig.EVOLUTION_WEAPON_LEVEL - 1
	game.player.speed_upgrades = GameConfig.MAX_SPEED_UPGRADES
	game.player.health_upgrades = GameConfig.MAX_HEALTH_UPGRADES - 1
	game.upgrade_menu.open(UpgradeManager.generate_options(game.player, game.weapons), 45)
	return game


## Una horda dura alrededor, sin armas: se ve solo lo que hace la reliquia.
func _relic_horde(moment: float) -> Game:
	var game := _game(moment, 12)
	game.weapons.weapons.clear()
	for i in 26:
		_add(game, [Enemy.Type.FAST, Enemy.Type.SLOW, Enemy.Type.FAST][i % 3], CENTER + Vector2.from_angle(i * 2.4) * Vector2(170 + i * 13, 140 + i * 8), 5000.0)
	return game


func _relics_on() -> Game:
	var game := _relic_horde(SUNSET)
	game.player.add_relic(UpgradeOption.Type.RELIC_DRONE)
	game.player.add_relic(UpgradeOption.Type.RELIC_BALLS)
	game.player.add_relic(UpgradeOption.Type.RELIC_WIND)
	game.player.has_wind = false
	game.player.add_special(UpgradeOption.Type.VEHICLE_TESLA)
	_run(game, 57, Vector2.RIGHT)
	return game


func _relic_fires(type: UpgradeOption.Type, frames: int) -> Game:
	var game := _relic_horde(SUNSET)
	game.player.god_mode = false
	game.player.add_relic(type)
	match type:
		UpgradeOption.Type.RELIC_STORM:
			game.trucks[0].relics._bolts_left = GameConfig.RELIC_STORM_BOLTS
		UpgradeOption.Type.RELIC_CHAIN:
			for i in 3:
				game.trucks[0].relics._next_blast = CENTER + Vector2(-190 + i * 170, 130 - i * 110)
				game.trucks[0].relics._chain_wait = 0.0
				_run(game, 1)
		UpgradeOption.Type.RELIC_ICE:
			game.player.damage(20.0)
		UpgradeOption.Type.RELIC_WIND:
			game.player.damage(9999.0)
	_run(game, frames)
	return game


func _team_relics() -> Game:
	Arena.fit(2)
	var game: Game = preload("res://scenes/game.tscn").instantiate()
	game.crew.assign([0, 1])
	game.vehicles = PackedByteArray([1, 2, 0, 0])
	add_child(game)
	game.set_process(false)
	game.enemies.spawn_enabled = false
	game.day.moment = SUNSET
	game.player.position = Arena.size / 2.0 + Vector2(-140, 40)
	game.trucks[1].player.position = Arena.size / 2.0 + Vector2(150, -70)
	for truck in game.trucks:
		truck.weapons.weapons.clear()
		truck.player.health = 60.0
	game.player.add_relic(UpgradeOption.Type.RELIC_BOND)
	game.player.add_relic(UpgradeOption.Type.RELIC_CREW)
	for i in 12:
		_add(game, Enemy.Type.FAST, Arena.size / 2.0 + Vector2(-110 + i * 22, (i % 5) * 34 - 90), 5000.0)
	_run(game, 40)
	return game


func _relic_pause() -> Game:
	var game := _relics_on()
	game.pause_menu.open()
	return game


## Con todo conseguido, subir de nivel da un premio sin abrir nada.
func _prize() -> Game:
	var game := _battle(NOON)
	game.player.health = game.player.max_health
	game.player.fuel = game.player.max_fuel
	game.give_prize(game.trucks[0], UpgradeManager.best_prize(game.player))
	_run(game, 22, Vector2.RIGHT)
	return game


func _stalker() -> Game:
	var game := _game(NOON, GameConfig.STALKER_BOSS_WAVE)
	_add(game, Enemy.Type.BOSS_STALKER, CENTER + Vector2(-330, 40))._leap_cooldown = 0.0
	_add(game, Enemy.Type.LEAPER, CENTER + Vector2(320, -120), 9000.0)
	_run(game, roundi((GameConfig.STALKER_AIM_TIME + GameConfig.STALKER_LEAP_TIME * 0.6) * 60.0))
	return game


func _scrapper() -> Game:
	var game := _game(SUNSET, GameConfig.SCRAPPER_BOSS_WAVE)
	var boss := _add(game, Enemy.Type.BOSS_SCRAPPER, CENTER + Vector2(-330, -60))
	boss._throw_cooldown = 0.0
	boss._throws = 1
	_run(game, roundi(GameConfig.SCRAPPER_AIM_TIME * 60.0) + 40)
	_add(game, Enemy.Type.ARMORED, CENTER + Vector2(300, 60), 9000.0)
	boss._throw_cooldown = 0.0
	_run(game, 85)
	return game


func _evolution() -> Game:
	var game := _battle(NOON)
	var weapon := game.weapons.get_weapon(Weapon.Type.SHOTGUN)
	weapon.level = GameConfig.EVOLUTION_WEAPON_LEVEL - 1
	weapon.special = true
	game.upgrade_menu.open(UpgradeManager.generate_options(game.player, game.weapons), 14)
	return game


## Todas las armas evolucionadas a la vez.
func _evolved() -> Game:
	var game := _battle(SUNSET)
	game.weapons.weapons.clear()
	for type: Weapon.Type in Weapon.Type.values():
		var weapon := Weapon.create(type)
		weapon.special = true
		weapon.evolve()
		game.weapons.weapons.append(weapon)
	_run(game, 90, Vector2(-1, 0))
	return game


func _bosses() -> Game:
	var game := _game(NIGHT, 5)
	_add(game, Enemy.Type.BOSS_INFECTOR, CENTER + Vector2(320, 40))
	_add(game, Enemy.Type.BUFFER, CENTER + Vector2(140, -200))
	_add(game, Enemy.Type.BROOD_CARRIER, CENTER + Vector2(-160, -160))
	var bruiser := _add(game, Enemy.Type.BOSS_BRUISER, CENTER + Vector2(-320, 0))
	bruiser.health = bruiser.max_health * 0.62
	_run(game, 24)
	return game


## Los tres escudos, cada uno más golpeado que el otro y mirando para distintos lados; uno se rompe y otro ya lo perdió.
func _armored() -> Game:
	var game := _game(NOON, 8)
	game.weapons.weapons.clear()
	game.weapons.add_weapon(Weapon.Type.LIGHT_MACHINE_GUN)
	for i in 9:
		game.enemies.current_wave = [8, GameConfig.ARMORED_SHIELD_UPGRADE_WAVE, 30][i % 3]
		var zombie: ArmoredZombie = _add(game, Enemy.Type.ARMORED, CENTER + Vector2.from_angle(i * TAU / 9.0 + 0.2) * Vector2(300, 215))
		zombie.max_shield = 4000.0
		zombie.shield = 4000.0 * [1.0, 0.95, 0.7, 0.45, 0.6, 0.25, 0.9, 0.2, 0.4][i]
	game.enemies.current_wave = 8
	_run(game, 30)
	game.enemies.enemies[1].hit_from(9999.0, -Vector2.from_angle(game.enemies.enemies[1].facing))
	_run(game, 45)
	game.enemies.enemies[4].hit_from(9999.0, -Vector2.from_angle(game.enemies.enemies[4].facing))
	_run(game, 6)
	return game


## Una bruja con su grupo, y unos zombis sin hechizar para comparar.
func _witch(wave: int) -> Game:
	var game := _game(NOON, wave)
	game.weapons.weapons.clear()
	var center := CENTER + Vector2(260, -20)
	_add(game, Enemy.Type.BUFFER, center)
	for i in 7:
		_add(game, [Enemy.Type.FAST, Enemy.Type.SLOW, Enemy.Type.SPITTER, Enemy.Type.FAST, Enemy.Type.ARMORED][i % 5],
				center + Vector2.from_angle(i * TAU / 7.0) * (75 + i % 3 * 25))
	for i in 5:
		_add(game, [Enemy.Type.FAST, Enemy.Type.SLOW][i % 2], CENTER + Vector2(-330 + i * 45, -150 + i * 75))
	# Uno de cada dos llega lastimado: a esos los cura
	for i in range(0, game.enemies.enemies.size(), 2):
		game.enemies.enemies[i].health *= 0.5
	_run(game, 50)
	game.hud._announced_wave = wave
	return game


## La onda a mitad de camino: los de adentro ya corren y se curan, y los de afuera todavía no.
func _witch_wave() -> Game:
	var game := _witch(8)
	var witch: BufferZombie = game.enemies.enemies[0]
	for enemy in game.enemies.enemies:
		enemy.health = enemy.max_health * 0.5
	witch.release_wave()
	_run(game, 17)
	return game


func _witch_falls() -> Game:
	var game := _witch(8)
	game.enemies.enemies[0].take_damage(1e9)
	_run(game, 16)
	return game


## Una invocadora sola, `frames` cuadros después de aparecer.
func _tombs(is_great: bool, frames: int) -> Game:
	var game := _game(NOON, 14 if is_great else 8)
	game.weapons.weapons.clear()
	var summoner := game.enemies.create(Enemy.Type.SUMMONER, CENTER)
	if is_great:
		summoner.mutate()
	summoner.position = CENTER + Vector2(400, -40)
	game.enemies.add_enemy(summoner)
	_run(game, frames)
	game.hud._announced_wave = game.enemies.current_wave
	return game


func _summoner_falls() -> Game:
	var game := _tombs(false, 260)
	game.enemies.enemies[0].take_damage(1e9)
	_run(game, 8)
	return game


## Lo peor que puede pasar: cinco brujas de todos los tipos y doscientos zombis.
func _great_coven() -> Game:
	var game := _game(NOON, 16)
	game.weapons.weapons.clear()
	game.enemies.max_enemies = 225
	var elite := game.enemies.create_elite(Enemy.Type.BUFFER, CENTER)
	var great := game.enemies.create(Enemy.Type.SUMMONER, CENTER)
	great.mutate()
	var places: Array[Vector2] = [Vector2(-430, -200), Vector2(440, -190), Vector2(-420, 190), Vector2(430, 220), Vector2(0, -300)]
	var witches: Array[Enemy] = [elite, great, game.enemies.create(Enemy.Type.SUMMONER, CENTER), game.enemies.create(Enemy.Type.BUFFER, CENTER), game.enemies.create(Enemy.Type.BUFFER, CENTER)]
	for i in 5:
		witches[i].position = CENTER + places[i]
		game.enemies.add_enemy(witches[i])
	for i in 190:
		var zombie := _add(game, [Enemy.Type.FAST, Enemy.Type.SLOW, Enemy.Type.FAST, Enemy.Type.SPITTER, Enemy.Type.EXPLOSIVE, Enemy.Type.ARMORED][i % 6], CENTER + Vector2.from_angle(i * 2.4) * (150.0 + i * 2.6))
		zombie.health *= 0.6 if i % 3 == 0 else 1.0
	_run(game, 128)
	game.hud._announced_wave = 16
	return game


## La invocadora por traer otra tanda, con las crías de la anterior, y una bruja común para comparar.
func _summoner() -> Game:
	var game := _game(NOON, 8)
	game.weapons.weapons.clear()
	_add(game, Enemy.Type.SUMMONER, CENTER + Vector2(330, -60))
	_add(game, Enemy.Type.BUFFER, CENTER + Vector2(-400, -80))
	for i in 5:
		_add(game, [Enemy.Type.FAST, Enemy.Type.SLOW][i % 2], CENTER + Vector2(-330, -80) + Vector2.from_angle(i * TAU / 5.0) * 90.0)
	_run(game, 145)
	_run(game, 85)
	game.hud._announced_wave = 8
	return game


## La mayor por traer otra tanda, con los de las anteriores, y una común para comparar.
func _great_summoner() -> Game:
	var game := _game(NOON, 14)
	game.weapons.weapons.clear()
	var great := game.enemies.create(Enemy.Type.SUMMONER, CENTER)
	great.mutate()
	great.position = CENTER + Vector2(330, -40)
	game.enemies.add_enemy(great)
	_add(game, Enemy.Type.SUMMONER, CENTER + Vector2(-400, -60))
	_run(game, 700)
	game.hud._announced_wave = 14
	return game


## Cuatro brujas que nacieron juntas, cada una ya por su lado, con la horda alrededor.
func _coven() -> Game:
	var game := _game(NOON, 12)
	game.weapons.weapons.clear()
	for i in 4:
		_add(game, Enemy.Type.BUFFER, CENTER + Vector2(420 + i * 12, i * 12))
	for i in 30:
		var zombie := _add(game, [Enemy.Type.FAST, Enemy.Type.SLOW, Enemy.Type.SPITTER][i % 3], CENTER + Vector2.from_angle(i * 2.4) * (150.0 + i * 7.0))
		zombie.errand = zombie.position
	_run(game, 720)
	game.hud._announced_wave = 12
	return game


## Un mini jefe solo, `frames` cuadros después de marcar su ataque.
func _elite_strikes(type: Enemy.Type, offset: Vector2, frames: int) -> Game:
	var game := _game(NOON, 7)
	game.weapons.weapons.clear()
	var elite := game.enemies.create_elite(type, CENTER + offset)
	if elite.attack != null:
		elite.attack._timer = 0.0
	game.enemies.add_enemy(elite)
	for i in 5:
		_add(game, Enemy.Type.SLOW, CENTER + offset * 0.7 + Vector2.from_angle(i * TAU / 5.0) * 120.0)
	_run(game, frames)
	game.hud._announced_wave = 7
	return game


func _hunters() -> Game:
	var game := _game(NOON, 8)
	game.weapons.weapons.clear()
	for i in 3:
		var hunter := _add(game, Enemy.Type.HUNTER, CENTER + Vector2(-330, -170 + i * 170), 9000.0)
		hunter.attack._timer = i * 0.4
	_run(game, 66)
	return game


func _charge() -> Game:
	var game := _game(SUNSET, 5)
	_add(game, Enemy.Type.BOSS_BRUISER, CENTER + Vector2(-520, 60))._charge_cooldown = 0.0
	_run(game, 30)
	return game


func _earthquake() -> Game:
	var game := _game(NOON, 5)
	var boss := _add(game, Enemy.Type.BOSS_BRUISER, CENTER + Vector2(-160, 20))
	boss._charge_cooldown = 9.0
	boss._earthquake_cooldown = 0.0
	_run(game, 36)
	return game


func _infector() -> Game:
	var game := _game(NOON, 10)
	_add(game, Enemy.Type.BOSS_INFECTOR, CENTER + Vector2(270, 0))._bomb_cooldown = 0.0
	for i in 5:
		_add(game, Enemy.Type.SPITTER, CENTER + Vector2(-190, -160 + i * 80))
	_run(game, 170)
	return game


## Un jefe que ya volvió `rank` veces.
func _veteran(moment: float, first_wave: int, rank: int, center: Vector2) -> Game:
	var game := _game(moment, first_wave + rank * GameConfig.BOSS_REPEAT_WAVES)
	game.enemies.boss = Boss.create(game.enemies.current_wave, center)
	game.enemies.add_enemy(game.enemies.boss)
	return game


## Una pelea de a dos contra un jefe en su primera visita, sin que nadie se lastime.
func _boss_duel(moment: float, first_wave: int, center: Vector2, mate: Vector2) -> Game:
	var game := _veteran(moment, first_wave, 0, center)
	game.enemies.boss.toughen(60.0, 1.0)
	game.player.xp_to_next_level = 100000000
	var partner := Player.new()
	partner.vehicle = Vehicle.of(Vehicle.Type.MOTORCYCLE)
	partner.paint = Truck.PAINTS[1]
	partner.position = CENTER + mate
	partner.rotation = 1.1
	partner.god_mode = true
	game.player.get_parent().add_child(partner)
	game._players.append(partner)
	return game


func _boss_rifts() -> Game:
	var game := _boss_duel(NOON, GameConfig.BRUISER_BOSS_WAVE, CENTER + Vector2(-210, -40), Vector2(80, 210))
	var boss: BruiserBoss = game.enemies.boss
	boss._charge_cooldown = 9.0
	boss._earthquake_cooldown = 0.0
	_run(game, roundi((BruiserBoss.SLAM_TIME + 0.42) * 60.0))
	return game


func _boss_car(seconds: float) -> Game:
	var game := _boss_duel(SUNSET, GameConfig.BRUISER_BOSS_WAVE, CENTER + Vector2(-330, -60), Vector2(60, 180))
	var boss: BruiserBoss = game.enemies.boss
	boss._charge_cooldown = 9.0
	boss._earthquake_cooldown = 9.0
	boss._throw_cooldown = 0.0
	for i in 5:
		_add(game, Enemy.Type.SLOW, CENTER + Vector2(170 + i * 45, 20 - i * 30))
	_run(game, roundi(seconds * 60.0))
	return game


func _boss_hunt(seconds: float) -> Game:
	var game := _boss_duel(NOON, GameConfig.STALKER_BOSS_WAVE, CENTER + Vector2(-300, 40), Vector2(230, 190))
	game.enemies.boss._hunt_cooldown = 0.0
	_run(game, 2)
	_run(game, roundi(seconds * 60.0))
	return game


func _boss_unmasked() -> Game:
	var game := _boss_hunt(1.4)
	game._players[1].position = game.enemies.boss.position + Vector2(70, 20)
	_run(game, 9)
	return game


func _boss_contagion(seconds: float, gap := 330.0) -> Game:
	var game := _boss_duel(SUNSET, GameConfig.INFECTOR_BOSS_WAVE, CENTER + Vector2(-330, -120), Vector2(gap, 60))
	var boss: InfectorBoss = game.enemies.boss
	boss._contagion_cooldown = 0.0
	boss._bomb_cooldown = 20.0
	boss._cocoon_cooldown = 20.0
	_run(game, roundi(seconds * 60.0))
	return game


func _boss_cocoons() -> Game:
	var game := _boss_duel(NOON, GameConfig.INFECTOR_BOSS_WAVE, CENTER + Vector2(-60, -190), Vector2(300, 100))
	var boss: InfectorBoss = game.enemies.boss
	boss._contagion_cooldown = 20.0
	boss._bomb_cooldown = 20.0
	boss._cocoon_cooldown = 0.0
	game.weapons.weapons.clear()
	_run(game, 60 * 6)
	boss._cocoon_cooldown = 0.0
	_run(game, 34)
	return game


func _boss_turrets() -> Game:
	var game := _boss_duel(NOON, GameConfig.SCRAPPER_BOSS_WAVE, CENTER + Vector2(-330, -100), Vector2(240, 160))
	var boss: ScrapperBoss = game.enemies.boss
	boss._build_cooldown = 0.0
	game.weapons.weapons.clear()
	_run(game, 150)
	boss._build_cooldown = 0.0
	boss.state = ScrapperBoss.State.WALKING
	_run(game, 32)
	while not boss.shots.any(func(shot: ScrapperBoss.ScrapShot) -> bool: return shot.is_fired and shot.time < -0.1 and shot.time > -0.3):
		_run(game, 1)
	return game


func _boss_recall(seconds: float) -> Game:
	var game := _boss_duel(SUNSET, GameConfig.SCRAPPER_BOSS_WAVE, CENTER + Vector2(-120, -60), Vector2(300, 150))
	var boss: ScrapperBoss = game.enemies.boss
	boss._build_cooldown = 30.0
	boss._recall_cooldown = 30.0
	for i in 2:
		boss.add_volley(boss.position + Vector2(i * 90, i * 50), i * 0.3, ScrapperBoss.Pattern.RING)
	for shot in boss.shots:
		shot.life *= 0.45
	_run(game, 90)
	boss._recall_cooldown = 0.0
	boss.state = ScrapperBoss.State.WALKING
	_run(game, roundi(seconds * 60.0))
	return game


func _crack_trail() -> Game:
	var game := _veteran(SUNSET, GameConfig.BRUISER_BOSS_WAVE, 2, CENTER + Vector2(-480, 60))
	game.enemies.boss._charge_cooldown = 0.0
	_run(game, roundi(GameConfig.BRUISER_AIM_TIME * 60.0))
	_run(game, 62, Vector2(0, -1))
	return game


func _claws() -> Game:
	var game := _veteran(NOON, GameConfig.STALKER_BOSS_WAVE, 1, CENTER + Vector2(-330, 40))
	var boss: StalkerBoss = game.enemies.boss
	boss._leap_cooldown = 0.0
	while boss.blasts.is_empty():
		_run(game, 1)
	_run(game, 30, Vector2.RIGHT)
	return game


func _shadows() -> Game:
	var game := _veteran(NIGHT, GameConfig.STALKER_BOSS_WAVE, 2, CENTER + Vector2(-330, 40))
	game.enemies.boss._leap_cooldown = 0.0
	_run(game, roundi((GameConfig.STALKER_AIM_TIME + GameConfig.STALKER_LEAP_TIME) * 60.0) + 6)
	return game


func _bomb_ring() -> Game:
	var game := _veteran(NOON, GameConfig.INFECTOR_BOSS_WAVE, 1, CENTER + Vector2(330, 0))
	game.enemies.boss._throws = GameConfig.INFECTOR_RING_EVERY - 1
	game.enemies.boss._bomb_cooldown = 0.0
	_run(game, roundi(GameConfig.INFECTOR_BOMB_FUSE * 45.0))
	return game


func _spiral() -> Game:
	var game := _veteran(SUNSET, GameConfig.SCRAPPER_BOSS_WAVE, 1, CENTER + Vector2(-250, -40))
	game.enemies.boss._throws = GameConfig.SCRAPPER_SPIRAL_EVERY - 1
	game.enemies.boss._throw_cooldown = 0.0
	_run(game, roundi(GameConfig.SCRAPPER_AIM_TIME * 60.0) + 62)
	return game


func _new_plates() -> Game:
	var game := _veteran(NOON, GameConfig.SCRAPPER_BOSS_WAVE, 2, CENTER + Vector2(-230, -20))
	var boss: ScrapperBoss = game.enemies.boss
	boss.take_damage(1e9)
	boss._guard = 0.0
	boss.take_damage(boss.max_health * 0.2)
	boss._throws = GameConfig.SCRAPPER_SPIRAL_EVERY - 1
	boss._throw_cooldown = 0.0
	_run(game, roundi(GameConfig.SCRAPPER_AIM_TIME * 45.0))
	return game


## Recién enfurecido: el resplandor de cuando no recibe daño.
func _guard() -> Game:
	var game := _veteran(NOON, GameConfig.BRUISER_BOSS_WAVE, 1, CENTER + Vector2(-230, 0))
	game.enemies.boss.take_damage(1e9)
	_run(game, 14)
	return game


## Un jefe recién transformado, listo para su último ataque.
func _unleashed(moment: float, first_wave: int, center: Vector2) -> Game:
	var game := _veteran(moment, first_wave, 0, center)
	for i in 2:
		game.enemies.boss.take_damage(1e9)
	return game


func _unleashing() -> Game:
	var game := _unleashed(NOON, GameConfig.BRUISER_BOSS_WAVE, CENTER + Vector2(-230, 0))
	_run(game, 20)
	return game


## `seconds` del último ataque, contados desde que termina de transformarse.
func _last_attack(moment: float, first_wave: int, center: Vector2, seconds: float, direction := Vector2.ZERO) -> Game:
	var game := _unleashed(moment, first_wave, center)
	game.player.xp_to_next_level = 100000  # que no se abra la elección de una mejora
	_run(game, roundi(GameConfig.BOSS_LAST_GUARD * 60.0))
	while game.enemies.boss.special_time < 0.0:
		_run(game, 1)
	_run(game, roundi(seconds * 60.0), direction)
	return game


func _bouncing() -> Game:
	return _last_attack(NOON, GameConfig.BRUISER_BOSS_WAVE, CENTER + Vector2(-330, 60), GameConfig.BRUISER_ROUTE_AIM * 0.7)


func _bouncing_run() -> Game:
	return _last_attack(SUNSET, GameConfig.BRUISER_BOSS_WAVE, CENTER + Vector2(-330, 60), GameConfig.BRUISER_ROUTE_AIM + 0.75, Vector2.LEFT)


func _splitting() -> Game:
	return _last_attack(NOON, GameConfig.STALKER_BOSS_WAVE, CENTER + Vector2(-330, 40), GameConfig.STALKER_SPLIT_HIDE * 0.8)


func _split_told() -> Game:
	return _last_attack(NIGHT, GameConfig.STALKER_BOSS_WAVE, CENTER + Vector2(-330, 40), GameConfig.STALKER_SPLIT_HIDE + GameConfig.STALKER_SPLIT_AIM * 0.6)


func _arms_warning() -> Game:
	return _last_attack(NOON, GameConfig.INFECTOR_BOSS_WAVE, CENTER + Vector2(230, 0), GameConfig.INFECTOR_ARMS_AIM * 0.7)


func _arms() -> Game:
	return _last_attack(SUNSET, GameConfig.INFECTOR_BOSS_WAVE, CENTER + Vector2(230, 0), GameConfig.INFECTOR_ARMS_AIM + 1.6)


func _magnet() -> Game:
	return _last_attack(NOON, GameConfig.SCRAPPER_BOSS_WAVE, CENTER + Vector2(-300, 0), GameConfig.SCRAPPER_MAGNET_AIM + 1.5, Vector2(0, -1))


func _infector_death() -> Game:
	var game := _game(NOON, 10)
	var boss := _add(game, Enemy.Type.BOSS_INFECTOR, CENTER + Vector2(230, 0))
	_run(game, 40)
	while boss.alive:
		boss._guard = 0.0
		boss.take_damage(99999.0)
	_run(game, 69)
	return game


func _upgrades() -> Game:
	var game := _battle(NOON)
	var machine_gun := Weapon.Type.LIGHT_MACHINE_GUN
	var tesla := UpgradeOption.Type.VEHICLE_TESLA
	game.upgrade_menu.open([UpgradeOption.new(tesla, UpgradeOption.VEHICLE_SPECIALS[tesla][0], UpgradeOption.VEHICLE_SPECIALS[tesla][1]),
			UpgradeOption.new(UpgradeOption.Type.VEHICLE_HEALTH, "Vida +", "+%d Salud Máxima" % GameConfig.UPGRADE_HEALTH_AMOUNT),
			UpgradeOption.new(UpgradeOption.Type.WEAPON_MULTI_TARGET, "Ametralladora Ligera: Multi-Objetivo", "+1 Objetivo Simultáneo", machine_gun)], 10)
	return game


## Una pelea con todo el equipo especial puesto.
func _specials() -> Game:
	var game := _battle(SUNSET)
	for type in UpgradeOption.VEHICLE_SPECIALS:
		game.player.add_special(type)
	for weapon in game.weapons.weapons:
		weapon.special = true
	_run(game, 40, Vector2(-1, 0))
	game._gear._tesla_timer = GameConfig.TESLA_COOLDOWN
	_run(game, 3, Vector2(-1, 0))
	return game


func _pause() -> Game:
	var game := _battle(NOON)
	game.pause_menu.open()
	return game


func _no_fuel() -> Game:
	var game := _battle(NIGHT)
	game.player.fuel = 0.0
	game.player.health = 18.0
	return game


func _defeat() -> Game:
	var game := _battle(NIGHT)
	game.player.health = 0.0
	game.player.alive = false
	_run(game, 70)
	return game


## Perdieron los tres y falta que uno dé listo.
func _rematch() -> Game:
	var session := CoopSession.new(NetLink.new())
	session.set_process(false)
	session.state = CoopSession.State.PLAYING
	session.crew = [0, 1, 2]
	session.vehicles = PackedByteArray([0, 2, 3, 0])
	var game: Game = preload("res://scenes/game.tscn").instantiate()
	game.session = session
	game.crew = [0, 1, 2]
	game.add_child(session)
	add_child(game)
	game.set_process(false)
	for truck in game.trucks:
		truck.player.damage(9999.0)
	session.ready_mask = 0b101
	_run(game, 70)
	return game


## El mapa entero, achicado para que entre en la ventana.
## La arena más grande, entera.
func _arena() -> Game:
	Arena.fit(4)
	var game: Game = preload("res://scenes/game.tscn").instantiate()
	game.crew.assign(range(4))
	add_child(game)
	game.set_process(false)
	game.world.position = Vector2.ZERO
	game.world.scale = Vector2.ONE * minf(Game.VIEW_SIZE.x / Arena.size.x, Game.VIEW_SIZE.y / Arena.size.y)
	game.day.hide()
	game.hud.hide()
	return game


## Tres en pie y una caída que están levantando.
func _crew() -> Game:
	Arena.fit(4)
	var game: Game = preload("res://scenes/game.tscn").instantiate()
	game.crew.assign(range(4))
	game.vehicles = PackedByteArray([0, 1, 2, 3])
	add_child(game)
	game.set_process(false)
	game.day.moment = NIGHT
	game.player.position = Arena.size / 2.0
	game.trucks[1].player.position = game.player.position + Vector2(190, -60)
	game.trucks[2].player.position = game.player.position + Vector2(-330, 120)
	game.trucks[1].player.damage(9999.0)
	game.trucks[2].player.damage(40.0)
	for i in 80:
		game.trucks[2].direction = Vector2.UP
		game.step(DT, Vector2.UP if i < 8 else Vector2.ZERO)
	return game


## Los cuatro en plena curva: inclinados, con las ruedas dobladas, humo y huellas. El auto, muy lastimado.
func _alive() -> Game:
	Arena.fit(4)
	var game: Game = preload("res://scenes/game.tscn").instantiate()
	game.crew.assign(range(4))
	game.vehicles = PackedByteArray([0, 1, 2, 3])
	add_child(game)
	game.set_process(false)
	game.day.moment = NOON
	game.enemies.spawn_enabled = false
	for i in 4:
		game.trucks[i].player.position = Arena.size / 2.0 + Vector2([0, -240, 200, 400][i], 60)
	game.trucks[1].player.health = 16.0
	for i in 64:
		for truck in game.trucks:
			truck.direction = Vector2.UP if i < 50 else Vector2.RIGHT
		game.step(DT, Vector2.UP if i < 50 else Vector2.RIGHT)
	return game


func _map() -> Game:
	var game := _game(NOON)
	game.world.position = Vector2.ZERO
	game.world.scale = Vector2(0.714, 0.714)
	game.day.hide()
	game.hud.hide()
	return game
