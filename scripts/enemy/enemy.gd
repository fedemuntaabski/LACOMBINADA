class_name Enemy
extends Node2D
## Base de todos los enemigos: vida, movimiento, daño por contacto y aumentos.
##
## `position` es el centro. Cada tipo carga sus valores en `_init` y llama a `_spawn`.

enum Type { FAST, SLOW, EXPLOSIVE, SPITTER, BUFFER, BROOD_CARRIER, BOSS_BRUISER, BOSS_INFECTOR, LEAPER, ARMORED, BOSS_STALKER, BOSS_SCRAPPER, SUMMONER, BOSS_NIGHT_GUARD, HUNTER, BUTCHER, ELECTRICIAN, DIGGER,
		SCRAP_TURRET, COCOON }

## En el orden de Type.
const NAMES: Array[StringName] = [&"Rápido", &"Lento", &"Explosivo", &"Escupidor", &"Bruja", &"Portador", &"Aplastador", &"Infectador", &"Saltador", &"Blindado", &"Acechador", &"Chatarrero", &"Invocadora", &"Sereno",
		&"Cazador", &"Carnicero", &"Electricista", &"Sepulturero", &"Torreta", &"Capullo"]

## Los que tienen una versión mini jefe, y al final los que solo existen así. Todos los tipos juntos no pueden pasar de 32: así viajan por la red.
const ELITES: Array[Type] = [Type.ARMORED, Type.BUFFER, Type.BROOD_CARRIER, Type.LEAPER, Type.BUTCHER, Type.ELECTRICIAN, Type.DIGGER]
## El resplandor de cada uno, en el mismo orden.
const ELITE_GLOWS: Array[Color] = [Color(1.0, 0.55, 0.15), Color(1.0, 0.14, 0.4), Color(1.0, 0.2, 0.12), Color(0.45, 1.0, 0.35),
		Color(1.0, 0.82, 0.72), Color(0.35, 0.8, 1.0), Color(0.62, 0.95, 0.4)]

## Cómo se llama cada uno, en el mismo orden: va escrito arriba de su barra.
const ELITE_NAMES: Array[String] = ["BLINDADO GIGANTE", "BRUJA MAYOR", "PORTADOR GIGANTE", "SALTADOR GIGANTE",
		"CARNICERO", "ELECTRICISTA", "SEPULTURERO"]

## Los comunes que a veces salen distintos: el rabioso, el coloso y el tóxico.
const VARIANTS: Array[Type] = [Type.FAST, Type.SLOW, Type.EXPLOSIVE]
## De qué color es cada uno y desde qué oleada viene, en el mismo orden.
const VARIANT_SKINS: Array[Color] = [Color(1.6, 0.62, 0.52), Color(0.5, 0.52, 0.66), Color(0.68, 1.4, 0.45)]
const VARIANT_WAVES: Array[int] = [GameConfig.RABID_MIN_WAVE, GameConfig.COLOSSUS_MIN_WAVE, GameConfig.TOXIC_MIN_WAVE]

