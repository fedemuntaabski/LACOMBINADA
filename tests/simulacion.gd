extends Node
## Juega partidas solo, sin dibujar, para medir el balance. Se usa desde: python herramientas/balance
##
## Corre el juego de verdad; lo único inventado es quien maneja. Los conductores tienen límites de persona: tardan en
## reaccionar, solo ven su pantalla, siguen a pocos zombis a la vez, se distraen y se equivocan. El «normal» está ajustado
## para que de a dos llegue adonde llegaron Fede y un compañero (ver docs/SIMULADOR.md).
##
## Con «servidor» queda abierto y juega los pedidos que le llegan, uno por renglón en JSON: arrancar Godot es caro.

const DT := 1.0 / 60.0
const MAX_TIME := 2400.0
## Al medir un solo evento, cada cuánto se repite: siempre igual, para comparar versiones.
const EVENT_GAP := 42.0
## - delay, delay_spread: segundos entre ver algo y mover la mano, y cuánto varía de una vez a otra.
## - period: cada cuánto vuelve a decidir hacia dónde ir.
## - attention: a cuántos zombis sigue uno por uno. Los demás los ve como un bulto de cada lado.
## - lapses, lapse_time: cuántas veces por minuto se distrae, y cuánto (segundos).
## - noise: cuánto duda entre un camino y otro.
## - fear, care: desde qué distancia esquiva un zombi y cuánto le importa.
## - wall: cuánto se despega de los bordes para no quedar encerrado.
## - reads: qué parte de lo que le tiran (avisos de los jefes, ácido) alcanza a ver.
## - plans: qué parte de las mejoras elige pensando, en vez de al azar.
## - helps: qué tan seguido va a levantar a un compañero.
## - spread: cuánto mejor o peor que lo suyo puede jugar en una partida.
const DRIVERS := {
	"novato": {"delay": 0.40, "delay_spread": 0.10, "period": 0.30, "attention": 3, "lapses": 6.0, "lapse_time": 0.9, "noise": 1.8,
			"fear": 125.0, "care": 0.25, "wall": 220.0, "reads": 0.35, "plans": 0.2, "helps": 0.6, "spread": 0.15},
	"normal": {"delay": 0.30, "delay_spread": 0.07, "period": 0.20, "attention": 4, "lapses": 4.0, "lapse_time": 0.7, "noise": 0.9,
			"fear": 120.0, "care": 0.5, "wall": 150.0, "reads": 0.65, "plans": 0.5, "helps": 0.8, "spread": 0.15},
	"experto": {"delay": 0.22, "delay_spread": 0.05, "period": 0.13, "attention": 8, "lapses": 1.0, "lapse_time": 0.5, "noise": 0.2,
			"fear": 120.0, "care": 1.2, "wall": 130.0, "reads": 0.95, "plans": 0.9, "helps": 0.95, "spread": 0.10},
}
## El blindado y los que puede aplastar: qué tan de frente tienen que estar (coseno), cuánto lo tientan con la vida llena y
## casi sin vida, y cuánto le pesan los del bulto comparados con los demás.
const RAM_AIM := 0.8
const RAM_WISH := 0.8
const RAM_WISH_HURT := 2.5
const SOFT_BULK := 0.4
## Hasta dónde se imagina que sigue derecho, en segundos.
const LOOK_AHEAD: Array[float] = [0.35, 0.8]
## Más lejos que esto un zombi no cambia para dónde conviene ir.
const HORIZON := 430.0
## Cuánto se aparta de un compañero cuando uno de los dos lleva el parásito del Infectador.
const CONTAGION_FEAR := 190.0
## Cada cuánto vuelve a pensar si va a levantar al caído (segundos).
const HELP_TIME := 4.0
## Blancos inmóviles del campo de tiro: uno solo, o cinco amontonados.
const RANGE_TIME := 24.0
const GROUP: Array[Vector2] = [Vector2.ZERO, Vector2(34, 20), Vector2(-30, 26), Vector2(26, -32), Vector2(-34, -24)]
## La horda del campo de armas: cuántos zombis hay siempre, desde dónde vienen y cuánto dura.
const HORDE_SIZE := 28
const HORDE_REACH := 470.0
const HORDE_TIME := 45.0
## Con qué se prueba cada arma: recién conseguida, por la mitad con su especial, y evolucionada. [mejoras comunes, oleada]
const STAGES: Array[Vector2i] = [Vector2i(0, 2), Vector2i(4, 8), Vector2i(7, 14)]


