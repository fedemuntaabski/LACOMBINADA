class_name Enemy
extends Node2D
## Base de todos los enemigos: vida, movimiento, daño por contacto y aumentos.
##
## `position` es el centro. Cada tipo carga sus valores en `_init` y llama a `_spawn`.

enum Type { FAST, SLOW, EXPLOSIVE, SPITTER, BUFFER, BROOD_CARRIER, BOSS_BRUISER, BOSS_INFECTOR, LEAPER, ARMORED, BOSS_STALKER, BOSS_SCRAPPER }

## En el orden de Type.
const NAMES: Array[StringName] = [&"Rápido", &"Lento", &"Explosivo", &"Escupidor", &"Potenciador", &"Portador", &"Aplastador", &"Infectador", &"Saltador", &"Blindado", &"Acechador", &"Chatarrero"]

## Brillo de un instante al recibir un golpe.
const HIT_COLOR := Color(1.5, 1.38, 1.3)
const HIT_TIME := 0.07
const CHILLED_COLOR := Color(0.62, 0.86, 1.3)
const BURNING_COLOR := Color(1.4, 0.92, 0.62)
## Cada cuánto quema el fuego, en segundos.
const BURN_TICK := 0.3
## Cuánto se abren para rodear la camioneta, según lo lejos que estén.
const FLANK := 0.4
## Cuánto puede sobresalir el dibujo de un enemigo (el terremoto del Aplastador es lo más grande).
const DRAW_MARGIN := 200.0

## Parte del mundo que se ve: lo de afuera no hace falta redibujarlo.
static var view := Rect2(Vector2.ZERO, Arena.SOLO)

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
## Las partículas del juego, o null.
var effects: EffectLayer

var xp := 0
var xp_rarity := XPOrb.Rarity.NORMAL
## Cuánto multiplica la experiencia por ser más fuerte que el original.
var xp_multiplier := 1.0
var is_boss := false

var blood := Color(0.5, 0.06, 0.05)

## Tiene un destello o un aumento que hay que hacer avanzar con `update_buff`.
var timers_running := false

## En la computadora de un invitado los zombis son un reflejo: se mueven con `follow` y los golpes solo se ven.
var mirrored := false
## Número con el que viaja por la red, de 1 a 255. Cero si todavía no tiene.
var net_id := 0

var _damage_cooldown := 0.0
var _base_speed := 0.0
var _damage_boost := 1.0
var _speed_boost := 1.0
var _buff_timer := 0.0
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
## Hasta dónde puede llegar el centro sin salirse del mapa.
var _low_limit := Vector2.ZERO
var _high_limit := Vector2.ZERO


## El vivo más cercano a `point`, sin contar los de `excluded`. Null si no hay ninguno a esa distancia.
static func closest(enemies: Array[Enemy], point: Vector2, reach: float, excluded: Array[Enemy]) -> Enemy:
	var best: Enemy = null
	var best_distance := reach * reach
	for enemy in enemies:
		var distance := point.distance_squared_to(enemy.position)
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


func step(delta: float, player_position: Vector2) -> void:
	if not alive:
		return
	# Corre cien veces por cuadro: acá cada llamada a otra función se nota
	if _damage_cooldown > 0.0:
		_damage_cooldown -= delta
	var way := player_position - position
	var distance := way.length()
	if distance > 1.0:
		way += _flank * distance
		position = (position + way.limit_length(speed * delta)).clamp(_low_limit, _high_limit)
		_animate_walk(way, speed * delta)


func take_damage(amount: float) -> void:
	if not mirrored:
		health -= amount
	if _flash_timer <= 0.0:
		modulate = HIT_COLOR
	_flash_timer = HIT_TIME
	timers_running = true
	if health <= 0.0:
		health = 0.0
		_die()
	queue_redraw()


