class_name TruckGear
extends RefCounted
## El equipo especial de la camioneta que actúa solo: rayos, fuego del escape y chapa reactiva.
##
## Lo demás (imán, paragolpes, motores) son datos que consultan la camioneta y los administradores.

## Cada cuántos píxeles deja un fuego el escape, y a qué distancia quema.
const FIRE_STEP := 38.0
const FIRE_REACH := 34.0
const FIRE_TICK := 0.25
## Hasta dónde salta el rayo de un zombi al siguiente.
const JUMP_REACH := 170.0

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


func step(delta: float) -> void:
	if player.has_special(UpgradeOption.Type.VEHICLE_SHIELD) and not mirrored:
		_step_shield(delta)
	if player.has_special(UpgradeOption.Type.VEHICLE_FIRE_TRAIL):
		_step_fires(delta)
	if player.has_special(UpgradeOption.Type.VEHICLE_TESLA):
		_tesla_timer += delta
		if _tesla_timer >= GameConfig.TESLA_COOLDOWN and _discharge():
			_tesla_timer = 0.0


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