## Quien maneja una de las camionetas.
class Pilot:
	var truck: Truck
	var skill: Dictionary
	var random := RandomNumberGenerator.new()
	## Hacia dónde pasea cuando no hay nada que juntar.
	var wander := Vector2.ZERO
	var direction := Vector2.ZERO
	var next_look := 0.0
	var lapse_until := 0.0
	## Lo que ya decidió pero la mano todavía no hizo: [cuándo, hacia dónde].
	var queued: Array[Array] = []
	var helping := false
	var next_help := 0.0
	var choices: Array[String] = []
	# Lo que se anota de cada uno
	var lost := 0.0
	var falls := 0
	var down_time := 0.0
	var low_health_time := 0.0
	var low_fuel_time := 0.0
	var no_fuel_time := 0.0
	var fuel_used := 0.0
	var last_fuel := 0.0
	var distance := 0.0
	var last_position := Vector2.ZERO
	var was_alive := true


var _driver: Dictionary = DRIVERS["normal"]
var _pilots: Array[Pilot] = []
## Los zombis que el conductor tiene en la cabeza al decidir: dónde están, hacia dónde van por segundo, cuánto pegan y su radio.
var _seen_places := PackedVector2Array()
var _seen_speeds := PackedVector2Array()
## El centro de cada ritual con las tumbas abiertas.
var _seen_tombs := PackedVector2Array()
var _seen_damage := PackedFloat32Array()
var _seen_radius := PackedFloat32Array()
var _seen_gaps := PackedFloat32Array()
## Los que el blindado aplasta de un golpe si los agarra de frente: no los esquiva, los busca.
var _seen_soft := PackedByteArray()
## El bulto que forman los demás, de cada lado.
var _bulk := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])


func _ready() -> void:
	Settings.music_volume = 0.0
	var args := OS.get_cmdline_user_args()
	if args[0] == "tiro":
		_report(_measure_weapons())
	elif args[0] == "servidor":
		await _serve()
	else:
		var crew := int(args[3]) if args.size() > 3 else 1
		var vehicle := int(args[4]) if args.size() > 4 else 0
		for i in int(args[1]):
			var job := {"semilla": int(args[0]) + i, "conductor": args[2], "equipo": crew, "vehiculos": [vehicle]}
			if args.size() > 5:
				job["final"] = int(args[5])
			_report(await _play(job))
	get_tree().quit()


func _report(data: Dictionary) -> void:
	print("RESULTADO " + JSON.stringify(data))


## Juega lo que le pidan hasta que se corte la entrada.
func _serve() -> void:
	print("LISTO")
	var pending := ""
	while true:
		while not pending.contains("\n"):
			var piece := OS.read_string_from_stdin(4096)
			if piece.is_empty():
				return
			pending += piece
		var line := pending.get_slice("\n", 0).strip_edges()
		pending = pending.substr(pending.find("\n") + 1)
		if line.is_empty():
			continue
		var job: Dictionary = JSON.parse_string(line)
		match job.get("que", "partida"):
			"tiro":
				_report(_measure_weapons())
			"horda":
				_report(await _measure_horde(job))
			_:
				_report(await _play(job))


