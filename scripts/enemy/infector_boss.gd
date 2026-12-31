class_name InfectorBoss
extends Boss
## El Infectador: contagio. Le pega un parásito a una camioneta, y el que se le acerca se lo contagia: hay que separarse. Cuando
## madura se despega, y a la vista de todos revienta con lo que tenga cerca, zombis incluidos: conviene dejarlo en la horda.
## También pone capullos que hay que romper antes de que nazcan. Lo de siempre: su nube, bombas que dejan pozas y el estallido final.
## Transformado, se planta y hace girar chorros de ácido con huecos para pasar.
## La segunda vez también rodea con un cerco de bombas, y si son varios empieza con dos contagiados.

## Tiró una bomba que va a caer ahí.
signal bomb_thrown(center: Vector2)

class ToxicPool:
	var position: Vector2
	## Cuánto le falta a la bomba para caer.
	var fuse := GameConfig.INFECTOR_BOMB_FUSE
	var duration := GameConfig.INFECTOR_TOXIC_POOL_DURATION
	var damage_timer := 0.0

const DEATH_TIME := 1.0
const FUME_TIME := 0.09
const GAS_COLOR := Color(0.5, 0.85, 0.25)
const SWOLLEN := Color(1.08, 1.25, 0.85)
## Separación entre las bombas que tira juntas.
const BOMB_SPREAD := 125.0
const POOL_RADIUS := GameConfig.INFECTOR_CHEMICAL_BOMB_RADIUS
## Lo que tarda el parásito en llegar hasta la camioneta, y lo más que puede durar: así viaja su reloj en un byte.
const FEVER_FLIGHT := 0.6
const MAX_FEVER := 8.0
const ACID := Color(0.55, 1.0, 0.12)
## Pasado de brillo, para que se note también de noche y al atardecer.
const LIVE_ACID := Color(0.4, 1.7, 0.15)
const RIPE := Color(1.1, 2.0, 0.35)
const FLESH := Color(0.16, 0.28, 0.05)

var pools: Array[ToxicPool] = []

var _cloud_timer := 0.0
var _bomb_cooldown := 2.0
var _contagion_cooldown := 2.5
var _cocoon_cooldown := 6.0
## Quiénes llevan el parásito: un bit por cada lugar de `prey`. Y cuánto falta para que madure.
var _carriers := 0
var _fever := 0.0
var _infections := 0
## Se hincha al largar algo.
var _heave := 0.0
## Tandas de bombas que tiró.
var _throws := 0
var _fume_timer := 0.0
var _time := 0.0
var _dying := false
var _death_timer := DEATH_TIME


func _init(corner: Vector2, scales := Vector3.ONE) -> void:
	type = Type.BOSS_INFECTOR
	is_boss = true
	blood = Color(0.25, 0.5, 0.1)
	max_health = GameConfig.INFECTOR_BOSS_HEALTH
	speed = GameConfig.INFECTOR_BOSS_SPEED
	size = GameConfig.INFECTOR_BOSS_SIZE
	damage = GameConfig.INFECTOR_BOSS_CONTACT_DAMAGE
	xp = GameConfig.XP_INFECTOR_BOSS
	xp_rarity = XPOrb.Rarity.UNIQUE
	figure = Figure.infector
	marks_ground = true
	_last_skin = Color(0.85, 1.38, 0.55)
	_aura = Color(0.45, 1.0, 0.12)
	_strength = scales.z
	_spawn(corner, scales)
	_open_air()


