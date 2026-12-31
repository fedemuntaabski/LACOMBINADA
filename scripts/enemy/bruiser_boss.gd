class_name BruiserBoss
extends Boss
## El Aplastador: fuerza bruta contra el terreno. Salta y parte el piso con grietas que corren hacia cada camioneta y quedan
## abiertas un rato: separan al equipo y obligan a buscar por dónde pasar. Al que está más lejos le tira un auto abandonado,
## que cae, sigue dando vuelcos y aplasta también a los zombis. Y embiste; furioso, varias veces seguidas, a uno y a otro.
## Transformado, muestra en el piso un recorrido entero y lo corre rebotando en los bordes.
## Desde la segunda vez parte el piso en más pedazos, tira dos autos y la embestida deja quiebres que revientan.

enum State { WALKING, AIMING, CHARGING, EARTHQUAKE, COOLDOWN, LIFTING }

## Una grieta que sale de sus pies.
class Rift:
	var points := PackedVector2Array()
	## Segundos desde que se empezó a marcar.
	var time := 0.0
	## Hasta qué punto se abrió ya; -1 si todavía avisa.
	var opened := -1

## Un auto que voló de sus manos: sube, cae y sigue dando vuelcos.
class Car:
	var from: Vector2
	var landing: Vector2
	var way: Vector2
	var time := 0.0
	var has_landed := false

## Cuánto está en el aire al saltar, y cuánto dura todo.
const SLAM_TIME := 0.8
const EARTHQUAKE_TIME := 0.95
## Cuánto salta antes de caer y partir el piso, y cuánto duran las grietas.
const JUMP := 70.0
const CRACKS_TIME := 5.0
const DUST_TIME := 0.035
## Un momento antes de salir deja de corregir la puntería: ahí hay que esquivarlo.
const LOCK_TIME := 0.35
## Queda atontado si se lleva puesto el borde del mapa, o al terminar la corrida que rebota.
const CRASH_TIME := 1.0
## Entre un quiebre y el siguiente de una grieta, y cuánto se tuerce para los costados.
const RIFT_STEP := 46.0
const RIFT_BEND := 15.0
## Cómo viaja un auto: el número es la distancia, de a tantos píxeles. El cero es una grieta.
const RIFT := 0
const REACH_STEP := 4.0
## Cuánto sube un auto, y en cuánto se lo pone sobre la cabeza.
const CAR_HEIGHT := 190.0
const LIFT_TIME := 0.35
const CAR_SIZE := Vector2(62, 152)
const CAR_COLOR := Color(0.86, 0.72, 0.6)
## Todo lo suyo es de tierra y brasa.
const EARTH := Color(1.0, 0.5, 0.1)
const PIT := Color(0.07, 0.04, 0.03)

var state := State.WALKING

var rifts: Array[Rift] = []
var cars: Array[Car] = []

var _earthquake_cooldown := 1.0
var _charge_cooldown := 3.0
var _throw_cooldown := 5.0
## Lo que camina entre un ataque y otro.
var _breather := 0.0
var _charges_left := 0
var _throws_left := 0
## A quién le toca: va rotando entre las camionetas.
var _turn := 0
## A qué distancia va a caer el auto que levantó.
var _reach := 0.0
var _state_timer := 0.0
var _charge_direction := Vector2.ZERO
var _cracks_center := Vector2.ZERO
var _cracks_timer := 0.0
var _dust_timer := 0.0
## Cuánto recorrió desde la última grieta.
var _crack_distance := 0.0
## La corrida que rebota: dónde dobla, por qué tramo va y hacia dónde.
var _route := PackedVector2Array()
var _leg := 0
var _route_way := Vector2.ZERO


func _init(corner: Vector2, scales := Vector3.ONE) -> void:
	type = Type.BOSS_BRUISER
	is_boss = true
	max_health = GameConfig.BRUISER_BOSS_HEALTH
	speed = GameConfig.BRUISER_BOSS_SPEED
	size = GameConfig.BRUISER_BOSS_SIZE
	damage = GameConfig.BRUISER_BOSS_CONTACT_DAMAGE
	xp = GameConfig.XP_BRUISER_BOSS
	xp_rarity = XPOrb.Rarity.UNIQUE
	figure = Figure.bruiser
	marks_ground = true
	_last_skin = Color(1.9, 0.78, 0.42)
	_aura = Color(1.0, 0.42, 0.08)
	_strength = scales.z
	_spawn(corner, scales)
	_open_air()