## Una partida entera. `job`: semilla, conductor (nombre, o sus números), equipo, vehiculos (se repiten si faltan) y, si se
## quiere aislar algo, final (empieza en la última oleada con ese nivel ya elegido), evento (-1 ninguno, o cuál es el único que sale) y regalo (una mejora que ya traen puesta).
func _play(job: Dictionary) -> Dictionary:
	var game_seed := int(job.semilla)
	var crew := int(job.get("equipo", 1))
	var wanted = job.get("conductor", "normal")
	_driver = DRIVERS[wanted] if wanted is String else DRIVERS["normal"].merged(wanted, true)
	var vehicles: Array = job.get("vehiculos", [0])
	var only_event: int = int(job.get("evento", -2))
	seed(game_seed)
	Arena.fit(crew)
	var game: Game = preload("res://scenes/game.tscn").instantiate()
	game.crew.assign(range(crew))
	for i in crew:
		game.vehicles[i] = int(vehicles[i % vehicles.size()])
	add_child(game)
	game.set_process(false)
	game.world.hide()  # no se dibuja nada
	game.hud.hide()
	game.enemies._random.seed = game_seed
	game.missions.set_seed(game_seed)
	game.events.set_seed(game_seed)
	game.events.effects = null
	game.enemies.effects = null
	var time := 0.0
	var wounds := {}
	_pilots.clear()
	for truck in game.trucks:
		truck.weapons.effects = null
		truck.gear.effects = null
		truck.relics.effects = null
		var pilot := Pilot.new()
		pilot.truck = truck
		pilot.random.seed = game_seed * 7919 + truck.slot * 104729
		# Hay días y días: el mismo conductor no juega siempre igual
		var form := exp(pilot.random.randfn(0.0, _driver.spread))
		pilot.skill = _driver.duplicate()
		for key: String in ["delay", "noise", "lapses"]:
			pilot.skill[key] *= form
		pilot.skill.care /= form
		pilot.wander = Arena.size / 2.0
		pilot.last_fuel = truck.player.fuel
		pilot.last_position = truck.player.position
		truck.player.hurt.connect(func(amount: float, source: StringName) -> void:
			wounds[source] = wounds.get(source, 0.0) + amount
			pilot.lost += amount)
		if job.has("regalo") and int(job.regalo) in truck.player.vehicle.own:
			UpgradeManager.apply(UpgradeOption.new(int(job.regalo) as UpgradeOption.Type, "", ""), truck.player, truck.weapons)
		_pilots.append(pilot)
	if job.has("final"):
		_skip_to_final(game, int(job.final), game_seed)
	var event_wait := GameConfig.EVENT_FIRST_WAIT
	var event_log: Array[Dictionary] = []
	var last_event := EventManager.NONE
	var crowd := 0
	var wave_starts: Array[float] = []
	var levels: Array[int] = []
	var wave_lost: Array[float] = []
	## Cuánto duró cada jefe y cuánto blindaje sacó cada cosa.
	var bosses := {}
	var last_boss := 0
	var frame := 0
	while not game.is_over() and time < MAX_TIME:
		if game.is_choosing():
			_choose_all(game, game_seed)
			continue
		if only_event > -2:
			game.events._wait = INF
			if game.events.current == EventManager.NONE:
				event_wait -= DT
				if event_wait <= 0.0 and only_event >= 0:
					event_wait = EVENT_GAP
					game.events.start(only_event as EventManager.Kind)
		for pilot in _pilots:
			_drive(game, pilot, time)
		game.step(DT, _pilots[0].direction)
		if game.enemies.current_wave > wave_starts.size():
			wave_starts.append(snappedf(time, 0.1))
			levels.append(game.player.level)
			wave_lost.append(snappedf(_total_lost(), 0.1))
		if game.events.current != last_event:
			last_event = game.events.current
			_log_event(event_log, game, last_event, time)
		time += DT
		crowd += game.enemies.enemies.size()
		if game.enemies.boss != null:
			last_boss = game.enemies.current_wave
			bosses[last_boss] = bosses.get(last_boss, 0.0) + DT
		for pilot in _pilots:
			_note(pilot)
		frame += 1
		if frame % 600 == 0:
			await get_tree().process_frame  # suelta los enemigos muertos
	_log_event(event_log, game, EventManager.NONE, time)
	var crew_report: Array[Dictionary] = []
	for pilot in _pilots:
		crew_report.append(_describe_pilot(pilot, time))
	var result := {
		"semilla": game_seed, "oleada": game.enemies.current_wave, "tiempo": roundi(time), "nivel": game.player.level,
		"bajas": game.enemies.total_kills, "a_la_vez": crowd / maxi(1, frame), "punteria": snappedf(game.weapons.accuracy(), 0.1),
		"sin_combustible": roundi(_pilots[0].no_fuel_time), "poco_combustible": roundi(_pilots[0].low_fuel_time), "inicios": wave_starts, "niveles": levels,
		"jefes": bosses, "jefe_vivo": last_boss if game.enemies.boss != null or (last_boss == GameConfig.FINAL_WAVE and not game.is_won) else 0, "heridas": wounds,
		"primera_arma": Weapon.NAMES[_first_weapon(game_seed, 0)], "mejoras": _pilots[0].choices, "sobrevivio": not game.is_lost(), "gano": game.is_won,
		"dano_por_oleada": wave_lost, "eventos": event_log, "vehiculos": crew_report,
	}
	_pilots.clear()
	game.queue_free()
	await get_tree().process_frame
	return result


## Todos con ese nivel, las mejoras que hubieran elegido y la vida llena, a las puertas de la oleada final.
func _skip_to_final(game: Game, level: int, game_seed: int) -> void:
	for pilot in _pilots:
		var player := pilot.truck.player
		while player.level < level:
			player.level += 1
			UpgradeManager.apply(_pick(pilot, UpgradeManager.generate_options(player, pilot.truck.weapons), game_seed), player, pilot.truck.weapons)
		player.xp_to_next_level = player._xp_needed()
		player.health = player.max_health
	game.enemies.current_wave = GameConfig.FINAL_WAVE - 1


func _total_lost() -> float:
	var total := 0.0
	for pilot in _pilots:
		total += pilot.lost
	return total


## Lo que había al empezar cada evento y al terminar: después se resta.
func _log_event(entries: Array[Dictionary], game: Game, kind: int, time: float) -> void:
	entries.append({"que": kind, "cuando": snappedf(time, 0.1), "oleada": game.enemies.current_wave, "bajas": game.enemies.total_kills,
			"dano": snappedf(_total_lost(), 0.1), "nivel": snappedf(game.player.level + game.player.xp_progress(), 0.01)})


