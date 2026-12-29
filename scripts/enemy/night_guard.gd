class_name NightGuard
extends Boss
## El Sereno: el jefe único de la oleada final. Cuida el estacionamiento desde antes de morirse, y todo lo que hace
## sale de ahí: la linterna, la barrera, la corriente y los faroles.
##
## La pelea tiene cuatro partes, según la vida que le queda, y en cada una cambia lo que hay que hacer:
## - Ronda: barre con la linterna y cierra una barrera redonda que deja un hueco.
## - Corriente: no recibe daño hasta que se chocan los generadores que lo alimentan. Después queda aturdido.
## - Apagón: corta la luz, y cuando levanta el farol hay que estar parado en un círculo iluminado.
## - Última ronda: el alambrado se va cerrando y la linterna alumbra para los dos lados.
##
## Nunca hace dos ataques a la vez. Cada uno depende solo de dónde y hacia dónde empezó (`special_center`, `special_angle`),
## de cuál es (`special_kind`) y del reloj: con eso cada invitado lo ve igual.

## Cambió de parte: se le caen pedazos que sirven para reparar.
signal phase_started

enum Phase { ROUND, POWER, BLACKOUT, LAST }
enum Attack { BEAM, RING, BANDS, SCREAM, CROSS }

## Qué va haciendo en cada parte, en ronda.
const ROUTINES: Array[Array] = [
	[Attack.BEAM, Attack.RING],
	[Attack.BANDS, Attack.BEAM, Attack.RING],
	[Attack.SCREAM, Attack.BEAM, Attack.SCREAM, Attack.BANDS],
	[Attack.CROSS, Attack.RING, Attack.CROSS, Attack.BANDS],
]
## Se suma a `special_kind` cuando la linterna gira para el otro lado.
const REVERSED := 8
const PHASE_NAMES: Array[String] = ["EL SERENO", "CORTOCIRCUITO", "¡APAGÓN!", "LA ÚLTIMA RONDA"]
const PHASE_HINTS: Array[String] = [
	"Cuida el estacionamiento, y no te dio permiso para entrar",
	"La corriente lo protege: rompé los generadores chocándolos",
	"Cuando levante el farol, metete en un círculo de luz",
	"El alambrado se cierra: quedate adentro",
]
## Lo que ocupa la camioneta al medir si algo la toca.
const TOUCH := 22.0
## Más chica que esto, la barrera ya no deja hueco.
const RING_SHUT := 90.0
const RING_PIECES := 30
const LIGHT := Color(1.0, 0.84, 0.42)
const POWER_COLOR := Color(0.45, 0.85, 1.0)
const SAFE := Color(0.45, 1.0, 0.5)
const INK := Color(0.07, 0.06, 0.07)
## Cómo se ve en cada parte.
const SKINS: Array[Color] = [Color.WHITE, Color(0.85, 1.1, 1.35), Color(1.05, 1.05, 1.1), Color(1.45, 0.95, 0.8)]
## Cuánto se oscurece en el apagón entre un ataque y otro, y cuántos cambios de luz por segundo hace.
const GLOOM := 0.5
const GLOOM_SPEED := 1.6
## Desde cuánto antes conviene salir de lo que va a pegar de golpe (segundos). Lo usa `threatens`.
const NOTICE := 0.6
## Cada cuánto explota algo mientras cae (segundos).
const DEATH_GAP := 0.2
## Adónde no va nadie: no hay nada que hacer.
const NOWHERE := Vector2.INF

var phase := Phase.ROUND
## Los generadores que siguen en pie, un bit por cada uno.
var generators := 0

var _attacks := 0
var _rest := GameConfig.FINAL_RESTS[0]
var _stun := 0.0
## Segundos desde que empezó el alambrado a cerrarse.
var _zone_time := 0.0
var _clock := 0.0
var _has_arrived := false
## Cuánto falta para que termine de caer.
var _dying := 0.0


func _init(corner: Vector2, scales := Vector3.ONE) -> void:
	type = Type.BOSS_NIGHT_GUARD
	is_boss = true
	max_health = GameConfig.FINAL_BOSS_HEALTH
	speed = GameConfig.FINAL_BOSS_SPEED
	size = GameConfig.FINAL_BOSS_SIZE
	damage = GameConfig.FINAL_BOSS_CONTACT_DAMAGE
	figure = Figure.night_guard
	marks_ground = true
	_strength = scales.z
	gloom = 1.0
	_guard = GameConfig.FINAL_PHASE_GUARD
	_spawn(corner, scales)


## Con varios aguanta más, igual que los demás jefes, y también si el personaje llegó pasado de fuerza.
static func create_final(place: Vector2, toughness: float, level: int) -> NightGuard:
	var boss := NightGuard.new(place, Vector3(toughness * level_factor(GameConfig.FINAL_WAVE, level), 1.0, 1.0))
	boss.position = boss.clamped_to_world(place)
	return boss


