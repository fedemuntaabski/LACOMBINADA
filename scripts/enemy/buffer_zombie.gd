class_name BufferZombie
extends Witch
## La bruja: a los zombis que están dentro de su círculo los hace más rápidos y más fuertes. Cada unos segundos larga una
## onda que corre por el piso: al que alcanza lo cura de golpe y lo pone frenético un momento.
##
## El hechizo crece con las oleadas, hasta un tope, y se nota: el círculo y las flechas se ven más intensos. A los que salen
## les dura unos segundos. Cada zombi es de una sola bruja, así que dos juntas no suman. Se ve: un hilo de luz la une con los
## suyos, que llevan una luz violeta a los pies y una flecha en la cabeza. Al morir ella, el hechizo se corta en el acto y los
## suyos quedan atontados. El mini jefe es la Bruja Mayor, carmesí: además maldice a las camionetas (ver EliteAttack).

## Largó una onda.
signal wave_cast(witch: BufferZombie)

const AURA_COLOR := Color(0.7, 0.36, 1.0)
const AURA_COLOR_MAX := Color(0.82, 0.24, 1.0)
## La Bruja Mayor.
const CRIMSON := Color(1.0, 0.14, 0.4)
## Cómo se tiñe la túnica de cada una.
const SKIN := Color(1.3, 0.95, 2.1)
const MAJOR_SKIN := Color(2.3, 0.6, 0.85)
const SPARK_SIZE := 11.0 * DrawUtil.DISC_MARGIN
const MOTE_TIME := 0.16
## Ya cargada y sin nadie a quien alcanzar, cada cuánto vuelve a fijarse (segundos).
const RECOUNT_TIME := 0.25
## Con más hilos no se entiende nada.
const MAX_THREADS := 10
## Si la otra bruja no le renovó el hechizo en este tiempo, el zombi puede cambiar de dueña (segundos).
const CLAIM_TIME := 1.0
## Al morir ella, de cuántos se ve cómo se corta el hilo.
const MAX_BROKEN := 14

## Hasta dónde llega el hechizo.
var radius := GameConfig.BUFFER_AURA_RADIUS
## Qué parte de la vida les cura cada onda.
var healing := GameConfig.BUFFER_HEAL
## Cuánto más rápidos y más fuertes los hace.
var speed_bonus := GameConfig.BUFFER_SPEED_BONUS
var damage_bonus := GameConfig.BUFFER_DAMAGE_BONUS
## Cuánto les dura al salir del círculo (segundos).
var duration := GameConfig.BUFFER_BUFF_DURATION
## Qué tan crecido está el hechizo, de 0 a 1: así de intenso se ve.
var power := 0.0

var _pulse_timer := 0.0
var _time := 0.0
var _mote_timer := 0.0
## Segundos que lleva cargando la próxima onda. La primera sale antes.
var _charge := GameConfig.BUFFER_WAVE_TIME * 0.5
var _recount := 0.0
## La onda que está corriendo: de dónde salió, hace cuánto (-1 si no hay ninguna) y hasta dónde llegó.
var _wave_center := Vector2.ZERO
var _wave_time := -1.0
var _front := 0.0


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
	skin = SKIN
	tint = SKIN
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
	skin = MAJOR_SKIN
	tint = MAJOR_SKIN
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


## En un invitado quiénes están adentro se sabe por dónde están; cuándo sale la onda lo avisa el anfitrión.
func follow(delta: float, target: Vector2, blend: float) -> void:
	super(delta, target, blend)
	_cast(delta)


func _cast(delta: float) -> void:
	_time += delta
	_pulse_timer += delta
	if _pulse_timer >= GameConfig.BUFFER_AURA_PULSE_RATE:
		_pulse_timer = 0.0
		_buff_allies()
	_mote_timer += delta
	if _mote_timer >= MOTE_TIME:
		_mote_timer = 0.0
		if effects != null and view.has_point(position):
			effects.aura_mote(position, radius, spell_color())
	if _wave_time >= 0.0:
		_spread(delta)
	_charge = minf(_charge + delta, GameConfig.BUFFER_WAVE_TIME)
	if mirrored or _charge < GameConfig.BUFFER_WAVE_TIME:
		return
	_recount -= delta
	if _recount <= 0.0:
		_recount = RECOUNT_TIME
		if _has_followers():
			release_wave()
			wave_cast.emit(self)


## Su color: violeta, o carmesí si es la Bruja Mayor.
func spell_color() -> Color:
	return CRIMSON if is_elite else AURA_COLOR.lerp(AURA_COLOR_MAX, power)


func _buff_allies() -> void:
	var reach := radius * radius
	var center := get_position()
	var id := get_instance_id()
	for enemy in allies:
		if center.distance_squared_to(enemy.get_position()) <= reach and enemy.alive and enemy != self \
				and (enemy.buff_source == id or enemy.buff_left() <= duration - CLAIM_TIME):
			enemy.apply_buff(speed_bonus, damage_bonus, duration)
			enemy.buff_source = id


## Si es de los suyos: la onda no toca a los de otra bruja, ni a los jefes.
func _is_follower(enemy: Enemy) -> bool:
	return enemy.is_buffed() and enemy.buff_source == get_instance_id() and enemy.alive and not enemy.is_boss


func _has_followers() -> bool:
	var reach := radius * radius
	var center := get_position()
	for enemy in allies:
		if center.distance_squared_to(enemy.get_position()) <= reach and _is_follower(enemy):
			return true
	return false