func step(delta: float, player_position: Vector2) -> void:
	_cool_down(delta)
	_earthquake_cooldown -= delta
	_charge_cooldown -= delta
	_throw_cooldown -= delta
	_cracks_timer -= delta
	_step_thrown(delta)
	if is_busy():
		queue_redraw()
		return
	match state:
		State.WALKING:
			_walk(delta, player_position)
		State.AIMING:
			_aim(delta, player_position)
		State.CHARGING:
			_charge(delta)
		State.EARTHQUAKE:
			_shake(delta)
		State.LIFTING:
			_lift(delta, player_position)
		State.COOLDOWN:
			_state_timer -= delta
			if _state_timer <= 0.0:
				state = State.WALKING
	_clamp_to_world()
	queue_redraw()


## Qué tan lejos llega el terremoto: más, si está furioso.
func earthquake_radius() -> float:
	return GameConfig.BRUISER_EARTHQUAKE_RADIUS * (1.3 if enraged else 1.0)


## Hacia dónde embiste, o cero si no está por hacerlo.
func charge_direction() -> Vector2:
	return _charge_direction if state == State.AIMING or state == State.CHARGING else Vector2.ZERO


## Segundos que le quedan a lo que está haciendo.
func time_left() -> float:
	return maxf(0.0, _state_timer)


func _walk(delta: float, player_position: Vector2) -> void:
	var distance := position.distance_to(player_position)
	_breather -= delta
	if _is_special_due():
		_start_special(position, position.angle_to_point(player_position))
	elif _breather <= 0.0 and _charge_cooldown <= 0.0 and distance > GameConfig.BRUISER_CHARGE_MIN_DISTANCE:
		_charges_left = GameConfig.BRUISER_FURY_CHARGES if enraged else 1
		_start_aiming()
	elif _breather <= 0.0 and _throw_cooldown <= 0.0 and _farthest(player_position).distance_to(position) > GameConfig.BRUISER_CAR_MIN_DISTANCE:
		_throws_left = 2 if rank > 0 else 1
		_start_lifting()
	elif _breather <= 0.0 and _earthquake_cooldown <= 0.0 and distance < GameConfig.BRUISER_SLAM_RANGE:
		state = State.EARTHQUAKE
		_state_timer = EARTHQUAKE_TIME
		_split_ground(player_position)
	else:
		position += position.direction_to(player_position) * speed * delta
		_animate_walk(player_position - position, speed * delta)


## La camioneta a la que le toca, o la más cercana si esa quedó lejos.
func _marked(player_position: Vector2) -> Vector2:
	var target := _prey_for(_turn)
	return target.position if target != null and target.position.distance_to(position) < GameConfig.BRUISER_CAR_RANGE else player_position


## La más lejana de las que alcanza con un auto: nadie se queda mirando desde afuera.
func _farthest(player_position: Vector2) -> Vector2:
	var best := player_position
	var best_gap := 0.0
	for player in prey:
		var gap := player.position.distance_to(position)
		if player.alive and gap > best_gap and gap < GameConfig.BRUISER_CAR_RANGE:
			best = player.position
			best_gap = gap
	return best


## Una grieta hacia cada camioneta y las demás repartidas en lo que queda del círculo.
func _split_ground(player_position: Vector2) -> void:
	var count := GameConfig.BRUISER_RIFTS + mini(rank, 2) + int(enraged)
	var aimed := maxi(1, _count_prey())
	var first := position.angle_to_point(player_position)
	for i in aimed:
		var target := _prey_for(i)
		_send_volley(position, position.angle_to_point(target.position) if target != null else first, RIFT)
	for i in range(aimed, maxi(count, aimed)):
		_send_volley(position, first + (i - aimed + 1.0) * TAU / (count - aimed + 1.0), RIFT)


func add_volley(center: Vector2, angle: float, pattern: int, late := 0.0) -> void:
	if pattern == RIFT:
		_add_rift(center, angle, late)
		return
	var car := Car.new()
	car.from = center
	car.way = Vector2.from_angle(angle)
	car.landing = center + car.way * pattern * REACH_STEP
	car.time = late
	cars.append(car)