## Brillo de un instante al recibir un golpe.
const HIT_COLOR := Color(1.5, 1.38, 1.3)
const HIT_TIME := 0.07
const CHILLED_COLOR := Color(0.62, 0.86, 1.3)
const BURNING_COLOR := Color(1.4, 0.92, 0.62)
## El violeta de los que hechizó una bruja, y su flecha.
const BUFFED_COLOR := Color(1.2, 0.68, 1.65)
const BUFF_ARROW := Color(0.93, 0.5, 1.0)
## Lo mismo con el hechizo al máximo.
const BUFFED_COLOR_MAX := Color(1.45, 0.52, 1.9)
const BUFF_ARROW_MAX := Color(1.0, 0.32, 0.92)
const BUFF_ARROW_EDGE := Color(0.16, 0.03, 0.24)
## En pleno frenesí: el color, la luz de los pies y las estelas que va dejando.
const FRENZY_COLOR := Color(1.9, 0.95, 2.3)
const BUFF_AURA := Color(0.74, 0.28, 1.0)
const FRENZY_TRAILS := 3
const FRENZY_TRAIL_GAP := 15.0
## La coraza de los que trajo la invocadora mayor.
const WARD_COLOR := Color(1.0, 0.76, 0.2)
## Cada cuánto quema el fuego, en segundos.
const BURN_TICK := 0.3
## Cuánto se le va la cabeza hacia atrás con un golpe que le saca un cuarto de la vida, y hacia adelante al morder.
const RECOIL := 9.0
const BITE := 15.0
## Lo más que se estira para pasar de un cuadro al siguiente sin que la cabeza salte.
const STEP_BEND := 14.0
## Cuánto se abren para rodear la camioneta, según lo lejos que estén.
const FLANK := 0.4
## Cuánto puede sobresalir el dibujo de un enemigo (el terremoto del Aplastador es lo más grande).
const DRAW_MARGIN := 200.0

## Parte del mundo que se ve: lo de afuera no hace falta redibujarlo.
static var view := Rect2(Vector2.ZERO, Arena.SOLO)
## Cuánto más lastima cualquier golpe a los zombis: lo cambian la noche, los eventos y los premios.
static var weakness := 1.0

var type := Type.FAST
var health := 0.0
var max_health := 0.0
var speed := 0.0
var size := 0.0
var damage := 0.0
var alive := true
## Sus dibujos.
var figure: Figure
## Dibuja algo en el piso (aura, nube, pozas), que va por debajo de todos los zombis.
var marks_ground := false
## Está en el aire: ni choca ni lo empujan.
var airborne := false
## Está clavado en el piso (las torretas y los capullos de los jefes): nada lo mueve, y cae junto con su jefe.
var is_rooted := false
## Las partículas del juego, o null.
var effects: EffectLayer

var xp := 0
var xp_rarity := XPOrb.Rarity.NORMAL
## Cuánto multiplica la experiencia por ser más fuerte que el original.
var xp_multiplier := 1.0
var is_boss := false
## Es un mini jefe.
var is_elite := false
var glow := Color.WHITE
## Su ataque propio, si tiene uno que se marca en el piso: los mini jefes y el cazador.
var attack: EliteAttack
## Está embistiendo: va mucho más rápido que lo suyo.
var rushing := false
## Un mini jefe que ya entró en la pantalla.
var was_presented := false
## Es la versión distinta de los de su tipo.
var is_variant := false
## Su color de siempre: a los efectos se les suma encima.
var skin := Color.WHITE

var blood := Color(0.5, 0.06, 0.05)

## Con qué color se tiñe: un golpe, frío, fuego o hechizo. Va en cada dibujo y no en `modulate`, que corta la pasada
## de dibujo en cada zombi que lo tenga distinto al anterior. Los jefes, que son pocos, sí usan `modulate`.
var tint := Color.WHITE

## Tiene un destello o un aumento que hay que hacer avanzar con `update_buff`.
var timers_running := false

## En la computadora de un invitado los zombis son un reflejo: se mueven con `follow` y los golpes solo se ven.
var mirrored := false
## Qué bruja lo hechizó: al morir ella se le corta.
var buff_source := 0
## Número con el que viaja por la red, de 1 a 255. Cero si todavía no tiene. De él sale por qué lado rodea: así en todas las
## computadoras camina igual.
var net_id := 0:
	set(value):
		net_id = value
		_flank = Vector2.from_angle(value * 2.4) * FLANK
## Va derecho a la camioneta más cercana y no hace otra cosa: un invitado puede adivinar por dónde va a caminar.
var is_walker := false
## Qué invocadora lo trajo, o cero.
var summoner := 0
## Salió de una tumba. En un invitado no se sabe de cuál invocadora es.
var is_summoned := false
## Qué parte de cada golpe le entra: baja mientras lleva la coraza de la invocadora mayor.
var endurance := 1.0
## Adónde va si no persigue a nadie: el marcado de las misiones. INF si es uno cualquiera.
var errand := Vector2.INF

