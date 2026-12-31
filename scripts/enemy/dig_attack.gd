class_name DigAttack
extends EliteAttack
## El sepulturero cava, corre bajo tierra hacia la camioneta más cercana y revienta el piso donde está, con unos zombis que
## salen con él. Dónde va a salir lo decide el anfitrión cuando llega, y lo cuenta con un segundo aviso.

const SOIL := Color(0.27, 0.18, 0.1)
const SOIL_LIGHT := Color(0.46, 0.33, 0.19)
const GHOST := Color(0.55, 1.0, 0.4)
const CLODS := 12

var _is_digging := false


func _attack_range() -> float:
	return GameConfig.DIG_RANGE


func _warning_time() -> float:
	return GameConfig.DIG_SINK_TIME


## Bajo tierra, el segundo aviso es dónde sale.
func mirror(new_target: Vector2, late: float) -> void:
	if state == State.RESTING:
		super(new_target, late)
	elif state != State.SPENT:
		_surface(new_target)


## Mientras se hunde: después no queda nada a la vista más que el montículo que avanza.
func _begin(prey: Vector2) -> void:
	super(prey)
	_is_digging = true
	if _is_seen(_owner.position):
		_owner.effects.heavy_landing(_owner.position, 60.0)


func _fire() -> void:
	state = State.RUSHING
	_timer = GameConfig.DIG_RUN_TIME
	_owner.airborne = true
	_owner.rushing = true
	_owner.queue_redraw()


func advance(delta: float) -> void:
	super(delta)
	if state == State.WARNING or state == State.SPENT:
		_owner.queue_redraw()


func _rush(delta: float) -> void:
	_dust_timer -= delta
	if _dust_timer <= 0.0 and _is_seen(_owner.position):
		_dust_timer = 0.05
		_owner.effects.charge_dust(_owner.position, _way)
	if _owner.mirrored:
		# Hasta que avisen dónde sale, sigue cavando
		_timer = maxf(_timer, 0.1)
		return
	var prey := Player.closest(players, _owner.position)
	if prey == null:
		return
	_way = _owner.position.direction_to(prey.position)
	_owner.position = _owner.clamped_to_world(_owner.position.move_toward(prey.position, GameConfig.DIG_SPEED * delta))
	if _owner.position.distance_to(prey.position) < 12.0:
		_timer = 0.0


func _crash() -> void:
	_surface(_owner.position)
	warned.emit(_owner, target)


func _surface(center: Vector2) -> void:
	target = center
	state = State.SPENT
	_total = GameConfig.DIG_RISE_WARNING
	_timer = _total
	_owner.rushing = false
	_owner.airborne = true
	if not _owner.mirrored:
		_owner.position = center


func cancel() -> void:
	if state == State.SPENT:
		_strike(target, GameConfig.DIG_RADIUS, GameConfig.DIG_DAMAGE)
		if _is_seen(target):
			_owner.effects.earthquake(target, GameConfig.DIG_RADIUS)
			Sound.play_explosion()
		if not _owner.mirrored and _owner is SoloElite:
			_owner.call_brood()
	_owner.airborne = false
	_is_digging = false
	super()
	_owner.queue_redraw()


func is_warning() -> bool:
	return state != State.RESTING and _owner.alive


func is_buried() -> bool:
	return state == State.RUSHING or state == State.SPENT


## Cuánto se hundió, de 0 a 1.
func depth() -> float:
	if state == State.WARNING:
		return clampf(1.0 - _timer / _total, 0.0, 0.99)
	return 1.0 if is_buried() else 0.0


func threatens(point: Vector2, margin: float) -> bool:
	return state == State.SPENT and _owner.alive and point.distance_to(target) < GameConfig.DIG_RADIUS + margin


func draw_ground(item: CanvasItem) -> void:
	if not is_warning():
		return
	var center := target if state == State.SPENT else _owner.position
	if state == State.SPENT:
		var progress := clampf(1.0 - _timer / _total, 0.0, 1.0)
		_draw_circle(item, center, GameConfig.DIG_RADIUS, progress)
		# La tierra se raja y asoma una luz
		for i in 9:
			item.draw_set_transform(center, i * TAU / 9.0 + (i % 3) * 0.17)
			var length := GameConfig.DIG_RADIUS * progress * (0.75 + 0.14 * (i % 4))
			DrawUtil.rect(item, Rect2(0, -5.5, length, 11.0), SOIL.darkened(0.6))
			DrawUtil.rect(item, Rect2(0, -2.5, length * 0.9, 5.0), Color(GHOST, 0.35 + 0.65 * progress))
		item.draw_set_transform(center + Vector2(sin(_timer * 70.0), cos(_timer * 57.0)) * 3.0 * progress)
	else:
		item.draw_set_transform(center)
	var size := 30.0 * (depth() if state == State.WARNING else 1.0)
	DrawUtil.oval(item, Rect2(-size * 1.3, -size * 0.75, size * 2.6, size * 1.5), SOIL.darkened(0.45))
	for i in CLODS:
		var way := Vector2.from_angle(i * TAU / CLODS) * Vector2(1.0, 0.6)
		DrawUtil.disc(item, way * size * 0.85, size * (0.26 + 0.07 * (i % 3)), SOIL if i % 2 else SOIL_LIGHT)
	DrawUtil.disc(item, Vector2(0, -size * 0.18), size * 0.55, SOIL)
	DrawUtil.disc(item, Vector2(-size * 0.12, -size * 0.3), size * 0.34, SOIL_LIGHT)
	item.draw_set_transform(Vector2.ZERO)