## Los quiebres salen del ángulo: en todas las computadoras la misma grieta. Termina en el borde del mapa.
func _add_rift(center: Vector2, angle: float, late: float) -> void:
	var rift := Rift.new()
	rift.time = late
	var way := Vector2.from_angle(angle)
	var side := way.orthogonal()
	var place := center
	var along := 0.0
	while along <= GameConfig.BRUISER_RIFT_LENGTH and Rect2(Vector2.ZERO, Arena.size).has_point(place):
		rift.points.append(place)
		along += RIFT_STEP
		place = center + way * along + side * sin(angle * 37.0 + along * along * 0.013) * RIFT_BEND
	if rift.points.size() > 1:
		rifts.append(rift)


## Avanza lo que ya largó: las grietas y los autos.
func _step_thrown(delta: float) -> void:
	for i in range(rifts.size() - 1, -1, -1):
		_step_rift(rifts[i], delta)
		if rifts[i].time > SLAM_TIME + GameConfig.BRUISER_RIFT_TIME:
			rifts.remove_at(i)
	for i in range(cars.size() - 1, -1, -1):
		_step_car(cars[i], delta)
		if cars[i].time >= GameConfig.BRUISER_CAR_FLIGHT + GameConfig.BRUISER_CAR_ROLL_TIME:
			if effects != null:
				effects.car_wreck(_car_place(cars[i]))
			cars.remove_at(i)


func _step_rift(rift: Rift, delta: float) -> void:
	rift.time += delta
	var last := rift.points.size() - 1
	var head := mini(floori((rift.time - SLAM_TIME) * GameConfig.BRUISER_RIFT_SPEED / RIFT_STEP), last)
	while rift.opened < head:
		rift.opened += 1
		var place := rift.points[rift.opened]
		if effects != null and view.has_point(place):
			effects.rift_burst(place, rift.points[0].direction_to(rift.points[last]))
		_crush(place, GameConfig.BRUISER_RIFT_WIDTH)
		for i in players.size():
			if players[i].alive and players[i].position.distance_to(place) < GameConfig.BRUISER_RIFT_WIDTH:
				_graze(i, GameConfig.BRUISER_RIFT_DAMAGE, 0.8)
	if rift.opened < 1:
		return
	for i in players.size():
		if players[i].alive and distance_to_line(players[i].position, rift.points[0], rift.points[rift.opened]) < GameConfig.BRUISER_RIFT_EDGE:
			_graze(i, GameConfig.BRUISER_RIFT_BURN, 0.8)


## Dónde está sobre el piso, sin contar la altura.
func _car_place(car: Car) -> Vector2:
	if car.time < GameConfig.BRUISER_CAR_FLIGHT:
		return car.from.lerp(car.landing, car.time / GameConfig.BRUISER_CAR_FLIGHT)
	var left := 1.0 - minf(1.0, (car.time - GameConfig.BRUISER_CAR_FLIGHT) / GameConfig.BRUISER_CAR_ROLL_TIME)
	return car.landing + car.way * GameConfig.BRUISER_CAR_ROLL * (1.0 - left * left)


func _step_car(car: Car, delta: float) -> void:
	car.time += delta
	if car.time < GameConfig.BRUISER_CAR_FLIGHT:
		return
	var place := _car_place(car)
	if not car.has_landed:
		car.has_landed = true
		if effects != null:
			effects.car_crash(place, car.way)
			Sound.play_explosion()
	elif effects != null and view.has_point(place):
		effects.car_scrape(place, car.way)
	_crush(place, GameConfig.BRUISER_CAR_REACH)
	for i in players.size():
		if players[i].alive and players[i].position.distance_to(place) < GameConfig.BRUISER_CAR_REACH:
			_graze(i, GameConfig.BRUISER_CAR_DAMAGE, 1.0)


func _start_lifting() -> void:
	state = State.LIFTING
	_state_timer = GameConfig.BRUISER_LIFT_TIME


## Arranca un auto del piso, lo levanta y elige a quién: hasta un momento antes de tirarlo la marca sigue a esa camioneta.
func _lift(delta: float, player_position: Vector2) -> void:
	_state_timer -= delta
	if _state_timer > LOCK_TIME or _charge_direction == Vector2.ZERO:
		var target := _farthest(player_position)
		_charge_direction = position.direction_to(target)
		_reach = clampf(position.distance_to(target), 120.0, 255.0 * REACH_STEP)
		_direction = Figure.direction_of(_charge_direction, _direction)
	if _state_timer > 0.0:
		return
	_send_volley(position, _charge_direction.angle(), roundi(_reach / REACH_STEP))
	_charge_direction = Vector2.ZERO
	_throws_left -= 1
	if _throws_left > 0:
		_start_lifting()
		return
	_rest(0.35)
	_throw_cooldown = _pause(GameConfig.BRUISER_CAR_COOLDOWN)


