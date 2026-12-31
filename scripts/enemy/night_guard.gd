class_name NightGuard
extends Boss
## El Sereno: el jefe único de la oleada final. Cuida el estacionamiento desde antes de morirse, y todo lo que hace
## sale de ahí: la linterna, la barrera, las multas, los autos estacionados, la corriente y los faroles.
##
## La pelea tiene cuatro partes, según la vida que le queda, y cada una tiene lo suyo:
## - Ronda: hace cumplir el reglamento. Barre con la linterna, pone multas, para el tránsito y baja la barrera.
## - Corriente: no recibe daño hasta que se chocan los generadores que lo alimentan. Con esa corriente prende los autos
##   abandonados, descarga en las cocheras y larga un fogonazo del que hay que taparse.
## - Apagón: solo se ve lo que él alumbra. Se apaga y aparece por otro lado, y los reflectores siguen a cada uno.
## - Última ronda: el alambrado se va cerrando, vuelve lo de antes más difícil, y desde el medio prende el faro. Ahí queda agotado.
##
## Nunca hace dos ataques a la vez. Cada uno depende solo de dónde y hacia dónde empezó (`special_center`, `special_angle`),
## de cuál es (`special_kind`) y del reloj: con eso cada invitado lo ve igual. Lo que además depende de por dónde anda
## cada uno (las cabinas y los reflectores) va en `marks` y viaja con su estado. Cómo se ve está en `NightGuardArt`.

## Cambió de parte: se le caen pedazos que sirven para reparar.
signal phase_started

enum Phase { ROUND, POWER, BLACKOUT, LAST }
enum Attack { BEAM, RING, BANDS, SCREAM, CROSS, TICKETS, SIGNAL, TRAFFIC, SHADE, GATES, SPOTS, AMBUSH, LIGHTHOUSE }
enum StopLight { GREEN, AMBER, RED }

## Qué va haciendo en cada parte, en ronda.
const ROUTINES: Array[Array] = [
	[Attack.BEAM, Attack.TICKETS, Attack.SIGNAL, Attack.RING],
	[Attack.TRAFFIC, Attack.BANDS, Attack.SHADE, Attack.BEAM],
	[Attack.AMBUSH, Attack.AMBUSH, Attack.AMBUSH, Attack.SCREAM, Attack.SPOTS],
	[Attack.CROSS, Attack.TRAFFIC, Attack.GATES, Attack.SIGNAL, Attack.LIGHTHOUSE],
]
## Se suma a `special_kind` cuando gira o se corre para el otro lado. El número entero viaja en un byte.
const REVERSED := 128
const PHASE_NAMES: Array[String] = ["EL SERENO", "CORTOCIRCUITO", "¡APAGÓN!", "LA ÚLTIMA RONDA"]
const PHASE_HINTS: Array[String] = [
	"Cuida el estacionamiento, y no te dio permiso para entrar",
	"La corriente lo protege: rompé los generadores chocándolos",
	"Aparece por cualquier lado: seguí su farol",
	"El alambrado se cierra: quedate adentro",
]
## Lo que ocupa la camioneta al medir si algo la toca.
const TOUCH := 22.0
## Más chica que esto, la barrera ya no deja hueco.
const RING_SHUT := 90.0
const RING_PIECES := 30
## Desde cuánto antes de entrar al mapa salen los autos (píxeles).
const TRAFFIC_RUN_UP := 300.0
## Cuánto más allá del auto empieza su sombra, y a cuánto del borde del mapa se para como mínimo para el fogonazo.
const SHADE_START := 40.0
const SHADE_MARGIN := 420.0
## En qué orden se prenden los haces del faro.
const HOUSE_ARMS: Array[float] = [0.0, PI, PI / 2.0, -PI / 2.0]
## Más cerca que esto no camina cuando el semáforo está en rojo.
const SIGNAL_DISTANCE := 230.0
## Cuánto hace falta alrededor del laberinto, y a qué distancia del medio conviene esperar cada hueco (píxeles).
const GATES_ROOM := 330.0
const GATES_ORBIT := 240.0
## No hay ninguna marca para esa camioneta.
const NO_MARK := Vector2.ZERO
const LIGHT := Color(1.0, 0.84, 0.42)
const POWER_COLOR := Color(0.45, 0.85, 1.0)
const SAFE := Color(0.45, 1.0, 0.5)
## Cómo se ve en cada parte.
const SKINS: Array[Color] = [Color.WHITE, Color(0.85, 1.1, 1.35), Color(1.05, 1.05, 1.1), Color(1.45, 0.95, 0.8)]
## Cuánto se oscurece en el apagón entre un ataque y otro, y cuántos cambios de luz por segundo hace.
const GLOOM := 0.5
const GLOOM_SPEED := 1.6
## Desde cuánto antes conviene salir de lo que va a pegar de golpe (segundos). Lo usa `threatens`.
const NOTICE := 0.6
## Cada cuánto cae un golpe mientras cambia de parte (segundos), y cuántos son.
const SHOW_GAP := 0.4
const SHOW_BEATS := 4
## Cada cuánto explota algo mientras cae (segundos).
const DEATH_GAP := 0.17
## Adónde no va nadie: no hay nada que hacer.
const NOWHERE := Vector2.INF

var phase := Phase.ROUND
## Los generadores que siguen en pie, un bit por cada uno.
var generators := 0
## Un lugar por cada camioneta, en su orden: la cabina donde paga su multa o el reflector que la sigue. NO_MARK si no tiene.
var marks := PackedVector2Array()
## De cada uno, de 0 a 1: si la multa ya se pagó, o cuánto le falta al reflector para pegar.
var charges := PackedFloat32Array()
## Un bit por camioneta, que cambia cada vez que le cae un golpe del cielo: así el invitado ve dónde fue.
var zaps := 0

