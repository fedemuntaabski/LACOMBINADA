class_name LootManager
extends Node2D
## Los surtidores, la chatarra y los orbes de experiencia que hay en el mapa.

signal item_added(kind: Kind, center: Vector2)
signal orb_added(orb: XPOrb)
## Se juntó el que estaba en ese lugar de su lista.
signal taken(kind: Kind, index: int)
## Un surtidor ya usado se rompe. Avisa también en la computadora de un invitado.
signal station_broken(center: Vector2)

enum Kind { STATION, SCRAP, ORB }

## Distancia de los surtidores a los costados.
const STATION_MARGIN := 170.0
## Cuántos lugares prueba antes de conformarse con el más lejano.
const STATION_TRIES := 12
const SCRAP_DRAW_SIZE := Vector2(50, 50)
## Cada cuánto se redibuja lo que está quieto.
const REST_REDRAW_TIME := 1.0 / 12.0
## Con la refinería vienen de todo el mapa: más que la diagonal del más grande.
const REFINERY_REACH := 5000.0

## Los surtidores no se mueven: al gastarse desaparecen y sale otro en otro lado. Los demás se juntan.
var stations: Array[FuelStation] = []
## Centros de la chatarra.
var scrap: Array[Vector2] = []
var orbs: Array[XPOrb] = []

## Las camionetas de la partida: cada orbe va hacia la más cercana. Con más camionetas aparecen más cosas.
var players: Array[Player] = []
## En la computadora de un invitado no aparece nada solo: avisa el anfitrión.
var mirrored := false

## El reloj con el que respiran los orbes, y lo que falta para volver a dibujarlos si ninguno se mueve.
var _glow_clock := 0.0
var _redraw_timer := 0.0
var _was_pulling := false
var _scrap_timer := 0.0
var _next_scrap := 0.0
## Segundos que faltan para que salga cada surtidor que se rompió.
var _station_waits := PackedFloat32Array()


func _init() -> void:
	for i in station_count():
		_add_station(_station_place())
	for i in GameConfig.SCRAP_INITIAL_SPAWN:
		scrap.append(_random_point(GameConfig.SCRAP_SIZE))
	_schedule_scrap()


## Cuántos surtidores hay a la vez, según cuántos juegan.
static func station_count() -> int:
	return GameConfig.COOP_STATION_COUNT if Arena.crew > 1 else GameConfig.STATION_COUNT


func step(delta: float) -> void:
	if not mirrored:
		_spawn_items(delta * maxi(1, players.size()))
		_step_stations(delta)
	_glow_clock += delta
	var is_pulling := false
	var player := players[0] if players.size() == 1 else null
	var is_shared := players.size() > 1
	var place := player.position if player != null else Vector2.INF
	var reach := player.magnet_reach if player != null else 0.0
	var refinery := _refinery()
	for orb in orbs:
		if is_shared:
			player = Player.closest(players, orb.position)
			if player != null:
				place = player.position
				reach = player.magnet_reach
		# Casi todos están lejos y quietos
		if player != null and orb.position.distance_squared_to(place) <= reach * reach:
			orb.pull(delta, place, reach)
			is_pulling = true
		elif refinery != null:
			orb.pull(delta, refinery.position, REFINERY_REACH)
			is_pulling = true
		else:
			orb.attracted = false
	for station in stations:
		station.refresh()
	# Quietos, alcanza con dibujarlos cada tanto para que respiren
	_redraw_timer += delta
	if is_pulling or _was_pulling or _redraw_timer >= REST_REDRAW_TIME:
		_redraw_timer = 0.0
		queue_redraw()
	_was_pulling = is_pulling


## La camioneta a la que le llega la experiencia de todo el mapa, o null.
func _refinery() -> Player:
	for player in players:
		if player.is_refinery and player.alive:
			return player
	return null


func _step_stations(delta: float) -> void:
	for i in range(stations.size() - 1, -1, -1):
		stations[i].step(delta, players)
		if stations[i].is_spent():
			remove(Kind.STATION, i)
			taken.emit(Kind.STATION, i)
			_station_waits.append(GameConfig.STATION_RESPAWN_TIME)
	for i in range(_station_waits.size() - 1, -1, -1):
		_station_waits[i] -= delta
		if _station_waits[i] <= 0.0:
			_station_waits.remove_at(i)
			add_item(Kind.STATION, _station_place())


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
	queue_redraw()
	item_added.emit(kind, center)


## Saca lo que se juntó. Con un lugar que no existe no hace nada.
func remove(kind: Kind, index: int) -> void:
	if kind == Kind.ORB:
		if index < orbs.size():
			orbs.remove_at(index)
	elif kind == Kind.SCRAP:
		if index < scrap.size():
			scrap.remove_at(index)
	elif index < stations.size():
		var station := stations[index]
		stations.remove_at(index)
		station.queue_free()
		station_broken.emit(station.position)


func spawn_xp_orb(center: Vector2, value: int, rarity: XPOrb.Rarity) -> void:
	var orb := XPOrb.new(center + Vector2(randf_range(-10, 10), randf_range(-10, 10)), value, rarity)
	orbs.append(orb)
	orb_added.emit(orb)


## La camioneta junta todo lo que toca. Devuelve la experiencia, que es de todo el equipo.
func collect(player: Player) -> int:
	for i in range(scrap.size() - 1, -1, -1):
		if player.contains_point(scrap[i]):
			scrap.remove_at(i)
			queue_redraw()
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
			if player.is_refinery:
				player.add_fuel(GameConfig.RELIC_REFINERY_FUEL)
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


## Lejos de las camionetas y de los otros surtidores: hay que ir a buscarlo.
func _station_place() -> Vector2:
	var best := Vector2.ZERO
	var best_gap := -1.0
	for i in STATION_TRIES:
		var place := Vector2(randf_range(STATION_MARGIN, Arena.size.x - STATION_MARGIN), randf_range(STATION_MARGIN, Arena.size.y - STATION_MARGIN))
		var gap := place.distance_to(Arena.size / 2.0) if players.is_empty() else INF
		for player in players:
			gap = minf(gap, place.distance_to(player.position))
		for station in stations:
			gap = minf(gap, place.distance_to(station.position))
		if gap > best_gap:
			best = place
			best_gap = gap
		if gap >= GameConfig.STATION_MIN_DISTANCE:
			break
	return best


## El surtidor que conviene desde ahí: el más cercano, mejor si ya anda. Null si están todos rotos.
func best_station(from: Vector2) -> FuelStation:
	var best: FuelStation = null
	var best_score := INF
	for station in stations:
		var score := from.distance_to(station.position) + (0.0 if station.is_built() else 400.0)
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
			orb.draw_on(self, _glow_clock)
