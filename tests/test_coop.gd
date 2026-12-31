extends TestCase
## Partidas en equipo completas, con una red de mentira en el medio.

var _wire: FakeLink.Wire
var _sessions: Array[CoopSession] = []
var _games: Array[Game] = []


## Arma un equipo de `count` y arranca la partida en todas las computadoras, salvo que se pida quedarse en la sala.
func _connect_crew(count: int, lag := 0.06, loss := 0.05, starts := true) -> void:
	seed(7)
	Settings.vehicle = 0
	_wire = FakeLink.Wire.new()
	_wire.random.seed = 7
	_wire.lag = lag
	_wire.loss = loss
	for i in count:
		var session := CoopSession.new(FakeLink.new(_wire))
		session.set_process(false)
		add_child(session)
		_sessions.append(session)
		_games.append(null)
		session.started.connect(_start_game.bind(i))
		session.link.deliver(NetLink.Kind.STATUS, 0, ("unido:%d" % i if i > 0 else "anfitrion:ABCDE").to_utf8_buffer())
		if i > 0:
			_sessions[0].link.deliver(NetLink.Kind.JOINED, i, PackedByteArray())
	_run(0.5)
	if starts:
		_ready_up()


## Dan listo todos y se espera a que el anfitrión arranque.
func _ready_up() -> void:
	var before := _sessions[0].round_number
	for session in _sessions:
		session.toggle_ready()
	for i in 60:
		if _sessions[0].round_number != before:
			return
		_run(0.1)
	check(false, "con todos listos arranca")


func _start_game(index: int) -> void:
	if _games[index] != null:
		_games[index].queue_free()
	Arena.fit(_sessions[index].crew.size())
	var game: Game = preload("res://scenes/game.tscn").instantiate()
	game.session = _sessions[index]
	game.crew = _sessions[index].crew.duplicate()
	game.my_slot = _sessions[index].slot
	game.vehicles = _sessions[index].vehicles.duplicate()
	add_child(game)
	game.set_process(false)
	game.enemies._random.seed = 7
	_games[index] = game


## Todas las computadoras avanzan a la vez. `drive` dice hacia dónde maneja cada una.
func _run(seconds: float, drive := func(_slot: int, _time: float) -> Vector2: return Vector2.ZERO) -> void:
	for frame in roundi(seconds / FRAME):
		_wire.now += FRAME
		for i in _sessions.size():
			_sessions[i]._process(FRAME)
			if _games[i] != null and is_instance_valid(_games[i]):
				_games[i]._sync.process(FRAME)
				_games[i].step(FRAME, drive.call(i, frame * FRAME))


func _circles(slot: int, time: float) -> Vector2:
	return Vector2.from_angle(floorf(time / 0.7 + slot) * PI / 2.0).round()


func _immortal() -> void:
	for truck in _games[0].trucks:
		truck.player.god_mode = true


func _pick_everything() -> void:
	for game in _games:
		while game.upgrade_menu.visible:
			game.handle_key(KEY_1)


func test_packet_round_trip() -> void:
	var packet := Packet.new()
	packet.add_byte(200)
	packet.add_short(54321)
	packet.add_int(3_000_000)
	packet.add_ratio(0.001)
	packet.add_angle(-1.0)
	packet.add_point(Vector2(1234.5, 777.7))
	var copy := Packet.from(packet.bytes)
	check_equal(copy.read_byte(), 200, "un byte")
	check_equal(copy.read_short(), 54321, "dos bytes")
	check_equal(copy.read_int(), 3_000_000, "cuatro bytes")
	check(copy.read_ratio() > 0.0, "lo que no es cero no se redondea a cero")
	check_near(copy.read_angle(), TAU - 1.0, 0.001, "ángulo")
	check_near(copy.read_point().distance_to(Vector2(1234.5, 777.7)), 0.0, 0.7, "lugar del mapa")
	check(copy.is_finished() and not copy.broken, "se leyó justo todo")
	copy.read_short()
	check(copy.broken, "leer de más se nota")
	packet = Packet.new()
	for count in [1, 7, 27, 3, 31, 5]:
		packet.add_bits((1 << count) - 2, count)
	packet.align()
	packet.add_byte(77)
	packet.add_bits(5, 3)
	packet.align()
	copy = Packet.from(packet.bytes)
	for count in [1, 7, 27, 3, 31, 5]:
		check_equal(copy.read_bits(count), (1 << count) - 2, "un número de %d bits" % count)
	copy.align()
	check_equal(copy.read_byte(), 77, "lo que sigue a los bits")
	check_equal(copy.read_bits(3), 5, "y otra vez de a bits")
	copy.align()
	check(copy.is_finished() and not copy.broken, "también se leyó justo todo")
	check(Packet.from(packet.bytes).read_part(500).bytes.size() == packet.bytes.size(), "una parte no se pasa del final")
	check(Packet.is_newer(3, 65530), "el reloj da la vuelta")


func test_everyone_sees_the_same_game() -> void:
	_connect_crew(4)
	_run(1.0)
	_immortal()
	for i in 30:
		_run(0.5, _circles)
		_pick_everything()
	_wire.loss = 0.0
	_run(1.0)
	_pick_everything()
	_run(1.0)
	var host := _games[0]
	if _games[1].enemies.current_wave != host.enemies.current_wave:
		_run(0.5)  # justo cambiaba la oleada: la noticia está en viaje
	check(host.enemies.total_kills > 5, "el equipo mata zombis: %d" % host.enemies.total_kills)
	for guest in _games.slice(1):
		check_equal(guest.trucks.size(), 4, "camionetas")
		check_equal(guest.player.level, host.player.level, "nivel")
		check_equal(guest.enemies.current_wave, host.enemies.current_wave, "oleada")
		check(absi(guest.loot.orbs.size() - host.loot.orbs.size()) <= 2, "orbes: %d y %d" % [guest.loot.orbs.size(), host.loot.orbs.size()])
		check_equal(_station_places(guest), _rounded(_station_places(host)), "surtidores")
		for i in host.loot.stations.size():
			check_near(guest.loot.stations[i].built, host.loot.stations[i].built, 0.1, "cuánto falta para que ande el surtidor %d" % i)
		check_equal(guest.missions.current == null, host.missions.current == null, "misión en curso")
		if host.missions.current != null:
			check_equal(guest.missions.current.text(), host.missions.current.text(), "la misma misión")
			check_near(guest.missions.current.progress, host.missions.current.progress, 1.5, "cuánto llevan")
		check(absi(guest.enemies.enemies.size() - host.enemies.enemies.size()) <= 3, "cantidad de zombis: %d y %d" % [guest.enemies.enemies.size(), host.enemies.enemies.size()])
		var errors := PackedFloat32Array()
		for zombie in guest.enemies.enemies:
			for original in host.enemies.enemies:
				if original.net_id == zombie.net_id:
					errors.append(original.position.distance_to(zombie.position))
		errors.sort()
		check(errors.size() > 0 and errors[errors.size() / 2] < 15.0, "distancia típica entre un zombi y su reflejo: %s" % errors)
		for truck in guest.trucks:
			var original := host.truck_at(truck.slot)
			check_near(truck.player.position.distance_to(original.player.position), 0.0, 6.0, "lugar de la %s" % Truck.NAMES[truck.slot])
			check_equal(truck.weapons.weapons.size(), original.weapons.weapons.size(), "armas de la %s" % Truck.NAMES[truck.slot])
			check_equal(truck.player.specials, original.player.specials, "especiales de la %s" % Truck.NAMES[truck.slot])
			check_near(truck.player.max_health, original.player.max_health, 0.01, "vida de la %s" % Truck.NAMES[truck.slot])
			check_equal([truck.player.max_fuel, truck.player.armor], [original.player.max_fuel, original.player.armor], "tanque y blindaje de la %s" % Truck.NAMES[truck.slot])
			# Viaja cada tanto: puede venir con hasta un segundo de atraso
			check_near(truck.player.fuel, original.player.fuel, GameConfig.FUEL_CONSUMPTION_RATE, "combustible de la %s" % Truck.NAMES[truck.slot])


func _station_places(game: Game) -> Array[Vector2]:
	var places: Array[Vector2] = []
	for station in game.loot.stations:
		places.append(station.position)
	return places


func _back_to_lobby() -> void:
	_run(0.5)
	for session in _sessions:
		session.state = CoopSession.State.WAITING


## Cada uno sale con el vehículo que eligió en la sala, aunque lo cambie después de entrar.
func test_vehicles_travel() -> void:
	_connect_crew(3)
	_back_to_lobby()
	_sessions[1].pick_vehicle(Vehicle.Type.MOTORCYCLE)
	_sessions[0].pick_vehicle(Vehicle.Type.ARMORED)
	_run(0.5)
	_sessions[2].pick_vehicle(Vehicle.Type.CAR)
	_run(0.5)
	for session in _sessions:
		check_equal(session.vehicles, PackedByteArray([3, 2, 1, 0]), "la sala los muestra a todos")
	_ready_up()
	_run(1.0)
	for game in _games:
		check_equal(game.truck_at(1).player.vehicle.type, Vehicle.Type.MOTORCYCLE, "la moto")
	_games[0].truck_at(1).player.fuel = GameConfig.MOTORCYCLE_FUEL / 2.0
	_run(0.6)
	for game in _games:
		check_near(game.truck_at(1).player.fuel, GameConfig.MOTORCYCLE_FUEL / 2.0, 1.0, "el tanque chico también se ve por la mitad")
		check_equal(game.truck_at(0).player.max_health, GameConfig.ARMORED_HEALTH, "el blindado")
		check_equal(game.truck_at(2).weapons.weapons[0].type, Vehicle.of(Vehicle.Type.CAR).weapon, "el arma del auto")


## Las armas las mueve cada computadora por su cuenta: con todas evolucionadas no se puede romper nada.
func test_every_evolved_weapon_in_a_crew() -> void:
	_connect_crew(2)
	_run(1.0)
	_immortal()
	for game in _games:
		for truck in game.trucks:
			truck.weapons.weapons.clear()
			for type: Weapon.Type in Weapon.Type.values():
				var weapon := Weapon.create(type)
				weapon.special = true
				weapon.evolve()
				truck.weapons.weapons.append(weapon)
	for i in 20:
		_run(0.5, _circles)
		_pick_everything()
	check(_games[0].enemies.total_kills > 10, "matan: %d" % _games[0].enemies.total_kills)
	check(absi(_games[0].enemies.enemies.size() - _games[1].enemies.enemies.size()) <= 6, "los dos ven a los mismos zombis")


