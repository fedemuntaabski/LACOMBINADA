class_name BufferZombie
extends Enemy
## Potencia con su aura la velocidad y el daño de los zombis cercanos.

const AURA_RADIUS := GameConfig.BUFFER_AURA_RADIUS
## Tamaño del borde punteado, que en el atlas está a una vez y media.
const RING_SIZE := Atlas.DASHED_RING.size / 1.5

## La lista del administrador, compartida: siempre está al día.
var allies: Array[Enemy] = []

var _pulse_timer := 0.0


func _init(corner: Vector2, scales := Vector3.ONE) -> void:
	type = Type.BUFFER
	max_health = GameConfig.BUFFER_ZOMBIE_HEALTH
	speed = GameConfig.BUFFER_ZOMBIE_SPEED
	size = GameConfig.BUFFER_ZOMBIE_SIZE
	damage = GameConfig.BUFFER_ZOMBIE_DAMAGE
	xp = GameConfig.XP_BUFFER_ZOMBIE
	xp_rarity = XPOrb.Rarity.SPECIAL
	_spawn(corner, scales)


func step(delta: float, player_position: Vector2) -> void:
	if not alive:
		return
	_cool_down(delta)
	_pulse_timer += delta
	if _pulse_timer >= GameConfig.BUFFER_AURA_PULSE_RATE:
		_pulse_timer = 0.0
		_buff_allies()
	var before := position
	_move_towards(_target(player_position), delta)
	_clamp_to_world()
	_update_animation(delta, before, player_position)
	_redraw_if_seen()


## Va hacia la camioneta, pero sin alejarse del grupo.
func _target(player_position: Vector2) -> Vector2:
	if allies.size() <= 2:
		return player_position
	var sum := Vector2.ZERO
	var count := 0
	for enemy in allies:
		if enemy != self and enemy.alive and enemy.type != Type.BUFFER \
				and position.distance_to(enemy.position) < AURA_RADIUS * 2.0:
			sum += enemy.position
			count += 1
	if count == 0:
		return player_position
	return sum / count * 0.3 + player_position * 0.7


func _buff_allies() -> void:
	for enemy in allies:
		if enemy != self and enemy.alive and position.distance_to(enemy.position) <= AURA_RADIUS:
			enemy.apply_buff(GameConfig.BUFFER_SPEED_BONUS, GameConfig.BUFFER_DAMAGE_BONUS,
					GameConfig.BUFFER_BUFF_DURATION)


func _draw() -> void:
	if not alive:
		return
	var pulse := sin(_pulse_timer * 3.0) * 0.5 + 0.5
	_draw_aura(pulse)
	if moving:
		_draw_frame(Atlas.TEXTURE, Atlas.BUFFER_MOVING, 4, int(animation_time / 0.12) % 4, size)
	else:
		_draw_frame(Atlas.TEXTURE, Atlas.BUFFER_IDLE, 2, int(animation_time / 0.35) % 2, size)
	_draw_runes(pulse)
	_draw_health_bar()


func _draw_aura(pulse: float) -> void:
	DrawUtil.disc(self, Vector2.ZERO, AURA_RADIUS * (0.9 + pulse * 0.2), Color.from_rgba8(180, 120, 255, int(60 + pulse * 40)))
	# Borde punteado que gira
	draw_set_transform(Vector2.ZERO, -_pulse_timer * 30.0 / AURA_RADIUS)
	DrawUtil.sprite(self, Atlas.DASHED_RING, Rect2(-RING_SIZE / 2.0, RING_SIZE), Color.from_rgba8(220, 180, 255, int(100 + pulse * 50)))
	draw_set_transform(Vector2.ZERO)
	for i in 6:
		var dot := Vector2.from_angle(_pulse_timer * 2.0 + i * PI / 3.0) * AURA_RADIUS * 0.5
		DrawUtil.disc(self, dot, 3.0, Color.from_rgba8(255, 200, 255, int(80 + pulse * 70)))


func _draw_runes(pulse: float) -> void:
	for i in 3:
		var center := Vector2.from_angle(_pulse_timer * 1.5 + i * TAU / 3.0) * size * 0.8
		DrawUtil.sprite(self, Atlas.DIAMOND, Rect2(center - Vector2(4, 6), Vector2(8, 12)), Color.from_rgba8(255, 200, 255, int(150 + pulse * 100)))