func step(delta: float, player_position: Vector2) -> void:
	_update_pools(delta)
	_cool_down(delta)
	_bomb_cooldown -= delta
	_contagion_cooldown -= delta
	_cocoon_cooldown -= delta
	_time += delta
	_heave -= delta
	_step_fever(delta)
	var distance := position.distance_to(player_position)
	_update_cloud(delta)
	if _dying:
		_death_timer -= delta
		if _death_timer <= 0.0:
			if effects != null:
				effects.toxic_explosion(position, GameConfig.INFECTOR_DEATH_EXPLOSION_RADIUS)
			_strike(GameConfig.INFECTOR_DEATH_EXPLOSION_DAMAGE, position, GameConfig.INFECTOR_DEATH_EXPLOSION_RADIUS)
	elif not is_busy():
		if _is_special_due():
			_start_special(position, position.angle_to_point(player_position) + PI / GameConfig.INFECTOR_ARMS)
		# De a una cosa por vez: lo que larga después espera un momento
		elif _contagion_cooldown <= 0.0 and _carriers == 0 and _count_prey() > 0 and distance < GameConfig.INFECTOR_CONTAGION_RANGE:
			_infect()
		elif _cocoon_cooldown <= 0.0:
			_lay_cocoons()
		elif _bomb_cooldown <= 0.0 and distance < GameConfig.INFECTOR_BOMB_RANGE:
			_throw_bombs(_bomb_target(player_position))
		position += position.direction_to(player_position) * speed * delta
		_animate_walk(player_position - position, speed * delta)
	_clamp_to_world()
	queue_redraw()


func can_be_removed() -> bool:
	return _dying and _death_timer <= 0.0


func _die() -> void:
	super()
	_carriers = 0
	if not _dying:
		_dying = true


func _update_cloud(delta: float) -> void:
	_fume_timer += delta
	if _fume_timer >= FUME_TIME:
		_fume_timer = 0.0
		if effects != null:
			effects.fumes(position, GameConfig.INFECTOR_TOXIC_CLOUD_RADIUS)
	_cloud_timer -= delta
	if _cloud_timer <= 0.0:
		_cloud_timer = GameConfig.INFECTOR_TOXIC_TICK_RATE
		_strike(GameConfig.INFECTOR_TOXIC_CLOUD_DAMAGE, position, GameConfig.INFECTOR_TOXIC_CLOUD_RADIUS)


## Una tanda para cada uno, por turno.
func _bomb_target(player_position: Vector2) -> Vector2:
	var target := _prey_for(_throws)
	return target.position if target != null and target.position.distance_to(position) < GameConfig.INFECTOR_BOMB_RANGE else player_position


## Le tira el parásito a una camioneta, cada vez a otra. Al volver, si son varias, a dos.
func _infect() -> void:
	_contagion_cooldown = _pause(GameConfig.INFECTOR_CONTAGION_COOLDOWN)
	_bomb_cooldown = maxf(_bomb_cooldown, 1.0)
	_fever = FEVER_FLIGHT + GameConfig.INFECTOR_FEVER_TIME
	_heave = 0.45
	for i in 2 if rank > 0 and _count_prey() > 2 else 1:
		_carriers |= 1 << prey.find(_prey_for(_infections))
		_infections += 1


func is_carrier(index: int) -> bool:
	return _carriers & 1 << index != 0


## Mientras madura salta a las que se acerquen. Al final se despega y queda en el piso, contando.
func _step_fever(delta: float) -> void:
	if _carriers == 0:
		return
	_fever -= delta
	if mirrored:
		return
	if _fever < GameConfig.INFECTOR_FEVER_TIME - 0.5:
		for i in prey.size():
			if not is_carrier(i) or not prey[i].alive:
				continue
			for j in prey.size():
				if not is_carrier(j) and prey[j].alive and prey[j].position.distance_to(prey[i].position) < GameConfig.INFECTOR_CONTAGION_REACH:
					_carriers |= 1 << j
					_show_infection(j)
	if _fever > 0.0:
		return
	for i in prey.size():
		if is_carrier(i) and prey[i].alive:
			set_blast(Blast.Kind.SPORE, prey[i].position, GameConfig.INFECTOR_SPORE_FUSE)
	_carriers = 0


func _show_infection(index: int) -> void:
	if effects != null and index < prey.size():
		effects.infect(prey[index].position)


