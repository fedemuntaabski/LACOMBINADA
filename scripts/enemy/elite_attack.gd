class_name EliteAttack
extends RefCounted
## El ataque propio de un mini jefe: lo marca en el piso, espera un momento y pega.
##
## El blindado embiste por una franja y queda clavado, el portador escupe tres bombas de ácido y la bruja maldice el lugar
## donde está la camioneta: a la que agarra le pega y la deja engrillada un rato. El saltador no usa esto: encadena sus
## saltos (ver LeaperZombie). Los que tienen una mecánica más larga van en su propio archivo: HookAttack, FenceAttack,
## DigAttack y AimAttack. En un invitado hace la misma cuenta desde que le avisan, pero no lastima.

## Marcó su ataque: `target` es adónde apunta.
signal warned(enemy: Enemy, target: Vector2)
## Cayó una bomba de ácido.
signal acid_fell(center: Vector2)

enum State { RESTING, WARNING, RUSHING, SPENT }

const RED := Color(1.0, 0.16, 0.08)
const HEX := Color(1.0, 0.2, 0.45)
const ACID := Color(0.5, 0.78, 0.14)
const BOMBS := 3
## Hacia dónde se abren la segunda y la tercera bomba, respecto de la primera.
const BOMB_SPREAD := 1.25
## En qué parte del aviso salen volando, y hasta qué altura.
const BOMB_LAUNCH := 0.4
const BOMB_HEIGHT := 150.0
const CHEVRON_GAP := 70.0

var state := State.RESTING
var target := Vector2.ZERO
## Las camionetas de la partida.
var players: Array[Player] = []

var _owner: Enemy
var _way := Vector2.RIGHT
var _timer := GameConfig.ELITE_ATTACK_FIRST
var _total := 1.0
var _dust_timer := 0.0


func _init(owner: Enemy) -> void:
	_owner = owner


## Un cuadro en el anfitrión. Devuelve si el mini jefe está ocupado con esto y no camina.
func step(delta: float, prey: Vector2) -> bool:
	if state == State.RESTING:
		_timer -= delta
		if _timer > 0.0 or _owner.get_position().distance_squared_to(prey) > _attack_range() ** 2:
			return false
		_begin(prey)
		warned.emit(_owner, target)
	else:
		advance(delta)
	return _is_rooted()


## Si mientras tanto se queda quieto.
func _is_rooted() -> bool:
	return state != State.RESTING


## Bajo tierra casi no se lo puede lastimar; `depth` es cuánto se hundió, de 0 a 1.
func is_buried() -> bool:
	return false


func depth() -> float:
	return 0.0


## Hacia dónde mira mientras ataca a la que está en `prey`.
func facing(prey: Vector2) -> Vector2:
	return prey


## Lo mismo en un invitado: `late` es lo que tardó en llegar el aviso.
func mirror(new_target: Vector2, late: float) -> void:
	_begin(new_target)
	_timer -= late


func advance(delta: float) -> void:
	if state == State.RESTING:
		return
	_timer -= delta
	if state == State.RUSHING:
		_rush(delta)
	if _timer > 0.0:
		return
	match state:
		State.WARNING:
			_fire()
		State.RUSHING:
			_crash()
		State.SPENT:
			cancel()


## Lo corta: vuelve a esperar.
func cancel() -> void:
	state = State.RESTING
	_timer = _rest_time()
	_owner.rushing = false


## Tiene algo marcado en el piso.
func is_warning() -> bool:
	return state == State.WARNING and _owner.alive


## Si lo que está por pegar alcanza ese lugar, con `margin` píxeles de más.
func threatens(point: Vector2, margin: float) -> bool:
	if not _owner.alive or (state != State.WARNING and state != State.RUSHING):
		return false
	match _owner.type:
		Enemy.Type.ARMORED:
			var offset := point - _owner.position
			return offset.dot(_way) > -margin and offset.dot(_way) < GameConfig.ELITE_CHARGE_LENGTH + margin \
					and absf(offset.cross(_way)) < _lane() / 2.0 + margin
		Enemy.Type.BROOD_CARRIER:
			for i in BOMBS:
				if point.distance_to(_bomb_place(i)) < GameConfig.ELITE_ACID_RADIUS + margin:
					return true
			return false
	return point.distance_to(target) < GameConfig.ELITE_HEX_RADIUS + margin