var _damage_cooldown := 0.0
var _base_speed := 0.0
var _damage_boost := 1.0
var _speed_boost := 1.0
var _buff_timer := 0.0
var _frenzy_timer := 0.0
## Lo que le falta para terminar de salir de la tierra.
var _rise_timer := 0.0
var _flash_timer := 0.0
var _chill_timer := 0.0
var _burn_timer := 0.0
var _burn_tick := 0.0
## Daño por segundo del fuego que lleva encima.
var _burn_damage := 0.0
## Por qué lado prefiere llegar: así rodean en vez de hacer fila.
var _flank := Vector2.ZERO
## Hacia dónde mira, de 0 a 7 (ver Figure.direction_of), y cuadro de la caminata.
var _direction := 0
var _frame := 0
## Cuánto avanzó del paso, de 0 a 1.
var _step_progress := 0.0
## Cuánto está corrida la cabeza y desde qué momento (ver Lively), lo que se le suma la próxima vez que se dibuje, y qué
## cuadro mostraba.
var _bend := Vector2.ZERO
var _bend_time := 0.0
var _shove := Vector2.ZERO
var _drawn_frame := 0
## Hasta dónde puede llegar el centro sin salirse del mapa.
var _low_limit := Vector2.ZERO
var _high_limit := Vector2.ZERO


## El vivo más cercano a `point`, sin contar los de `excluded`. Null si no hay ninguno a esa distancia.
static func closest(enemies: Array[Enemy], point: Vector2, reach: float, excluded: Array[Enemy]) -> Enemy:
	var best: Enemy = null
	var best_distance := reach * reach
	for enemy in enemies:
		var distance := point.distance_squared_to(enemy.get_position())
		if distance < best_distance and enemy.alive and enemy not in excluded:
			best = enemy
			best_distance = distance
	return best


## `scales` multiplica la vida (x), la velocidad (y) y el daño (z).
func _spawn(corner: Vector2, scales: Vector3) -> void:
	_low_limit = Vector2(size, size) / 2.0
	_high_limit = Arena.size - _low_limit
	position = clamped_to_world(corner + _low_limit)
	max_health *= scales.x
	health = max_health
	speed *= scales.y
	_base_speed = speed
	damage *= scales.z
	xp_multiplier = (scales.x + scales.y + scales.z) / 3.0
	# Que no caminen todos al mismo compás
	_step_progress = fposmod(corner.x * 0.37 + corner.y * 0.23, 1.0)
	_flank = Vector2.from_angle(corner.x * 1.7 + corner.y * 2.9) * FLANK
	material = Lively.material
	# Aparece brotando del piso
	_shove.y = Lively.LIMIT.y


func step(delta: float, player_position: Vector2) -> void:
	if not alive:
		return
	# Corre cien veces por cuadro: acá cada llamada a otra función se nota. Y `position` se busca por su nombre
	# cada vez: get_position() y set_position() hacen lo mismo en la mitad de tiempo
	if _damage_cooldown > 0.0:
		_damage_cooldown -= delta
	var here := get_position()
	var way := player_position - here
	var distance := way.length()
	if distance > 1.0:
		var advance := speed * delta
		way += _flank * distance
		set_position((here + way.limit_length(advance)).clamp(_low_limit, _high_limit))
		# Lo mismo que hace _animate_walk, que solo hace falta cuando cambia el cuadro
		var progress := _step_progress + advance / figure.stride
		if int(progress * Figure.FRAMES) == _frame:
			_step_progress = progress
		else:
			_animate_walk(way, advance)


## Hacia dónde camina desde `from` si persigue a la camioneta que está en `prey`.
func heading(from: Vector2, prey: Vector2) -> Vector2:
	var way := prey - from
	return (way + _flank * way.length()).normalized()


