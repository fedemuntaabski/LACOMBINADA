class_name TruckMotion
extends RefCounted
## Le da vida al dibujo de un vehículo: gira con envión, se inclina, frena de trompa, tiembla, humea y deja huellas.
##
## Es solo para verlo: los choques, la velocidad y el giro de verdad son los de Player. Todo sale de cómo se mueve en la
## pantalla y de su vida, así que en equipo cada computadora lo calcula igual para todos, sin mandar nada por la red.
## Cómo ajustarlo: docs/ANIMACION_VEHICULOS.md.


## El carácter de un vehículo. Distancias en píxeles de la partida; `y` negativo es hacia la trompa. De los resortes se
## dan la rapidez (radianes por segundo) y el freno: con 1 llega justo; con menos, se pasa y vuelve.
class Feel:
	## Lo que se dibuja arriba (techo, motoquero, torreta) y lo suelto (carga, toma de aire, horquilla, pala), y sus esquinas.
	var top: Rect2
	var top_at: Vector2
	var cargo: Rect2
	var cargo_at: Vector2
	## Dónde va cada rueda; las primeras `steering` doblan. Y el tamaño del dibujo de las de adelante y las de atrás.
	var wheels: PackedVector2Array
	var steering := 2
	var front_size: Vector2
	var rear_size: Vector2
	## En la moto, el eje sobre el que gira la horquilla, a lo largo. En los demás cada rueda gira sola.
	var fork := 0.0
	## En el blindado, el eje de la torreta, a lo largo. En los demás lo de arriba no gira.
	var turret := 0.0

	## El giro: qué tan rápido alcanza la dirección nueva, cuánto se pasa, y alrededor de qué punto gira.
	var turn := 15.0
	var turn_damp := 0.6
	var pivot := 0.0
	## La carrocería sobre la suspensión: cuánto se corre a los costados (negativo: hacia adentro de la curva) y a lo largo.
	var roll := 7.0
	var pitch := 8.0
	var sway := 15.0
	var sway_damp := 0.4
	var limit := 4.0
	## Cuánto más que la carrocería se corre lo de arriba, y cuánto lo suelto.
	var top_gain := 0.6
	var cargo_gain := 0.7
	var cargo_sway := 19.0
	var cargo_damp := 0.22
	## Cuánto acusa un empujón, y cuánto rebota al andar por el piso roto.
	var give := 1.0
	var road := 1.0
	## El motor quieto: cuánto tiembla y cuántas veces por segundo.
	var shiver := 0.3
	var rev := 11.0

	## Caños de escape, motor (de ahí sale el humo negro) y luces de freno.
	var exhausts: PackedVector2Array
	var engine: Vector2
	var brakes: PackedVector2Array
	## Cuánto humo tira, cuánto marca las gomas y si patina al arrancar.
	var smoke := 1.0
	var track := 5.0
	var burnout := 0.0

	## Antena (cuánto se tira para atrás, o cero si no tiene) y la tela que flamea: de dónde sale, cuánto mide y de qué color es.
	var mast := 0.0
	var tail_at: Vector2
	var tail_piece := 4.0
	var tail_width := 3.0
	var tail_color: Color


const SCALE := Vehicle.DRAW_SCALE
## Cuadros de la rueda en el atlas, y cuántos tacos por segundo pasan como mucho: más rápido parecería que va para atrás.
const WHEEL_FRAMES := 4
const WHEEL_RATE := 11.0
const MAX_STEER := 0.5
## Lo más rápido que gira el dibujo (radianes por segundo): en media vuelta no se pasa de largo de más.
const MAX_SPIN := 14.0
## Un salto más rápido que esto no es andar: apareció en otro lado.
const JUMP_SPEED := 1100.0
## Qué parte de su velocidad cuenta como andar, y desde cuánto de costado va patinando.
const ROLLING := 0.12
const SLIP := 0.5
const TAIL_POINTS := 5
## Cada cuántos píxeles agarra un bache.
const BUMP_STEP := 75.0
## Con menos vida que esta parte empieza a echar humo negro, y con menos de la otra, chispas.
const SMOKE_HEALTH := 0.4
const SPARK_HEALTH := 0.15
const EXHAUST := Color(0.8, 0.79, 0.77)
const DUST := Color(0.72, 0.64, 0.52, 1.0)
const SOOT := Color(0.13, 0.12, 0.12)
const BRAKE_RED := Color(1.0, 0.12, 0.05)
## Solo el medio de la tira: en las puntas se mezclaría con lo de al lado.
static var STRIP := Atlas.STRIP.grow_individual(-4, 0, -4, 0)
const RUBBER := Color(1.05, 1.03, 1.0)
## Cuánto patea cada arma, en píxeles por segundo, en el orden de Weapon.Type.
const RECOIL: Array[float] = [26.0, 11.0, 34.0, 3.0, 78.0, 95.0, 40.0, 12.0]
## Segundos que la torreta se queda apuntando después del último tiro.
const AIM_HOLD := 1.1

