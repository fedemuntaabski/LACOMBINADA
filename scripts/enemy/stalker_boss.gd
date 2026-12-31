class_name StalkerBoss
extends Boss
## El Acechador: caza. Le pone el ojo a una camioneta (a la que está más sola), se vuelve casi invisible y la rodea: solo se
## ven sus huellas. Si alguien se le tira encima lo descubre, y queda atontado y blando. Si no, aparece por la espalda y cruza de un
## zarpazo, a una camioneta y después a la otra. Entre cacería y cacería salta de una en una, y aúlla para llamar saltadores.
## Transformado, se divide en copias que rodean la camioneta y pega una sola.
## Desde la segunda vez deja zarpazos que revientan alrededor y saltan con él unas sombras, una atrás de la otra.

enum State { WALKING, AIMING, LEAPING, HOWLING, TIRED, HUNTING, LURKING, POUNCING }

## Un momento antes de saltar deja de corregir la puntería: ahí hay que esquivarlo.
const LOCK_TIME := 0.25
const HOWL_TIME := 0.7
## Lo más que dura un estado: así viaja su reloj en un byte.
const MAX_STATE := 4.0
## Se suma al estado cuando viaja: lo descubrieron.
const CAUGHT_FLAG := 128
## Lo que tarda en desaparecer: hasta ahí se aleja rápido y no se lo puede descubrir.
const HIDE_TIME := 0.6
## Escondido: cuánto se lo ve, cada cuánto se le escapa un brillo y cuánto dura.
const GHOST := 0.1
const GLINT_EVERY := 0.9
const GLINT_TIME := 0.16
## Huellas: cuántas quedan, cada cuántos píxeles y cuánto duran.
const PRINTS := 26
const PRINT_GAP := 30.0
const PRINT_TIME := 1.7
## Lo que queda marcado en el piso después de cruzar.
const SCAR_TIME := 0.9
## Todo lo suyo es violeta.
const HUNT := Color(0.74, 0.36, 1.0)
const EYE_HEIGHT := 132.0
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
var _leap_cooldown := 5.0
var _hunt_cooldown := 1.2
var _howl_cooldown := 5.0
var _leaps_left := 0
var _takeoff := Vector2.ZERO
var _rounds_left := 0
## A cuál le puso el ojo: su lugar en `prey`, o -1.
var _mark := -1
var _pounces_left := 0
## A quién le toca el próximo salto.
var _turn := 0
## Hacia qué lado da la vuelta.
var _orbit := 1.0
## Lo descubrieron mientras cazaba: recibe más daño hasta que se recupera.
var _is_caught := false
## Las huellas, en ronda: lugar (x, y) y cuándo la dejó (z).
var _prints := PackedVector3Array()
var _next_print := 0
var _last_print := Vector2.ZERO
var _clock := 0.0
## El último zarpazo.
var _scar_from := Vector2.ZERO
var _scar_to := Vector2.ZERO
var _scar_time := 0.0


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
	_prints.resize(PRINTS)
	_prints.fill(Vector3(0, 0, -PRINT_TIME))
	_spawn(corner, scales)


func step(delta: float, player_position: Vector2) -> void:
	if not alive:
		return
	_cool_down(delta)
	_leap_cooldown -= delta
	_howl_cooldown -= delta
	_hunt_cooldown -= delta
	_state_timer -= delta
	_advance(delta)
	if is_busy():
		queue_redraw()
		return
	match state:
		State.WALKING:
			_walk(delta, player_position)
		State.AIMING:
			if _state_timer > LOCK_TIME:
				_aim_at(_leap_target(player_position))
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
				_is_caught = false
				_enter(State.WALKING, 0.0)
		State.HUNTING:
			_hunt(delta)
		State.LURKING:
			if _state_timer > LOCK_TIME:
				_aim_pounce()
			if _state_timer <= 0.0:
				_enter(State.POUNCING, GameConfig.STALKER_POUNCE_TIME)
		State.POUNCING:
			_pounce()
	_clamp_to_world()
	queue_redraw()


