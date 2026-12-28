class_name BufferZombie
extends Enemy
## Potencia con su aura la velocidad y el daño de los zombis cercanos.

const AURA_RADIUS := GameConfig.BUFFER_AURA_RADIUS
const GROUP_CHECK_TIME := 0.12
const AURA_COLOR := Color(0.78, 0.5, 1.0)
const MOTE_TIME := 0.16

## La lista del administrador, compartida: siempre está al día.
var allies: Array[Enemy] = []

var _pulse_timer := 0.0
var _time := 0.0
var _mote_timer := 0.0
## Centro del grupo que acompaña. Se busca cada tanto: recorrer a todos en cada cuadro es caro.
var _group_center := Vector2.ZERO
var _has_group := false
var _group_timer := 0.0


func _init(corner: Vector2, scales := Vector3.ONE) -> void:
	type = Type.BUFFER
	max_health = GameConfig.BUFFER_ZOMBIE_HEALTH
	speed = GameConfig.BUFFER_ZOMBIE_SPEED
	size = GameConfig.BUFFER_ZOMBIE_SIZE
	damage = GameConfig.BUFFER_ZOMBIE_DAMAGE
	xp = GameConfig.XP_BUFFER_ZOMBIE
	xp_rarity = XPOrb.Rarity.SPECIAL
	figure = Figure.buffer
	marks_ground = true
	_spawn(corner, scales)


func step(delta: float, player_position: Vector2) -> void:
	if not alive:
		return
	_cool_down(delta)
	_time += delta
	_pulse_timer += delta
	if _pulse_timer >= GameConfig.BUFFER_AURA_PULSE_RATE:
		_pulse_timer = 0.0
		_buff_allies()
	_group_timer -= delta
	if _group_timer <= 0.0:
		_group_timer = GROUP_CHECK_TIME
		_find_group()
	# Va hacia la camioneta, pero sin alejarse del grupo
	var target := _group_center * 0.3 + player_position * 0.7 if _has_group else player_position
	_move_towards(target, delta)
	_clamp_to_world()
	_animate_walk(target - position, speed * delta)
	_raise_motes(delta)


func follow(delta: float, target: Vector2, blend: float) -> void:
	super(delta, target, blend)
	_time += delta
	_raise_motes(delta)


func _raise_motes(delta: float) -> void:
	_mote_timer += delta
	if _mote_timer >= MOTE_TIME:
		_mote_timer = 0.0
		if effects != null and view.has_point(position):
			effects.aura_mote(position, AURA_RADIUS)


func _find_group() -> void:
	var sum := Vector2.ZERO
	var count := 0
	for enemy in allies:
		if enemy.type != Type.BUFFER and enemy.alive \
				and position.distance_squared_to(enemy.position) < (AURA_RADIUS * 2.0) ** 2:
			sum += enemy.position
			count += 1
	_has_group = count > 0
	if _has_group:
		_group_center = sum / count


func _buff_allies() -> void:
	for enemy in allies:
		if enemy != self and enemy.alive and position.distance_to(enemy.position) <= AURA_RADIUS:
			enemy.apply_buff(GameConfig.BUFFER_SPEED_BONUS, GameConfig.BUFFER_DAMAGE_BONUS,
					GameConfig.BUFFER_BUFF_DURATION)


## Círculo de runas que gira, con una neblina violeta. Marca hasta dónde llega el aura.
func draw_ground(item: CanvasItem) -> void:
	var pulse := sin(_time * 3.0) * 0.5 + 0.5
	var side := AURA_RADIUS * 2.0
	var area := Rect2(-side / 2.0, -side / 2.0, side, side)
	item.draw_set_transform(position, _time * 0.35)
	DrawUtil.sprite(item, Atlas.GAS, area, Color(AURA_COLOR, 0.2 + pulse * 0.1))
	item.draw_set_transform(position, -_time * 0.2)
	DrawUtil.sprite(item, Atlas.RUNES, area, Color(AURA_COLOR, 0.42 + pulse * 0.3))
	item.draw_set_transform(Vector2.ZERO)