func title() -> String:
	return "SERENO"


func stage() -> int:
	return phase + 1


func stage_title() -> String:
	return PHASE_NAMES[phase]


func stage_hint() -> String:
	return PHASE_HINTS[phase]


func stage_marks() -> Array[float]:
	return GameConfig.FINAL_PHASES


func order() -> String:
	if not alive:
		return ""
	if generators != 0:
		return "CHOCÁ LOS GENERADORES: FALTAN %d" % _generators_left()
	if _stun > 0.0:
		return "ATURDIDO: ¡DALE CON TODO!"
	if special_time >= 0.0 and attack_kind() == Attack.SCREAM:
		return "¡METETE EN LA LUZ!"
	if special_time >= 0.0 and attack_kind() == Attack.RING:
		return "¡SALÍ POR EL HUECO!"
	return ""


## Adónde tiene que ir una camioneta que está en `point`, o NOWHERE si alcanza con esquivar.
func goal_for(point: Vector2) -> Vector2:
	if not alive:
		return NOWHERE
	if special_time >= 0.0:
		match attack_kind():
			Attack.SCREAM:
				return closest_lamp(point)
			Attack.RING:
				if point.distance_to(special_center) < ring_radius(special_time) + TOUCH:
					return special_center + Vector2.from_angle(special_angle) * (GameConfig.FINAL_RING_RADIUS + 60.0)
			Attack.BEAM, Attack.CROSS:
				var way_out := _past_the_beam(point)
				if way_out != NOWHERE:
					return way_out
	if phase == Phase.LAST and point.distance_to(Arena.size / 2.0) > zone_radius(0.0) - TOUCH:
		return Arena.size / 2.0
	var best := NOWHERE
	for i in generator_count():
		if generators & 1 << i and (best == NOWHERE or point.distance_squared_to(generator_place(i)) < point.distance_squared_to(best)):
			best = generator_place(i)
	return best


func attack_kind() -> Attack:
	return mini(special_kind & (REVERSED - 1), Attack.CROSS) as Attack


func is_guarded() -> bool:
	return super() or generators != 0


func is_stunned() -> bool:
	return _stun > 0.0


func is_busy() -> bool:
	return special_time >= 0.0 or _guard > 0.0 or _stun > 0.0


func can_be_removed() -> bool:
	return not alive and _dying <= 0.0


func step(delta: float, player_position: Vector2) -> void:
	_cool_down(delta)
	queue_redraw()
	if not alive:
		return
	_check_generators()
	_hurt_outside(delta)
	if is_busy():
		return
	_rest -= delta
	if _rest <= 0.0:
		_attack(player_position)
		return
	position += position.direction_to(player_position) * speed * delta
	_animate_walk(player_position - position, speed * delta)
	_clamp_to_world()


func follow(delta: float, target: Vector2, blend: float) -> void:
	super(delta, target, blend)
	queue_redraw()


## Lo que corre igual en el anfitrión y en los invitados.
func _step_base(delta: float) -> void:
	_clock += delta
	if not _has_arrived:
		_has_arrived = true
		_show_arrival()
	super(delta)
	_stun = maxf(0.0, _stun - delta)
	if phase == Phase.LAST:
		_zone_time += delta
	var is_screaming := special_time >= 0.0 and attack_kind() == Attack.SCREAM
	var dark := 0.0
	if alive and phase == Phase.BLACKOUT:
		dark = 1.0 if is_screaming else GLOOM
	gloom = move_toward(gloom, dark, GLOOM_SPEED * delta)
	if effects != null:
		if is_screaming:
			_light_lamps()
		else:
			effects.held_lights = 0
	if not alive and _dying > 0.0:
		_step_death(delta)


## Se corta la luz, cae un rayo y ahí está.
func _show_arrival() -> void:
	if effects != null:
		effects.sky_lightning(position, size * 1.6)
		effects.earthquake(position, size * 1.6)
		effects.roar(position)
		Sound.play_roar()


func take_damage(amount: float) -> void:
	if generators != 0 or not alive:
		return
	super(amount * (GameConfig.FINAL_STUN_WEAKNESS if _stun > 0.0 else 1.0))


func _next_health() -> float:
	return GameConfig.FINAL_PHASES[phase] if phase < Phase.LAST else 0.0


func _check_stage() -> void:
	if phase < Phase.LAST and health <= max_health * GameConfig.FINAL_PHASES[phase]:
		_enter_phase((phase + 1) as Phase)
		_attacks = 0
		_rest = GameConfig.FINAL_RESTS[phase]
		if phase == Phase.POWER:
			generators = (1 << generator_count()) - 1
		phase_started.emit()