## Escondido o recién descubierto, los golpes no le duelen igual.
func take_damage(amount: float) -> void:
	super(amount * (GameConfig.STALKER_HIDDEN_DAMAGE if state == State.HUNTING else GameConfig.STALKER_CAUGHT_DAMAGE if _is_caught else 1.0))


## Si el círculo donde va a caer está marcado en el piso.
func is_warning() -> bool:
	return alive and (state == State.AIMING or state == State.LEAPING)


func write_state(packet: Packet) -> void:
	super(packet)
	packet.add_byte(state | (CAUGHT_FLAG if _is_caught else 0))
	packet.add_ratio(maxf(0.0, _state_timer) / MAX_STATE)
	packet.add_point(landing)
	packet.add_point(_takeoff)
	packet.add_byte(_mark + 1)


func read_state(packet: Packet) -> void:
	super(packet)
	var header := packet.read_byte()
	var next := mini(header & ~CAUGHT_FLAG, State.POUNCING) as State
	var time_left := packet.read_ratio() * MAX_STATE
	var target := packet.read_point()
	var start := packet.read_point()
	var mark := packet.read_byte() - 1
	if packet.broken:
		return
	_mark = mark
	_mirror_hunt(next, start, target, header & CAUGHT_FLAG != 0)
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
	if state == State.LURKING:
		position = _takeoff
	elif state == State.POUNCING:
		position = _takeoff.lerp(landing, _pounce_progress())
	_advance(delta)
	queue_redraw()


## Lo que hay que mostrar cuando el anfitrión dice que empezó a cazar, que apareció en otro lado o que lo descubrieron.
func _mirror_hunt(next: State, start: Vector2, target: Vector2, caught: bool) -> void:
	var was_hidden := _is_stealthy(state)
	if _is_stealthy(next):
		airborne = true
	elif was_hidden:
		airborne = false
	if next == State.HUNTING and state != State.HUNTING:
		_vanish(position)
	elif next == State.LURKING and (state != State.LURKING or start.distance_to(_takeoff) > 8.0):
		position = start
		_vanish(start)
	elif next == State.POUNCING and state != State.POUNCING:
		_leave_scar(start, target)
	if caught and not _is_caught:
		_show_caught()
	_is_caught = caught
	if _is_stealthy(next):
		_takeoff = start


static func _is_stealthy(which: State) -> bool:
	return which == State.HUNTING or which == State.LURKING or which == State.POUNCING


func _facing(way: Vector2) -> Vector2:
	if state == State.LURKING or state == State.POUNCING:
		return landing - _takeoff
	return landing - position if is_warning() else way


func _walk(delta: float, player_position: Vector2) -> void:
	var distance := position.distance_to(player_position)
	if _is_special_due():
		_rounds_left = GameConfig.STALKER_SPLIT_ROUNDS
		_split(player_position)
	elif _hunt_cooldown <= 0.0 and _count_prey() > 0 and distance < GameConfig.STALKER_HUNT_RANGE:
		_start_hunt()
	elif _leap_cooldown <= 0.0 and distance < GameConfig.STALKER_LEAP_RANGE:
		_leaps_left = GameConfig.STALKER_FURY_LEAPS if enraged else GameConfig.STALKER_RANK_LEAPS if rank > 0 else mini(2, maxi(1, _count_prey()))
		_turn += 1
		_aim_at(_leap_target(player_position))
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


## La marca a la que está más sola, y desaparece.
func _start_hunt() -> void:
	_mark = _loneliest()
	_pounces_left = mini(2, _count_prey()) + int(enraged) + mini(rank, 1)
	_orbit = 1.0 if randf() < 0.5 else -1.0
	airborne = true
	_vanish(position)
	_enter(State.HUNTING, GameConfig.STALKER_HUNT_TIME)


## El lugar en `prey` de la que tiene más lejos a su compañera más cercana. Jugando solo, la única.
func _loneliest() -> int:
	var best := -1
	var best_gap := -1.0
	for i in prey.size():
		if not prey[i].alive:
			continue
		var gap := INF
		for mate in prey:
			if mate != prey[i] and mate.alive:
				gap = minf(gap, mate.position.distance_to(prey[i].position))
		if gap > best_gap:
			best = i
			best_gap = gap
	return best