func _note(pilot: Pilot) -> void:
	var player := pilot.truck.player
	if player.alive:
		if player.health < player.max_health * 0.35:
			pilot.low_health_time += DT
		if player.fuel < player.max_fuel * 0.2:
			pilot.low_fuel_time += DT
		if not player.has_fuel():
			pilot.no_fuel_time += DT
	else:
		pilot.down_time += DT
		if pilot.was_alive:
			pilot.falls += 1
	pilot.was_alive = player.alive
	pilot.fuel_used += maxf(0.0, pilot.last_fuel - player.fuel)
	pilot.last_fuel = player.fuel
	pilot.distance += pilot.last_position.distance_to(player.position)
	pilot.last_position = player.position


func _describe_pilot(pilot: Pilot, time: float) -> Dictionary:
	var minutes := maxf(time, 1.0) / 60.0
	var player := pilot.truck.player
	var weapons := {}
	for weapon in pilot.truck.weapons.weapons:
		weapons[Weapon.NAMES[weapon.type]] = weapon.level
	return {
		"vehiculo": int(player.vehicle.type), "dano_por_minuto": snappedf(pilot.lost / minutes, 0.1), "caidas": pilot.falls,
		"caido": snappedf(pilot.down_time / time, 0.001), "en_peligro": snappedf(pilot.low_health_time / time, 0.001),
		"poca_nafta": snappedf(pilot.low_fuel_time / time, 0.001), "sin_nafta": snappedf(pilot.no_fuel_time / time, 0.001),
		"nafta_por_minuto": snappedf(pilot.fuel_used / minutes, 0.1), "velocidad": snappedf(pilot.distance / maxf(time, 1.0), 0.1),
		"vida_maxima": player.max_health, "armas": weapons, "mejoras": pilot.choices,
	}


## Con qué arma nueva empieza cada uno. Se van turnando: así se compara cuánto ayuda cada una.
func _first_weapon(game_seed: int, slot: int) -> Weapon.Type:
	return (1 + (game_seed + slot * 3) % (Weapon.Type.size() - 1)) as Weapon.Type


func _choose_all(game: Game, game_seed: int) -> void:
	for pilot in _pilots:
		if pilot.truck.slot != game.my_slot and game._owed[pilot.truck.slot] > 0:
			var option := _pick(pilot, UpgradeManager.generate_options(pilot.truck.player, pilot.truck.weapons), game_seed)
			game.choose(pilot.truck.slot, option)
	if game.upgrade_menu.visible:
		var mine := _pick(_pilots[0], game.upgrade_menu._options, game_seed)
		game.upgrade_menu.hide()
		game.upgrade_menu.option_chosen.emit(mine)


func _pick(pilot: Pilot, options: Array[UpgradeOption], game_seed: int) -> UpgradeOption:
	var option := _choose(pilot, options)
	var first := _first_weapon(game_seed, pilot.truck.slot)
	if pilot.choices.is_empty() and pilot.truck.weapons.get_weapon(first) == null:
		option = UpgradeOption.new(UpgradeOption.Type.NEW_WEAPON, "", "", first)
	pilot.choices.append(_describe(option))
	return option


## El nombre de la mejora como sale en la tarjeta, sin repetir el arma cuando es común a todas.
func _describe(option: UpgradeOption) -> String:
	if option.type == UpgradeOption.Type.NEW_WEAPON:
		return "Arma: " + Weapon.NAMES[option.weapon_type]
	return option.title if option.is_special() or option.is_vehicle_upgrade() else option.title.get_slice(": ", 1)


## El que planea junta armas y especiales primero, y después potencia la que más pega.
func _choose(pilot: Pilot, options: Array[UpgradeOption]) -> UpgradeOption:
	if pilot.random.randf() > pilot.skill.plans:
		return options[pilot.random.randi() % options.size()]
	var truck := pilot.truck
	var best := options[0]
	var best_score := -INF
	for option in options:
		var score := pilot.random.randf()
		if option.type == UpgradeOption.Type.NEW_WEAPON or option.type == UpgradeOption.Type.WEAPON_EVOLUTION or option.is_special() or option.is_relic():
			score += 4.0
		elif option.type == UpgradeOption.Type.WEAPON_DAMAGE or option.type == UpgradeOption.Type.WEAPON_FIRE_RATE:
			score += 2.0 + truck.weapons.get_weapon(option.weapon_type).level * 0.4
		elif option.type == UpgradeOption.Type.VEHICLE_HEALTH:
			score += 3.0 if truck.player.level % 3 == 0 else 1.5
		if score > best_score:
			best_score = score
			best = option
	return best


## Mira cada tanto, decide, y la mano llega después. Distraído, sigue con lo que venía haciendo.
func _drive(game: Game, pilot: Pilot, time: float) -> void:
	var skill := pilot.skill
	if time >= pilot.next_look and time >= pilot.lapse_until:
		pilot.next_look = time + float(skill.period)
		if pilot.random.randf() < float(skill.lapses) / 60.0 * float(skill.period):
			pilot.lapse_until = time + float(skill.lapse_time) * pilot.random.randf_range(0.5, 1.5)
		if pilot.truck.player.alive:
			var delay := maxf(0.1, pilot.random.randfn(skill.delay, skill.delay_spread))
			pilot.queued.append([time + delay, _decide(game, pilot, time)])
	while not pilot.queued.is_empty() and pilot.queued[0][0] <= time:
		pilot.direction = pilot.queued.pop_front()[1]
	pilot.truck.direction = pilot.direction


