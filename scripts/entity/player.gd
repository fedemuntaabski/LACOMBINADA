class_name Player
extends Node2D
## La camioneta, o el vehículo que se haya elegido: movimiento, vida, combustible y experiencia.
##
## `position` es el centro y `rotation` la dirección en la que mira (0 = arriba).

signal leveled_up(new_level: int)
## Perdió vida. `source` dice por qué: la usa el simulador para saber qué lastima más.
signal hurt(amount: float, source: StringName)
## La agarró la maldición de la bruja mayor.
signal cursed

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
## Cadenas: una vuelta cada dos golpes, así con las dos pasa una por cada lugar justo cada vez que lastiman.
const CHAIN_TURN := TAU / (2.0 * GameConfig.CHAINS_TICK)
## Cuánto se abre cada una cuando cuelgan atrás, y cuánto se atrasa la punta al girar (radianes).
const CHAIN_REST := 0.42
const CHAIN_LAG := 1.25
## Del centro a donde nacen, y a la punta: la bola llega con sus púas justo hasta donde lastiman.
const CHAIN_ROOT := 7.0
const CHAIN_TIP := GameConfig.CHAINS_RADIUS - 11.0
## Cada cuánto va un eslabón, y sus medidas en la partida.
const CHAIN_PITCH := 8.6
const CHAIN_FACE := Vector2(15.0, 10.6)
const CHAIN_EDGE := Vector2(14.0, 5.4)
const CHAIN_BALL := 24.0
## La maldición: cómo tiñe a la camioneta, y el círculo de runas y los grilletes que la agarran del piso.
const CURSED := Color(1.0, 0.42, 0.55)
const CURSE_COLOR := Color(1.0, 0.16, 0.42)
const CURSE_RADIUS := 84.0
const CURSE_CHAINS := 4

## Se elige antes de empezar. El arma con la que arranca se la da la partida.
var vehicle := Vehicle.of(Vehicle.Type.PICKUP):
	set(value):
		vehicle = value
		half_hitbox = value.half_hitbox
		motion.vehicle = value
		max_health = value.health
		health = value.health
		armor = value.armor
		speed = value.speed
		max_fuel = value.tank
		fuel = value.tank
		specials.clear()
		relics.clear()
		if value.special != Vehicle.NO_SPECIAL:
			add_special(value.special as UpgradeOption.Type)
		queue_redraw()
var half_hitbox := Vector2(GameConfig.PLAYER_WIDTH, GameConfig.PLAYER_HEIGHT) / 2.0
var health := GameConfig.PLAYER_INITIAL_HEALTH
var max_health := GameConfig.PLAYER_MAX_HEALTH
## Qué parte de cada golpe frena la chapa, de 0 a 1.
var armor := GameConfig.PICKUP_ARMOR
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
## Las reliquias, y cuántas veces eligió cada una de las comunes, que tienen tope.
var relics: Array[UpgradeOption.Type] = []
var health_upgrades := 0
var speed_upgrades := 0
## Segundo aliento: si todavía lo tiene, y si lo acaba de gastar. Lo muestra RelicGear.
var has_wind := false
var was_saved := false
## Refinería: le llega la experiencia de todo el mapa.
var is_refinery := false
## Segundos de furia que le quedan.
var rage_time := 0.0
## La chapa reactiva: si está lista para frenar un golpe y, si no, cuánto le falta.
var shield_ready := false
var shield_wait := 0.0

## Lo que distingue a cada camioneta cuando juegan varios: color, y nombre que lleva encima (vacío: ninguno).
var paint := Color.WHITE
var label := ""
## Caída: cuánto falta para que un compañero la levante, de 0 a 1.
var repair := 0.0
## Segundos sin recibir daño que le quedan: recién levantada, o con el escudo de una misión.
var grace := 0.0

## Lo que cambian la noche, los eventos y los premios: cuánto más daño recibe, cuánto más rápido va y cuánto gasta.
var fragility := 1.0
var tempo := 1.0
var thrift := 1.0

