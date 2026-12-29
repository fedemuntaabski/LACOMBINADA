class_name ScrapMines
extends Weapon
## Tira minas en el camino del zombi más cercano, nunca debajo de la camioneta.

## Lo que ocupa una mina: ninguna cae cortada por el borde del mapa.
const EDGE := 12.0
const GOLDEN_ANGLE := PI * (3.0 - sqrt(5.0))
## En una esquina entra uno de cada cuatro ángulos: con esto sobra.
const MAX_TURNS := 16

## Cuántas veces tiró. Para qué lado se abre sale de esta cuenta y no del azar: las armas se simulan también en la
## computadora de cada invitado, y así todos ven caer la mina en el mismo lugar (o casi: allá el zombi es un reflejo).
var _throws := 0

## Las que siguen en el piso, de la más vieja a la más nueva.
var _mines: Array[ScrapMine] = []


func _init() -> void:
	_setup(Type.SCRAP_MINES, GameConfig.MINE_DAMAGE, GameConfig.MINE_RANGE, GameConfig.MINE_FIRE_DELAY)
	impact_area = GameConfig.MINE_EXPLOSION_RADIUS


func _shoot(origin: Vector2, targets: Array[Enemy]) -> Array[Projectile]:
	var shots: Array[Projectile] = []
	for i in range(_mines.size() - 1, -1, -1):
		if not _mines[i].active:
			_mines.remove_at(i)
	var count := GameConfig.MINE_EVOLUTION_COUNT if evolved else 1
	var gap := GameConfig.MINE_EVOLUTION_GAP if evolved else 0.0
	var center := _landing(origin, gap, targets[0])
	for i in count:
		var place := center + Vector2.from_angle(aim_angle + TAU * i / count) * gap
		var mine := ScrapMine.new(origin, place, damage, impact_area)
		if evolved:
			mine.damage *= GameConfig.MINE_EVOLUTION_DAMAGE
			mine.chains = true
		if special:
			mine.chill = GameConfig.MINE_CHILL_TIME
			mine.damage *= GameConfig.MINE_SPECIAL_DAMAGE
		_mines.append(mine)
		shots.append(mine)
	while _mines.size() > GameConfig.MINE_MAX_COUNT:
		_mines.pop_front().remove()
	return shots


## El medio del próximo tiro: por donde va a estar `target`, que viene hacia acá, cuando la mina termine de armarse. Una va
## derecho, otra apenas a un lado y otra al otro, así no se amontonan. `gap` es lo que se abre el grupo: la más cercana
## tampoco queda debajo.
func _landing(origin: Vector2, gap: float, target: Enemy) -> Vector2:
	_throws += 1
	var nearest := GameConfig.MINE_THROW_MIN + gap
	var walked := target.speed * (GameConfig.MINE_THROW_TIME + GameConfig.MINE_ARM_TIME)
	var distance := clampf(origin.distance_to(target.position) - walked, nearest, maxf(nearest, GameConfig.MINE_THROW_MAX))
	var side := (_throws % 3 - 1) * deg_to_rad(GameConfig.MINE_THROW_SPREAD)
	var away := Vector2.from_angle(origin.angle_to_point(target.position) + side) * distance
	# Si cae afuera del mapa sigue girando hasta entrar: recortarla la dejaría debajo del vehículo
	var limit := Rect2(Vector2.ZERO, Arena.size).grow(-gap - EDGE)
	for i in MAX_TURNS:
		if limit.has_point(origin + away):
			break
		away = away.rotated(GOLDEN_ANGLE)
	return origin + away
