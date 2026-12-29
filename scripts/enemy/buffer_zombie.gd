class_name BufferZombie
extends Witch
## La bruja: a los zombis que están dentro de su círculo los hace más rápidos y más fuertes, y los cura muy de a poco.
## El hechizo crece con las oleadas, hasta un tope, y se nota: el círculo y las flechas se ven más intensos.
##
## A los que salen del círculo les dura unos segundos. Se ve: un hilo de luz la une con cada uno (verde y con una crucecita, si lo está curando), y los hechizados llevan una flecha violeta en la cabeza. Al morir ella,
## el hechizo se corta en el acto.

const AURA_COLOR := Color(0.78, 0.5, 1.0)
const AURA_COLOR_MAX := Color(1.0, 0.36, 0.95)
const THREAD_COLOR := Color(0.86, 0.5, 1.0)
## La chispa que recorre cada hilo.
const SPARK_COLOR := Color(1.0, 0.86, 1.0, 0.95)
## Lo mismo para los que está curando.
const HEAL_COLOR := Color(0.35, 1.0, 0.45)
const CROSS_COLOR := Color(0.75, 1.0, 0.75)
const SPARK_SIZE := 11.0 * DrawUtil.DISC_MARGIN
const MOTE_TIME := 0.16
## Uno de cada tantos pulsos larga una onda por el piso.
const PULSES_PER_WAVE := 2
## Con más hilos no se entiende nada.
const MAX_THREADS := 16

## Hasta dónde llega el hechizo.
var radius := GameConfig.BUFFER_AURA_RADIUS
## Qué parte de la vida les cura por segundo.
var healing := GameConfig.BUFFER_HEAL
## Cuánto más rápidos y más fuertes los hace.
var speed_bonus := GameConfig.BUFFER_SPEED_BONUS
var damage_bonus := GameConfig.BUFFER_DAMAGE_BONUS
## Cuánto les dura al salir del círculo (segundos).
var duration := GameConfig.BUFFER_BUFF_DURATION
## Qué tan crecido está el hechizo, de 0 a 1: así de intenso se ve.
var power := 0.0

var _pulse_timer := 0.0
var _pulses := 0
var _time := 0.0
var _mote_timer := 0.0


## `waves` son las oleadas que pasaron desde la primera con brujas.
func _init(corner: Vector2, scales := Vector3.ONE, waves := 0) -> void:
	super()
	type = Type.BUFFER
	max_health = GameConfig.BUFFER_ZOMBIE_HEALTH
	speed = GameConfig.BUFFER_ZOMBIE_SPEED
	size = GameConfig.BUFFER_ZOMBIE_SIZE
	damage = GameConfig.BUFFER_ZOMBIE_DAMAGE
	xp = GameConfig.XP_BUFFER_ZOMBIE
	xp_rarity = XPOrb.Rarity.SPECIAL
	figure = Figure.buffer
	marks_ground = true
	speed_bonus = _grown(GameConfig.BUFFER_SPEED_BONUS, GameConfig.BUFFER_SPEED_GROWTH, waves)
	damage_bonus = _grown(GameConfig.BUFFER_DAMAGE_BONUS, GameConfig.BUFFER_DAMAGE_GROWTH, waves)
	healing = _grown(GameConfig.BUFFER_HEAL, GameConfig.BUFFER_HEAL_GROWTH, waves)
	duration = minf(duration + GameConfig.BUFFER_DURATION_GROWTH * maxi(0, waves), GameConfig.BUFFER_DURATION_MAX)
	radius = minf(radius + GameConfig.BUFFER_RADIUS_GROWTH * waves, GameConfig.BUFFER_RADIUS_MAX)
	power = (speed_bonus / GameConfig.BUFFER_SPEED_BONUS - 1.0) / (GameConfig.BUFFER_GROWTH_MAX - 1.0)
	_spawn(corner, scales)


## Lo que vale algo del hechizo que arranca en `base` y suma `growth` por oleada.
static func _grown(base: float, growth: float, waves: int) -> float:
	return minf(base + growth * maxi(0, waves), base * GameConfig.BUFFER_GROWTH_MAX)


func promote() -> void:
	super()
	attack = EliteAttack.new(self)
	radius *= GameConfig.ELITE_SIZE
	healing *= GameConfig.ELITE_HEAL


