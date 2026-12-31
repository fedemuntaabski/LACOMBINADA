class_name AimAttack
extends EliteAttack
## La puntería del cazador: una línea que sigue a la camioneta, queda fija un instante y salen los tiros por ahí.

## Un tiro sale desde ahí.
signal shot_fired(from: Vector2, angle: float, damage: float)

## Del centro a la boca de la escopeta.
const MUZZLE := 34.0
const LINE := Color(1.0, 0.16, 0.1)

var _damage := 0.0
var _shots_left := 0


func _init(owner: Enemy, shot_damage: float) -> void:
	super(owner)
	_damage = shot_damage


func _attack_range() -> float:
	return GameConfig.HUNTER_RANGE


func _warning_time() -> float:
	return GameConfig.HUNTER_AIM_TIME


func _rest_time() -> float:
	return GameConfig.HUNTER_WAIT


func _fire() -> void:
	state = State.RUSHING
	_timer = 0.0
	_shots_left = GameConfig.HUNTER_SHOTS


## Tira plantado en el lugar.
func _rush(_delta: float) -> void:
	pass


## Un tiro cada tanto, abriéndose apenas.
func _crash() -> void:
	_shots_left -= 1
	var side := _shots_left - (GameConfig.HUNTER_SHOTS - 1) / 2.0
	var angle := _way.angle() + side * GameConfig.HUNTER_SPREAD
	shot_fired.emit(_owner.position + _way * MUZZLE, angle, _owner.boosted(_damage))
	if _shots_left <= 0:
		cancel()
	else:
		_timer = GameConfig.HUNTER_SHOT_GAP


func threatens(point: Vector2, margin: float) -> bool:
	if not is_warning():
		return false
	var offset := point - _owner.position
	return offset.dot(_way) > 0.0 and absf(offset.cross(_way)) < 18.0 + margin


func facing(prey: Vector2) -> Vector2:
	return prey if state == State.RESTING else _owner.position + _way


func draw_ground(item: CanvasItem) -> void:
	if not is_warning():
		return
	var progress := clampf(1.0 - _timer / _total, 0.0, 1.0)
	item.draw_set_transform(_owner.position, _way.angle())
	DrawUtil.rect(item, Rect2(MUZZLE, -5.0 * (1.0 - progress) - 1.0, GameConfig.HUNTER_LINE - MUZZLE, 10.0 * (1.0 - progress) + 2.0), Color(LINE, 0.14 + 0.2 * progress))
	DrawUtil.rect(item, Rect2(MUZZLE, -1.0, GameConfig.HUNTER_LINE - MUZZLE, 2.0), Color(LINE, 0.35 + 0.6 * progress))
	item.draw_set_transform(Vector2.ZERO)