## Segundos seguidos sin que le peguen.
var unhurt_time := 0.0
## Lo que le queda del nitro (segundos) y lo que falta para el próximo.
var nitro_left := 0.0
var nitro_wait := GameConfig.NITRO_COOLDOWN
## Cuántas veces saltó algo propio al recibir un golpe: el esquive o la coraza explosiva. Lo muestra TruckGear.
var reactions := 0
## Engrillada por la bruja mayor: cuánto le queda andando lento (segundos).
var curse_left := 0.0
var burst_wait := 0.0
## Toda la vida que recuperó de los zombis: aplastándolos, o con la toma de aire. Lo muestra TruckGear.
var salvaged := 0.0
## A cuántos más puede aplastar ahora mismo sin pasarse del tope.
var _salvage_room: float = GameConfig.ARMORED_RAM_REPAIR_BURST

## Cómo se mueve el dibujo: inclinación, ruedas, humo. No cambia nada de la partida.
var motion := TruckMotion.new()

var _velocity := Vector2.ZERO
## Las cadenas de la moto, solo para verlas: hacia dónde apunta cada una (en el mundo), cuánto llevan girado y
## cuánto las estira el giro, de 0 (arrastrando) a 1.
var chain_angles := Vector2(PI / 2.0 + CHAIN_REST, PI / 2.0 - CHAIN_REST)
var chain_spin := 0.0
var chain_swing := 0.0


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
	if nitro_left > 0.0:
		effective_speed *= GameConfig.NITRO_SPEED
	if curse_left > 0.0:
		effective_speed *= GameConfig.ELITE_HEX_SPEED
	return effective_speed * tempo


func is_moving() -> bool:
	return _velocity != Vector2.ZERO


## Si ese punto está del lado del paragolpes.
func is_ahead(point: Vector2) -> bool:
	return position.direction_to(point).dot(Vector2.UP.rotated(rotation)) > 0.6


func step(delta: float) -> void:
	_step_timers(delta)
	if not alive or _velocity == Vector2.ZERO:
		return
	_drive(delta)
	position = clamped_to_world(position + _velocity * delta)


## La maneja otra computadora: va hacia donde esa dice que está. Nunca más rápido de lo que puede andar, por si miente,
## salvo que lo diga el anfitrión: ahí `blend` es qué parte de lo que falta recorre, y dobla sin quedarse atrás.
func follow(delta: float, target: Vector2, direction: Vector2, blend := 0.0) -> void:
	_step_timers(delta)
	set_movement(direction)
	if not alive:
		return
	if _velocity != Vector2.ZERO:
		_drive(delta)
	if blend > 0.0:
		position = clamped_to_world(position.lerp(clamped_to_world(target), blend))
	else:
		position = clamped_to_world(position.move_toward(target, current_speed() * CATCH_UP * delta))


func _step_timers(delta: float) -> void:
	unhurt_time += delta
	burst_wait -= delta
	rage_time = maxf(0.0, rage_time - delta)
	_salvage_room = minf(_salvage_room + GameConfig.ARMORED_RAM_REPAIR_RATE / GameConfig.ARMORED_RAM_REPAIR * delta, GameConfig.ARMORED_RAM_REPAIR_BURST)
	if grace > 0.0:
		grace = maxf(0.0, grace - delta)
		if grace == 0.0:
			queue_redraw()
	if curse_left > 0.0:
		curse_left = maxf(0.0, curse_left - delta)
		queue_redraw()
	if nitro_left > 0.0:
		nitro_left -= delta
	elif has_special(UpgradeOption.Type.VEHICLE_NITRO):
		nitro_wait -= delta
		if nitro_wait <= 0.0 and is_moving():
			nitro_wait = GameConfig.NITRO_COOLDOWN
			nitro_left = GameConfig.NITRO_TIME