## Larga la onda. En un invitado lo avisa el anfitrión, y `late` es lo que tardó el aviso.
func release_wave(late := 0.0) -> void:
	_charge = late
	_recount = 0.0
	_wave_center = position
	_wave_time = late
	_front = 0.0
	_buff_allies()
	if effects != null and view.has_point(position):
		effects.aura_pulse(position, radius, spell_color())


## La onda corre y toca una sola vez a cada uno: el frenesí dura más que ella.
func _spread(delta: float) -> void:
	_wave_time += delta
	var left := maxf(0.0, 1.0 - _wave_time / GameConfig.BUFFER_WAVE_SPREAD)
	_front = radius * (1.0 - left * left)
	var reach := _front * _front
	for enemy in allies:
		if _wave_center.distance_squared_to(enemy.get_position()) <= reach and not enemy.is_frenzied() and _is_follower(enemy):
			_bless(enemy)
	if left == 0.0:
		_wave_time = -1.0


func _bless(enemy: Enemy) -> void:
	enemy.enrage(GameConfig.BUFFER_FRENZY_TIME)
	if enemy.health >= enemy.max_health:
		return
	if effects != null and view.has_point(enemy.position):
		effects.mend(enemy.position + Vector2(0, enemy.figure.head * enemy.scale.x), enemy.size)
	# En un invitado la vida la dice el anfitrión
	if not mirrored:
		var share := healing * (GameConfig.BUFFER_HEAL_ELITE if enemy.is_elite else 1.0)
		enemy.health = minf(enemy.max_health, enemy.health + enemy.max_health * share)


## Se corta el hechizo de todos los suyos, aunque ya hubieran salido del círculo, y quedan atontados.
func break_spell() -> void:
	_burst(radius, spell_color())
	var shown := 0
	for enemy in allies:
		if enemy.alive and enemy.is_buffed() and enemy.buff_source == get_instance_id():
			enemy.end_buff()
			enemy.stagger()
			if effects != null and shown < MAX_BROKEN and view.has_point(enemy.position):
				shown += 1
				effects.spell_broken(position, enemy.position, spell_color())


## Círculo de runas que gira y marca hasta dónde llega el hechizo. Adentro crece otro: cuando lo alcanza, sale la onda.
func draw_ground(item: CanvasItem) -> void:
	var color := spell_color()
	var side := radius * 2.0
	var area := Rect2(-side / 2.0, -side / 2.0, side, side)
	var charge := _charge / GameConfig.BUFFER_WAVE_TIME
	item.draw_set_transform(position, _time * 0.35)
	DrawUtil.sprite(item, Atlas.GAS, area, Color(color, 0.22 + charge * 0.16 + power * 0.14))
	item.draw_set_transform(position, -_time * (0.2 + power * 0.3))
	DrawUtil.sprite(item, Atlas.RUNES, area, Color(color, 0.6 + power * 0.25))
	item.draw_set_transform(position, _time * (0.5 + charge * 2.0))
	var inner := 0.22 + charge * 0.72
	DrawUtil.sprite(item, Atlas.RUNES, Rect2(area.position * inner, area.size * inner), Color(color, 0.25 + charge * charge * 0.6))
	if _wave_time >= 0.0:
		_draw_wave(item, color)
	_draw_threads(item, color)
	item.draw_set_transform(Vector2.ZERO)
	super(item)


## La onda que corre por el piso.
func _draw_wave(item: CanvasItem, color: Color) -> void:
	item.draw_set_transform(_wave_center, _wave_time * 5.0)
	DrawUtil.disc(item, Vector2.ZERO, _front, Color(color, 0.3))
	DrawUtil.sprite(item, Atlas.RUNES, Rect2(-_front, -_front, _front * 2.0, _front * 2.0), Color(color.lightened(0.45), 1.0))


## Un hilo de luz hasta cada uno de los suyos, con una chispa que viaja de la bruja hacia él.
func _draw_threads(item: CanvasItem, color: Color) -> void:
	var count := 0
	# Con varias brujas esto recorre a todos los zombis varias veces por cuadro: va sin llamar a otras funciones
	var reach := radius * radius
	var here := get_position()
	var id := get_instance_id()
	var halo := Color(color, 0.2)
	var thread := Color(color.lightened(0.25), 0.75)
	var spark_color := color.lightened(0.75)
	for enemy in allies:
		if enemy.buff_source != id or not enemy.alive:
			continue
		var gap := enemy.get_position() - here
		var length := gap.length_squared()
		if length > reach:
			continue
		length = sqrt(length)
		var way := gap / length if length > 0.0 else Vector2.RIGHT
		item.draw_set_transform_matrix(Transform2D(way, Vector2(-way.y, way.x), here))
		item.draw_texture_rect_region(Atlas.TEXTURE, Rect2(0, -4.0, length, 8.0), Atlas.WHITE, halo)
		item.draw_texture_rect_region(Atlas.TEXTURE, Rect2(0, -1.0, length, 2.0), Atlas.WHITE, thread)
		var spark := length * fposmod(_time * 1.5 + count * 0.37, 1.0)
		item.draw_texture_rect_region(Atlas.TEXTURE, Rect2(spark - SPARK_SIZE / 2.0, -SPARK_SIZE / 2.0, SPARK_SIZE, SPARK_SIZE), Atlas.DISC, spark_color)
		count += 1
		if count == MAX_THREADS:
			break