## Uno para cada lado, para que haya que repartirse.
func _lay_cocoons() -> void:
	_cocoon_cooldown = _pause(GameConfig.INFECTOR_COCOON_COOLDOWN)
	_bomb_cooldown = maxf(_bomb_cooldown, 1.0)
	var count := mini(GameConfig.INFECTOR_COCOONS + maxi(0, _count_prey() - 1) + int(enraged), 5)
	var start := randf() * TAU
	for i in count:
		var place := position + Vector2.from_angle(start + i * TAU / count) * GameConfig.INFECTOR_COCOON_SPREAD
		set_blast(Blast.Kind.COCOON, Player.clamped_to_world(place), GameConfig.INFECTOR_COCOON_FUSE)


func add_blast(kind: Blast.Kind, center: Vector2, fuse: float) -> void:
	super(kind, center, fuse)
	if kind == Blast.Kind.COCOON:
		_heave = 0.45


func _burst(blast: Blast) -> void:
	super(blast)
	if blast.kind == Blast.Kind.SPORE:
		_crush(blast.position, blast.radius)
		# Donde reventó queda el charco
		add_bomb(blast.position)
		pools[-1].fuse = 0.0
	elif not mirrored and alive:
		built.emit(Type.COCOON, blast.position, max_health * GameConfig.INFECTOR_COCOON_HEALTH)


func _show_burst(blast: Blast) -> void:
	if blast.kind == Blast.Kind.SPORE:
		effects.spore_burst(blast.position, blast.radius)
	else:
		effects.toxic_splash(blast.position, blast.radius)


func write_state(packet: Packet) -> void:
	super(packet)
	packet.add_byte(_carriers)
	packet.add_ratio(maxf(0.0, _fever) / MAX_FEVER)


func read_state(packet: Packet) -> void:
	super(packet)
	var carriers := packet.read_byte()
	var fever := packet.read_ratio() * MAX_FEVER
	if packet.broken:
		return
	if carriers != 0 and _carriers == 0:
		_heave = 0.45
	elif carriers & ~_carriers:
		for i in prey.size():
			if carriers & ~_carriers & 1 << i:
				_show_infection(i)
	_carriers = carriers
	_fever = fever


func _throw_bombs(target: Vector2) -> void:
	_throws += 1
	_bomb_cooldown = _pause(GameConfig.INFECTOR_BOMB_COOLDOWN)
	if rank > 0 and _throws % GameConfig.INFECTOR_RING_EVERY == 0:
		_throw_ring(target)
		return
	var count := GameConfig.INFECTOR_FURY_BOMBS if enraged else 1
	var side := position.direction_to(target).orthogonal() * BOMB_SPREAD
	for i in count:
		var center := target + side * (i - (count - 1) / 2.0)
		add_bomb(center)
		bomb_thrown.emit(center)


## Rodea la camioneta de pozas, con un solo hueco para salir.
func _throw_ring(target: Vector2) -> void:
	var start := randf() * TAU
	for i in range(1, GameConfig.INFECTOR_RING_PLACES):
		var center := target + Vector2.from_angle(start + i * TAU / GameConfig.INFECTOR_RING_PLACES) * GameConfig.INFECTOR_RING_RADIUS
		add_bomb(center)
		bomb_thrown.emit(center)


func special_length() -> float:
	return GameConfig.INFECTOR_ARMS_AIM + GameConfig.INFECTOR_ARMS_TIME


## Si en ese lugar del chorro falta la gota: cada uno tiene el hueco más afuera que el anterior.
static func is_gap(arm: int, drop: int) -> bool:
	return drop / 2 == arm + 1


## Dónde está una gota en el segundo `time` del ataque. Las de afuera vienen atrasadas: el chorro se dobla.
func drop_place(arm: int, drop: int, time: float) -> Vector2:
	var turned := deg_to_rad(GameConfig.INFECTOR_ARMS_TURN) * maxf(0.0, time - GameConfig.INFECTOR_ARMS_AIM)
	return special_center + Vector2.from_angle(special_angle + arm * TAU / GameConfig.INFECTOR_ARMS + turned - drop * 0.11) \
			* (GameConfig.INFECTOR_TOXIC_CLOUD_RADIUS + drop * GameConfig.INFECTOR_ARMS_GAP)


