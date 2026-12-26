class_name InfectorBoss
extends Enemy
## El Infectador, jefe de la oleada 10: nube tóxica, pozas a distancia y explosión al morir.

class ToxicPool:
	var position: Vector2
	var duration := GameConfig.INFECTOR_TOXIC_POOL_DURATION
	var damage_timer := 0.0

const MOVING := preload("res://assets/img/infector_moving.png")
const DEATH := preload("res://assets/img/infector_death.png")
const DEATH_TIME := 1.0
const POOL_RADIUS := GameConfig.INFECTOR_CHEMICAL_BOMB_RADIUS

var pools: Array[ToxicPool] = []

var _cloud_timer := 0.0
var _bomb_cooldown := 2.0
var _dying := false
var _death_timer := DEATH_TIME


func _init(corner: Vector2) -> void:
	type = Type.BOSS_INFECTOR
	is_boss = true
	max_health = GameConfig.INFECTOR_BOSS_HEALTH
	speed = GameConfig.INFECTOR_BOSS_SPEED
	size = GameConfig.INFECTOR_BOSS_SIZE
	damage = GameConfig.INFECTOR_BOSS_CONTACT_DAMAGE
	xp = GameConfig.XP_INFECTOR_BOSS
	xp_rarity = XPOrb.Rarity.UNIQUE
	_spawn(corner, Vector3.ONE)


func step(delta: float, player_position: Vector2) -> void:
	_update_pools(delta, player_position)
	_cool_down(delta)
	_bomb_cooldown -= delta
	animation_time += delta
	var distance := position.distance_to(player_position)
	_face(player_position)
	_update_cloud(delta, distance)
	if _dying:
		_death_timer -= delta
		if _death_timer <= 0.0 and distance <= GameConfig.INFECTOR_DEATH_EXPLOSION_RADIUS:
			hurt_player.emit(boosted(GameConfig.INFECTOR_DEATH_EXPLOSION_DAMAGE))
	else:
		if _bomb_cooldown <= 0.0 and distance > 100.0 and distance < 300.0:
			_throw_bomb(player_position)
		position += position.direction_to(player_position) * speed * delta
	_clamp_to_world()
	queue_redraw()


func can_be_removed() -> bool:
	return _dying and _death_timer <= 0.0


func _die() -> void:
	super()
	if not _dying:
		_dying = true
		animation_time = 0.0


func _update_cloud(delta: float, distance: float) -> void:
	_cloud_timer -= delta
	if _cloud_timer <= 0.0:
		_cloud_timer = GameConfig.INFECTOR_TOXIC_TICK_RATE
		if distance <= GameConfig.INFECTOR_TOXIC_CLOUD_RADIUS:
			hurt_player.emit(boosted(GameConfig.INFECTOR_TOXIC_CLOUD_DAMAGE))


func _throw_bomb(target: Vector2) -> void:
	var pool := ToxicPool.new()
	pool.position = target
	pools.append(pool)
	_bomb_cooldown = GameConfig.INFECTOR_BOMB_COOLDOWN


func _update_pools(delta: float, player_position: Vector2) -> void:
	for pool in pools:
		pool.duration -= delta
		pool.damage_timer -= delta
		if pool.duration > 0.0 and pool.damage_timer <= 0.0 \
				and pool.position.distance_to(player_position) <= POOL_RADIUS:
			hurt_player.emit(boosted(GameConfig.INFECTOR_TOXIC_POOL_DAMAGE))
			pool.damage_timer = GameConfig.INFECTOR_TOXIC_TICK_RATE
	pools = pools.filter(func(pool: ToxicPool) -> bool: return pool.duration > 0.0)


func _draw() -> void:
	for pool in pools:
		_draw_pool(pool)
	if _dying:
		_draw_death_explosion()
	_draw_cloud()
	if _dying:
		_draw_frame(DEATH, Rect2(Vector2.ZERO, DEATH.get_size()), 10, mini(int(animation_time / 0.15), 9), size * DEATH.get_height() / MOVING.get_height())
	else:
		_draw_frame(MOVING, Rect2(Vector2.ZERO, MOVING.get_size()), 6, int(animation_time / 0.12) % 6, size)
	for i in 3:
		var drop := fmod(Time.get_ticks_msec() / 50.0 + i * 20.0, 20.0)
		var corner := Vector2(-size / 4.0 + i * 15.0, size / 2.0 - 5.0 + drop)
		DrawUtil.oval(self, Rect2(corner, Vector2(4, 6)), Color.from_rgba8(120, 200, 50, 180))
	var top := -size / 2.0
	_draw_boss_bar(top - 20.0, top - 25.0, Color.from_rgba8(80, 180, 40), "☣ INFECTADOR ☣", Color.from_rgba8(100, 200, 50))


func _draw_pool(pool: ToxicPool) -> void:
	var center := pool.position - position
	var alpha := 150.0 / 255.0 * minf(1.0, pool.duration / 2.0)
	DrawUtil.disc(self, center, POOL_RADIUS, Color(Color.from_rgba8(80, 180, 40), alpha))
	DrawUtil.ring(self, center, POOL_RADIUS, Color(Color.from_rgba8(50, 120, 30), alpha), 3.0)
	for i in 3:
		var bubble := Vector2(randf_range(-0.5, 0.5), randf_range(-0.5, 0.5)) * POOL_RADIUS
		DrawUtil.disc(self, center + bubble, randf_range(2.5, 7.5), Color(Color.from_rgba8(120, 220, 60), alpha / 2.0))


func _draw_cloud() -> void:
	var radius := GameConfig.INFECTOR_TOXIC_CLOUD_RADIUS
	DrawUtil.disc(self, Vector2.ZERO, radius, Color.from_rgba8(100, 200, 50, 30))
	DrawUtil.disc(self, Vector2.ZERO, radius * 0.7, Color.from_rgba8(100, 200, 50, 50))
	# En el original las cinco burbujas quedaban siempre encimadas y saltaban de lugar cada 128 segundos
	var bubble := Vector2.from_angle(snappedf(Time.get_unix_time_from_system(), 128.0)) * radius * 0.5
	for i in 5:
		DrawUtil.disc(self, bubble, 8.0, Color.from_rgba8(80, 180, 40, 80))


func _draw_death_explosion() -> void:
	var progress := clampf(1.0 - _death_timer / DEATH_TIME, 0.0, 1.0)
	var radius := GameConfig.INFECTOR_DEATH_EXPLOSION_RADIUS * progress
	var alpha := 200.0 / 255.0 * (1.0 - progress)
	DrawUtil.disc(self, Vector2.ZERO, radius, Color(Color.from_rgba8(80, 200, 40), alpha))
	DrawUtil.ring(self, Vector2.ZERO, radius, Color(Color.from_rgba8(150, 255, 50), alpha / 2.0), 5.0)
