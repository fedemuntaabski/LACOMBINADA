class_name ArmoredZombie
extends Enemy
## Avanza detrás de un escudo de chapa que frena lo que le viene de frente. Gira despacio: conviene rodearlo.
##
## De costado y de atrás los golpes le entran enteros; las explosiones, el fuego y los rayos, en parte. Al romperse
## el escudo queda aturdido un momento y después corre furioso. El del mini jefe, además, revienta y golpea alrededor, y él
## embiste cada tanto (ver EliteAttack).

## Lo más duro que puede ser el escudo: de chapa, reforzado con púas y de guerra.
const MAX_LEVEL := 2
## Pintura de cada escudo, y de la franja que lo cruza.
const PAINTS: Array[Color] = [Color(0.6, 0.62, 0.63), Color(0.4, 0.44, 0.49), Color(0.62, 0.15, 0.12)]
const STRIPES: Array[Color] = [Color(0.56, 0.31, 0.17), Color(0.95, 0.74, 0.14), Color(0.88, 0.84, 0.74)]
const EDGE := Color(0.1, 0.09, 0.09)
const BAR_COLOR := Color(0.55, 0.82, 1.0)
const FURY_COLOR := Color(1.3, 0.78, 0.68)
const STUNNED_COLOR := Color(0.8, 0.8, 0.88)
const FLASH_TIME := 0.09
## Las cuatro puntas del escudo visto desde arriba (adelante, al costado): son tres chapas, las de los lados dobladas.
const CORNERS: Array[Vector2] = [Vector2(12, -37), Vector2(27, -18), Vector2(27, 18), Vector2(12, 37)]
const HEIGHT := 50.0
## Cuánto se aplasta lo que está acostado en el piso, por cómo mira la cámara.
const TILT := 0.62
## Cuánto tiene que girar para volver a dibujarse.
const REDRAW_TURN := 0.07
## Qué tan rápido gira el reflejo de un invitado hacia lo que dice el anfitrión.
const MIRROR_TURN := 5.0

## Las camionetas de la partida: a las que estén cerca les pega el escudo del mini jefe al romperse.
var players: Array[Player] = []
var shield := 0.0
var max_shield := 0.0
var shield_level := 0
## Hacia dónde apunta el escudo, en radianes.
var facing := 0.0

var _stun_timer := 0.0
var _shield_flash := 0.0
var _has_faced := false
var _drawn_facing := 0.0
## En un invitado: hacia dónde apunta según el anfitrión, y si ya llegó alguna noticia del escudo.
var _mirror_facing := 0.0
var _has_news := false


func _init(corner: Vector2, scales := Vector3.ONE, level := 0) -> void:
	type = Type.ARMORED
	max_health = GameConfig.ARMORED_ZOMBIE_HEALTH
	speed = GameConfig.ARMORED_ZOMBIE_SPEED
	size = GameConfig.ARMORED_ZOMBIE_SIZE
	damage = GameConfig.ARMORED_ZOMBIE_DAMAGE
	xp = GameConfig.XP_ARMORED_ZOMBIE
	figure = Figure.armored
	shield_level = clampi(level, 0, MAX_LEVEL)
	max_shield = GameConfig.ARMORED_SHIELD_HEALTH * pow(scales.x, GameConfig.ARMORED_SHIELD_GROWTH) \
			* pow(GameConfig.ARMORED_SHIELD_LEVEL_FACTOR, shield_level)
	shield = max_shield
	_spawn(corner, scales)


## Qué escudo traen los de esa oleada.
static func level_for_wave(wave: int) -> int:
	if wave < GameConfig.ARMORED_SHIELD_UPGRADE_WAVE:
		return 0
	return mini(1 + (wave - GameConfig.ARMORED_SHIELD_UPGRADE_WAVE) / GameConfig.ARMORED_SHIELD_UPGRADE_EVERY, MAX_LEVEL)


