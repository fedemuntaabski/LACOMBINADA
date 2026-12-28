class_name Player
extends Node2D
## La camioneta, o el vehículo que se haya elegido: movimiento, vida, combustible y experiencia.
##
## `position` es el centro y `rotation` la dirección en la que mira (0 = arriba).

signal leveled_up(new_level: int)
## Perdió blindaje. `source` dice por qué: la usa el simulador para saber qué lastima más.
signal hurt(amount: float, source: StringName)

const FONT := preload("res://assets/fonts/Arimo-Regular.ttf")
## Del centro a la esquina: más lejos que esto no la toca nada.
const REACH := Vehicle.REACH
## Un golpe más chico que esto (un charco, la nube) no gasta la chapa reactiva.
const SHIELD_MIN_DAMAGE := 5.0
const HALF_SIZE := GameConfig.PLAYER_SIZE / 2.0
const WRECK := Color(0.3, 0.26, 0.24)
## Cuánto más rápido que lo normal puede ir una camioneta que maneja otro, para alcanzar su lugar después de una demora.
const CATCH_UP := 1.6
const LABEL_HEIGHT := -86.0

## Se elige antes de empezar. El arma con la que arranca se la da la partida.
var vehicle := Vehicle.of(Vehicle.Type.PICKUP):
	set(value):
		vehicle = value
		half_hitbox = value.half_hitbox
		max_health = value.health
		health = value.health
		speed = value.speed
		specials.clear()
		if value.special != Vehicle.NO_SPECIAL:
			add_special(value.special as UpgradeOption.Type)
		queue_redraw()
var half_hitbox := Vector2(GameConfig.PLAYER_WIDTH, GameConfig.PLAYER_HEIGHT) / 2.0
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
## Cuánta más experiencia pide cada nivel: en equipo hay más zombis, y es de todos.
var xp_scale := 1.0:
	set(value):
		xp_scale = value
		xp_to_next_level = _xp_needed()
## Desde dónde atrae la experiencia.
var magnet_reach := GameConfig.XP_ORB_MAGNET_DISTANCE

## Las mejoras especiales que ya tiene.
var specials: Array[UpgradeOption.Type] = []
## La chapa reactiva: si está lista para frenar un golpe y, si no, cuánto le falta.
var shield_ready := false
var shield_wait := 0.0

## Lo que distingue a cada camioneta cuando juegan varios: color, y nombre que lleva encima (vacío: ninguno).
var paint := Color.WHITE
var label := ""
## Caída: cuánto falta para que un compañero la levante, de 0 a 1.
var repair := 0.0
## Segundos sin recibir daño que le quedan, recién levantada.
var grace := 0.0

var _velocity := Vector2.ZERO


## La que sigue en pie más cercana a `point`, o null si no queda ninguna.
static func closest(players: Array[Player], point: Vector2) -> Player:
	var best: Player = null
	var best_distance := INF
	for player in players:
		var distance := point.distance_squared_to(player.position)
		if distance < best_distance and player.alive:
			best = player
			best_distance = distance
	return best


## `direction` tiene -1, 0 o 1 en cada eje.
func set_movement(direction: Vector2) -> void:
	_velocity = direction.normalized() * current_speed()


## Sin combustible va más lento.
func current_speed() -> float:
	var effective_speed := speed
	if fuel <= 0.0:
		effective_speed *= 1.0 - GameConfig.NO_FUEL_SPEED_PENALTY
	if has_adrenaline():
		effective_speed *= GameConfig.ADRENALINE_SPEED
	return effective_speed


func is_moving() -> bool:
	return _velocity != Vector2.ZERO


## Si ese punto está del lado del paragolpes.
func is_ahead(point: Vector2) -> bool:
	return position.direction_to(point).dot(Vector2.UP.rotated(rotation)) > 0.6


func step(delta: float) -> void:
	grace = maxf(0.0, grace - delta)
	if not alive or _velocity == Vector2.ZERO:
		return
	_drive(delta)
	position = clamped_to_world(position + _velocity * delta)


## La maneja otra computadora: va hacia donde esa dice que está. Nunca más rápido de lo que puede andar, por si miente.
func follow(delta: float, target: Vector2, direction: Vector2) -> void:
	grace = maxf(0.0, grace - delta)
	set_movement(direction)
	if not alive:
		return
	if _velocity != Vector2.ZERO:
		_drive(delta)
	position = clamped_to_world(position.move_toward(target, current_speed() * CATCH_UP * delta))


func _drive(delta: float) -> void:
	var consumption := GameConfig.FUEL_CONSUMPTION_RATE * vehicle.consumption
	if has_special(UpgradeOption.Type.VEHICLE_GAS_ENGINE):
		consumption *= GameConfig.GAS_ENGINE_CONSUMPTION
	fuel = maxf(fuel - consumption * delta, 0.0)
	rotation = Vector2.UP.angle_to(_velocity)
	# El aviso de poco combustible y el nombre no giran con la camioneta
	if fuel < max_fuel * 0.2 or not label.is_empty():
		queue_redraw()


