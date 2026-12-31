class_name FenceAttack
extends EliteAttack
## El cerco del electricista: clava tres postes alrededor de la camioneta y entre ellos pasa corriente. Uno de los tres
## lados está siempre apagado, por turnos, mientras el cerco gira y se achica: hay que salir por ahí. Mientras tanto él
## sigue caminando. Depende solo de dónde se clavó y del reloj, así que todos lo ven igual.

const SPARK := Color(0.45, 0.85, 1.0)
const CORE := Color(0.92, 0.99, 1.0)
const OFF := Color(0.5, 0.55, 0.6, 0.55)
const POSTS := 3
const ARC_STEP := 24.0
## Desde qué altura caen los postes.
const DROP := 260.0

## De cada camioneta, cuánto falta para que la pueda volver a agarrar.
var _waits := PackedFloat32Array()
var _spark_timer := 0.0


func _attack_range() -> float:
	return GameConfig.FENCE_RANGE


func _warning_time() -> float:
	return GameConfig.FENCE_WARNING


func _begin(prey: Vector2) -> void:
	super(prey)
	_waits.resize(players.size())
	_waits.fill(0.0)


func _fire() -> void:
	state = State.RUSHING
	_timer = GameConfig.FENCE_TIME
	if _is_seen(target):
		for i in POSTS:
			_owner.effects.lightning(_post(i), _post(i + 1))
		_owner.effects.add_shake(2.0)
		Sound.play_explosion()


func _is_rooted() -> bool:
	return state == State.WARNING


func _rush(delta: float) -> void:
	_spark_timer -= delta
	if _spark_timer <= 0.0 and _is_seen(target):
		_spark_timer = 0.16
		var side := randi() % POSTS
		if side != _open_side():
			_owner.effects.lightning(_post(side), _post(side + 1))
	if _owner.mirrored:
		return
	for i in mini(players.size(), _waits.size()):
		_waits[i] -= delta
		if players[i].alive and _waits[i] <= 0.0 and _touches(players[i].position, GameConfig.FENCE_REACH):
			_waits[i] = GameConfig.FENCE_GRAZE
			players[i].damage(_owner.contact_damage() * GameConfig.FENCE_DAMAGE, Enemy.NAMES[_owner.type])


func _crash() -> void:
	cancel()


func is_warning() -> bool:
	return (state == State.WARNING or state == State.RUSHING) and _owner.alive


func threatens(point: Vector2, margin: float) -> bool:
	return is_warning() and _touches(point, GameConfig.FENCE_REACH + margin)


## Si está pisando algún lado con corriente.
func _touches(point: Vector2, reach: float) -> bool:
	for i in POSTS:
		if i != _open_side() and Boss.distance_to_line(point, _post(i), _post(i + 1)) < reach:
			return true
	return false


## Cuánto lleva prendido.
func _elapsed() -> float:
	return GameConfig.FENCE_TIME - _timer if state == State.RUSHING else 0.0


func _open_side() -> int:
	return int(_elapsed() / GameConfig.FENCE_SWITCH) % POSTS


func _post(index: int) -> Vector2:
	var elapsed := _elapsed()
	var radius := lerpf(GameConfig.FENCE_RADIUS, GameConfig.FENCE_RADIUS_END, elapsed / GameConfig.FENCE_TIME)
	return target + _way.rotated(index * TAU / POSTS + elapsed * GameConfig.FENCE_SPIN) * radius


func draw_ground(item: CanvasItem) -> void:
	if not is_warning():
		return
	var progress := clampf(1.0 - _timer / _total, 0.0, 1.0) if state == State.WARNING else 1.0
	for i in POSTS:
		_draw_side(item, _post(i), _post(i + 1), i == _open_side(), progress)
	for i in POSTS:
		_draw_post(item, _post(i), progress)
	item.draw_set_transform(Vector2.ZERO)


func _draw_side(item: CanvasItem, from: Vector2, to: Vector2, is_open: bool, progress: float) -> void:
	var length := from.distance_to(to)
	var way := from.direction_to(to)
	item.draw_set_transform(from, way.angle())
	if is_open:
		# Apagado: una línea de puntos por la que se puede pasar
		var at := 14.0
		while at < length:
			DrawUtil.rect(item, Rect2(at, -2.0, 12.0, 4.0), OFF)
			at += 26.0
		return
	if state == State.WARNING:
		DrawUtil.rect(item, Rect2(0, -GameConfig.FENCE_REACH, length, GameConfig.FENCE_REACH * 2.0), Color(RED, 0.12 + 0.12 * progress))
		DrawUtil.rect(item, Rect2(0, -2.0, length * progress, 4.0), Color(SPARK, 0.9))
		return
	DrawUtil.rect(item, Rect2(0, -GameConfig.FENCE_REACH, length, GameConfig.FENCE_REACH * 2.0), Color(SPARK, 0.16))
	# El arco: tramos quebrados que cambian varias veces por segundo
	var beat := int(_elapsed() * 18.0)
	var start := Vector2.ZERO
	var step_count := maxi(2, int(length / ARC_STEP))
	for i in step_count:
		var end := Vector2(length * (i + 1.0) / step_count, 0.0 if i == step_count - 1 else (hash(i * 31 + beat) % 21) - 10.0)
		item.draw_set_transform(from + start.rotated(way.angle()), way.angle() + start.angle_to_point(end))
		var piece := start.distance_to(end)
		DrawUtil.rect(item, Rect2(-1, -4.5, piece + 2.0, 9.0), Color(SPARK, 0.4))
		DrawUtil.rect(item, Rect2(-1, -1.5, piece + 2.0, 3.0), CORE)
		start = end


## El poste cae del cielo y se clava; prendido, tiene una esfera que brilla en la punta.
func _draw_post(item: CanvasItem, place: Vector2, progress: float) -> void:
	var fall := clampf(progress / 0.45, 0.0, 1.0)
	item.draw_set_transform(place)
	DrawUtil.oval(item, Rect2(-16.0 * fall, -8.0 * fall, 32.0 * fall, 16.0 * fall), Color(0, 0, 0, 0.5))
	item.draw_set_transform(place - Vector2(0, (1.0 - fall) * DROP))
	DrawUtil.rect(item, Rect2(-5, -44, 10, 46), Color(0.1, 0.1, 0.12))
	DrawUtil.rect(item, Rect2(-3, -43, 4, 44), Color(0.42, 0.44, 0.5))
	for i in 3:
		DrawUtil.rect(item, Rect2(-8, -38 + i * 10, 16, 4), Color(0.72, 0.36, 0.14))
	var glow := 0.35 if state == State.WARNING else 0.75 + 0.25 * sin(_elapsed() * 30.0)
	DrawUtil.disc(item, Vector2(0, -48), 19.0, Color(SPARK, 0.35 * glow))
	DrawUtil.disc(item, Vector2(0, -48), 9.0, SPARK.lerp(CORE, glow))