func _start_aiming() -> void:
	state = State.AIMING
	_turn += 1
	_state_timer = GameConfig.BRUISER_AIM_TIME


func _aim(delta: float, player_position: Vector2) -> void:
	_state_timer -= delta
	if _state_timer > LOCK_TIME or _charge_direction == Vector2.ZERO:
		_charge_direction = position.direction_to(_marked(player_position))
		_animate_walk(_charge_direction, speed * delta * 2.0)
	if _state_timer <= 0.0:
		state = State.CHARGING
		_state_timer = GameConfig.BRUISER_CHARGE_DURATION


func _charge(delta: float) -> void:
	_state_timer -= delta
	position += _charge_direction * GameConfig.BRUISER_CHARGE_SPEED * delta
	_animate_walk(_charge_direction, GameConfig.BRUISER_CHARGE_SPEED * delta * 0.6)
	_dust(delta, _charge_direction)
	if rank > 0:
		_crack_distance += GameConfig.BRUISER_CHARGE_SPEED * delta
		if _crack_distance >= GameConfig.BRUISER_CRACK_GAP:
			_crack_distance = 0.0
			set_blast(Blast.Kind.CRACK, position, GameConfig.BRUISER_CRACK_FUSE)
	if _strike(GameConfig.BRUISER_CHARGE_DAMAGE, position, size):
		_end_charge(0.8)
	elif position != clamped_to_world(position):
		if effects != null:
			effects.add_shake(5.0)
		_end_charge(CRASH_TIME if _charges_left <= 1 else 0.2)
	elif _state_timer <= 0.0:
		_end_charge(0.4)


func _dust(delta: float, way: Vector2) -> void:
	_dust_timer += delta
	if _dust_timer >= DUST_TIME:
		_dust_timer = 0.0
		if effects != null:
			effects.charge_dust(position + Vector2(0, figure.feet), way)


func _end_charge(pause: float) -> void:
	_charge_direction = Vector2.ZERO
	_charges_left -= 1
	if _charges_left > 0:
		_start_aiming()
		return
	_rest(pause)
	_charge_cooldown = _pause(GameConfig.BRUISER_CHARGE_COOLDOWN)


## El golpe llega cuando cae, junto con las grietas.
func _shake(delta: float) -> void:
	var before := _state_timer
	_state_timer -= delta
	var fall := EARTHQUAKE_TIME - SLAM_TIME
	if before > fall and _state_timer <= fall:
		_cracks_center = position
		_cracks_timer = CRACKS_TIME
		if effects != null:
			effects.earthquake(position, earthquake_radius())
		_strike(GameConfig.BRUISER_EARTHQUAKE_DAMAGE, position, earthquake_radius())
	if _state_timer <= 0.0:
		_rest(0.2)
		_earthquake_cooldown = _pause(GameConfig.BRUISER_EARTHQUAKE_COOLDOWN)


func _unleash() -> void:
	super()
	_charge_direction = Vector2.ZERO
	_charges_left = 0
	_throws_left = 0
	_rest(0.0)


## Al rebotar se separa de los bordes: si saliera derecho, iría y volvería por la misma línea.
static func _tilted(angle: float) -> float:
	var straight := roundf(angle / (PI / 2.0)) * PI / 2.0
	var tilt := deg_to_rad(GameConfig.BRUISER_ROUTE_TILT)
	return straight + maxf(absf(angle - straight), tilt) * (-1.0 if angle < straight else 1.0)


## Calcula el recorrido entero, rebote por rebote.
func begin_special(center: Vector2, angle: float, late := 0.0) -> void:
	super(center, angle, late)
	_leg = 0
	_route.clear()
	_route.append(center)
	var way := Vector2.from_angle(angle)
	_route_way = way
	var left := GameConfig.BRUISER_ROUTE_LENGTH
	while left > 1.0:
		# Cuánto falta hasta el borde de cada lado: rebota en el que llega primero
		var to_side := ((_high_limit.x if way.x > 0.0 else _low_limit.x) - center.x) / (way.x if absf(way.x) > 0.001 else 0.001)
		var to_end := ((_high_limit.y if way.y > 0.0 else _low_limit.y) - center.y) / (way.y if absf(way.y) > 0.001 else 0.001)
		var length := minf(left, maxf(1.0, minf(absf(to_side), absf(to_end))))
		center += way * length
		_route.append(center)
		left -= length
		if absf(to_side) < absf(to_end):
			way.x = -way.x
		else:
			way.y = -way.y
		way = Vector2.from_angle(_tilted(way.angle()))


