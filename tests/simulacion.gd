extends Node
## Juega partidas solo, sin dibujar, para medir el balance. Se usa desde: python herramientas/balance simular
##
## Corre el juego de verdad; lo único inventado es quien maneja. Hay tres conductores, de distinta habilidad:
## sirven para comparar un balance con otro, no para saber hasta dónde llega una persona.

const DT := 1.0 / 60.0
const MAX_TIME := 1500.0
## - reaction: cada cuántos cuadros decide hacia dónde ir (los reflejos).
## - noise: cuánto duda entre un camino y otro.
## - fear, care: desde qué distancia esquiva un zombi y cuánto le importa.
## - wall: cuánto se despega de los bordes para no quedar encerrado.
## - reads: qué parte de lo que le tiran (avisos de los jefes, ácido) alcanza a ver.
## - plans: elige las mejoras pensando, en vez de al azar.
const DRIVERS := {
	"novato": {"reaction": 18, "noise": 2.0, "fear": 130.0, "care": 0.22, "wall": 230.0, "reads": 0.25, "plans": false},
	"normal": {"reaction": 9, "noise": 0.5, "fear": 110.0, "care": 0.6, "wall": 120.0, "reads": 0.75, "plans": false},
	"experto": {"reaction": 5, "noise": 0.1, "fear": 110.0, "care": 1.2, "wall": 120.0, "reads": 1.0, "plans": true},
}
## Hasta dónde se imagina que sigue derecho, en segundos.
const LOOK_AHEAD: Array[float] = [0.35, 0.8]
## Blancos inmóviles del campo de tiro: uno solo, o cinco amontonados.
const RANGE_TIME := 24.0
const GROUP: Array[Vector2] = [Vector2.ZERO, Vector2(34, 20), Vector2(-30, 26), Vector2(26, -32), Vector2(-34, -24)]

var _driver: Dictionary = DRIVERS["normal"]
var _random := RandomNumberGenerator.new()
## Hacia dónde pasea cada camioneta cuando no hay nada que juntar.
var _wander := PackedVector2Array()


func _ready() -> void:
	Settings.music_volume = 0.0
	var args := OS.get_cmdline_user_args()
	if args[0] == "tiro":
		_report(_measure_weapons())
	else:
		_driver = DRIVERS[args[2]]
		var crew := int(args[3]) if args.size() > 3 else 1
		var vehicle := int(args[4]) as Vehicle.Type if args.size() > 4 else Vehicle.Type.PICKUP
		for i in int(args[1]):
			_report(await _play(int(args[0]) + i, crew, vehicle))
	get_tree().quit()


func _report(data: Dictionary) -> void:
	print("RESULTADO " + JSON.stringify(data))