## La camioneta marcada, o null si ya no está en pie.
func marked() -> Player:
	return prey[_mark] if _mark >= 0 and _mark < prey.size() and prey[_mark].alive else null


## Da vueltas alrededor de su presa sin escaparse de quien lo encara: se lo descubre tirándosele encima.
func _hunt(delta: float) -> void:
	var target := marked()
	if target == null:
		_end_hunt(0.0)
		return
	var way := target.position.direction_to(position)
	var gap := target.position.distance_to(position)
	var advance := Vector2.ZERO
	if _state_timer > GameConfig.STALKER_HUNT_TIME - HIDE_TIME:
		advance = way * clampf(GameConfig.STALKER_HUNT_REACH - gap, -1.0, 1.0) * GameConfig.STALKER_HUNT_SPEED * 1.3
	elif gap > GameConfig.STALKER_HUNT_REACH + 20.0:
		advance = -way * GameConfig.STALKER_HUNT_SPEED
	advance += way.orthogonal() * _orbit * GameConfig.STALKER_HUNT_TURN
	var before := position
	position = clamped_to_world(position + advance * delta)
	if before.distance_to(position) < advance.length() * delta * 0.4:
		_orbit = -_orbit  # contra un borde, da la vuelta
	_animate_walk(advance, advance.length() * delta)
	if _state_timer < GameConfig.STALKER_HUNT_TIME - HIDE_TIME:
		for player in prey:
			if player.alive and player.position.distance_to(position) < GameConfig.STALKER_HUNT_FIND:
				_is_caught = true
				_show_caught()
				_end_hunt(GameConfig.STALKER_CAUGHT_TIME)
				return
	if _state_timer <= 0.0:
		_lurk(1.0)


## Aparece por la espalda de su presa y le apunta. Contra un borde, por el costado que tenga lugar.
func _lurk(haste: float) -> void:
	var target := marked()
	if target == null:
		_end_hunt(0.0)
		return
	var back := Vector2.DOWN.rotated(target.rotation)
	var place := target.position
	for i in 4:
		var turn: float = [0.0, 0.5, -0.5, 1.0][i]
		place = clamped_to_world(target.position + back.rotated(turn * PI) * GameConfig.STALKER_LURK_REACH)
		if place.distance_to(target.position) > GameConfig.STALKER_LURK_REACH * 0.8:
			break
	position = place
	_takeoff = place
	_vanish(place)
	_aim_pounce()
	_enter(State.LURKING, GameConfig.STALKER_LURK_TIME * haste)


func _aim_pounce() -> void:
	var target := marked()
	if target == null:
		return
	landing = clamped_to_world(_takeoff + _takeoff.direction_to(target.position) * GameConfig.STALKER_POUNCE_LENGTH)
	_direction = Figure.direction_of(landing - _takeoff, _direction)


## Cruza de punta a punta. Al terminar pasa a la que sigue: nadie se queda mirando.
func _pounce() -> void:
	if _scar_time <= 0.0 or _scar_from != _takeoff:
		_leave_scar(_takeoff, landing)
	position = _takeoff.lerp(landing, _pounce_progress())
	for i in players.size():
		if players[i].alive and players[i].position.distance_to(position) < GameConfig.STALKER_POUNCE_WIDTH:
			_graze(i, GameConfig.STALKER_POUNCE_DAMAGE, 0.5)
	if _state_timer > 0.0:
		return
	_pounces_left -= 1
	for i in prey.size():
		var next := (_mark + 1 + i) % prey.size()
		if prey[next].alive:
			_mark = next
			break
	if _pounces_left > 0:
		_lurk(GameConfig.STALKER_LURK_HASTE)
	else:
		_end_hunt(GameConfig.STALKER_TIRED_TIME)


func _end_hunt(rest: float) -> void:
	_mark = -1
	airborne = false
	reset_damage_cooldown()
	_hunt_cooldown = _pause(GameConfig.STALKER_HUNT_COOLDOWN)
	_leap_cooldown = maxf(_leap_cooldown, rest + 0.8)
	_enter(State.TIRED, rest)