var _attacks := 0
var _rest := GameConfig.FINAL_RESTS[0]
var _stun := 0.0
## Segundos desde que empezó el alambrado a cerrarse.
var _zone_time := 0.0
var _clock := 0.0
var _has_arrived := false
## Segundos desde que cambió de parte (o llegó): con eso van saliendo los efectos.
var _show_time := 0.0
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
	toughness += GameConfig.FINAL_MATE_HEALTH * (Arena.crew - 1)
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
	if special_time < 0.0:
		return ""
	match attack_kind():
		Attack.SCREAM:
			return "¡METETE EN LA LUZ!"
		Attack.RING, Attack.GATES:
			return "¡SALÍ POR EL HUECO!"
		Attack.TICKETS:
			return "¡MULTADO! PAGÁ EN LA CABINA"
		Attack.SIGNAL:
			return "¡QUIETO!" if signal_light(special_time) == StopLight.RED else "CON EL ROJO, NO TE MUEVAS"
		Attack.TRAFFIC:
			return "¡BUSCÁ EL CARRIL LIBRE!"
		Attack.SHADE:
			return "¡TAPATE DETRÁS DE UN AUTO!"
		Attack.SPOTS:
			return "¡QUE NO TE AGARRE LA LUZ!"
		Attack.LIGHTHOUSE:
			return "¡GIRÁ CON EL FARO!"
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
			Attack.LIGHTHOUSE:
				return _between_beams(point)
			Attack.TICKETS:
				var booth := _closest_booth(point)
				if booth != NOWHERE:
					return booth
			Attack.TRAFFIC:
				# Si el suyo ya está libre, que siga con lo que estaba
				var lane := free_lane(point)
				if lane != NOWHERE and point.distance_to(lane) > GameConfig.FINAL_TRAFFIC_LANE * 0.4:
					return lane
			Attack.SHADE:
				if not is_shaded(point, shade_pulse(special_time), TOUCH):
					return closest_shade(point)
			Attack.AMBUSH:
				if special_time < GameConfig.FINAL_AMBUSH_STRIKE and ambush_reaches(point, TOUCH):
					return _past_the_swing(point)
			Attack.GATES:
				var gate := _next_gate(point)
				if gate >= 0:
					return special_center + Vector2.from_angle(gate_angle(gate)) * GATES_ORBIT
	if phase == Phase.LAST and point.distance_to(Arena.size / 2.0) > zone_radius(0.0) - TOUCH:
		return Arena.size / 2.0
	var best := NOWHERE
	for i in generator_count():
		if generators & 1 << i and (best == NOWHERE or point.distance_squared_to(generator_place(i)) < point.distance_squared_to(best)):
			best = generator_place(i)
	return best


func attack_kind() -> Attack:
	return mini(special_kind & (REVERSED - 1), Attack.LIGHTHOUSE) as Attack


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
		_walk_attacking(delta, player_position)
		return
	_rest -= delta
	if _rest <= 0.0:
		_attack(player_position)
		return
	_walk(delta, player_position, 1.0)


func _walk(delta: float, target: Vector2, stride: float) -> void:
	position += position.direction_to(target) * speed * stride * delta
	_animate_walk(target - position, speed * stride * delta)
	_clamp_to_world()


## Con las multas y los reflectores sigue caminando. Y cuando pone el semáforo en rojo, el que camina es él.
func _walk_attacking(delta: float, target: Vector2) -> void:
	if special_time < 0.0 or _guard > 0.0 or _stun > 0.0:
		return
	match attack_kind():
		Attack.TICKETS, Attack.SPOTS:
			_walk(delta, target, 1.0)
		Attack.SIGNAL:
			if signal_light(special_time) == StopLight.RED and position.distance_to(target) > SIGNAL_DISTANCE:
				_walk(delta, target, GameConfig.FINAL_SIGNAL_STRIDE)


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
	# Con el semáforo en rojo el alambrado también espera: no se puede pedir que se queden quietos y que se muevan
	if phase == Phase.LAST and not forbids_moving():
		_zone_time += delta
	if special_time >= 0.0 and attack_kind() == Attack.SPOTS:
		_step_spots(delta)
	gloom = move_toward(gloom, _wanted_gloom(), GLOOM_SPEED * delta)
	if effects != null:
		_step_show(delta)
		effects.held_lights = _hold_lights()
	if not alive and _dying > 0.0:
		_step_death(delta)


## Cuánto se oscurece todo ahora.
func _wanted_gloom() -> float:
	if not alive:
		return 0.6 if _dying > 0.5 else 0.0
	if _guard > 0.0 and phase == Phase.ROUND:
		# Recién llega: se corta la luz de todo el estacionamiento
		return 1.0
	if special_time >= 0.0:
		match attack_kind():
			Attack.SCREAM:
				return 1.0
			Attack.AMBUSH, Attack.SPOTS:
				return 0.85
			Attack.LIGHTHOUSE:
				return 0.72
			Attack.SHADE:
				return 0.5
	return GLOOM if phase == Phase.BLACKOUT else 0.0


## Las luces fijas de lo que está haciendo. Devuelve cuántas.
func _hold_lights() -> int:
	if not alive:
		return 0
	if special_time >= 0.0:
		match attack_kind():
			Attack.SCREAM:
				_light_lamps()
				return EffectLayer.MAX_HELD
			Attack.SPOTS:
				var count := mini(marks.size(), EffectLayer.MAX_HELD)
				for i in count:
					effects.hold_light(i, marks[i], GameConfig.FINAL_SPOT_RADIUS * 2.2, 1.4 if marks[i] != NO_MARK else 0.0)
				return count
			Attack.AMBUSH:
				# Lo único que alumbra es su farol: ahí va a pegar
				effects.hold_light(0, special_center + Vector2.from_angle(special_angle) * GameConfig.FINAL_AMBUSH_REACH * 0.5, GameConfig.FINAL_AMBUSH_REACH * 1.3, 1.2)
				return 1
			Attack.LIGHTHOUSE, Attack.SHADE:
				effects.hold_light(0, special_center, 900.0, 1.3)
				return 1
	if gloom <= 0.1:
		return 0
	effects.hold_light(0, position, size * 5.0, 1.2)
	return 1


## Se corta la luz de golpe, caen rayos y ahí está. Los que siguen los larga `_step_show`.
func _show_arrival() -> void:
	gloom = 1.0
	_show_time = 0.0
	if effects != null:
		effects.sky_lightning(position, size * 1.6)
		effects.earthquake(position, size * 1.6)
		effects.roar(position)
		Sound.play_roar()


