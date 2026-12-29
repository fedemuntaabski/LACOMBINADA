class_name EventManager
extends Node2D
## Lo que cambia las reglas por un rato: los eventos, la noche y los premios de las misiones.
##
## Lo decide el anfitrión. La partida le pregunta cuánto multiplica cada cosa (`weapon_damage`, `zombie_pace`…), así
## nadie más necesita saber qué está pasando. También dibuja en el piso dónde van a caer los rayos y las bombas.

signal started(kind: Kind, place: Vector2)
## Cayó la noche con su ventaja y su desventaja, o amaneció y las dos son NONE.
signal night_changed(boon: int, bane: int)
## Va a caer algo ahí dentro de `delay` segundos.
signal strike_warned(kind: Strike, place: Vector2, delay: float)

enum Kind { FRENZY, RUSH, STORM, STAMPEDE, SUPPLIES }
enum Boon { XP, DAMAGE, RATE, FUEL }
enum Bane { SPEED, DAMAGE, HORDE }
enum Strike { LIGHTNING, BOMB }
const NONE := -1

const NAMES: Array[String] = ["FURIA", "TODO ACELERADO", "TORMENTA ELÉCTRICA", "ESTAMPIDA", "CAEN SUMINISTROS"]
const DETAILS: Array[String] = [
	"Tus armas pegan más fuerte, y los zombis también",
	"Vos, tus armas y los zombis van más rápido",
	"Los rayos lastiman a todos: salí de los círculos",
	"Vienen todos juntos, pero dejan el doble de experiencia",
	"Hay chatarra para reparar: seguí la flecha",
]
const BOON_NAMES: Array[String] = ["Más experiencia", "Pegás más fuerte", "Disparás más rápido", "Gastás menos nafta"]
const BANE_NAMES: Array[String] = ["Zombis más rápidos", "Zombis más fuertes", "Oleadas más grandes"]
const WARNING_COLORS: Array[Color] = [Color(0.5, 0.8, 1.0), Color(1.0, 0.62, 0.25)]
const BOMB_FIRST_WAIT := 0.5
const BOMB_GAP := 0.16
## A cuánta distancia de una camioneta puede caer un rayo.
const STORM_REACH := 520.0
## Lo que se separa la chatarra de los suministros.
const SUPPLY_GAP := 46.0
const PLACE_MARGIN := 220.0

## En la computadora de un invitado: no decide nada, muestra lo que cuenta el anfitrión.
var mirrored := false
var players: Array[Player] = []
var enemies: EnemyManager
var loot: LootManager
var effects: EffectLayer

## El evento en curso, o NONE, y los segundos que le quedan.
var current := NONE
var time_left := 0.0
## Dónde cayeron los suministros.
var place := Vector2.ZERO
var boon := NONE
var bane := NONE
## Segundos que quedan de los premios de las misiones.
var damage_time := 0.0
var rate_time := 0.0

var _random := RandomNumberGenerator.new()
var _wait := GameConfig.EVENT_FIRST_WAIT
var _last := NONE
var _is_night := false
var _storm_timer := 0.0
## Lo que está por caer: lugar (x, y), segundos que faltan (z) y qué es (w).
var _strikes := PackedVector4Array()


func set_seed(value: int) -> void:
	_random.seed = value


func step(delta: float, is_night: bool) -> void:
	damage_time = maxf(0.0, damage_time - delta)
	rate_time = maxf(0.0, rate_time - delta)
	_step_strikes(delta)
	if current != NONE:
		time_left -= delta
		if time_left <= 0.0:
			current = NONE
			_wait = GameConfig.EVENT_WAIT + delta
	if mirrored:
		return
	if is_night != _is_night:
		_is_night = is_night
		set_night(_random.randi_range(0, Boon.size() - 1) if is_night else NONE, _random.randi_range(0, Bane.size() - 1) if is_night else NONE)
	if current == Kind.STORM:
		_storm_timer -= delta
		if _storm_timer <= 0.0:
			_storm_timer = GameConfig.EVENT_STORM_INTERVAL
			_warn_lightning()
	elif current == NONE:
		_wait -= delta
		if _wait <= 0.0:
			start(_pick())


