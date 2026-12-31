class_name ScrapperBoss
extends Boss
## El Chatarrero: construye. Arma torretas alrededor de las camionetas, que tiran mientras nadie las rompa, y lo que tira queda
## clavado en el piso hasta que prende el imán: entonces todo vuelve volando hacia él, y no hay que estar en el medio.
## Tira abanicos y, cada tanto, una ronda para todos lados. Mientras conserva las chapas aguanta más; furioso las pierde y tira el doble.
## Transformado, el imán arrastra también a las camionetas mientras les caen chapas, y al final revienta.
## La segunda vez también tira en espiral; desde la tercera, malherido, se cubre con chapas que giran y hay que romper.

enum State { WALKING, AIMING, TIRED, BUILDING, PULLING }
## Cómo sale una tanda. En RECALL no sale nada: vuelve todo lo que quedó clavado.
enum Pattern { FAN, RING, SPIRAL, TURRET, RECALL }

class ScrapShot:
	var position: Vector2
	var velocity: Vector2
	var turn: float
	## Segundos desde que salió; negativo si todavía no salió.
	var time := 0.0
	var spent := false
	## Cuánto vuela antes de clavarse.
	var life := 0.0
	## Está clavado en el piso: no lastima. Y cuánto le queda ahí.
	var landed := false
	var rest := 0.0
	## Vuelve hacia él, y qué tan rápido va.
	var back := false
	var pace := 0.0
	## Lo tira una torreta, y cuál.
	var is_fired := false
	var turret: ScrapTurret
	## En un invitado, si la noticia del tiro llegó antes que la torreta: se avisa igual.
	var is_loose := false

## Cuánto falta para tocar la camioneta, además de su propio tamaño.
const SHOT_REACH := 13.0
## Entre las dos tandas que tira furioso.
const SECOND_VOLLEY := 0.45
## Chapas que giran a su alrededor cuando se cubre: se van cayendo a medida que se rompen.
const PLATES := 6
const MAGNET_COLOR := Color(0.4, 0.72, 1.0)
## Pasado de brillo, para que se note también de noche y al atardecer.
const SPARK_COLOR := Color(0.42, 1.25, 2.6)
## Desde qué altura cae una chapa.
const DROP_HEIGHT := 420.0
## Lo más que dura un estado: así viaja su reloj en un byte.
const MAX_STATE := 4.0
const HAZARD := Color(1.0, 0.8, 0.12)

var state := State.WALKING
var shots: Array[ScrapShot] = []
## Las que armó. Alguna puede ya no existir.
var turrets: Array[ScrapTurret] = []

var _state_timer := 0.0
var _throw_cooldown := 1.5
var _build_cooldown := 0.8
var _recall_cooldown := 5.0
## Lo que falta para que tire la próxima torreta, y a cuál le toca.
var _turret_wait := 1.0
var _turret_turn := 0
## Con el imán prendido, cuánto falta para que la chatarra se suelte del piso.
var _pull := 0.0
var _throws := 0
var _volleys_left := 0
var _pattern := Pattern.FAN
var _aim := 0.0
## Lo que aguantan las chapas nuevas, cuántas se ven y si ya las usó.
var _plates_health := 0.0
var _plates := 0
var _has_covered := false
var _spin := 0.0
## Las chapas que ya largó en este imán.
var _drops := 0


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
	_last_skin = Color(0.78, 1.12, 1.9)
	_aura = Color(0.25, 0.6, 1.0)
	_strength = scales.z
	_spawn(corner, scales)
	_open_air()