## Mientras cambia de parte, unos golpes más: cada parte se anuncia con lo suyo.
func _step_show(delta: float) -> void:
	var before := _show_time
	_show_time += delta
	if not alive or before > GameConfig.FINAL_PHASE_GUARD:
		return
	var beat := int(_show_time / SHOW_GAP)
	if beat == int(before / SHOW_GAP) or beat > SHOW_BEATS:
		return
	match phase:
		Phase.ROUND:
			if beat == SHOW_BEATS:
				# Prende el farol
				effects.light_burst(position, 520.0, LIGHT)
				effects.roar(position)
			else:
				effects.sky_lightning(position + Vector2.from_angle(beat * 2.3) * 210.0, 80.0)
		Phase.POWER:
			effects.sky_lightning(generator_place((beat - 1) % generator_count()), 90.0)
			effects.lightning(generator_place((beat - 1) % generator_count()), position)
		Phase.BLACKOUT:
			# Revientan los faroles de la calle, de a uno
			effects.lamp_pop(view.get_center() + Vector2.from_angle(beat * 1.9) * Vector2(430, 230))
		Phase.LAST:
			for i in 3:
				effects.sky_lightning(position + Vector2.from_angle((beat * 3 + i) * 0.7) * 250.0, 80.0)
	Sound.play_explosion()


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
	_show_time = 0.0
	marks.clear()
	if effects != null:
		effects.earthquake(position, size * 1.6)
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
	marks.clear()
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
		effects.guard_farewell(position, size)
		Sound.play_roar()
	elif int(_dying / DEATH_GAP) != before:
		var place := position + Vector2(randf_range(-0.8, 0.8), randf_range(-1.0, 0.6)) * size
		effects.add_explosion(place, randf_range(34.0, 58.0))
		effects.elite_death(place, 22.0, LIGHT)
		if int(_dying / DEATH_GAP) % 5 == 0:
			effects.sky_lightning(position, size)
		Sound.play_explosion()


func write_state(packet: Packet) -> void:
	var count := marks.size() if special_time >= 0.0 else 0
	packet.add_byte(phase | int(not alive) << 2 | count << 3)
	packet.add_byte(generators)
	packet.add_byte(zaps)
	for i in count:
		packet.add_point(marks[i])
		packet.add_ratio(charges[i])


func read_state(packet: Packet) -> void:
	var header := packet.read_byte()
	var standing := packet.read_byte() & (1 << generator_count()) - 1
	var struck := packet.read_byte()
	if packet.broken:
		return
	_read_marks(packet, header >> 3 & 7)
	if header & 3 > phase:
		_enter_phase((header & 3) as Phase)
	if standing != generators:
		for i in generator_count():
			if generators & ~standing & 1 << i:
				_show_break(i)
		if standing == 0:
			_be_stunned()
		generators = standing
	for i in prey.size():
		if (struck ^ zaps) & 1 << i:
			_show_zap(prey[i].position)
	zaps = struck
	if header & 4 and alive:
		mirror_death()


## Las cabinas y los reflectores, tal como los tiene el anfitrión.
func _read_marks(packet: Packet, count: int) -> void:
	marks.resize(count)
	charges.resize(count)
	for i in count:
		var place := packet.read_point()
		var charge := packet.read_ratio()
		if packet.broken:
			marks.clear()
			return
		if special_time >= 0.0 and attack_kind() == Attack.TICKETS and charge >= 1.0 and charges[i] < 1.0 and marks[i] == place:
			_show_paid(place)
		# El reflector ya se venía moviendo solo: se corrige de a poco para que no salte
		var is_near := marks[i].distance_to(place) < 120.0
		marks[i] = marks[i].lerp(place, 0.4) if is_near else place
		charges[i] = charge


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
	marks.clear()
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
	marks.clear()
	match kind:
		Attack.BEAM, Attack.CROSS:
			# Empuja hacia donde hay lugar: así nadie queda encerrado contra un borde
			var open := (target - position).orthogonal().dot(target - Arena.size / 2.0)
			var turn := signf(open) if absf(open) > 1.0 else 1.0
			_start_special(position, position.angle_to_point(target) - turn * deg_to_rad(GameConfig.FINAL_BEAM_LEAD), kind | (0 if turn > 0.0 else REVERSED))
		Attack.RING, Attack.GATES:
			if kind == Attack.GATES and phase == Phase.LAST:
				# Con lugar para girar de hueco en hueco sin salirse del alambrado
				target = Arena.size / 2.0 + (target - Arena.size / 2.0).limit_length(maxf(0.0, zone_radius(4.0) - GATES_ROOM))
			var middle := Arena.size / 2.0 - target
			var way := middle.angle() if middle.length() > 60.0 else randf() * TAU
			_start_special(target, way + randf_range(-0.8, 0.8), kind | _any_turn())
		Attack.BANDS:
			_start_special(target, 0.0 if randf() < 0.5 else PI / 2.0, kind)
		Attack.SCREAM:
			var turn := randf() * TAU
			var lamp := target + Vector2.from_angle(turn + PI / 6.0) * GameConfig.FINAL_LAMP_GAP * 0.55
			# Adentro del mapa, que si no su lugar no viaja bien
			_start_special(lamp.clamp(Vector2.ZERO, Arena.size), turn, kind)
		Attack.TICKETS:
			_place_booths()
			_start_special(position, 0.0, kind)
		Attack.SPOTS:
			_place_spots()
			_start_special(position, 0.0, kind)
		Attack.SIGNAL:
			_start_special(position, 0.0, kind)
		Attack.TRAFFIC:
			_start_special(target, randi_range(0, 3) * PI / 2.0, kind | _any_turn())
		Attack.SHADE:
			# El primer auto nunca cae justo adelante de la camioneta: hay que ir a buscarlo
			var place := _place_around(target, 330.0, SHADE_MARGIN)
			_start_special(place, place.angle_to_point(target) + PI / GameConfig.FINAL_SHADE_CARS + randf_range(-0.12, 0.12), kind)
		Attack.AMBUSH:
			var place := _place_around(target, GameConfig.FINAL_AMBUSH_GAP, size)
			_start_special(place, place.angle_to_point(target), kind)
		Attack.LIGHTHOUSE:
			_start_special(Arena.size / 2.0, randf() * TAU, kind | _any_turn())


static func _any_turn() -> int:
	return 0 if randf() < 0.5 else REVERSED


## Un lugar a `gap` píxeles de `target` y lejos de las demás camionetas, sin acercarse al borde más que `margin`.
func _place_around(target: Vector2, gap: float, margin: float) -> Vector2:
	var best := position
	var best_gap := -1.0
	var start := randf() * TAU
	for i in 8:
		var place := (target + Vector2.from_angle(start + i * TAU / 8.0) * gap).clamp(Vector2.ONE * margin, Arena.size - Vector2.ONE * margin)
		var room := place.distance_to(target)
		for player in players:
			if player.alive:
				room = minf(room, place.distance_to(player.position))
		if room > best_gap:
			best = place
			best_gap = room
	return Packet.rounded_point(best)


