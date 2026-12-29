class_name InfectorBoss
extends Boss
## El Infectador: nube tóxica, bombas que dejan pozas y explosión al morir. Furioso, tira varias y llama ayuda.
## Transformado, se planta y hace girar chorros de ácido con huecos para pasar.
## La segunda vez también rodea con un cerco de bombas y, furioso, suelta esporas que persiguen; desde la tercera, siempre.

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

var pools: Array[ToxicPool] = []

var _cloud_timer := 0.0
var _bomb_cooldown := 2.0
var _help_cooldown := 0.0
var _spore_cooldown := 3.0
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


func step(delta: float, player_position: Vector2) -> void:
	_update_pools(delta)
	_cool_down(delta)
	_bomb_cooldown -= delta
	_time += delta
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
		if _bomb_cooldown <= 0.0 and distance < GameConfig.INFECTOR_BOMB_RANGE:
			_throw_bombs(player_position)
		if rank > 1 or (rank > 0 and enraged):
			_spore_cooldown -= delta
			if _spore_cooldown <= 0.0:
				_spore_cooldown = _pause(GameConfig.INFECTOR_SPORE_COOLDOWN)
				set_blast(Blast.Kind.SPORE, position, GameConfig.INFECTOR_SPORE_FUSE)
		if enraged:
			_help_cooldown -= delta
			if _help_cooldown <= 0.0:
				_help_cooldown = GameConfig.INFECTOR_HELP_COOLDOWN
				help_called.emit(GameConfig.INFECTOR_HELP_COUNT)
		position += position.direction_to(player_position) * speed * delta
		_animate_walk(player_position - position, speed * delta)
	_clamp_to_world()
	queue_redraw()


func can_be_removed() -> bool:
	return _dying and _death_timer <= 0.0


func _die() -> void:
	super()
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
		if players[i].alive and threatens(players[i].position):
			_graze(i, GameConfig.INFECTOR_ARMS_DAMAGE, GameConfig.INFECTOR_ARMS_WAIT)


func threatens(point: Vector2, ahead := 0.0, margin := 0.0) -> bool:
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
	_dying = true


func follow(delta: float, target: Vector2, blend: float) -> void:
	super(delta, target, blend)
	_time += delta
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
	for blast in blasts:
		_draw_spore(item, blast)
	for pool in pools:
		if pool.fuse > 0.0:
			var progress := 1.0 - pool.fuse / GameConfig.INFECTOR_BOMB_FUSE
			_draw_warning(item, pool.position, POOL_RADIUS, progress)
			var bomb := position.lerp(pool.position, progress) - Vector2(0, sin(progress * PI) * 90.0)
			DrawUtil.disc(item, bomb, 11.0, Color(0.16, 0.28, 0.05))
			DrawUtil.disc(item, bomb - Vector2(2, 3), 6.0, Color(0.6, 0.9, 0.3))
			continue
		var age := GameConfig.INFECTOR_TOXIC_POOL_DURATION - pool.duration
		DrawUtil.puddle(item, pool.position, POOL_RADIUS, age, minf(1.0, pool.duration / 2.0))
	if _dying:
		_draw_warning(item, position, GameConfig.INFECTOR_DEATH_EXPLOSION_RADIUS, 1.0 - _death_timer / DEATH_TIME)
	# Dos nubes encimadas que giran al revés
	var side := GameConfig.INFECTOR_TOXIC_CLOUD_RADIUS * 2.0
	var area := Rect2(-side / 2.0, -side / 2.0, side, side)
	item.draw_set_transform(position, _time * 0.5)
	DrawUtil.sprite(item, Atlas.GAS, area, Color(GAS_COLOR, 0.42))
	item.draw_set_transform(position, -_time * 0.35)
	DrawUtil.sprite(item, Atlas.GAS, area, Color(GAS_COLOR, 0.34))
	item.draw_set_transform(Vector2.ZERO)


## Primero el lugar de cada gota y para dónde van a girar; después, el ácido.
func _draw_arms(item: CanvasItem) -> void:
	var run := special_time - GameConfig.INFECTOR_ARMS_AIM
	for arm in GameConfig.INFECTOR_ARMS:
		for drop in GameConfig.INFECTOR_ARMS_DROPS:
			if is_gap(arm, drop):
				continue
			var place := drop_place(arm, drop, special_time)
			if run < 0.0:
				_draw_warning(item, place, GameConfig.INFECTOR_ARMS_RADIUS, 1.0 + run / GameConfig.INFECTOR_ARMS_AIM)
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


## Bola de gas que late cada vez más rápido.
func _draw_spore(item: CanvasItem, blast: Blast) -> void:
	var beat := 0.5 + 0.5 * sin(blast.fuse * blast.fuse * -6.0)
	DrawUtil.disc(item, blast.position, 30.0 + beat * 6.0, Color(GAS_COLOR, 0.35))
	DrawUtil.disc(item, blast.position, 19.0 + beat * 4.0, Color(0.16, 0.28, 0.05))
	DrawUtil.disc(item, blast.position - Vector2(4, 5), 10.0 + beat * 3.0, Color(0.6, 0.9, 0.3))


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
	# Transformado respira hinchado
	var breath := 0.05 * sin(_aura_time * 6.0) if unleashed else 0.0
	_transform_body(Vector2.ZERO, Vector2(1.0 + breath, 1.0 - breath))
	_draw_figure(_body_color())
	draw_set_transform(Vector2.ZERO)
	var top := _head()
	_draw_guard()
	_draw_boss_bar(top - 14.0, top - 19.0, Color.from_rgba8(80, 180, 40), "☣ %s ☣" % title(), Color.from_rgba8(100, 200, 50))
