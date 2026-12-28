class_name LootManager
extends Node2D
## Combustible, chatarra y orbes de experiencia tirados en el mapa.

const FUEL_DRAW_SIZE := Vector2(58, 58)
const SCRAP_DRAW_SIZE := Vector2(50, 50)

## Centros de lo que hay en el mapa.
var fuel: Array[Vector2] = []
var scrap: Array[Vector2] = []
var orbs: Array[XPOrb] = []

## Desde dónde atrae la camioneta la experiencia.
var magnet_reach := GameConfig.XP_ORB_MAGNET_DISTANCE

var _fuel_timer := 0.0
var _scrap_timer := 0.0
var _next_fuel := 0.0
var _next_scrap := 0.0


func _init() -> void:
	for i in GameConfig.FUEL_INITIAL_SPAWN:
		fuel.append(_random_point(GameConfig.FUEL_SIZE))
	for i in GameConfig.SCRAP_INITIAL_SPAWN:
		scrap.append(_random_point(GameConfig.SCRAP_SIZE))
	_schedule_fuel()
	_schedule_scrap()


func step(delta: float, player_position: Vector2) -> void:
	_fuel_timer += delta
	_scrap_timer += delta
	if _fuel_timer >= _next_fuel and fuel.size() < GameConfig.FUEL_MAX_ON_MAP:
		fuel.append(_random_point(GameConfig.FUEL_SIZE))
		_schedule_fuel()
	if _scrap_timer >= _next_scrap and scrap.size() < GameConfig.SCRAP_MAX_ON_MAP:
		scrap.append(_random_point(GameConfig.SCRAP_SIZE))
		_schedule_scrap()
	for orb in orbs:
		orb.step(delta, player_position, magnet_reach)
	queue_redraw()


func spawn_xp_orb(center: Vector2, value: int, rarity: XPOrb.Rarity) -> void:
	orbs.append(XPOrb.new(center + Vector2(randf_range(-10, 10), randf_range(-10, 10)), value, rarity))


## La camioneta junta todo lo que toca.
func collect(player: Player) -> void:
	for i in range(fuel.size() - 1, -1, -1):
		if player.contains_point(fuel[i]):
			fuel.remove_at(i)
			player.add_fuel(GameConfig.FUEL_RESTORE_AMOUNT)
	for i in range(scrap.size() - 1, -1, -1):
		if player.contains_point(scrap[i]):
			scrap.remove_at(i)
			player.heal(GameConfig.SCRAP_HEAL_AMOUNT)
	var center := player.position
	var reach := Player.REACH + XPOrb.RADIUS
	for i in range(orbs.size() - 1, -1, -1):
		if center.distance_squared_to(orbs[i].position) <= reach * reach and player.collides_with_circle(orbs[i].position, XPOrb.RADIUS):
			var value := orbs[i].value
			orbs.remove_at(i)
			player.add_xp(value)


func _random_point(size: float) -> Vector2:
	var margin := GameConfig.LOOT_SPAWN_MARGIN
	return Vector2(margin + randf() * (GameConfig.WORLD_WIDTH - 2 * margin - size),
			margin + randf() * (GameConfig.WORLD_HEIGHT - 2 * margin - size)) + Vector2(size, size) / 2.0


func _schedule_fuel() -> void:
	_fuel_timer = 0.0
	_next_fuel = randf_range(GameConfig.FUEL_SPAWN_INTERVAL_MIN, GameConfig.FUEL_SPAWN_INTERVAL_MAX)


func _schedule_scrap() -> void:
	_scrap_timer = 0.0
	_next_scrap = randf_range(GameConfig.SCRAP_SPAWN_INTERVAL_MIN, GameConfig.SCRAP_SPAWN_INTERVAL_MAX)


func _draw() -> void:
	for center in fuel:
		DrawUtil.sprite(self, Atlas.SHADOW, Rect2(center + Vector2(-22, 8), Vector2(46, 24)))
		DrawUtil.sprite(self, Atlas.FUEL, Rect2(center - FUEL_DRAW_SIZE / 2.0, FUEL_DRAW_SIZE))
	for center in scrap:
		DrawUtil.sprite(self, Atlas.SHADOW, Rect2(center + Vector2(-26, 2), Vector2(54, 26)))
		DrawUtil.sprite(self, Atlas.SCRAP, Rect2(center - SCRAP_DRAW_SIZE / 2.0, SCRAP_DRAW_SIZE))
	for orb in orbs:
		if Enemy.view.has_point(orb.position):
			orb.draw_on(self)