func special_length() -> float:
	return GameConfig.BRUISER_ROUTE_AIM + GameConfig.BRUISER_ROUTE_LENGTH / GameConfig.BRUISER_ROUTE_SPEED


func _step_special(delta: float) -> void:
	# El golpe es el de la corrida: que no se sume el del contacto
	reset_damage_cooldown()
	var run := special_time - GameConfig.BRUISER_ROUTE_AIM
	if run <= 0.0:
		position = special_center
		_animate_walk(_route_way, speed * delta * 2.0)
		return
	var left := run * GameConfig.BRUISER_ROUTE_SPEED
	var leg := 0
	while leg < _route.size() - 2 and left > _route[leg].distance_to(_route[leg + 1]):
		left -= _route[leg].distance_to(_route[leg + 1])
		leg += 1
	position = _route[leg].move_toward(_route[leg + 1], left)
	if leg != _leg:
		_leg = leg
		if effects != null:
			effects.ground_burst(_route[leg], size)
			effects.add_shake(5.0)
	_route_way = _route[leg].direction_to(_route[leg + 1])
	_animate_walk(_route_way, GameConfig.BRUISER_ROUTE_SPEED * delta * 0.6)
	_dust(delta, _route_way)
	for i in players.size():
		if players[i].alive and players[i].position.distance_to(position) < GameConfig.BRUISER_ROUTE_REACH:
			_graze(i, GameConfig.BRUISER_ROUTE_DAMAGE, 0.6)


## Las grietas, los autos y, en la corrida, el tramo por el que va y los dos que siguen.
func threatens(point: Vector2, _ahead := 0.0, margin := 0.0) -> bool:
	for rift in rifts:
		var width := GameConfig.BRUISER_RIFT_EDGE if rift.opened >= rift.points.size() - 1 else GameConfig.BRUISER_RIFT_WIDTH
		if distance_to_line(point, rift.points[0], rift.points[-1]) < width + margin:
			return true
	for car in cars:
		if distance_to_line(point, _car_place(car) if car.has_landed else car.landing, car.landing + car.way * GameConfig.BRUISER_CAR_ROLL) \
				< GameConfig.BRUISER_CAR_REACH + margin:
			return true
	if state == State.LIFTING:
		var landing := position + _charge_direction * _reach
		if distance_to_line(point, landing, landing + _charge_direction * GameConfig.BRUISER_CAR_ROLL) < GameConfig.BRUISER_CAR_REACH + margin:
			return true
	if special_time < 0.0:
		return false
	for i in range(_leg, mini(_leg + 3, _route.size() - 1)):
		if distance_to_line(point, position if i == _leg else _route[i], _route[i + 1]) < GameConfig.BRUISER_ROUTE_REACH + margin:
			return true
	return false


func _end_special() -> void:
	super()
	if not mirrored:
		_rest(CRASH_TIME)


func _rest(pause: float) -> void:
	state = State.COOLDOWN
	_state_timer = pause
	_breather = _pause(GameConfig.BRUISER_BREATHER)


func write_state(packet: Packet) -> void:
	super(packet)
	packet.add_byte(state)
	packet.add_ratio(time_left() / 2.0)
	packet.add_angle(_charge_direction.angle())
	packet.add_byte(roundi(_reach / REACH_STEP))


func read_state(packet: Packet) -> void:
	super(packet)
	var new_state := mini(packet.read_byte(), State.LIFTING) as State
	var left := packet.read_ratio() * 2.0
	mirror_state(new_state, left, packet.read_angle())
	_reach = packet.read_byte() * REACH_STEP


## Lo que está haciendo según el anfitrión: estado, segundos que le quedan y hacia dónde embiste.
func mirror_state(new_state: State, time_left: float, angle: float) -> void:
	# El terremoto se cuenta acá desde que empieza: si se corrigiera el reloj, el golpe podría verse dos veces
	if new_state != State.EARTHQUAKE or state != State.EARTHQUAKE:
		_state_timer = time_left
	state = new_state
	var is_aiming := state == State.AIMING or state == State.CHARGING or state == State.LIFTING
	_charge_direction = Vector2.from_angle(angle) if is_aiming else Vector2.ZERO