## Mueve el dibujo un cuadro. Va al final, cuando ya se sabe dónde quedó.
func animate(delta: float) -> void:
	motion.step(self, delta)
	if motion.is_seen:
		queue_redraw()


## Unos segundos sin recibir daño.
func protect(seconds: float) -> void:
	if grace == 0.0:
		queue_redraw()
	grace = maxf(grace, seconds)


## La agarró la maldición. A la que no se le puede pegar, tampoco.
func curse() -> void:
	if grace > 0.0 or nitro_left > 0.0:
		return
	curse_left = GameConfig.ELITE_HEX_TIME
	cursed.emit()


func _drive(delta: float) -> void:
	var consumption := GameConfig.FUEL_CONSUMPTION_RATE * vehicle.consumption * thrift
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


## Cuánto lastima ahora mismo a los que atropella de frente. Cero si no tiene con qué.
func ram_damage() -> float:
	if not has_special(UpgradeOption.Type.VEHICLE_BUMPER):
		return 0.0
	return vehicle.ram_damage * (GameConfig.BULLDOZER_DAMAGE if has_special(UpgradeOption.Type.VEHICLE_BULLDOZER) else 1.0)


## Aplastó a un zombi: con los restos se arregla la chapa. Devuelve si dio abasto: hay un tope por segundo.
func salvage() -> bool:
	if vehicle.ram_repair <= 0.0 or _salvage_room < 1.0:
		return false
	_salvage_room -= 1.0
	var factor := GameConfig.GRINDER_REPAIR if has_special(UpgradeOption.Type.VEHICLE_GRINDER) else 1.0
	var gained := minf(vehicle.ram_repair * factor, max_health - health)
	salvaged += gained
	heal(gained)
	return true


func damage(amount: float, source := &"otro") -> void:
	if god_mode or grace > 0.0 or nitro_left > 0.0:
		return
	amount *= fragility
	# Si es un golpe grande se mira antes de descontar la chapa: el blindado no pierde sus reacciones por aguantar más
	var is_blow := amount >= SHIELD_MIN_DAMAGE
	amount *= 1.0 - armor
	if is_blow and has_special(UpgradeOption.Type.VEHICLE_DODGE) and randf() < GameConfig.DODGE_CHANCE:
		reactions += 1
		return
	if is_blow and burst_wait <= 0.0 and has_special(UpgradeOption.Type.VEHICLE_BURST_ARMOR):
		burst_wait = GameConfig.BURST_ARMOR_COOLDOWN
		reactions += 1
	unhurt_time = 0.0
	if shield_ready and is_blow:
		shield_ready = false
		shield_wait = GameConfig.SHIELD_COOLDOWN
		queue_redraw()
		return
	hurt.emit(minf(amount, health), source)
	health = maxf(health - amount, 0.0)
	if health <= 0.0 and has_wind:
		has_wind = false
		was_saved = true
		health = max_health * GameConfig.RELIC_WIND_HEALTH
		protect(GameConfig.RELIC_WIND_GRACE)
	elif health <= 0.0:
		alive = false


## Queda hecha chatarra, pero un compañero la puede levantar.
func fall() -> void:
	health = 0.0
	alive = false
	repair = 0.0
	curse_left = 0.0
	_velocity = Vector2.ZERO
	modulate = WRECK
	queue_redraw()


func stand_up() -> void:
	health = max_health * GameConfig.COOP_REPAIR_HEALTH
	alive = true
	repair = 0.0
	protect(GameConfig.COOP_REPAIR_GRACE)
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
	queue_redraw()
	if type == UpgradeOption.Type.VEHICLE_SHIELD:
		shield_ready = true
	elif type == UpgradeOption.Type.VEHICLE_MAGNET:
		magnet_reach = GameConfig.XP_ORB_MAGNET_DISTANCE * GameConfig.MAGNET_FACTOR


func has_relic(type: UpgradeOption.Type) -> bool:
	return type in relics