static var FEELS: Array[Feel] = [_pickup(), _car(), _motorcycle(), _armored()]

var vehicle := Vehicle.of(Vehicle.Type.PICKUP):
	set(value):
		vehicle = value
		_feel = FEELS[value.type]
var effects: EffectLayer
var enemies: EnemyManager
## Cuánto le falta al dibujo para mirar hacia donde mira el vehículo de verdad, en radianes.
var swing := 0.0
## Hacia dónde apunta la torreta, medido desde la trompa.
var aim := 0.0
## Si está en la pantalla de esta computadora: lo que no se ve no se dibuja ni humea.
var is_seen := true
## Dónde quedaron el chasis y la carrocería, para dibujarles cosas encima. Los calcula place_at().
var base := Transform2D.IDENTITY
var body := Transform2D.IDENTITY

var _feel: Feel = FEELS[Vehicle.Type.PICKUP]
var _dice := RandomNumberGenerator.new()
var _world := Transform2D.IDENTITY
var _heading := 0.0
var _rotation := 0.0
var _swing_speed := 0.0
var _place := Vector2.INF
## La velocidad de este cuadro, la suavizada, y otra más atrasada: la diferencia es lo que empuja a la carrocería.
var _raw := Vector2.ZERO
var _velocity := Vector2.ZERO
var _late := Vector2.ZERO
## Lo mismo, sin importar para dónde: qué parte de su velocidad lleva.
var _pace := 0.0
var _late_pace := 0.0
## Cuánto se corrió el dibujo por no girar justo sobre el centro. Se acomoda enseguida.
var _slide := Vector2.ZERO
var _shift := Vector2.ZERO
var _shift_speed := Vector2.ZERO
var _cargo := Vector2.ZERO
var _cargo_speed := Vector2.ZERO
var _bounce := 0.0
var _bounce_speed := 0.0
var _mast := Vector2.ZERO
var _mast_speed := Vector2.ZERO
var _tail := PackedVector2Array()
var _steer := 0.0
var _wheel := 0.0
var _clock := 0.0
var _brake := 0.0
var _aim_target := 0.0
var _aim_time := 0.0
var _health := INF
## Qué parte de la vida le queda.
var _ratio := 1.0
var _was_alive := true
var _is_dead := false
var _is_dry := false
var _reactions := 0
var _still_time := 0.0
var _burn := 0.0
var _run := 0.0
var _smoke_timer := 0.0
var _soot_timer := 0.0
var _dust_timer := 0.0
var _bump_wait := 0.0
var _probe := 0
var _marks := PackedVector2Array()
var _is_sliding := false


func _init() -> void:
	_dice.seed = 5
	_tail.resize(TAIL_POINTS)
	_marks.resize(2)


## Un cuadro de la partida.
func step(player: Player, delta: float) -> void:
	if delta <= 0.0:
		return
	if _place == Vector2.INF:
		_place = player.position
		settle(player.rotation)
		_reactions = player.reactions
	var moved := player.position - _place
	_place = player.position
	is_seen = Enemy.view.has_point(_place)
	_is_dead = not player.alive
	_is_dry = not player.has_fuel()
	if moved.length_squared() > (JUMP_SPEED * delta) ** 2:
		moved = Vector2.ZERO
	advance(delta, moved, player.rotation)
	_feel_blows(player)
	if player.nitro_left > 0.0:
		_shift_speed.y += 90.0 * delta
	if not _is_dead:
		_bump_into(player, delta)
	if effects != null and is_seen:
		_step_smoke(delta)
		_step_tyres(delta)


## Empieza mirando para ahí, sin girar de golpe.
func settle(rotation: float) -> void:
	_rotation = rotation
	_heading = rotation
	swing = 0.0