## Empieza un evento. Sirve también para probarlos.
func start(kind: Kind) -> void:
	begin(kind, _pick_place() if kind == Kind.SUPPLIES else Vector2.ZERO)
	if kind == Kind.STAMPEDE and enemies != null:
		enemies.send_stampede(int(GameConfig.EVENT_STAMPEDE_COUNT + GameConfig.EVENT_STAMPEDE_PER_WAVE * maxi(0, enemies.current_wave - 1)))
	elif kind == Kind.SUPPLIES and loot != null:
		for i in GameConfig.EVENT_SUPPLIES:
			loot.add_item(LootManager.Kind.SCRAP, place + Vector2.from_angle(i * TAU / GameConfig.EVENT_SUPPLIES) * SUPPLY_GAP)


## Lo que se ve igual en todas las computadoras.
func begin(kind: Kind, where: Vector2) -> void:
	current = kind
	_last = kind
	time_left = GameConfig.EVENT_TIME
	place = where
	_storm_timer = 0.0
	if kind == Kind.SUPPLIES and effects != null:
		effects.heavy_landing(place, 95.0)
	started.emit(kind, place)


func set_night(new_boon: int, new_bane: int) -> void:
	boon = new_boon
	bane = new_bane
	night_changed.emit(boon, bane)


func warn(kind: Strike, where: Vector2, delay: float) -> void:
	_strikes.append(Vector4(where.x, where.y, delay, kind))
	strike_warned.emit(kind, where, delay)


## Premio de una misión: bombas sobre los zombis que haya.
func bombard() -> void:
	for i in GameConfig.MISSION_BOMBS:
		var where := _near_point(STORM_REACH)
		if enemies != null and not enemies.enemies.is_empty():
			where = enemies.enemies[_random.randi_range(0, enemies.enemies.size() - 1)].position
		warn(Strike.BOMB, where, BOMB_FIRST_WAIT + i * BOMB_GAP)


func weapon_damage() -> float:
	return (GameConfig.EVENT_FRENZY_DAMAGE if current == Kind.FRENZY else 1.0) * (GameConfig.NIGHT_DAMAGE if boon == Boon.DAMAGE else 1.0) \
			* (GameConfig.MISSION_DAMAGE if damage_time > 0.0 else 1.0)


func weapon_rate() -> float:
	return (GameConfig.EVENT_RUSH_SPEED if current == Kind.RUSH else 1.0) * (GameConfig.NIGHT_RATE if boon == Boon.RATE else 1.0) \
			* (GameConfig.MISSION_RATE if rate_time > 0.0 else 1.0)


func truck_speed() -> float:
	return GameConfig.EVENT_RUSH_SPEED if current == Kind.RUSH else 1.0


func fuel_use() -> float:
	return GameConfig.NIGHT_FUEL if boon == Boon.FUEL else 1.0


func zombie_damage() -> float:
	return (GameConfig.EVENT_FRENZY_DAMAGE if current == Kind.FRENZY else 1.0) * (GameConfig.NIGHT_ZOMBIE_DAMAGE if bane == Bane.DAMAGE else 1.0)


func zombie_pace() -> float:
	return (GameConfig.EVENT_RUSH_SPEED if current == Kind.RUSH else 1.0) * (GameConfig.NIGHT_ZOMBIE_SPEED if bane == Bane.SPEED else 1.0)


func horde() -> float:
	return GameConfig.NIGHT_HORDE if bane == Bane.HORDE else 1.0


func experience() -> float:
	return (GameConfig.EVENT_STAMPEDE_XP if current == Kind.STAMPEDE else 1.0) * (GameConfig.NIGHT_XP if boon == Boon.XP else 1.0)


