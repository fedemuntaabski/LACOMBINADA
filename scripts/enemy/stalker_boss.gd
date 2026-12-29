class_name StalkerBoss
extends Boss
## El Acechador: marca dónde va a caer y salta encima, y cada tanto aúlla para llamar saltadores. Furioso, encadena saltos.
## Transformado, se divide en copias que rodean la camioneta y pega una sola.
## Desde la segunda vez deja zarpazos que revientan alrededor y saltan con él unas sombras, una atrás de la otra.

enum State { WALKING, AIMING, LEAPING, HOWLING, TIRED }

## Un momento antes de saltar deja de corregir la puntería: ahí hay que esquivarlo.
const LOCK_TIME := 0.25
const HOWL_TIME := 0.9
## Cuánto se achica la sombra en lo más alto del salto.
const SHADOW_FADE := 0.55
const TIRED_COLOR := Color(0.74, 0.74, 0.82)
const SHADOW_COLOR := Color(0.72, 0.4, 1.0, 0.72)
## Las copias, hasta que se delata el verdadero: todas iguales. Y sus franjas.
const COPY_COLOR := Color(1.0, 0.62, 1.55, 0.92)
const COPY_LANE := Color(0.72, 0.4, 1.0)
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
var _rounds_left := 0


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
	_last_skin = Color(1.35, 0.72, 1.9)
	_aura = Color(0.66, 0.25, 1.0)
	_strength = scales.z
	_spawn(corner, scales)


func step(delta: float, player_position: Vector2) -> void:
	if not alive:
		return
	_cool_down(delta)
	_leap_cooldown -= delta
	_howl_cooldown -= delta
	_state_timer -= delta
	if is_busy():
		queue_redraw()
		return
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
	if _is_special_due():
		_rounds_left = GameConfig.STALKER_SPLIT_ROUNDS
		_split(player_position)
	elif _leap_cooldown <= 0.0 and distance < GameConfig.STALKER_LEAP_RANGE:
		_leaps_left = GameConfig.STALKER_FURY_LEAPS if enraged else GameConfig.STALKER_RANK_LEAPS if rank > 0 else 1
		_aim_at(player_position)
		_enter(State.AIMING, GameConfig.STALKER_AIM_TIME)
		if rank > 0:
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


## Si está en el aire, cae ahí mismo.
func _unleash() -> void:
	super()
	if state == State.LEAPING:
		landing = position
		_touch_down()
	_enter(State.TIRED, 0.0)


## Aparece con sus copias alrededor de `target`, cada vez con el verdadero en otro lado.
func _split(target: Vector2) -> void:
	_rounds_left -= 1
	_start_special(target, randf() * TAU)


## Dónde aparece la copia número `index`. La 0 es él.
func copy_start(index: int) -> Vector2:
	return clamped_to_world(special_center + Vector2.from_angle(special_angle + index * TAU / GameConfig.STALKER_SPLIT_COPIES) * GameConfig.STALKER_SPLIT_REACH)


## Hasta dónde llega: cruza de lado a lado por el medio.
func copy_end(index: int) -> Vector2:
	return clamped_to_world(special_center * 2.0 - copy_start(index))


func begin_special(center: Vector2, angle: float, late := 0.0) -> void:
	super(center, angle, late)
	airborne = true
	if effects != null:
		effects.vanish(position, COPY_LANE)
		for i in GameConfig.STALKER_SPLIT_COPIES:
			effects.vanish(copy_start(i), COPY_LANE)


func special_length() -> float:
	return GameConfig.STALKER_SPLIT_HIDE + GameConfig.STALKER_SPLIT_AIM + GameConfig.STALKER_SPLIT_DASH


func _step_special(delta: float) -> void:
	var start := copy_start(0)
	var end := copy_end(0)
	var before := special_time - GameConfig.STALKER_SPLIT_HIDE
	var run := before - GameConfig.STALKER_SPLIT_AIM
	position = start.lerp(end, clampf(run / GameConfig.STALKER_SPLIT_DASH, 0.0, 1.0))
	_direction = Figure.direction_of(end - start, _direction)
	if effects != null and before >= 0.0 and before < delta:
		for i in range(1, GameConfig.STALKER_SPLIT_COPIES):
			effects.vanish(copy_start(i), COPY_LANE)
	if run < 0.0 or run >= delta:
		return
	for player in players:
		if player.alive and threatens(player.position):
			player.damage(boosted(GameConfig.STALKER_SPLIT_DAMAGE * _strength), NAMES[type])


## Hasta que se delata no se sabe cuál es.
func threatens(point: Vector2, _ahead := 0.0, margin := 0.0) -> bool:
	return special_time > GameConfig.STALKER_SPLIT_HIDE and distance_to_line(point, copy_start(0), copy_end(0)) < GameConfig.STALKER_SPLIT_WIDTH + margin


func _end_special() -> void:
	airborne = false
	reset_damage_cooldown()
	if effects != null:
		effects.heavy_landing(position, 60.0)
	var player := Player.closest(prey, position)
	if _rounds_left > 0 and player != null and not mirrored:
		_split(player.position)
		return
	super()
	if not mirrored:
		_enter(State.TIRED, GameConfig.STALKER_TIRED_TIME)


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


