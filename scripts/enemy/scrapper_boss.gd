class_name ScrapperBoss
extends Boss
## El Chatarrero: tira abanicos de chatarra hacia la camioneta y, cada tanto, una ronda para todos lados.
## Mientras conserva las chapas aguanta más; furioso las pierde y tira el doble.

## Tiró una tanda desde ahí: la misma cuenta la repite cada invitado.
signal volley_thrown(center: Vector2, angle: float, is_ring: bool)

enum State { WALKING, AIMING, TIRED }

class ScrapShot:
	var position: Vector2
	var velocity: Vector2
	var turn: float
	var time := 0.0
	var spent := false

## Cuánto falta para tocar la camioneta, además de su propio tamaño.
const SHOT_REACH := 13.0
## Entre las dos tandas que tira furioso.
const SECOND_VOLLEY := 0.45

var state := State.WALKING
var shots: Array[ScrapShot] = []

var _state_timer := 0.0
var _throw_cooldown := 1.5
var _throws := 0
var _volleys_left := 0
var _is_ring := false
var _aim := 0.0


func _init(corner: Vector2, scales := Vector3.ONE) -> void:
	type = Type.BOSS_SCRAPPER
	is_boss = true
	max_health = GameConfig.SCRAPPER_BOSS_HEALTH
	speed = GameConfig.SCRAPPER_BOSS_SPEED
	size = GameConfig.SCRAPPER_BOSS_SIZE
	damage = GameConfig.SCRAPPER_BOSS_CONTACT_DAMAGE
	xp = GameConfig.XP_SCRAPPER_BOSS
	xp_rarity = XPOrb.Rarity.UNIQUE
	figure = Figure.scrapper
	marks_ground = true
	_strength = scales.z
	_spawn(corner, scales)


func step(delta: float, player_position: Vector2) -> void:
	_update_shots(delta)
	if not alive:
		return
	_cool_down(delta)
	_throw_cooldown -= delta
	_state_timer -= delta
	match state:
		State.WALKING:
			position += position.direction_to(player_position) * speed * delta
			_animate_walk(player_position - position, speed * delta)
			if _throw_cooldown <= 0.0 and position.distance_to(player_position) < GameConfig.SCRAPPER_THROW_RANGE:
				_throws += 1
				_is_ring = _throws % GameConfig.SCRAPPER_RING_EVERY == 0
				_volleys_left = 2 if enraged else 1
				_aim = position.angle_to_point(player_position)
				_enter(State.AIMING, GameConfig.SCRAPPER_AIM_TIME)
		State.AIMING:
			_direction = Figure.direction_of(Vector2.from_angle(_aim), _direction)
			if _state_timer <= 0.0:
				_throw(player_position)
		State.TIRED:
			if _state_timer <= 0.0:
				_enter(State.WALKING, 0.0)
	_clamp_to_world()
	queue_redraw()


## Las chapas frenan parte de cada golpe hasta que se enfurece y las pierde.
func take_damage(amount: float) -> void:
	super(amount if enraged else amount * GameConfig.SCRAPPER_ARMOR)


func _enrage() -> void:
	super()
	_drop_plates()


func mirror_fury() -> void:
	super()
	_drop_plates()


func _drop_plates() -> void:
	if effects != null:
		effects.plates_off(position)


func write_state(packet: Packet) -> void:
	packet.add_byte(state | (8 if _is_ring else 0))
	packet.add_ratio(maxf(0.0, _state_timer) / 2.0)
	packet.add_angle(_aim)


func read_state(packet: Packet) -> void:
	var header := packet.read_byte()
	state = mini(header & 7, State.TIRED) as State
	_is_ring = header & 8 != 0
	_state_timer = packet.read_ratio() * 2.0
	_aim = packet.read_angle()


func follow(delta: float, target: Vector2, blend: float) -> void:
	super(delta, target, blend)
	_state_timer -= delta
	_update_shots(delta)
	queue_redraw()


func _facing(way: Vector2) -> Vector2:
	return Vector2.from_angle(_aim) if state == State.AIMING else way


func _enter(next: State, duration: float) -> void:
	state = next
	_state_timer = duration


func _throw(player_position: Vector2) -> void:
	add_volley(position, _aim, _is_ring)
	volley_thrown.emit(position, _aim, _is_ring)
	_volleys_left -= 1
	if _volleys_left > 0:
		# La segunda ronda pasa por los huecos de la primera; el segundo abanico corrige la puntería
		_aim = _aim + PI / GameConfig.SCRAPPER_RING_SHOTS if _is_ring else position.angle_to_point(player_position)
		_enter(State.AIMING, SECOND_VOLLEY)
		return
	_throw_cooldown = GameConfig.SCRAPPER_THROW_COOLDOWN
	_enter(State.TIRED, GameConfig.SCRAPPER_TIRED_TIME)


