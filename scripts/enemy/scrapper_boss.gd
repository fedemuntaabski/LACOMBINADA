class_name ScrapperBoss
extends Boss
## El Chatarrero: tira abanicos de chatarra hacia la camioneta y, cada tanto, una ronda para todos lados.
## Mientras conserva las chapas aguanta más; furioso las pierde y tira el doble.
## Transformado, es un imán: arrastra a las camionetas mientras les caen chapas, y al final revienta.
## La segunda vez también tira en espiral; desde la tercera, malherido, se cubre con chapas que giran y hay que romper.

## Tiró una tanda desde ahí: la misma cuenta la repite cada invitado.
signal volley_thrown(center: Vector2, angle: float, pattern: Pattern)

enum State { WALKING, AIMING, TIRED }
## Cómo sale una tanda.
enum Pattern { FAN, RING, SPIRAL }

class ScrapShot:
	var position: Vector2
	var velocity: Vector2
	var turn: float
	## Segundos desde que salió; negativo si todavía no salió.
	var time := 0.0
	var spent := false

## Cuánto falta para tocar la camioneta, además de su propio tamaño.
const SHOT_REACH := 13.0
## Entre las dos tandas que tira furioso.
const SECOND_VOLLEY := 0.45
## Chapas que giran a su alrededor cuando se cubre: se van cayendo a medida que se rompen.
const PLATES := 6
const MAGNET_COLOR := Color(0.4, 0.72, 1.0)
## Desde qué altura cae una chapa.
const DROP_HEIGHT := 420.0

var state := State.WALKING
var shots: Array[ScrapShot] = []

var _state_timer := 0.0
var _throw_cooldown := 1.5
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


func step(delta: float, player_position: Vector2) -> void:
	_update_shots(delta)
	if not alive:
		return
	_cool_down(delta)
	_throw_cooldown -= delta
	_state_timer -= delta
	_spin += delta * 1.8
	if is_busy():
		queue_redraw()
		return
	match state:
		State.WALKING:
			if _is_special_due():
				_start_special(position, 0.0)
				return
			position += position.direction_to(player_position) * speed * delta
			_animate_walk(player_position - position, speed * delta)
			if _throw_cooldown <= 0.0 and position.distance_to(player_position) < GameConfig.SCRAPPER_THROW_RANGE:
				_throws += 1
				_pattern = _next_pattern()
				_volleys_left = 2 if enraged and _pattern != Pattern.SPIRAL else 1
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


## Hasta dónde llega el estallido, contando lo que arrastra mientras tanto.
func threatens(point: Vector2, ahead := 0.0, margin := 0.0) -> bool:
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
	packet.add_ratio(maxf(0.0, _state_timer) / 2.0)
	packet.add_angle(_aim)


func read_state(packet: Packet) -> void:
	super(packet)
	var header := packet.read_byte()
	var plates := mini(packet.read_byte(), PLATES)
	state = mini(header & 7, State.TIRED) as State
	_pattern = mini(header >> 3, Pattern.SPIRAL) as Pattern
	_state_timer = packet.read_ratio() * 2.0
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
	add_volley(position, _aim, _pattern)
	volley_thrown.emit(position, _aim, _pattern)
	_volleys_left -= 1
	if _volleys_left > 0:
		# La segunda ronda pasa por los huecos de la primera; el segundo abanico corrige la puntería
		_aim = _aim + PI / GameConfig.SCRAPPER_RING_SHOTS if _pattern == Pattern.RING else position.angle_to_point(player_position)
		_enter(State.AIMING, SECOND_VOLLEY)
		return
	_throw_cooldown = _pause(GameConfig.SCRAPPER_THROW_COOLDOWN)
	# Se queda plantado mientras sale la espiral
	var busy := GameConfig.SCRAPPER_SPIRAL_SHOTS * GameConfig.SCRAPPER_SPIRAL_GAP if _pattern == Pattern.SPIRAL else 0.0
	_enter(State.TIRED, GameConfig.SCRAPPER_TIRED_TIME + busy)


func add_volley(center: Vector2, angle: float, pattern: Pattern) -> void:
	for i in _shot_count(pattern):
		var shot := ScrapShot.new()
		shot.position = center
		shot.velocity = Vector2.from_angle(angle + _shot_turn(pattern, i)) * GameConfig.SCRAPPER_SHOT_SPEED
		shot.turn = i * 1.7
		if pattern == Pattern.SPIRAL:
			shot.time = -(i / GameConfig.SCRAPPER_SPIRAL_ARMS) * GameConfig.SCRAPPER_SPIRAL_GAP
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


