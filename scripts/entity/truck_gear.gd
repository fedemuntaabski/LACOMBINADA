class_name TruckGear
extends RefCounted
## El equipo especial de la camioneta que actúa solo: rayos, fuego del escape, chapa reactiva y lo propio de cada vehículo.
##
## Lo demás (imán, paragolpes, motores) son datos que consultan la camioneta y los administradores.

## Cada cuántos píxeles deja un fuego el escape, y a qué distancia quema.
const FIRE_STEP := 38.0
const FIRE_REACH := 34.0
const FIRE_TICK := 0.25
## Hasta dónde salta el rayo de un zombi al siguiente.
const JUMP_REACH := 170.0
## Cuánto empujan el derrape y la coraza explosiva, en píxeles.
const SWEEP_PUSH := 60.0
const NITRO_FIRE_TIME := 0.03

var player: Player
var enemies: EnemyManager
var effects: EffectLayer
## En la computadora de un invitado la chapa la maneja el anfitrión.
var mirrored := false

## Lugar de cada fuego (x, y) y segundos que le quedan (z), del más viejo al más nuevo.
var _fires := PackedVector3Array()
var _last_fire := Vector2.INF
var _fire_timer := 0.0
var _tesla_timer := 0.0
var _struck: Array[Enemy] = []
var _nitro_timer := 0.0
var _drift_wait := 0.0
var _chains_timer := 0.0
var _last_rotation := 0.0
## Las reacciones de la camioneta que ya se mostraron.
var _reactions := 0


func step(delta: float) -> void:
	if player.has_special(UpgradeOption.Type.VEHICLE_SHIELD) and not mirrored:
		_step_shield(delta)
	if player.has_special(UpgradeOption.Type.VEHICLE_FIRE_TRAIL):
		_step_fires(delta)
	if player.has_special(UpgradeOption.Type.VEHICLE_TESLA):
		_tesla_timer += delta
		if _tesla_timer >= GameConfig.TESLA_COOLDOWN and _discharge():
			_tesla_timer = 0.0
	if player.has_special(UpgradeOption.Type.VEHICLE_TOOLBOX) and not mirrored:
		player.heal(GameConfig.TOOLBOX_REPAIR * delta)
	if player.nitro_left > 0.0 and effects != null:
		_nitro_timer += delta
		if _nitro_timer >= NITRO_FIRE_TIME:
			_nitro_timer = 0.0
			effects.nitro(player.position + exhaust_point().rotated(player.rotation), Vector2.DOWN.rotated(player.rotation))
	if player.has_special(UpgradeOption.Type.VEHICLE_DRIFT):
		_step_drift(delta)
	if player.has_special(UpgradeOption.Type.VEHICLE_CHAINS):
		_step_chains(delta)
	if player.reactions != _reactions:
		_reactions = player.reactions
		_react()


## Al cambiar de dirección barre lo que tiene alrededor.
func _step_drift(delta: float) -> void:
	_drift_wait -= delta
	var turned := absf(angle_difference(_last_rotation, player.rotation)) > 0.5
	_last_rotation = player.rotation
	if not turned or _drift_wait > 0.0 or not player.is_moving():
		return
	_drift_wait = GameConfig.DRIFT_COOLDOWN
	var is_burning := player.has_special(UpgradeOption.Type.VEHICLE_BURNOUT)
	var radius := GameConfig.DRIFT_RADIUS * (GameConfig.BURNOUT_RADIUS if is_burning else 1.0)
	var swept := _sweep(radius, GameConfig.DRIFT_DAMAGE * (GameConfig.BURNOUT_DAMAGE if is_burning else 1.0))
	if swept > 0 and not mirrored and player.has_special(UpgradeOption.Type.VEHICLE_FUEL_DRIFT):
		var gained := minf(swept * GameConfig.FUEL_DRIFT_AMOUNT, GameConfig.FUEL_DRIFT_MAX)
		player.add_fuel(gained)
		player.heal(gained * GameConfig.FUEL_DRIFT_REPAIR)
	if effects != null:
		effects.drift(player.position, radius)