## Lo que se ve al pasar a otra parte, también en un invitado. Corta lo que estaba haciendo.
func _enter_phase(next: Phase) -> void:
	phase = next
	special_time = -1.0
	_stun = 0.0
	_guard = GameConfig.FINAL_PHASE_GUARD
	_zone_time = 0.0
	if effects != null:
		effects.roar(position)
		effects.elite_death(position, size, LIGHT)
		Sound.play_roar()


## La furia de los otros jefes acá no existe: sus partes viajan aparte.
func mirror_fury() -> void:
	enraged = true


func _die() -> void:
	super()
	_dying = GameConfig.FINAL_DEATH_TIME
	_stun = 0.0
	# Ya ganaron: que nadie quede en el camino mientras cae
	for player in players:
		if player.alive:
			player.protect(GameConfig.FINAL_DEATH_TIME + 1.0)


func mirror_death() -> void:
	health = 0.0
	_die()


func _step_death(delta: float) -> void:
	var before := int(_dying / DEATH_GAP)
	_dying -= delta
	if effects == null:
		return
	if _dying <= 0.0:
		effects.add_explosion(position, size * 1.7)
		effects.elite_death(position, size * 1.5, LIGHT)
		effects.roar(position)
		Sound.play_explosion()
	elif int(_dying / DEATH_GAP) != before:
		var place := position + Vector2(randf_range(-0.8, 0.8), randf_range(-1.0, 0.6)) * size
		effects.add_explosion(place, randf_range(34.0, 58.0))
		effects.elite_death(place, 22.0, LIGHT)
		Sound.play_explosion()


func write_state(packet: Packet) -> void:
	packet.add_byte(phase | int(not alive) << 2)
	packet.add_byte(generators)


func read_state(packet: Packet) -> void:
	var header := packet.read_byte()
	var standing := packet.read_byte() & (1 << generator_count()) - 1
	if packet.broken:
		return
	if header & 3 > phase:
		_enter_phase((header & 3) as Phase)
	if standing != generators:
		for i in generator_count():
			if generators & ~standing & 1 << i:
				_show_break(i)
		if standing == 0:
			_be_stunned()
		generators = standing
	if header & 4 and alive:
		mirror_death()


# ---------- Los generadores

## Uno por cada vehículo y dos más.
static func generator_count() -> int:
	return GameConfig.FINAL_GENERATORS + Arena.crew - 1


## Repartidos alrededor del centro del mapa, siempre en los mismos lugares.
static func generator_place(index: int) -> Vector2:
	return Arena.size * (Vector2(0.5, 0.5) + Vector2.from_angle(index * TAU / generator_count() - PI / 2.0) * Vector2(0.3, 0.3))


func _generators_left() -> int:
	var count := 0
	for i in generator_count():
		count += generators >> i & 1
	return count


## Se rompen con cualquier vehículo, a cualquier velocidad: alcanza con pasarles por encima.
func _check_generators() -> void:
	if generators == 0 or _guard > 0.0:
		return
	for i in generator_count():
		if not generators & 1 << i:
			continue
		for player in players:
			if player.alive and player.collides_with_circle(generator_place(i), GameConfig.FINAL_GENERATOR_RADIUS):
				generators &= ~(1 << i)
				_show_break(i)
				break
	if generators == 0:
		_be_stunned()


func _show_break(index: int) -> void:
	if effects != null:
		effects.add_explosion(generator_place(index), 70.0)
		effects.lightning(generator_place(index), position)
		Sound.play_explosion()


## Sin corriente se cae lo que estaba haciendo y queda a tiro un rato.
func _be_stunned() -> void:
	_stun = GameConfig.FINAL_STUN_TIME
	special_time = -1.0
	_rest = GameConfig.FINAL_RESTS[phase]
	if effects != null:
		effects.plates_off(position)


# ---------- El alambrado

## Hasta dónde llega dentro de `ahead` segundos.
func zone_radius(ahead: float) -> float:
	var last := GameConfig.FINAL_ZONE_RADIUS + GameConfig.FINAL_ZONE_PER_MATE * (Arena.crew - 1)
	return lerpf(Arena.size.length() / 2.0, last, minf(1.0, (_zone_time + ahead) / GameConfig.FINAL_ZONE_TIME))


func _hurt_outside(delta: float) -> void:
	if phase != Phase.LAST:
		return
	var reach := zone_radius(0.0)
	for player in players:
		if player.alive and player.position.distance_to(Arena.size / 2.0) > reach:
			player.damage(GameConfig.FINAL_ZONE_DAMAGE * delta, NAMES[type])


# ---------- Los ataques

