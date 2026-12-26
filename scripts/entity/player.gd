class_name Player
extends Node2D
## La camioneta: movimiento, vida, combustible y experiencia.
##
## `position` es el centro y `rotation` la dirección en la que mira (0 = arriba).

signal leveled_up(new_level: int)

const FONT := preload("res://assets/fonts/Arimo-Regular.ttf")
const SPRITE_SIZE := GameConfig.PLAYER_SIZE * 4.5
const HALF_HITBOX := Vector2(GameConfig.PLAYER_WIDTH, GameConfig.PLAYER_HEIGHT) / 2.0
const HALF_SIZE := GameConfig.PLAYER_SIZE / 2.0

var health := GameConfig.PLAYER_INITIAL_HEALTH
var max_health := GameConfig.PLAYER_MAX_HEALTH
var fuel := GameConfig.PLAYER_INITIAL_FUEL
var max_fuel := GameConfig.PLAYER_MAX_FUEL
var speed := GameConfig.PLAYER_SPEED
var god_mode := false
var alive := true

var level := 1
var current_xp := 0
var xp_to_next_level := GameConfig.XP_BASE_TO_LEVEL_UP

var _velocity := Vector2.ZERO


## `direction` tiene -1, 0 o 1 en cada eje. Sin combustible va más lento.
func set_movement(direction: Vector2) -> void:
	var effective_speed := speed
	if fuel <= 0.0:
		effective_speed *= 1.0 - GameConfig.NO_FUEL_SPEED_PENALTY
	_velocity = direction.normalized() * effective_speed


func step(delta: float) -> void:
	if not alive or _velocity == Vector2.ZERO:
		return
	fuel = maxf(fuel - GameConfig.FUEL_CONSUMPTION_RATE * delta, 0.0)
	rotation = Vector2.UP.angle_to(_velocity)
	var limit := Vector2(GameConfig.WORLD_WIDTH - GameConfig.PLAYER_WIDTH,
			GameConfig.WORLD_HEIGHT - GameConfig.PLAYER_HEIGHT)
	var corner := Vector2(HALF_SIZE, HALF_SIZE)
	position = (position + _velocity * delta).clamp(corner, limit + corner)
	queue_redraw()


func has_fuel() -> bool:
	return fuel > 0.0


func add_fuel(amount: float) -> void:
	fuel = minf(fuel + amount, max_fuel)
	queue_redraw()


func heal(amount: float) -> void:
	health = minf(health + amount, max_health)


func damage(amount: float) -> void:
	if god_mode:
		return
	health = maxf(health - amount, 0.0)
	if health <= 0.0:
		alive = false


func add_xp(amount: int) -> void:
	current_xp += amount
	while current_xp >= xp_to_next_level:
		_level_up()


func xp_progress() -> float:
	return current_xp / float(xp_to_next_level)


func upgrade_max_health(amount: float) -> void:
	max_health += amount
	heal(amount)


func upgrade_speed(amount: float) -> void:
	speed += amount


func contains_point(point: Vector2) -> bool:
	var local := _to_hitbox(point).abs()
	return local.x < HALF_HITBOX.x and local.y < HALF_HITBOX.y


func collides_with_circle(center: Vector2, radius: float) -> bool:
	# La mayoría está lejos: con esto no hace falta la cuenta completa
	if position.distance_squared_to(center) > (HALF_HITBOX.length() + radius) ** 2:
		return false
	return contains_point(center) or _closest_border_point(center).distance_to(_to_hitbox(center)) <= radius


## Cuánto hay que mover un círculo que toca la camioneta para separarlo.
func push_vector(center: Vector2, radius: float) -> Vector2:
	var local := _to_hitbox(center)
	var away := local - _closest_border_point(center)
	var distance := away.length()
	var overlap := radius - distance
	var push := Vector2.ZERO
	if overlap > 0.0 and distance > 0.001:
		push = away / distance * (overlap + 2.0)
	elif contains_point(center) and distance > 0.001:
		push = away / distance * (radius + 5.0)
	elif contains_point(center):
		push = local.normalized() * (radius + 5.0)
	return push.rotated(rotation)


func _to_hitbox(point: Vector2) -> Vector2:
	return (point - position).rotated(-rotation)


func _closest_border_point(point: Vector2) -> Vector2:
	var local := _to_hitbox(point)
	var closest := local.clamp(-HALF_HITBOX, HALF_HITBOX)
	if closest != local:
		return closest
	# Adentro: el borde más cercano
	var gap := HALF_HITBOX - local.abs()
	if gap.x < gap.y:
		closest.x = HALF_HITBOX.x if local.x > 0.0 else -HALF_HITBOX.x
	else:
		closest.y = HALF_HITBOX.y if local.y > 0.0 else -HALF_HITBOX.y
	return closest


func _level_up() -> void:
	current_xp -= xp_to_next_level
	level += 1
	xp_to_next_level = int(GameConfig.XP_BASE_TO_LEVEL_UP * pow(GameConfig.XP_LEVEL_SCALING, level - 1))
	add_fuel(GameConfig.LEVEL_UP_FUEL_BONUS)
	leveled_up.emit(level)


func _draw() -> void:
	var size := Vector2(SPRITE_SIZE, SPRITE_SIZE)
	DrawUtil.sprite(self, Atlas.PLAYER, Rect2(-size / 2.0, size))
	if fuel >= max_fuel * 0.2:
		return
	# El aviso de combustible no gira con la camioneta
	draw_set_transform(Vector2.ZERO, -rotation)
	if has_fuel():
		draw_string(FONT, Vector2(-3, -21), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.from_rgba8(255, 200, 0))
	else:
		draw_string(FONT, Vector2(-4, -21), "X", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 0, 0))