## Lo mismo sin partida, para los menús: `moved` es cuánto se corrió.
func advance(delta: float, moved: Vector2, rotation: float) -> void:
	_clock += delta
	_raw = moved / delta
	_velocity = _velocity.lerp(_raw, 1.0 - exp(-22.0 * delta))
	_late = _late.lerp(_velocity, 1.0 - exp(-7.0 * delta))
	_pace = lerpf(_pace, minf(1.0, _raw.length() / vehicle.speed), 1.0 - exp(-22.0 * delta))
	_late_pace = lerpf(_late_pace, _pace, 1.0 - exp(-7.0 * delta))
	_turn_to(rotation)
	var surge := ((_velocity - _late) / vehicle.speed).limit_length(1.0).rotated(-_heading)
	_step_springs(delta, surge)
	var pivot := Vector2(0.0, _feel.pivot)
	_slide = (_slide + pivot.rotated(_heading) - pivot.rotated(rotation + swing)) * exp(-7.0 * delta)
	_heading = rotation + swing
	_step_wheels(delta)
	_step_aim(delta)
	_step_tail(delta, moved)


## Un empujón: `way` es hacia dónde, en el mundo, y `strength` en píxeles por segundo.
func kick(way: Vector2, strength: float) -> void:
	var push := way.rotated(-_heading) * strength * _feel.give
	_shift_speed = (_shift_speed + push).limit_length(160.0)
	_mast_speed -= push * 1.5
	_swing_speed += push.x * 0.012
	_bounce_speed += absf(strength) * _feel.give * 0.004


## Lo que patean las armas, y hacia dónde mira la torreta.
func on_shots(weapon: Weapon, shots: Array[Projectile]) -> void:
	if weapon is Flamethrower:
		if weapon.active:
			_point_at(weapon.aim_angle)
			kick(Vector2.from_angle(weapon.aim_angle + PI), RECOIL[weapon.type])
	elif not shots.is_empty():
		var angle := shots[0].velocity.angle() if shots[0].velocity != Vector2.ZERO else weapon.aim_angle
		_point_at(angle)
		kick(Vector2.from_angle(angle + PI), RECOIL[weapon.type])


func _point_at(angle: float) -> void:
	_aim_target = angle
	_aim_time = AIM_HOLD


func _turn_to(rotation: float) -> void:
	var turned := wrapf(rotation - _rotation, -PI, PI)
	_rotation = rotation
	if turned == 0.0:
		return
	var way := signf(swing)
	swing = wrapf(swing - turned, -PI, PI)
	# Para dar la vuelta entera los dos lados son iguales: sigue para el que ya venía
	if way != 0.0 and absf(swing) > PI - 0.1:
		swing = way * absf(swing)


## Todos los resortes. En pasos cortos: con un cuadro largo no se descontrolan.
func _step_springs(delta: float, surge: Vector2) -> void:
	var feel := _feel
	# El cuerpo se queda atrás: al arrancar se sienta, al frenar cabecea y en la curva se va para afuera
	var target := Vector2(-surge.x * feel.roll, -surge.y * feel.pitch)
	var steps := ceili(delta / 0.017)
	var h := delta / steps
	for i in steps:
		_swing_speed = (_swing_speed - swing * feel.turn * feel.turn * h) / (1.0 + 2.0 * feel.turn_damp * feel.turn * h)
		_swing_speed = clampf(_swing_speed, -MAX_SPIN, MAX_SPIN)
		swing += _swing_speed * h
		_shift_speed = (_shift_speed + (target - _shift) * feel.sway * feel.sway * h) / (1.0 + 2.0 * feel.sway_damp * feel.sway * h)
		_shift += _shift_speed * h
		_cargo_speed = (_cargo_speed + (_shift * feel.cargo_gain - _cargo) * feel.cargo_sway * feel.cargo_sway * h) / (1.0 + 2.0 * feel.cargo_damp * feel.cargo_sway * h)
		_cargo += _cargo_speed * h
		_bounce_speed = (_bounce_speed - _bounce * 400.0 * h) / (1.0 + 10.0 * h)
		_bounce += _bounce_speed * h
		_mast_speed = (_mast_speed + (surge * -14.0 - _mast) * 150.0 * h) / (1.0 + 3.4 * h)
		_mast += _mast_speed * h
	_shift = _shift.limit_length(feel.limit)
	_cargo = _cargo.limit_length(feel.limit)
	_bounce = clampf(_bounce, -0.05, 0.05)
	_mast = _mast.limit_length(9.0)