## El escudo se endurece igual que él.
func toughen(health_factor: float, speed_factor: float) -> void:
	super(health_factor, speed_factor)
	max_shield *= health_factor
	shield = max_shield


func has_shield() -> bool:
	return shield > 0.0


func is_stunned() -> bool:
	return _stun_timer > 0.0


## Camina hacia donde apunta el escudo, y gira despacio para enfrentar a la camioneta.
func step(delta: float, player_position: Vector2) -> void:
	if not alive:
		return
	if _stun_timer > 0.0:
		_cool_down(delta)
		_step_stun(delta)
		return
	if attack != null and attack.step(delta, player_position):
		_cool_down(delta)
		_animate_walk(Vector2.from_angle(facing), GameConfig.ELITE_CHARGE_SPEED * delta if rushing else 0.0)
		_redraw_if_turned()
		return
	if not has_shield():
		super(delta, player_position)
		return
	_cool_down(delta)
	var here := get_position()
	var target := here.angle_to_point(player_position)
	if not _has_faced:
		_has_faced = true
		facing = target
	# Con frío también gira más lento
	facing = rotate_toward(facing, target, GameConfig.ARMORED_TURN_SPEED * speed / _base_speed * delta)
	var way := Vector2.from_angle(facing)
	# Si lo tiene al costado o atrás, primero se da vuelta
	var advance := speed * delta if absf(angle_difference(facing, target)) < 1.2 else 0.0
	set_position((here + way * advance).clamp(_low_limit, _high_limit))
	_animate_walk(way, speed * delta)
	_redraw_if_turned()


## El mini jefe embiste.
func promote() -> void:
	super()
	attack = EliteAttack.new(self)
	marks_ground = true


## Un golpe que viaja en la dirección `way`. Si le pega al escudo no pasa: devuelve si llegó al cuerpo.
## Los que lo atraviesan se reparten entre el escudo y el cuerpo, como una explosión.
func hit_from(amount: float, way: Vector2, pierces := false) -> bool:
	if not has_shield() or absf(angle_difference(facing, (-way).angle())) > deg_to_rad(GameConfig.ARMORED_SHIELD_ANGLE) / 2.0:
		# Le erró al escudo: entra entero, sin el descuento de las explosiones
		super.take_damage(amount)
		return true
	if effects != null and _shield_flash <= 0.0 and view.has_point(position):
		effects.deflect(position + Vector2(cos(facing) * 30.0, sin(facing) * 20.0) * scale, facing, way)
	_shield_flash = FLASH_TIME
	timers_running = true
	if pierces:
		take_damage(amount)
		return true
	_wear_shield(amount)
	return false


## Lo que no viene de un lado (explosiones, fuego, rayos) rodea el escudo en parte.
func take_damage(amount: float) -> void:
	if has_shield():
		var stopped := amount * GameConfig.ARMORED_SHIELD_SPLASH
		_wear_shield(stopped)
		amount -= stopped
	super(amount)


func push(way: Vector2) -> void:
	if not has_shield():
		super(way)


func update_buff(delta: float) -> void:
	super(delta)
	if _shield_flash > 0.0:
		_shield_flash -= delta
		if _shield_flash <= 0.0:
			queue_redraw()
	timers_running = timers_running or _shield_flash > 0.0


func _wear_shield(amount: float) -> void:
	queue_redraw()
	# En un invitado cuánto le queda lo dice el anfitrión
	if mirrored:
		return
	shield -= amount * weakness * endurance
	if shield <= 0.0:
		_break_shield()


func _break_shield() -> void:
	shield = 0.0
	_stun_timer = GameConfig.ARMORED_STUN_TIME
	if attack != null:
		attack.cancel()
	_base_speed *= GameConfig.ARMORED_FURY_SPEED
	_refresh_speed()
	if effects != null and view.has_point(position):
		effects.shield_break(position, facing, PAINTS[shield_level])
	if is_elite:
		_shock()
	queue_redraw()