func _step_special(_delta: float) -> void:
	position = special_center
	if special_time < GameConfig.INFECTOR_ARMS_AIM:
		return
	for i in players.size():
		if players[i].alive and _is_on_arms(players[i].position):
			_graze(i, GameConfig.INFECTOR_ARMS_DAMAGE, GameConfig.INFECTOR_ARMS_WAIT)


func threatens(point: Vector2, ahead := 0.0, margin := 0.0) -> bool:
	return _is_on_arms(point, ahead, margin)


func _is_on_arms(point: Vector2, ahead := 0.0, margin := 0.0) -> bool:
	if special_time < 0.0:
		return false
	for arm in GameConfig.INFECTOR_ARMS:
		for drop in GameConfig.INFECTOR_ARMS_DROPS:
			if not is_gap(arm, drop) and point.distance_to(drop_place(arm, drop, special_time + ahead)) < GameConfig.INFECTOR_ARMS_RADIUS + 8.0 + margin:
				return true
	return false


func add_bomb(center: Vector2) -> void:
	var pool := ToxicPool.new()
	pool.position = center
	pools.append(pool)


## Se está muriendo en la computadora del anfitrión.
func mirror_death() -> void:
	alive = false
	special_time = -1.0
	_carriers = 0
	_dying = true


func follow(delta: float, target: Vector2, blend: float) -> void:
	super(delta, target, blend)
	_time += delta
	_heave -= delta
	_step_fever(delta)
	_update_pools(delta)
	_update_cloud(delta)
	if _dying:
		_death_timer -= delta
	queue_redraw()


func _update_pools(delta: float) -> void:
	for pool in pools:
		if pool.fuse > 0.0:
			pool.fuse -= delta
			if pool.fuse <= 0.0 and effects != null:
				effects.toxic_splash(pool.position, POOL_RADIUS)
			continue
		pool.duration -= delta
		pool.damage_timer -= delta
		if pool.duration > 0.0 and pool.damage_timer <= 0.0 and _strike(GameConfig.INFECTOR_TOXIC_POOL_DAMAGE, pool.position, POOL_RADIUS):
			pool.damage_timer = GameConfig.INFECTOR_TOXIC_TICK_RATE
	for i in range(pools.size() - 1, -1, -1):
		if pools[i].duration <= 0.0:
			pools.remove_at(i)


func draw_ground(item: CanvasItem) -> void:
	super(item)
	if special_time >= 0.0:
		_draw_arms(item)
	_draw_carriers(item)
	for pool in pools:
		if pool.fuse > 0.0:
			var progress := 1.0 - pool.fuse / GameConfig.INFECTOR_BOMB_FUSE
			_draw_acid_mark(item, pool.position, POOL_RADIUS, progress)
			var bomb := position.lerp(pool.position, progress) - Vector2(0, sin(progress * PI) * 90.0)
			DrawUtil.disc(item, bomb, 11.0, Color(0.16, 0.28, 0.05))
			DrawUtil.disc(item, bomb - Vector2(2, 3), 6.0, Color(0.6, 0.9, 0.3))
			continue
		var age := GameConfig.INFECTOR_TOXIC_POOL_DURATION - pool.duration
		DrawUtil.puddle(item, pool.position, POOL_RADIUS, age, minf(1.0, pool.duration / 2.0))
	if _dying:
		_draw_acid_mark(item, position, GameConfig.INFECTOR_DEATH_EXPLOSION_RADIUS, 1.0 - _death_timer / DEATH_TIME)
	# Dos nubes encimadas que giran al revés
	var side := GameConfig.INFECTOR_TOXIC_CLOUD_RADIUS * 2.0
	var area := Rect2(-side / 2.0, -side / 2.0, side, side)
	item.draw_set_transform(position, _time * 0.5)
	DrawUtil.sprite(item, Atlas.GAS, area, Color(GAS_COLOR, 0.42))
	item.draw_set_transform(position, -_time * 0.35)
	DrawUtil.sprite(item, Atlas.GAS, area, Color(GAS_COLOR, 0.34))
	item.draw_set_transform(Vector2.ZERO)


