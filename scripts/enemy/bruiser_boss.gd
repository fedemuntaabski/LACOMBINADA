class_name BruiserBoss
extends Boss
## El Aplastador: avisa, embiste desde lejos y hace temblar el piso de cerca. Furioso, encadena embestidas.
## Transformado, muestra en el piso un recorrido entero y lo corre rebotando en los bordes.
## Desde la segunda vez el terremoto tiene una réplica en anillo y la embestida deja grietas que revientan.

enum State { WALKING, AIMING, CHARGING, EARTHQUAKE, COOLDOWN }

const EARTHQUAKE_TIME := 0.6
## Cuánto salta antes de caer y partir el piso, y cuánto duran las grietas.
const JUMP := 34.0
const CRACKS_TIME := 5.0
const DUST_TIME := 0.035
## Un momento antes de salir deja de corregir la puntería: ahí hay que esquivarlo.
const LOCK_TIME := 0.3
## Queda atontado si se lleva puesto el borde del mapa, o al terminar la corrida que rebota.
const CRASH_TIME := 1.2

var state := State.WALKING

var _earthquake_cooldown := 0.0
var _charge_cooldown := 3.0
var _charges_left := 0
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


func step(delta: float, player_position: Vector2) -> void:
	_cool_down(delta)
	_earthquake_cooldown -= delta
	_charge_cooldown -= delta
	_cracks_timer -= delta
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
		State.COOLDOWN:
			_state_timer -= delta
			if _state_timer <= 0.0:
				state = State.WALKING
	_clamp_to_world()
	queue_redraw()


## Qué tan lejos llega el terremoto: más, si está furioso.
func earthquake_radius() -> float:
	return GameConfig.BRUISER_EARTHQUAKE_RADIUS * (1.3 if enraged else 1.0)


## La réplica empieza donde terminó el golpe: adentro ya no pega.
func add_blast(kind: Blast.Kind, center: Vector2, fuse: float) -> void:
	super(kind, center, fuse)
	if kind == Blast.Kind.RING:
		blasts[-1].inner = earthquake_radius()
		blasts[-1].radius = earthquake_radius() * GameConfig.BRUISER_RING_FACTOR


## Hacia dónde embiste, o cero si no está por hacerlo.
func charge_direction() -> Vector2:
	return _charge_direction if state == State.AIMING or state == State.CHARGING else Vector2.ZERO


## Segundos que le quedan a lo que está haciendo.
func time_left() -> float:
	return maxf(0.0, _state_timer)


func _walk(delta: float, player_position: Vector2) -> void:
	var distance := position.distance_to(player_position)
	if _is_special_due():
		_start_special(position, position.angle_to_point(player_position))
	elif _charge_cooldown <= 0.0 and distance > GameConfig.BRUISER_CHARGE_MIN_DISTANCE:
		_charges_left = GameConfig.BRUISER_FURY_CHARGES if enraged else 1
		_start_aiming()
	elif _earthquake_cooldown <= 0.0 and distance < earthquake_radius() * 0.8:
		state = State.EARTHQUAKE
		_state_timer = EARTHQUAKE_TIME
	else:
		position += position.direction_to(player_position) * speed * delta
		_animate_walk(player_position - position, speed * delta)


func _start_aiming() -> void:
	state = State.AIMING
	_state_timer = GameConfig.BRUISER_AIM_TIME


func _aim(delta: float, player_position: Vector2) -> void:
	_state_timer -= delta
	if _state_timer > LOCK_TIME or _charge_direction == Vector2.ZERO:
		_charge_direction = position.direction_to(player_position)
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


## El golpe llega a la mitad de la animación.
func _shake(delta: float) -> void:
	var before := _state_timer
	_state_timer -= delta
	var half := EARTHQUAKE_TIME / 2.0
	if before > half and _state_timer <= half:
		_cracks_center = position
		_cracks_timer = CRACKS_TIME
		if effects != null:
			effects.earthquake(position, earthquake_radius())
		_strike(GameConfig.BRUISER_EARTHQUAKE_DAMAGE, position, earthquake_radius())
		if rank > 0 and not mirrored:
			set_blast(Blast.Kind.RING, position, GameConfig.BRUISER_RING_FUSE)
	if _state_timer <= 0.0:
		_rest(0.3)
		_earthquake_cooldown = _pause(GameConfig.BRUISER_EARTHQUAKE_COOLDOWN)