func step(delta: float, player_position: Vector2) -> void:
	if not alive:
		return
	_cool_down(delta)
	_cast(delta)
	# Mientras maldice se queda quieta: es el momento de alcanzarla
	if attack == null or not attack.step(delta, player_position):
		_keep_away(delta, player_position)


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
			effects.aura_mote(position, radius, _aura_color())
		_check_seen()


func _aura_color() -> Color:
	return AURA_COLOR.lerp(AURA_COLOR_MAX, power)


func _buff_allies() -> void:
	var reach := radius * radius
	var center := get_position()
	var id := get_instance_id()
	for enemy in allies:
		if center.distance_squared_to(enemy.get_position()) <= reach and enemy.alive and enemy != self:
			enemy.apply_buff(speed_bonus, damage_bonus, duration)
			enemy.buff_source = id
			# En un invitado la vida la dice el anfitrión
			if can_heal(enemy) and not mirrored:
				enemy.health = minf(enemy.max_health, enemy.health + enemy.max_health * healing * GameConfig.BUFFER_AURA_PULSE_RATE)
				enemy.queue_redraw()


## Los jefes no se curan.
static func can_heal(enemy: Enemy) -> bool:
	return enemy.health < enemy.max_health and not enemy.is_boss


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
	var color := _aura_color()
	DrawUtil.sprite(item, Atlas.GAS, area, Color(color, 0.2 + pulse * 0.1 + power * 0.3))
	item.draw_set_transform(position, -_time * (0.2 + power * 0.3))
	DrawUtil.sprite(item, Atlas.RUNES, area, Color(color, 0.42 + pulse * 0.3 + power * 0.28))
	if power > 0.0:
		# Otro círculo que gira al revés: cuanto más fuerte, más se ve
		item.draw_set_transform(position, _time * (0.3 + power * 0.4))
		DrawUtil.sprite(item, Atlas.RUNES, Rect2(area.position * 0.62, area.size * 0.62), Color(color, power * 0.75))
	_draw_threads(item)
	item.draw_set_transform(Vector2.ZERO)
	super(item)


## Un hilo de luz hasta cada hechizado, con una chispa que viaja de la bruja hacia él. Brillan en cada pulso.
func _draw_threads(item: CanvasItem) -> void:
	var fade := 1.0 - _pulse_timer / GameConfig.BUFFER_AURA_PULSE_RATE
	var count := 0
	# Con varias brujas esto recorre a todos los zombis varias veces por cuadro: va sin llamar a otras funciones
	var reach := radius * radius
	var here := get_position()
	var halo := Color(AURA_COLOR, 0.14 + 0.16 * fade)
	var thread := Color(THREAD_COLOR, 0.55 + 0.45 * fade)
	var heal := Color(HEAL_COLOR, thread.a)
	for enemy in allies:
		var gap := enemy.get_position() - here
		var length := gap.length_squared()
		if length > reach or not enemy.alive or enemy == self:
			continue
		length = sqrt(length)
		var is_healing := enemy.health < enemy.max_health and not enemy.is_boss
		var way := gap / length if length > 0.0 else Vector2.RIGHT
		item.draw_set_transform_matrix(Transform2D(way, Vector2(-way.y, way.x), here))
		item.draw_texture_rect_region(Atlas.TEXTURE, Rect2(0, -4.5, length, 9.0), Atlas.WHITE, halo)
		item.draw_texture_rect_region(Atlas.TEXTURE, Rect2(0, -1.5, length, 3.0), Atlas.WHITE, heal if is_healing else thread)
		var spark := length * fposmod(_time * 1.5 + count * 0.37, 1.0)
		if is_healing:
			# Una crucecita derecha, aunque el hilo vaya torcido
			item.draw_set_transform(here + way * spark)
			item.draw_texture_rect_region(Atlas.TEXTURE, Rect2(-8, -3, 16, 6), Atlas.WHITE, CROSS_COLOR)
			item.draw_texture_rect_region(Atlas.TEXTURE, Rect2(-3, -8, 6, 16), Atlas.WHITE, CROSS_COLOR)
		else:
			item.draw_texture_rect_region(Atlas.TEXTURE, Rect2(spark - SPARK_SIZE / 2.0, -SPARK_SIZE / 2.0, SPARK_SIZE, SPARK_SIZE), Atlas.DISC, SPARK_COLOR)
		count += 1
		if count == MAX_THREADS:
			break