func special_length() -> float:
	match attack_kind():
		Attack.RING, Attack.GATES:
			return GameConfig.FINAL_RING_AIM + (GameConfig.FINAL_RING_RADIUS + (gate_count() - 1) * GameConfig.FINAL_GATES_SPACE) / _ring_speed()
		Attack.BANDS:
			return GameConfig.FINAL_BAND_FUSE * GameConfig.FINAL_BAND_PULSES
		Attack.SCREAM:
			return GameConfig.FINAL_SCREAM_TIME
		Attack.TICKETS:
			return GameConfig.FINAL_TICKET_TIME
		Attack.SIGNAL:
			return GameConfig.FINAL_SIGNAL_ROUNDS * signal_round()
		Attack.TRAFFIC:
			return GameConfig.FINAL_TRAFFIC_AIM + (GameConfig.FINAL_TRAFFIC_WAVES - 1) * GameConfig.FINAL_TRAFFIC_GAP \
					+ (Arena.size.dot(_traffic_way().abs()) + TRAFFIC_RUN_UP + GameConfig.FINAL_TRAFFIC_LENGTH) / GameConfig.FINAL_TRAFFIC_SPEED
		Attack.SHADE:
			return GameConfig.FINAL_SHADE_AIM + GameConfig.FINAL_SHADE_AGAIN
		Attack.SPOTS:
			return GameConfig.FINAL_SPOT_AIM + GameConfig.FINAL_SPOT_TIME
		Attack.AMBUSH:
			return GameConfig.FINAL_AMBUSH_TIME
		Attack.LIGHTHOUSE:
			return GameConfig.FINAL_HOUSE_AIM + GameConfig.FINAL_HOUSE_STAGE * 3.0 + GameConfig.FINAL_HOUSE_PAUSE
	return GameConfig.FINAL_BEAM_AIM + GameConfig.FINAL_BEAM_TIME


## Si el reloj del ataque pasó por `moment` en este cuadro.
func _passed(moment: float, delta: float) -> bool:
	return special_time >= moment and special_time - delta < moment


## Se apaga donde está y aparece donde empieza el ataque.
func hides() -> bool:
	var kind := attack_kind()
	return kind == Attack.AMBUSH or kind == Attack.SHADE or kind == Attack.LIGHTHOUSE


func _step_special(delta: float) -> void:
	if hides():
		if special_time >= GameConfig.FINAL_AMBUSH_HIDE:
			position = special_center
		if effects != null and (_passed(0.02, delta) or _passed(GameConfig.FINAL_AMBUSH_HIDE, delta)):
			effects.vanish(position, LIGHT)
	match attack_kind():
		Attack.BEAM, Attack.CROSS, Attack.LIGHTHOUSE:
			if special_time >= GameConfig.FINAL_AMBUSH_HIDE:
				position = special_center
			_direction = Figure.direction_of(Vector2.from_angle(beam_angle(special_time)), _direction)
			for i in players.size():
				if players[i].alive and beam_reaches(players[i].position, special_time, TOUCH):
					_graze(i, GameConfig.FINAL_BEAM_DAMAGE, GameConfig.FINAL_HOUSE_GRAZE if attack_kind() == Attack.LIGHTHOUSE else GameConfig.FINAL_GRAZE_WAIT)
			if attack_kind() == Attack.LIGHTHOUSE:
				_show_lighthouse(delta)
		Attack.RING, Attack.GATES:
			for i in players.size():
				if players[i].alive and ring_reaches(players[i].position, special_time, TOUCH):
					_graze(i, GameConfig.FINAL_RING_DAMAGE, GameConfig.FINAL_GRAZE_WAIT)
		Attack.BANDS:
			var pulse := int(special_time / GameConfig.FINAL_BAND_FUSE)
			if pulse != int((special_time - delta) / GameConfig.FINAL_BAND_FUSE):
				_discharge(pulse - 1)
		Attack.TICKETS:
			_collect_tickets()
		Attack.SIGNAL:
			_step_signal(delta)
		Attack.TRAFFIC:
			_step_traffic(delta)
		Attack.SHADE:
			if _passed(GameConfig.FINAL_SHADE_AIM, delta):
				_flash_light(0)
			elif _passed(0.5, delta) or _passed(GameConfig.FINAL_SHADE_AIM + 0.5, delta):
				_show_landing()
		Attack.AMBUSH:
			_direction = Figure.direction_of(Vector2.from_angle(special_angle), _direction)
			if _passed(GameConfig.FINAL_AMBUSH_STRIKE, delta):
				_swing_lantern()


func _end_special() -> void:
	_rest = GameConfig.FINAL_RESTS[phase]
	var routine := ROUTINES[phase]
	match attack_kind():
		Attack.AMBUSH:
			if routine[_attacks % routine.size()] == Attack.AMBUSH:
				_rest = GameConfig.FINAL_CHAIN_REST
		Attack.SCREAM:
			for player in players:
				if player.alive and not is_lit(player.position, 0.0):
					player.damage(boosted(GameConfig.FINAL_SCREAM_DAMAGE * _strength), NAMES[type])
			if effects != null:
				effects.roar(position)
				Sound.play_roar()
		Attack.SHADE:
			_flash_light(1)
		Attack.TICKETS:
			_charge_fines()
		Attack.LIGHTHOUSE:
			# Se le gastó el farol: es el momento de darle con todo
			_stun = GameConfig.FINAL_HOUSE_STUN
			if effects != null:
				effects.light_burst(position, 700.0, LIGHT)
	marks.clear()


## Un golpe que cae del cielo sobre una camioneta.
func _zap(index: int, amount: float) -> void:
	zaps ^= 1 << index
	_show_zap(players[index].position)
	players[index].damage(boosted(amount * _strength), NAMES[type])


func _show_zap(place: Vector2) -> void:
	if effects != null:
		effects.sky_lightning(place, 85.0)
		effects.ground_burst(place, 85.0)
		Sound.play_explosion()


## Si la linterna alumbra `point` cuando el ataque lleva `time` segundos, con `margin` píxeles de más.
func beam_reaches(point: Vector2, time: float, margin: float) -> bool:
	if time < beam_aim() or time > special_length():
		return false
	var gap := point - special_center
	var angle := beam_angle(time)
	for i in arm_count(time):
		var way := Vector2.from_angle(angle + arm_offset(i))
		var along := gap.dot(way)
		if along > 0.0 and along < GameConfig.FINAL_BEAM_LENGTH + margin and absf(gap.cross(way)) < GameConfig.FINAL_BEAM_WIDTH + margin:
			return true
	return false


## Cuánto avisa antes de prenderse.
func beam_aim() -> float:
	return GameConfig.FINAL_HOUSE_AIM if attack_kind() == Attack.LIGHTHOUSE else GameConfig.FINAL_BEAM_AIM