func follow(delta: float, target: Vector2, blend: float) -> void:
	super(delta, target, blend)
	_cracks_timer -= delta
	_step_thrown(delta)
	match state:
		State.AIMING, State.LIFTING:
			_state_timer -= delta
		State.CHARGING:
			_dust(delta, _charge_direction)
		State.EARTHQUAKE:
			_shake(delta)
	queue_redraw()


func _facing(way: Vector2) -> Vector2:
	if special_time >= 0.0:
		return _route_way
	return _charge_direction if _charge_direction != Vector2.ZERO else way


## Altura local de la barra: encima de la cabeza y sin salirse del mapa por arriba.
func bar_top() -> float:
	return maxf(_head() - 14.0, 18.0 - position.y)


func draw_ground(item: CanvasItem) -> void:
	super(item)
	for rift in rifts:
		_draw_rift(item, rift)
	for car in cars:
		if not car.has_landed:
			_draw_landing(item, car.landing, car.way, 1.0)
		var flown := car.time / GameConfig.BRUISER_CAR_FLIGHT
		var shade := 1.0 if car.has_landed else 0.55 + 0.45 * absf(flown * 2.0 - 1.0)
		var place := _car_place(car)
		DrawUtil.oval(item, Rect2(place - Vector2(70, 46) * shade, Vector2(140, 92) * shade), Color(0, 0, 0, 0.4 * shade))
	if state == State.LIFTING and _charge_direction != Vector2.ZERO:
		_draw_landing(item, position + _charge_direction * _reach, _charge_direction, 1.0 - _state_timer / GameConfig.BRUISER_LIFT_TIME)
	if special_time >= 0.0:
		_draw_route(item)
	if _cracks_timer > 0.0:
		var side := earthquake_radius() * 2.0
		item.draw_texture_rect_region(BossAtlas.TEXTURE, Rect2(_cracks_center - Vector2(side, side) / 2.0, Vector2(side, side)), BossAtlas.CRACKS,
				Color(1, 1, 1, minf(1.0, _cracks_timer / 1.5)))
	if state == State.AIMING and _charge_direction != Vector2.ZERO:
		# La franja por la que va a pasar, que se llena hasta que sale
		var lane := Rect2(0, -size * 0.6, GameConfig.BRUISER_CHARGE_SPEED * GameConfig.BRUISER_CHARGE_DURATION, size * 1.2)
		item.draw_set_transform(position, _charge_direction.angle())
		DrawUtil.rect(item, lane, Color(EARTH, 0.16))
		lane.size.x *= clampf(1.0 - _state_timer / GameConfig.BRUISER_AIM_TIME, 0.0, 1.0)
		DrawUtil.rect(item, lane, Color(EARTH, 0.24))
		item.draw_set_transform(Vector2.ZERO)
		_draw_arrows(item, position, position + _charge_direction * 520.0, _state_timer)
	elif state == State.EARTHQUAKE and _state_timer > EARTHQUAKE_TIME - SLAM_TIME:
		_draw_quake(item, position, earthquake_radius(), (EARTHQUAKE_TIME - _state_timer) / SLAM_TIME)


## El piso que se quiebra desde el medio hacia el borde de lo que va a pegar.
func _draw_quake(item: CanvasItem, center: Vector2, radius: float, progress: float) -> void:
	var side := radius * 2.0 * (0.35 + 0.65 * progress)
	DrawUtil.disc(item, center, radius, Color(EARTH, 0.13))
	DrawUtil.disc(item, center, radius * progress, Color(EARTH, 0.16))
	item.draw_texture_rect_region(BossAtlas.TEXTURE, Rect2(center - Vector2(side, side) / 2.0, Vector2(side, side)), BossAtlas.CRACKS, Color(1, 1, 1, 0.9))
	item.draw_arc(center, radius, 0.0, TAU, 48, Color(EARTH, 0.35 + 0.4 * progress), 5.0)


func _draw_blast(item: CanvasItem, blast: Blast, progress: float) -> void:
	_draw_quake(item, blast.position, blast.radius, progress)