func test_nobody_starts_without_being_ready() -> void:
	for count: int in [2, 4]:
		_sessions.clear()
		_games.clear()
		_connect_crew(count, 0.06, 0.05, false)
		_run(20.0)
		check(_games.count(null) == count, "de a %d no arranca sola" % count)
		for i in range(1, count):
			_sessions[i].toggle_ready()
		_run(CoopSession.START_COUNT + 1.0)
		check(_games.count(null) == count, "falta el anfitrión")
		for session in _sessions:
			check_equal(session.waiting_for(), "VOS" if session.is_host() else Truck.NAMES[0], "todos ven quién falta")
		_sessions[0].toggle_ready()
		_run(1.0)
		check(_games.count(null) == count and _sessions[1].countdown > 0.0, "primero corre la cuenta")
		_run(CoopSession.START_COUNT)
		check(_games.count(null) == 0, "con todos listos arranca de a %d" % count)


## La cuenta se corta si alguien se arrepiente, si entra otro o si el que se va deja solo al anfitrión.
func test_countdown_is_cancelled() -> void:
	_connect_crew(3, 0.06, 0.05, false)
	_sessions[0].link.deliver(NetLink.Kind.LEFT, 2, PackedByteArray())
	_sessions[0].toggle_ready()
	_sessions[1].toggle_ready()
	_run(1.0)
	check(_sessions[0].countdown > 0.0, "corre")
	_sessions[1].toggle_ready()
	_run(CoopSession.START_COUNT + 1.0)
	check(_games[0] == null and _sessions[1].countdown < 0.0, "uno se arrepintió")
	_sessions[1].toggle_ready()
	_run(1.0)
	_sessions[0].link.deliver(NetLink.Kind.JOINED, 2, PackedByteArray())
	_run(CoopSession.START_COUNT + 1.0)
	check(_games[0] == null, "entró otro, que todavía no dio listo")
	check(not _sessions[2].is_ready(2) and _sessions[2].is_ready(1), "el que entra ve quiénes están listos")
	_sessions[2].toggle_ready()
	_run(1.0)
	_sessions[0].link.deliver(NetLink.Kind.LEFT, 2, PackedByteArray())
	_run(0.1)
	check(_sessions[0].countdown > CoopSession.START_COUNT - 0.5, "si se va uno, la cuenta empieza de nuevo")
	_sessions[0].link.deliver(NetLink.Kind.LEFT, 1, PackedByteArray())
	_run(CoopSession.START_COUNT + 1.0)
	check(_games[0] == null and _sessions[0].countdown < 0.0, "solo no arranca")


func test_lobby_chat() -> void:
	_connect_crew(3)
	_back_to_lobby()
	_sessions[1].say("  ¿Arrancamos,\nché?  ")
	_run(0.5)
	_sessions[0].say("¡Dale!")
	_run(0.5)
	for session in _sessions:
		check_equal(session.chat, ["¿Arrancamos,ché?", "¡Dale!"] as Array[String], "todos leen lo mismo")
		check_equal(session.chat_slots, [1, 0] as Array[int], "y quién lo dijo")
	_sessions[2].say("a".repeat(500))
	_sessions[2].say("esto llega demasiado pegado")
	_run(0.5)
	check_equal(_sessions[1].chat.size(), 3, "uno solo por vez")
	check(_sessions[1].chat.size() > 0 and _sessions[1].chat[-1].length() <= CoopSession.CHAT_LENGTH, "y no más largo de lo que entra")


func test_emotes_travel() -> void:
	_connect_crew(3)
	_run(1.5)
	var seen := []
	for i in 3:
		_sessions[i].emoted.connect(func(who: int, emote: int) -> void: seen.append([i, who, emote]))
	_games[1].handle_key(KEY_G)
	_games[1].handle_key(KEY_2)
	_run(0.5)
	for i in 3:
		check_equal(seen.count([i, 1, EmoteWheel.Emote.SKULL]), 1, "la computadora %d lo ve una vez" % i)


func test_events_and_night_travel() -> void:
	_connect_crew(2)
	_run(1.5)
	_immortal()
	var host := _games[0].events
	var guest := _games[1].events
	for kind: EventManager.Kind in EventManager.Kind.values():
		host.start(kind)
		_run(0.6)
		_pick_everything()
		check_equal(guest.current, kind, "el evento %d" % kind)
		check_near(guest.time_left, host.time_left, 0.3, "y cuánto le queda")
	host.start(EventManager.Kind.STORM)
	var warned := false
	for i in 20:
		_run(0.1)
		warned = warned or not guest._strikes.is_empty()
	check(warned, "ve dónde caen los rayos")
	_games[0].day.moment = 0.7
	for i in 4:  # lo mismo: en pausa no cae la noche
		_pick_everything()
		_run(0.3)
	check(host.boon != EventManager.NONE, "cayó la noche")
	check_equal(guest.boon, host.boon, "la misma ventaja")
	check_equal(guest.zombie_damage(), host.zombie_damage(), "y la misma desventaja")
	_games[0].day.moment = 0.2
	for i in 4:  # con alguien eligiendo una mejora está todo en pausa, y no amanece
		_pick_everything()
		_run(0.3)
	check_equal(guest.boon, EventManager.NONE, "amanece para todos")


func test_runaway_and_hotspot_travel() -> void:
	_connect_crew(2)
	_run(1.5)
	_immortal()
	var host := _games[0].events
	var guest := _games[1].events
	host.start(EventManager.Kind.RUNAWAY)
	_run(1.0)
	check_equal(guest.current, EventManager.Kind.RUNAWAY, "el invitado sabe que vienen camiones")
	check(not guest._strikes.is_empty() and EventManager.is_runaway(int(guest._strikes[0].w)), "y ve la franja")
	if not guest._strikes.is_empty():
		check_equal(guest._strikes[0].w, host._strikes[0].w, "del mismo lado")
		check(absf(guest._strikes[0].z - host._strikes[0].z) < 0.3, "casi al mismo tiempo")
	host.current = EventManager.NONE
	guest.current = EventManager.NONE
	host.start(EventManager.Kind.HOTSPOT)
	_run(0.6)
	check_near(guest.place.distance_to(host.place), 0.0, 2.0, "la zona caliente, en el mismo lugar")
	check(guest.spot_rate(host.place) > 1.0, "y vale para los dos")


func test_mission_place_and_boosts_travel() -> void:
	_connect_crew(2)
	_run(1.5)
	_immortal()
	for kind: Mission.Kind in [Mission.Kind.ROUTE, Mission.Kind.TARGET]:
		_games[0].missions.start(kind)
		if kind == Mission.Kind.ROUTE:
			_games[0].player.position = _games[0].missions.current.place
		_run(1.0)
		check_near(_games[1].missions.current.place.distance_to(_games[0].missions.current.place), 0.0, 40.0, "la flecha va al mismo lugar")
		check_equal(_games[1].missions.current.progress, _games[0].missions.current.progress, "y llevan lo mismo")
	_games[0].missions.current.reward = Mission.Reward.DAMAGE
	_games[0].missions._finish(true)
	_games[1].missions.current.reward = Mission.Reward.DAMAGE
	_run(0.5)
	check(_games[0].events.damage_time > 0.0 and _games[1].events.damage_time > 0.0, "el premio con reloj corre en las dos")


## Cómo se mueve cada vehículo no viaja: el invitado lo saca de lo que ve.
func test_trucks_look_alive_to_everyone() -> void:
	_connect_crew(3)
	_run(1.0)
	_immortal()
	var most := PackedFloat32Array([0.0, 0.0, 0.0])
	var turned := PackedFloat32Array([0.0, 0.0, 0.0])
	for i in 150:
		_run(FRAME, func(_slot: int, _time: float) -> Vector2: return Vector2.RIGHT if i / 40 % 2 else Vector2.UP)
		for truck in _games[1].trucks:
			most[truck.slot] = maxf(most[truck.slot], truck.player.motion._shift.length())
			turned[truck.slot] = maxf(turned[truck.slot], absf(truck.player.motion.swing))
	for slot in 3:
		check(most[slot] > 0.8, "la %d se inclina en la pantalla del invitado: %.2f" % [slot, most[slot]])
		check(turned[slot] > 0.5, "y gira con envión: %.2f" % turned[slot])
	_run(1.5)
	for truck in _games[1].trucks:
		check(truck.player.motion._shift.length() < 0.5 and absf(truck.player.motion.swing) < 0.05, "quieta, la %d se calma" % truck.slot)
	_wire.loss = 0.0
	_games[0].trucks[2].player.god_mode = false
	_games[0].trucks[2].player.damage(40.0)
	var shaken := 0.0
	for i in 30:
		_run(FRAME)
		shaken = maxf(shaken, _games[1].trucks[2].player.motion._shift_speed.length())
	check(shaken > 15.0, "el golpe a un compañero se ve: %.1f" % shaken)


func test_own_reactions_travel() -> void:
	_connect_crew(2)
	_run(1.5)
	_games[0].enemies.spawn_enabled = false
	_games[0].enemies.clear_all()
	var original := _games[0].truck_at(1).player
	for game in _games:
		game.truck_at(1).player.add_special(UpgradeOption.Type.VEHICLE_BURST_ARMOR)
	original.damage(10.0)
	_run(0.6)
	check_equal(_games[1].player.reactions, 1, "el invitado ve reventar su coraza una vez")


## El giro de las cadenas lo calcula cada computadora, para todas las motos.
func test_chains_swing_everywhere() -> void:
	_connect_crew(2)
	_run(1.5)
	for game in _games:
		for slot in 2:
			game.truck_at(slot).player.add_special(UpgradeOption.Type.VEHICLE_CHAINS)
	_run(1.0, _circles)
	for game in _games:
		for slot in 2:
			check_equal(game.truck_at(slot).player.chain_swing, 1.0, "andando, las cadenas giran en las dos pantallas")


## El blindado del invitado se cura en el anfitrión, y el número verde le sale a él. Más de 32: la cuenta da la vuelta.
func test_crushing_repair_travels() -> void:
	_connect_crew(2)
	_run(1.5)
	_games[0].enemies.spawn_enabled = false
	_games[0].enemies.clear_all()
	for game in _games:
		game.truck_at(1).player.vehicle = Vehicle.of(Vehicle.Type.ARMORED)
	var original := _games[0].truck_at(1).player
	original.health = 40.0
	for i in 15:
		original.salvage()
		_games[0].loot._scrap_timer = 0.0  # que no le caiga chatarra justo encima, que también cura
		_run(2.6)
	var healed := GameConfig.ARMORED_RAM_REPAIR * 15.0
	check_near(original.health, 40.0 + healed, 0.01, "se cura")
	check_near(_games[1].player.health, original.health, 0.1, "al invitado le llega")
	check_equal(int(_games[1].player.salvaged), int(healed), "y ve cada punto que recuperó")
	check_equal(_games[1]._gear._salvaged, int(healed), "en el número verde")


func test_victory_travels() -> void:
	_connect_crew(3)
	_run(1.5)
	_immortal()
	_games[0].enemies.won.emit()
	_run(2.0)
	for game in _games:
		check(game.is_won and game.is_over() and not game.is_lost(), "ganaron todos")