## Cuántos haces hay prendidos. El faro suma uno en cada tramo.
func arm_count(time: float) -> int:
	match attack_kind():
		Attack.BEAM:
			return 1
		Attack.LIGHTHOUSE:
			return clampi(2 + int(maxf(0.0, time - GameConfig.FINAL_HOUSE_AIM) / GameConfig.FINAL_HOUSE_STAGE), 2, HOUSE_ARMS.size())
	return 2


## Hacia dónde va cada haz respecto del primero.
static func arm_offset(index: int) -> float:
	return HOUSE_ARMS[index]


## Del linternazo se sale para el mismo lado que gira, cerca del Sereno: ahí se recorre menos. NOWHERE si a `point` no llega.
func _past_the_beam(point: Vector2) -> Vector2:
	var gap := point - special_center
	if gap.length() > GameConfig.FINAL_BEAM_LENGTH + TOUCH:
		return NOWHERE
	var now := beam_angle(special_time)
	var last := special_angle + _turn() * deg_to_rad(GameConfig.FINAL_BEAM_SWEEP + 14.0)
	for i in 2 if attack_kind() == Attack.CROSS else 1:
		var ahead := fposmod((gap.angle() - now - i * PI) * _turn(), TAU)
		if ahead < absf(last - now) + 45.0 / maxf(gap.length(), 60.0):
			var way := Vector2.from_angle(last + i * PI + _turn() * 0.19)
			var reach := clampf(gap.length(), 200.0, 320.0)
			# Con el alambrado cerrado hay que pasarle más cerca
			while phase == Phase.LAST and reach > 190.0 and (special_center + way * reach).distance_to(Arena.size / 2.0) > zone_radius(1.0) - 60.0:
				reach -= 20.0
			return special_center + way * reach
	return NOWHERE


## Con el faro hay que ir girando en el medio de dos haces. Se cuentan los cuatro, aunque falte prender alguno.
func _between_beams(point: Vector2) -> Vector2:
	var way := (point - special_center).angle()
	var past := fposmod((way - beam_angle(special_time)), PI / 2.0)
	return special_center + Vector2.from_angle(way - past + PI / 4.0 + house_turn(special_time) * 0.3) * 235.0


## Para qué lado gira el faro en ese momento: el último tramo va al revés.
func house_turn(time: float) -> float:
	return _turn() * (1.0 if time < GameConfig.FINAL_HOUSE_AIM + GameConfig.FINAL_HOUSE_STAGE * 2.0 else -1.0)


func _show_lighthouse(delta: float) -> void:
	if effects == null:
		return
	for stage_index in 3:
		if _passed(GameConfig.FINAL_HOUSE_AIM + GameConfig.FINAL_HOUSE_STAGE * stage_index, delta):
			effects.light_burst(special_center, 420.0, LIGHT)
			effects.add_shake(6.0)
			Sound.play_roar()


func beam_angle(time: float) -> float:
	if attack_kind() == Attack.LIGHTHOUSE:
		var spent := maxf(0.0, time - GameConfig.FINAL_HOUSE_AIM)
		var ahead := GameConfig.FINAL_HOUSE_STAGE * 2.0
		var turned := minf(spent, ahead) - maxf(0.0, spent - ahead - GameConfig.FINAL_HOUSE_PAUSE)
		return special_angle + _turn() * turned * deg_to_rad(GameConfig.FINAL_HOUSE_SPIN)
	var run := clampf((time - GameConfig.FINAL_BEAM_AIM) / GameConfig.FINAL_BEAM_TIME, 0.0, 1.0)
	return special_angle + _turn() * run * deg_to_rad(GameConfig.FINAL_BEAM_SWEEP)


## Para qué lado gira la linterna.
func _turn() -> float:
	return -1.0 if special_kind & REVERSED else 1.0


## Cuántas barreras se cierran, una adentro de la otra.
func gate_count() -> int:
	return GameConfig.FINAL_GATES if attack_kind() == Attack.GATES else 1


static func _ring_speed() -> float:
	return GameConfig.FINAL_RING_RADIUS / GameConfig.FINAL_RING_TIME


func ring_radius(time: float, index := 0) -> float:
	return maxf(0.0, GameConfig.FINAL_RING_RADIUS + index * GameConfig.FINAL_GATES_SPACE - _ring_speed() * maxf(0.0, time - GameConfig.FINAL_RING_AIM))


## Para dónde queda el hueco de cada una.
func gate_angle(index: int) -> float:
	return special_angle + index * _turn() * deg_to_rad(GameConfig.FINAL_GATES_TURN)


## Si alguna barrera toca `point`. El hueco sirve hasta que queda demasiado chica.
func ring_reaches(point: Vector2, time: float, margin: float) -> bool:
	if time < GameConfig.FINAL_RING_AIM:
		return false
	var gap := point - special_center
	for i in gate_count():
		var radius := ring_radius(time, i)
		if absf(gap.length() - radius) > GameConfig.FINAL_RING_WIDTH + margin or (radius <= 0.0 and i < gate_count() - 1):
			continue
		if radius < RING_SHUT or absf(angle_difference(gap.angle(), gate_angle(i))) > deg_to_rad(GameConfig.FINAL_RING_GAP):
			return true
	return false


## La próxima barrera que va a pasar por `point`, o -1 si ya no queda ninguna.
func _next_gate(point: Vector2) -> int:
	for i in gate_count():
		if ring_radius(special_time, i) > maxf(RING_SHUT * 0.5, point.distance_to(special_center) - TOUCH - GameConfig.FINAL_RING_WIDTH):
			return i
	return -1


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


# ---------- Las multas

## Una cabina para cada camioneta, a la misma cantidad de segundos de marcha para todos y sin cruzarse con él.
func _place_booths() -> void:
	marks.resize(players.size())
	charges.resize(players.size())
	charges.fill(0.0)
	for i in players.size():
		marks[i] = NO_MARK
		if not players[i].alive:
			continue
		var here := players[i].position
		var gap := clampf(players[i].current_speed() * GameConfig.FINAL_TICKET_TRIP, GameConfig.FINAL_TICKET_NEAR, GameConfig.FINAL_TICKET_FAR)
		var start := randf() * TAU
		var best_score := -INF
		for turn in 8:
			var place := (here + Vector2.from_angle(start + turn * TAU / 8.0) * gap).clamp(Vector2.ONE * 110.0, Arena.size - Vector2.ONE * 110.0)
			var score := minf(here.distance_to(place), gap) + minf(distance_to_line(position, here, place), 180.0)
			if place.x < here.x - 260.0 and place.y > here.y + 180.0:
				# Ahí la taparía el tablero
				score -= 150.0
			if score > best_score:
				best_score = score
				marks[i] = Packet.rounded_point(place)