## Anota los zombis de su pantalla: los más cercanos uno por uno, y los demás como un bulto.
func _look(game: Game, pilot: Pilot) -> void:
	var here := pilot.truck.player.position
	var view := Rect2(Game.camera_for(here), Game.VIEW_SIZE)
	var room := int(pilot.skill.attention)
	_seen_places.clear()
	_seen_speeds.clear()
	_seen_damage.clear()
	_seen_radius.clear()
	_seen_gaps.clear()
	_seen_soft.clear()
	_seen_tombs.clear()
	_bulk.fill(0.0)
	# Con «contra» también juega versiones viejas, que no lo tienen
	var player := pilot.truck.player
	var ram := 0.0
	if player.vehicle.type == Vehicle.Type.ARMORED and player.has_method(&"ram_damage"):
		ram = player.call(&"ram_damage") * game.enemies.health_scale()
	for enemy in game.enemies.enemies:
		if enemy.type == Enemy.Type.SUMMONER and enemy.get(&"is_open"):
			_seen_tombs.append(enemy.get(&"tombs"))
		var gap := here.distance_squared_to(enemy.position)
		if gap > HORIZON * HORIZON or not enemy.alive or not view.has_point(enemy.position):
			continue
		# Un jefe no se pierde de vista
		var rank := gap * (0.1 if enemy.is_boss else 1.0)
		var place := _seen_gaps.bsearch(rank)
		var is_soft := int(enemy.health <= ram and not enemy.is_boss and not enemy.is_elite and enemy.type != Enemy.Type.ARMORED)
		if place < room:
			_seen_gaps.insert(place, rank)
			_seen_places.insert(place, enemy.position)
			_seen_speeds.insert(place, enemy.position.direction_to(here) * enemy.speed)
			_seen_damage.insert(place, enemy.damage)
			_seen_radius.insert(place, enemy.size / 2.0)
			_seen_soft.insert(place, is_soft)
			if _seen_gaps.size() <= room:
				continue
			_to_bulk(here, _seen_places[room], _seen_damage[room] * (SOFT_BULK if _seen_soft[room] else 1.0))
			_seen_gaps.resize(room)
			_seen_places.resize(room)
			_seen_speeds.resize(room)
			_seen_damage.resize(room)
			_seen_radius.resize(room)
			_seen_soft.resize(room)
		else:
			_to_bulk(here, enemy.position, enemy.damage * (SOFT_BULK if is_soft else 1.0))


func _to_bulk(here: Vector2, place: Vector2, damage: float) -> void:
	var side := posmod(roundi((place - here).angle() / (PI / 4.0)), 8)
	_bulk[side] += damage * (1.0 - here.distance_to(place) / HORIZON)


## Prueba las ocho direcciones (y quedarse quieto) y elige la que deja en mejor lugar.
func _decide(game: Game, pilot: Pilot, time: float) -> Vector2:
	var player := pilot.truck.player
	var skill := pilot.skill
	var goal := _goal(game, pilot, time)
	var best := Vector2.ZERO
	var best_score := -INF
	var fear: float = skill.fear
	var care: float = skill.care
	var reads_warning: bool = pilot.random.randf() < skill.reads
	_look(game, pilot)
	var here := player.position
	var speed := player.current_speed()
	# Lo que manda hacer el jefe final apura más que juntar experiencia. Por su nombre, para poder jugar una versión vieja
	var pull := 0.008
	if reads_warning and game.enemies.boss != null and game.enemies.boss.has_method(&"goal_for"):
		var order: Vector2 = game.enemies.boss.call(&"goal_for", here)
		if order != Vector2.INF:
			goal = order
			pull = 0.024
	# Golpeado, busca más a quién aplastar
	var hunger := lerpf(RAM_WISH_HURT, RAM_WISH, player.health / player.max_health)
	for i in 9:
		var direction := Vector2.ZERO if i == 8 else Vector2.from_angle(i * PI / 4.0)
		var score: float = pilot.random.randf() * float(skill.noise)
		if i < 8:
			for j in _seen_soft.size():
				if _seen_soft[j] and here.direction_to(_seen_places[j]).dot(direction) > RAM_AIM:
					score += (1.0 - here.distance_to(_seen_places[j]) / HORIZON) * hunger
			score -= (_bulk[i] + 0.5 * (_bulk[(i + 1) % 8] + _bulk[(i + 7) % 8])) * care * 0.05
		for ahead in LOOK_AHEAD:
			var next := here + direction * speed * ahead
			score -= next.distance_to(goal) * pull
			var wall := minf(minf(next.x, Arena.size.x - next.x), minf(next.y, Arena.size.y - next.y))
			score -= maxf(0.0, float(skill.wall) - wall) * 0.012
			for j in _seen_places.size():
				if _seen_soft[j] and i < 8 and here.direction_to(_seen_places[j]).dot(direction) > RAM_AIM:
					continue
				var distance := next.distance_to(_seen_places[j] + _seen_speeds[j] * ahead) - _seen_radius[j]
				if distance < fear:
					var closeness := 1.0 - distance / fear
					score -= closeness * closeness * _seen_damage[j] * care
			if reads_warning:
				score -= _acid_danger(game.enemies, next, ahead) * 2.5
				score -= _lightning_danger(game.events, next) * 2.0
				if game.enemies.boss != null:
					score -= _boss_danger(game.enemies.boss, here, next, ahead) * 5.0
		if score > best_score:
			best_score = score
			best = direction.round() if i < 8 else direction
	if reads_warning:
		best = _dodge_leapers(game, here, best, speed)
	return best