func step(delta: float, player_position: Vector2) -> void:
	_update_shots(delta)
	if not alive:
		return
	_cool_down(delta)
	_throw_cooldown -= delta
	_build_cooldown -= delta
	_recall_cooldown -= delta
	_state_timer -= delta
	_spin += delta * 1.8
	if is_busy():
		queue_redraw()
		return
	if state != State.PULLING:
		_fire_turrets(delta)
	match state:
		State.WALKING:
			if _is_special_due():
				_start_special(position, 0.0)
				return
			position += position.direction_to(player_position) * speed * delta
			_animate_walk(player_position - position, speed * delta)
			if _build_cooldown <= 0.0 and _count_turrets() < _most_turrets():
				_build(player_position)
			elif _recall_cooldown <= 0.0 and count_landed() >= GameConfig.SCRAPPER_RECALL_MIN:
				_recall_cooldown = _pause(GameConfig.SCRAPPER_RECALL_COOLDOWN)
				_send_volley(position, 0.0, Pattern.RECALL)
				_enter(State.PULLING, GameConfig.SCRAPPER_RECALL_AIM + GameConfig.SCRAPPER_RECALL_TIME)
			elif _throw_cooldown <= 0.0 and position.distance_to(player_position) < GameConfig.SCRAPPER_THROW_RANGE:
				_throws += 1
				_pattern = _next_pattern()
				_volleys_left = 2 if enraged and _pattern != Pattern.SPIRAL else 1
				_aim = position.angle_to_point(_throw_target(player_position))
				_enter(State.AIMING, GameConfig.SCRAPPER_AIM_TIME)
		State.AIMING:
			_direction = Figure.direction_of(Vector2.from_angle(_aim), _direction)
			if _state_timer <= 0.0:
				_throw(player_position)
		State.TIRED, State.BUILDING, State.PULLING:
			if _state_timer <= 0.0:
				_enter(State.WALKING, 0.0)
	_clamp_to_world()
	queue_redraw()


## A quién le tira: una vez a cada camioneta de las que tiene a tiro.
func _throw_target(player_position: Vector2) -> Vector2:
	var target := _prey_for(_throws + _volleys_left)
	return target.position if target != null and target.position.distance_to(position) < GameConfig.SCRAPPER_THROW_RANGE else player_position


## Cuántas puede tener a la vez.
func _most_turrets() -> int:
	return mini(GameConfig.SCRAPPER_TURRETS + maxi(0, _count_prey() - 1) + int(enraged), 5)


func _count_turrets() -> int:
	var count := 0
	for i in range(turrets.size() - 1, -1, -1):
		if not is_instance_valid(turrets[i]):
			turrets.remove_at(i)
		else:
			count += int(turrets[i].alive)
	return count


## Tira los pedazos de una torreta detrás de cada camioneta: queda entre dos fuegos hasta que la rompan.
func _build(player_position: Vector2) -> void:
	_build_cooldown = _pause(GameConfig.SCRAPPER_BUILD_COOLDOWN)
	_throws += 1
	for i in mini(maxi(1, _count_prey()), _most_turrets() - _count_turrets()):
		var target := _prey_for(_throws + i)
		var center := target.position if target != null else player_position
		var way := position.direction_to(center).rotated(0.6 if (_throws + i) % 2 == 0 else -0.6)
		var place := Player.clamped_to_world(center + way * GameConfig.SCRAPPER_TURRET_GAP)
		if place.distance_to(center) < GameConfig.SCRAPPER_TURRET_GAP * 0.7:
			place = Player.clamped_to_world(center + way.orthogonal() * GameConfig.SCRAPPER_TURRET_GAP)
		set_blast(Blast.Kind.TURRET, place, GameConfig.SCRAPPER_TURRET_FUSE)
	_enter(State.BUILDING, GameConfig.SCRAPPER_TURRET_FUSE)


## Tiran de a una, por turno: siempre se ve de dónde viene.
func _fire_turrets(delta: float) -> void:
	_turret_wait -= delta
	if _turret_wait > 0.0:
		return
	var count := _count_turrets()
	if count == 0:
		return
	_turret_wait = maxf(0.6, GameConfig.SCRAPPER_TURRET_COOLDOWN / count)
	_turret_turn += 1
	var turret := turrets[_turret_turn % turrets.size()]
	if turret.is_ready():
		_send_volley(turret.position, turret.aim, Pattern.TURRET)


func count_landed() -> int:
	var count := 0
	for shot in shots:
		count += int(shot.landed)
	return count


func _burst(blast: Blast) -> void:
	super(blast)
	if blast.kind == Blast.Kind.TURRET and not mirrored and alive:
		built.emit(Type.SCRAP_TURRET, blast.position, max_health * GameConfig.SCRAPPER_TURRET_HEALTH)


func _show_burst(blast: Blast) -> void:
	effects.scrap_drop(blast.position, blast.radius)