## Donde va a caer algo suyo: una mancha verde que crece, con burbujas en el borde.
func _draw_acid_mark(item: CanvasItem, center: Vector2, radius: float, progress: float) -> void:
	progress = clampf(progress, 0.0, 1.0)
	DrawUtil.disc(item, center, radius, Color(LIVE_ACID, 0.18))
	DrawUtil.disc(item, center, radius * progress, Color(LIVE_ACID, 0.22))
	for i in 10:
		var way := Vector2.from_angle(i * TAU / 10.0 + _time * 0.7)
		DrawUtil.disc(item, center + way * radius * 0.96, 4.0 + 3.0 * sin(_time * 7.0 + i * 1.9), Color(LIVE_ACID, 0.8))


func _draw_blast(item: CanvasItem, blast: Blast, progress: float) -> void:
	_draw_acid_mark(item, blast.position, blast.radius, progress)
	if blast.kind == Blast.Kind.SPORE:
		item.draw_arc(blast.position, blast.radius, 0.0, TAU, 48, RIPE, 5.0)
		_draw_spore(item, blast.position, 1.0 + progress * 0.9, blast.fuse)
		return
	# El capullo en el aire, todavía cerrado
	var egg := blast.from.lerp(blast.position, progress) - Vector2(0, sin(progress * PI) * 130.0)
	DrawUtil.oval(item, Rect2(egg - Vector2(15, 20), Vector2(30, 40)), FLESH)
	DrawUtil.oval(item, Rect2(egg - Vector2(11, 16), Vector2(22, 30)), Color(ACID, 0.8))


## Alrededor de cada contagiada, hasta dónde se contagia. Late más rápido a medida que madura.
func _draw_carriers(item: CanvasItem) -> void:
	if _carriers == 0:
		return
	var ripe := clampf(1.0 - _fever / GameConfig.INFECTOR_FEVER_TIME, 0.0, 1.0)
	for i in prey.size():
		if not is_carrier(i) or not prey[i].alive or _fever > GameConfig.INFECTOR_FEVER_TIME:
			continue
		var center := prey[i].position
		var beat := fposmod(_time * (1.0 + 2.0 * ripe), 1.0)
		DrawUtil.disc(item, center, GameConfig.INFECTOR_CONTAGION_REACH, Color(LIVE_ACID, 0.14 + 0.1 * ripe))
		item.draw_arc(center, GameConfig.INFECTOR_CONTAGION_REACH * beat, 0.0, TAU, 44, Color(LIVE_ACID, 0.75 * (1.0 - beat)), 6.0)
		# El borde se va cerrando como un reloj: cuando se completa, se despega
		for j in 18:
			var turn := j * TAU / 18.0 - PI / 2.0
			var is_due := j < ripe * 18.0
			var place := center + Vector2.from_angle(turn) * GameConfig.INFECTOR_CONTAGION_REACH
			DrawUtil.disc(item, place, 9.0 if is_due else 6.0, RIPE if is_due else Color(LIVE_ACID, 0.85))


## Primero el lugar de cada gota y para dónde van a girar; después, el ácido.
func _draw_arms(item: CanvasItem) -> void:
	var run := special_time - GameConfig.INFECTOR_ARMS_AIM
	for arm in GameConfig.INFECTOR_ARMS:
		for drop in GameConfig.INFECTOR_ARMS_DROPS:
			if is_gap(arm, drop):
				continue
			var place := drop_place(arm, drop, special_time)
			if run < 0.0:
				_draw_acid_mark(item, place, GameConfig.INFECTOR_ARMS_RADIUS, 1.0 + run / GameConfig.INFECTOR_ARMS_AIM)
				if drop == 0 or is_gap(arm, drop - 1):
					continue
				var way := (place - special_center).orthogonal().normalized()
				if way.dot(drop_place(arm, drop, GameConfig.INFECTOR_ARMS_AIM + 0.1) - place) < 0.0:
					way = -way
				_draw_chevron(item, place + way * (GameConfig.INFECTOR_ARMS_RADIUS + 10.0 + fposmod(special_time * 40.0, 16.0)), way.angle(), 21.0, Color(0.85, 1.0, 0.4, 0.8))
				item.draw_set_transform(Vector2.ZERO)
				continue
			# Salen de adentro hacia afuera, y al final se secan todas juntas
			var age := run - drop * 0.05
			if age > 0.0:
				DrawUtil.disc(item, place, GameConfig.INFECTOR_ARMS_RADIUS * minf(1.0, age / 0.2), Color(0.55, 1.0, 0.15, 0.35))
				DrawUtil.puddle(item, place, GameConfig.INFECTOR_ARMS_RADIUS * 1.12, age, minf(1.0, (GameConfig.INFECTOR_ARMS_TIME - run) / 0.3))


