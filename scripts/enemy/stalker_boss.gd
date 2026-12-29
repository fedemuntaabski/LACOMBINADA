class_name StalkerBoss
extends Boss
## El Acechador: marca dónde va a caer y salta encima, y cada tanto aúlla para llamar saltadores. Furioso, encadena saltos.
## La segunda vez deja zarpazos que revientan alrededor; desde la tercera saltan con él unas sombras, una atrás de la otra.

enum State { WALKING, AIMING, LEAPING, HOWLING, TIRED }

## Un momento antes de saltar deja de corregir la puntería: ahí hay que esquivarlo.
const LOCK_TIME := 0.25
const HOWL_TIME := 0.9
## Cuánto se achica la sombra en lo más alto del salto.
const SHADOW_FADE := 0.55
const TIRED_COLOR := Color(0.74, 0.74, 0.82)
const SHADOW_COLOR := Color(0.72, 0.4, 1.0, 0.72)
## Desde qué altura cae una sombra.
const SHADOW_HEIGHT := 240.0

var state := State.WALKING
## Dónde va a caer.
var landing := Vector2.ZERO

var _state_timer := 0.0
var _leap_cooldown := 2.0
var _howl_cooldown := 5.0
var _leaps_left := 0
var _takeoff := Vector2.ZERO


func _init(corner: Vector2, scales := Vector3.ONE) -> void:
	type = Type.BOSS_STALKER
	is_boss = true
	max_health = GameConfig.STALKER_BOSS_HEALTH
	speed = GameConfig.STALKER_BOSS_SPEED
	size = GameConfig.STALKER_BOSS_SIZE
	damage = GameConfig.STALKER_BOSS_CONTACT_DAMAGE
	xp = GameConfig.XP_STALKER_BOSS
	xp_rarity = XPOrb.Rarity.UNIQUE
	figure = Figure.stalker
	marks_ground = true
	_strength = scales.z
	_spawn(corner, scales)


func step(delta: float, player_position: Vector2) -> void:
	if not alive:
		return
	_cool_down(delta)
	_leap_cooldown -= delta
	_howl_cooldown -= delta
	_state_timer -= delta
	match state:
		State.WALKING:
			_walk(delta, player_position)
		State.AIMING:
			if _state_timer > LOCK_TIME:
				_aim_at(player_position)
			if _state_timer <= 0.0:
				_take_off()
		State.LEAPING:
			position = _takeoff.lerp(landing, _progress())
			if _state_timer <= 0.0:
				_land()
		State.HOWLING:
			if _state_timer <= 0.0:
				kin_called.emit(GameConfig.STALKER_HOWL_COUNT)
				_enter(State.WALKING, 0.0)
		State.TIRED:
			if _state_timer <= 0.0:
				_enter(State.WALKING, 0.0)
	_clamp_to_world()
	queue_redraw()


## Si el círculo donde va a caer está marcado en el piso.
func is_warning() -> bool:
	return alive and (state == State.AIMING or state == State.LEAPING)


func write_state(packet: Packet) -> void:
	super(packet)
	packet.add_byte(state)
	packet.add_ratio(maxf(0.0, _state_timer) / 2.0)
	packet.add_point(landing)


func read_state(packet: Packet) -> void:
	super(packet)
	var next := mini(packet.read_byte(), State.TIRED) as State
	var time_left := packet.read_ratio() * 2.0
	var target := packet.read_point()
	if packet.broken:
		return
	if next == State.LEAPING and state != State.LEAPING:
		_takeoff = position
		airborne = true
	elif state == State.LEAPING and next != State.LEAPING:
		_touch_down()
	elif next == State.HOWLING and state != State.HOWLING:
		_roar()
	state = next
	landing = target
	_state_timer = time_left


func follow(delta: float, target: Vector2, blend: float) -> void:
	super(delta, target, blend)
	_state_timer -= delta
	queue_redraw()


func _facing(way: Vector2) -> Vector2:
	return landing - position if is_warning() else way


func _walk(delta: float, player_position: Vector2) -> void:
	var distance := position.distance_to(player_position)
	if _leap_cooldown <= 0.0 and distance < GameConfig.STALKER_LEAP_RANGE:
		_leaps_left = GameConfig.STALKER_FURY_LEAPS if enraged else GameConfig.STALKER_RANK_LEAPS if rank > 0 else 1
		_aim_at(player_position)
		_enter(State.AIMING, GameConfig.STALKER_AIM_TIME)
		if rank > 1:
			_send_shadows(player_position)
	elif _howl_cooldown <= 0.0:
		_howl_cooldown = _pause(GameConfig.STALKER_HOWL_COOLDOWN)
		_enter(State.HOWLING, HOWL_TIME)
		_roar()
	else:
		position += position.direction_to(player_position) * speed * delta
		_animate_walk(player_position - position, speed * delta)