func _attack(player_position: Vector2) -> void:
	var kind: Attack = ROUTINES[phase][_attacks % ROUTINES[phase].size()]
	# En equipo se turna: una vez a cada uno que siga en pie
	var target := player_position
	if not players.is_empty() and players[_attacks % players.size()].alive:
		target = players[_attacks % players.size()].position
	_attacks += 1
	_direction = Figure.direction_of(target - position, _direction)
	match kind:
		Attack.BEAM, Attack.CROSS:
			# Empuja hacia donde hay lugar: así nadie queda encerrado contra un borde
			var open := (target - position).orthogonal().dot(target - Arena.size / 2.0)
			var turn := signf(open) if absf(open) > 1.0 else 1.0
			_start_special(position, position.angle_to_point(target) - turn * deg_to_rad(GameConfig.FINAL_BEAM_LEAD), kind | (0 if turn > 0.0 else REVERSED))
		Attack.RING:
			var middle := Arena.size / 2.0 - target
			var way := middle.angle() if middle.length() > 60.0 else randf() * TAU
			_start_special(target, way + randf_range(-0.8, 0.8), kind)
		Attack.BANDS:
			_start_special(target, 0.0 if randf() < 0.5 else PI / 2.0, kind)
		Attack.SCREAM:
			var turn := randf() * TAU
			var lamp := target + Vector2.from_angle(turn + PI / 6.0) * GameConfig.FINAL_LAMP_GAP * 0.55
			# Adentro del mapa, que si no su lugar no viaja bien
			_start_special(lamp.clamp(Vector2.ZERO, Arena.size), turn, kind)


func special_length() -> float:
	match attack_kind():
		Attack.RING:
			return GameConfig.FINAL_RING_AIM + GameConfig.FINAL_RING_TIME
		Attack.BANDS:
			return GameConfig.FINAL_BAND_FUSE * GameConfig.FINAL_BAND_PULSES
		Attack.SCREAM:
			return GameConfig.FINAL_SCREAM_TIME
	return GameConfig.FINAL_BEAM_AIM + GameConfig.FINAL_BEAM_TIME


func _step_special(delta: float) -> void:
	match attack_kind():
		Attack.BEAM, Attack.CROSS:
			position = special_center
			for i in players.size():
				if players[i].alive and beam_reaches(players[i].position, special_time, TOUCH):
					_graze(i, GameConfig.FINAL_BEAM_DAMAGE, GameConfig.FINAL_GRAZE_WAIT)
		Attack.RING:
			for i in players.size():
				if players[i].alive and ring_reaches(players[i].position, special_time, TOUCH):
					_graze(i, GameConfig.FINAL_RING_DAMAGE, GameConfig.FINAL_GRAZE_WAIT)
		Attack.BANDS:
			var pulse := int(special_time / GameConfig.FINAL_BAND_FUSE)
			if pulse != int((special_time - delta) / GameConfig.FINAL_BAND_FUSE):
				_discharge(pulse - 1)


func _end_special() -> void:
	_rest = GameConfig.FINAL_RESTS[phase]
	if attack_kind() != Attack.SCREAM:
		return
	for player in players:
		if player.alive and not is_lit(player.position, 0.0):
			player.damage(boosted(GameConfig.FINAL_SCREAM_DAMAGE * _strength), NAMES[type])
	if effects != null:
		effects.roar(position)
		Sound.play_roar()


## Si la linterna alumbra `point` cuando el ataque lleva `time` segundos, con `margin` píxeles de más.
func beam_reaches(point: Vector2, time: float, margin: float) -> bool:
	if time < GameConfig.FINAL_BEAM_AIM or time > special_length():
		return false
	var way := Vector2.from_angle(beam_angle(time))
	var gap := point - special_center
	var along := gap.dot(way)
	if attack_kind() == Attack.CROSS:
		along = absf(along)
	return along > 0.0 and along < GameConfig.FINAL_BEAM_LENGTH + margin and absf(gap.cross(way)) < GameConfig.FINAL_BEAM_WIDTH + margin


## Del linternazo se sale para el mismo lado que gira, cerca del Sereno: ahí se recorre menos. NOWHERE si a `point` no llega.
func _past_the_beam(point: Vector2) -> Vector2:
	var gap := point - special_center
	if gap.length() > GameConfig.FINAL_BEAM_LENGTH + TOUCH:
		return NOWHERE
	var now := beam_angle(special_time)
	var last := special_angle + _turn() * deg_to_rad(GameConfig.FINAL_BEAM_SWEEP + 14.0)
	for i in 2 if attack_kind() == Attack.CROSS else 1:
		var ahead := fposmod((gap.angle() - now - i * PI) * _turn(), TAU)
		if ahead < absf(last - now):
			return special_center + Vector2.from_angle(last + i * PI + _turn() * 0.15) * clampf(gap.length(), 200.0, 320.0)
	return NOWHERE