func test_elites_travel() -> void:
	_connect_crew(2)
	_run(1.5)
	_immortal()
	var manager := _games[0].enemies
	manager.spawn_enabled = false
	manager.clear_all()
	for type in Enemy.ELITES:
		var elite := manager.create_elite(type, _games[0].player.position + Vector2(300, 0))
		elite.max_health = 1e6
		elite.health = 1e6
		manager.add_enemy(elite)
	_run(1.0)
	var types: Array[Enemy.Type] = []
	for enemy in _games[1].enemies.enemies:
		check(enemy.is_elite, "el invitado los ve como mini jefes")
		types.append(enemy.type)
	types.sort()
	var expected := Enemy.ELITES.duplicate()
	expected.sort()
	check_equal(types, expected, "y del mismo tipo")
	_games[1].enemies._acid_puddles.clear()
	manager.spill_acid(_games[0].player.position + Vector2(200, 0))
	_run(0.5)
	check(not _games[1].enemies._acid_puddles.is_empty(), "y ven los charcos que dejan")


## Los mini jefes nuevos y el cazador, contra la camioneta del invitado y con mensajes perdidos: lo ve allá y le pega acá.
func test_new_elites_travel() -> void:
	_connect_crew(2, 0.06, 0.2)
	_run(1.5)
	_immortal()
	for game in _games:
		for truck in game.trucks:
			truck.weapons.weapons.clear()
	var manager := _games[0].enemies
	manager.spawn_enabled = false
	manager.clear_all()
	for type: Enemy.Type in [Enemy.Type.BUTCHER, Enemy.Type.ELECTRICIAN, Enemy.Type.DIGGER, Enemy.Type.HUNTER]:
		# Del otro lado del anfitrión, así la más cercana es la del invitado
		var guest := _games[1].player
		var home := guest.position
		var place := home + _games[0].player.position.direction_to(home) * 330.0
		var enemy: Enemy = manager.create_elite(type, place) if type != Enemy.Type.HUNTER else manager.create(type, place)
		enemy.max_health = 1e6
		enemy.health = 1e6
		manager.add_enemy(enemy)
		var states := {}
		var gap := 0.0
		var bullets := 0
		var dragged := 0.0
		for i in 140:
			_run(0.05)
			var mirror := _mirror_of(enemy)
			if mirror == null:
				continue
			states[mirror.attack.state] = true
			if mirror.attack.state == enemy.attack.state and enemy.attack.state != EliteAttack.State.RESTING:
				gap = maxf(gap, mirror.attack.target.distance_to(enemy.attack.target))
			bullets = maxi(bullets, _games[1].enemies._bullets.size())
			dragged = maxf(dragged, guest.position.distance_to(home))
		# Encima de la camioneta, el reflejo se queda al borde: por eso el margen
		var mirror := _mirror_of(enemy)
		var title: String = Enemy.NAMES[type]
		check(states.has(EliteAttack.State.WARNING) and gap < 3.0, "%s: el invitado ve el aviso en el mismo lugar" % title)
		check(mirror != null and mirror.position.distance_to(enemy.position) < 90.0 and not mirror.airborne, "%s: termina en el mismo lugar" % title)
		check_equal(dragged > 100.0, type == Enemy.Type.BUTCHER, "%s: arrastra" % title)
		check_equal(bullets > 0, type == Enemy.Type.HUNTER, "%s: tiros" % title)
		if type == Enemy.Type.BUTCHER or type == Enemy.Type.DIGGER:
			check(states.has(EliteAttack.State.SPENT), "%s: ve el golpe final" % title)
		manager.clear_all()
		_run(1.0)


## Con mensajes perdidos, el invitado ve lo que marca cada mini jefe, en el mismo lugar, y cómo termina.
func test_elite_attacks_travel() -> void:
	_connect_crew(2, 0.06, 0.2)
	_run(1.5)
	_immortal()
	for game in _games:
		for truck in game.trucks:
			truck.weapons.weapons.clear()
	var manager := _games[0].enemies
	manager.spawn_enabled = false
	manager.clear_all()
	for type: Enemy.Type in [Enemy.Type.ARMORED, Enemy.Type.BROOD_CARRIER, Enemy.Type.BUFFER]:
		var elite := manager.create_elite(type, _games[0].player.position + Vector2(-330, 0))
		manager.add_enemy(elite)
		var was_warned := false
		var was_rushing := false
		var gap := INF
		for i in 80:
			_run(0.05)
			var mirror := _mirror_of(elite)
			if mirror == null:
				continue
			if mirror.attack.is_warning():
				was_warned = true
				gap = mirror.attack.target.distance_to(elite.attack.target)
			was_rushing = was_rushing or mirror.rushing
		var mirror := _mirror_of(elite)
		check(was_warned and gap < 2.0, "%s: el invitado ve el aviso donde va" % Enemy.NAMES[type])
		check_equal(was_rushing, type == Enemy.Type.ARMORED, "%s: embiste" % Enemy.NAMES[type])
		check(mirror != null and mirror.position.distance_to(elite.position) < 40.0 and not mirror.rushing, "%s: termina en el mismo lugar" % Enemy.NAMES[type])
		check_equal(_games[1].enemies.elites.size(), 1, "%s: el invitado sabe que está" % Enemy.NAMES[type])
		if type == Enemy.Type.BROOD_CARRIER:
			check_equal(_games[1].enemies._acid_puddles.size(), EliteAttack.BOMBS, "charcos en el invitado")
		manager.clear_all()
		_run(1.5)
		check_equal(_games[1].enemies.elites.size(), 0, "al irse se olvida")


## La invocadora viaja como una bruja con otra marca: tiene que llegar bien, sana o lastimada, y con sus tandas.
func test_summoner_travels() -> void:
	_connect_crew(2, 0.06, 0.2)
	_run(1.5)
	_immortal()
	for game in _games:
		for truck in game.trucks:
			truck.weapons.weapons.clear()
	var manager := _games[0].enemies
	manager.spawn_enabled = false
	manager.clear_all()
	var summoner := manager.create(Enemy.Type.SUMMONER, _games[0].player.position + Vector2(400, 0))
	var witch := manager.create(Enemy.Type.BUFFER, _games[0].player.position + Vector2(-400, 0))
	manager.add_enemy(summoner)
	manager.add_enemy(witch)
	var full := 0
	var empty := 0
	for i in 90:
		_run(0.1)
		if i == 30:
			summoner.health *= 0.5
			witch.health *= 0.5
		var mirror := _mirror_of(summoner)
		check(mirror == null or mirror is SummonerZombie, "es la invocadora")
		if mirror is SummonerZombie:
			full += int(mirror._charge > GameConfig.SUMMONER_TIME * 0.9)
			empty += int(mirror._charge < GameConfig.SUMMONER_TIME * 0.2 and i > 10)
	check(_mirror_of(summoner) != null and _mirror_of(summoner).tint == SummonerZombie.SKIN, "llega, y de su color")
	check(_mirror_of(witch) is BufferZombie, "la bruja sigue siendo la común")
	check(full > 0 and empty > 0, "el círculo se carga y vuelve a empezar con cada tanda")
	check_equal(_games[1].enemies.enemies.size(), 2 + GameConfig.SUMMONER_MAX_BROOD, "se ven las crías")
	for enemy in manager.enemies:
		var twin := _mirror_of(enemy)
		check(twin != null and twin.is_summoned == enemy.is_summoned and twin.skin == enemy.skin, "del mismo color")
		check(twin != null and twin.scale == enemy.scale, "y ya de pie")
	# Con lugar para otra tanda se abren las tumbas: el invitado las tiene que ver en el mismo lugar
	for enemy in manager.enemies:
		if enemy.is_summoned:
			enemy.alive = false
	var gap := INF
	for i in 80:
		_run(0.05)
		var mirror: SummonerZombie = _mirror_of(summoner)
		if summoner.is_open and mirror != null and mirror.is_open:
			gap = mirror.tombs.distance_to(summoner.tombs)
	check(gap < 2.0, "las tumbas, donde van: %.1f" % gap)
	summoner.take_damage(1e9)
	_run(1.0)
	check_equal(_games[1].enemies.enemies.size(), 1, "al morir se van las crías con ella")


## La onda de la bruja: el invitado la ve cuando sale, con el mismo frenesí y la misma velocidad, y las curaciones.
func test_witch_wave_travels() -> void:
	_connect_crew(2, 0.06, 0.1)
	_run(1.5)
	_immortal()
	for game in _games:
		for truck in game.trucks:
			truck.weapons.weapons.clear()
	var manager := _games[0].enemies
	manager.spawn_enabled = false
	manager.clear_all()
	var witch: BufferZombie = manager.create(Enemy.Type.BUFFER, _games[0].player.position + Vector2(400, 0))
	manager.add_enemy(witch)
	var ally := manager.create(Enemy.Type.SLOW, witch.position)
	ally.max_health = 1e5
	ally.health = 1e4
	manager.add_enemy(ally)
	var frenzied := 0
	var matching := 0
	var total := 0
	for i in 600:
		_run(FRAME)
		ally.position = witch.position + Vector2(-60, 0)
		var mirror := _mirror_of(ally)
		if mirror == null or i < 60:
			continue
		total += 1
		frenzied += int(mirror.is_frenzied())
		matching += int(absf(mirror.speed - ally.speed) < 0.01)
	check(frenzied > 60, "el invitado lo ve frenético: %d cuadros" % frenzied)
	check(matching > total * 0.85, "y con la misma velocidad: %d de %d cuadros" % [matching, total])
	var mirror := _mirror_of(ally)
	check(ally.health > 3e4 and absf(mirror.health / mirror.max_health - ally.health / ally.max_health) < 0.02, "y su vida sube")


## La maldición de la Bruja Mayor engrilla a la camioneta de un invitado en todas las computadoras.
func test_curse_travels() -> void:
	_connect_crew(3, 0.06, 0.1)
	_run(1.5)
	var manager := _games[0].enemies
	manager.spawn_enabled = false
	manager.clear_all()
	var victim := _games[0].truck_at(1).player
	victim.curse()
	_run(0.3)
	for game in _games:
		check_near(game.truck_at(1).player.curse_left, GameConfig.ELITE_HEX_TIME - 0.3, 0.12, "la ven todos")
		check_equal(game.truck_at(0).player.curse_left, 0.0, "y solo esa")
	var guest := _games[1].player
	var start := guest.position
	_run(1.0, func(slot: int, _time: float) -> Vector2: return Vector2.RIGHT if slot == 1 else Vector2.ZERO)
	check_near(guest.position.distance_to(start), guest.speed * GameConfig.ELITE_HEX_SPEED, 6.0, "anda lento")
	check(guest.position.distance_to(victim.position) < 25.0, "y el anfitrión la ve en el mismo lugar")
	_run(GameConfig.ELITE_HEX_TIME)
	for game in _games:
		check_equal(game.truck_at(1).player.curse_left, 0.0, "y se les pasa a todos")