## Las chapas frenan parte de cada golpe hasta que se enfurece y las pierde.
func take_damage(amount: float) -> void:
	if _plates > 0 and not mirrored:
		if is_guarded():
			return
		_plates_health -= amount * weakness
		_show_plates(clampi(ceili(_plates_health / (max_health * GameConfig.SCRAPPER_PLATES_AMOUNT) * PLATES), 0, PLATES))
		super(0.0)
		return
	super(amount if enraged else amount * GameConfig.SCRAPPER_ARMOR)
	if rank > 1 and alive and not mirrored and not _has_covered and health <= max_health * GameConfig.SCRAPPER_PLATES_HEALTH:
		_has_covered = true
		_plates_health = max_health * GameConfig.SCRAPPER_PLATES_AMOUNT
		_show_plates(PLATES)


## Cambió cuántas chapas lo cubren: al ponérselas brilla y cuando se cae la última vuelan todas.
func _show_plates(count: int) -> void:
	if effects != null and count != _plates:
		if count == 0:
			effects.plates_off(position)
		elif _plates == 0:
			effects.roar(position)
		else:
			effects.scrap_hit(position, _spin)
	_plates = count


func _next_pattern() -> Pattern:
	if rank > 0 and _throws % GameConfig.SCRAPPER_SPIRAL_EVERY == 0:
		return Pattern.SPIRAL
	return Pattern.RING if _throws % GameConfig.SCRAPPER_RING_EVERY == 0 else Pattern.FAN


func _enrage() -> void:
	super()
	_drop_plates()


func _unleash() -> void:
	super()
	_volleys_left = 0
	_enter(State.TIRED, 0.0)


func begin_special(center: Vector2, angle: float, late := 0.0) -> void:
	super(center, angle, late)
	_drops = 0
	_pull = GameConfig.SCRAPPER_MAGNET_AIM - late


func special_length() -> float:
	return GameConfig.SCRAPPER_MAGNET_AIM + GameConfig.SCRAPPER_MAGNET_TIME


## En cada computadora arrastra a todas: la que maneja otro vuelve enseguida adonde esa dice que está, y la propia cede.
func _step_special(delta: float) -> void:
	position = special_center
	var run := special_time - GameConfig.SCRAPPER_MAGNET_AIM
	if run < 0.0:
		return
	for player in prey:
		if player.alive and player.position.distance_to(position) > size:
			player.position = Player.clamped_to_world(player.position.move_toward(position, GameConfig.SCRAPPER_MAGNET_PULL * delta))
	if mirrored:
		return
	if run >= _drops * GameConfig.SCRAPPER_DROP_GAP and run < GameConfig.SCRAPPER_MAGNET_TIME - 0.3:
		_drop_sheet()


## Una cae encima de una camioneta y la siguiente cerca. Con varias, se turnan.
func _drop_sheet() -> void:
	_drops += 1
	if players.is_empty():
		return
	var target := players[_drops / 2 % players.size()]
	if target.alive:
		var spread := 0.0 if _drops % 2 == 1 else GameConfig.SCRAPPER_DROP_SPREAD
		var place := target.position + Vector2.from_angle(randf() * TAU) * randf_range(0.5, 1.0) * spread
		set_blast(Blast.Kind.SHEET, Player.clamped_to_world(place), GameConfig.SCRAPPER_DROP_FUSE)


## Hasta dónde llega el estallido, contando lo que arrastra mientras tanto, y el camino de lo que está por volver.
func threatens(point: Vector2, ahead := 0.0, margin := 0.0) -> bool:
	for shot in shots:
		if (shot.back or (shot.landed and _pull > 0.0)) and distance_to_line(point, shot.position, position) < SHOT_REACH * 2.0 + margin:
			return true
	return special_time >= 0.0 and point.distance_to(special_center) - GameConfig.SCRAPPER_MAGNET_PULL * ahead < GameConfig.SCRAPPER_MAGNET_RADIUS + margin


func _end_special() -> void:
	super()
	_strike(GameConfig.SCRAPPER_MAGNET_DAMAGE, special_center, GameConfig.SCRAPPER_MAGNET_RADIUS)
	if effects != null:
		effects.earthquake(special_center, GameConfig.SCRAPPER_MAGNET_RADIUS)
		effects.plates_off(special_center)
	if not mirrored:
		_enter(State.TIRED, GameConfig.SCRAPPER_TIRED_TIME)


func mirror_fury() -> void:
	super()
	_drop_plates()