func _step_wheels(delta: float) -> void:
	# Las de adelante ya apuntan hacia donde va; al pasarse de largo, contravolantean solas
	var steer := 0.38 if _is_dead else clampf(-swing * 1.5, -MAX_STEER, MAX_STEER)
	_steer = lerpf(_steer, steer, 1.0 - exp(-20.0 * delta))
	var forward := _velocity.dot(Vector2.UP.rotated(_heading))
	_wheel = fposmod(_wheel + signf(forward) * WHEEL_RATE * (1.0 - exp(-absf(forward) / 55.0)) * delta, 1.0)
	# Al levantar el pie se prenden de golpe y se apagan despacio
	if _late_pace - _pace > 0.12 and not _is_dead:
		_brake = 1.0
	else:
		_brake = maxf(0.0, _brake - delta * (3.5 if _pace > ROLLING else 1.1))
	_run += _pace * vehicle.speed * delta
	if _run > BUMP_STEP:
		_run = 0.0
		_bounce_speed += _dice.randf_range(0.12, 0.3) * _feel.road
		_shift_speed.x += _dice.randf_range(-13.0, 13.0) * _feel.road
		_cargo_speed += Vector2(_dice.randf_range(-16.0, 16.0), _dice.randf_range(-16.0, 16.0)) * _feel.road


func _step_aim(delta: float) -> void:
	_aim_time -= delta
	if _is_dead:
		return
	var target := wrapf(_aim_target + PI / 2.0 - _heading, -PI, PI) if _aim_time > 0.0 else 0.0
	aim = wrapf(lerp_angle(aim, target, 1.0 - exp(-(11.0 if _aim_time > 0.0 else 3.0) * delta)), -PI, PI)


## La tela: cada punto sigue al de adelante a una distancia fija, así la punta llega siempre tarde. Se mide desde el
## vehículo, pero sin girar con él.
func _step_tail(delta: float, moved: Vector2) -> void:
	var feel := _feel
	var root := (feel.tail_at + _shift + (_mast + Vector2(0.0, feel.mast) if feel.mast > 0.0 else Vector2.ZERO)).rotated(_heading) + _slide
	# Quieta cuelga y se ve más corta; el aire del lugar la mueve apenas
	var piece := feel.tail_piece * lerpf(0.62, 1.0, _pace)
	var wind := Vector2(26.0, 14.0 + 10.0 * sin(_clock * 1.7)) * delta * (1.0 - _pace)
	_tail[0] = root
	for i in range(1, TAIL_POINTS):
		var pull := _tail[i] - moved + wind - _tail[i - 1]
		_tail[i] = _tail[i - 1] + (pull.normalized() if pull.length_squared() > 0.0001 else Vector2.DOWN) * piece


## Golpes, esquives, caídas y cuando la levantan: se notan por la vida, que en equipo llega sola.
func _feel_blows(player: Player) -> void:
	var lost := _health - player.health
	_health = player.health
	_ratio = _health / player.max_health
	if lost > 0.4 and lost < INF:
		var strength := clampf(lost / player.max_health * 14.0, 0.18, 1.0)
		kick(Vector2.from_angle(_dice.randf() * TAU), 110.0 * strength)
	if player.reactions != _reactions:
		_reactions = player.reactions
		kick(Vector2.RIGHT.rotated(_heading) * (1.0 if _reactions % 2 else -1.0), 150.0)
	if player.alive != _was_alive:
		_was_alive = player.alive
		_bounce_speed += 1.4
		kick(Vector2.from_angle(_dice.randf() * TAU), 130.0)


## Un topetazo al llevarse a alguien por delante. Mira unos pocos zombis por cuadro: alcanza y no cuesta.
func _bump_into(player: Player, delta: float) -> void:
	_bump_wait -= delta
	if _bump_wait > 0.0 or enemies == null or _velocity.length_squared() < (vehicle.speed * 0.4) ** 2:
		return
	var crowd := enemies.enemies
	var count := crowd.size()
	var nose := _place + Vector2(0.0, -player.half_hitbox.y).rotated(player.rotation)
	var reach := player.half_hitbox.x
	for i in mini(count, 12):
		_probe = (_probe + 1) % count
		var enemy := crowd[_probe]
		if nose.distance_squared_to(enemy.position) < (reach + enemy.size * 0.5) ** 2 and enemy.alive and not enemy.airborne:
			_bump_wait = 0.16
			kick(enemy.position.direction_to(_place), clampf(enemy.size * 1.1, 30.0, 75.0))
			_bounce_speed += 0.35 * _feel.give
			return