func _aim_at(target: Vector2) -> void:
	landing = clamped_to_world(target)
	_direction = Figure.direction_of(landing - position, _direction)


func _take_off() -> void:
	_takeoff = position
	airborne = true
	_enter(State.LEAPING, GameConfig.STALKER_LEAP_TIME)


func _land() -> void:
	position = landing
	_touch_down()
	# El golpe es el del salto: que no se sume el del contacto en el mismo instante
	reset_damage_cooldown()
	_strike(GameConfig.STALKER_LEAP_DAMAGE, landing, GameConfig.STALKER_LEAP_RADIUS)
	_leaps_left -= 1
	if _leaps_left > 0:
		_enter(State.AIMING, GameConfig.STALKER_AIM_TIME * GameConfig.STALKER_FURY_AIM)
		return
	if rank > 0:
		_claw()
	_leap_cooldown = _pause(GameConfig.STALKER_LEAP_COOLDOWN)
	_enter(State.TIRED, GameConfig.STALKER_TIRED_TIME)


## Marca zarpazos en cruz, el primero hacia la camioneta más cercana: no alcanza con esquivar justo.
func _claw() -> void:
	var player := Player.closest(prey, landing)
	var start := landing.angle_to_point(player.position) if player != null else 0.0
	for i in GameConfig.STALKER_CLAW_COUNT:
		var way := Vector2.from_angle(start + i * TAU / GameConfig.STALKER_CLAW_COUNT)
		set_blast(Blast.Kind.CLAW, landing + way * GameConfig.STALKER_CLAW_REACH, GameConfig.STALKER_CLAW_FUSE)


## Caen después que él, de a una, alrededor de donde estaba la camioneta.
func _send_shadows(target: Vector2) -> void:
	var start := position.angle_to_point(target)
	for i in GameConfig.STALKER_SHADOW_COUNT:
		var way := Vector2.from_angle(start + (i + 0.5) * TAU / GameConfig.STALKER_SHADOW_COUNT)
		set_blast(Blast.Kind.SHADOW, clamped_to_world(target + way * GameConfig.STALKER_SHADOW_REACH),
				GameConfig.STALKER_AIM_TIME + GameConfig.STALKER_LEAP_TIME + (i + 1) * GameConfig.STALKER_SHADOW_GAP)


func _touch_down() -> void:
	airborne = false
	if effects != null:
		effects.heavy_landing(landing, GameConfig.STALKER_LEAP_RADIUS)


func _roar() -> void:
	if effects != null:
		effects.howl(position)


func _enter(next: State, duration: float) -> void:
	state = next
	_state_timer = duration


## Cuánto lleva del salto, de 0 a 1.
func _progress() -> float:
	return clampf(1.0 - _state_timer / GameConfig.STALKER_LEAP_TIME, 0.0, 1.0)


func draw_ground(item: CanvasItem) -> void:
	super(item)
	for blast in blasts:
		if blast.kind == Blast.Kind.SHADOW and blast.fuse < GameConfig.STALKER_LEAP_TIME:
			var height := blast.fuse / GameConfig.STALKER_LEAP_TIME * SHADOW_HEIGHT
			figure.draw(item, _direction, _frame, blast.position - Vector2(0, height), SHADOW_COLOR)
	if is_warning():
		var total := GameConfig.STALKER_AIM_TIME + GameConfig.STALKER_LEAP_TIME
		var left := _state_timer + (GameConfig.STALKER_LEAP_TIME if state == State.AIMING else 0.0)
		_draw_warning(item, landing, GameConfig.STALKER_LEAP_RADIUS, 1.0 - left / total)


func _draw() -> void:
	var color := TIRED_COLOR if state == State.TIRED else FURY if enraged else Color.WHITE
	var lift := 0.0
	if state == State.LEAPING:
		lift = sin(_progress() * PI)
		figure.draw_shadow(self, Vector2.ZERO, 1.0 - lift * SHADOW_FADE)
		draw_set_transform(Vector2(0, -lift * GameConfig.STALKER_LEAP_HEIGHT))
		figure.draw(self, _direction, _frame, Vector2.ZERO, color)
	elif state == State.AIMING:
		figure.draw_shadow(self)
		# Se aplasta sin despegar los pies del piso
		draw_set_transform(Vector2(0, figure.feet * 0.22), 0.0, Vector2(1.1, 0.78))
		figure.draw(self, _direction, _frame, Vector2.ZERO, color)
		draw_set_transform(Vector2.ZERO)
	else:
		_draw_figure(color)
	var top := maxf(figure.head - 14.0, 18.0 - position.y)
	_draw_guard()
	_draw_boss_bar(top, top - 5.0, Color.from_rgba8(150, 60, 190), "⚔ %s ⚔" % title(), Color.from_rgba8(205, 150, 255))
	draw_set_transform(Vector2.ZERO)