func _drop_plates() -> void:
	if effects != null:
		effects.plates_off(position)


func write_state(packet: Packet) -> void:
	super(packet)
	packet.add_byte(state | _pattern << 3)
	packet.add_byte(_plates)
	packet.add_ratio(maxf(0.0, _state_timer) / MAX_STATE)
	packet.add_angle(_aim)


func read_state(packet: Packet) -> void:
	super(packet)
	var header := packet.read_byte()
	var plates := mini(packet.read_byte(), PLATES)
	state = mini(header & 7, State.PULLING) as State
	_pattern = mini(header >> 3, Pattern.SPIRAL) as Pattern
	_state_timer = packet.read_ratio() * MAX_STATE
	_aim = packet.read_angle()
	if not packet.broken and plates != _plates:
		_show_plates(plates)


func follow(delta: float, target: Vector2, blend: float) -> void:
	super(delta, target, blend)
	_state_timer -= delta
	_spin += delta * 1.8
	_update_shots(delta)
	queue_redraw()


func _facing(way: Vector2) -> Vector2:
	return Vector2.from_angle(_aim) if state == State.AIMING else way


func _enter(next: State, duration: float) -> void:
	state = next
	_state_timer = duration


func _throw(player_position: Vector2) -> void:
	_send_volley(position, _aim, _pattern)
	_volleys_left -= 1
	if _volleys_left > 0:
		# La segunda ronda pasa por los huecos de la primera; el segundo abanico corrige la puntería
		_aim = _aim + PI / GameConfig.SCRAPPER_RING_SHOTS if _pattern == Pattern.RING else position.angle_to_point(_throw_target(player_position))
		_enter(State.AIMING, SECOND_VOLLEY)
		return
	_throw_cooldown = _pause(GameConfig.SCRAPPER_THROW_COOLDOWN)
	# Se queda plantado mientras sale la espiral
	var busy := GameConfig.SCRAPPER_SPIRAL_SHOTS * GameConfig.SCRAPPER_SPIRAL_GAP if _pattern == Pattern.SPIRAL else 0.0
	_enter(State.TIRED, GameConfig.SCRAPPER_TIRED_TIME + busy)


func add_volley(center: Vector2, angle: float, number: int, late := 0.0) -> void:
	var pattern := mini(number, Pattern.RECALL) as Pattern
	if pattern == Pattern.RECALL:
		_pull = GameConfig.SCRAPPER_RECALL_AIM - late
		return
	if pattern == Pattern.TURRET:
		_add_turret_shot(center, angle, late)
		return
	for i in _shot_count(pattern):
		var shot := ScrapShot.new()
		shot.position = center
		shot.velocity = Vector2.from_angle(angle + _shot_turn(pattern, i)) * GameConfig.SCRAPPER_SHOT_SPEED
		shot.turn = i * 1.7
		if pattern == Pattern.SPIRAL:
			shot.time = -(i / GameConfig.SCRAPPER_SPIRAL_ARMS) * GameConfig.SCRAPPER_SPIRAL_GAP
		# Unos caen antes que otros: quedan desparramados
		shot.life = GameConfig.SCRAPPER_SHOT_TIME * (0.6 + 0.4 * fposmod(angle * 3.0 + i * 0.618, 1.0))
		shot.time += late
		shot.position += shot.velocity * maxf(0.0, shot.time)
		shots.append(shot)


## Sale después de la raya que lo avisa, y solo si la torreta sigue en pie.
func _add_turret_shot(center: Vector2, angle: float, late: float) -> void:
	var shot := ScrapShot.new()
	for i in turrets.size():
		if is_instance_valid(turrets[i]) and turrets[i].alive and turrets[i].position.distance_to(center) < GameConfig.SCRAPPER_TURRET_SIZE:
			shot.turret = turrets[i]
			shot.is_fired = true
			turrets[i].lock(angle)
	if not shot.is_fired:
		if not mirrored:
			return
		shot.is_fired = true
		shot.is_loose = true
	shot.velocity = Vector2.from_angle(angle) * GameConfig.SCRAPPER_TURRET_SHOT_SPEED
	shot.position = center + Vector2.from_angle(angle) * 44.0
	shot.life = GameConfig.SCRAPPER_TURRET_RANGE / GameConfig.SCRAPPER_TURRET_SHOT_SPEED
	shot.time = late - GameConfig.SCRAPPER_TURRET_AIM
	shots.append(shot)


