class_name BufferZombie
extends Enemy
## La bruja: a los zombis que están dentro de su círculo los hace más rápidos y más fuertes.
##
## Se ve: un hilo de luz la une con cada uno, y los hechizados llevan una flecha violeta en la cabeza. Al morir ella,
## el hechizo se corta en el acto.

## Entró en la pantalla por primera vez.
signal seen

const GROUP_CHECK_TIME := 0.12
const AURA_COLOR := Color(0.78, 0.5, 1.0)
const THREAD_COLOR := Color(0.86, 0.5, 1.0)
const MOTE_TIME := 0.16
## Uno de cada tantos pulsos larga una onda por el piso.
const PULSES_PER_WAVE := 2
## Con más hilos no se entiende nada.
const MAX_THREADS := 16

## La lista del administrador, compartida: siempre está al día.
var allies: Array[Enemy] = []
## Hasta dónde llega el hechizo.
var radius := GameConfig.BUFFER_AURA_RADIUS

var _pulse_timer := 0.0
var _pulses := 0
var _time := 0.0
var _mote_timer := 0.0
var _was_seen := false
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


func promote() -> void:
	super()
	radius *= GameConfig.ELITE_SIZE


func step(delta: float, player_position: Vector2) -> void:
	if not alive:
		return
	_cool_down(delta)
	_cast(delta)
	_group_timer -= delta
	if _group_timer <= 0.0:
		_group_timer = GROUP_CHECK_TIME
		_find_group()
	# Va hacia la camioneta, pero sin alejarse del grupo
	var target := _group_center * 0.3 + player_position * 0.7 if _has_group else player_position
	_move_towards(target, delta)
	_clamp_to_world()
	_animate_walk(target - position, speed * delta)


## En un invitado el hechizo solo se ve: quiénes están adentro se sabe por dónde están.
func follow(delta: float, target: Vector2, blend: float) -> void:
	super(delta, target, blend)
	_cast(delta)


func _cast(delta: float) -> void:
	_time += delta
	_pulse_timer += delta
	if _pulse_timer >= GameConfig.BUFFER_AURA_PULSE_RATE:
		_pulse_timer = 0.0
		_pulses += 1
		_buff_allies()
		if _pulses % PULSES_PER_WAVE == 0 and effects != null and view.has_point(position):
			effects.aura_pulse(position, radius)
	_mote_timer += delta
	if _mote_timer >= MOTE_TIME:
		_mote_timer = 0.0
		if effects != null and view.has_point(position):
			effects.aura_mote(position, radius)
		if not _was_seen and view.grow(-DRAW_MARGIN).has_point(position):
			_was_seen = true
			seen.emit()


func _find_group() -> void:
	var sum := Vector2.ZERO
	var count := 0
	for enemy in allies:
		if enemy.type != Type.BUFFER and enemy.alive \
				and position.distance_squared_to(enemy.position) < (radius * 2.0) ** 2:
			sum += enemy.position
			count += 1
	_has_group = count > 0
	if _has_group:
		_group_center = sum / count


func _buff_allies() -> void:
	for enemy in allies:
		if _reaches(enemy):
			enemy.apply_buff(GameConfig.BUFFER_SPEED_BONUS, GameConfig.BUFFER_DAMAGE_BONUS,
					GameConfig.BUFFER_BUFF_DURATION)
			enemy.buff_source = get_instance_id()


func _reaches(enemy: Enemy) -> bool:
	return position.distance_squared_to(enemy.position) <= radius * radius and enemy.alive and enemy != self


func _die() -> void:
	if alive:
		break_spell()
	super()


## Se corta el hechizo de todos los suyos, aunque ya hubieran salido del círculo.
func break_spell() -> void:
	for enemy in allies:
		if enemy.alive and enemy.is_buffed() and enemy.buff_source == get_instance_id():
			enemy.end_buff()
			if effects != null and view.has_point(enemy.position):
				effects.spell_broken(position, enemy.position)


## Círculo de runas que gira, con una neblina violeta. Marca hasta dónde llega el hechizo.
func draw_ground(item: CanvasItem) -> void:
	var pulse := sin(_time * 3.0) * 0.5 + 0.5
	var side := radius * 2.0
	var area := Rect2(-side / 2.0, -side / 2.0, side, side)
	item.draw_set_transform(position, _time * 0.35)
	DrawUtil.sprite(item, Atlas.GAS, area, Color(AURA_COLOR, 0.2 + pulse * 0.1))
	item.draw_set_transform(position, -_time * 0.2)
	DrawUtil.sprite(item, Atlas.RUNES, area, Color(AURA_COLOR, 0.42 + pulse * 0.3))
	_draw_threads(item)
	item.draw_set_transform(Vector2.ZERO)


## Un hilo de luz hasta cada hechizado, con una chispa que viaja de la bruja hacia él. Brillan en cada pulso.
func _draw_threads(item: CanvasItem) -> void:
	var fade := 1.0 - _pulse_timer / GameConfig.BUFFER_AURA_PULSE_RATE
	var count := 0
	# Con varias brujas esto recorre a todos los zombis varias veces por cuadro: va sin llamar a otras funciones
	var reach := radius * radius
	for enemy in allies:
		var gap := enemy.position - position
		var length := gap.length_squared()
		if length > reach or not enemy.alive or enemy == self:
			continue
		length = sqrt(length)
		item.draw_set_transform(position, gap.angle())
		DrawUtil.rect(item, Rect2(0, -4.5, length, 9.0), Color(AURA_COLOR, 0.14 + 0.16 * fade))
		DrawUtil.rect(item, Rect2(0, -1.5, length, 3.0), Color(THREAD_COLOR, 0.55 + 0.45 * fade))
		DrawUtil.disc(item, Vector2(length * fposmod(_time * 1.5 + count * 0.37, 1.0), 0), 5.5, Color(1.0, 0.86, 1.0, 0.95))
		count += 1
		if count == MAX_THREADS:
			break