func _rest_time() -> float:
	return GameConfig.ELITE_ATTACK_WAIT


func _attack_range() -> float:
	match _owner.type:
		Enemy.Type.ARMORED:
			return GameConfig.ELITE_CHARGE_RANGE
		Enemy.Type.BROOD_CARRIER:
			return GameConfig.ELITE_ACID_RANGE
	return GameConfig.ELITE_HEX_RANGE


func _begin(prey: Vector2) -> void:
	target = prey
	_way = _owner.position.direction_to(prey)
	if _way == Vector2.ZERO:
		_way = Vector2.RIGHT
	state = State.WARNING
	_owner.rushing = false
	if _owner is ArmoredZombie:
		_owner.facing = _way.angle()
	_total = _warning_time()
	_timer = _total


## Cuánto avisa.
func _warning_time() -> float:
	match _owner.type:
		Enemy.Type.ARMORED:
			return GameConfig.ELITE_CHARGE_WARNING
		Enemy.Type.BROOD_CARRIER:
			return GameConfig.ELITE_ACID_WARNING
	return GameConfig.ELITE_HEX_WARNING


func _fire() -> void:
	match _owner.type:
		Enemy.Type.ARMORED:
			state = State.RUSHING
			_timer = GameConfig.ELITE_CHARGE_LENGTH / GameConfig.ELITE_CHARGE_SPEED
			_owner.rushing = true
			return
		Enemy.Type.BROOD_CARRIER:
			for i in BOMBS:
				_drop_bomb(_bomb_place(i))
		_:
			_curse()
			_strike(target, GameConfig.ELITE_HEX_RADIUS, GameConfig.ELITE_HEX_DAMAGE)
			if _is_seen(target):
				_owner.effects.hex_burst(target, GameConfig.ELITE_HEX_RADIUS, HEX)
				Sound.play_explosion()
	cancel()


func _drop_bomb(center: Vector2) -> void:
	_strike(center, GameConfig.ELITE_ACID_RADIUS, GameConfig.ELITE_ACID_DAMAGE)
	if _is_seen(center):
		_owner.effects.toxic_splash(center, GameConfig.ELITE_ACID_RADIUS)
	# En un invitado el charco lo avisa el anfitrión
	if not _owner.mirrored:
		acid_fell.emit(center)


## Corre derecho hasta chocar con una camioneta o con el borde.
func _rush(delta: float) -> void:
	_dust_timer -= delta
	if _dust_timer <= 0.0 and _is_seen(_owner.position):
		_dust_timer = 0.03
		_owner.effects.charge_dust(_owner.position, _way)
	if _owner.mirrored:
		return
	var next := _owner.position + _way * GameConfig.ELITE_CHARGE_SPEED * delta
	_owner.position = _owner.clamped_to_world(next)
	if _owner.position != next:
		_timer = 0.0
	for player in players:
		if player.alive and player.collides_with_circle(_owner.position, _owner.size / 2.0 + 6.0):
			player.damage(_owner.contact_damage() * GameConfig.ELITE_CHARGE_DAMAGE, Enemy.NAMES[_owner.type])
			# Que no se sume el golpe del contacto en el mismo instante
			_owner.reset_damage_cooldown()
			_timer = 0.0


func _crash() -> void:
	state = State.SPENT
	_timer = GameConfig.ELITE_CHARGE_REST
	_owner.rushing = false
	if _is_seen(_owner.position):
		_owner.effects.heavy_landing(_owner.position, _lane())
		Sound.play_explosion()