static func _shot_count(pattern: Pattern) -> int:
	match pattern:
		Pattern.RING:
			return GameConfig.SCRAPPER_RING_SHOTS
		Pattern.SPIRAL:
			return GameConfig.SCRAPPER_SPIRAL_ARMS * GameConfig.SCRAPPER_SPIRAL_SHOTS
	return GameConfig.SCRAPPER_FAN_SHOTS


## Cuánto se aparta de la puntería el pedazo número `index`.
static func _shot_turn(pattern: Pattern, index: int) -> float:
	match pattern:
		Pattern.RING:
			return index * TAU / GameConfig.SCRAPPER_RING_SHOTS
		Pattern.SPIRAL:
			var arms := GameConfig.SCRAPPER_SPIRAL_ARMS
			return index % arms * TAU / arms + index / arms * deg_to_rad(GameConfig.SCRAPPER_SPIRAL_TURN)
	return deg_to_rad(GameConfig.SCRAPPER_FAN_ANGLE) * (index / (GameConfig.SCRAPPER_FAN_SHOTS - 1.0) - 0.5)


## En un invitado también se frenan contra las camionetas, aunque sin lastimar: así queda clavada la misma chatarra.
func _update_shots(delta: float) -> void:
	var is_released := _pull > 0.0 and _pull <= delta
	_pull -= delta
	var targets := prey if mirrored else players
	for i in range(shots.size() - 1, -1, -1):
		var shot := shots[i]
		shot.time += delta
		if shot.time < 0.0:
			if shot.is_fired and not shot.is_loose and (not is_instance_valid(shot.turret) or not shot.turret.alive):
				shots.remove_at(i)
			continue
		if shot.landed:
			shot.rest -= delta
			if is_released:
				shot.landed = false
				shot.back = true
			elif shot.rest <= 0.0:
				shots.remove_at(i)
			continue
		if shot.back:
			shot.pace = minf(GameConfig.SCRAPPER_RECALL_SPEED, shot.pace + GameConfig.SCRAPPER_RECALL_SPEED * 2.0 * delta)
			shot.velocity = shot.position.direction_to(position) * shot.pace
			if shot.position.distance_to(position) < size * 0.55:
				shot.spent = true
		shot.position += shot.velocity * delta
		for j in targets.size():
			if targets[j].alive and not shot.spent and _touches(shot, targets[j]):
				shot.spent = true
				if mirrored:
					continue
				if shot.back:
					_graze(j, GameConfig.SCRAPPER_RECALL_DAMAGE, 0.35)
				else:
					targets[j].damage(boosted(GameConfig.SCRAPPER_SHOT_DAMAGE * _strength), NAMES[type])
		var is_done := not shot.back and (shot.time >= shot.life or not Rect2(Vector2.ZERO, Arena.size).has_point(shot.position))
		if (shot.spent or is_done) and effects != null and Enemy.view.has_point(shot.position):
			effects.scrap_hit(shot.position, shot.velocity.angle())
		if shot.spent:
			shots.remove_at(i)
		elif is_done:
			shot.landed = true
			shot.rest = GameConfig.SCRAPPER_SCRAP_TIME
			shot.position = shot.position.clamp(Vector2(20, 20), Arena.size - Vector2(20, 20))


func _touches(shot: ScrapShot, player: Player) -> bool:
	var reach := Player.REACH + SHOT_REACH
	return shot.position.distance_squared_to(player.position) < reach * reach and player.collides_with_circle(shot.position, SHOT_REACH)


func draw_ground(item: CanvasItem) -> void:
	super(item)
	if special_time >= 0.0:
		_draw_magnet(item)
	elif state == State.PULLING:
		_draw_waves(item, minf(1.0, 1.4 - _pull), 420.0, _spin)
	for shot in shots:
		if shot.landed:
			_draw_stuck(item, shot)
		elif shot.is_fired and shot.time < 0.0:
			_draw_sight(item, shot)
	item.draw_set_transform(Vector2.ZERO)
	for blast in blasts:
		_draw_sheet(item, blast)
	if alive and state == State.AIMING:
		_draw_lanes(item)


