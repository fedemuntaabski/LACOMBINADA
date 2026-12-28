class_name LootManager
extends Node2D
## Combustible, chatarra y orbes de experiencia tirados en el mapa.

signal item_added(kind: Kind, center: Vector2)
signal orb_added(orb: XPOrb)
## Se juntó el que estaba en ese lugar de su lista.
signal taken(kind: Kind, index: int)

enum Kind { FUEL, SCRAP, ORB }

const FUEL_DRAW_SIZE := Vector2(58, 58)
const SCRAP_DRAW_SIZE := Vector2(50, 50)

## Centros de lo que hay en el mapa.
var fuel: Array[Vector2] = []
var scrap: Array[Vector2] = []
var orbs: Array[XPOrb] = []

## Las camionetas de la partida: cada orbe va hacia la más cercana. Con más camionetas aparecen más cosas.
var players: Array[Player] = []
## En la computadora de un invitado no aparece nada solo: avisa el anfitrión.
var mirrored := false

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


func step(delta: float) -> void:
	if not mirrored:
		_spawn_items(delta * maxi(1, players.size()))
	if players.size() == 1:
		var player := players[0]
		for orb in orbs:
			orb.step(delta, player.position, player.magnet_reach)
	else:
		for orb in orbs:
			var player := Player.closest(players, orb.position)
			if player != null:
				orb.step(delta, player.position, player.magnet_reach)
	queue_redraw()


func _spawn_items(delta: float) -> void:
	_fuel_timer += delta
	_scrap_timer += delta
	var crew := maxi(1, players.size())
	if _fuel_timer >= _next_fuel and fuel.size() < GameConfig.FUEL_MAX_ON_MAP * crew:
		add_item(Kind.FUEL, _random_point(GameConfig.FUEL_SIZE))
		_schedule_fuel()
	if _scrap_timer >= _next_scrap and scrap.size() < GameConfig.SCRAP_MAX_ON_MAP * crew:
		add_item(Kind.SCRAP, _random_point(GameConfig.SCRAP_SIZE))
		_schedule_scrap()


func add_item(kind: Kind, center: Vector2) -> void:
	(fuel if kind == Kind.FUEL else scrap).append(center)
	item_added.emit(kind, center)


## Saca lo que se juntó. Con un lugar que no existe no hace nada.
func remove(kind: Kind, index: int) -> void:
	if kind == Kind.ORB:
		if index < orbs.size():
			orbs.remove_at(index)
	else:
		var items := fuel if kind == Kind.FUEL else scrap
		if index < items.size():
			items.remove_at(index)


func spawn_xp_orb(center: Vector2, value: int, rarity: XPOrb.Rarity) -> void:
	var orb := XPOrb.new(center + Vector2(randf_range(-10, 10), randf_range(-10, 10)), value, rarity)
	orbs.append(orb)
	orb_added.emit(orb)


## La camioneta junta todo lo que toca. Devuelve la experiencia, que es de todo el equipo.
func collect(player: Player) -> int:
	for i in range(fuel.size() - 1, -1, -1):
		if player.contains_point(fuel[i]):
			fuel.remove_at(i)
			taken.emit(Kind.FUEL, i)
			player.add_fuel(GameConfig.FUEL_RESTORE_AMOUNT)
	for i in range(scrap.size() - 1, -1, -1):
		if player.contains_point(scrap[i]):
			scrap.remove_at(i)
			taken.emit(Kind.SCRAP, i)
			player.heal(GameConfig.SCRAP_HEAL_AMOUNT)
	var center := player.position
	var reach := Player.REACH + XPOrb.RADIUS
	var experience := 0
	for i in range(orbs.size() - 1, -1, -1):
		if center.distance_squared_to(orbs[i].position) <= reach * reach and player.collides_with_circle(orbs[i].position, XPOrb.RADIUS):
			experience += orbs[i].value
			orbs.remove_at(i)
			taken.emit(Kind.ORB, i)
	return experience


func _random_point(size: float) -> Vector2:
	var margin := GameConfig.LOOT_SPAWN_MARGIN
	return Vector2(margin + randf() * (Arena.size.x - 2 * margin - size),
			margin + randf() * (Arena.size.y - 2 * margin - size)) + Vector2(size, size) / 2.0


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