## Si va derecho al círculo de un saltador o a lo que marcó un mini jefe, dobla.
func _dodge_leapers(game: Game, here: Vector2, way: Vector2, speed: float) -> Vector2:
	for enemy in game.enemies.enemies:
		if enemy is LeaperZombie and _leap_danger(enemy, here + way.normalized() * speed * LOOK_AHEAD[0]) > 0.0:
			var away: Vector2 = enemy.landing.direction_to(here)
			return Vector2(signf(snappedf(away.x, 0.8)), signf(snappedf(away.y, 0.8)))
	# Con «contra» también juega versiones viejas, que no tienen la lista
	var elites: Variant = game.enemies.get("elites")
	if elites == null:
		return way
	for elite: Enemy in elites:
		if elite.attack != null and elite.attack.threatens(here + way.normalized() * speed * LOOK_AHEAD[0], 25.0):
			for i in 8:
				var other := Vector2.from_angle(i * PI / 4.0).round()
				if not elite.attack.threatens(here + other.normalized() * speed * LOOK_AHEAD[0], 25.0):
					return other
	return way


## Los escupitajos que van a pasar por ahí, los charcos y las tumbas abiertas.
func _acid_danger(manager: EnemyManager, next: Vector2, ahead: float) -> float:
	var danger := 0.0
	for shot in manager._acid_shots:
		if next.distance_to(shot.position + shot.velocity * ahead) < 60.0:
			danger += 1.0
	# Con «contra» también juega versiones viejas, que no los tienen
	var bullets: Variant = manager.get("_bullets")
	if bullets != null:
		for bullet: EnemyBullet in bullets:
			if next.distance_to(bullet.position + bullet.velocity * ahead) < 45.0:
				danger += 0.6
	for enemy in manager.enemies:
		if enemy.type == Enemy.Type.HUNTER and enemy.attack.threatens(next, 20.0):
			danger += 0.5
	for puddle in manager._acid_puddles:
		if puddle.contains_point(next):
			danger += 0.8
	for center in _seen_tombs:
		if next.distance_to(center) < GameConfig.SUMMONER_RADIUS + 60.0:
			danger += 0.5
	return danger


## Los círculos donde va a caer un rayo y las franjas de los camiones.
func _lightning_danger(events: EventManager, next: Vector2) -> float:
	var danger := 0.0
	for strike in events._strikes:
		if int(strike.w) == EventManager.Strike.LIGHTNING and next.distance_to(Vector2(strike.x, strike.y)) < GameConfig.EVENT_STORM_RADIUS + 50.0:
			danger += 1.0
		elif EventManager.is_runaway(int(strike.w)) and absf((next - Vector2(strike.x, strike.y)).cross(EventManager.runaway_way(int(strike.w)))) < GameConfig.EVENT_RUNAWAY_WIDTH / 2.0 + 60.0:
			danger += 1.0
	return danger


## El círculo donde va a caer un saltador.
func _leap_danger(leaper: LeaperZombie, next: Vector2) -> float:
	return 1.0 if leaper.is_warning() and next.distance_to(leaper.landing) < leaper.leap_radius + 25.0 else 0.0