func beam_angle(time: float) -> float:
	var run := clampf((time - GameConfig.FINAL_BEAM_AIM) / GameConfig.FINAL_BEAM_TIME, 0.0, 1.0)
	return special_angle + _turn() * run * deg_to_rad(GameConfig.FINAL_BEAM_SWEEP)


## Para qué lado gira la linterna.
func _turn() -> float:
	return -1.0 if special_kind & REVERSED else 1.0


func ring_radius(time: float) -> float:
	return GameConfig.FINAL_RING_RADIUS * clampf(1.0 - (time - GameConfig.FINAL_RING_AIM) / GameConfig.FINAL_RING_TIME, 0.0, 1.0)


## Si la barrera toca `point`. El hueco sirve hasta que queda demasiado chica.
func ring_reaches(point: Vector2, time: float, margin: float) -> bool:
	if time < GameConfig.FINAL_RING_AIM:
		return false
	var gap := point - special_center
	var radius := ring_radius(time)
	if absf(gap.length() - radius) > GameConfig.FINAL_RING_WIDTH + margin:
		return false
	return radius < RING_SHUT or absf(angle_difference(gap.angle(), special_angle)) > deg_to_rad(GameConfig.FINAL_RING_GAP)


## Si `point` está en una franja que descarga en esa tanda. Se van alternando.
func is_hot(point: Vector2, pulse: int, margin: float) -> bool:
	var along := (point - special_center).dot(Vector2.from_angle(special_angle)) / GameConfig.FINAL_BAND_WIDTH
	var edge := margin / GameConfig.FINAL_BAND_WIDTH
	return posmod(roundi(along - edge) + pulse, 2) == 0 or posmod(roundi(along + edge) + pulse, 2) == 0


func _discharge(pulse: int) -> void:
	for player in players:
		if player.alive and is_hot(player.position, pulse, 0.0):
			player.damage(boosted(GameConfig.FINAL_BAND_DAMAGE * _strength), NAMES[type])
	if effects != null:
		effects.add_shake(4.0)
		Sound.play_explosion()


## El círculo de luz más cercano. Los faroles forman una trama que cubre todo el mapa: siempre hay uno a mano, sin
## importar cuántos jueguen ni dónde estén.
func closest_lamp(point: Vector2) -> Vector2:
	var best := NOWHERE
	var middle := _lamp_cell(point)
	for row in range(middle.y - 1, middle.y + 2):
		for column in range(middle.x - 1, middle.x + 2):
			var lamp := _lamp_place(column, row)
			if lamp != NOWHERE and (best == NOWHERE or point.distance_squared_to(lamp) < point.distance_squared_to(best)):
				best = lamp
	return best


func is_lit(point: Vector2, margin: float) -> bool:
	return point.distance_to(closest_lamp(point)) < GameConfig.FINAL_LAMP_RADIUS - margin


func _lamp_cell(point: Vector2) -> Vector2i:
	var local := (point - special_center).rotated(-special_angle) / GameConfig.FINAL_LAMP_GAP
	var row := roundi(local.y / 0.866)
	return Vector2i(roundi(local.x - 0.5 * posmod(row, 2)), row)


## Los que caerían apenas afuera se corren hasta el borde. NOWHERE si queda demasiado lejos para que le sirva a alguien.
func _lamp_place(column: int, row: int) -> Vector2:
	var local := Vector2(column + 0.5 * posmod(row, 2), row * 0.866) * GameConfig.FINAL_LAMP_GAP
	var place := special_center + local.rotated(special_angle)
	var margin := Vector2.ONE * GameConfig.FINAL_LAMP_RADIUS
	var inside := place.clamp(margin, Arena.size - margin)
	return inside if inside.distance_to(place) < GameConfig.FINAL_LAMP_GAP * 0.6 else NOWHERE


## Los faroles más cercanos al medio de la pantalla alumbran de verdad: ocupan los últimos lugares de las luces.
func _light_lamps() -> void:
	var strength := 1.5 * minf(1.0, special_time / 0.3)
	var center := view.get_center()
	var middle := _lamp_cell(center)
	var last := -1.0
	for i in EffectLayer.MAX_HELD:
		var best := NOWHERE
		var best_gap := INF
		for row in range(middle.y - 2, middle.y + 3):
			for column in range(middle.x - 2, middle.x + 3):
				var lamp := _lamp_place(column, row)
				var gap := center.distance_squared_to(lamp)
				if gap > last and gap < best_gap:
					best = lamp
					best_gap = gap
		last = best_gap
		effects.hold_light(i, best if best != NOWHERE else Vector2.ZERO, GameConfig.FINAL_LAMP_RADIUS * 2.0, strength if best != NOWHERE else 0.0)
	effects.held_lights = EffectLayer.MAX_HELD


