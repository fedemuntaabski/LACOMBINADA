class_name MissionManager
extends Node2D
## Da las misiones de a una, las controla y dibuja la zona en el piso. El premio lo reparte quien escuche `finished`.

signal started(mission: Mission)
signal finished(mission: Mission, success: bool)

const AMBER := Color(0.92, 0.64, 0.22)
## Tramos de la franja del borde, la mitad ámbar y la mitad oscuros.
const STRIPES := 32
const PLACE_TRIES := 16
const TARGET_COLOR := Color(1.0, 0.32, 0.2)
## A qué distancia del lugar al que corre el marcado elige otro.
const ERRAND_REACH := 60.0
## Qué tan rápido alcanza el aro de un invitado al marcado (partes por segundo).
const PLACE_BLEND := 9.0

## En la computadora de un invitado: no decide nada, muestra lo que cuenta el anfitrión.
var mirrored := false
## Hay un evento o un jefe: la próxima misión espera, y arranca después de un respiro.
var is_held := false
var players: Array[Player] = []
var enemies: EnemyManager
## La oleada actual: de ella depende cuánto se pide.
var wave := 1
## La misión en curso, o null entre una y otra.
var current: Mission

var _random := RandomNumberGenerator.new()
var _wait := GameConfig.MISSION_FIRST_WAIT
var _last_kind := -1
var _last_reward := -1
## El zombi que hay que cazar.
var _target: Enemy
## Dónde está el lugar según el anfitrión.
var _mirror_place := Vector2.ZERO
var _age := 0.0


func set_seed(value: int) -> void:
	_random.seed = value


func step(delta: float) -> void:
	if current == null:
		if is_held:
			_wait = maxf(_wait, GameConfig.CALM_TIME)
		elif not mirrored:
			_wait -= delta
			if _wait <= 0.0:
				start(_pick_kind())
		return
	_age += delta
	current.time_left = maxf(0.0, current.time_left - delta)
	if current.has_place():
		queue_redraw()
	if mirrored:
		# El marcado se mueve todo el tiempo: el aro lo sigue de a poco
		current.place = current.place.lerp(_mirror_place, minf(1.0, PLACE_BLEND * delta)) if current.kind == Mission.Kind.TARGET else _mirror_place
		return
	if current.kind == Mission.Kind.ROUTE:
		_step_route()
	elif current.kind == Mission.Kind.TARGET:
		_step_target()
	if current.kind == Mission.Kind.SURVIVE or (current.kind == Mission.Kind.ZONE and _is_zone_held()):
		current.progress += delta
	if current.is_done():
		_finish(true)
	elif current.time_left <= 0.0:
		_finish(false)


## Empieza una misión de ese tipo. Sirve también para probarlas.
func start(kind: Mission.Kind) -> void:
	var mission := Mission.new()
	mission.kind = kind
	mission.goal = _goal_for(kind)
	mission.time_left = GameConfig.MISSION_TIME
	var reward := _random.randi_range(0, Mission.Reward.size() - 1)
	if reward == _last_reward:
		reward = (reward + 1) % Mission.Reward.size()
	_last_reward = reward
	mission.reward = reward as Mission.Reward
	if mission.has_place():
		mission.place = _pick_place()
	if kind == Mission.Kind.TARGET:
		_release_target(mission.place)
	_begin(mission)


## Un pesado que no persigue a nadie: corre de una punta a la otra.
func _release_target(center: Vector2) -> void:
	if enemies == null:
		return
	_target = enemies.create(Enemy.Type.SLOW, center)
	_target.position = center
	_target.toughen(GameConfig.MISSION_TARGET_HEALTH, GameConfig.MISSION_TARGET_SPEED)
	_target.errand = _pick_place()
	enemies.add_enemy(_target)


func _step_route() -> void:
	for player in players:
		if player.alive and player.position.distance_to(current.place) <= GameConfig.MISSION_ROUTE_RADIUS:
			current.progress += 1.0
			if not current.is_done():
				current.place = _pick_place()
			return


func _step_target() -> void:
	if not is_instance_valid(_target) or not _target.alive:
		current.progress = current.goal
		return
	current.place = _target.position
	if _target.position.distance_to(_target.errand) < ERRAND_REACH:
		_target.errand = _pick_place()


func on_kill(_type: int, is_heavy: bool) -> void:
	_advance(Mission.Kind.KILLS)
	if is_heavy:
		_advance(Mission.Kind.HUNT)


## Un golpe a cualquier camioneta vuelve a cero la cuenta de aguantar.
func on_hurt() -> void:
	if not mirrored and current != null and current.kind == Mission.Kind.SURVIVE:
		current.progress = 0.0


func on_orb() -> void:
	_advance(Mission.Kind.COLLECT)


func mirror_start(kind: int, goal: float, place: Vector2, seconds: float, reward: int) -> void:
	var mission := Mission.new()
	mission.kind = kind as Mission.Kind
	mission.goal = goal
	mission.place = place
	mission.time_left = seconds
	mission.reward = reward as Mission.Reward
	_mirror_place = place
	_begin(mission)


func mirror_progress(value: float, time_left: float, place: Vector2) -> void:
	if current != null:
		current.progress = value
		current.time_left = time_left
		_mirror_place = place