## Andando, las cadenas lastiman cada tanto a los que pasan rozando. No los empujan.
func _step_chains(delta: float) -> void:
	_chains_timer += delta
	if _chains_timer < GameConfig.CHAINS_TICK or not player.is_moving():
		return
	_chains_timer = 0.0
	var damage := GameConfig.CHAINS_DAMAGE * enemies.health_scale()
	for enemy in enemies.enemies:
		if enemy.alive and enemy.position.distance_squared_to(player.position) < (GameConfig.CHAINS_RADIUS + enemy.size / 2.0) ** 2:
			if effects != null:
				effects.hit(enemy.position, player.position.angle_to_point(enemy.position), enemy.blood)
			enemy.take_damage(damage)


## El golpe que esquivó la moto, o el estallido de la coraza del blindado.
func _react() -> void:
	if player.has_special(UpgradeOption.Type.VEHICLE_BURST_ARMOR):
		_sweep(GameConfig.BURST_ARMOR_RADIUS, GameConfig.BURST_ARMOR_DAMAGE)
		if effects != null:
			effects.add_explosion(player.position, GameConfig.BURST_ARMOR_RADIUS)
			Sound.play_explosion()
	elif effects != null:
		effects.dodge(player.position, Vector2.DOWN.rotated(player.rotation))


## Lastima y aparta a todos los que estén a esa distancia. Devuelve cuántos fueron.
func _sweep(radius: float, damage: float) -> int:
	var swept := 0
	damage *= enemies.health_scale()
	for enemy in enemies.enemies:
		if enemy.alive and enemy.position.distance_squared_to(player.position) < (radius + enemy.size / 2.0) ** 2:
			enemy.push(player.position.direction_to(enemy.position) * SWEEP_PUSH)
			enemy.take_damage(damage)
			swept += 1
	return swept


func _step_shield(delta: float) -> void:
	if player.shield_ready:
		return
	if player.shield_wait == GameConfig.SHIELD_COOLDOWN and effects != null:
		effects.shield_hit(player.position)
	player.shield_wait -= delta
	if player.shield_wait <= 0.0:
		player.shield_ready = true
		player.queue_redraw()


## Del centro al caño de escape.
func exhaust_point() -> Vector2:
	return Vector2(0, player.half_hitbox.y - 6.0)


func _step_fires(delta: float) -> void:
	var exhaust := player.position + exhaust_point().rotated(player.rotation)
	if player.is_moving() and exhaust.distance_squared_to(_last_fire) > FIRE_STEP ** 2:
		_last_fire = exhaust
		_fires.append(Vector3(exhaust.x, exhaust.y, GameConfig.FIRE_TRAIL_DURATION))
	for i in _fires.size():
		_fires[i].z -= delta
	while not _fires.is_empty() and _fires[0].z <= 0.0:
		_fires.remove_at(0)
	_fire_timer += delta
	if _fire_timer < FIRE_TICK:
		return
	_fire_timer = 0.0
	if effects != null:
		for fire in _fires:
			effects.small_fire(Vector2(fire.x, fire.y), 38.0)
	var damage := GameConfig.FIRE_TRAIL_DAMAGE * FIRE_TICK * enemies.health_scale()
	for enemy in enemies.enemies:
		if enemy.alive and _is_on_fire(enemy):
			enemy.take_damage(damage)


func _is_on_fire(enemy: Enemy) -> bool:
	var reach := (FIRE_REACH + enemy.size / 2.0) ** 2
	for fire in _fires:
		if enemy.position.distance_squared_to(Vector2(fire.x, fire.y)) < reach:
			return true
	return false


## Un rayo que va saltando de zombi en zombi. Devuelve si encontró a quién pegarle.
func _discharge() -> bool:
	var from := player.position
	var reach := GameConfig.TESLA_RANGE
	_struck.clear()
	for i in GameConfig.TESLA_JUMPS:
		var target := Enemy.closest(enemies.enemies, from, reach, _struck)
		if target == null:
			break
		if effects != null:
			effects.lightning(from, target.position)
		_struck.append(target)
		from = target.position
		reach = JUMP_REACH
		target.take_damage(GameConfig.TESLA_DAMAGE * enemies.health_scale())
	return not _struck.is_empty()