## Con más de una camioneta, a todas las maneja el mismo tipo de conductor.
func _play(game_seed: int, crew: int, vehicle: Vehicle.Type) -> Dictionary:
	seed(game_seed)
	_random.seed = game_seed
	Arena.fit(crew)
	_wander.resize(crew)
	_wander.fill(Arena.size / 2.0)
	var game: Game = preload("res://scenes/game.tscn").instantiate()
	game.crew.assign(range(crew))
	game.vehicles.fill(vehicle)
	add_child(game)
	game.set_process(false)
	game.enemies._random.seed = game_seed
	game.missions.set_seed(game_seed)
	game.events.set_seed(game_seed)
	game.events.effects = null
	game.enemies.effects = null
	for truck in game.trucks:
		truck.weapons.effects = null
		truck.gear.effects = null
	var first_weapon: Weapon.Type = 1 + game_seed % (Weapon.Type.size() - 1) as Weapon.Type
	var time := 0.0
	var no_fuel_time := 0.0
	var low_fuel_time := 0.0
	var crowd := 0
	var wave_starts: Array[float] = []
	var levels: Array[int] = []
	var choices: Array[String] = []
	## Cuánto duró cada jefe y cuánto blindaje sacó cada cosa.
	var bosses := {}
	var last_boss := 0
	var wounds := {}
	for truck in game.trucks:
		truck.player.hurt.connect(func(amount: float, source: StringName) -> void: wounds[source] = wounds.get(source, 0.0) + amount)
	var direction := Vector2.ZERO
	var frame := 0
	while not game.is_over() and time < MAX_TIME:
		if game.upgrade_menu.visible:
			for truck in game.trucks:
				if truck.slot != game.my_slot:
					game.choose(truck.slot, _choose(truck, UpgradeManager.generate_options(truck.player, truck.weapons)))
			var option := _choose(game.trucks[0], game.upgrade_menu._options)
			if choices.is_empty():
				# La primera mejora es siempre un arma, y se van turnando: así se compara cuánto ayuda cada una
				option = UpgradeOption.new(UpgradeOption.Type.NEW_WEAPON, "", "", first_weapon)
			choices.append(_describe(option))
			game.upgrade_menu.hide()
			game.upgrade_menu.option_chosen.emit(option)
			continue
		if frame % _driver.reaction == 0:
			direction = _decide(game, game.trucks[0])
			for truck in game.trucks:
				if truck.slot != game.my_slot:
					truck.direction = _decide(game, truck)
		game.step(DT, direction)
		if game.enemies.current_wave > wave_starts.size():
			wave_starts.append(snappedf(time, 0.1))
			levels.append(game.player.level)
		time += DT
		crowd += game.enemies.enemies.size()
		if game.enemies.boss != null:
			last_boss = game.enemies.current_wave
			bosses[last_boss] = bosses.get(last_boss, 0.0) + DT
		no_fuel_time += DT if not game.player.has_fuel() else 0.0
		low_fuel_time += DT if game.player.fuel < game.player.max_fuel * 0.2 else 0.0
		frame += 1
		if frame % 600 == 0:
			await get_tree().process_frame  # suelta los enemigos muertos
	var result := {
		"semilla": game_seed, "oleada": game.enemies.current_wave, "tiempo": roundi(time), "nivel": game.player.level,
		"bajas": game.enemies.total_kills, "a_la_vez": crowd / maxi(1, frame), "punteria": snappedf(game.weapons.accuracy(), 0.1),
		"sin_combustible": roundi(no_fuel_time), "poco_combustible": roundi(low_fuel_time), "inicios": wave_starts, "niveles": levels,
		"jefes": bosses, "jefe_vivo": last_boss if game.enemies.boss != null or (last_boss == GameConfig.FINAL_WAVE and not game.is_won) else 0, "heridas": wounds,
		"primera_arma": Weapon.NAMES[first_weapon], "mejoras": choices, "sobrevivio": not game.is_lost(), "gano": game.is_won,
	}
	game.queue_free()
	await get_tree().process_frame
	return result


## El nombre de la mejora como sale en la tarjeta, sin repetir el arma cuando es común a todas.
func _describe(option: UpgradeOption) -> String:
	if option.type == UpgradeOption.Type.NEW_WEAPON:
		return "Arma: " + Weapon.NAMES[option.weapon_type]
	return option.title if option.is_special() or option.is_vehicle_upgrade() else option.title.get_slice(": ", 1)


## El que planea junta armas y especiales primero, y después potencia la que más pega.
func _choose(truck: Truck, options: Array[UpgradeOption]) -> UpgradeOption:
	if not _driver.plans:
		return options[_random.randi() % options.size()]
	var best := options[0]
	var best_score := -INF
	for option in options:
		var score := _random.randf()
		if option.type == UpgradeOption.Type.NEW_WEAPON or option.type == UpgradeOption.Type.WEAPON_EVOLUTION or option.is_special():
			score += 4.0
		elif option.type == UpgradeOption.Type.WEAPON_DAMAGE or option.type == UpgradeOption.Type.WEAPON_FIRE_RATE:
			score += 2.0 + truck.weapons.get_weapon(option.weapon_type).level * 0.4
		elif option.type == UpgradeOption.Type.VEHICLE_HEALTH:
			score += 3.0 if truck.player.level % 3 == 0 else 1.5
		if score > best_score:
			best_score = score
			best = option
	return best


## Prueba las ocho direcciones (y quedarse quieto) y elige la que deja en mejor lugar.
func _decide(game: Game, truck: Truck) -> Vector2:
	var player := truck.player
	var goal := _goal(game, truck)
	var best := Vector2.ZERO
	var best_score := -INF
	var fear: float = _driver.fear
	var care: float = _driver.care
	var reads_warning: bool = _random.randf() < _driver.reads
	for i in 9:
		var direction := Vector2.ZERO if i == 8 else Vector2.from_angle(i * PI / 4.0).round()
		var score: float = _random.randf() * _driver.noise
		for ahead in LOOK_AHEAD:
			var next := player.position + direction.normalized() * player.speed * ahead
			score -= next.distance_to(goal) * 0.008
			var wall := minf(minf(next.x, Arena.size.x - next.x), minf(next.y, Arena.size.y - next.y))
			score -= maxf(0.0, _driver.wall - wall) * 0.012
			if reads_warning:
				score -= _acid_danger(game.enemies, next, ahead) * 2.5
				score -= _lightning_danger(game.events, next) * 2.0
			for enemy in game.enemies.enemies:
				var step := minf(enemy.speed * ahead, enemy.position.distance_to(player.position))
				var distance := next.distance_to(enemy.position + enemy.position.direction_to(player.position) * step) - enemy.size / 2.0
				if distance < fear:
					score -= (1.0 - distance / fear) ** 2 * enemy.damage * care
				if enemy is LeaperZombie and reads_warning:
					score -= _leap_danger(enemy, next) * 4.0
				if enemy.is_boss and reads_warning:
					score -= _boss_danger(enemy, player.position, next) * 5.0
		if score > best_score:
			best_score = score
			best = direction
	return best