## La mayor viaja como la bruja mini jefe con otra marca: no se tienen que confundir, ni perder lo que trae.
func test_great_summoner_travels() -> void:
	_connect_crew(2, 0.06, 0.2)
	_run(1.5)
	_immortal()
	for game in _games:
		for truck in game.trucks:
			truck.weapons.weapons.clear()
	var manager := _games[0].enemies
	manager.spawn_enabled = false
	manager.clear_all()
	manager.current_wave = 14
	var place := _games[0].player.position
	var great: SummonerZombie = manager.create(Enemy.Type.SUMMONER, place + Vector2(400, 0))
	great.mutate()
	var elite := manager.create_elite(Enemy.Type.BUFFER, place + Vector2(-400, 0))
	var common := manager.create(Enemy.Type.BUFFER, place + Vector2(0, 300))
	for enemy: Enemy in [great, elite, common]:
		manager.add_enemy(enemy)
	var full := 0
	var empty := 0
	for i in 100:
		_run(0.1)
		if i == 30:
			for enemy: Enemy in [great, elite, common]:
				enemy.health *= 0.5
		var mirror := _mirror_of(great)
		check(mirror == null or (mirror is SummonerZombie and mirror.is_variant and not mirror.is_elite), "es la mayor")
		if mirror is SummonerZombie:
			full += int(mirror._charge > GameConfig.GREAT_SUMMONER_TIME * 0.9)
			empty += int(mirror._charge < GameConfig.GREAT_SUMMONER_TIME * 0.2 and i > 10)
	_wire.loss = 0.0
	_run(1.0)
	var mirror := _mirror_of(great)
	check(mirror != null and mirror.size == great.size and mirror.skin == great.skin and mirror.brood == great.brood, "llega, y se ve igual")
	check_near(mirror.health / mirror.max_health, great.health / great.max_health, 0.02, "con su vida")
	check(_mirror_of(elite) is BufferZombie and _mirror_of(elite).is_elite, "la bruja mini jefe sigue siendo ella")
	check(_mirror_of(common) is BufferZombie and not _mirror_of(common).is_elite, "y la común también")
	check(full > 0 and empty > 0, "el círculo se carga y vuelve a empezar con cada tanda")
	check_equal(_games[1].enemies.enemies.size(), 3 + GameConfig.GREAT_SUMMONER_MAX_BROOD, "se ven los que trajo")
	for enemy in manager.enemies:
		var twin := _mirror_of(enemy)
		check(twin != null and twin.type == enemy.type, "%s: del mismo tipo" % Enemy.NAMES[enemy.type])
		if enemy is ArmoredZombie and twin is ArmoredZombie:
			check_equal(twin.shield_level, enemy.shield_level, "con el mismo escudo")
		check(twin != null and twin.is_warded() == enemy.is_warded(), "con su coraza dorada")
	great.take_damage(1e9)
	_run(1.0)
	check_equal(_games[1].enemies._count_alive(Enemy.Type.SUMMONER), 0, "al morir se va")
	check(_games[1].enemies.enemies.all(func(enemy: Enemy) -> bool: return not enemy.is_warded()), "y a los suyos se les rompe la coraza")


## La muralla y los escupidores de la estampida, con mensajes perdidos.
func test_swarms_travel() -> void:
	_connect_crew(2, 0.06, 0.2)
	_run(1.5)
	_immortal()
	for game in _games:
		for truck in game.trucks:
			truck.weapons.weapons.clear()
	var manager := _games[0].enemies
	manager.spawn_enabled = false
	for kind: EventManager.Kind in [EventManager.Kind.SHIELDS, EventManager.Kind.STAMPEDE]:
		manager.clear_all()
		manager.current_wave = 12
		_run(1.0)
		_games[0].events.start(kind)
		_run(1.0)
		check_equal(_games[1].events.current, kind, "el invitado ve cuál es")
		_run(GameConfig.EVENT_SHIELDS_GAP * GameConfig.EVENT_SHIELDS_GROUPS)
		var type := Enemy.Type.ARMORED if kind == EventManager.Kind.SHIELDS else Enemy.Type.SPITTER
		check(manager._count_alive(type) > 0, "llegaron")
		check(absi(_games[1].enemies._count_alive(type) - manager._count_alive(type)) <= 1, "%s: %d y %d" % [Enemy.NAMES[type],
				_games[1].enemies._count_alive(type), manager._count_alive(type)])


func test_leaps_travel() -> void:
	_connect_crew(2)
	_run(1.5)
	_immortal()
	var manager := _games[0].enemies
	manager.spawn_enabled = false
	manager.clear_all()
	var leaper := manager.create(Enemy.Type.LEAPER, _games[0].player.position + Vector2(260, 0))
	leaper.max_health = 1e6
	leaper.health = 1e6
	manager.add_enemy(leaper)
	var was_warned := false
	for i in 40:
		_run(0.1)
		for enemy in _games[1].enemies.enemies:
			was_warned = was_warned or (enemy is LeaperZombie and enemy.is_warning())
	check(was_warned, "el invitado ve dónde va a caer")


func test_shields_and_spells_travel() -> void:
	_connect_crew(2)
	_run(1.5)
	_immortal()
	var manager := _games[0].enemies
	manager.spawn_enabled = false
	manager.clear_all()
	_games[0].weapons.weapons.clear()
	_games[1].weapons.weapons.clear()
	for truck in _games[0].trucks:
		truck.weapons.weapons.clear()
	var armored: ArmoredZombie = manager.create(Enemy.Type.ARMORED, _games[0].player.position + Vector2(330, 60))
	var witch := manager.create(Enemy.Type.BUFFER, armored.position + Vector2(40, 40))
	manager.add_enemy(armored)
	manager.add_enemy(witch)
	armored.shield *= 0.5
	_run(1.5)
	var mirror: ArmoredZombie = _mirror_of(armored)
	check(mirror != null and _mirror_of(witch) != null, "llegan al invitado")
	if mirror == null:
		return
	check_near(mirror.shield / mirror.max_shield, 0.5, 0.03, "escudo del reflejo")
	check(absf(angle_difference(mirror.facing, armored.facing)) < 0.15, "hacia dónde apunta")
	check(mirror.is_buffed(), "el reflejo se ve hechizado")
	witch.take_damage(99999.0)
	armored.hit_from(99999.0, -Vector2.from_angle(armored.facing))
	_run(0.5)
	check(not mirror.is_buffed(), "el hechizo se corta en el invitado")
	check(not mirror.has_shield() and mirror.alive, "el escudo se rompe en el invitado")


## El reflejo de un zombi en la computadora del primer invitado.
func _mirror_of(original: Enemy) -> Enemy:
	for zombie in _games[1].enemies.enemies:
		if zombie.net_id == original.net_id:
			return zombie
	return null


## Distancia entre cada zombi y su reflejo en la computadora de un invitado.
func _add_errors(errors: Array[float]) -> void:
	var me := _games[1].player.position
	var originals := {}
	for original in _games[0].enemies.enemies:
		originals[original.net_id] = original.position
	for zombie in _games[1].enemies.enemies:
		# Los que están encima de su camioneta no cuentan: se corren a propósito para no quedar atravesados
		if zombie.net_id in originals and zombie.position.distance_to(me) > 150.0:
			errors.append(zombie.position.distance_to(originals[zombie.net_id]))


## Lo mismo para las camionetas de los compañeros, contra dónde están en la computadora de quien las maneja.
func _add_mate_errors(errors: Array[float]) -> void:
	for guest in _games.slice(1):
		for truck in guest.trucks:
			if truck.slot != guest.my_slot:
				errors.append(truck.player.position.distance_to(_games[truck.slot].player.position))


## Como queda un lugar del mapa después de viajar.
func _rounded(points: Array[Vector2]) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for point in points:
		var packet := Packet.new()
		packet.add_point(point)
		result.append(Packet.from(packet.bytes).read_point())
	return result


func test_own_truck_answers_at_once() -> void:
	_connect_crew(2, 0.15)
	_run(1.5)
	var guest := _games[1]
	var x := guest.player.position.x
	_run(0.1, func(slot: int, _time: float) -> Vector2: return Vector2.RIGHT if slot == 1 else Vector2.ZERO)
	check_near(guest.player.position.x - x, GameConfig.PLAYER_SPEED * 0.1, 0.5, "avanza sin esperar al anfitrión")
	_run(1.0)
	check_near(_games[0].truck_at(1).player.position.distance_to(guest.player.position), 0.0, 1.5, "el anfitrión la ve en el mismo lugar")


func test_cheating_speed_is_capped() -> void:
	_connect_crew(2)
	_run(1.5)
	var original := _games[0].truck_at(1).player
	var before := original.position
	_games[1].player.position += Vector2(600, 0)
	_run(0.5)
	check(original.position.distance_to(before) <= GameConfig.PLAYER_SPEED * Player.CATCH_UP * 0.5 + 1.0, "no puede saltar")


func test_mate_lifts_the_fallen() -> void:
	_connect_crew(2)
	_run(1.5)
	for game in _games:
		game.enemies.spawn_enabled = false
	_games[0].enemies.clear_all()
	var fallen := _games[0].truck_at(1).player
	fallen.damage(9999.0)
	_run(1.0)
	check(not _games[1].player.alive, "el invitado se entera de que cayó")
	check(_games[1].player.repair > 0.05, "y ve cuánto falta para que lo levanten")
	check(not _games[0].is_lost(), "la partida sigue")
	_run(GameConfig.COOP_REPAIR_TIME)
	check(fallen.alive and _games[1].player.alive, "el compañero la levantó")
	check_near(_games[1].player.health, fallen.health, 0.2, "vida con la que vuelve")


func test_losing_and_rematch() -> void:
	_connect_crew(3)
	_run(1.5)
	for truck in _games[0].trucks:
		truck.player.damage(9999.0)
	_run(2.0)
	for game in _games:
		check(game.is_lost(), "perdieron todos")
	var old := _games.duplicate()
	for i in 3:
		_games[i].restart_requested.connect(_sessions[i].toggle_ready)
	_games[0].handle_key(KEY_R)
	_games[1].handle_key(KEY_R)
	_run(CoopSession.START_COUNT + 2.0)
	check(_games == old, "sin el listo de todos no hay revancha")
	check_equal(_sessions[1].waiting_for(), Truck.NAMES[2], "se ve quién falta")
	_games[2].handle_key(KEY_R)
	_run(CoopSession.START_COUNT + 1.0)
	for i in 3:
		check(_games[i] != old[i] and not _games[i].waiting and not _games[i].is_lost(), "revancha en la computadora %d" % i)
	_run(0.5, _circles)
	_run(0.5)
	check_near(_games[0].truck_at(2).player.position.distance_to(_games[2].player.position), 0.0, 2.0, "el anfitrión sigue a los invitados")