func apply_buff(speed_bonus: float, damage_bonus: float, duration: float) -> void:
	_speed_boost = 1.0 + speed_bonus
	_refresh_speed()
	_damage_boost = 1.0 + damage_bonus
	_buff_timer = duration
	timers_running = true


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
	if not is_boss and not mirrored:
		position = clamped_to_world(position + way)


func update_buff(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_refresh_color()
	if _buff_timer > 0.0:
		_buff_timer -= delta
		if _buff_timer <= 0.0:
			_speed_boost = 1.0
			_damage_boost = 1.0
			_refresh_speed()
	if _chill_timer > 0.0:
		_chill_timer -= delta
		if _chill_timer <= 0.0:
			_refresh_speed()
			_refresh_color()
	if _burn_timer > 0.0 and alive:
		_burn(delta)
	timers_running = _flash_timer > 0.0 or _buff_timer > 0.0 or _chill_timer > 0.0 or (_burn_timer > 0.0 and alive)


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


func _refresh_color() -> void:
	if _flash_timer <= 0.0:
		modulate = BURNING_COLOR if _burn_timer > 0.0 else CHILLED_COLOR if _chill_timer > 0.0 else Color.WHITE


## Daño de un ataque con el aumento del potenciador.
func boosted(attack_damage: float) -> float:
	return attack_damage * _damage_boost


func contact_damage() -> float:
	return boosted(damage)


func is_chilled() -> bool:
	return _chill_timer > 0.0


func is_burning() -> bool:
	return _burn_timer > 0.0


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
func draw_ground(_item: CanvasItem) -> void:
	pass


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
		if view.has_point(position):
			queue_redraw()


## Hace avanzar el reflejo hacia `target`, donde está según el anfitrión. `blend` es qué parte de lo que falta recorre.
func follow(_delta: float, target: Vector2, blend: float) -> void:
	var way := target - position
	position += way * blend
	if alive:
		_animate_walk(_facing(way), way.length() * blend)


## Hacia dónde mira un reflejo que se mueve hacia `way`.
func _facing(way: Vector2) -> Vector2:
	return way


func _die() -> void:
	alive = false


func _cool_down(delta: float) -> void:
	if _damage_cooldown > 0.0:
		_damage_cooldown -= delta


func _move_towards(target: Vector2, delta: float) -> void:
	if position.distance_to(target) > 1.0:
		position += position.direction_to(target) * speed * delta


func _clamp_to_world() -> void:
	position = clamped_to_world(position)


func _draw() -> void:
	_draw_figure()
	_draw_health_bar()


func _draw_figure(color := Color.WHITE) -> void:
	figure.draw_shadow(self)
	figure.draw(self, _direction, _frame, Vector2.ZERO, color)


func _draw_health_bar() -> void:
	if health >= max_health:
		return
	var ratio := health / max_health
	var color := Color(0, 1, 0)
	if ratio <= 0.25:
		color = Color(1, 0, 0)
	elif ratio <= 0.5:
		color = Color(1, 1, 0)
	var corner := Vector2(-size / 2.0, figure.head - 8.0)
	DrawUtil.rect(self, Rect2(corner, Vector2(size, 4)), Color.from_rgba8(64, 64, 64))
	DrawUtil.rect(self, Rect2(corner, Vector2(size * ratio, 4)), color)


## Barra de los jefes, siempre visible, con el nombre arriba. `top` y `label_y` son alturas locales.
func _draw_boss_bar(top: float, label_y: float, bar_color: Color, label: String, label_color: Color) -> void:
	var bar := Rect2(-size / 2.0 - 10.0, top, size + 20.0, 8.0)
	draw_rect(bar, Color.from_rgba8(40, 40, 40))
	draw_rect(Rect2(bar.position + Vector2.ONE, Vector2((bar.size.x - 2.0) * health / max_health, 6.0)), bar_color)
	draw_rect(bar, Color.from_rgba8(218, 165, 32), false, 2.0)
	DrawUtil.text_centered(self, Fonts.bold, 0.0, label_y, label, 12, label_color)