## Primero una raya de brasa que corre hacia la camioneta; después el piso abierto, con la lava adentro.
func _draw_rift(item: CanvasItem, rift: Rift) -> void:
	var last := rift.points.size() - 1
	if rift.opened < last:
		# Lo que todavía no se abrió: la franja donde va a pegar y la rajadura que avanza
		var progress := clampf(rift.time / (SLAM_TIME * 0.7), 0.0, 1.0)
		var from := rift.points[maxi(rift.opened, 0)]
		_stroke(item, from, rift.points[last], GameConfig.BRUISER_RIFT_WIDTH * 1.7, Color(EARTH, 0.17))
		var pulse := 0.65 + 0.35 * sin(rift.time * 26.0)
		for i in range(maxi(rift.opened, 0), mini(last, ceili(progress * last))):
			_stroke(item, rift.points[i], rift.points[i + 1], 13.0, Color(PIT, 0.75))
			_stroke(item, rift.points[i], rift.points[i + 1], 5.0, Color(1.0, 0.72, 0.25, pulse))
	if rift.opened > 0:
		var fade := clampf((SLAM_TIME + GameConfig.BRUISER_RIFT_TIME - rift.time) / 0.7, 0.0, 1.0)
		var heat := 0.75 + 0.25 * sin(rift.time * 7.0)
		for layer in 4:
			for i in rift.opened:
				# Más ancha en el medio que en la punta
				var width := (GameConfig.BRUISER_RIFT_EDGE * 1.7) * (1.0 - 0.45 * i / last)
				match layer:
					0:
						_stroke(item, rift.points[i], rift.points[i + 1], width * 1.6 * fade, Color(EARTH, 0.2 * fade * heat))
					1:
						_stroke(item, rift.points[i], rift.points[i + 1], width * fade, Color(PIT, 0.95 * fade))
						DrawUtil.rect(item, Rect2(4 + i * 7 % 23, -width * 0.62 * fade, 15, 9), Color(0.42, 0.37, 0.33, fade))
						DrawUtil.rect(item, Rect2(12 + i * 11 % 19, width * 0.4 * fade, 12, 8), Color(0.33, 0.29, 0.26, fade))
					2:
						_stroke(item, rift.points[i], rift.points[i + 1], width * 0.55 * fade, Color(0.95, 0.28, 0.04, 0.95 * fade))
					3:
						_stroke(item, rift.points[i], rift.points[i + 1], width * 0.22 * fade * heat, Color(1.0, 0.86, 0.4, fade))
	item.draw_set_transform(Vector2.ZERO)


## La silueta de donde va a caer el auto, y para dónde sigue dando vuelcos.
func _draw_landing(item: CanvasItem, landing: Vector2, way: Vector2, progress: float) -> void:
	var end := landing + way * GameConfig.BRUISER_CAR_ROLL
	_draw_lane(item, landing, end, GameConfig.BRUISER_CAR_REACH * 0.8, progress, EARTH)
	_draw_arrows(item, landing, end, _aura_time + progress)
	item.draw_set_transform(landing, way.angle())
	var half := Vector2(CAR_SIZE.y, CAR_SIZE.x) / 2.0 + Vector2(8, 8)
	DrawUtil.rect(item, Rect2(-half, half * 2.0), Color(EARTH, 0.3))
	DrawUtil.rect(item, Rect2(-half * progress, half * 2.0 * progress), Color(EARTH, 0.4))
	for i in 4:
		# Las esquinas, como una mira
		var corner := half * Vector2(1.0 if i % 2 == 0 else -1.0, 1.0 if i < 2 else -1.0)
		DrawUtil.rect(item, Rect2(corner - Vector2(26.0 if corner.x > 0.0 else 0.0, 3), Vector2(26, 6)), Color(1.0, 0.85, 0.5, 0.95))
		DrawUtil.rect(item, Rect2(corner - Vector2(3, 26.0 if corner.y > 0.0 else 0.0), Vector2(6, 26)), Color(1.0, 0.85, 0.5, 0.95))
	item.draw_set_transform(Vector2.ZERO)