## Si el que falta se va, la revancha es de los que quedan.
func test_rematch_without_the_one_who_left() -> void:
	_connect_crew(3)
	_run(1.5)
	_sessions[1].toggle_ready()
	_run(0.5)
	check_equal(_sessions[0].ready_mask, 0, "en el medio de la partida no se da listo")
	for truck in _games[0].trucks:
		truck.player.damage(9999.0)
	_run(1.0)
	var old := _games[0]
	_sessions[0].toggle_ready()
	_sessions[1].toggle_ready()
	_run(0.5)
	_sessions[0].link.deliver(NetLink.Kind.LEFT, 2, PackedByteArray())
	_run(CoopSession.START_COUNT + 1.0)
	check(_games[0] != old, "arranca la revancha")
	check_equal(_games[1].trucks.size(), 2, "con los dos que quedan")


func _lose() -> void:
	for truck in _games[0].trucks:
		truck.player.damage(9999.0)
	_run(2.0)


## Entre partida y partida cada uno puede cambiar de vehículo sin cortar la conexión, y todos se enteran.
func test_vehicle_changes_before_the_rematch() -> void:
	_connect_crew(3, 0.12, 0.3)
	_run(1.5)
	_sessions[1].pick_vehicle(Vehicle.Type.CAR)
	_run(0.5)
	check_equal(_sessions[0].vehicles[1], 0, "en el medio de la partida no se cambia")
	_lose()
	var old := _games.duplicate()
	_sessions[2].toggle_ready()
	_sessions[1].toggle_ready()
	_run(0.5)
	# Lo mismo que hace la pantalla de elegir: saca el listo al entrar y lo da al salir
	_sessions[1].ask_ready(false)
	_sessions[0].toggle_ready()
	_run(CoopSession.START_COUNT + 1.0)
	check(_games == old, "no arranca mientras uno está eligiendo")
	_sessions[1].pick_vehicle(Vehicle.Type.CAR)
	_run(0.05)
	_sessions[0].pick_vehicle(Vehicle.Type.ARMORED)
	_sessions[1].pick_vehicle(Vehicle.Type.MOTORCYCLE)
	var kept := true
	for i in 40:
		_run(FRAME)
		kept = kept and _sessions[1].vehicles[1] == Vehicle.Type.MOTORCYCLE
	check(kept, "un aviso viejo no le cambia el que eligió")
	for session in _sessions:
		check_equal(session.vehicles, PackedByteArray([Vehicle.Type.ARMORED, Vehicle.Type.MOTORCYCLE, 0, 0]), "todos ven con qué sale cada uno")
	_sessions[1].ask_ready(true)
	_run(CoopSession.START_COUNT + 1.5)
	for i in 3:
		check(_games[i] != old[i] and not _games[i].waiting, "revancha en la computadora %d" % i)
		check_equal(_games[i].truck_at(0).player.vehicle.type, Vehicle.Type.ARMORED, "el blindado")
		check_equal(_games[i].truck_at(1).player.vehicle.type, Vehicle.Type.MOTORCYCLE, "la moto")
	_run(0.5, _circles)
	_run(0.5)
	check_near(_games[0].truck_at(1).player.position.distance_to(_games[1].player.position), 0.0, 2.0, "la partida nueva anda")


## Uno se va mientras elige: los demás no quedan esperándolo. Si se va el anfitrión, se corta para todos.
func test_someone_leaves_while_choosing() -> void:
	_connect_crew(3, 0.12, 0.3)
	_run(1.5)
	_lose()
	var old := _games.duplicate()
	_sessions[0].toggle_ready()
	_sessions[1].toggle_ready()
	_sessions[2].pick_vehicle(Vehicle.Type.CAR)
	_run(0.5)
	_sessions[2].leave()
	_games[2].free()
	_games[2] = null
	_run(CoopSession.START_COUNT + 1.5)
	check(_games[0] != old[0] and _games[1] != old[1], "arrancan los que quedan")
	check_equal(_games[1].trucks.size(), 2, "sin el que se fue")
	_lose()
	var closed := [0]
	_sessions[1].closed.connect(func() -> void: closed[0] += 1)
	_sessions[1].ask_ready(false)
	_sessions[0].leave()
	_games[0].free()
	_games[0] = null
	_sessions[1].pick_vehicle(Vehicle.Type.CAR)
	_run(0.5)
	check_equal(closed[0], 1, "sin anfitrión se termina")


func test_slow_player_does_not_block_the_crew() -> void:
	_connect_crew(2)
	_run(1.5)
	_immortal()
	_games[0].loot.orbs.clear()
	for truck in _games[0].trucks:
		truck.player.add_xp(truck.player.xp_to_next_level)
	_run(0.5)
	check(_games[0].upgrade_menu.visible and _games[1].upgrade_menu.visible, "eligen los dos")
	_games[0].handle_key(KEY_1)
	_run(1.0)
	check(_games[0].is_paused(), "se espera al que falta")
	# La cuenta del menú la lleva su propio reloj, que en la prueba no corre
	_run(GameConfig.COOP_CHOICE_TIME + HostSync.CHOICE_GRACE + 1.0)
	check(not _games[0].is_paused() and not _games[1].is_paused(), "pero no para siempre")
	check_equal(_games[0].truck_at(1).weapons.weapons.size() + _games[0].truck_at(1).player.specials.size(),
			_games[1].weapons.weapons.size() + _games[1].player.specials.size(), "al que tardó se le elige sola")


## Le da todo lo que se puede conseguir, igual en todas las computadoras.
func _finish_upgrades(slot: int) -> void:
	for game in _games:
		var truck := game.truck_at(slot)
		for weapon in truck.weapons.weapons:
			weapon.special = true
			weapon.evolve()
		truck.weapons.room = truck.weapons.weapons.size()
		for type: UpgradeOption.Type in UpgradeOption.VEHICLE_SPECIALS.keys().slice(0, GameConfig.MAX_VEHICLE_SPECIALS):
			truck.player.add_special(type)
		for type: UpgradeOption.Type in UpgradeOption.RELICS.keys().slice(0, GameConfig.MAX_RELICS):
			truck.player.add_relic(type)


func _calm() -> void:
	_run(1.5)
	_immortal()
	_games[0].enemies.spawn_enabled = false
	_games[0].enemies.clear_all()
	_games[0].loot.orbs.clear()


## El que ya consiguió todo no frena a nadie: cobra un premio y espera; si están todos así, la partida ni para.
func test_finished_trucks_get_a_prize_instead_of_cards() -> void:
	_connect_crew(3)
	_calm()
	_finish_upgrades(1)
	_games[0].truck_at(1).player.fuel = 10.0
	_run(0.6)
	_games[0].player.add_xp(_games[0].player.xp_to_next_level)
	_run(0.5)
	check(_games[0].upgrade_menu.visible and _games[2].upgrade_menu.visible, "a los demás se les abre")
	check(not _games[1].upgrade_menu.visible and _games[1].is_paused(), "el que terminó solo espera")
	check_near(_games[1].player.fuel, 10.0 + GameConfig.PRIZE_FUEL_AMOUNT, 1.0, "con su nafta")
	_pick_everything()
	_run(0.5)
	check(not _games[1].is_paused() and not _games[0].is_paused(), "y sigue apenas eligen los otros")
	_finish_upgrades(0)
	_finish_upgrades(2)
	for truck in _games[0].trucks:
		truck.player.fuel = truck.player.max_fuel
	var stopped := false
	_games[0].player.add_xp(_games[0].player.xp_to_next_level)
	for i in 10:
		_run(0.05)
		for game in _games:
			stopped = stopped or game.is_paused() or game.upgrade_menu.visible
	check(not stopped, "todos terminados: no se frena")
	for game in _games:
		for truck in game.trucks:
			check(truck.player.rage_time > 0.0, "la furia de la %s se ve en todas" % Truck.NAMES[truck.slot])


## La que elige un invitado llega al anfitrión y a los otros, y lo que hace se ve en todos lados.
func test_relics_travel() -> void:
	_connect_crew(3, 0.06, 0.0)
	_calm()
	for game in _games:
		for truck in game.trucks:
			truck.player.level = GameConfig.RELIC_FIRST_LEVEL - 1
	_games[0].player.add_xp(_games[0].player.xp_to_next_level)
	_run(0.5)
	for game in _games:
		check(game.upgrade_menu.visible and game.upgrade_menu._options.all(func(option: UpgradeOption) -> bool: return option.is_relic()), "a todos les tocan reliquias")
	_pick_everything()
	_run(0.5)
	for game in _games:
		for truck in game.trucks:
			check_equal(truck.player.relics, _games[0].truck_at(truck.slot).player.relics, "la reliquia de la %s" % Truck.NAMES[truck.slot])
			check_equal(truck.player.relics.size(), 1, "una sola")


func test_relic_effects_are_seen_by_guests() -> void:
	_connect_crew(3, 0.06, 0.0)
	_calm()
	for game in _games:
		for type in UpgradeOption.RELICS:
			game.truck_at(1).player.add_relic(type)
	# Lo que cada computadora vio saltar
	var seen: Array[Array] = [[], [], []]
	for i in 3:
		_games[i].truck_at(1).relics.fired.connect(func(type: UpgradeOption.Type, _center: Vector2) -> void: seen[i].append(type))
	var original := _games[0].truck_at(1).player
	original.god_mode = false
	var zombie := SlowZombie.new(Vector2.ZERO)
	zombie.position = original.position + Vector2(200, 0)
	zombie.max_health = 1e6
	zombie.health = 1e6
	_games[0].enemies.add_enemy(zombie)
	_run(0.5)
	check(zombie.health < 1e6, "el dron del invitado lastima en el anfitrión")
	check(_games[1].truck_at(1).relics._drone_wait > 0.0 and _games[2].truck_at(1).relics._drone_wait > 0.0, "y todos lo ven disparar")
	original.damage(9999.0)
	_run(0.5)
	check(original.alive and seen[0].has(UpgradeOption.Type.RELIC_WIND) and seen[0].has(UpgradeOption.Type.RELIC_ICE), "se salvó y congeló")
	check(zombie.is_chilled(), "el zombi quedó helado")
	for game in _games.slice(1):
		check(game.truck_at(1).player.alive and not game.truck_at(1).player.has_wind, "el invitado ve que gastó el segundo aliento")
		check(game.enemies.enemies.size() > 0 and game.enemies.enemies[0].is_chilled(), "y la escarcha")
	check(seen[1].is_empty() and seen[2].is_empty(), "los invitados no deciden nada por su cuenta")
	check_near(_games[1].player.health, original.health, 0.2, "con la misma vida")
	# Un premio o una reliquia que no existen no rompen nada
	for event: int in [GameSync.Event.RELIC, GameSync.Event.PRIZE]:
		var packet := Packet.new()
		packet.add_byte(event)
		packet.add_byte(3)
		packet.add_byte(250)
		packet.add_point(Vector2.ZERO)
		_games[1]._sync._read_event(packet)