func take_damage(amount: float) -> void:
	if not mirrored:
		health -= amount * weakness * endurance
	if _flash_timer <= 0.0:
		_set_tint(skin * HIT_COLOR)
		_shove -= _ahead() * minf(1.0, amount / max_health * 4.0) * RECOIL
	_flash_timer = HIT_TIME
	timers_running = true
	if health <= 0.0:
		health = 0.0
		_die()
	queue_redraw()


## Lo convierte en mini jefe. Se usa apenas nace.
func promote() -> void:
	is_elite = true
	glow = ELITE_GLOWS[ELITES.find(type)]
	toughen(GameConfig.ELITE_HEALTH, GameConfig.ELITE_SPEED)
	damage *= GameConfig.ELITE_DAMAGE
	xp = roundi(xp * GameConfig.ELITE_XP)
	xp_rarity = XPOrb.Rarity.UNIQUE
	_resize(GameConfig.ELITE_SIZE)


## Lo convierte en la versión distinta de su tipo. Se usa apenas nace.
func mutate() -> void:
	is_variant = true
	skin = VARIANT_SKINS[VARIANTS.find(type)]
	tint = skin
	xp = roundi(xp * GameConfig.VARIANT_XP)
	match type:
		Type.FAST:
			toughen(GameConfig.RABID_HEALTH, GameConfig.RABID_SPEED)
			_resize(GameConfig.RABID_SIZE)
		Type.SLOW:
			toughen(GameConfig.COLOSSUS_HEALTH, 1.0)
			_resize(GameConfig.COLOSSUS_SIZE)
		Type.EXPLOSIVE:
			blood = Color(0.3, 0.5, 0.05)
			_resize(GameConfig.TOXIC_SIZE)


func _resize(factor: float) -> void:
	size *= factor
	scale = Vector2.ONE * factor
	_low_limit = Vector2(size, size) / 2.0
	_high_limit = Arena.size - _low_limit


## Más vida y más velocidad que los de su tipo. Se usa apenas nace.
func toughen(health_factor: float, speed_factor: float) -> void:
	max_health *= health_factor
	health = max_health
	_base_speed *= speed_factor
	_refresh_speed()


## Un golpe que viaja en la dirección `way`. Devuelve si llegó al cuerpo: un escudo lo puede frenar,
## salvo que lo atraviese (`pierces`).
func hit_from(amount: float, _way: Vector2, _pierces := false) -> bool:
	take_damage(amount)
	return true


func apply_buff(speed_bonus: float, damage_bonus: float, duration: float) -> void:
	# La bruja lo renueva varias veces por segundo: si ya lo tenía, solo dura más
	if _buff_timer > 0.0 and _speed_boost == 1.0 + speed_bonus and _damage_boost == 1.0 + damage_bonus:
		_buff_timer = maxf(_buff_timer, duration)
		return
	_speed_boost = 1.0 + speed_bonus
	_refresh_speed()
	_damage_boost = 1.0 + damage_bonus
	if _buff_timer <= 0.0:
		queue_redraw()
	_buff_timer = duration
	timers_running = true
	_refresh_color()


func end_buff() -> void:
	_buff_timer = 0.0
	_frenzy_timer = 0.0
	_speed_boost = 1.0
	_damage_boost = 1.0
	_refresh_speed()
	_refresh_color()
	queue_redraw()


## Lo alcanzó la onda de una bruja: corre como loco un momento, dejando una estela.
func enrage(duration: float) -> void:
	_frenzy_timer = duration
	timers_running = true
	_refresh_speed()
	_refresh_color()
	queue_redraw()


func is_frenzied() -> bool:
	return _frenzy_timer > 0.0


## Se cortó la magia de la bruja que lo ayudaba: queda atontado un rato.
func stagger() -> void:
	if not is_boss:
		chill(GameConfig.WITCH_BACKLASH)