func add_relic(type: UpgradeOption.Type) -> void:
	relics.append(type)
	match type:
		UpgradeOption.Type.RELIC_WIND:
			has_wind = true
		UpgradeOption.Type.RELIC_REFINERY:
			is_refinery = true
		UpgradeOption.Type.RELIC_BALLS:
			speed *= GameConfig.RELIC_BALLS_SPEED
		UpgradeOption.Type.RELIC_ALL_IN:
			max_health *= GameConfig.RELIC_ALL_IN_HEALTH
			health = minf(health, max_health)


## Cuánto más rápido disparan sus armas por el vehículo y el equipo que lleva.
func fire_rate() -> float:
	var rate := vehicle.fire_rate
	if has_adrenaline():
		rate *= GameConfig.ADRENALINE_FIRE_RATE
	if has_special(UpgradeOption.Type.VEHICLE_TURRET):
		rate *= GameConfig.TURRET_FIRE_RATE
	if has_special(UpgradeOption.Type.VEHICLE_AMMO_BELT):
		rate *= GameConfig.AMMO_BELT_RATE
	if has_special(UpgradeOption.Type.VEHICLE_STREAK):
		rate *= 1.0 + GameConfig.STREAK_RATE * minf(1.0, unhurt_time / GameConfig.STREAK_TIME)
	if rage_time > 0.0:
		rate *= GameConfig.PRIZE_RAGE_RATE
	return rate


## Con poca vida, el motor al límite acelera todo.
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
	if curse_left > 0.0:
		_draw_curse()
	motion.place_at(Vector2.ZERO, rotation)
	motion.draw_shadow(self)
	# Van antes que el vehículo: salen de abajo y no lo tapan
	draw_set_transform(Vector2.ZERO)
	if has_special(UpgradeOption.Type.VEHICLE_CHAINS):
		_draw_chains()
	motion.draw(self, paint * CURSED if curse_left > 0.0 else paint)
	draw_set_transform_matrix(motion.body)
	if has_special(UpgradeOption.Type.VEHICLE_BULLDOZER):
		_draw_blade()
	if has_special(UpgradeOption.Type.VEHICLE_GRINDER):
		_draw_grinder()
	if has_special(UpgradeOption.Type.VEHICLE_TURRET):
		draw_set_transform_matrix(motion.body * Transform2D(motion.aim, Vector2(0, half_hitbox.y * 0.45)))
		_draw_turret()
	draw_set_transform_matrix(motion.base)
	if shield_ready or grace > 0.0:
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


## El círculo que la tiene agarrada, con cuatro cadenas que tiran de ella. Gira, y al irse la maldición se achica.
func _draw_curse() -> void:
	var fade := minf(1.0, curse_left / 0.35)
	var spin := curse_left * 1.6
	var radius := CURSE_RADIUS * (0.55 + 0.45 * fade) * (1.0 + 0.05 * sin(curse_left * 14.0))
	draw_set_transform(Vector2.ZERO, spin - rotation)
	var area := Rect2(-radius, -radius, radius * 2.0, radius * 2.0)
	DrawUtil.sprite(self, Atlas.GAS, area.grow(14.0), Color(CURSE_COLOR, 0.75 * fade))
	DrawUtil.sprite(self, Atlas.RUNES, area, Color(CURSE_COLOR, fade))
	for i in CURSE_CHAINS:
		var way := Vector2.from_angle(i * TAU / CURSE_CHAINS)
		for j in 5:
			DrawUtil.disc(self, way * radius * (0.3 + j * 0.15), 5.0, Color(0.1, 0.0, 0.03, fade))
			DrawUtil.disc(self, way * radius * (0.3 + j * 0.15), 3.2, Color(CURSE_COLOR.lightened(0.45), fade))
		DrawUtil.disc(self, way * radius, 9.0, Color(0.1, 0.0, 0.03, fade))
		DrawUtil.disc(self, way * radius, 6.0, Color(CURSE_COLOR, fade))
	draw_set_transform(Vector2.ZERO)