func test_experience_is_shared() -> void:
	_connect_crew(3)
	_run(1.5)
	for game in _games:
		game.enemies.spawn_enabled = false
	_games[0].loot.orbs.append(XPOrb.new(_games[0].truck_at(2).player.position, 50, XPOrb.Rarity.NORMAL))
	_run(1.0)
	for truck in _games[0].trucks:
		check_equal(truck.player.current_xp, 50, "la que juntó una es de la %s" % Truck.NAMES[truck.slot])
	for game in _games:
		check_equal(game.player.current_xp, 50, "y todos la ven")


## De un zombi sano viaja casi solo el lugar: si justo se pierden las fotos que dicen de qué tipo es, tiene que llegar igual.
func test_type_arrives_after_a_cut() -> void:
	_connect_crew(2)
	_run(1.5)
	_immortal()
	var manager := _games[0].enemies
	manager.spawn_enabled = false
	manager.clear_all()
	for truck in _games[0].trucks:
		truck.weapons.weapons.clear()
	_wire.loss = 1.0
	var zombie := manager.create(Enemy.Type.SLOW, _games[0].player.position + Vector2(700, 0))
	manager.add_enemy(zombie)
	_run(0.6)
	check(_mirror_of(zombie) == null, "con la conexión cortada no se entera")
	_wire.loss = 0.0
	_run(1.3)
	check(_mirror_of(zombie) != null and _mirror_of(zombie).type == Enemy.Type.SLOW, "y al volver lo ve, y del tipo que es")
	zombie.health *= 0.5
	_run(0.5)
	check_near(_mirror_of(zombie).health / _mirror_of(zombie).max_health, 0.5, 0.01, "se ve lastimado")


## Conexión mala: tarda, pierde uno de cada cuatro mensajes y a mitad de camino se corta dos segundos.
func test_bad_connection_catches_up() -> void:
	_connect_crew(4, 0.15, 0.25)
	_run(1.0)
	_immortal()
	_games[0].enemies.current_wave = 6
	_run(8.0, _circles)
	_wire.loss = 1.0
	_run(2.0, _circles)
	_wire.loss = 0.25
	_run(4.0, _circles)
	_games[0].enemies.spawn_enabled = false
	# Si había una mejora para elegir, la partida está frenada y nadie se acomoda
	for i in 10:
		for game in _games:
			game.skip_undecided()
		_run(1.0)
	check(not _games[0].is_choosing(), "todos eligieron")
	# Con los suministros la chatarra cambia seguido: hay que darle tiempo a lo último para que llegue
	_games[0].loot._scrap_timer = -100.0
	_games[0].events.current = EventManager.NONE
	_games[0].events._wait = 100.0
	_run(1.0)
	var host := _games[0]
	# Los que suelta un portador justo antes de comparar todavía están en viaje: se espera a que no cambie la cantidad
	for i in 10:
		var count := host.enemies.enemies.size()
		_run(0.7)
		# Con las tarjetas recién abiertas todo está frenado, y el nivel nuevo se ve al seguir
		if host.is_choosing():
			for game in _games:
				game.skip_undecided()
		elif host.enemies.enemies.size() == count:
			break
	var alive := {}
	for enemy in host.enemies.enemies:
		alive[enemy.net_id] = enemy.type
	for i in range(1, 4):
		var guest := _games[i]
		var strange := 0
		for enemy in guest.enemies.enemies:
			strange += int(alive.get(enemy.net_id, -1) != enemy.type)
		# Lo que cambió recién todavía está en viaje
		check(strange <= 3, "la %d no ve zombis que no existen: %d" % [i, strange])
		check(absi(guest.enemies.enemies.size() - host.enemies.enemies.size()) <= 3, "ni le faltan")
		check(absi(guest.loot.orbs.size() - host.loot.orbs.size()) <= 3, "los mismos orbes")
		check_equal(guest.loot.stations.size(), host.loot.stations.size(), "los mismos surtidores")
		check_equal(guest.loot.scrap.size(), host.loot.scrap.size(), "la misma chatarra")
		check_equal(guest.player.level, host.player.level, "el mismo nivel")
		check_equal(guest.enemies.current_wave, host.enemies.current_wave, "la misma oleada")
		for truck in host.trucks:
			check(guest.truck_at(truck.slot).player.position.distance_to(truck.player.position) < 40.0, "las camionetas en su lugar")


func test_leaving() -> void:
	_connect_crew(3)
	_run(1.5)
	_sessions[1].leave()
	_games[1].free()
	_games[1] = null
	_run(1.0)
	check_equal(_games[0].trucks.size(), 2, "el anfitrión saca la camioneta")
	check_equal(_games[2].trucks.size(), 2, "y el otro invitado también")
	check(not _games[0].is_paused(), "la partida sigue")
	var closed := [0]
	_sessions[2].closed.connect(func() -> void: closed[0] += 1)
	_sessions[0].leave()
	_games[0].free()
	_games[0] = null
	_run(0.5)
	check_equal(closed[0], 1, "sin anfitrión se termina")
	check_equal(_sessions[2].problem, CoopSession.PROBLEMS["cortado"], "aviso")


func test_bosses_travel() -> void:
	for i in Boss.FIRST_WAVES.size() * 2:
		# La primera vez, y la tercera con todos sus ataques
		var wave: int = Boss.FIRST_WAVES.values()[i / 2] + i % 2 * 2 * GameConfig.BOSS_REPEAT_WAVES
		_connect_crew(2, 0.06, 0.05 if i % 2 == 0 else 0.25)
		_run(1.5)
		_immortal()
		for game in _games:
			for truck in game.trucks:
				truck.player.xp_to_next_level = 1 << 40  # acá se mira al jefe: que elegir mejoras no frene la partida
		var manager := _games[0].enemies
		manager.spawn_enabled = false
		manager.current_wave = wave
		manager.boss = Boss.create(wave, _games[0].player.position + Vector2(500, 0), manager.toughness)
		manager.boss.toughen(50.0, 1.0)  # que las armas no lo enfurezcan antes de tiempo
		manager.add_enemy(manager.boss)
		var states := {}
		var bombs := 0
		var blasts := 0
		for step in 60:
			_run(0.25, _circles)
			_pick_everything()
			var mirror := _games[1].enemies.boss
			if mirror != null:
				blasts = maxi(blasts, mirror.blasts.size())
			if mirror is BruiserBoss:
				states[mirror.state] = true
			elif mirror is InfectorBoss:
				bombs = maxi(bombs, mirror.pools.size())
			elif mirror is StalkerBoss:
				states[mirror.state] = true
				if manager.boss != null and mirror.state == manager.boss.state and mirror._mark == manager.boss._mark:
					check(mirror.landing.distance_to(manager.boss.landing) < 700.0, "salta al mismo lugar")
			elif mirror is ScrapperBoss:
				bombs = maxi(bombs, mirror.shots.size())
		check(_games[1].enemies.boss != null, "el invitado ve al jefe de la oleada %d" % wave)
		check(states.size() > 1 or bombs > 0, "y sus ataques: %s, %d charcos" % [states, bombs])
		check_equal(_games[1].enemies.boss.title(), manager.boss.title(), "el mismo nombre")
		if i % 2 == 1:
			check(blasts > 0 or manager.boss is ScrapperBoss, "y lo que marca en el piso: oleada %d" % wave)
			_run(0.3)
			_pick_everything()  # con alguien eligiendo una mejora no viaja nada
			manager.boss.take_damage(1e9)
			for step in 8:
				if not _games[1].enemies.boss.is_guarded():
					_run(0.15)
					_pick_everything()
			check(manager.boss.is_guarded() and _games[1].enemies.boss.is_guarded(), "recién enfurecido, los dos ven que no recibe daño")
			manager.boss._guard = 0.0
			if manager.boss is ScrapperBoss:
				manager.boss.take_damage(manager.boss.max_health * 0.2)
				_run(0.4)
				check_equal(_games[1].enemies.boss._plates, ScrapperBoss.PLATES, "el invitado ve las chapas")
				manager.boss.take_damage(1e9)
		_check_last_phase(manager.boss)
		manager.boss.take_damage(1e9)
		for step in 16:  # la experiencia de un jefe alcanza para muchos niveles, y en cada uno la partida se frena
			_run(0.5)
			_pick_everything()
		check(_games[1].enemies.boss == null and _games[0].enemies.boss == null, "cuando muere, muere en todos lados: oleada %d" % wave)
		for slot in _sessions.size():
			_games[slot].free()
			_sessions[slot].free()
		_games.clear()
		_sessions.clear()


## Un jefe en su primera visita contra dos camionetas quietas y sin armas, con mensajes que se pierden.
func _meet_boss(wave: int, gap: Vector2) -> Boss:
	_connect_crew(2, 0.06, 0.2)
	_run(1.5)
	_immortal()
	for game in _games:
		for truck in game.trucks:
			truck.weapons.weapons.clear()
			truck.player.xp_to_next_level = 1 << 40
	_games[0].trucks[1].player.position = _games[0].trucks[0].player.position + Vector2(420, 60)
	var manager := _games[0].enemies
	manager.spawn_enabled = false
	manager.clear_all()
	manager.current_wave = wave
	manager.boss = Boss.create(wave, Vector2.ZERO, manager.boss_toughness)
	manager.boss.position = _games[0].trucks[0].player.position + gap
	manager.add_enemy(manager.boss)
	_run(0.5)
	return manager.boss


## Las grietas y los autos del Aplastador: los mismos quiebres y el mismo lugar en las dos computadoras, a la vez.
func test_bruiser_tricks_travel() -> void:
	var boss: BruiserBoss = _meet_boss(GameConfig.BRUISER_BOSS_WAVE, Vector2(-300, 0))
	check_near(boss.max_health, GameConfig.BRUISER_BOSS_HEALTH * (1.0 + GameConfig.COOP_ROUND_BOSS_HEALTH), 1.0, "aguanta por los dos")
	var mirror: BruiserBoss = _games[1].enemies.boss
	var seen_rifts := 0
	var seen_cars := 0
	for i in 160:
		_run(0.05)
		if not mirror.rifts.is_empty() and mirror.rifts.size() == boss.rifts.size():
			seen_rifts += 1
			for j in mirror.rifts.size():
				check_equal(mirror.rifts[j].points, boss.rifts[j].points, "la misma grieta")
				check(absf(mirror.rifts[j].time - boss.rifts[j].time) < 0.15, "a la vez")
		if not mirror.cars.is_empty() and mirror.cars.size() == boss.cars.size():
			seen_cars += 1
			check(mirror.cars[0].landing.distance_to(boss.cars[0].landing) < 1.0, "el auto cae en el mismo lugar")
			check(absf(mirror.cars[0].time - boss.cars[0].time) < 0.15, "a la vez")
	check(seen_rifts > 20 and seen_cars > 10, "el invitado ve grietas y autos: %d y %d" % [seen_rifts, seen_cars])