func mirror_finish(success: bool) -> void:
	if current != null:
		_finish(success)


func _begin(mission: Mission) -> void:
	current = mission
	_last_kind = mission.kind
	_age = 0.0
	queue_redraw()
	started.emit(mission)


## Se cierra en el próximo `step`, no en medio de una muerte.
func _advance(kind: Mission.Kind) -> void:
	if not mirrored and current != null and current.kind == kind:
		current.progress = minf(current.progress + 1.0, current.goal)


func _finish(success: bool) -> void:
	var mission := current
	current = null
	# El marcado que se escapó vuelve a ser uno más
	if is_instance_valid(_target):
		_target.errand = Vector2.INF
	_target = null
	_wait = GameConfig.MISSION_WAIT + _random.randf() * GameConfig.MISSION_WAIT_EXTRA
	queue_redraw()
	finished.emit(mission, success)


## Cualquiera menos la anterior. Los pesados se piden recién cuando ya aparecen.
func _pick_kind() -> Mission.Kind:
	var kind := _random.randi_range(0, Mission.Kind.size() - 1)
	while kind == _last_kind or (kind == Mission.Kind.HUNT and wave < GameConfig.MISSION_HUNT_WAVE):
		kind = (kind + 1) % Mission.Kind.size()
	return kind as Mission.Kind


func _goal_for(kind: Mission.Kind) -> float:
	var waves := maxi(wave, 1) - 1
	var crew := 1.0 + GameConfig.MISSION_CREW_GROWTH * maxi(players.size() - 1, 0)
	match kind:
		Mission.Kind.KILLS:
			return roundf((GameConfig.MISSION_KILLS + GameConfig.MISSION_KILLS_PER_WAVE * waves) * crew)
		Mission.Kind.HUNT:
			return roundf((GameConfig.MISSION_HUNT + GameConfig.MISSION_HUNT_PER_WAVE * waves) * crew)
		Mission.Kind.COLLECT:
			return roundf((GameConfig.MISSION_ORBS + GameConfig.MISSION_ORBS_PER_WAVE * waves) * crew)
		Mission.Kind.SURVIVE:
			return minf(GameConfig.MISSION_SURVIVE + waves, GameConfig.MISSION_HOLD_MAX)
		Mission.Kind.ROUTE:
			return floorf(GameConfig.MISSION_ROUTE + GameConfig.MISSION_ROUTE_PER_WAVE * waves)
		Mission.Kind.TARGET:
			return 1.0
	return minf(GameConfig.MISSION_ZONE_HOLD + waves, GameConfig.MISSION_HOLD_MAX)


## Un lugar ni encima ni en la otra punta de la primera camioneta en pie.
func _pick_place() -> Vector2:
	var origin := Arena.size / 2.0
	for player in players:
		if player.alive:
			origin = player.position
			break
	var margin := Vector2.ONE * GameConfig.MISSION_ZONE_MARGIN
	var far := Arena.size - margin
	var best := Arena.size / 2.0
	var best_error := INF
	for i in PLACE_TRIES:
		var place := Vector2(_random.randf_range(margin.x, far.x), _random.randf_range(margin.y, far.y))
		var distance := origin.distance_to(place)
		var error := absf(distance - clampf(distance, GameConfig.MISSION_ZONE_NEAR, GameConfig.MISSION_ZONE_FAR))
		if error < best_error:
			best = place
			best_error = error
		if error == 0.0:
			break
	return best


func _is_zone_held() -> bool:
	for player in players:
		if player.alive and player.position.distance_to(current.place) <= GameConfig.MISSION_ZONE_RADIUS:
			return true
	return false


func _draw() -> void:
	if current == null or not current.has_place():
		return
	var center := current.place
	var pulse := 0.5 + 0.5 * sin(_age * 3.0)
	match current.kind:
		Mission.Kind.TARGET:
			draw_arc(center, 44.0 + 5.0 * pulse, 0.0, TAU, 32, Color(TARGET_COLOR, 0.9), 4.0)
			for i in 4:
				var way := Vector2.from_angle(i * PI / 2.0 + _age)
				draw_line(center + way * 40.0, center + way * 62.0, TARGET_COLOR, 5.0)
			return
		Mission.Kind.ZONE:
			# Lo ganado crece desde el centro
			DrawUtil.disc(self, center, GameConfig.MISSION_ZONE_RADIUS * sqrt(current.ratio()), Color(AMBER, 0.12))
	var radius := GameConfig.MISSION_ZONE_RADIUS if current.kind == Mission.Kind.ZONE else GameConfig.MISSION_ROUTE_RADIUS
	DrawUtil.disc(self, center, radius, Color(AMBER, 0.08 + 0.05 * pulse))
	var arc := TAU / STRIPES
	for i in STRIPES:
		var color := Color(AMBER, 0.6 + 0.25 * pulse) if i % 2 == 0 else Color(0.08, 0.07, 0.06, 0.55)
		draw_arc(center, radius - 5.0, i * arc, (i + 1) * arc, 5, color, 10.0)
	draw_arc(center, radius - 18.0 - 6.0 * pulse, 0.0, TAU, 48, Color(AMBER, 0.3), 2.0)