func _step_smoke(delta: float) -> void:
	var feel := _feel
	var effort := maxf(0.0, _pace - _late_pace)
	if not _is_dead and not (_is_dry and sin(_clock * 5.0) < 0.5):
		_smoke_timer += delta * feel.smoke * (2.4 + _pace * 3.0 + effort * 34.0)
		if _smoke_timer >= 1.0:
			_smoke_timer = minf(_smoke_timer - 1.0, 1.0)
			var pipe := _place + feel.exhausts[_dice.randi() % feel.exhausts.size()].rotated(_heading)
			var way := Vector2.DOWN.rotated(_heading + _dice.randf_range(-0.35, 0.35))
			effects.puff(pipe, way * _dice.randf_range(18.0, 34.0 + 50.0 * effort) + _velocity * 0.25, Vector2(13.0, 34.0 + 26.0 * effort + 8.0 * _pace),
					_dice.randf_range(0.5, 0.85), Color(EXHAUST, 0.65 + minf(0.35, effort)), _dice.randf())
	if _ratio >= SMOKE_HEALTH:
		return
	var harm := 1.0 - _ratio / SMOKE_HEALTH
	_soot_timer += delta * (3.0 if _is_dead else 3.0 + 8.0 * harm)
	if _soot_timer < 1.0:
		return
	_soot_timer = 0.0
	var hood := _place + (feel.engine + Vector2(_dice.randf_range(-5.0, 5.0), _dice.randf_range(-5.0, 5.0))).rotated(_heading)
	effects.puff(hood, Vector2(_dice.randf_range(-12.0, 12.0), -22.0) + _velocity * 0.2, Vector2(24.0, 64.0 + 34.0 * harm),
			_dice.randf_range(0.9, 1.5), Color(SOOT, 0.8 + 0.4 * harm), _dice.randf())
	if _ratio < SPARK_HEALTH and not _is_dead and _dice.randf() < 0.3:
		effects.engine_spark(hood, _dice.randf() * TAU)


## Goma marcada y polvo: al irse de costado, al clavar los frenos y al salir arando.
func _step_tyres(delta: float) -> void:
	var feel := _feel
	var speed := _raw.length()
	var is_rolling := speed > vehicle.speed * ROLLING
	var last := feel.wheels.size() - 1
	var left := _place + feel.wheels[maxi(last - 1, 0)].rotated(_heading)
	var right := _place + feel.wheels[last].rotated(_heading)
	_dust_timer -= delta
	if is_rolling and _still_time > 0.2:
		_burn = feel.burnout
		_puff_dust(left, -_raw)
		_puff_dust(right, -_raw)
	elif not is_rolling and _still_time == 0.0 and _velocity.length() > vehicle.speed * 0.55:
		# Venía andando y se clavó: la frenada queda marcada por donde acaba de pasar
		var back := _velocity.normalized() * -(34.0 + 14.0 * feel.give)
		effects.skid(left + back, left, feel.track, 1.3)
		if feel.fork == 0.0:
			effects.skid(right + back, right, feel.track, 1.3)
		_puff_dust(left, _velocity)
		_puff_dust(right, _velocity)
	_still_time = 0.0 if is_rolling else _still_time + delta
	_burn -= delta
	var slip := absf(_raw.dot(Vector2.RIGHT.rotated(_heading))) / vehicle.speed
	var is_sliding := is_rolling and not _is_dead and (slip > SLIP or _burn > 0.0)
	if is_sliding and _is_sliding:
		if _marks[0].distance_squared_to(left) < 49.0 and _marks[1].distance_squared_to(right) < 49.0:
			return  # muy cerca todavía: que el tramo valga una huella
		var strength := 1.1 + 0.3 * minf(1.0, slip)
		effects.skid(_marks[0], left, feel.track, strength)
		if feel.fork == 0.0:
			effects.skid(_marks[1], right, feel.track, strength)
		if _dust_timer <= 0.0:
			_dust_timer = 0.05
			_puff_dust(left if _dice.randf() < 0.5 else right, _raw)
	_is_sliding = is_sliding
	_marks[0] = left
	_marks[1] = right


func _puff_dust(center: Vector2, way: Vector2) -> void:
	effects.puff(center, way * 0.3 + Vector2(_dice.randf_range(-18.0, 18.0), _dice.randf_range(-18.0, 18.0)), Vector2(18.0, 58.0),
			_dice.randf_range(0.4, 0.75), DUST, _dice.randf())


## Calcula dónde va cada capa. `turn` es cuánto está girado el nodo que dibuja, y `size`, cuántas veces más grande va.
func place_at(center: Vector2, turn: float, size := 1.0) -> void:
	_world = Transform2D(-turn, Vector2(size, size), 0.0, center)
	_heading = turn + swing
	base = _world * Transform2D(_heading, _slide)
	var engine := _engine_shake()
	# Se estira apenas al arrancar y se junta al frenar; un bache la acerca a quien mira
	var stretch := clampf(_shift.y * 0.004, -0.018, 0.018)
	body = base * Transform2D(-_shift.x * 0.006, Vector2(1.0 - stretch + _bounce, 1.0 + stretch + _bounce), 0.0, _shift + engine)