## La cacería del Acechador: a quién marcó, por dónde aparece y que lo descubrieron.
func test_stalker_hunt_travels() -> void:
	var boss: StalkerBoss = _meet_boss(GameConfig.STALKER_BOSS_WAVE, Vector2(-300, 0))
	var mirror: StalkerBoss = _games[1].enemies.boss
	var seen := {}
	for i in 140:
		_run(0.05)
		if mirror.state != boss.state or mirror.state < StalkerBoss.State.HUNTING:
			continue
		seen[mirror.state] = true
		check(mirror.airborne, "las armas del invitado tampoco lo ven")
		if mirror._mark == boss._mark and mirror.state != StalkerBoss.State.HUNTING:
			check(mirror._takeoff.distance_to(boss._takeoff) < 80.0, "sale del mismo lugar: %.0f" % mirror._takeoff.distance_to(boss._takeoff))
	check(seen.size() == 3, "se esconde, aparece y cruza: %s" % [seen])
	boss._hunt_cooldown = 0.0
	boss._enter(StalkerBoss.State.WALKING, 0.0)
	_run(1.2)
	check_equal(boss.state, StalkerBoss.State.HUNTING, "caza otra vez")
	check(mirror.marked() != null and mirror._mark == boss._mark, "la misma presa")
	_games[0].trucks[0].player.position = boss.position + Vector2(50, 0)
	_run(0.4)
	check(boss._is_caught and mirror._is_caught and not mirror.airborne, "el invitado ve que lo descubrieron")


## El contagio y los capullos del Infectador.
func test_infector_tricks_travel() -> void:
	var boss: InfectorBoss = _meet_boss(GameConfig.INFECTOR_BOSS_WAVE, Vector2(0, 350))
	var mirror: InfectorBoss = _games[1].enemies.boss
	var carried := 0
	var spores := 0
	var gap := 0.0
	for i in 200:
		_run(0.05)
		if boss._carriers != 0 and mirror._carriers == boss._carriers:
			carried += 1
			check(absf(mirror._fever - boss._fever) < 0.25, "madura a la vez")
		for blast in mirror.blasts:
			for original in boss.blasts:
				if original.kind == blast.kind and original.position.distance_to(blast.position) < 100.0:
					spores += int(blast.kind == Boss.Blast.Kind.SPORE)
					gap = maxf(gap, original.position.distance_to(blast.position))
	check(carried > 40, "el invitado ve quién lo lleva: %d" % carried)
	check(spores > 8 and gap < 2.0, "y dónde va a reventar: %d, a %.1f" % [spores, gap])
	boss._cocoon_cooldown = 0.0
	boss._contagion_cooldown = 99.0
	_run(2.5)
	var cocoons := _games[0].enemies.enemies.filter(func(enemy: Enemy) -> bool: return enemy is Cocoon)
	check(cocoons.size() >= GameConfig.INFECTOR_COCOONS + 1, "uno más por el compañero: %d" % cocoons.size())
	for cocoon: Cocoon in cocoons:
		var twin := _mirror_of(cocoon)
		check(twin is Cocoon and twin.position.distance_to(cocoon.position) < 3.0, "el mismo capullo en el mismo lugar: %s" % (twin.position.distance_to(cocoon.position) if twin != null else INF))
	cocoons[0].take_damage(1e9)
	_run(0.5)
	check_equal(_games[1].enemies.enemies.filter(func(enemy: Enemy) -> bool: return enemy is Cocoon).size(), cocoons.size() - 1, "roto, también para el invitado")


## Las torretas del Chatarrero, sus tiros y la chatarra que vuelve.
func test_scrapper_tricks_travel() -> void:
	var boss: ScrapperBoss = _meet_boss(GameConfig.SCRAPPER_BOSS_WAVE, Vector2(100, 420))
	var mirror: ScrapperBoss = _games[1].enemies.boss
	var aimed := 0
	var recalled := 0
	var turrets := 0
	var landed := 0
	for i in 320:
		_run(0.05)
		for turret in boss.turrets:
			var twin := _mirror_of(turret) if is_instance_valid(turret) else null
			if twin != null:
				turrets += 1
				check(twin is ScrapTurret and twin.position.distance_to(turret.position) < 3.0, "la misma torreta en el mismo lugar")
		landed = maxi(landed, mirror.count_landed())
		for shot in mirror.shots:
			recalled += int(shot.back)
			if not shot.is_fired or shot.time > 0.0:
				continue
			aimed += int(boss.shots.any(func(original: ScrapperBoss.ScrapShot) -> bool:
				return original.is_fired and original.position.distance_to(shot.position) < 3.0 \
						and absf(original.velocity.angle_to(shot.velocity)) < 0.001 and absf(original.time - shot.time) < 0.15))
	check(turrets > 40, "el invitado ve las torretas: %d" % turrets)
	check(aimed > 10, "y a dónde apuntan: %d" % aimed)
	check(landed >= GameConfig.SCRAPPER_RECALL_MIN - 2 and recalled > 10, "y la chatarra que vuelve: %d y %d" % [landed, recalled])


## El invitado ve la transformación y cada último ataque en el mismo lugar, y no se lastima por su cuenta.
func _check_last_phase(boss: Boss) -> void:
	_run(0.3)
	_pick_everything()
	for truck in _games[1].trucks:
		truck.weapons.weapons.clear()
	for truck in _games[0].trucks:
		truck.weapons.weapons.clear()  # que las balas no lo maten en el medio
	while not boss.unleashed:
		boss._guard = 0.0
		boss.take_damage(1e9)
	var mirror := _games[1].enemies.boss
	_run(0.4)
	check(mirror.unleashed and mirror.is_guarded(), "%s: el invitado ve que se transforma" % boss.title())
	check_equal(mirror.title(), boss.title(), "y su nombre nuevo")
	_run(1.5)
	_pick_everything()
	var seen := 0
	var sheets := 0
	var away := 0.0
	for step in 50:
		_run(0.1, _circles)
		_pick_everything()
		if boss.special_time < 0.3 or mirror.special_time < 0.0:
			continue  # recién empieza: la noticia está en viaje
		seen += 1
		check(mirror.special_center.distance_to(boss.special_center) < 1.0, "empieza en el mismo lugar")
		check(absf(angle_difference(mirror.special_angle, boss.special_angle)) < 0.001, "y hacia el mismo lado")
		check(absf(mirror.special_time - boss.special_time) < 0.12, "a la vez: %.2f y %.2f" % [mirror.special_time, boss.special_time])
		away = maxf(away, mirror.position.distance_to(boss.position) if boss is not StalkerBoss else 0.0)
		for blast in mirror.blasts:
			sheets += int(blast.kind == Boss.Blast.Kind.SHEET)
	check(seen > 12, "%s: el invitado ve su último ataque: %d" % [boss.title(), seen])
	check(away < 110.0, "%s: y dónde está: a %.0f píxeles" % [boss.title(), away])
	check_equal(sheets > 0, boss is ScrapperBoss, "las chapas que caen")


## La pelea contra el Sereno, con mensajes que se pierden y uno caído: cada parte, cada ataque, los generadores y la caída.
func test_night_guard_travels() -> void:
	for crew in [2, 4]:
		_connect_crew(crew, 0.06, 0.05 if crew == 2 else 0.25)
		_run(1.5)
		_immortal()
		for game in _games:
			for truck in game.trucks:
				truck.weapons.weapons.clear()
		var manager := _games[0].enemies
		for truck in _games[0].trucks:
			truck.player.xp_to_next_level = 100000000
		manager.current_wave = GameConfig.FINAL_WAVE - 1
		manager._remaining_in_wave = 0
		manager._start_next_wave()
		_run(GameConfig.FINAL_ARRIVAL + 1.0)
		var boss := manager.boss as NightGuard
		var mirror := _games[1].enemies.boss as NightGuard
		check(boss != null and mirror != null, "el invitado ve llegar al Sereno")
		if boss == null or mirror == null:
			return
		check_near(boss.max_health, GameConfig.FINAL_BOSS_HEALTH * (1.0 + (crew - 1) * (GameConfig.COOP_BOSS_HEALTH + GameConfig.FINAL_MATE_HEALTH)), 1.0, "aguanta por todos")
		var kinds := {}
		for phase in 4:
			if phase > 0:
				boss._guard = 0.0
				boss.take_damage(1e9)
				_run(0.5)
			check_equal(mirror.phase, phase, "ve en qué parte está")
			if phase == NightGuard.Phase.POWER:
				check_equal(mirror.generators, boss.generators, "ve los generadores")
				check(mirror.is_guarded() and mirror.generators != 0, "y que no recibe daño")
				_run(GameConfig.FINAL_PHASE_GUARD)
				var driver := _games[0].trucks[1].player
				for i in NightGuard.generator_count():
					# Los choca el invitado: lo decide el anfitrión
					_games[1].player.position = NightGuard.generator_place(i)
					driver.position = NightGuard.generator_place(i)
					_run(0.3)
				check_equal(boss.generators, 0, "los rompe un invitado")
				_run(0.3)
				check_equal(mirror.generators, 0, "y se entera")
				check(mirror.is_stunned(), "lo ve aturdido")
				check(boss.is_stunned(), "y lo está")
			var seen := 0
			var fence := 0.0
			var marked := 0
			var struck := 0
			var zapped := {}
			for i in 450:
				if i > 160 and kinds.has_all(NightGuard.ROUTINES[phase]):
					break
				_run(0.1, _circles)
				if boss.special_time > 0.4 and boss.special_time < boss.special_length() - 0.2 and not boss.marks.is_empty() and mirror.special_time >= 0.0:
					# Las cabinas y los reflectores de cada uno
					marked += 1
					check_equal(mirror.marks.size(), crew, "una marca para cada camioneta")
					for slot in mini(mirror.marks.size(), crew):
						check(mirror.marks[slot].distance_to(boss.marks[slot]) < 60.0, "en el mismo lugar: a %.0f" % mirror.marks[slot].distance_to(boss.marks[slot]))
				zapped[boss.zaps] = true
				struck += int(mirror.zaps == boss.zaps)
				if boss.special_time > 0.4 and mirror.special_time >= 0.0 and boss.special_time < boss.special_length() - 0.2:
					seen += 1
					kinds[boss.attack_kind()] = true
					check_equal(mirror.special_kind, boss.special_kind, "el mismo ataque")
					check(mirror.special_center.distance_to(boss.special_center) < 1.0 and absf(angle_difference(mirror.special_angle, boss.special_angle)) < 0.001, "en el mismo lugar")
					check(absf(mirror.special_time - boss.special_time) < 0.15, "a la vez: %.2f y %.2f" % [mirror.special_time, boss.special_time])
				fence = maxf(fence, absf(mirror.zone_radius(0.0) - boss.zone_radius(0.0)))
			check(seen > 60, "parte %d: ve sus ataques: %d" % [phase, seen])
			if phase == NightGuard.Phase.ROUND or phase == NightGuard.Phase.BLACKOUT:
				check(marked > 10, "ve las cabinas o los reflectores: %d" % marked)
				check(struck > 100, "y a quién le cae cada golpe: %d" % struck)
			if phase == NightGuard.Phase.ROUND:
				check(zapped.size() > 1, "al que se mueve en rojo le cae uno")
			check(fence < 25.0, "y el alambrado en el mismo lugar: %.0f" % fence)
			check(absf(mirror.gloom - boss.gloom) < 0.35, "y la misma luz: %.2f y %.2f" % [mirror.gloom, boss.gloom])
		check_equal(kinds.size(), NightGuard.Attack.size(), "vio todos los ataques")
		# Uno queda fuera de combate, y se gana igual
		for truck in _games[0].trucks:
			truck.player.god_mode = false
		_games[0].trucks[1].player.damage(1e9)
		_run(0.1)
		boss._guard = 0.0
		boss.take_damage(1e9)
		_run(0.5)
		check(not mirror.alive, "el invitado lo ve caer")
		_run(GameConfig.FINAL_DEATH_TIME + 1.5)
		for game in _games:
			check(game.is_won and not game.is_lost(), "ganan todos, también el caído")
			check(game.enemies.boss == null or game != _games[0], "y ya no está")
		for slot in _sessions.size():
			_games[slot].free()
			_sessions[slot].free()
		_games.clear()
		_sessions.clear()