## El círculo que va a reventar, y ondas y flechas azules que van hacia él: para ese lado tira.
func _draw_magnet(item: CanvasItem) -> void:
	var radius := GameConfig.SCRAPPER_MAGNET_RADIUS
	DrawUtil.disc(item, special_center, radius, Color(MAGNET_COLOR, 0.2))
	DrawUtil.disc(item, special_center, radius * minf(1.0, special_time / special_length()), Color(MAGNET_COLOR, 0.28))
	# El borde, como la cinta que marca un peligro
	for i in 28:
		item.draw_arc(special_center, radius, i * TAU / 28.0 + special_time * 0.4, (i + 1) * TAU / 28.0 + special_time * 0.4, 4,
				Color(HAZARD, 0.9) if i % 2 == 0 else Color(0.08, 0.08, 0.08, 0.9), 8.0)
	var strength := minf(1.0, special_time / GameConfig.SCRAPPER_MAGNET_AIM)
	_draw_waves(item, strength, 560.0, special_time)
	for i in 26:
		var closing := fposmod(1.0 - special_time * 0.6 + i * 0.381, 1.0)
		var way := Vector2.from_angle(i * TAU / 26.0 + 0.1)
		_draw_chevron(item, special_center + way * (GameConfig.SCRAPPER_MAGNET_RADIUS + closing * 440.0), way.angle() + PI, 28.0,
				Color(MAGNET_COLOR.lightened(0.3), 0.8 * strength * sin(closing * PI)))
	item.draw_set_transform(Vector2.ZERO)


## Las ondas del imán, que se cierran sobre él.
func _draw_waves(item: CanvasItem, strength: float, reach: float, clock: float) -> void:
	for i in 4:
		var closing := fposmod(1.0 - clock * 0.55 + i * 0.25, 1.0)
		item.draw_arc(position, 60.0 + closing * reach, 0.0, TAU, 64, Color(SPARK_COLOR, 0.45 * maxf(0.0, strength) * (1.0 - closing)), 5.0)


## Un pedazo clavado. Con el imán prendido tiembla, brilla y muestra por dónde va a volver.
func _draw_stuck(item: CanvasItem, shot: ScrapShot) -> void:
	var place := shot.position
	if _pull > 0.0:
		var ready := clampf(1.0 - _pull / GameConfig.SCRAPPER_RECALL_AIM, 0.0, 1.0)
		_stroke(item, place, position, SHOT_REACH * 1.7, Color(MAGNET_COLOR * 1.4, 0.2 + 0.14 * ready))
		_stroke(item, place, place.lerp(position, ready), 5.0, Color(SPARK_COLOR, 0.8))
		var way := place.direction_to(position)
		_draw_chevron(item, place + way * (34.0 + 26.0 * fposmod(_spin * 1.4, 1.0)), way.angle(), 26.0, SPARK_COLOR)
		item.draw_set_transform(Vector2.ZERO)
		DrawUtil.disc(item, place, 24.0, Color(MAGNET_COLOR, 0.35 * ready + 0.15))
		place += Vector2(sin(_spin * 41.0 + shot.turn), cos(_spin * 37.0 + shot.turn)) * 3.5 * ready
	var fade := minf(1.0, shot.rest)
	DrawUtil.oval(item, Rect2(place - Vector2(19, 5), Vector2(38, 22)), Color(0, 0, 0, 0.42 * fade))
	item.draw_set_transform(place, shot.turn + shot.velocity.angle())
	DrawUtil.rect(item, Rect2(-15, -6, 30, 12), Color(0.08, 0.07, 0.07, fade))
	DrawUtil.rect(item, Rect2(-13, -4, 26, 8), Color(0.5, 0.29, 0.17, fade))
	DrawUtil.rect(item, Rect2(-13, -4, 26, 3), Color(0.78, 0.68, 0.58, fade))
	DrawUtil.rect(item, Rect2(5, -4, 7, 15), Color(0.4, 0.41, 0.43, fade))