## El parásito: una bolsa que late, agarrada con patas. `left` es lo que le falta, y cuanto menos, más rápido late.
func _draw_spore(item: CanvasItem, center: Vector2, growth: float, left: float) -> void:
	var beat := 0.5 + 0.5 * sin(_time * (9.0 + 16.0 / (1.0 + maxf(left, 0.0))))
	for i in 8:
		# Las patas, dobladas en dos y moviéndose de a una
		var turn := i * TAU / 8.0 + 0.3 + 0.16 * sin(_time * 6.0 + i * 2.3)
		var knee := center + Vector2.from_angle(turn) * 27.0 * growth
		_stroke(item, center, knee, 7.0, FLESH)
		_stroke(item, knee, knee + Vector2.from_angle(turn + 0.7) * 17.0 * growth, 5.0, FLESH)
	item.draw_set_transform(Vector2.ZERO)
	DrawUtil.disc(item, center, (31.0 + beat * 8.0) * growth, Color(ACID, 0.25))
	DrawUtil.disc(item, center, (20.0 + beat * 3.0) * growth, FLESH)
	DrawUtil.disc(item, center, (16.0 + beat * 3.0) * growth, LIVE_ACID.lerp(RIPE, beat * 0.8))
	for i in 3:
		DrawUtil.disc(item, center + Vector2.from_angle(i * TAU / 3.0 + 0.5) * 7.5 * growth, 4.5 * growth, FLESH)
	DrawUtil.disc(item, center + Vector2(-6, -8) * growth, 4.0 * growth, Color(1, 1, 0.9, 0.85))


## El parásito va agarrado al techo de cada camioneta que lo lleva.
func _draw_air(item: CanvasItem) -> void:
	if _dying:
		return
	for i in prey.size():
		if is_carrier(i) and prey[i].alive:
			var way := prey[i].position - position
			var flown := clampf(1.0 - (_fever - GameConfig.INFECTOR_FEVER_TIME) / FEVER_FLIGHT, 0.0, 1.0)
			_draw_spore(item, way * flown - Vector2(0, sin(flown * PI) * 120.0), 1.0, _fever)


func _draw() -> void:
	if _dying:
		# Se hincha, tiembla y se aclara hasta reventar
		var progress := clampf(1.0 - _death_timer / DEATH_TIME, 0.0, 1.0)
		figure.draw_shadow(self)
		draw_set_transform(Vector2(sin(_time * 60.0), cos(_time * 47.0)) * 4.0 * progress, 0.0, Vector2.ONE * (1.0 + progress * 0.35))
		figure.draw(self, _direction, _frame, Vector2.ZERO, Color.WHITE.lerp(SWOLLEN, progress))
		draw_set_transform(Vector2.ZERO)
		return
	_draw_aura()
	# Transformado respira hinchado, y al largar algo se infla
	var breath := (0.05 * sin(_aura_time * 6.0) if unleashed else 0.0) + 0.16 * sin(clampf(_heave / 0.45, 0.0, 1.0) * PI)
	_transform_body(Vector2.ZERO, Vector2(1.0 + breath, 1.0 - breath))
	_draw_figure(_body_color())
	draw_set_transform(Vector2.ZERO)
	var top := _head()
	_draw_guard()
	_draw_boss_bar(top - 14.0, top - 19.0, Color.from_rgba8(80, 180, 40), "☣ %s ☣" % title(), Color.from_rgba8(100, 200, 50))