func _strike(center: Vector2, radius: float, strength: float) -> void:
	if _owner.mirrored:
		return
	for player in players:
		if player.alive and center.distance_to(player.position) <= radius:
			player.damage(_owner.contact_damage() * strength, Enemy.NAMES[_owner.type])


## A las que agarra la maldición las deja engrilladas, salvo que la chapa reactiva frene el golpe.
func _curse() -> void:
	for player in players:
		if player.alive and not player.shield_ready and target.distance_to(player.position) <= GameConfig.ELITE_HEX_RADIUS:
			player.curse()


func _is_seen(center: Vector2) -> bool:
	return _owner.effects != null and Enemy.view.has_point(center)


func _bomb_place(index: int) -> Vector2:
	if index == 0:
		return target
	return target + _way.rotated(BOMB_SPREAD if index == 1 else -BOMB_SPREAD) * GameConfig.ELITE_ACID_GAP


## El ancho de la franja de la embestida.
func _lane() -> float:
	return _owner.size + 24.0


func draw_ground(item: CanvasItem) -> void:
	if not is_warning():
		return
	var progress := clampf(1.0 - _timer / _total, 0.0, 1.0)
	match _owner.type:
		Enemy.Type.ARMORED:
			_draw_lane(item, progress, GameConfig.ELITE_CHARGE_LENGTH, _lane())
		Enemy.Type.BROOD_CARRIER:
			for i in BOMBS:
				_draw_circle(item, _bomb_place(i), GameConfig.ELITE_ACID_RADIUS, progress)
				_draw_bomb(item, _bomb_place(i), progress)
		_:
			_draw_circle(item, target, GameConfig.ELITE_HEX_RADIUS, progress)
			var side := GameConfig.ELITE_HEX_RADIUS * 2.0
			item.draw_set_transform(target, progress * 2.4)
			DrawUtil.sprite(item, Atlas.RUNES, Rect2(-side / 2.0, -side / 2.0, side, side), Color(HEX, 0.45 + 0.55 * progress))
			item.draw_set_transform(Vector2.ZERO)


## El mismo aviso que usan los jefes: un disco fijo y otro que crece hasta el borde.
func _draw_circle(item: CanvasItem, center: Vector2, radius: float, progress: float) -> void:
	DrawUtil.disc(item, center, radius, Color(RED, 0.2))
	DrawUtil.disc(item, center, radius * progress, Color(RED, 0.26))


## Una franja que se va llenando, con flechas que dicen para dónde.
func _draw_lane(item: CanvasItem, progress: float, length: float, width: float) -> void:
	item.draw_set_transform(_owner.position, _way.angle())
	DrawUtil.rect(item, Rect2(0, -width / 2.0, length, width), Color(RED, 0.2))
	DrawUtil.rect(item, Rect2(0, -width / 2.0, length * progress, width), Color(RED, 0.26))
	for side: float in [-1.0, 1.0]:
		DrawUtil.rect(item, Rect2(0, side * width / 2.0 - 1.5, length, 3.0), Color(RED, 0.7))
	for i in range(1, int(length / CHEVRON_GAP)):
		var tip := _way * i * CHEVRON_GAP + _owner.position
		for side: float in [-1.0, 1.0]:
			item.draw_set_transform(tip, _way.angle() + side * 2.4)
			DrawUtil.rect(item, Rect2(0, -2.5, 26.0, 5.0), Color(RED, 0.75))
	item.draw_set_transform(Vector2.ZERO)


## La bomba que viene por el aire.
func _draw_bomb(item: CanvasItem, place: Vector2, progress: float) -> void:
	var flight := (progress - BOMB_LAUNCH) / (1.0 - BOMB_LAUNCH)
	if flight <= 0.0:
		return
	for i in 3:
		var back := maxf(0.0, flight - i * 0.05)
		var center := _owner.position.lerp(place, back) - Vector2(0, sin(back * PI) * BOMB_HEIGHT)
		DrawUtil.disc(item, center, 11.0 - i * 2.5, Color(ACID, 1.0 - i * 0.3))