## El temblor del motor. Muy lastimado o sin nafta tose; roto, nada.
func _engine_shake() -> Vector2:
	if _is_dead:
		return Vector2.ZERO
	var rough := _feel.shiver
	if _ratio < SMOKE_HEALTH:
		rough *= 1.6
	if _is_dry:
		rough *= 2.2 if sin(_clock * 5.0) > 0.5 else 0.2
	var beat := _clock * _feel.rev * TAU
	return Vector2(sin(beat), cos(beat * 0.73) * 0.6) * rough * (0.75 + 0.25 * sin(_clock * 4.3))


func draw_shadow(item: CanvasItem) -> void:
	var half := vehicle.half_hitbox * Vector2(1.3, 1.03) * (1.0 + _bounce)
	item.draw_set_transform_matrix(base)
	DrawUtil.sprite(item, Atlas.SHADOW, Rect2(-half + Vector2(0, 1) + _shift * 0.5, half * 2.0))


## Las capas, de abajo hacia arriba. Todo sale del atlas, para no cortar la pasada de dibujo.
func draw(item: CanvasItem, paint: Color) -> void:
	var feel := _feel
	_draw_wheels(item)
	item.draw_set_transform_matrix(body)
	_layer(item, vehicle.region, -vehicle.region.size / 2.0, paint)
	if _brake > 0.0:
		_draw_brakes(item)
	if feel.fork == 0.0:
		var shake := _engine_shake() * 1.3
		item.draw_set_transform_matrix(body * Transform2D(0.0, _cargo + shake))
		_layer(item, feel.cargo, feel.cargo_at, paint)
	if feel.turret != 0.0:
		item.draw_set_transform_matrix(body * Transform2D(aim, Vector2(0.0, feel.turret) + _shift * feel.top_gain))
	else:
		# El motoquero acompaña con el cuerpo; a los demás apenas se les va el techo
		var twist := _steer * 0.22 if feel.fork != 0.0 else 0.0
		item.draw_set_transform_matrix(body * Transform2D(twist, _shift * feel.top_gain))
	_layer(item, feel.top, feel.top_at, paint)
	_draw_tail(item, paint)


func _layer(item: CanvasItem, region: Rect2, corner: Vector2, paint: Color) -> void:
	item.draw_texture_rect_region(Atlas.TEXTURE, Rect2(corner * SCALE, region.size * SCALE), region, paint)


func _draw_wheels(item: CanvasItem) -> void:
	var feel := _feel
	var frame := Rect2(Atlas.WHEEL.position, Vector2(Atlas.WHEEL.size.x / WHEEL_FRAMES, Atlas.WHEEL.size.y))
	frame.position.x += frame.size.x * (int(_wheel * WHEEL_FRAMES) % WHEEL_FRAMES)
	if feel.fork != 0.0:
		# La horquilla y su rueda doblan juntas
		var fork := base * Transform2D(_steer, Vector2(0.0, feel.fork)) * Transform2D(0.0, Vector2(0.0, -feel.fork) + _shift * 0.5)
		item.draw_set_transform_matrix(fork)
		item.draw_texture_rect_region(Atlas.TEXTURE, Rect2(feel.wheels[0] - feel.front_size / 2.0, feel.front_size), frame, RUBBER)
		_layer(item, feel.cargo, feel.cargo_at, Color.WHITE)
	else:
		for i in feel.steering:
			item.draw_set_transform_matrix(base * Transform2D(_steer, feel.wheels[i]))
			item.draw_texture_rect_region(Atlas.TEXTURE, Rect2(-feel.front_size / 2.0, feel.front_size), frame, RUBBER)
	item.draw_set_transform_matrix(base)
	for i in range(feel.steering, feel.wheels.size()):
		item.draw_texture_rect_region(Atlas.TEXTURE, Rect2(feel.wheels[i] - feel.rear_size / 2.0, feel.rear_size), frame, RUBBER)


func _draw_brakes(item: CanvasItem) -> void:
	for light in _feel.brakes:
		DrawUtil.sprite(item, Atlas.GAS, Rect2(light.x - 12.0, light.y - 9.0, 24.0, 22.0), Color(BRAKE_RED, 0.75 * _brake))
		DrawUtil.oval(item, Rect2(light.x - 3.5, light.y - 1.8, 7.0, 3.6), Color(1.0, 0.42, 0.3, _brake))