## La mira de una torreta: una raya finita que se prende del todo justo antes de que tire.
func _draw_sight(item: CanvasItem, shot: ScrapShot) -> void:
	var ready := clampf(1.0 + shot.time / GameConfig.SCRAPPER_TURRET_AIM, 0.0, 1.0)
	item.draw_set_transform(shot.position, shot.velocity.angle())
	var reach := GameConfig.SCRAPPER_TURRET_RANGE
	DrawUtil.rect(item, Rect2(0, -SHOT_REACH * 0.8, reach, SHOT_REACH * 1.6), Color(MAGNET_COLOR, 0.13 + 0.1 * ready))
	DrawUtil.rect(item, Rect2(0, -2, reach * minf(1.0, ready * 2.0), 4), Color(SPARK_COLOR, 0.5 + 0.5 * ready))
	for i in 5:
		DrawUtil.rect(item, Rect2(fposmod(ready * 420.0 + i * reach / 5.0, reach), -4, 34, 8), Color(1, 1, 1, 0.35 + 0.4 * ready))


## Un cuadrado de cinta amarilla y negra: ahí cae algo pesado.
func _draw_blast(item: CanvasItem, blast: Blast, progress: float) -> void:
	var half := blast.radius * 0.82
	DrawUtil.disc(item, blast.position, blast.radius, Color(MAGNET_COLOR, 0.16))
	DrawUtil.disc(item, blast.position, blast.radius * progress, Color(MAGNET_COLOR, 0.24))
	for side in 4:
		item.draw_set_transform(blast.position, side * PI / 2.0 + PI / 4.0 * (1.0 - progress))
		for i in 6:
			DrawUtil.rect(item, Rect2(-half + i * half / 3.0, -half - 4.0, half / 3.0, 8), HAZARD if i % 2 == 0 else Color(0.08, 0.08, 0.08))
	item.draw_set_transform(Vector2.ZERO)


## Una chapa que cae girando, cada vez más cerca del piso. Los pedazos de una torreta salen de él.
static func _draw_sheet(item: CanvasItem, blast: Blast) -> void:
	var left := blast.fuse / blast.total
	var place := blast.position - Vector2(0, left * DROP_HEIGHT)
	if blast.kind == Blast.Kind.TURRET:
		place = blast.position.lerp(blast.from, left) - Vector2(0, sin(left * PI) * 170.0)
	item.draw_set_transform(place, blast.fuse * 7.0 + blast.position.x)
	DrawUtil.rect(item, Rect2(-30, -21, 60, 42), Color.from_rgba8(22, 20, 20))
	DrawUtil.rect(item, Rect2(-27, -18, 54, 36), Color.from_rgba8(150, 82, 42))
	DrawUtil.rect(item, Rect2(-27, -18, 54, 9), Color.from_rgba8(214, 176, 132))
	DrawUtil.rect(item, Rect2(-12, 2, 30, 10), Color.from_rgba8(120, 124, 128))
	if blast.kind == Blast.Kind.TURRET:
		DrawUtil.rect(item, Rect2(-8, -36, 16, 72), Color.from_rgba8(22, 20, 20))
		DrawUtil.rect(item, Rect2(-5, -33, 10, 66), Color.from_rgba8(140, 146, 152))
	item.draw_set_transform(Vector2.ZERO)


## Por dónde va a salir cada pedazo.
func _draw_lanes(item: CanvasItem) -> void:
	var progress := clampf(1.0 - _state_timer / GameConfig.SCRAPPER_AIM_TIME, 0.0, 1.0)
	for i in _shot_count(_pattern):
		# En la espiral los que salen después se ven más tenues: marcan para dónde gira
		var fade := 1.0
		if _pattern == Pattern.SPIRAL:
			fade = 1.0 - i / GameConfig.SCRAPPER_SPIRAL_ARMS * 0.22
			if fade <= 0.0:
				break
		item.draw_set_transform(position, _aim + _shot_turn(_pattern, i))
		DrawUtil.rect(item, Rect2(size * 0.5, -SHOT_REACH * 0.5, 260.0, SHOT_REACH), Color(MAGNET_COLOR, 0.22 * fade))
		DrawUtil.rect(item, Rect2(size * 0.5, -SHOT_REACH * 0.5, 260.0 * progress, SHOT_REACH), Color(MAGNET_COLOR.lightened(0.3), 0.4 * fade))
	item.draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	_draw_aura()
	_transform_body()
	_draw_figure(_body_color())
	draw_set_transform(Vector2.ZERO)
	if unleashed or state == State.PULLING:
		_draw_stuck_scrap()
	var top := maxf(_head() - 14.0, 18.0 - position.y)
	_draw_guard()
	_draw_boss_bar(top, top - 5.0, Color.from_rgba8(200, 110, 30), "★ %s ★" % title(), Color.from_rgba8(240, 170, 80))
	for i in _plates:
		draw_set_transform(Vector2.from_angle(_spin + i * TAU / PLATES) * Vector2(size * 0.95, size * 0.8), _spin + i * TAU / PLATES)
		_draw_plate()
	draw_set_transform(Vector2.ZERO)