func _unleash() -> void:
	super()
	_charge_direction = Vector2.ZERO
	_charges_left = 0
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


## El tramo por el que va y los dos que siguen.
func threatens(point: Vector2, _ahead := 0.0, margin := 0.0) -> bool:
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


func write_state(packet: Packet) -> void:
	super(packet)
	packet.add_byte(state)
	packet.add_ratio(time_left() / 2.0)
	packet.add_angle(charge_direction().angle())


func read_state(packet: Packet) -> void:
	super(packet)
	var new_state := mini(packet.read_byte(), State.COOLDOWN) as State
	var left := packet.read_ratio() * 2.0
	mirror_state(new_state, left, packet.read_angle())


## Lo que está haciendo según el anfitrión: estado, segundos que le quedan y hacia dónde embiste.
func mirror_state(new_state: State, time_left: float, angle: float) -> void:
	# El terremoto se cuenta acá desde que empieza: si se corrigiera el reloj, el golpe podría verse dos veces
	if new_state != State.EARTHQUAKE or state != State.EARTHQUAKE:
		_state_timer = time_left
	state = new_state
	_charge_direction = Vector2.from_angle(angle) if state == State.AIMING or state == State.CHARGING else Vector2.ZERO


func follow(delta: float, target: Vector2, blend: float) -> void:
	super(delta, target, blend)
	_cracks_timer -= delta
	match state:
		State.AIMING:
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
		DrawUtil.rect(item, lane, Color(WARNING, 0.14))
		lane.size.x *= clampf(1.0 - _state_timer / GameConfig.BRUISER_AIM_TIME, 0.0, 1.0)
		DrawUtil.rect(item, lane, Color(WARNING, 0.2))
		item.draw_set_transform(Vector2.ZERO)
	elif state == State.EARTHQUAKE and _state_timer > EARTHQUAKE_TIME / 2.0:
		_draw_warning(item, position, earthquake_radius(), (EARTHQUAKE_TIME - _state_timer) / EARTHQUAKE_TIME * 2.0)


## El recorrido que le falta. Antes de salir se va llenando, en el orden en que lo va a correr, con flechas que lo muestran.
func _draw_route(item: CanvasItem) -> void:
	var filled := minf(1.0, special_time / GameConfig.BRUISER_ROUTE_AIM) * GameConfig.BRUISER_ROUTE_LENGTH
	var walked := 0.0
	for i in _route.size() - 1:
		var length := _route[i].distance_to(_route[i + 1])
		if i >= _leg:
			_draw_lane(item, position if i == _leg else _route[i], _route[i + 1], size * 0.6, (filled - walked) / length)
			_draw_arrows(item, _route[i], _route[i + 1])
			if i > 0:
				DrawUtil.disc(item, _route[i], size * 0.75, Color(WARNING, 0.3))
		walked += length


func _draw_arrows(item: CanvasItem, from: Vector2, to: Vector2) -> void:
	var way := from.direction_to(to)
	var length := from.distance_to(to)
	var along := fposmod(special_time * 260.0, 130.0)
	while along < length - 20.0:
		var tip := from + way * along
		if (tip - position).dot(way) > 0.0 or special_time < GameConfig.BRUISER_ROUTE_AIM:
			_draw_chevron(item, tip, way.angle(), 30.0, Color(1.0, 0.75, 0.45, 0.65))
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
		jump = sin(minf(1.0, (1.0 - _state_timer / EARTHQUAKE_TIME) * 2.0) * PI) * JUMP
	figure.draw_shadow(self, Vector2.ZERO, 1.0 - jump / JUMP * 0.45)
	figure.draw(self, _direction, _frame, Vector2(0, -jump), color)
	draw_set_transform(Vector2.ZERO)
	_draw_guard()
	_draw_boss_bar(bar_top(), bar_top() - 5.0, Color.from_rgba8(180, 20, 20), "★ %s ★" % title(), Color.from_rgba8(218, 165, 32))