func _pounce_progress() -> float:
	return clampf(1.0 - _state_timer / GameConfig.STALKER_POUNCE_TIME, 0.0, 1.0)


func _vanish(place: Vector2) -> void:
	if effects != null:
		effects.vanish(place, HUNT)


func _show_caught() -> void:
	if effects != null:
		effects.unmasked(position, size)


func _leave_scar(from: Vector2, to: Vector2) -> void:
	_scar_from = from
	_scar_to = to
	_scar_time = SCAR_TIME
	if effects != null:
		effects.slash(from, to, HUNT)


## Las huellas y las marcas, que corren igual en todas las computadoras.
func _advance(delta: float) -> void:
	_clock += delta
	_scar_time -= delta
	if state == State.HUNTING and position.distance_to(_last_print) > PRINT_GAP:
		_prints[_next_print] = Vector3(position.x, position.y + figure.feet * 0.8, _clock)
		_next_print = (_next_print + 1) % PRINTS
		_last_print = position


## Va saltando de una camioneta a otra, si las tiene a tiro.
func _leap_target(player_position: Vector2) -> Vector2:
	var target := _prey_for(_turn)
	return target.position if target != null and target.position.distance_to(position) < GameConfig.STALKER_LEAP_RANGE * 1.25 else player_position


## Mientras se esconde conviene ir a buscarlo.
func goal_for(point: Vector2) -> Vector2:
	var is_hidden := state == State.HUNTING and _state_timer < GameConfig.STALKER_HUNT_TIME - HIDE_TIME
	return position if is_hidden and point.distance_to(position) < GameConfig.STALKER_HUNT_REACH * 1.4 else Vector2.INF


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
		_turn += 1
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
	airborne = false
	_mark = -1
	_is_caught = false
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
		if player.alive and _is_on_split(player.position):
			player.damage(boosted(GameConfig.STALKER_SPLIT_DAMAGE * _strength), NAMES[type])


## La franja por la que va a cruzar, y en las copias la del verdadero.
func threatens(point: Vector2, _ahead := 0.0, margin := 0.0) -> bool:
	if (state == State.LURKING or state == State.POUNCING) and distance_to_line(point, _takeoff, landing) < GameConfig.STALKER_POUNCE_WIDTH + margin:
		return true
	return _is_on_split(point, margin)


## Hasta que se delata no se sabe cuál es.
func _is_on_split(point: Vector2, margin := 0.0) -> bool:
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


## El rastro de tres garras: es lo que se dibuja antes de que cruce, y lo que queda después.
func _draw_claws(item: CanvasItem, from: Vector2, to: Vector2, progress: float, color: Color) -> void:
	var way := from.direction_to(to)
	var side := way.orthogonal()
	var length := from.distance_to(to)
	for claw: int in [-1, 0, 1]:
		# La del medio va adelantada, y todas terminan en punta
		var reach := length * clampf(progress * 1.12 - absi(claw) * 0.12, 0.0, 1.0)
		var start := from + side * claw * GameConfig.STALKER_POUNCE_WIDTH * 0.62
		for piece in 5:
			var tip := (piece + 1) / 5.0
			_stroke(item, start + way * reach * piece / 5.0, start + way * reach * tip, 19.0 - piece * 3.4, color)
	item.draw_set_transform(Vector2.ZERO)


## Las huellas, que brillan recién hechas y se apagan.
func _draw_prints(item: CanvasItem) -> void:
	for i in PRINTS:
		var fade := 1.0 - (_clock - _prints[i].z) / PRINT_TIME
		if fade <= 0.0:
			continue
		var place := Vector2(_prints[i].x + (7.0 if i % 2 == 0 else -7.0), _prints[i].y)
		DrawUtil.disc(item, place, 17.0, Color(HUNT, 0.25 * fade))
		DrawUtil.disc(item, place, 7.0, Color(0.93, 0.78, 1.0, 0.95 * fade))
		for toe: int in [-1, 0, 1]:
			DrawUtil.disc(item, place + Vector2(toe * 6.5, -8.0 - 2.0 * (1 - absi(toe))), 3.0, Color(0.93, 0.78, 1.0, 0.95 * fade))