## Los escupitajos que van a pasar por ahí y los charcos.
func _acid_danger(manager: EnemyManager, next: Vector2, ahead: float) -> float:
	var danger := 0.0
	for shot in manager._acid_shots:
		if next.distance_to(shot.position + shot.velocity * ahead) < 60.0:
			danger += 1.0
	for puddle in manager._acid_puddles:
		if puddle.contains_point(next):
			danger += 0.8
	return danger


## Los círculos donde va a caer un rayo.
func _lightning_danger(events: EventManager, next: Vector2) -> float:
	var danger := 0.0
	for strike in events._strikes:
		if int(strike.w) == EventManager.Strike.LIGHTNING and next.distance_to(Vector2(strike.x, strike.y)) < GameConfig.EVENT_STORM_RADIUS + 50.0:
			danger += 1.0
	return danger


## El círculo donde va a caer un saltador.
func _leap_danger(leaper: LeaperZombie, next: Vector2) -> float:
	return 1.0 if leaper.is_warning() and next.distance_to(leaper.landing) < leaper.leap_radius + 25.0 else 0.0


## Los ataques que el jefe está avisando: la franja de la embestida, el círculo del terremoto y las bombas.
func _boss_danger(boss: Boss, now: Vector2, next: Vector2) -> float:
	var danger := 0.0
	for blast in boss.blasts:
		var distance := next.distance_to(blast.position)
		if distance < blast.radius + 25.0 and distance > blast.inner - 25.0:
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
		if next.distance_to(boss.position) < GameConfig.INFECTOR_DEATH_EXPLOSION_RADIUS:
			danger += 0.5
	elif boss is StalkerBoss:
		if boss.is_warning() and next.distance_to(boss.landing) < GameConfig.STALKER_LEAP_RADIUS + 25.0:
			danger += 1.0
	elif boss is ScrapperBoss:
		for shot in boss.shots:
			# Lo más cerca que va a pasar de ahí, si todavía viene
			var gap: Vector2 = next - shot.position
			var way: Vector2 = shot.velocity.normalized()
			if gap.dot(way) > 0.0 and gap.dot(way) < 260.0:
				danger += 0.7 * clampf(1.0 - absf(gap.cross(way)) / 75.0, 0.0, 1.0)
	return danger


## Lo que más necesita: chatarra si está golpeado, combustible si le queda poco, y si no la experiencia más cercana.
func _goal(game: Game, truck: Truck) -> Vector2:
	var player := truck.player
	for mate in game.trucks:
		if not mate.player.alive and player.health > player.max_health * 0.3:
			return mate.player.position
	if player.health < player.max_health * 0.65 and not game.loot.scrap.is_empty():
		return _closest(game.loot.scrap, player.position)
	var station := game.loot.best_station(player.position)
	if station != null:
		var is_filling := station.is_built() and player.fuel < player.max_fuel * 0.9 \
				and player.position.distance_to(station.position) < GameConfig.STATION_REACH
		if player.fuel < player.max_fuel * 0.45 or is_filling:
			return station.position
	var mission := game.missions.current
	if mission != null and mission.has_place() and _driver.plans:
		return mission.place
	var orbs: Array[Vector2] = []
	for orb in game.loot.orbs:
		orbs.append(orb.position)
	if not orbs.is_empty():
		return _closest(orbs, player.position)
	if player.position.distance_to(_wander[truck.slot]) < 200.0:
		_wander[truck.slot] = Vector2(_random.randf_range(0.2, 0.8) * Arena.size.x, _random.randf_range(0.27, 0.73) * Arena.size.y)
	return _wander[truck.slot]


func _closest(points: Array[Vector2], center: Vector2) -> Vector2:
	var best := points[0]
	for point in points:
		if center.distance_squared_to(point) < center.distance_squared_to(best):
			best = point
	return best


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