## El escudo del mini jefe revienta. En un invitado solo se ve.
func _shock() -> void:
	if effects != null and view.has_point(position):
		effects.heavy_landing(position, GameConfig.ELITE_SHOCK_RADIUS)
	if mirrored:
		return
	for player in players:
		if player.alive and position.distance_to(player.position) <= GameConfig.ELITE_SHOCK_RADIUS:
			player.damage(contact_damage() * GameConfig.ELITE_SHOCK_DAMAGE, NAMES[type])


func _step_stun(delta: float) -> void:
	_stun_timer -= delta
	if view.has_point(position):
		queue_redraw()


## Lo que viaja a los invitados: qué escudo es, cuánto le queda y, si lo tiene, hacia dónde apunta.
func write_state(packet: Packet) -> void:
	if not has_shield():
		packet.add_byte(0)
		return
	packet.add_byte(shield_level << 6 | clampi(ceili(shield / max_shield * 63.0), 1, 63))
	packet.add_byte(roundi(fposmod(facing, TAU) / TAU * 256.0) & 0xff)


func read_state(packet: Packet) -> void:
	var state := packet.read_byte()
	var turn := packet.read_byte() if state > 0 else 0
	if packet.broken:
		return
	if state == 0:
		if has_shield() and _has_news:
			_break_shield()
		shield = 0.0
	else:
		_mirror_facing = turn / 256.0 * TAU
		if not _has_news:
			facing = _mirror_facing
		var left := (state & 63) / 63.0 * max_shield
		if shield != left or shield_level != mini(state >> 6, MAX_LEVEL):
			shield = left
			shield_level = mini(state >> 6, MAX_LEVEL)
			queue_redraw()
	_has_news = true


func follow(delta: float, target: Vector2, blend: float) -> void:
	if _stun_timer > 0.0:
		_step_stun(delta)
	if has_shield():
		facing = rotate_toward(facing, _mirror_facing, MIRROR_TURN * delta)
		_redraw_if_turned()
	super(delta, target, blend)


func _facing(way: Vector2) -> Vector2:
	return Vector2.from_angle(facing) if has_shield() else way


func _redraw_if_turned() -> void:
	if absf(angle_difference(facing, _drawn_facing)) > REDRAW_TURN and view.has_point(get_position()):
		queue_redraw()


func _draw() -> void:
	_drawn_facing = facing
	if not has_shield():
		_draw_figure(STUNNED_COLOR if is_stunned() else FURY_COLOR)
		_draw_health_bar()
		if is_stunned():
			_draw_stars()
		return
	if is_elite:
		_draw_glow()
	if is_buffed():
		_draw_spell()
	figure.draw_shadow(self)
	_draw_shield(false)
	figure.draw(self, _direction, _frame, Vector2.ZERO, _lively(tint))
	_draw_shield(true)
	_draw_health_bar()
	var width := size / scale.x + 8.0
	# La de vida de un mini jefe es más gruesa
	var bar := Rect2(-width / 2.0, figure.head - (18.0 if is_elite else 15.0), width, 5.0)
	_rect(bar.grow(1.0), Color(0.05, 0.06, 0.08, 0.9))
	_rect(Rect2(bar.position, Vector2(bar.size.x * shield / max_shield, bar.size.y)), BAR_COLOR)


## Estrellitas que le dan vueltas a la cabeza.
func _draw_stars() -> void:
	for i in 3:
		var place := Vector2.from_angle(_stun_timer * 7.0 + i * TAU / 3.0) * Vector2(20, 7) + Vector2(0, figure.head - 2.0)
		_rect(Rect2(place - Vector2(5, 1.5), Vector2(10, 3)), Color(1.0, 0.88, 0.3))
		_rect(Rect2(place - Vector2(1.5, 5), Vector2(3, 10)), Color(1.0, 0.88, 0.3))