static func clamped_to_world(point: Vector2) -> Vector2:
	var limit := Vector2(Arena.size.x - GameConfig.PLAYER_WIDTH,
			Arena.size.y - GameConfig.PLAYER_HEIGHT)
	var corner := Vector2(HALF_SIZE, HALF_SIZE)
	return point.clamp(corner, limit + corner)


func has_fuel() -> bool:
	return fuel > 0.0


func add_fuel(amount: float) -> void:
	fuel = minf(fuel + amount, max_fuel)
	queue_redraw()


func heal(amount: float) -> void:
	health = minf(health + amount, max_health)


func damage(amount: float, source := &"otro") -> void:
	if god_mode or grace > 0.0:
		return
	if shield_ready and amount >= SHIELD_MIN_DAMAGE:
		shield_ready = false
		shield_wait = GameConfig.SHIELD_COOLDOWN
		queue_redraw()
		return
	hurt.emit(minf(amount, health), source)
	health = maxf(health - amount, 0.0)
	if health <= 0.0:
		alive = false


## Queda hecha chatarra, pero un compañero la puede levantar.
func fall() -> void:
	health = 0.0
	alive = false
	repair = 0.0
	_velocity = Vector2.ZERO
	modulate = WRECK
	queue_redraw()


func stand_up() -> void:
	health = max_health * GameConfig.COOP_REPAIR_HEALTH
	alive = true
	repair = 0.0
	grace = GameConfig.COOP_REPAIR_GRACE
	modulate = Color.WHITE
	queue_redraw()


func add_xp(amount: int) -> void:
	current_xp += amount
	while current_xp >= xp_to_next_level:
		_level_up()


func xp_progress() -> float:
	return current_xp / float(xp_to_next_level)


func has_special(type: UpgradeOption.Type) -> bool:
	return type in specials


func add_special(type: UpgradeOption.Type) -> void:
	specials.append(type)
	if type == UpgradeOption.Type.VEHICLE_SHIELD:
		shield_ready = true
		queue_redraw()
	elif type == UpgradeOption.Type.VEHICLE_MAGNET:
		magnet_reach = GameConfig.XP_ORB_MAGNET_DISTANCE * GameConfig.MAGNET_FACTOR


## Con poco blindaje, el motor al límite acelera todo.
func has_adrenaline() -> bool:
	return health < max_health * GameConfig.ADRENALINE_HEALTH and has_special(UpgradeOption.Type.VEHICLE_ADRENALINE)


func upgrade_max_health(amount: float) -> void:
	max_health += amount
	heal(amount)


func upgrade_speed(amount: float) -> void:
	speed += amount


func contains_point(point: Vector2) -> bool:
	var local := _to_hitbox(point).abs()
	return local.x < half_hitbox.x and local.y < half_hitbox.y


func collides_with_circle(center: Vector2, radius: float) -> bool:
	if position.distance_squared_to(center) > (REACH + radius) ** 2:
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
	var closest := local.clamp(-half_hitbox, half_hitbox)
	if closest != local:
		return closest
	# Adentro: el borde más cercano
	var gap := half_hitbox - local.abs()
	if gap.x < gap.y:
		closest.x = half_hitbox.x if local.x > 0.0 else -half_hitbox.x
	else:
		closest.y = half_hitbox.y if local.y > 0.0 else -half_hitbox.y
	return closest


func _level_up() -> void:
	current_xp -= xp_to_next_level
	level += 1
	xp_to_next_level = _xp_needed()
	add_fuel(GameConfig.LEVEL_UP_FUEL_BONUS)
	leveled_up.emit(level)


func _xp_needed() -> int:
	return int(GameConfig.XP_BASE_TO_LEVEL_UP * xp_scale * pow(GameConfig.XP_LEVEL_SCALING, level - 1))


func _draw() -> void:
	var shadow := half_hitbox * Vector2(1.3, 1.03)
	DrawUtil.sprite(self, Atlas.SHADOW, Rect2(-shadow + Vector2(0, 1), shadow * 2.0))
	vehicle.draw_on(self, Vector2.ZERO, 1.0, paint)
	if shield_ready:
		DrawUtil.oval(self, Rect2(-half_hitbox * 1.25 - Vector2(12, 2), half_hitbox * 2.5 + Vector2(24, 4)), Color(0.45, 0.78, 1.0, 0.16))
		DrawUtil.oval(self, Rect2(-half_hitbox * 1.18 - Vector2(9, 0), half_hitbox * 2.36 + Vector2(18, 0)), Color(0.6, 0.88, 1.0, 0.1))
	var is_fuel_low := alive and fuel < max_fuel * 0.2
	if not is_fuel_low and label.is_empty():
		return
	draw_set_transform(Vector2.ZERO, -rotation)
	if not label.is_empty():
		_draw_label()
	if not is_fuel_low:
		return
	if has_fuel():
		draw_string(FONT, Vector2(-3, -21), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.from_rgba8(255, 200, 0))
	else:
		draw_string(FONT, Vector2(-4, -21), "X", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 0, 0))


func _draw_label() -> void:
	var width := FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var corner := Vector2(-width / 2.0, LABEL_HEIGHT)
	draw_string_outline(FONT, corner, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Color(0, 0, 0, 0.8))
	draw_string(FONT, corner, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, paint.lightened(0.35))