## La mira que se le cierra en el piso a la camioneta que caza.
func _draw_mark_ring(item: CanvasItem, center: Vector2) -> void:
	var beat := fposmod(_clock * 1.25, 1.0)
	item.draw_arc(center, 150.0 - 62.0 * beat, 0.0, TAU, 40, Color(HUNT, beat * 0.8), 4.0)
	for i in 4:
		var turn := i * TAU / 4.0 + _clock * 1.4
		item.draw_arc(center, 90.0, turn, turn + 0.9, 12, Color(0.86, 0.6, 1.0, 0.95), 6.0)
		_draw_chevron(item, center + Vector2.from_angle(turn + 0.45) * 80.0, turn + 0.45 + PI, 16.0, Color(0.93, 0.78, 1.0, 0.95))
	item.draw_set_transform(Vector2.ZERO)


## El ojo que le puso encima. La pupila mira hacia donde está él: es la pista para encontrarlo.
func _draw_eye(center: Vector2, looks_at: Vector2) -> void:
	var blink := 1.0 if fposmod(_clock, 1.9) > 0.12 else 0.15
	var half := Vector2(31, 19 * blink)
	DrawUtil.disc(self, center, 44.0, Color(HUNT, 0.28 + 0.1 * sin(_clock * 8.0)))
	DrawUtil.oval(self, Rect2(center - half - Vector2(5, 5), (half + Vector2(5, 5)) * 2.0), Color(0.09, 0.02, 0.14))
	DrawUtil.oval(self, Rect2(center - half, half * 2.0), Color(0.9, 0.72, 1.0))
	if blink < 1.0:
		return
	var look := center + center.direction_to(looks_at) * Vector2(14, 6)
	DrawUtil.disc(self, look, 13.0, HUNT)
	DrawUtil.oval(self, Rect2(look - Vector2(4, 11), Vector2(8, 22)), Color(0.05, 0.0, 0.08))
	DrawUtil.disc(self, look + Vector2(-4, -5), 2.5, Color.WHITE)


func _draw_blast(item: CanvasItem, blast: Blast, progress: float) -> void:
	if blast.kind == Blast.Kind.CLAW:
		var way := Vector2.from_angle(blast.position.angle_to_point(landing) + 0.9) * blast.radius
		DrawUtil.disc(item, blast.position, blast.radius, Color(HUNT, 0.17))
		for i: int in [-1, 0, 1]:
			var side := way.orthogonal() * 0.42 * i
			var from := blast.position - way * 0.85 + side
			_stroke(item, from, from.lerp(blast.position + way * 0.85 + side, progress), 10.0, Color(0.9, 0.7, 1.0, 0.9))
		item.draw_set_transform(Vector2.ZERO)
		return
	_draw_paw(item, blast.position, blast.radius, progress)