func add_volley(center: Vector2, angle: float, is_ring: bool) -> void:
	var count := GameConfig.SCRAPPER_RING_SHOTS if is_ring else GameConfig.SCRAPPER_FAN_SHOTS
	for i in count:
		var shot := ScrapShot.new()
		var way := angle + (i * TAU / count if is_ring else deg_to_rad(GameConfig.SCRAPPER_FAN_ANGLE) * (i / (count - 1.0) - 0.5))
		shot.position = center
		shot.velocity = Vector2.from_angle(way) * GameConfig.SCRAPPER_SHOT_SPEED
		shot.turn = i * 1.7
		shots.append(shot)


func _update_shots(delta: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var shot := shots[i]
		shot.time += delta
		shot.position += shot.velocity * delta
		for player in players:
			if player.alive and not shot.spent and _touches(shot, player):
				shot.spent = true
				player.damage(boosted(GameConfig.SCRAPPER_SHOT_DAMAGE * _strength), NAMES[type])
		if shot.spent or shot.time >= GameConfig.SCRAPPER_SHOT_TIME:
			if effects != null and Enemy.view.has_point(shot.position):
				effects.scrap_hit(shot.position, shot.velocity.angle())
			shots.remove_at(i)


func _touches(shot: ScrapShot, player: Player) -> bool:
	var reach := Player.REACH + SHOT_REACH
	return shot.position.distance_squared_to(player.position) < reach * reach and player.collides_with_circle(shot.position, SHOT_REACH)


func draw_ground(item: CanvasItem) -> void:
	if alive and state == State.AIMING:
		_draw_lanes(item)


## Por dónde va a salir cada pedazo.
func _draw_lanes(item: CanvasItem) -> void:
	var count := GameConfig.SCRAPPER_RING_SHOTS if _is_ring else GameConfig.SCRAPPER_FAN_SHOTS
	var progress := clampf(1.0 - _state_timer / GameConfig.SCRAPPER_AIM_TIME, 0.0, 1.0)
	for i in count:
		var way := _aim + (i * TAU / count if _is_ring else deg_to_rad(GameConfig.SCRAPPER_FAN_ANGLE) * (i / (count - 1.0) - 0.5))
		item.draw_set_transform(position, way)
		DrawUtil.rect(item, Rect2(size * 0.5, -SHOT_REACH * 0.5, 260.0, SHOT_REACH), Color(WARNING, 0.16))
		DrawUtil.rect(item, Rect2(size * 0.5, -SHOT_REACH * 0.5, 260.0 * progress, SHOT_REACH), Color(WARNING, 0.24))
	item.draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	_draw_figure(FURY if enraged else Color.WHITE)
	var top := maxf(figure.head - 14.0, 18.0 - position.y)
	_draw_boss_bar(top, top - 5.0, Color.from_rgba8(200, 110, 30), "★ CHATARRERO ★", Color.from_rgba8(240, 170, 80))
	# Vuelan por encima de los zombis: son lo que hay que ver para esquivar
	for shot in shots:
		draw_set_transform(shot.position - position, shot.turn + shot.time * 11.0)
		_draw_scrap()
	draw_set_transform(Vector2.ZERO)


## Un pedazo de chapa doblada, con el canto claro y un resplandor rojo para que se vea en el asfalto.
func _draw_scrap() -> void:
	DrawUtil.disc(self, Vector2.ZERO, 22.0, Color(1.0, 0.2, 0.08, 0.3))
	DrawUtil.rect(self, Rect2(-18, -7, 36, 13), Color.from_rgba8(30, 20, 16))
	DrawUtil.rect(self, Rect2(6, -7, 12, 24), Color.from_rgba8(30, 20, 16))
	DrawUtil.rect(self, Rect2(-16, -5, 32, 9), Color.from_rgba8(150, 72, 34))
	DrawUtil.rect(self, Rect2(8, -5, 8, 20), Color.from_rgba8(108, 104, 100))
	DrawUtil.rect(self, Rect2(-16, -5, 32, 3), Color.from_rgba8(232, 205, 170))
	DrawUtil.disc(self, Vector2(-10, 0.5), 3.0, Color.from_rgba8(36, 26, 20))
