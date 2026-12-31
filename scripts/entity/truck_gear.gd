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
## Cuánto empuja la coraza explosiva, en píxeles.
const SWEEP_PUSH := 60.0
const NITRO_FIRE_TIME := 0.03
const CURSE_MOTE_TIME := 0.05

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
var _curse_timer := 0.0
## El estampido: cuánto lleva cargado, de dónde y hacia dónde salió, cuánto avanzó (-1 si no hay ninguno) y a cuántos agarró.
var _boom_charge := 0.0
var _boom_origin := Vector2.ZERO
var _boom_way := Vector2.UP
var _boom_run := -1.0
var _boom_swept := 0
var _chains_timer := 0.0
## Las reacciones de la camioneta que ya se mostraron.
var _reactions := 0
## La vida recuperada aplastando zombis que ya se mostró.
var _salvaged := 0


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
	if player.curse_left > 0.0 and effects != null:
		_curse_timer += delta
		if _curse_timer >= CURSE_MOTE_TIME:
			_curse_timer = 0.0
			effects.aura_mote(player.position, Player.CURSE_RADIUS, Player.CURSE_COLOR)
	if player.has_special(UpgradeOption.Type.VEHICLE_BOOM):
		_step_boom(delta)
	if player.has_special(UpgradeOption.Type.VEHICLE_CHAINS):
		_step_chains(delta)
	if player.reactions != _reactions:
		_reactions = player.reactions
		_react()
	var salvaged := int(player.salvaged)
	if salvaged > _salvaged:
		if effects != null:
			effects.salvage(player.position, salvaged - _salvaged)
		_salvaged = salvaged


## Andando se carga. Cuando está listo y hay alguien adelante, sale solo hacia donde va el auto.
func _step_boom(delta: float) -> void:
	if _boom_run >= 0.0:
		_advance_boom(delta)
		return
	if not player.is_moving():
		return
	_boom_charge += delta
	if _boom_charge < GameConfig.BOOM_WAIT:
		return
	_boom_origin = player.position
	_boom_way = Vector2.UP.rotated(player.rotation)
	if not _has_boom_target():
		return
	_boom_charge = 0.0
	_boom_run = 0.0
	_boom_swept = 0
	if effects != null:
		effects.boom(player.position + _boom_way * player.half_hitbox.y, _boom_way)
	player.motion.kick(-_boom_way, 110.0)


func _has_boom_target() -> bool:
	for enemy in enemies.enemies:
		if enemy.alive and _is_in_boom(enemy.position - _boom_origin, 0.0, GameConfig.BOOM_LENGTH * 0.8):
			return true
	return false


## La onda avanza y agarra a los que quedan entre donde estaba y donde llegó. Los corre hacia los costados: así a cada uno le pega una sola vez.
func _advance_boom(delta: float) -> void:
	var from := _boom_run
	_boom_run = minf(_boom_run + GameConfig.BOOM_SPEED * delta, GameConfig.BOOM_LENGTH)
	var is_twin := player.has_special(UpgradeOption.Type.VEHICLE_TWIN_BOOM)
	var damage := GameConfig.BOOM_DAMAGE * (GameConfig.TWIN_BOOM_DAMAGE if is_twin else 1.0) * enemies.health_scale()
	var before := _boom_swept
	for enemy in enemies.enemies:
		if not enemy.alive:
			continue
		var offset := enemy.position - _boom_origin
		if not _is_in_boom(offset, from, _boom_run) and not (is_twin and _is_in_boom(-offset, from, _boom_run)):
			continue
		var side := _boom_way.orthogonal()
		enemy.push(side * GameConfig.BOOM_PUSH * (1.0 if side.dot(offset) >= 0.0 else -1.0))
		enemy.take_damage(damage)
		_boom_swept += 1
	if _boom_swept > before and not mirrored and player.has_special(UpgradeOption.Type.VEHICLE_AIR_INTAKE):
		var gained := minf(_boom_swept * GameConfig.AIR_INTAKE_FUEL, GameConfig.AIR_INTAKE_MAX) - minf(before * GameConfig.AIR_INTAKE_FUEL, GameConfig.AIR_INTAKE_MAX)
		player.add_fuel(gained)
		var repaired := minf(gained * GameConfig.AIR_INTAKE_REPAIR, player.max_health - player.health)
		player.salvaged += repaired
		player.heal(repaired)
	if effects != null:
		var width := _boom_width(_boom_run)
		effects.boom_front(_boom_origin + _boom_way * _boom_run, _boom_way, width)
		if is_twin:
			effects.boom_front(_boom_origin - _boom_way * _boom_run, -_boom_way, width)
	if _boom_run >= GameConfig.BOOM_LENGTH:
		_boom_run = -1.0


## Si ese lugar, medido desde donde salió la onda, queda en el tramo que va de `from` a `to`.
func _is_in_boom(offset: Vector2, from: float, to: float) -> bool:
	var along := offset.dot(_boom_way)
	return along >= from and along < to and absf(offset.cross(_boom_way)) <= _boom_width(along)


## Cuánto abarca a cada lado, según lo lejos que llegó.
static func _boom_width(run: float) -> float:
	return lerpf(GameConfig.BOOM_NEAR, GameConfig.BOOM_FAR, run / GameConfig.BOOM_LENGTH)


## Andando, las cadenas lastiman cada tanto a los que pasan rozando. No los empujan.
func _step_chains(delta: float) -> void:
	player.swing_chains(delta)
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


## Lastima y aparta a todos los que estén a esa distancia.
func _sweep(radius: float, damage: float) -> void:
	damage *= enemies.health_scale()
	for enemy in enemies.enemies:
		if enemy.alive and enemy.position.distance_squared_to(player.position) < (radius + enemy.size / 2.0) ** 2:
			enemy.push(player.position.direction_to(enemy.position) * SWEEP_PUSH)
			enemy.take_damage(damage)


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