## La chatarra vuela por encima de todos: es lo que hay que ver para esquivar. La que vuelve arrastra una estela.
func _draw_air(item: CanvasItem) -> void:
	for shot in shots:
		if shot.time < 0.0 or shot.landed:
			continue
		var place := shot.position - position
		if shot.back:
			for i in 3:
				_stroke(item, place - shot.velocity * 0.05 * i, place - shot.velocity * 0.05 * (i + 1), 15.0 - i * 4.0, Color(SPARK_COLOR, 0.5 - i * 0.14))
		item.draw_set_transform(place, shot.turn + shot.time * 11.0)
		_draw_scrap(item)
	item.draw_set_transform(Vector2.ZERO)


## Transformado, la chatarra suelta le da vueltas pegada al imán, con chispas entre pedazo y pedazo.
func _draw_stuck_scrap() -> void:
	for i in 7:
		var turn := _spin * 1.5 + i * TAU / 7.0
		var place := Vector2.from_angle(turn) * Vector2(size * 0.95, size * 0.72) * _growth
		var next := Vector2.from_angle(turn + TAU / 7.0) * Vector2(size * 0.95, size * 0.72) * _growth
		if (i + int(_aura_time * 9.0)) % 3 == 0:
			var middle := (place + next) / 2.0 + Vector2(sin(_aura_time * 60.0 + i), cos(_aura_time * 47.0 + i)) * 12.0
			draw_line(place, middle, Color(MAGNET_COLOR.lightened(0.5), 0.9), 2.5)
			draw_line(middle, next, Color(MAGNET_COLOR.lightened(0.5), 0.9), 2.5)
		draw_set_transform(place, turn * 2.0 + i)
		DrawUtil.rect(self, Rect2(-11, -7, 22, 14), Color.from_rgba8(22, 20, 22))
		DrawUtil.rect(self, Rect2(-9, -5, 18, 10), Color.from_rgba8(118, 130, 148) if i % 2 == 0 else Color.from_rgba8(158, 88, 46))
	draw_set_transform(Vector2.ZERO)


## Un pedazo de chapa doblada, con el canto claro y un resplandor de imán para que se vea en el asfalto.
static func _draw_scrap(item: CanvasItem) -> void:
	DrawUtil.disc(item, Vector2.ZERO, 24.0, Color(MAGNET_COLOR, 0.42))
	DrawUtil.rect(item, Rect2(-18, -7, 36, 13), Color.from_rgba8(30, 20, 16))
	DrawUtil.rect(item, Rect2(6, -7, 12, 24), Color.from_rgba8(30, 20, 16))
	DrawUtil.rect(item, Rect2(-16, -5, 32, 9), Color.from_rgba8(150, 72, 34))
	DrawUtil.rect(item, Rect2(8, -5, 8, 20), Color.from_rgba8(108, 104, 100))
	DrawUtil.rect(item, Rect2(-16, -5, 32, 3), Color.from_rgba8(232, 205, 170))
	DrawUtil.disc(item, Vector2(-10, 0.5), 3.0, Color.from_rgba8(36, 26, 20))


## Una de las chapas que lo cubren: grande, gris y con remaches.
func _draw_plate() -> void:
	DrawUtil.rect(self, Rect2(-8, -23, 16, 46), Color.from_rgba8(24, 20, 18))
	DrawUtil.rect(self, Rect2(-6, -21, 12, 42), Color.from_rgba8(128, 128, 122))
	DrawUtil.rect(self, Rect2(2, -21, 4, 42), Color.from_rgba8(205, 205, 192))
	DrawUtil.rect(self, Rect2(-6, 6, 12, 9), Color.from_rgba8(150, 78, 38))
	DrawUtil.disc(self, Vector2(-1, -15), 2.5, Color.from_rgba8(40, 36, 32))
	DrawUtil.disc(self, Vector2(-1, 17), 2.5, Color.from_rgba8(40, 36, 32))