## Los ataques que el jefe está avisando: la franja de la embestida, el círculo del terremoto y las bombas.
func _boss_danger(boss: Boss, now: Vector2, next: Vector2, ahead: float) -> float:
	var danger := 0.0
	# Se pregunta por su nombre: así también se puede jugar una versión vieja, que no lo tiene
	if boss.has_method(&"threatens") and boss.call(&"threatens", next, ahead, 25.0):
		danger += 1.0
	# Con el semáforo en rojo, moverse es lo que lastima
	if next != now and boss.has_method(&"forbids_moving") and boss.call(&"forbids_moving", 0.1):
		danger += 3.0
	for blast in boss.blasts:
		if next.distance_to(blast.position) < blast.radius + 25.0:
			danger += 0.8
	if boss is BruiserBoss:
		var way: Vector2 = boss.charge_direction()
		if way != Vector2.ZERO and (now - boss.position).dot(way) > 0.0:
			danger += clampf(1.0 - absf((next - boss.position).cross(way)) / 150.0, 0.0, 1.0)
		if next.distance_to(boss.position) < boss.earthquake_radius() * 1.15:
			danger += 0.5
	elif boss is InfectorBoss:
		for pool in boss.pools:
			danger += 0.6 if next.distance_to(pool.position) < InfectorBoss.POOL_RADIUS + 25.0 else 0.0
		danger += _contagion_danger(boss, now, next)
		if next.distance_to(boss.position) < GameConfig.INFECTOR_DEATH_EXPLOSION_RADIUS:
			danger += 0.5
	elif boss is StalkerBoss:
		if boss.is_warning() and next.distance_to(boss.landing) < GameConfig.STALKER_LEAP_RADIUS + 25.0:
			danger += 1.0
	elif boss is ScrapperBoss:
		for shot in boss.shots:
			# Lo que quedó clavado no lastima. Por su nombre, como arriba
			if shot.get(&"landed") == true:
				continue
			# Lo más cerca que va a pasar de ahí, si todavía viene
			var gap: Vector2 = next - shot.position
			var way: Vector2 = shot.velocity.normalized()
			if gap.dot(way) > 0.0 and gap.dot(way) < 260.0:
				danger += 0.7 * clampf(1.0 - absf(gap.cross(way)) / 75.0, 0.0, 1.0)
	return danger


## Con el parásito cerca: el que lo lleva se aparta de los demás, y los demás de él. Por su nombre, como arriba.
func _contagion_danger(boss: InfectorBoss, now: Vector2, next: Vector2) -> float:
	if not boss.has_method(&"is_carrier"):
		return 0.0
	var danger := 0.0
	for i in boss.prey.size():
		var mate := boss.prey[i]
		if mate.position.distance_to(now) < 1.0:
			continue
		for j in boss.prey.size():
			# Alguno de los dos lo lleva
			if boss.prey[j].position.distance_to(now) < 1.0 and mate.alive and boss.call(&"is_carrier", i) != boss.call(&"is_carrier", j) \
					and next.distance_to(mate.position) < CONTAGION_FEAR:
				danger += 1.0
	return danger


## Lo que más necesita: levantar a un compañero, chatarra si está golpeado, combustible si le queda poco, y si no la
## experiencia más cercana. Salvo lo que marca una flecha en el tablero, solo cuenta lo que se ve en su pantalla.
func _goal(game: Game, pilot: Pilot, time: float) -> Vector2:
	var player := pilot.truck.player
	var here := player.position
	var view := Rect2(Game.camera_for(here), Game.VIEW_SIZE)
	for mate in game.trucks:
		if mate.player.alive:
			continue
		if time >= pilot.next_help:
			pilot.next_help = time + HELP_TIME
			pilot.helping = pilot.random.randf() < pilot.skill.helps
		if pilot.helping and player.health > player.max_health * 0.25:
			return mate.player.position
	if player.health < player.max_health * 0.65:
		var scrap := _closest_scrap(game.loot, here, view)
		if scrap != Vector2.INF:
			return scrap
	var station := game.loot.best_station(here)
	if station != null:
		var is_filling := station.is_built() and player.fuel < player.max_fuel * 0.9 and here.distance_to(station.position) < GameConfig.STATION_REACH
		if player.fuel < player.max_fuel * 0.4 or is_filling:
			return station.position
	var mission := game.missions.current
	if mission != null and mission.has_place() and pilot.skill.plans > 0.4:
		return mission.place
	var best := Vector2.INF
	var best_gap := INF
	for orb in game.loot.orbs:
		var gap := here.distance_squared_to(orb.position)
		if gap < best_gap and view.has_point(orb.position):
			best = orb.position
			best_gap = gap
	if best != Vector2.INF:
		return best
	if here.distance_to(pilot.wander) < 200.0:
		pilot.wander = Vector2(pilot.random.randf_range(0.2, 0.8) * Arena.size.x, pilot.random.randf_range(0.27, 0.73) * Arena.size.y)
	return pilot.wander


## La chatarra de su pantalla, o la de los suministros, que tiene flecha.
func _closest_scrap(loot: LootManager, here: Vector2, view: Rect2) -> Vector2:
	var best := Vector2.INF
	for center in loot.scrap:
		if view.has_point(center) and (best == Vector2.INF or here.distance_squared_to(center) < here.distance_squared_to(best)):
			best = center
	return best