func threatens(point: Vector2, ahead := 0.0, margin := 0.0) -> bool:
	if not alive:
		return false
	if phase == Phase.LAST and point.distance_to(Arena.size / 2.0) > zone_radius(ahead) - margin:
		return true
	if special_time < 0.0:
		return false
	var time := special_time + ahead
	if time >= special_length():
		return false
	margin += TOUCH
	match attack_kind():
		Attack.RING:
			return ring_reaches(point, time, margin)
		Attack.BANDS:
			var left := GameConfig.FINAL_BAND_FUSE - fposmod(time, GameConfig.FINAL_BAND_FUSE)
			return left < NOTICE and is_hot(point, int(time / GameConfig.FINAL_BAND_FUSE), margin)
		Attack.SCREAM:
			return time > GameConfig.FINAL_SCREAM_TIME - NOTICE and not is_lit(point, margin)
	# También por donde está por pasar
	time = maxf(time, GameConfig.FINAL_BEAM_AIM)
	for i in 4:
		if beam_reaches(point, time + i * 0.3, margin):
			return true
	return false


# ---------- El dibujo

func draw_ground(item: CanvasItem) -> void:
	if phase == Phase.LAST and alive:
		_draw_zone(item)
	if special_time >= 0.0:
		match attack_kind():
			Attack.RING:
				_draw_barrier(item)
			Attack.BANDS:
				_draw_bands(item)
			Attack.SCREAM:
				_draw_lamps(item)
			_:
				_draw_beam(item, 0.0)
				if attack_kind() == Attack.CROSS:
					_draw_beam(item, PI)
	for i in generator_count():
		if generators & 1 << i:
			_draw_generator(item, generator_place(i), i)
	item.draw_set_transform(Vector2.ZERO)


## Mientras avisa, una franja y flechas hacia donde va a girar; después, el haz prendido.
func _draw_beam(item: CanvasItem, offset: float) -> void:
	var angle := beam_angle(special_time) + offset
	var way := Vector2.from_angle(angle)
	var from := special_center + way * size * 0.45
	var to := special_center + way * GameConfig.FINAL_BEAM_LENGTH
	var is_on := special_time >= GameConfig.FINAL_BEAM_AIM
	if is_on:
		_draw_lane(item, from, to, GameConfig.FINAL_BEAM_WIDTH + 14.0, 0.0, Color(WARNING, 1.6))
		_draw_lane(item, from, to, GameConfig.FINAL_BEAM_WIDTH, 1.0, Color(LIGHT, 1.8))
		_draw_lane(item, from, to, GameConfig.FINAL_BEAM_WIDTH * 0.45, 1.0, Color(1.0, 0.98, 0.86, 2.4))
	else:
		_draw_lane(item, from, to, GameConfig.FINAL_BEAM_WIDTH, special_time / GameConfig.FINAL_BEAM_AIM)
	# Hasta dónde va a llegar
	var last := special_angle + offset + _turn() * deg_to_rad(GameConfig.FINAL_BEAM_SWEEP)
	var left := absf(angle_difference(angle, last))
	for i in 6:
		var ahead := 0.2 + i * 0.32 + fposmod(special_time * 0.6, 0.32)
		if ahead > left:
			break
		for reach: float in [230.0, 420.0]:
			var turn := angle + _turn() * ahead
			_draw_chevron(item, special_center + Vector2.from_angle(turn) * reach, turn + _turn() * PI / 2.0, 30.0,
					Color(WARNING.lerp(LIGHT, 0.45), 0.75 * (1.0 - i * 0.14)))
	item.draw_set_transform(Vector2.ZERO)


## La barrera del estacionamiento, roja y blanca, que se cierra. El hueco va marcado en verde.
func _draw_barrier(item: CanvasItem) -> void:
	var radius := ring_radius(special_time)
	var strength := clampf(special_time / 0.25, 0.0, 1.0)
	var is_moving := special_time >= GameConfig.FINAL_RING_AIM
	DrawUtil.disc(item, special_center, radius, Color(WARNING, 0.1 * strength))
	var length := radius * TAU / RING_PIECES * 0.94
	var half := GameConfig.FINAL_RING_WIDTH
	var gap := deg_to_rad(GameConfig.FINAL_RING_GAP)
	for i in RING_PIECES:
		# Arrancan desde los bordes del hueco, para que sea siempre del mismo tamaño
		var turn := special_angle + gap + (i + 0.5) * (TAU - gap * 2.0) / RING_PIECES
		item.draw_set_transform(special_center + Vector2.from_angle(turn) * radius, turn + PI / 2.0)
		DrawUtil.rect(item, Rect2(-length / 2.0, -half, length, half * 2.0), Color(INK, 0.9 * strength))
		var color := Color(0.95, 0.16, 0.1) if i % 2 else Color(0.96, 0.94, 0.88)
		if not is_moving:
			color.a = 0.45 + 0.35 * sin(special_time * 18.0)
		DrawUtil.rect(item, Rect2(-length / 2.0, -half + 4.0, length, half * 2.0 - 8.0), Color(color, color.a * strength))
	if radius < RING_SHUT:
		return
	for i in 4:
		var way := Vector2.from_angle(special_angle)
		var along := fposmod(special_time * 1.4 + i * 0.25, 1.0)
		_draw_chevron(item, special_center + way * (radius - 70.0 + along * 170.0), special_angle, 46.0, Color(SAFE, 0.95 * sin(along * PI) * strength))