## La pala de la topadora, delante de la trompa.
func _draw_blade() -> void:
	var blade := Rect2(-half_hitbox.x - 7.0, -half_hitbox.y - 9.0, half_hitbox.x * 2.0 + 14.0, 11.0)
	DrawUtil.rect(self, blade.grow(1.5), Color(0.07, 0.06, 0.05))
	DrawUtil.rect(self, blade, Color(0.86, 0.6, 0.14))
	DrawUtil.rect(self, Rect2(blade.position, Vector2(blade.size.x, 3.0)), Color(0.78, 0.78, 0.74))
	for i in 5:
		DrawUtil.rect(self, Rect2(blade.position.x + 6.0 + i * (blade.size.x - 12.0) / 5.0, blade.position.y + 4.0, 6.0, 7.0), Color(0.1, 0.09, 0.08))


## La trituradora: dos rodillos con dientes sobre la trompa, y una luz verde a cada lado.
func _draw_grinder() -> void:
	var frame := Rect2(-half_hitbox.x + 5.0, -half_hitbox.y + 5.0, half_hitbox.x * 2.0 - 10.0, 25.0)
	DrawUtil.rect(self, frame.grow(1.5), Color(0.07, 0.07, 0.07))
	DrawUtil.rect(self, frame, Color(0.2, 0.21, 0.21))
	for row in 2:
		var y := frame.position.y + 3.0 + row * 11.0
		DrawUtil.rect(self, Rect2(frame.position.x + 3.0, y, frame.size.x - 6.0, 8.0), Color(0.46, 0.5, 0.52))
		DrawUtil.rect(self, Rect2(frame.position.x + 3.0, y, frame.size.x - 6.0, 2.0), Color(0.7, 0.74, 0.74))
		for i in 6:
			DrawUtil.rect(self, Rect2(frame.position.x + 5.0 + (i + row * 0.5) * (frame.size.x - 12.0) / 6.5, y - 1.0, 4.0, 10.0), Color(0.12, 0.13, 0.13))
	for side: float in [-1.0, 1.0]:
		DrawUtil.disc(self, Vector2(side * (half_hitbox.x - 5.0), frame.end.y + 5.0), 4.5, Color(0.05, 0.09, 0.05))
		DrawUtil.disc(self, Vector2(side * (half_hitbox.x - 5.0), frame.end.y + 5.0), 3.2, GameHUD.GREEN)


## Mueve las cadenas: andando giran, y quietas vuelven a quedar arrastrando atrás.
func swing_chains(delta: float) -> void:
	var targets := Vector2(rotation + PI / 2.0 + CHAIN_REST, rotation + PI / 2.0 - CHAIN_REST)
	var pace := 9.0
	if is_moving():
		chain_spin = fposmod(chain_spin + CHAIN_TURN * delta, TAU)
		targets = Vector2(chain_spin, chain_spin + PI)
		pace = CHAIN_TURN * 2.5
	var angles := Vector2(rotate_toward(chain_angles.x, targets.x, pace * delta), rotate_toward(chain_angles.y, targets.y, pace * delta))
	var swing := move_toward(chain_swing, 1.0 if is_moving() else 0.0, delta * 4.0)
	if angles == chain_angles and swing == chain_swing:
		return
	chain_angles = angles
	chain_swing = swing
	queue_redraw()


## Dos cadenas con una bola con púas en la punta: primero las sombras en el piso y el rastro, después el acero.
func _draw_chains() -> void:
	var fall := Vector2(3.0, 5.0).rotated(-rotation)
	_draw_chain(chain_angles.x, fall, Color(0, 0, 0, 0.38))
	_draw_chain(chain_angles.y, fall, Color(0, 0, 0, 0.38))
	if chain_swing > 0.0:
		_draw_chain_trail(chain_angles.x)
		_draw_chain_trail(chain_angles.y)
	_draw_chain(chain_angles.x, Vector2.ZERO, Color.WHITE)
	_draw_chain(chain_angles.y, Vector2.ZERO, Color.WHITE)