## El auto que levanta y los que vuelan: por encima de todos, son lo que hay que ver para esquivar.
func _draw_air(item: CanvasItem) -> void:
	if state == State.LIFTING:
		var age := GameConfig.BRUISER_LIFT_TIME - _state_timer
		var lift := ease(clampf(age / LIFT_TIME, 0.0, 1.0), 0.4)
		_draw_car(item, Vector2(sin(age * 23.0) * 3.0, lerpf(figure.feet, _head() - 6.0, lift)), PI / 2.0 + sin(age * 9.0) * 0.07, 1.05, 0.0)
	for car in cars:
		var flown := minf(1.0, car.time / GameConfig.BRUISER_CAR_FLIGHT)
		var height := sin(flown * PI) * CAR_HEIGHT + (1.0 - flown) * 90.0
		_draw_car(item, _car_place(car) - position - Vector2(0, height), car.way.angle() + car.time * 2.6, 1.0 + height / CAR_HEIGHT * 0.3,
				maxf(0.0, car.time - GameConfig.BRUISER_CAR_FLIGHT) * 13.0)


## Un auto visto de arriba; `roll` son los vuelcos: de costado se lo ve finito, y patas arriba, oscuro.
static func _draw_car(item: CanvasItem, place: Vector2, angle: float, growth: float, roll: float) -> void:
	var turn := cos(roll)
	item.draw_set_transform(place, angle, Vector2(maxf(0.42, absf(turn)), 1.0) * growth)
	var color := CAR_COLOR if turn > 0.0 else Color(0.34, 0.3, 0.29)
	DrawUtil.sprite(item, Atlas.CAR, Rect2(-CAR_SIZE / 2.0, CAR_SIZE), color)
	item.draw_set_transform(Vector2.ZERO)


## El recorrido que le falta. Antes de salir se va llenando, en el orden en que lo va a correr, con flechas que lo muestran.
func _draw_route(item: CanvasItem) -> void:
	var filled := minf(1.0, special_time / GameConfig.BRUISER_ROUTE_AIM) * GameConfig.BRUISER_ROUTE_LENGTH
	var walked := 0.0
	for i in _route.size() - 1:
		var length := _route[i].distance_to(_route[i + 1])
		if i >= _leg:
			_draw_lane(item, position if i == _leg else _route[i], _route[i + 1], size * 0.6, (filled - walked) / length, Color(EARTH, 1.25))
			_draw_arrows(item, _route[i], _route[i + 1], special_time, special_time >= GameConfig.BRUISER_ROUTE_AIM)
			if i > 0:
				DrawUtil.disc(item, _route[i], size * 0.75, Color(EARTH, 0.4))
		walked += length


## Flechas que avanzan con `clock`. Con `only_ahead`, las que ya pasó no se ven.
func _draw_arrows(item: CanvasItem, from: Vector2, to: Vector2, clock: float, only_ahead := false) -> void:
	var way := from.direction_to(to)
	var length := from.distance_to(to)
	var along := fposmod(clock * 260.0, 130.0)
	while along < length - 20.0:
		var tip := from + way * along
		if (tip - position).dot(way) > 0.0 or not only_ahead:
			_draw_chevron(item, tip, way.angle(), 30.0, Color(1.0, 0.8, 0.5, 0.7))
		along += 130.0
	item.draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	var color := _body_color()
	var jump := 0.0
	var trail := _charge_direction if state == State.CHARGING else Vector2.ZERO
	if special_time > GameConfig.BRUISER_ROUTE_AIM:
		trail = _route_way
	_draw_aura()
	_transform_body()
	if trail != Vector2.ZERO:
		# Estela: dos copias que se van perdiendo atrás
		for i: int in [2, 1]:
			figure.draw(self, _direction, _frame, -trail * i * 26.0, Color(_last_skin if unleashed else FURY, 0.16 * (3 - i)))
		color = _body_color(FURY)
	elif state == State.EARTHQUAKE:
		# Se agacha un instante, sube despacio y cae de golpe
		var air := clampf((EARTHQUAKE_TIME - _state_timer) / SLAM_TIME, 0.0, 1.0)
		jump = sin(pow(air, 1.5) * PI) * JUMP
	figure.draw_shadow(self, Vector2.ZERO, 1.0 - jump / JUMP * 0.45)
	figure.draw(self, _direction, _frame, Vector2(0, -jump), _lively(color))
	draw_set_transform(Vector2.ZERO)
	_draw_guard()
	# Con un auto encima, el nombre va más arriba
	var top := bar_top() - (76.0 if state == State.LIFTING else 0.0)
	_draw_boss_bar(top, top - 5.0, Color.from_rgba8(180, 20, 20), "★ %s ★" % title(), Color.from_rgba8(218, 165, 32))