## Las franjas por las que van a cruzar las copias. Cuando se delata el verdadero queda solo la suya, en rojo.
func _draw_copy_lanes(item: CanvasItem) -> void:
	var before := special_time - GameConfig.STALKER_SPLIT_HIDE
	var fade := clampf(1.0 - before / 0.2, 0.0, 1.0)
	for i in GameConfig.STALKER_SPLIT_COPIES:
		if i > 0 and fade > 0.0:
			_draw_lane(item, copy_start(i), copy_end(i), GameConfig.STALKER_SPLIT_WIDTH * 0.85, 0.0, Color(COPY_LANE, fade))
	if before < 0.0:
		_draw_lane(item, copy_start(0), copy_end(0), GameConfig.STALKER_SPLIT_WIDTH * 0.85, 0.0, COPY_LANE)
	else:
		# Dos veces: tiene que ser lo que más se ve
		for i in 2:
			_draw_lane(item, copy_start(0), copy_end(0), GameConfig.STALKER_SPLIT_WIDTH * 0.85, before / GameConfig.STALKER_SPLIT_AIM)


## Agazapados alrededor de la camioneta. Los falsos se deshacen cuando se delata el verdadero.
func _draw_copies() -> void:
	var before := special_time - GameConfig.STALKER_SPLIT_HIDE
	var run := before - GameConfig.STALKER_SPLIT_AIM
	var fade := clampf(1.0 - before / 0.25, 0.0, 1.0)
	var squash := Vector2(1.1, 0.78) if run < 0.0 else Vector2(1.0, 1.0)
	for i in range(1, GameConfig.STALKER_SPLIT_COPIES):
		if fade > 0.0:
			var start := copy_start(i)
			_transform_body(start - position, squash)
			figure.draw_shadow(self, Vector2.ZERO, fade)
			figure.draw(self, Figure.direction_of(copy_end(i) - start, 0), _frame, Vector2.ZERO, Color(COPY_COLOR, COPY_COLOR.a * fade))
	_transform_body(Vector2.ZERO, squash)
	figure.draw_shadow(self)
	if run > 0.0:
		var way := copy_start(0).direction_to(copy_end(0))
		for i: int in [3, 2, 1]:
			figure.draw(self, _direction, _frame, -way * i * 34.0, Color(COPY_COLOR, 0.17 * (4 - i)))
	figure.draw(self, _direction, _frame, Vector2.ZERO, COPY_COLOR if before < 0.0 else Color(2.1, 0.75, 0.75))
	draw_set_transform(Vector2.ZERO)


func draw_ground(item: CanvasItem) -> void:
	super(item)
	if special_time >= 0.0:
		_draw_copy_lanes(item)
	for blast in blasts:
		if blast.kind == Blast.Kind.SHADOW and blast.fuse < GameConfig.STALKER_LEAP_TIME:
			var height := blast.fuse / GameConfig.STALKER_LEAP_TIME * SHADOW_HEIGHT
			figure.draw(item, _direction, _frame, blast.position - Vector2(0, height), SHADOW_COLOR)
	if is_warning():
		var total := GameConfig.STALKER_AIM_TIME + GameConfig.STALKER_LEAP_TIME
		var left := _state_timer + (GameConfig.STALKER_LEAP_TIME if state == State.AIMING else 0.0)
		_draw_warning(item, landing, GameConfig.STALKER_LEAP_RADIUS, 1.0 - left / total)


func _draw() -> void:
	if special_time >= 0.0:
		_draw_copies()
		if special_time < GameConfig.STALKER_SPLIT_HIDE:
			return  # la barra lo delataría
		_draw_bar()
		return
	var color := _body_color(TIRED_COLOR if state == State.TIRED else Color.WHITE)
	var lift := 0.0
	_draw_aura()
	if unleashed:
		# Ya se le despegan dos sombras
		for side: int in [-1, 1]:
			_transform_body(Vector2(side * (16.0 + 8.0 * sin(_aura_time * 3.0)), 0))
			figure.draw(self, _direction, _frame, Vector2.ZERO, Color(COPY_COLOR, 0.35))
		draw_set_transform(Vector2.ZERO)
	if state == State.LEAPING:
		lift = sin(_progress() * PI)
		figure.draw_shadow(self, Vector2.ZERO, 1.0 - lift * SHADOW_FADE)
		_transform_body(Vector2(0, -lift * GameConfig.STALKER_LEAP_HEIGHT))
		figure.draw(self, _direction, _frame, Vector2.ZERO, color)
	elif state == State.AIMING:
		figure.draw_shadow(self)
		# Se aplasta sin despegar los pies del piso
		_transform_body(Vector2.ZERO, Vector2(1.1, 0.78))
		figure.draw(self, _direction, _frame, Vector2.ZERO, color)
		draw_set_transform(Vector2.ZERO)
	else:
		_transform_body()
		_draw_figure(color)
		draw_set_transform(Vector2.ZERO)
	_draw_guard()
	_draw_bar()
	draw_set_transform(Vector2.ZERO)


func _draw_bar() -> void:
	var top := maxf(_head() - 14.0, 18.0 - position.y)
	_draw_boss_bar(top, top - 5.0, Color.from_rgba8(150, 60, 190), "⚔ %s ⚔" % title(), Color.from_rgba8(205, 150, 255))