## Sale de la tierra: crece desde el piso, y hasta terminar no camina ni lastima.
func emerge() -> void:
	is_summoned = true
	_rise_timer = GameConfig.SUMMONER_RISE
	_damage_cooldown = GameConfig.SUMMONER_RISE
	timers_running = true
	_grow_out()
	_refresh_speed()


func _grow_out() -> void:
	var left := maxf(0.0, _rise_timer / GameConfig.SUMMONER_RISE)
	scale.y = scale.x * (1.0 - left * left * 0.9)


## La coraza dorada: mientras viva la invocadora mayor, los golpes le entran en parte.
func ward() -> void:
	endurance = GameConfig.GREAT_SUMMONER_WARD


func break_ward() -> void:
	endurance = 1.0
	stagger()
	queue_redraw()


func is_warded() -> bool:
	return endurance < 1.0


## Lo hace más lento un rato. A los jefes, la mitad.
func chill(duration: float) -> void:
	_chill_timer = maxf(_chill_timer, duration)
	timers_running = true
	_refresh_speed()
	_refresh_color()


## Lo prende fuego: sigue perdiendo vida aunque ya no lo toque la llama.
func ignite(damage_per_second: float, duration: float) -> void:
	_burn_damage = maxf(_burn_damage, damage_per_second) if _burn_timer > 0.0 else damage_per_second
	_burn_timer = duration
	timers_running = true
	_refresh_color()


## Empujón de un golpe. Los jefes no se mueven.
func push(way: Vector2) -> void:
	if not is_boss and not mirrored and not is_rooted:
		position = clamped_to_world(position + (way * 0.3 if is_elite else way))