## La cabina sin pagar más cercana a `point`.
func _closest_booth(point: Vector2) -> Vector2:
	var best := NOWHERE
	for i in marks.size():
		if marks[i] != NO_MARK and charges[i] < 1.0 and (best == NOWHERE or point.distance_squared_to(marks[i]) < point.distance_squared_to(best)):
			best = marks[i]
	return best


## Cualquiera puede pagar la multa de otro: alcanza con pasar por la cabina. Con todas pagas, termina antes.
func _collect_tickets() -> void:
	if mirrored:
		return
	var is_owed := false
	for i in mini(marks.size(), players.size()):
		if marks[i] == NO_MARK or charges[i] >= 1.0:
			continue
		for player in players:
			if player.alive and player.position.distance_to(marks[i]) < GameConfig.FINAL_BOOTH_RADIUS + TOUCH:
				charges[i] = 1.0
				_show_paid(marks[i])
				break
		is_owed = is_owed or (charges[i] < 1.0 and players[i].alive)
	if not is_owed and special_time > 0.5:
		special_time = special_length()


## Se terminó el plazo: al que debe le cae encima, y salpica a los que tenga pegados.
func _charge_fines() -> void:
	for i in mini(marks.size(), players.size()):
		if marks[i] == NO_MARK or charges[i] >= 1.0 or not players[i].alive:
			continue
		var center := players[i].position
		_zap(i, GameConfig.FINAL_TICKET_DAMAGE)
		for other in players:
			if other != players[i] and other.alive and other.position.distance_to(center) < GameConfig.FINAL_TICKET_RADIUS:
				other.damage(boosted(GameConfig.FINAL_TICKET_SPLASH * _strength), NAMES[type])


func _show_paid(place: Vector2) -> void:
	if effects != null:
		effects.paid(place, SAFE)


# ---------- El semáforo

static func signal_round() -> float:
	return GameConfig.FINAL_SIGNAL_GREEN + GameConfig.FINAL_SIGNAL_AMBER + GameConfig.FINAL_SIGNAL_RED


static func signal_light(time: float) -> StopLight:
	var along := fposmod(time, signal_round())
	if along < GameConfig.FINAL_SIGNAL_GREEN:
		return StopLight.GREEN
	return StopLight.AMBER if along < GameConfig.FINAL_SIGNAL_GREEN + GameConfig.FINAL_SIGNAL_AMBER else StopLight.RED


## Si dentro de `ahead` segundos no se puede mover nadie.
func forbids_moving(ahead := 0.0) -> bool:
	var time := special_time + ahead
	return alive and special_time >= 0.0 and attack_kind() == Attack.SIGNAL and time < special_length() and signal_light(time) == StopLight.RED


## Con el rojo, al que se mueve le cae un rayo. Los primeros instantes no cuentan: hay que llegar a frenar.
func _step_signal(delta: float) -> void:
	var along := fposmod(special_time, signal_round())
	var red := GameConfig.FINAL_SIGNAL_GREEN + GameConfig.FINAL_SIGNAL_AMBER
	if along >= red and along - delta < red and effects != null:
		effects.light_burst(position, 460.0, WARNING)
		Sound.play_roar()
	if along < red + GameConfig.FINAL_SIGNAL_GRACE:
		return
	for i in players.size():
		if players[i].alive and players[i].is_moving() and _graze_waits[i] <= 0.0:
			_graze_waits[i] = GameConfig.FINAL_SIGNAL_RED
			_zap(i, GameConfig.FINAL_SIGNAL_DAMAGE)


# ---------- Los autos que salen

func _traffic_way() -> Vector2:
	return Vector2.from_angle(special_angle).round()


## Por dónde va la trompa de los autos de esa tanda, medido a lo largo de los carriles desde donde empezó el ataque.
func traffic_front(wave: int, time: float) -> float:
	var way := _traffic_way()
	var entry := (special_center if way.x + way.y > 0.0 else Arena.size - special_center).dot(way.abs())
	return (time - GameConfig.FINAL_TRAFFIC_AIM - wave * GameConfig.FINAL_TRAFFIC_GAP) * GameConfig.FINAL_TRAFFIC_SPEED - entry - TRAFFIC_RUN_UP


## De cada tres carriles, uno queda libre, y en cada tanda se corre al de al lado. El que tenía la camioneta nunca es el primero.
func is_free_lane(lane: int, wave: int) -> bool:
	return posmod(lane - (1 + wave if _turn() > 0.0 else 2 - wave), 3) == 0


func traffic_reaches(point: Vector2, time: float, margin: float, notice := 0.0) -> bool:
	var way := _traffic_way()
	var gap := point - special_center
	var along := gap.dot(way)
	var side := gap.dot(way.orthogonal()) / GameConfig.FINAL_TRAFFIC_LANE
	var lane := roundi(side)
	if absf(side - lane) * GameConfig.FINAL_TRAFFIC_LANE > GameConfig.FINAL_TRAFFIC_HALF + margin:
		return false
	for wave in GameConfig.FINAL_TRAFFIC_WAVES:
		var past := traffic_front(wave, time) - along
		if past > -margin - notice * GameConfig.FINAL_TRAFFIC_SPEED and past < GameConfig.FINAL_TRAFFIC_LENGTH and not is_free_lane(lane, wave):
			return true
	return false


## El carril libre más cercano para la próxima tanda que va a pasar por `point`.
func free_lane(point: Vector2) -> Vector2:
	var way := _traffic_way()
	var side := way.orthogonal()
	var along := (point - special_center).dot(way)
	var lane := roundi((point - special_center).dot(side) / GameConfig.FINAL_TRAFFIC_LANE)
	if phase == Phase.LAST:
		# Cerca del medio hay más carriles adentro del alambrado
		along = lerpf(along, (Arena.size / 2.0 - special_center).dot(way), 0.6)
	for wave in GameConfig.FINAL_TRAFFIC_WAVES:
		if traffic_front(wave, special_time) - GameConfig.FINAL_TRAFFIC_LENGTH - 80.0 > (point - special_center).dot(way):
			continue
		var best := NOWHERE
		for i in range(lane - 2, lane + 3):
			var middle := special_center + way * along + side * i * GameConfig.FINAL_TRAFFIC_LANE
			# El del borde sirve aunque no se llegue hasta el medio
			var place := Player.clamped_to_world(middle)
			if is_free_lane(i, wave) and place.distance_to(middle) < GameConfig.FINAL_TRAFFIC_LANE * 0.51 and (phase != Phase.LAST or place.distance_to(Arena.size / 2.0) < zone_radius(1.0)) \
					and (best == NOWHERE or point.distance_squared_to(place) < point.distance_squared_to(best)):
				best = place
		return best
	return NOWHERE