func _draw_tail(item: CanvasItem, paint: Color) -> void:
	var feel := _feel
	if feel.mast > 0.0:
		var foot := (feel.tail_at + _shift).rotated(_heading) + _slide
		_strip(item, foot, _tail[0], 1.4, Color(0.62, 0.62, 0.6))
	var color := feel.tail_color * paint
	var before := _tail[0]
	for i in range(1, TAIL_POINTS):
		# Flamea más hacia la punta y más rápido cuanto más corre
		var along := _tail[i] - _tail[i - 1]
		var wave := sin(_clock * (5.0 + 17.0 * _pace) - i * 1.1) * i * (0.25 + 0.3 * _pace)
		var point := _tail[i] + along.normalized().orthogonal() * wave
		_strip(item, before, point, feel.tail_width * (1.1 - 0.12 * i), color.darkened(0.06 * i))
		before = point


## Una tira de `from` a `to`, medidos desde el vehículo sin girar con él.
func _strip(item: CanvasItem, from: Vector2, to: Vector2, width: float, color: Color) -> void:
	item.draw_set_transform_matrix(_world * Transform2D(from.angle_to_point(to), from))
	# Los costados del dibujo son suaves: a la vista queda de `width`
	item.draw_texture_rect_region(Atlas.TEXTURE, Rect2(-0.5, -width * 0.75, from.distance_to(to) + 1.0, width * 1.5), STRIP, color)


## El vehículo quieto y sin girar, para las fichas. No cambia la posición de dibujo.
static func draw_still(item: CanvasItem, which: Vehicle, center: Vector2, size: float, paint: Color) -> void:
	var feel := FEELS[which.type]
	var frame := Rect2(Atlas.WHEEL.position, Vector2(Atlas.WHEEL.size.x / WHEEL_FRAMES, Atlas.WHEEL.size.y))
	for i in feel.wheels.size():
		var wheel := (feel.front_size if i < feel.steering else feel.rear_size) * size
		item.draw_texture_rect_region(Atlas.TEXTURE, Rect2(center + feel.wheels[i] * size - wheel / 2.0, wheel), frame, RUBBER)
	var k := SCALE * size
	item.draw_texture_rect_region(Atlas.TEXTURE, Rect2(center - which.region.size * k / 2.0, which.region.size * k), which.region, paint)
	item.draw_texture_rect_region(Atlas.TEXTURE, Rect2(center + feel.cargo_at * k, feel.cargo.size * k), feel.cargo, paint)
	item.draw_texture_rect_region(Atlas.TEXTURE, Rect2(center + Vector2(0.0, feel.turret * size) + feel.top_at * k, feel.top.size * k), feel.top, paint)


## La camioneta: blanda y alta, le rebota la carga de la caja.
static func _pickup() -> Feel:
	var feel := Feel.new()
	feel.top = Atlas.PLAYER_TOP
	feel.top_at = Atlas.PLAYER_TOP_AT
	feel.cargo = Atlas.PLAYER_LOAD
	feel.cargo_at = Atlas.PLAYER_LOAD_AT
	feel.wheels = [Vector2(-23.9, -33.2), Vector2(23.9, -33.2), Vector2(-23.9, 32.2), Vector2(23.9, 32.2)]
	feel.front_size = Vector2(11.0, 23.8)
	feel.rear_size = Vector2(11.0, 23.8)
	feel.road = 1.3
	feel.exhausts = [Vector2(-19.0, 55.0)]
	feel.engine = Vector2(0, -33)
	feel.brakes = [Vector2(-19.3, 52.5), Vector2(19.3, 52.5)]
	feel.mast = 9.0
	feel.tail_at = Vector2(17.5, 13.0)
	feel.tail_color = Color(0.95, 0.42, 0.1)
	return feel


