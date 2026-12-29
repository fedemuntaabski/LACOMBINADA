class_name LeaperZombie
extends Enemy
## Corre hasta estar cerca, se agazapa y salta adonde estaba la camioneta. Después queda agotado un rato.

## Se agazapó para caer en `target`.
signal leapt(enemy: Enemy, target: Vector2)
## Cayó.
signal landed(center: Vector2)

enum State { RUNNING, CROUCHING, LEAPING, TIRED }

const WARNING := Color(1.0, 0.16, 0.08)
const TIRED_COLOR := Color(0.72, 0.72, 0.8)
## Cuánto se achica la sombra en lo más alto del salto.
const SHADOW_FADE := 0.5

var state := State.RUNNING
## Las camionetas de la partida: al caer les pega a todas las que alcanza.
var players: Array[Player] = []
## Dónde va a caer: queda fijo desde que se agazapa.
var landing := Vector2.ZERO

## Cuánto abarca al caer.
var leap_radius := GameConfig.LEAPER_LEAP_RADIUS

var _leap_damage := 0.0
var _state_timer := 0.0
var _takeoff := Vector2.ZERO


func _init(corner: Vector2, scales := Vector3.ONE) -> void:
	type = Type.LEAPER
	max_health = GameConfig.LEAPER_ZOMBIE_HEALTH
	speed = GameConfig.LEAPER_ZOMBIE_SPEED
	size = GameConfig.LEAPER_ZOMBIE_SIZE
	damage = GameConfig.LEAPER_ZOMBIE_DAMAGE
	xp = GameConfig.XP_LEAPER_ZOMBIE
	figure = Figure.leaper
	_leap_damage = GameConfig.LEAPER_LEAP_DAMAGE * scales.z
	_spawn(corner, scales)


func promote() -> void:
	super()
	_leap_damage *= GameConfig.ELITE_DAMAGE
	leap_radius *= GameConfig.ELITE_SIZE


func step(delta: float, player_position: Vector2) -> void:
	if not alive:
		return
	if state == State.RUNNING:
		super(delta, player_position)
		if get_position().distance_squared_to(player_position) <= GameConfig.LEAPER_LEAP_RANGE * GameConfig.LEAPER_LEAP_RANGE:
			_crouch(player_position)
			leapt.emit(self, landing)
		return
	_cool_down(delta)
	_advance(delta)
	if state == State.LEAPING:
		position = _takeoff.lerp(landing, _progress())


## Se agazapó en la computadora del anfitrión.
func mirror_leap(target: Vector2) -> void:
	_crouch(target)


func follow(delta: float, target: Vector2, blend: float) -> void:
	super(delta, target, blend)
	if alive and state != State.RUNNING:
		_advance(delta)


## Si se lo ve venir: el círculo del piso está marcado.
func is_warning() -> bool:
	return alive and (state == State.CROUCHING or state == State.LEAPING)


func push(way: Vector2) -> void:
	if not airborne:
		super(way)


func _crouch(target: Vector2) -> void:
	landing = clamped_to_world(target)
	_direction = Figure.direction_of(landing - position, _direction)
	marks_ground = true
	airborne = false
	_enter(State.CROUCHING, GameConfig.LEAPER_CROUCH_TIME)


func _enter(next: State, duration: float) -> void:
	state = next
	_state_timer = duration
	queue_redraw()


func _advance(delta: float) -> void:
	_state_timer -= delta
	if state == State.LEAPING and view.has_point(position):
		queue_redraw()
	if _state_timer > 0.0:
		return
	match state:
		State.CROUCHING:
			_takeoff = position
			airborne = true
			_enter(State.LEAPING, GameConfig.LEAPER_LEAP_TIME)
		State.LEAPING:
			_land()
		State.TIRED:
			_enter(State.RUNNING, 0.0)


func _land() -> void:
	airborne = false
	marks_ground = false
	_enter(State.TIRED, GameConfig.LEAPER_TIRED_TIME)
	if effects != null and view.has_point(landing):
		for i in 6:
			effects.charge_dust(landing, Vector2.from_angle(i * TAU / 6.0))
	if mirrored:
		return
	position = landing
	# El golpe es el del salto: que no se sume el del contacto en el mismo instante
	reset_damage_cooldown()
	for player in players:
		if player.alive and landing.distance_to(player.position) <= leap_radius:
			player.damage(boosted(_leap_damage), NAMES[type])
	landed.emit(landing)


## Cuánto lleva del salto, de 0 a 1.
func _progress() -> float:
	return clampf(1.0 - _state_timer / GameConfig.LEAPER_LEAP_TIME, 0.0, 1.0)


func draw_ground(item: CanvasItem) -> void:
	if not is_warning():
		return
	var total := GameConfig.LEAPER_CROUCH_TIME + GameConfig.LEAPER_LEAP_TIME
	var left := _state_timer + (GameConfig.LEAPER_LEAP_TIME if state == State.CROUCHING else 0.0)
	DrawUtil.disc(item, landing, leap_radius, Color(WARNING, 0.16))
	DrawUtil.disc(item, landing, leap_radius * clampf(1.0 - left / total, 0.0, 1.0), Color(WARNING, 0.22))


func _draw() -> void:
	match state:
		State.CROUCHING:
			figure.draw_shadow(self)
			# Se aplasta sin despegar los pies del piso
			draw_set_transform(Vector2(0, figure.feet * 0.25), 0.0, Vector2(1.12, 0.75))
			figure.draw(self, _direction, _frame, Vector2.ZERO, tint)
			draw_set_transform(Vector2.ZERO)
		State.LEAPING:
			var lift := sin(_progress() * PI)
			figure.draw_shadow(self, Vector2.ZERO, 1.0 - lift * SHADOW_FADE)
			draw_set_transform(Vector2(0, -lift * GameConfig.LEAPER_LEAP_HEIGHT))
			figure.draw(self, _direction, _frame, Vector2.ZERO, tint)
			_draw_health_bar()
			draw_set_transform(Vector2.ZERO)
			return
		State.TIRED:
			_draw_figure(TIRED_COLOR)
		_:
			_draw_figure()
	_draw_health_bar()