func _step_traffic(delta: float) -> void:
	for i in players.size():
		if players[i].alive and traffic_reaches(players[i].position, special_time, TOUCH):
			_graze(i, GameConfig.FINAL_TRAFFIC_DAMAGE, GameConfig.FINAL_GRAZE_WAIT)
	if effects == null:
		return
	var way := _traffic_way()
	var side := way.orthogonal()
	var lane := roundi((view.get_center() - special_center).dot(side) / GameConfig.FINAL_TRAFFIC_LANE) + randi_range(-4, 4)
	for wave in GameConfig.FINAL_TRAFFIC_WAVES:
		if _passed(GameConfig.FINAL_TRAFFIC_AIM + wave * GameConfig.FINAL_TRAFFIC_GAP, delta):
			effects.add_shake(5.0)
			Sound.play_roar()
		var place := special_center + way * (traffic_front(wave, special_time) - GameConfig.FINAL_TRAFFIC_LENGTH) + side * lane * GameConfig.FINAL_TRAFFIC_LANE
		if view.has_point(place) and not is_free_lane(lane, wave):
			effects.tire_smoke(place, way)


# ---------- El fogonazo

## Cuál de los dos fogonazos viene ahora.
static func shade_pulse(time: float) -> int:
	return int(time >= GameConfig.FINAL_SHADE_AIM)


## Hacia dónde queda cada auto. Para el segundo caen en el medio de los primeros.
func shade_angle(index: int, pulse: int) -> float:
	return special_angle + (index + 0.5 * pulse) * TAU / GameConfig.FINAL_SHADE_CARS


## Si a `point` lo tapa un auto, o está más lejos de lo que llega la luz.
func is_shaded(point: Vector2, pulse: int, margin: float) -> bool:
	var gap := point - special_center
	var distance := gap.length()
	if distance > GameConfig.FINAL_SHADE_REACH + margin:
		return true
	if distance < GameConfig.FINAL_SHADE_RING + SHADE_START + margin:
		return false
	var space := TAU / GameConfig.FINAL_SHADE_CARS
	var off := fposmod(gap.angle() - shade_angle(0, pulse) + space / 2.0, space) - space / 2.0
	return absf(off) < deg_to_rad(GameConfig.FINAL_SHADE_HALF) - margin / distance


func closest_shade(point: Vector2) -> Vector2:
	var pulse := shade_pulse(special_time)
	var best := NOWHERE
	for i in GameConfig.FINAL_SHADE_CARS:
		var way := Vector2.from_angle(shade_angle(i, pulse))
		var place := Player.clamped_to_world(special_center + way * clampf((point - special_center).dot(way), GameConfig.FINAL_SHADE_RING + 100.0, GameConfig.FINAL_SHADE_REACH))
		if is_shaded(place, pulse, TOUCH) and (best == NOWHERE or point.distance_squared_to(place) < point.distance_squared_to(best)):
			best = place
	return best


func _flash_light(pulse: int) -> void:
	for player in players:
		if player.alive and not is_shaded(player.position, pulse, 0.0):
			player.damage(boosted(GameConfig.FINAL_SHADE_DAMAGE * _strength), NAMES[type])
	if effects != null:
		effects.light_burst(special_center, GameConfig.FINAL_SHADE_REACH, Color(1.0, 0.95, 0.8))
		for i in GameConfig.FINAL_SHADE_CARS:
			effects.elite_death(special_center + Vector2.from_angle(shade_angle(i, pulse)) * GameConfig.FINAL_SHADE_RING, 26.0, LIGHT)
		Sound.play_roar()


## Los autos que suelta la grúa tocan el piso.
func _show_landing() -> void:
	if effects == null:
		return
	for i in GameConfig.FINAL_SHADE_CARS:
		effects.heavy_landing(special_center + Vector2.from_angle(shade_angle(i, shade_pulse(special_time))) * GameConfig.FINAL_SHADE_RING, 90.0)
	Sound.play_explosion()


# ---------- Los reflectores y las apariciones

func _place_spots() -> void:
	marks.resize(players.size())
	charges.resize(players.size())
	charges.fill(0.0)
	for i in players.size():
		marks[i] = NO_MARK
		if players[i].alive:
			var place := _place_around(players[i].position, GameConfig.FINAL_SPOT_START, 100.0)
			marks[i] = place


## Cada reflector persigue a la suya, un poco más despacio de lo que ella anda. Con dos adentro se carga al doble: juntos es peor.
func _step_spots(delta: float) -> void:
	if special_time < GameConfig.FINAL_SPOT_AIM:
		return
	for i in mini(marks.size(), prey.size()):
		if marks[i] == NO_MARK:
			continue
		if prey[i].alive:
			marks[i] = marks[i].move_toward(prey[i].position, prey[i].current_speed() * GameConfig.FINAL_SPOT_CHASE * delta)
		var caught := 0
		for truck in prey:
			caught += int(truck.alive and truck.position.distance_to(marks[i]) < GameConfig.FINAL_SPOT_RADIUS)
		if charges[i] < 0.0:
			# Recién pegó: tarda en volver a juntar fuerza
			charges[i] += delta / GameConfig.FINAL_SPOT_CHARGE
			continue
		charges[i] = clampf(charges[i] + (caught / GameConfig.FINAL_SPOT_CHARGE if caught > 0 else -2.0) * delta, 0.0, 1.0)
		if charges[i] < 1.0 or mirrored:
			continue
		charges[i] = -1.0
		for j in players.size():
			if players[j].alive and players[j].position.distance_to(marks[i]) < GameConfig.FINAL_SPOT_RADIUS:
				_zap(j, GameConfig.FINAL_SPOT_DAMAGE)


## Si `point` queda adentro de lo que barre el farol cuando aparece.
func ambush_reaches(point: Vector2, margin: float) -> bool:
	var gap := point - special_center
	var distance := gap.length()
	if distance > GameConfig.FINAL_AMBUSH_REACH + margin:
		return false
	return distance < size / 2.0 + margin or absf(angle_difference(gap.angle(), special_angle)) < deg_to_rad(GameConfig.FINAL_AMBUSH_HALF) + margin / distance