## Las chapas que quedan adelante del cuerpo, o las de atrás: las tapa él.
func _draw_shield(in_front: bool) -> void:
	for i in 3:
		var from := _corner(i)
		var to := _corner(i + 1)
		if (from.y + to.y >= 0.0) != in_front:
			continue
		# De este lado se ve la cara de afuera; del otro, el reverso
		var shows_outside := to.x < from.x
		draw_set_transform_matrix(Transform2D(to - from, Vector2(0, 1), from + Vector2(0, figure.feet - 12.0)))
		_draw_panel(i, shows_outside)
	draw_set_transform(Vector2.ZERO)


func _corner(index: int) -> Vector2:
	return CORNERS[index].rotated(facing) * Vector2(1.0, TILT)


## Una chapa. A lo ancho va de 0 a 1 y a lo alto en píxeles, de `-HEIGHT` a 0: la inclinación la da la transformación.
func _draw_panel(index: int, shows_outside: bool) -> void:
	var left := shield / max_shield
	var is_middle := index == 1
	# Muy golpeado, a los costados les falta un pedazo
	var height := HEIGHT if is_middle else HEIGHT * (0.86 if left > 0.35 else 0.6)
	var paint := PAINTS[shield_level]
	if not shows_outside:
		paint = paint.darkened(0.5)
	elif not is_middle:
		paint = paint.darkened(0.12 if index == 2 else 0.26)
	_rect(Rect2(-0.03, -height - 2.0, 1.06, height + 4.0), EDGE)
	_rect(Rect2(0.03, -height, 0.94, height), paint)
	_rect(Rect2(0.03, -height, 0.94, 3.0), paint.lightened(0.45))
	if shield_level > 0:
		_draw_spikes(height)
	if shows_outside:
		_rect(Rect2(0.03, -height * 0.62, 0.94, 11.0), STRIPES[shield_level])
		if shield_level == 1:
			for i in 3:
				_rect(Rect2(0.12 + i * 0.31, -height * 0.62, 0.14, 11.0), EDGE)
		if is_middle:
			_draw_rivets(height)
			# La mirilla
			_rect(Rect2(0.26, -height + 8.0, 0.48, 6.0), EDGE)
		if left < 0.75:
			_draw_dent(Vector2(0.3 if index == 0 else 0.68, -height * 0.3), 5.0)
		if left < 0.5:
			if is_middle:
				_draw_dent(Vector2(0.3, -height * 0.5), 6.5)
			_rect(Rect2(0.5, -height, 0.05, height * 0.5), EDGE)
		if left < 0.3:
			_rect(Rect2(0.5, -height * 0.52, 0.24, 2.5), EDGE)
			_rect(Rect2(0.7, -height * 0.52, 0.05, height * 0.42), EDGE)
	if _shield_flash > 0.0:
		_rect(Rect2(0.0, -height, 1.0, height), Color(1.0, 0.97, 0.85, 0.6))


func _draw_rivets(height: float) -> void:
	for x: float in [0.12, 0.88]:
		for y: float in [-height + 6.0, -5.0]:
			_oval(Rect2(x - 0.06, y - 2.5, 0.12, 5.0), EDGE)
			_oval(Rect2(x - 0.045, y - 2.5, 0.08, 3.5), Color(0.86, 0.87, 0.85))


func _draw_spikes(height: float) -> void:
	for i in 3:
		var x := 0.18 + i * 0.32
		_rect(Rect2(x - 0.08, -height - 5.0, 0.16, 5.0), EDGE)
		_rect(Rect2(x - 0.045, -height - 10.0, 0.09, 9.0), Color(0.8, 0.8, 0.78))
		_rect(Rect2(x - 0.02, -height - 14.0, 0.04, 5.0), Color(0.95, 0.95, 0.92))


## Abolladura: un hueco oscuro con el borde de abajo iluminado.
func _draw_dent(center: Vector2, radius: float) -> void:
	var half := Vector2(radius / 36.0, radius)
	_oval(Rect2(center - half + Vector2(0, 1.5), half * 2.0), Color(1, 1, 1, 0.35))
	_oval(Rect2(center - half, half * 2.0), Color(0.08, 0.07, 0.07, 0.7))