## Franjas como cocheras: las que se llenan van a descargar. La que acaba de hacerlo queda encendida un instante.
func _draw_bands(item: CanvasItem) -> void:
	var fuse := GameConfig.FINAL_BAND_FUSE
	var pulse := int(special_time / fuse)
	var progress := fposmod(special_time, fuse) / fuse
	var width := GameConfig.FINAL_BAND_WIDTH
	var reach := Arena.size.length()
	var count := ceili(reach / width)
	item.draw_set_transform(special_center, special_angle)
	for i in range(-count, count + 1):
		if posmod(i + pulse, 2) == 0:
			DrawUtil.rect(item, Rect2(i * width - width / 2.0, -reach, width, reach * 2.0), Color(WARNING, 0.17))
			DrawUtil.rect(item, Rect2(i * width - width / 2.0 * progress, -reach, width * progress, reach * 2.0), Color(WARNING, 0.2))
			for side: float in [-0.5, 0.5]:
				DrawUtil.rect(item, Rect2((i + side) * width - 3.0, -reach, 6.0, reach * 2.0), Color(1.0, 0.75, 0.2, 0.85))
		elif pulse > 0 and progress < 0.22:
			var strength := 1.0 - progress / 0.22
			DrawUtil.rect(item, Rect2(i * width - width / 2.0, -reach, width, reach * 2.0), Color(POWER_COLOR, 0.55 * strength))
			for line in 3:
				DrawUtil.rect(item, Rect2((i + (line - 1) * 0.3) * width - 3.0, -reach, 6.0, reach * 2.0), Color(1, 1, 1, 0.9 * strength))
	item.draw_set_transform(Vector2.ZERO)


## Los círculos de luz, que se achican hasta que llega el grito.
func _draw_lamps(item: CanvasItem) -> void:
	var progress := special_time / GameConfig.FINAL_SCREAM_TIME
	var middle := _lamp_cell(view.get_center())
	var radius := GameConfig.FINAL_LAMP_RADIUS
	for row in range(middle.y - 2, middle.y + 3):
		for column in range(middle.x - 2, middle.x + 3):
			var lamp := _lamp_place(column, row)
			if lamp == NOWHERE:
				continue
			DrawUtil.disc(item, lamp, radius, Color(LIGHT, 0.4))
			DrawUtil.disc(item, lamp, radius * progress, Color(1.0, 0.95, 0.75, 0.4))
			item.draw_arc(lamp, radius, 0.0, TAU, 40, Color(1.0, 0.95, 0.7), 5.0)
			for i in 4:
				var way := Vector2.from_angle(i * PI / 2.0 + PI / 4.0)
				_draw_chevron(item, lamp + way * (radius + 16.0 + 10.0 * sin(_clock * 7.0)), way.angle() + PI, 26.0, Color(1.0, 0.95, 0.7, 0.95))
			item.draw_set_transform(Vector2.ZERO)
	# El grito que junta fuerza alrededor de él
	item.draw_arc(position, size * (3.0 - 2.0 * progress), 0.0, TAU, 48, Color(WARNING, 0.4 + 0.5 * progress), 6.0)


## Un generador: motor amarillo y negro que larga chispas, con el cable de luz hasta el Sereno.
func _draw_generator(item: CanvasItem, place: Vector2, index: int) -> void:
	var beat := 0.5 + 0.5 * sin(_clock * 6.0 + index * 2.0)
	var from := place + Vector2(0, -30)
	var to := position + Vector2(0, -size * 0.3)
	var side := from.direction_to(to).orthogonal()
	var last := from
	for i in range(1, 9):
		var next := from.lerp(to, i / 8.0) + side * (sin(_clock * 37.0 + i * 2.7 + index) * 14.0 if i < 8 else 0.0)
		item.draw_line(last, next, Color(POWER_COLOR, 0.35), 9.0)
		item.draw_line(last, next, Color(0.9, 1.0, 1.0, 0.85), 3.0)
		last = next
	DrawUtil.disc(item, place, 62.0 + beat * 10.0, Color(LIGHT, 0.22))
	item.draw_arc(place, 58.0 + beat * 8.0, 0.0, TAU, 36, Color(LIGHT, 0.95), 4.0)
	DrawUtil.rect(item, Rect2(place + Vector2(-32, -22), Vector2(64, 46)), INK)
	DrawUtil.rect(item, Rect2(place + Vector2(-29, -19), Vector2(58, 40)), Color(0.86, 0.6, 0.1))
	for i in 4:
		DrawUtil.rect(item, Rect2(place + Vector2(-26 + i * 15, 9), Vector2(8, 12)), INK)
	DrawUtil.rect(item, Rect2(place + Vector2(-20, -40), Vector2(40, 24)), INK)
	DrawUtil.rect(item, Rect2(place + Vector2(-17, -37), Vector2(34, 18)), Color(0.42, 0.45, 0.48))
	DrawUtil.disc(item, from, 9.0 + beat * 4.0, POWER_COLOR)
	DrawUtil.disc(item, from, 5.0, Color.WHITE)
	DrawUtil.text_centered(item, Fonts.plate, place.x + 1.0, place.y + 53.0, "¡CHOCALO!", 17, INK)
	DrawUtil.text_centered(item, Fonts.plate, place.x, place.y + 52.0, "¡CHOCALO!", 17, LIGHT)