## Por el costado que quede más cerca.
func _past_the_swing(point: Vector2) -> Vector2:
	var gap := point - special_center
	var side := signf(angle_difference(special_angle, gap.angle()))
	var way := Vector2.from_angle(special_angle + (side if side != 0.0 else 1.0) * deg_to_rad(GameConfig.FINAL_AMBUSH_HALF + 24.0))
	var place := special_center + way * maxf(gap.length(), 170.0)
	if place.distance_to(Player.clamped_to_world(place)) > 40.0:
		place = special_center + way.reflect(Vector2.from_angle(special_angle)) * maxf(gap.length(), 170.0)
	return place


func _swing_lantern() -> void:
	for player in players:
		if player.alive and ambush_reaches(player.position, 0.0):
			player.damage(boosted(GameConfig.FINAL_AMBUSH_DAMAGE * _strength), NAMES[type])
	if effects != null:
		effects.lantern_swing(special_center, special_angle, deg_to_rad(GameConfig.FINAL_AMBUSH_HALF), GameConfig.FINAL_AMBUSH_REACH, LIGHT)
		Sound.play_explosion()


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
		Attack.RING, Attack.GATES:
			return ring_reaches(point, time, margin)
		Attack.BANDS:
			var left := GameConfig.FINAL_BAND_FUSE - fposmod(time, GameConfig.FINAL_BAND_FUSE)
			return left < NOTICE and is_hot(point, int(time / GameConfig.FINAL_BAND_FUSE), margin)
		Attack.SCREAM:
			return time > GameConfig.FINAL_SCREAM_TIME - NOTICE and not is_lit(point, margin)
		Attack.TICKETS, Attack.SIGNAL:
			return false
		Attack.TRAFFIC:
			return traffic_reaches(point, time, margin, NOTICE)
		Attack.SHADE:
			var pulse := shade_pulse(time)
			return (GameConfig.FINAL_SHADE_AIM if pulse == 0 else special_length()) - time < NOTICE and not is_shaded(point, pulse, margin)
		Attack.SPOTS:
			for i in marks.size():
				if marks[i] != NO_MARK and point.distance_to(marks[i]) < GameConfig.FINAL_SPOT_RADIUS + margin:
					return true
			return false
		Attack.AMBUSH:
			return time < GameConfig.FINAL_AMBUSH_STRIKE and ambush_reaches(point, margin)
	# También por donde está por pasar
	time = maxf(time, beam_aim())
	for i in 4:
		if beam_reaches(point, time + i * 0.3, margin):
			return true
	return false


# ---------- El dibujo

func draw_ground(item: CanvasItem) -> void:
	NightGuardArt.draw_ground(self, item)


## Cuánto se lo ve: cuando se apaga para aparecer en otro lado, nada.
func _presence() -> float:
	if special_time < 0.0 or not hides() or not alive:
		return 1.0
	return clampf(absf(special_time - GameConfig.FINAL_AMBUSH_HIDE) / 0.2, 0.0, 1.0)


func _draw() -> void:
	var presence := _presence()
	if presence > 0.3:
		_draw_halo()
	var offset := Vector2.ZERO
	var color := SKINS[phase]
	if not alive:
		offset = Vector2(sin(_clock * 71.0), cos(_clock * 53.0)) * 6.0
		color = Color(3.4, 3.1, 2.4).lerp(Color(1.3, 0.6, 0.4), clampf(_dying / GameConfig.FINAL_DEATH_TIME, 0.0, 1.0))
	elif _guard > 0.0:
		offset = Vector2(sin(_guard * 71.0), cos(_guard * 53.0)) * 3.0
		color = color.lerp(Color(2.2, 2.1, 1.8), 0.4 + 0.4 * sin(_guard * 30.0))
	elif _stun > 0.0:
		color = Color(0.62, 0.62, 0.72)
	else:
		# Que en el apagón se lo siga viendo; cuando lo alumbra su propio farol hace falta menos
		var is_unlit := special_time >= 0.0 and attack_kind() == Attack.SCREAM
		color = color.lerp(Color(2.6, 2.45, 2.1), gloom * (0.9 if is_unlit else 0.35))
	if presence > 0.0:
		draw_set_transform(offset)
		_draw_figure(Color(color, presence))
		draw_set_transform(Vector2.ZERO)
	if generators != 0:
		_draw_shield()
	if _stun > 0.0:
		for i in 5:
			var way := Vector2.from_angle(_clock * 5.0 + i * TAU / 5.0) * Vector2(46, 14)
			DrawUtil.disc(self, Vector2(0, figure.head + 4.0) + way, 6.0, LIGHT)
	if special_time >= 0.0 and attack_kind() == Attack.SIGNAL:
		NightGuardArt.draw_signal_head(self, Vector2(0, figure.head - 78.0))
	if alive and presence > 0.3:
		var top := maxf(figure.head - 20.0, 24.0 - position.y)
		_draw_boss_bar(top, top - 6.0, Color(1.0, 0.72, 0.15), "★ EL SERENO ★", LIGHT)


## El charco de luz de su farol, y cuando grita o larga el fogonazo, el resplandor.
func _draw_halo() -> void:
	var pulse := 0.5 + 0.5 * sin(_clock * 4.0)
	var center := Vector2(0, figure.feet)
	for i in 3:
		var reach := size * (0.85 + i * 0.3 + pulse * 0.06)
		_oval(Rect2(center - Vector2(reach, reach * 0.6), Vector2(reach, reach * 0.6) * 2.0), Color(LIGHT, 0.26 - i * 0.06))
	if special_time < 0.0:
		return
	if attack_kind() == Attack.SCREAM:
		DrawUtil.disc(self, Vector2.ZERO, size * (0.8 + special_time / GameConfig.FINAL_SCREAM_TIME), Color(LIGHT, 0.3))
	elif attack_kind() == Attack.SHADE:
		DrawUtil.disc(self, Vector2.ZERO, size * (0.7 + 0.8 * NightGuardArt.shade_progress(self)), Color(1.0, 0.95, 0.8, 0.4))


func _draw_shield() -> void:
	var pulse := 0.5 + 0.5 * sin(_clock * 9.0)
	DrawUtil.disc(self, Vector2.ZERO, size * 1.3, Color(POWER_COLOR, 0.16 + 0.08 * pulse))
	draw_arc(Vector2.ZERO, size * 1.3, 0.0, TAU, 44, Color(POWER_COLOR, 0.7 + 0.3 * pulse), 5.0)
