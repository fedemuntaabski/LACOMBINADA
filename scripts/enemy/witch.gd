class_name Witch
extends Enemy
## Lo que comparten las brujas: pelean de lejos, escondidas detrás de la horda.
##
## Varias veces por segundo le ponen puntaje a quedarse quietas o a caminar hacia cada uno de ocho lados, y eligen el
## mejor: ni muy cerca ni muy lejos de la camioneta, con zombis en el medio, separadas de las demás brujas y
## despegadas de los bordes. Por eso, si las
## arrinconan, se escapan de costado. Son más lentas que cualquier vehículo: el que las persigue las alcanza.

## Cada cuánto elige hacia dónde ir. Recorrer a toda la horda en cada cuadro es caro.
const THINK_TIME := 0.2
const WAYS := 8
## Cuánto mira para adelante, en píxeles.
const LOOK := 130.0
## Lo que pesa cada cosa, en píxeles de distancia: que la tapen, no acercarse a un borde y no cambiar de idea.
const COVER_WEIGHT := 130.0
const EDGE_WEIGHT := 280.0
## Estar encima de otra bruja. Baja de a poco hasta GameConfig.WITCH_GAP.
const CROWD_WEIGHT := 800.0
const HABIT := 14.0
## Estar demasiado cerca es peor que estar demasiado lejos.
const CLOSE_WEIGHT := 1.6
## Lo que se le suma a cada píxel más allá de GameConfig.WITCH_FAR.
const FAR_WEIGHT := 1.5

## La lista del administrador, compartida: siempre está al día.
var allies: Array[Enemy] = []

## Hacia dónde camina, o cero si se queda.
var _way := Vector2.ZERO
var _think_timer := 0.0
## Dónde están las demás brujas: se llena al pensar, y siempre mide lo mismo para no pedir memoria.
var _sisters := PackedVector2Array()
var _sister_count := 0


func _init() -> void:
	_sisters.resize(GameConfig.WITCH_MAX_ALIVE)


## Se cortó su magia: cada una suelta a los suyos. Corre al morir y, en un invitado, cuando desaparece.
func break_spell() -> void:
	pass


func _die() -> void:
	if alive:
		break_spell()
	super()


## Toda su magia estalla: se ve desde lejos que cayó una bruja. `reach` es hasta dónde llegaba.
func _burst(reach: float, color: Color) -> void:
	if effects != null and view.has_point(position):
		effects.spell_end(position, reach, color)
		Sound.play_explosion()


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
	_sister_count = 0
	for enemy in allies:
		var place := enemy.get_position()
		var offset := place - prey
		if enemy.type == Type.BUFFER or enemy.type == Type.SUMMONER:
			if enemy != self and enemy.alive and _sister_count < _sisters.size():
				_sisters[_sister_count] = place
				_sister_count += 1
		elif offset.dot(mine) > 0.0 and enemy.alive:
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
	# Que por separarse no terminen lejos de la pelea
	score -= maxf(0.0, gap - GameConfig.WITCH_FAR) * FAR_WEIGHT
	for i in _sister_count:
		# Al cuadrado: la que quedó entre dos se corre al medio, y la más cercana pesa mucho más
		var crowding := maxf(0.0, 1.0 - place.distance_to(_sisters[i]) / GameConfig.WITCH_GAP)
		score -= crowding * crowding * CROWD_WEIGHT
	var low := place - _low_limit
	var high := _high_limit - place
	score -= maxf(0.0, 1.0 - minf(low.x, high.x) / GameConfig.WITCH_EDGE) * EDGE_WEIGHT
	return score - maxf(0.0, 1.0 - minf(low.y, high.y) / GameConfig.WITCH_EDGE) * EDGE_WEIGHT