func update_buff(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_refresh_color()
	if _buff_timer > 0.0:
		_buff_timer -= delta
		if _buff_timer <= 0.0:
			end_buff()
	if _frenzy_timer > 0.0:
		_frenzy_timer -= delta
		if _frenzy_timer <= 0.0:
			_refresh_speed()
			_refresh_color()
			queue_redraw()
	if _rise_timer > 0.0:
		_rise_timer -= delta
		_grow_out()
		if _rise_timer <= 0.0:
			_refresh_speed()
	if _chill_timer > 0.0:
		_chill_timer -= delta
		if _chill_timer <= 0.0:
			_refresh_speed()
			_refresh_color()
	if _burn_timer > 0.0 and alive:
		_burn(delta)
	timers_running = _flash_timer > 0.0 or _buff_timer > 0.0 or _chill_timer > 0.0 or (_burn_timer > 0.0 and alive) \
			or _frenzy_timer > 0.0 or _rise_timer > 0.0


func _burn(delta: float) -> void:
	_burn_timer -= delta
	_burn_tick += delta
	if _burn_tick >= BURN_TICK:
		_burn_tick = 0.0
		if effects != null and view.has_point(position):
			effects.small_fire(position, size)
		take_damage(_burn_damage * BURN_TICK)
	elif _burn_timer <= 0.0:
		_refresh_color()


func _refresh_speed() -> void:
	var cold := 1.0
	if _chill_timer > 0.0:
		cold = lerpf(1.0, GameConfig.CHILLED_SPEED, 0.5 if is_boss else 1.0)
	speed = _base_speed * _speed_boost * cold
	if _frenzy_timer > 0.0:
		speed *= GameConfig.BUFFER_FRENZY_SPEED
	if _rise_timer > 0.0:
		speed = 0.0


func _refresh_color() -> void:
	if _flash_timer <= 0.0:
		_set_tint(skin * (BURNING_COLOR if _burn_timer > 0.0 else CHILLED_COLOR if _chill_timer > 0.0 \
				else FRENZY_COLOR if _frenzy_timer > 0.0 else BUFFED_COLOR.lerp(BUFFED_COLOR_MAX, _buff_power()) if _buff_timer > 0.0 else Color.WHITE))


## Qué tan fuerte es el hechizo que lleva, de 0 (el de la primera bruja) a 1.
func _buff_power() -> float:
	return clampf(((_speed_boost - 1.0) / GameConfig.BUFFER_SPEED_BONUS - 1.0) / (GameConfig.BUFFER_GROWTH_MAX - 1.0), 0.0, 1.0)


func _set_tint(color: Color) -> void:
	if is_boss:
		modulate = color
	elif color != tint:
		tint = color
		queue_redraw()


## Daño de un ataque con el aumento de la bruja.
func boosted(attack_damage: float) -> float:
	return attack_damage * _damage_boost


func contact_damage() -> float:
	return boosted(damage)


func is_chilled() -> bool:
	return _chill_timer > 0.0


func is_buffed() -> bool:
	return _buff_timer > 0.0


## Cuánto le queda del hechizo de una bruja (segundos).
func buff_left() -> float:
	return _buff_timer


func is_burning() -> bool:
	return _burn_timer > 0.0


## Se tira a morder: la cabeza va para adelante y vuelve.
func bite() -> void:
	_shove += _ahead() * BITE
	queue_redraw()


## En un invitado llegó a una camioneta: muerde cada tanto, como en el anfitrión. Es solo para verlo.
func mirror_bite() -> void:
	if can_damage():
		reset_damage_cooldown()
		bite()


## Hacia dónde está mirando, visto desde arriba y de costado.
func _ahead() -> Vector2:
	return Vector2(0, 0.6).rotated(_direction * -Figure.EIGHTH) * Vector2(1.6, 1.0)


func can_damage() -> bool:
	return _damage_cooldown <= 0.0


func reset_damage_cooldown() -> void:
	_damage_cooldown = GameConfig.BOSS_DAMAGE_COOLDOWN if is_boss else GameConfig.ENEMY_DAMAGE_COOLDOWN


## Un enemigo muerto puede quedarse un momento (el portador revienta, el infectador explota).
func can_be_removed() -> bool:
	return not alive


func clamped_to_world(point: Vector2) -> Vector2:
	return point.clamp(_low_limit, _high_limit)


## Lo que dibuja en el piso; `item` es el administrador, que está debajo de todos.
func draw_ground(item: CanvasItem) -> void:
	if attack != null:
		attack.draw_ground(item)


## Mueve las piernas según lo que avanzó. Solo redibuja cuando cambia el cuadro y si está a la vista.
func _animate_walk(way: Vector2, distance: float) -> void:
	_step_progress = fposmod(_step_progress + distance / figure.stride, 1.0)
	var frame := int(_step_progress * Figure.FRAMES) % Figure.FRAMES
	# Gira al dar el paso: calcular la dirección en todos los cuadros era lo más caro de mover un zombi
	if frame == _frame and distance != 0.0:
		return
	var direction := Figure.direction_of(way, _direction)
	if frame != _frame or direction != _direction:
		_frame = frame
		_direction = direction
		if view.has_point(get_position()):
			queue_redraw()


## Hace avanzar el reflejo hacia `target`, donde está según el anfitrión. `blend` es qué parte de lo que falta recorre.
func follow(delta: float, target: Vector2, blend: float) -> void:
	if attack != null and alive:
		attack.advance(delta)
	if _damage_cooldown > 0.0:
		_damage_cooldown -= delta
	var here := get_position()
	var way := target - here
	set_position(here + way * blend)
	if alive:
		var advance := way.length() * blend
		var progress := _step_progress + advance / figure.stride
		if int(progress * Figure.FRAMES) == _frame:
			_step_progress = progress
		else:
			_animate_walk(_facing(way), advance)


## Hacia dónde mira un reflejo que se mueve hacia `way`.
func _facing(way: Vector2) -> Vector2:
	return way


func _die() -> void:
	alive = false


## Queda cayendo donde murió, para atrás.
func leave_body(fallen: Fallen) -> void:
	var side := -signf(_ahead().x) if _direction & 3 != 0 else (1.0 if _frame < 3 else -1.0)
	fallen.add(figure, position, scale.x, _direction * Figure.FRAMES + _frame, side, skin)


func _cool_down(delta: float) -> void:
	if _damage_cooldown > 0.0:
		_damage_cooldown -= delta


func _clamp_to_world() -> void:
	set_position(get_position().clamp(_low_limit, _high_limit))


func _draw() -> void:
	_draw_figure()
	_draw_health_bar()


func _draw_figure(color := Color.WHITE) -> void:
	if is_elite:
		_draw_glow()
	if _buff_timer > 0.0:
		_draw_spell()
	figure.draw_shadow(self)
	figure.draw(self, _direction, _frame, Vector2.ZERO, _lively(color * tint))


## Le agrega al color de su dibujo cuánto está corrida la cabeza: lo que quedaba, más el salto entre los dos cuadros.
## Una sola vez por `_draw`.
func _lively(color: Color) -> Color:
	_bend = _bend * Lively.swing(_bend_time) + _shove
	_bend.y += clampf(figure.tops[_drawn_frame] - figure.tops[_frame], -STEP_BEND, STEP_BEND)
	_bend_time = Lively.clock
	_shove = Vector2.ZERO
	_drawn_frame = _frame
	color.a = Lively.pack(_bend)
	return color


## Como los de DrawUtil, pero teñidos. Sin el color de su piel: la barra y la flecha son iguales en todos.
func _rect(area: Rect2, color: Color) -> void:
	draw_texture_rect_region(Atlas.TEXTURE, area, Atlas.WHITE, color * tint / skin)


func _oval(area: Rect2, color: Color) -> void:
	DrawUtil.oval(self, area, color * tint)


## Un resplandor a los pies, con picos que giran a cada paso.
func _draw_glow() -> void:
	var radius := size / scale.x * 0.95
	# El aro: un disco de su color y otro oscuro encima
	var ring := Vector2(radius, radius * 0.62) * 1.5
	_oval(Rect2(Vector2(0, figure.feet) - ring, ring * 2.0), Color(glow, 0.75))
	ring -= Vector2(4.0, 3.2)
	_oval(Rect2(Vector2(0, figure.feet) - ring, ring * 2.0), Color(0.06, 0.05, 0.06, 0.6))
	for i in 3:
		_oval(Rect2(-radius * (1.0 + i * 0.22), figure.feet - radius * 0.62 * (1.0 + i * 0.22), radius * 2.0 * (1.0 + i * 0.22),
				radius * 1.24 * (1.0 + i * 0.22)), Color(glow, 0.2 - i * 0.05))
	for i in 8:
		var way := Vector2.from_angle(i * TAU / 8.0 + _frame * TAU / 48.0) * Vector2(1.0, 0.62)
		DrawUtil.disc(self, Vector2(0, figure.feet) + way * radius * 1.35, 3.0, Color(glow, 0.85) * tint)


## Está hechizado: una luz violeta a los pies y, en pleno frenesí, las estelas de su propia figura que va dejando atrás.
func _draw_spell() -> void:
	var is_mad := _frenzy_timer > 0.0
	var width := size / scale.x * (1.05 if is_mad else 0.85)
	DrawUtil.oval(self, Rect2(-width, figure.feet - width * 0.55, width * 2.0, width * 1.1), Color(BUFF_AURA, 0.6 if is_mad else 0.45))
	width *= 0.66
	DrawUtil.oval(self, Rect2(-width, figure.feet - width * 0.55, width * 2.0, width * 1.1), Color(BUFF_ARROW, 0.95 if is_mad else 0.6))
	if not is_mad:
		return
	var turn := _direction * Figure.EIGHTH
	var back := Vector2(-sin(turn), -cos(turn)) * FRENZY_TRAIL_GAP
	for i in FRENZY_TRAILS:
		figure.draw(self, _direction, _frame, back * (FRENZY_TRAILS - i), Color(2.6, 0.9, 4.0, 0.22 + i * 0.16))


## La coraza dorada: una burbuja de runas que lo envuelve.
func _draw_ward() -> void:
	var half := Vector2(size / scale.x * 0.95, (figure.feet - figure.head) * 0.62)
	var area := Rect2(Vector2(0, (figure.feet + figure.head) / 2.0) - half, half * 2.0)
	DrawUtil.oval(self, area, Color(WARD_COLOR, 0.15))
	DrawUtil.sprite(self, Atlas.RUNES, area, Color(WARD_COLOR, 0.8))


## Lo que va sobre la cabeza: la barra, si está lastimado o es un mini jefe, y la flecha, si lo hechizó una bruja.
func _draw_health_bar() -> void:
	if endurance < 1.0:
		_draw_ward()
	if _buff_timer > 0.0:
		_draw_buff_arrow(figure.head - (38.0 if is_elite else 18.0))
	if health >= max_health and not is_elite:
		return
	var ratio := health / max_health
	var color := Color(0, 1, 0)
	if ratio <= 0.25:
		color = Color(1, 0, 0)
	elif ratio <= 0.5:
		color = Color(1, 1, 0)
	# El dibujo ya viene agrandado
	var width := size / scale.x
	var corner := Vector2(-width / 2.0, figure.head - 8.0)
	if is_elite:
		# Más ancha y con un borde de su color
		width += 10.0
		corner.x -= 5.0
		_rect(Rect2(corner, Vector2(width, 4)).grow(2.0), glow)
		var baseline := corner.y - (16.0 if type == Type.ARMORED else 6.0)
		DrawUtil.text_centered(self, Fonts.plate, 0.7, baseline + 0.7, ELITE_NAMES[ELITES.find(type)], 10, Color(0, 0, 0, 0.85))
		DrawUtil.text_centered(self, Fonts.plate, 0.0, baseline, ELITE_NAMES[ELITES.find(type)], 10, glow.lightened(0.35))
	_rect(Rect2(corner, Vector2(width, 4)), Color.from_rgba8(64, 64, 64))
	_rect(Rect2(corner, Vector2(width * ratio, 4)), color)


## Barra de los jefes, siempre visible, con el nombre arriba. `top` y `label_y` son alturas locales.
func _draw_boss_bar(top: float, label_y: float, bar_color: Color, label: String, label_color: Color) -> void:
	var bar := Rect2(-size / 2.0 - 10.0, top, size + 20.0, 8.0)
	draw_rect(bar, Color.from_rgba8(40, 40, 40))
	draw_rect(Rect2(bar.position + Vector2.ONE, Vector2((bar.size.x - 2.0) * health / max_health, 6.0)), bar_color)
	draw_rect(bar, Color.from_rgba8(218, 165, 32), false, 2.0)
	DrawUtil.text_centered(self, Fonts.bold, 0.0, label_y, label, 12, label_color)
	if _buff_timer > 0.0:
		_draw_buff_arrow(label_y - 16.0)


## Flecha hacia arriba: está más rápido y más fuerte. Sube y baja con los pasos, y crece con la fuerza del hechizo y en el frenesí.
func _draw_buff_arrow(bottom: float) -> void:
	bottom -= _frame % 3 * 1.5
	var power := _buff_power()
	# Chica, que no tape a la horda: crece de golpe en pleno frenesí
	var growth := (1.0 if _frenzy_timer > 0.0 else 0.62) + power * 0.3
	for i in 2:
		var color := BUFF_ARROW_EDGE if i == 0 else BUFF_ARROW.lerp(BUFF_ARROW_MAX, power)
		var edge := 2.0 - i * 2.0
		_rect(Rect2(-3.0 * growth - edge, bottom - 8.0 * growth - edge, 6.0 * growth + edge * 2.0, 8.0 * growth + edge * 2.0), color)
		for row in 4:
			var half := (9.0 - row * 2.5) * growth + edge
			_rect(Rect2(-half, bottom - (10.0 + row * 3.0) * growth - edge, half * 2.0, 3.0 * growth + edge * 2.0), color)