func _update_shots(delta: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var shot := shots[i]
		shot.time += delta
		if shot.time < 0.0:
			continue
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
	super(item)
	if special_time >= 0.0:
		_draw_magnet(item)
	for blast in blasts:
		if blast.kind == Blast.Kind.SHEET:
			_draw_sheet(item, blast)
	if alive and state == State.AIMING:
		_draw_lanes(item)


## El círculo que va a reventar, y ondas y flechas azules que van hacia él: para ese lado tira.
func _draw_magnet(item: CanvasItem) -> void:
	_draw_warning(item, special_center, GameConfig.SCRAPPER_MAGNET_RADIUS, special_time / special_length())
	item.draw_arc(special_center, GameConfig.SCRAPPER_MAGNET_RADIUS, 0.0, TAU, 56, Color(WARNING, 0.7), 4.0)
	var strength := minf(1.0, special_time / GameConfig.SCRAPPER_MAGNET_AIM)
	for i in 4:
		var closing := fposmod(1.0 - special_time * 0.55 + i * 0.25, 1.0)
		item.draw_arc(special_center, 60.0 + closing * 560.0, 0.0, TAU, 64, Color(MAGNET_COLOR, 0.5 * strength * (1.0 - closing)), 5.0)
	for i in 26:
		var closing := fposmod(1.0 - special_time * 0.6 + i * 0.381, 1.0)
		var way := Vector2.from_angle(i * TAU / 26.0 + 0.1)
		_draw_chevron(item, special_center + way * (GameConfig.SCRAPPER_MAGNET_RADIUS + closing * 440.0), way.angle() + PI, 28.0,
				Color(MAGNET_COLOR.lightened(0.3), 0.8 * strength * sin(closing * PI)))
	item.draw_set_transform(Vector2.ZERO)


## Una chapa que cae girando, cada vez más cerca del piso.
static func _draw_sheet(item: CanvasItem, blast: Blast) -> void:
	var height := blast.fuse / blast.total * DROP_HEIGHT
	item.draw_set_transform(blast.position - Vector2(0, height), blast.fuse * 7.0 + blast.position.x)
	DrawUtil.rect(item, Rect2(-30, -21, 60, 42), Color.from_rgba8(22, 20, 20))
	DrawUtil.rect(item, Rect2(-27, -18, 54, 36), Color.from_rgba8(150, 82, 42))
	DrawUtil.rect(item, Rect2(-27, -18, 54, 9), Color.from_rgba8(214, 176, 132))
	DrawUtil.rect(item, Rect2(-12, 2, 30, 10), Color.from_rgba8(120, 124, 128))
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
		DrawUtil.rect(item, Rect2(size * 0.5, -SHOT_REACH * 0.5, 260.0, SHOT_REACH), Color(WARNING, 0.16 * fade))
		DrawUtil.rect(item, Rect2(size * 0.5, -SHOT_REACH * 0.5, 260.0 * progress, SHOT_REACH), Color(WARNING, 0.24 * fade))
	item.draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	_draw_aura()
	_transform_body()
	_draw_figure(_body_color())
	draw_set_transform(Vector2.ZERO)
	if unleashed:
		_draw_stuck_scrap()
	var top := maxf(_head() - 14.0, 18.0 - position.y)
	_draw_guard()
	_draw_boss_bar(top, top - 5.0, Color.from_rgba8(200, 110, 30), "★ %s ★" % title(), Color.from_rgba8(240, 170, 80))
	for i in _plates:
		draw_set_transform(Vector2.from_angle(_spin + i * TAU / PLATES) * Vector2(size * 0.95, size * 0.8), _spin + i * TAU / PLATES)
		_draw_plate()
	# Vuelan por encima de los zombis: son lo que hay que ver para esquivar
	for shot in shots:
		if shot.time < 0.0:
			continue
		draw_set_transform(shot.position - position, shot.turn + shot.time * 11.0)
		_draw_scrap()
	draw_set_transform(Vector2.ZERO)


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


## Un pedazo de chapa doblada, con el canto claro y un resplandor rojo para que se vea en el asfalto.
func _draw_scrap() -> void:
	DrawUtil.disc(self, Vector2.ZERO, 22.0, Color(1.0, 0.2, 0.08, 0.3))
	DrawUtil.rect(self, Rect2(-18, -7, 36, 13), Color.from_rgba8(30, 20, 16))
	DrawUtil.rect(self, Rect2(6, -7, 12, 24), Color.from_rgba8(30, 20, 16))
	DrawUtil.rect(self, Rect2(-16, -5, 32, 9), Color.from_rgba8(150, 72, 34))
	DrawUtil.rect(self, Rect2(8, -5, 8, 20), Color.from_rgba8(108, 104, 100))
	DrawUtil.rect(self, Rect2(-16, -5, 32, 3), Color.from_rgba8(232, 205, 170))
	DrawUtil.disc(self, Vector2(-10, 0.5), 3.0, Color.from_rgba8(36, 26, 20))


## Una de las chapas que lo cubren: grande, gris y con remaches.
func _draw_plate() -> void:
	DrawUtil.rect(self, Rect2(-8, -23, 16, 46), Color.from_rgba8(24, 20, 18))
	DrawUtil.rect(self, Rect2(-6, -21, 12, 42), Color.from_rgba8(128, 128, 122))
	DrawUtil.rect(self, Rect2(2, -21, 4, 42), Color.from_rgba8(205, 205, 192))
	DrawUtil.rect(self, Rect2(-6, 6, 12, 9), Color.from_rgba8(150, 78, 38))
	DrawUtil.disc(self, Vector2(-1, -15), 2.5, Color.from_rgba8(40, 36, 32))
	DrawUtil.disc(self, Vector2(-1, 17), 2.5, Color.from_rgba8(40, 36, 32))