## Una garra abierta donde va a caer.
func _draw_paw(item: CanvasItem, center: Vector2, radius: float, progress: float) -> void:
	DrawUtil.disc(item, center, radius, Color(HUNT, 0.2))
	DrawUtil.disc(item, center, radius * progress, Color(HUNT, 0.2))
	item.draw_arc(center, radius, 0.0, TAU, 44, Color(0.86, 0.6, 1.0, 0.85), 4.0)
	var ink := Color(0.93, 0.78, 1.0, 0.35 + 0.5 * progress)
	DrawUtil.oval(item, Rect2(center + Vector2(-0.3, -0.08) * radius, Vector2(0.6, 0.5) * radius), ink)
	for i in 4:
		var toe := Vector2.from_angle(-PI * (0.2 + i * 0.2)) * radius
		DrawUtil.disc(item, center + toe * 0.46, radius * 0.12, ink)
		_stroke(item, center + toe * 0.56, center + toe * 0.82, radius * 0.07, ink)
	item.draw_set_transform(Vector2.ZERO)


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
	_draw_prints(item)
	if _scar_time > 0.0:
		var fade := _scar_time / SCAR_TIME
		_draw_claws(item, _scar_from, _scar_to, 1.0, Color(0.1, 0.02, 0.14, 0.75 * fade))
		_draw_claws(item, _scar_from, _scar_to, 1.0, Color(0.95, 0.75, 1.0, maxf(0.0, fade * 2.0 - 1.0)))
	var target := marked()
	if target != null and state == State.HUNTING:
		_draw_mark_ring(item, target.position)
	if state == State.LURKING:
		var ready := 1.0 - _state_timer / GameConfig.STALKER_LURK_TIME
		var is_locked := _state_timer < LOCK_TIME
		_draw_lane(item, _takeoff, landing, GameConfig.STALKER_POUNCE_WIDTH, ready, Color(HUNT, 1.3))
		_draw_claws(item, _takeoff, landing, ready, Color(1.0, 0.92, 1.0, 0.95) if is_locked else Color(0.86, 0.6, 1.0, 0.7))
	if special_time >= 0.0:
		_draw_copy_lanes(item)
	for blast in blasts:
		if blast.kind == Blast.Kind.SHADOW and blast.fuse < GameConfig.STALKER_LEAP_TIME:
			var height := blast.fuse / GameConfig.STALKER_LEAP_TIME * SHADOW_HEIGHT
			figure.draw(item, _direction, _frame, blast.position - Vector2(0, height), SHADOW_COLOR)
	if is_warning():
		var total := GameConfig.STALKER_AIM_TIME + GameConfig.STALKER_LEAP_TIME
		var left := _state_timer + (GameConfig.STALKER_LEAP_TIME if state == State.AIMING else 0.0)
		_draw_paw(item, landing, GameConfig.STALKER_LEAP_RADIUS, clampf(1.0 - left / total, 0.0, 1.0))


func _draw() -> void:
	if special_time >= 0.0:
		_draw_copies()
		if special_time < GameConfig.STALKER_SPLIT_HIDE:
			return  # la barra lo delataría
		_draw_bar()
		return
	if _is_stealthy(state):
		_draw_stealthy()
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
	if _is_caught:
		for i in 4:
			var star := Vector2.from_angle(_clock * 5.0 + i * TAU / 4.0) * Vector2(38, 13) + Vector2(0, _head() + 4.0)
			DrawUtil.disc(self, star, 11.0, Color(1.0, 0.85, 0.3, 0.35))
			DrawUtil.disc(self, star, 5.0, Color(1.0, 0.95, 0.6))
	draw_set_transform(Vector2.ZERO)


## Cazando es un reflejo en el aire; cuando aparece por la espalda, primero se le ven los ojos.
func _draw_stealthy() -> void:
	var target := marked()
	if state == State.HUNTING:
		var age := GameConfig.STALKER_HUNT_TIME - _state_timer
		var seen := maxf(GHOST, 1.0 - age / 0.35)
		if fposmod(age, GLINT_EVERY) < GLINT_TIME:
			seen = maxf(seen, 0.4)
		figure.draw_shadow(self, Vector2.ZERO, seen)
		_transform_body()
		figure.draw(self, _direction, _frame, Vector2.ZERO, Color(COPY_COLOR, seen))
		draw_set_transform(Vector2.ZERO)
	else:
		var way := _takeoff.direction_to(landing)
		_transform_body(Vector2.ZERO, Vector2(1.12, 0.76) if state == State.LURKING else Vector2.ONE)
		figure.draw_shadow(self)
		if state == State.POUNCING:
			for i: int in [4, 3, 2, 1]:
				figure.draw(self, _direction, _frame, -way * i * 40.0, Color(COPY_COLOR, 0.14 * (5 - i)))
		figure.draw(self, _direction, _frame, Vector2.ZERO, _body_color(Color(1.25, 0.8, 1.6)))
		draw_set_transform(Vector2.ZERO)
		_draw_bar()
	if target != null:
		_draw_eye(target.position - position - Vector2(0, EYE_HEIGHT), Vector2.ZERO)


func _draw_bar() -> void:
	var top := maxf(_head() - 14.0, 18.0 - position.y)
	_draw_boss_bar(top, top - 5.0, Color.from_rgba8(150, 60, 190), "⚔ %s ⚔" % title(), Color.from_rgba8(205, 150, 255))