## Queda chatarra sin juntar donde cayeron los suministros.
func has_supplies() -> bool:
	if current != Kind.SUPPLIES or loot == null:
		return false
	for center in loot.scrap:
		if center.distance_to(place) < SUPPLY_GAP + 5.0:
			return true
	return false


func _pick() -> Kind:
	var kind := _random.randi_range(0, Kind.size() - 1)
	if kind == _last:
		kind = (kind + 1) % Kind.size()
	return kind as Kind


func _pick_place() -> Vector2:
	return Vector2(_random.randf_range(PLACE_MARGIN, Arena.size.x - PLACE_MARGIN), _random.randf_range(PLACE_MARGIN, Arena.size.y - PLACE_MARGIN))


## Un lugar cerca de alguna de las camionetas en pie.
func _near_point(reach: float) -> Vector2:
	var center := Arena.size / 2.0
	if not players.is_empty():
		var player := players[_random.randi_range(0, players.size() - 1)]
		center = player.position
	return (center + Vector2.from_angle(_random.randf() * TAU) * reach * sqrt(_random.randf())).clamp(Vector2.ZERO, Arena.size)


func _warn_lightning() -> void:
	# Con más camionetas caen más, para que a todos les toque esquivar
	for i in maxi(1, players.size()):
		warn(Strike.LIGHTNING, _near_point(STORM_REACH), GameConfig.EVENT_STORM_WARNING)


func _step_strikes(delta: float) -> void:
	if _strikes.is_empty():
		return
	queue_redraw()
	for i in range(_strikes.size() - 1, -1, -1):
		var strike := _strikes[i]
		strike.z -= delta
		_strikes[i] = strike
		if strike.z <= 0.0:
			_strikes.remove_at(i)
			_land(Vector2(strike.x, strike.y), int(strike.w) as Strike)


func _land(center: Vector2, kind: Strike) -> void:
	var is_bomb := kind == Strike.BOMB
	var radius := GameConfig.MISSION_BOMB_RADIUS if is_bomb else GameConfig.EVENT_STORM_RADIUS
	if effects != null:
		if is_bomb:
			effects.add_explosion(center, radius)
		else:
			effects.sky_lightning(center, radius)
	Sound.play_explosion()
	if not is_bomb and not mirrored:
		for player in players:
			if player.alive and player.collides_with_circle(center, radius):
				player.damage(GameConfig.EVENT_STORM_DAMAGE, &"Rayo")
	if enemies == null:
		return
	var damage := (GameConfig.MISSION_BOMB_DAMAGE if is_bomb else GameConfig.EVENT_STORM_ZOMBIE_DAMAGE) * enemies.health_scale()
	for enemy in enemies.enemies:
		if enemy.alive and enemy.position.distance_squared_to(center) < (radius + enemy.size / 2.0) ** 2:
			enemy.take_damage(damage)


## Un círculo que se va cerrando: cuando llega al centro, cae.
func _draw() -> void:
	for strike in _strikes:
		var center := Vector2(strike.x, strike.y)
		if not Enemy.view.has_point(center):
			continue
		var is_bomb := int(strike.w) == Strike.BOMB
		var radius := GameConfig.MISSION_BOMB_RADIUS if is_bomb else GameConfig.EVENT_STORM_RADIUS
		var left := clampf(strike.z / GameConfig.EVENT_STORM_WARNING, 0.0, 1.0)
		var color := WARNING_COLORS[int(strike.w)]
		DrawUtil.disc(self, center, radius, Color(color, 0.1 + 0.16 * (1.0 - left)))
		draw_arc(center, radius, 0.0, TAU, 32, Color(color, 0.85), 3.0)
		draw_arc(center, maxf(4.0, radius * left), 0.0, TAU, 32, Color(color, 0.6), 2.0)
