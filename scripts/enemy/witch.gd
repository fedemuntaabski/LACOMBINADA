class_name Witch
extends Enemy
## Lo que comparten las dos brujas: pelean de lejos, escondidas detrás de la horda.
##
## Varias veces por segundo le ponen puntaje a quedarse quietas o a caminar hacia cada uno de ocho lados, y eligen el
## mejor: ni muy cerca ni muy lejos de la camioneta, con zombis en el medio y despegadas de los bordes. Por eso, si las
## arrinconan, se escapan de costado. Son más lentas que cualquier vehículo: el que las persigue las alcanza.

## Entró en la pantalla por primera vez.
signal seen

## Cada cuánto elige hacia dónde ir. Recorrer a toda la horda en cada cuadro es caro.
const THINK_TIME := 0.2
const WAYS := 8
## Cuánto mira para adelante, en píxeles.
const LOOK := 130.0
## Lo que pesa cada cosa, en píxeles de distancia: que la tapen, no acercarse a un borde y no cambiar de idea.
const COVER_WEIGHT := 130.0
const EDGE_WEIGHT := 280.0
const HABIT := 14.0
## Estar demasiado cerca es peor que estar demasiado lejos.
const CLOSE_WEIGHT := 1.6

## La lista del administrador, compartida: siempre está al día.
var allies: Array[Enemy] = []

## Hacia dónde camina, o cero si se queda.
var _way := Vector2.ZERO
var _think_timer := 0.0
var _was_seen := false


func _keep_away(delta: float, prey: Vector2) -> void:
	_think_timer -= delta
	if _think_timer <= 0.0:
		_think_timer = THINK_TIME
		_way = _choose_way(prey)
	var here := get_position()
	if _way == Vector2.ZERO:
		_animate_walk(prey - here, 0.0)
		return
	var advance := minf(speed, GameConfig.WITCH_TOP_SPEED) * delta
	set_position((here + _way * advance).clamp(_low_limit, _high_limit))
	_animate_walk(_way, advance)


func _choose_way(prey: Vector2) -> Vector2:
	var here := get_position()
	var mine := here - prey
	# El grupo que la tapa: los zombis que están de su lado de la camioneta
	var cover := Vector2.ZERO
	var count := 0
	for enemy in allies:
		var offset := enemy.get_position() - prey
		if offset.dot(mine) > 0.0 and enemy.alive and enemy.type != Type.BUFFER and enemy.type != Type.SUMMONER:
			cover += offset
			count += 1
	var depth := cover.length() / count if count > 0 else 0.0
	var ideal := clampf(depth + GameConfig.WITCH_COVER_GAP, GameConfig.WITCH_NEAR, GameConfig.WITCH_FAR)
	cover = cover.normalized() if count > 0 else mine.normalized()
	var best := Vector2.ZERO
	var best_score := _score(here, prey, cover, ideal) + HABIT
	for i in WAYS:
		var way := Vector2.from_angle(i * TAU / WAYS)
		var score := _score(here + way * LOOK, prey, cover, ideal) + (HABIT if way == _way else 0.0)
		if score > best_score:
			best_score = score
			best = way
	return best


## Qué tan bueno es un lugar para ella: cero es perfecto.
func _score(place: Vector2, prey: Vector2, cover: Vector2, ideal: float) -> float:
	var offset := place - prey
	var gap := offset.length()
	var score := ideal - gap if gap > ideal else (gap - ideal) * CLOSE_WEIGHT
	score -= (1.0 - offset.dot(cover) / maxf(gap, 1.0)) * COVER_WEIGHT
	var low := place - _low_limit
	var high := _high_limit - place
	score -= maxf(0.0, 1.0 - minf(low.x, high.x) / GameConfig.WITCH_EDGE) * EDGE_WEIGHT
	return score - maxf(0.0, 1.0 - minf(low.y, high.y) / GameConfig.WITCH_EDGE) * EDGE_WEIGHT


func _check_seen() -> void:
	if not _was_seen and view.grow(-DRAW_MARGIN).has_point(position):
		_was_seen = true
		seen.emit()