## Un arma sola contra una horda que no se termina, mientras la camioneta da vueltas. Mide el daño que de verdad saca vida
## (sin contar lo que sobra de cada golpe) y cuánto le pegan mientras tanto. `job`: arma, etapa (de STAGES), semilla y, si no
## es la horda de siempre, como: "escapando" (recorre el mapa y la horda queda atrás) o "jefe" (uno solo, que no se muere).
func _measure_horde(job: Dictionary) -> Dictionary:
	var stage := STAGES[int(job.etapa)]
	var random := RandomNumberGenerator.new()
	random.seed = int(job.semilla)
	seed(int(job.semilla))
	Arena.fit(1)
	var game: Game = preload("res://scenes/game.tscn").instantiate()
	add_child(game)
	game.set_process(false)
	game.world.hide()
	game.hud.hide()
	game.enemies.effects = null
	game.enemies.loot = null
	game.enemies.spawn_enabled = false
	game.enemies.current_wave = stage.y
	game.events._wait = INF
	game.missions._wait = INF
	var truck := game.trucks[0]
	truck.weapons.effects = null
	truck.gear.effects = null
	truck.player.max_health = 1e9
	truck.player.health = 1e9
	var way_of: String = job.get("como", "")
	var weapon := _build(int(job.arma) as Weapon.Type, stage.x, int(job.etapa))
	truck.weapons.weapons = [weapon]
	var horde: Array[Enemy] = []
	var dealt := 0.0
	var kills := 0
	var frames := roundi(HORDE_TIME / DT)
	for frame in frames:
		for i in range(horde.size() - 1, -1, -1):
			if not is_instance_valid(horde[i]) or not horde[i].alive:
				horde.remove_at(i)
				kills += 1
		while horde.size() < (1 if way_of == "jefe" else HORDE_SIZE):
			var enemy: Enemy = BruiserBoss.new(Vector2.ZERO) if way_of == "jefe" else game.enemies.create(game.enemies.random_type(stage.y), Vector2.ZERO)
			enemy.position = enemy.clamped_to_world(truck.player.position + Vector2.from_angle(random.randf() * TAU) * HORDE_REACH)
			if way_of == "jefe":
				enemy.toughen(1000.0, 1.0)
			game.enemies.add_enemy(enemy)
			horde.append(enemy)
			dealt += enemy.max_health
		truck.player.fuel = truck.player.max_fuel
		# Un paseo con forma de ocho, como quien esquiva
		var way := Vector2.from_angle(sin(frame * DT * 0.5) * PI * 1.2 + frame * DT * 0.6)
		if way_of == "escapando":
			# Una vuelta larga al mapa: lo que persigue va atrás y lo que aparece adelante se cruza
			var ahead := ((truck.player.position - Arena.size / 2.0) / Arena.size).angle() + 0.5
			way = truck.player.position.direction_to(Arena.size * (Vector2.from_angle(ahead) * 0.33 + Vector2(0.5, 0.5)))
		game.step(DT, way)
		if frame % 600 == 0:
			await get_tree().process_frame
	for enemy in horde:
		if is_instance_valid(enemy) and enemy.alive:
			dealt -= enemy.health
	var result := {"arma": Weapon.NAMES[weapon.type], "etapa": int(job.etapa), "dano": snappedf(dealt / HORDE_TIME, 0.1),
			"bajas": snappedf(kills / HORDE_TIME * 60.0, 0.1), "golpes": snappedf((1e9 - truck.player.health) / HORDE_TIME, 0.01)}
	game.queue_free()
	await get_tree().process_frame
	return result


## El arma con esa cantidad de mejoras comunes, repartidas en ronda entre las que le salen.
func _build(type: Weapon.Type, upgrades: int, stage: int) -> Weapon:
	var weapon := Weapon.create(type)
	weapon.special = stage > 0
	for i in upgrades:
		var options := UpgradeManager._weapon_options(weapon)
		UpgradeManager._upgrade_weapon(options[i % options.size()].type, weapon)
	weapon.level = 1 + upgrades + int(stage > 0)
	if stage > 1:
		weapon.evolve()
	return weapon


## Daño por segundo de cada arma sin mejoras, contra blancos quietos a mitad del alcance.
func _measure_weapons() -> Dictionary:
	var result := {}
	for type: Weapon.Type in Weapon.Type.values():
		var measured: Array[float] = []
		for count: int in [1, GROUP.size()]:
			var manager := WeaponManager.new()
			manager.weapons = [Weapon.create(type)]
			var origin := Arena.size / 2.0
			var enemies: Array[Enemy] = []
			for i in count:
				var enemy := FastZombie.new(Vector2.ZERO)
				enemy.position = origin + Vector2(manager.weapons[0].attack_range * 0.55, 0) + GROUP[i]
				enemy.health = 1e9
				enemies.append(enemy)
			for i in roundi(RANGE_TIME / DT):
				manager.step(DT, origin, enemies)
			var dealt := 0.0
			for enemy in enemies:
				dealt += 1e9 - enemy.health
				enemy.free()
			manager.free()
			measured.append(snappedf(dealt / RANGE_TIME, 0.1))
		result[Weapon.NAMES[type]] = measured
	return {"tiro": result}