## El alambrado: afuera todo rojo, y postes con púas que marcan el borde.
func _draw_zone(item: CanvasItem) -> void:
	var center := Arena.size / 2.0
	var radius := zone_radius(0.0)
	var outside := Arena.size.length() / 2.0
	item.draw_arc(center, radius + outside / 2.0, 0.0, TAU, 72, Color(0.75, 0.04, 0.02, 0.34), outside)
	item.draw_arc(center, radius, 0.0, TAU, 72, Color(INK, 0.9), 9.0)
	item.draw_arc(center, radius, 0.0, TAU, 72, Color(1.0, 0.3, 0.12), 4.0)
	var posts := 44
	for i in posts:
		var turn := i * TAU / posts
		item.draw_set_transform(center + Vector2.from_angle(turn) * radius, turn)
		DrawUtil.rect(item, Rect2(-13, -5, 26, 10), INK)
		DrawUtil.rect(item, Rect2(-10, -3, 20, 6), Color(0.7, 0.68, 0.62))
	item.draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	_draw_halo()
	var offset := Vector2.ZERO
	var color := SKINS[phase]
	if not alive:
		offset = Vector2(sin(_clock * 71.0), cos(_clock * 53.0)) * 6.0
		color = Color(2.6, 2.3, 1.7).lerp(Color(1.3, 0.6, 0.4), clampf(_dying / GameConfig.FINAL_DEATH_TIME, 0.0, 1.0))
	elif _guard > 0.0:
		offset = Vector2(sin(_guard * 71.0), cos(_guard * 53.0)) * 3.0
		color = color.lerp(Color(2.2, 2.1, 1.8), 0.4 + 0.4 * sin(_guard * 30.0))
	elif _stun > 0.0:
		color = Color(0.62, 0.62, 0.72)
	else:
		# Que en el apagón se lo siga viendo
		color = color.lerp(Color(2.6, 2.45, 2.1), gloom)
	draw_set_transform(offset)
	_draw_figure(color)
	draw_set_transform(Vector2.ZERO)
	if generators != 0:
		_draw_shield()
	if _stun > 0.0:
		for i in 5:
			var way := Vector2.from_angle(_clock * 5.0 + i * TAU / 5.0) * Vector2(46, 14)
			DrawUtil.disc(self, Vector2(0, figure.head + 4.0) + way, 6.0, LIGHT)
	if alive:
		var top := maxf(figure.head - 20.0, 24.0 - position.y)
		_draw_boss_bar(top, top - 6.0, Color(1.0, 0.72, 0.15), "★ EL SERENO ★", LIGHT)


## El charco de luz de su farol, y cuando grita, el resplandor.
func _draw_halo() -> void:
	var pulse := 0.5 + 0.5 * sin(_clock * 4.0)
	var center := Vector2(0, figure.feet)
	for i in 3:
		var reach := size * (0.85 + i * 0.3 + pulse * 0.06)
		_oval(Rect2(center - Vector2(reach, reach * 0.6), Vector2(reach, reach * 0.6) * 2.0), Color(LIGHT, 0.26 - i * 0.06))
	if special_time >= 0.0 and attack_kind() == Attack.SCREAM:
		DrawUtil.disc(self, Vector2.ZERO, size * (0.8 + special_time / GameConfig.FINAL_SCREAM_TIME), Color(LIGHT, 0.3))


func _draw_shield() -> void:
	var pulse := 0.5 + 0.5 * sin(_clock * 9.0)
	DrawUtil.disc(self, Vector2.ZERO, size * 1.3, Color(POWER_COLOR, 0.16 + 0.08 * pulse))
	draw_arc(Vector2.ZERO, size * 1.3, 0.0, TAU, 44, Color(POWER_COLOR, 0.7 + 0.3 * pulse), 5.0)