func test_garbage_does_not_break_anything() -> void:
	_connect_crew(2)
	_run(1.5)
	var random := RandomNumberGenerator.new()
	random.seed = 3
	for i in 400:
		var bytes := PackedByteArray([random.randi_range(0, CoopSession.Message.size() - 1), _sessions[0].round_number])
		for j in random.randi_range(0, 60):
			bytes.append(random.randi_range(0, 255))
		_sessions[i % 2].link.deliver(NetLink.Kind.DATA, 1 - i % 2, bytes, _wire.now)
		if i % 20 == 0:
			_run(0.1, _circles)
	check(true, "llegó hasta acá")


func test_network_is_light() -> void:
	_connect_crew(4, 0.06, 0.0)
	_run(1.0)
	_immortal()
	# Lo peor que puede pasar: el mapa lleno de zombis que no se mueren
	var manager := _games[0].enemies
	manager.spawn_enabled = false
	for i in GameConfig.COOP_MAX_ENEMIES:
		var zombie := manager.create(i % 4 as Enemy.Type, manager._random_edge_point())
		zombie.health = 1e9
		zombie.max_health = 1e9
		manager.add_enemy(zombie)
	_run(3.0, _circles)
	_pick_everything()
	_wire.sent = 0
	_wire.messages = 0
	_wire.biggest = 0
	_wire.guest_sent = 0
	var most := 0
	var errors: Array[float] = []
	var mate_errors: Array[float] = []
	_run(5.0, _circles)
	most = _games[1].enemies.enemies.size()
	var per_guest := _wire.sent / 3.0 / 5.0
	print("    red: %d zombis, %.1f KB/s a cada invitado en %.0f mensajes/s, el más grande %d bytes; cada invitado manda %.2f KB/s" % [
			most, per_guest / 1000.0, _wire.messages / 15.0, _wire.biggest, _wire.guest_sent / 3.0 / 5.0 / 1000.0])
	check(per_guest < 9600.0, "bytes por segundo a cada invitado: %.0f" % per_guest)
	check(_wire.messages / 15.0 < 40.0, "mensajes por segundo a cada invitado: %.0f" % (_wire.messages / 15.0))
	check(_wire.biggest < 900, "la foto entra en un solo paquete de internet: %d" % _wire.biggest)
	_run(5.0, func(slot: int, time: float) -> Vector2:
		if slot == 0 and roundi(time / FRAME) % 15 == 0:
			_add_errors(errors)
			_add_mate_errors(mate_errors)
		return _circles(slot, time))
	errors.sort()
	mate_errors.sort()
	print("    reflejos: la mitad a menos de %.1f px, el 95 %% a menos de %.1f px; los compañeros, la mitad a menos de %.1f px" % [
			errors[errors.size() / 2], errors[errors.size() * 95 / 100], mate_errors[mate_errors.size() / 2]])
	# Con más de doscientos encima de cuatro camionetas que doblan todo el tiempo
	check(errors[errors.size() * 95 / 100] < 38.0, "los invitados ven a los zombis donde están")
	check(mate_errors[mate_errors.size() / 2] < 10.0, "y a los compañeros también: %.1f px" % mate_errors[mate_errors.size() / 2])


## Lo que lastima tiene que avisarse a tiempo aunque se pierdan mensajes: sin las copias, uno de cada diez llegaba medio
## segundo tarde o más. Y cada aviso cuenta una sola vez, en orden.
func test_danger_arrives_on_bad_internet() -> void:
	for quality: Vector3 in [Vector3(0.06, 0.0, 0.12), Vector3(0.125, 0.08, 0.32), Vector3(0.2, 0.1, 0.45)]:
		_connect_crew(3, quality.x, quality.y)
		_run(1.0)
		_immortal()
		for game in _games:
			game.enemies.spawn_enabled = false
			game.events.is_held = true
		_wire.resends = true
		var sent := PackedFloat32Array()
		var delays: Array[float] = []
		var order: Array[int] = []
		_games[1].events.strike_warned.connect(func(_kind: EventManager.Strike, place: Vector2, _delay: float) -> void:
			var number := roundi(place.x / 10.0)
			order.append(number)
			delays.append(_wire.now - sent[number]))
		_wire.sent = 0
		for i in 80:
			while _games[0].is_choosing():  # mientras eligen no pasa nada que lastime
				_pick_everything()
				_run(0.1)
			sent.append(_wire.now)
			_games[0].events.warn(EventManager.Strike.LIGHTNING, Vector2(i * 10.0, 40.0), 0.5)
			_run(0.15, _circles)
		_run(2.0)
		check_equal(order, range(80), "con %d %% de pérdida llegan todos, una vez y en orden" % roundi(quality.y * 100.0))
		delays.sort()
		print("    avisos con %d ms y %d %% de pérdida: la mitad en %d ms, el 95 %% en menos de %d ms" % [
				roundi(quality.x * 1000.0), roundi(quality.y * 100.0), roundi(delays[40] * 1000.0), roundi(delays[76] * 1000.0)])
		check(delays[76] < quality.z, "el 95 %% de los avisos llega a tiempo: %.2f s" % delays[76])
		_forget_crew()


## Con internet mala se ve un poco corrido, pero nadie salta de un lado al otro.
func test_bad_internet_is_smooth() -> void:
	_connect_crew(3, 0.2, 0.08)
	_wire.resends = true
	_run(1.0)
	_immortal()
	_games[0].enemies.current_wave = 6
	_run(4.0, _circles)
	var guest := _games[1]
	var mate := guest.truck_at(0).player
	var last := [mate.position]
	var longest := [0.0]
	var errors: Array[float] = []
	_run(8.0, func(slot: int, time: float) -> Vector2:
		if slot == 1 and not guest.is_paused():
			longest[0] = maxf(longest[0], mate.position.distance_to(last[0]))
			last[0] = mate.position
			if roundi(time / FRAME) % 15 == 0:
				_add_errors(errors)
		return _circles(slot, time))
	errors.sort()
	check(longest[0] < 30.0, "el compañero no salta: %.1f px en un cuadro" % longest[0])
	check(not errors.is_empty() and errors[errors.size() / 2] < 25.0, "los zombis siguen casi en su lugar: %s" % (errors[errors.size() / 2] if not errors.is_empty() else -1.0))


## Al que la conexión no le da abasto le van menos fotos, y a los demás las de siempre.
func test_clogged_connection_gets_less() -> void:
	_connect_crew(3)
	_run(2.0)
	_wire.clogged = 2
	var host: HostSync = _games[0]._sync
	var before := host._sent.duplicate()
	_run(4.0)
	check_near(host._sent[1] - before[1], 60.0, 2.0, "fotos al que anda bien")
	check_near(host._sent[2] - before[2], 36.0, 2.0, "fotos al que no da abasto")


## Se corta un rato la conexión: se avisa, y al volver sigue la misma partida.
func test_cut_is_announced() -> void:
	_connect_crew(2)
	_run(1.0)
	_sessions[1].link.deliver(NetLink.Kind.STATUS, 0, "reconectando".to_utf8_buffer(), _wire.now)
	_run(0.1)
	check(_sessions[1].is_cut and _sessions[1].state == CoopSession.State.PLAYING, "sigue en la partida mientras se rehace")
	check(_games[1].hud._banner_text.contains("RECONECTANDO"), "y lo dice en pantalla")
	_sessions[1].link.deliver(NetLink.Kind.STATUS, 0, "volvio".to_utf8_buffer(), _wire.now)
	_run(0.1)
	check(not _sessions[1].is_cut, "volvió")


## Suelta a todos, para armar otro equipo en la misma prueba.
func _forget_crew() -> void:
	for game in _games:
		game.free()
	for session in _sessions:
		session.free()
	_games.clear()
	_sessions.clear()


## Llegan aunque se pierdan mensajes, sanas o lastimadas, y las comunes siguen siendo comunes.
func test_variants_travel() -> void:
	_connect_crew(2, 0.06, 0.2)
	_run(1.5)
	_immortal()
	var manager := _games[0].enemies
	manager.spawn_enabled = false
	manager.clear_all()
	for truck in _games[0].trucks:
		truck.weapons.weapons.clear()
	var originals: Array[Enemy] = []
	for i in Enemy.VARIANTS.size() * 4:
		var zombie := manager.create(Enemy.VARIANTS[i % 3], _games[0].player.position + Vector2(420 + i * 40, 0))
		if i % 2 == 0:
			zombie.mutate()
		zombie.max_health = 1e6
		zombie.health = 1e6 if i < 6 else 5e5
		manager.add_enemy(zombie)
		originals.append(zombie)
	for turn in 3:
		_run(0.7)
		for zombie in originals:
			var mirror := _mirror_of(zombie)
			check(mirror != null and mirror.type == zombie.type, "llega, y del mismo tipo")
			if mirror != null:
				check(mirror.is_variant == zombie.is_variant and mirror.size == zombie.size and mirror.skin == zombie.skin and mirror.alive, "se ve igual")