## El auto: bajo y nervioso. Gira rápido, se le va la cola y sale arando.
static func _car() -> Feel:
	var feel := Feel.new()
	feel.top = Atlas.CAR_TOP
	feel.top_at = Atlas.CAR_TOP_AT
	feel.cargo = Atlas.CAR_LOAD
	feel.cargo_at = Atlas.CAR_LOAD_AT
	feel.wheels = [Vector2(-19.3, -30.8), Vector2(19.3, -30.8), Vector2(-19.6, 29.8), Vector2(19.6, 29.8)]
	feel.front_size = Vector2(10.0, 22.0)
	feel.rear_size = Vector2(12.0, 24.0)
	feel.turn = 19.0
	feel.turn_damp = 0.42
	feel.pivot = -20.0
	feel.roll = 4.5
	feel.pitch = 6.0
	feel.sway = 21.0
	feel.sway_damp = 0.45
	feel.limit = 3.0
	feel.top_gain = 0.45
	feel.cargo_gain = 0.5
	feel.cargo_sway = 28.0
	feel.give = 0.9
	feel.road = 0.8
	feel.shiver = 0.36
	feel.rev = 13.0
	feel.exhausts = [Vector2(-8.5, 54.0), Vector2(8.5, 54.0)]
	feel.engine = Vector2(0, -28)
	feel.brakes = [Vector2(-12.2, 50.0), Vector2(12.2, 50.0)]
	feel.smoke = 1.2
	feel.track = 6.0
	feel.burnout = 0.22
	feel.mast = 8.0
	feel.tail_at = Vector2(-14.0, 33.0)
	feel.tail_color = Color(0.86, 0.8, 0.66)
	return feel


## La moto: se tira para adentro de la curva, y el motoquero más que ella.
static func _motorcycle() -> Feel:
	var feel := Feel.new()
	feel.top = Atlas.MOTORCYCLE_TOP
	feel.top_at = Atlas.MOTORCYCLE_TOP_AT
	feel.cargo = Atlas.MOTORCYCLE_LOAD
	feel.cargo_at = Atlas.MOTORCYCLE_LOAD_AT
	feel.wheels = [Vector2(0, -32.7), Vector2(0, 34.4)]
	feel.steering = 1
	feel.front_size = Vector2(9.6, 27.0)
	feel.rear_size = Vector2(13.5, 27.0)
	feel.fork = -18.0
	feel.turn = 21.0
	feel.turn_damp = 0.62
	feel.pivot = 8.0
	feel.roll = -9.0
	feel.pitch = 5.0
	feel.sway = 17.0
	feel.sway_damp = 0.5
	feel.limit = 5.0
	feel.top_gain = 1.1
	feel.give = 1.25
	feel.road = 0.9
	feel.shiver = 0.4
	feel.rev = 14.0
	feel.exhausts = [Vector2(-10.0, 37.0), Vector2(10.0, 37.0)]
	feel.engine = Vector2(0, -3)
	feel.brakes = [Vector2(0.0, 36.5)]
	feel.smoke = 0.9
	feel.track = 5.0
	feel.burnout = 0.1
	feel.tail_at = Vector2(0.0, 3.0)
	feel.tail_piece = 6.0
	feel.tail_width = 4.5
	feel.tail_color = Color(0.72, 0.1, 0.07)
	return feel


## El blindado: pesado. Tarda en girar, cabecea despacio y le tiembla todo. La torreta sigue al fuego.
static func _armored() -> Feel:
	var feel := Feel.new()
	feel.top = Atlas.ARMORED_TOP
	feel.turret = 15.6
	feel.top_at = Atlas.ARMORED_TOP_AT - Vector2(0.0, feel.turret / SCALE)
	feel.pivot = 10.0
	feel.cargo = Atlas.ARMORED_LOAD
	feel.cargo_at = Atlas.ARMORED_LOAD_AT
	feel.wheels = [Vector2(-26.0, -34.2), Vector2(26.0, -34.2), Vector2(-26.4, 23.6), Vector2(26.4, 23.6), Vector2(-26.4, 46.0), Vector2(26.4, 46.0)]
	feel.front_size = Vector2(11.4, 23.0)
	feel.rear_size = Vector2(11.4, 23.0)
	feel.turn = 10.5
	feel.turn_damp = 0.78
	feel.roll = 5.0
	feel.pitch = 10.0
	feel.sway = 9.5
	feel.sway_damp = 0.34
	feel.limit = 4.0
	feel.top_gain = 0.5
	feel.cargo_gain = 0.55
	feel.cargo_sway = 15.0
	feel.give = 0.6
	feel.road = 0.75
	feel.shiver = 0.5
	feel.rev = 8.0
	feel.exhausts = [Vector2(-25.0, 57.0), Vector2(25.0, 57.0)]
	feel.engine = Vector2(0, -40)
	feel.brakes = [Vector2(-20.0, 62.0), Vector2(20.0, 62.0)]
	feel.smoke = 1.7
	feel.track = 7.0
	feel.mast = 10.0
	feel.tail_at = Vector2(-20.0, 2.0)
	feel.tail_piece = 5.0
	feel.tail_width = 5.0
	feel.tail_color = Color(0.55, 0.08, 0.06)
	return feel
