class_name LootManager
extends Node2D
## Los surtidores, la chatarra y los orbes de experiencia que hay en el mapa.

signal item_added(kind: Kind, center: Vector2)
signal orb_added(orb: XPOrb)
## Se juntó el que estaba en ese lugar de su lista.
signal taken(kind: Kind, index: int)

enum Kind { STATION, SCRAP, ORB }

## Distancia de los surtidores a los costados.
const STATION_MARGIN := 170.0
const SCRAP_DRAW_SIZE := Vector2(50, 50)

## Los surtidores no se mueven ni se gastan. Los demás se juntan.
var stations: Array[FuelStation] = []
## Centros de la chatarra.
var scrap: Array[Vector2] = []
var orbs: Array[XPOrb] = []

## Las camionetas de la partida: cada orbe va hacia la más cercana. Con más camionetas aparecen más cosas.
var players: Array[Player] = []
## En la computadora de un invitado no aparece nada solo: avisa el anfitrión.
var mirrored := false

var _scrap_timer := 0.0
var _next_scrap := 0.0


func _init() -> void:
	_place_stations()
	for i in GameConfig.SCRAP_INITIAL_SPAWN:
		scrap.append(_random_point(GameConfig.SCRAP_SIZE))
	_schedule_scrap()


func step(delta: float) -> void:
	if not mirrored:
		_spawn_items(delta * maxi(1, players.size()))
		for station in stations:
			station.step(delta, players)
	if players.size() == 1:
		var player := players[0]
		for orb in orbs:
			orb.step(delta, player.position, player.magnet_reach)
	else:
		for orb in orbs:
			var player := Player.closest(players, orb.position)
			if player != null:
				orb.step(delta, player.position, player.magnet_reach)
	for station in stations:
		station.refresh()
	queue_redraw()


func _spawn_items(delta: float) -> void:
	_scrap_timer += delta
	var crew := maxi(1, players.size())
	if _scrap_timer >= _next_scrap and scrap.size() < GameConfig.SCRAP_MAX_ON_MAP * crew:
		add_item(Kind.SCRAP, _random_point(GameConfig.SCRAP_SIZE))
		_schedule_scrap()


func add_item(kind: Kind, center: Vector2) -> void:
	if kind == Kind.STATION:
		_add_station(center)
	else:
		scrap.append(center)
	item_added.emit(kind, center)


## Saca lo que se juntó. Con un lugar que no existe no hace nada.
func remove(kind: Kind, index: int) -> void:
	if kind == Kind.ORB:
		if index < orbs.size():
			orbs.remove_at(index)
	elif kind == Kind.SCRAP and index < scrap.size():
		scrap.remove_at(index)


func spawn_xp_orb(center: Vector2, value: int, rarity: XPOrb.Rarity) -> void:
	var orb := XPOrb.new(center + Vector2(randf_range(-10, 10), randf_range(-10, 10)), value, rarity)
	orbs.append(orb)
	orb_added.emit(orb)


## La camioneta junta todo lo que toca. Devuelve la experiencia, que es de todo el equipo.
func collect(player: Player) -> int:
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


func _add_station(center: Vector2) -> void:
	var station := FuelStation.new(center)
	stations.append(station)
	add_child(station)


## Los del anfitrión reemplazan a los que se inventó esta computadora.
func clear_stations() -> void:
	for station in stations:
		station.queue_free()
	stations.clear()


## Repartidos: la arena se corta en columnas y va uno en cada una, alternando arriba y abajo.
func _place_stations() -> void:
	var count := GameConfig.STATION_COUNT + (Arena.crew - 1) * GameConfig.STATION_PER_TRUCK
	var column := (Arena.size.x - 2.0 * STATION_MARGIN) / count
	var is_top := randf() < 0.5
	for i in count:
		var x := STATION_MARGIN + column * (i + randf_range(0.25, 0.75))
		var y := randf_range(0.16, 0.36) * Arena.size.y
		_add_station(Vector2(x, y if is_top else Arena.size.y - y))
		is_top = not is_top


## El surtidor que conviene desde ahí: el más cercano de los que cargan o, si no hay, de los que faltan armar.
func best_station(from: Vector2) -> FuelStation:
	var best: FuelStation = null
	var best_score := INF
	for station in stations:
		var score := from.distance_to(station.position)
		if station.resting:
			score += 100000.0
		elif not station.is_built():
			score += 400.0
		if score < best_score:
			best = station
			best_score = score
	return best


func _schedule_scrap() -> void:
	_scrap_timer = 0.0
	_next_scrap = randf_range(GameConfig.SCRAP_SPAWN_INTERVAL_MIN, GameConfig.SCRAP_SPAWN_INTERVAL_MAX)


func _draw() -> void:
	for center in scrap:
		DrawUtil.sprite(self, Atlas.SHADOW, Rect2(center + Vector2(-26, 2), Vector2(54, 26)))
		DrawUtil.sprite(self, Atlas.SCRAP, Rect2(center - SCRAP_DRAW_SIZE / 2.0, SCRAP_DRAW_SIZE))
	for orb in orbs:
		if Enemy.view.has_point(orb.position):
			orb.draw_on(self)
