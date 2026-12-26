class_name Enemy
extends Node2D
## Base de todos los enemigos: vida, movimiento, daño por contacto y aumentos.
##
## `position` es el centro. Cada tipo carga sus valores en `_init` y llama a `_spawn`.

## El enemigo daña a la camioneta a distancia (explosión, terremoto, nube tóxica).
signal hurt_player(damage: float)

enum Type { FAST, SLOW, EXPLOSIVE, SPITTER, BUFFER, BROOD_CARRIER, BOSS_BRUISER, BOSS_INFECTOR }

const SPRITE_SCALE := 3.0
## Cuánto puede sobresalir el dibujo de un enemigo (el aura del potenciador es lo más grande).
const DRAW_MARGIN := 200.0

## Parte del mundo que se ve: lo de afuera no hace falta redibujarlo.
static var view := Rect2(0, 0, GameConfig.WORLD_WIDTH, GameConfig.WORLD_HEIGHT)

var type := Type.FAST
var health := 0.0
var max_health := 0.0
var speed := 0.0
var size := 0.0
var damage := 0.0
var alive := true
## Lugar de su imagen en el atlas.
var sprite: Rect2

var xp := 0
var xp_rarity := XPOrb.Rarity.NORMAL
## Cuánto multiplica la experiencia por ser más fuerte que el original.
var xp_multiplier := 1.0
var is_boss := false

## Hacia dónde mira (0 = arriba).
var facing := 0.0
var moving := false
var animation_time := 0.0

var _damage_cooldown := 0.0
var _base_speed := 0.0
var _damage_boost := 1.0
var _buff_timer := 0.0


## `scales` multiplica la vida (x), la velocidad (y) y el daño (z).
func _spawn(corner: Vector2, scales: Vector3) -> void:
	position = corner + Vector2(size, size) / 2.0
	max_health *= scales.x
	health = max_health
	speed *= scales.y
	_base_speed = speed
	damage *= scales.z
	xp_multiplier = (scales.x + scales.y + scales.z) / 3.0


func step(delta: float, player_position: Vector2) -> void:
	if not alive:
		return
	_cool_down(delta)
	var before := position
	_move_towards(player_position, delta)
	_update_animation(delta, before, player_position)
	_clamp_to_world()


func take_damage(amount: float) -> void:
	health -= amount
	if health <= 0.0:
		health = 0.0
		_die()
	queue_redraw()


func apply_buff(speed_bonus: float, damage_bonus: float, duration: float) -> void:
	speed = _base_speed * (1.0 + speed_bonus)
	_damage_boost = 1.0 + damage_bonus
	_buff_timer = duration


func update_buff(delta: float) -> void:
	if _buff_timer <= 0.0:
		return
	_buff_timer -= delta
	if _buff_timer <= 0.0:
		speed = _base_speed
		_damage_boost = 1.0


## Daño de un ataque con el aumento del potenciador.
func boosted(attack_damage: float) -> float:
	return attack_damage * _damage_boost


func contact_damage() -> float:
	return boosted(damage)


func can_damage() -> bool:
	return _damage_cooldown <= 0.0


func reset_damage_cooldown() -> void:
	_damage_cooldown = GameConfig.BOSS_DAMAGE_COOLDOWN if is_boss else GameConfig.ENEMY_DAMAGE_COOLDOWN


## Un enemigo muerto puede quedarse un momento (el portador revienta, el infectador explota).
func can_be_removed() -> bool:
	return not alive


func clamped_to_world(point: Vector2) -> Vector2:
	var half := Vector2(size, size) / 2.0
	return point.clamp(half, Vector2(GameConfig.WORLD_WIDTH, GameConfig.WORLD_HEIGHT) - half)


func _redraw_if_seen() -> void:
	if view.has_point(position):
		queue_redraw()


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


func _update_animation(delta: float, before: Vector2, player_position: Vector2) -> void:
	_face(player_position)
	var was_moving := moving
	moving = not position.is_equal_approx(before)
	animation_time = animation_time + delta if moving == was_moving else 0.0


func _face(player_position: Vector2) -> void:
	if player_position != position:
		facing = Vector2.UP.angle_to(player_position - position)


func _draw() -> void:
	_draw_sprite()
	_draw_health_bar()


func _draw_sprite() -> void:
	var side := size * SPRITE_SCALE
	DrawUtil.sprite(self, sprite, Rect2(-side / 2.0, -side / 2.0, side, side))


## Dibuja un cuadro de una tira de cuadros iguales, girado hacia donde mira el enemigo.
func _draw_frame(texture: Texture2D, sheet: Rect2, frame_count: int, frame: int, side: float) -> void:
	var frame_size := Vector2(sheet.size.x / frame_count, sheet.size.y)
	draw_set_transform(Vector2.ZERO, facing)
	draw_texture_rect_region(texture, Rect2(-side / 2.0, -side / 2.0, side, side),
			Rect2(sheet.position + Vector2(frame_size.x * frame, 0.0), frame_size))
	draw_set_transform(Vector2.ZERO)


func _draw_health_bar() -> void:
	if health >= max_health:
		return
	var ratio := health / max_health
	var color := Color(0, 1, 0)
	if ratio <= 0.25:
		color = Color(1, 0, 0)
	elif ratio <= 0.5:
		color = Color(1, 1, 0)
	var corner := Vector2(-size / 2.0, -size / 2.0 - 8.0)
	DrawUtil.rect(self, Rect2(corner, Vector2(size, 4)), Color.from_rgba8(64, 64, 64))
	DrawUtil.rect(self, Rect2(corner, Vector2(size * ratio, 4)), color)


## Barra de los jefes, siempre visible, con el nombre arriba. `top` y `label_y` son alturas locales.
func _draw_boss_bar(top: float, label_y: float, bar_color: Color, label: String, label_color: Color) -> void:
	var bar := Rect2(-size / 2.0 - 10.0, top, size + 20.0, 8.0)
	draw_rect(bar, Color.from_rgba8(40, 40, 40))
	draw_rect(Rect2(bar.position + Vector2.ONE, Vector2((bar.size.x - 2.0) * health / max_health, 6.0)), bar_color)
	draw_rect(bar, Color.from_rgba8(218, 165, 32), false, 2.0)
	DrawUtil.text_centered(self, Fonts.bold, 0.0, label_y, label, 12, label_color)