## `angle` es hacia dónde sale del centro, en el mundo: la punta viene atrasada, más cuanto más la estira el giro.
## Los eslabones se ponen desde la punta hacia adentro, uno de frente y uno de canto, siguiendo la curva.
func _draw_chain(angle: float, offset: Vector2, color: Color) -> void:
	var start := angle - rotation
	var span := CHAIN_TIP - CHAIN_ROOT
	var lag := CHAIN_LAG * chain_swing
	var t := 1.0
	var tip := _chain_point(start, t)
	var next := tip
	var index := 0
	while t > 0.0:
		# Cuánto avanza `t` para recorrer un eslabón: más afuera la curva es más larga
		var turn := (CHAIN_ROOT + span * t) * lag * 2.0 * t
		t -= CHAIN_PITCH / sqrt(span * span + turn * turn)
		var place := _chain_point(start, maxf(t, 0.0))
		var is_face := index % 2 == 1
		var size := CHAIN_FACE if is_face else CHAIN_EDGE
		draw_set_transform((place + next) / 2.0 + offset, (next - place).angle())
		DrawUtil.sprite(self, Atlas.CHAIN_FACE if is_face else Atlas.CHAIN_EDGE, Rect2(-size / 2.0, size), color)
		next = place
		index += 1
	draw_set_transform(tip + offset, start - lag)
	DrawUtil.sprite(self, Atlas.CHAIN_BALL, Rect2(-CHAIN_BALL / 2.0, -CHAIN_BALL / 2.0, CHAIN_BALL, CHAIN_BALL), color)
	draw_set_transform(Vector2.ZERO)


## Un punto de la cadena: `t` va de 0, en el centro, a 1, en la punta. Quietas quedan un poco onduladas.
func _chain_point(start: float, t: float) -> Vector2:
	var angle := start - CHAIN_LAG * chain_swing * t * t + sin(t * 9.0) * 0.09 * (1.0 - chain_swing)
	return Vector2.from_angle(angle) * lerpf(CHAIN_ROOT, CHAIN_TIP, t)


## El destello que va dejando la punta, cada vez más fino.
func _draw_chain_trail(angle: float) -> void:
	var from := angle - rotation - CHAIN_LAG * chain_swing
	var reach := CHAIN_TIP + 3.0
	for i in 18:
		var fade := 1.0 - i / 18.0
		var middle := from - 0.2 - i * 0.07
		draw_set_transform(Vector2.from_angle(middle) * reach, middle + PI / 2.0)
		# Cada pedacito empieza justo donde termina el otro: encimados se verían rayas
		DrawUtil.rect(self, Rect2(-reach * 0.035, -4.5 * fade, reach * 0.07, 9.0 * fade), Color(0.82, 0.9, 1.0, 0.36 * fade * chain_swing))
	draw_set_transform(Vector2.ZERO)


## La torreta atornillada en la caja. Gira sobre su centro hacia donde se dispara.
func _draw_turret() -> void:
	var center := Vector2.ZERO
	DrawUtil.disc(self, center, 13.0, Color(0.07, 0.07, 0.07))
	DrawUtil.disc(self, center, 11.0, Color(0.38, 0.41, 0.4))
	for side: float in [-4.5, 1.5]:
		DrawUtil.rect(self, Rect2(center + Vector2(side, -27), Vector2(3, 24)), Color(0.13, 0.14, 0.14))
	DrawUtil.disc(self, center, 6.0, Color(0.55, 0.58, 0.56))


func _draw_label() -> void:
	var width := FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var corner := Vector2(-width / 2.0, LABEL_HEIGHT)
	draw_string_outline(FONT, corner, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Color(0, 0, 0, 0.8))
	draw_string(FONT, corner, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, paint.lightened(0.35))
