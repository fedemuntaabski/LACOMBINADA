class_name ScrapMines
extends Weapon
## Suelta minas donde está la camioneta cuando hay zombis cerca.

## Las que siguen en el piso, de la más vieja a la más nueva.
var _mines: Array[ScrapMine] = []


func _init() -> void:
	_setup(Type.SCRAP_MINES, GameConfig.MINE_DAMAGE, GameConfig.MINE_RANGE, GameConfig.MINE_FIRE_DELAY)
	impact_area = GameConfig.MINE_EXPLOSION_RADIUS


func _shoot(origin: Vector2, _targets: Array[Enemy]) -> Array[Projectile]:
	var shots: Array[Projectile] = []
	for i in range(_mines.size() - 1, -1, -1):
		if not _mines[i].active:
			_mines.remove_at(i)
	var count := GameConfig.MINE_EVOLUTION_COUNT if evolved else 1
	for i in count:
		var place := origin
		if evolved:
			place += Vector2.from_angle(aim_angle + TAU * i / count) * GameConfig.MINE_EVOLUTION_GAP
		var mine := ScrapMine.new(place, damage, impact_area)
		if evolved:
			mine.damage *= GameConfig.MINE_EVOLUTION_DAMAGE
			mine.chains = true
		if special:
			mine.chill = GameConfig.MINE_CHILL_TIME
		_mines.append(mine)
		shots.append(mine)
	while _mines.size() > GameConfig.MINE_MAX_COUNT:
		_mines.pop_front().remove()
	return shots
