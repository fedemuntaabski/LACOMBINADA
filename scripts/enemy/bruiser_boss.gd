class_name BruiserBoss
extends Boss
## El Aplastador: avisa, embiste desde lejos y hace temblar el piso de cerca. Furioso, encadena embestidas.
## La segunda vez el terremoto tiene una réplica en anillo; desde la tercera la embestida deja grietas que revientan.

enum State { WALKING, AIMING, CHARGING, EARTHQUAKE, COOLDOWN }

const EARTHQUAKE_TIME := 0.6
## Cuánto salta antes de caer y partir el piso, y cuánto duran las grietas.
const JUMP := 34.0
const CRACKS_TIME := 5.0
const DUST_TIME := 0.035
## Un momento antes de salir deja de corregir la puntería: ahí hay que esquivarlo.
const LOCK_TIME := 0.3
## Queda atontado si se lleva puesto el borde del mapa.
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
	_strength = scales.z
	_spawn(corner, scales)


func step(delta: float, player_position: Vector2) -> void:
	_cool_down(delta)
	_earthquake_cooldown -= delta
	_charge_cooldown -= delta
	_cracks_timer -= delta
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
	if _charge_cooldown <= 0.0 and distance > GameConfig.BRUISER_CHARGE_MIN_DISTANCE:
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
	_raise_dust(delta)
	if rank > 1:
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


func _raise_dust(delta: float) -> void:
	_dust_timer += delta
	if _dust_timer >= DUST_TIME:
		_dust_timer = 0.0
		if effects != null:
			effects.charge_dust(position + Vector2(0, figure.feet), _charge_direction)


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
			_raise_dust(delta)
		State.EARTHQUAKE:
			_shake(delta)
	queue_redraw()


func _facing(way: Vector2) -> Vector2:
	return _charge_direction if _charge_direction != Vector2.ZERO else way


## Altura local de la barra: encima de la cabeza y sin salirse del mapa por arriba.
func bar_top() -> float:
	return maxf(figure.head - 14.0, 18.0 - position.y)


func draw_ground(item: CanvasItem) -> void:
	super(item)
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


func _draw() -> void:
	var color := FURY if enraged else Color.WHITE
	var jump := 0.0
	if state == State.CHARGING:
		# Estela: dos copias que se van perdiendo atrás
		for i: int in [2, 1]:
			figure.draw(self, _direction, _frame, -_charge_direction * i * 26.0, Color(FURY, 0.16 * (3 - i)))
		color = FURY
	elif state == State.EARTHQUAKE:
		jump = sin(minf(1.0, (1.0 - _state_timer / EARTHQUAKE_TIME) * 2.0) * PI) * JUMP
	figure.draw_shadow(self, Vector2.ZERO, 1.0 - jump / JUMP * 0.45)
	figure.draw(self, _direction, _frame, Vector2(0, -jump), color)
	_draw_guard()
	_draw_boss_bar(bar_top(), bar_top() - 5.0, Color.from_rgba8(180, 20, 20), "★ %s ★" % title(), Color.from_rgba8(218, 165, 32))
