class_name EventManager
extends Node2D
## Lo que cambia las reglas por un rato: los eventos, la noche y los premios de las misiones.
##
## Lo decide el anfitrión. La partida le pregunta cuánto multiplica cada cosa (`weapon_damage`, `zombie_pace`…), así
## nadie más necesita saber qué está pasando. También dibuja en el piso dónde van a caer los rayos y las bombas.

signal started(kind: Kind, place: Vector2)
## Cayó la noche con su ventaja, o amaneció y es NONE.
signal night_changed(boon: int)
## Va a caer algo ahí dentro de `delay` segundos.
signal strike_warned(kind: Strike, place: Vector2, delay: float)

enum Kind { FRENZY, RUSH, STORM, STAMPEDE, SUPPLIES, SHIELDS, RUNAWAY, HOTSPOT }
enum Boon { XP, FUEL }
## Un camión dice en su nombre para dónde va: así viaja con el mismo aviso que los rayos.
enum Strike { LIGHTNING, BOMB, TRUCK_RIGHT, TRUCK_DOWN, TRUCK_LEFT, TRUCK_UP }
const NONE := -1

const NAMES: Array[String] = ["FURIA", "TODO ACELERADO", "TORMENTA ELÉCTRICA", "ESTAMPIDA", "CAEN SUMINISTROS", "MURALLA", "CAMIONES SIN FRENOS", "ZONA CALIENTE"]
const DETAILS: Array[String] = [
	"Tus armas pegan %d %% más, y los zombis %d %% más" % [roundi((GameConfig.EVENT_FRENZY_WEAPONS - 1.0) * 100.0), roundi((GameConfig.EVENT_FRENZY_DAMAGE - 1.0) * 100.0)],
	"Vos y tus armas van %d %% más rápido, y los zombis %d %%" % [roundi((GameConfig.EVENT_RUSH_TRUCK - 1.0) * 100.0), roundi((GameConfig.EVENT_RUSH_SPEED - 1.0) * 100.0)],
	"Los rayos lastiman a todos: salí de los círculos",
	"Un enjambre por todos lados: dejan %d %% más de experiencia" % roundi((GameConfig.EVENT_STAMPEDE_XP - 1.0) * 100.0),
	"Hay chatarra para reparar, pero la cuidan: seguí la flecha",
	"Vienen en fila y con escudo: rodealos y pegales de atrás",
	"Aplastan todo lo que agarran: llevales la horda y salí de la franja",
	"Adentro del círculo disparás %d %% más rápido: seguí la flecha" % roundi((GameConfig.EVENT_HOTSPOT_RATE - 1.0) * 100.0),
]
## Desde qué oleada puede venir cada uno.
const MIN_WAVES: Array[int] = [0, 0, 0, 0, 0, GameConfig.EVENT_SHIELDS_MIN_WAVE, 0, 0]
const BOON_NAMES: Array[String] = ["Más experiencia", "Gastás menos nafta"]
## Lo que tiene en contra cualquier noche.
const NIGHT_DRAWBACK := "Los zombis pegan %d %% más" % roundi((GameConfig.NIGHT_ZOMBIE_DAMAGE - 1.0) * 100.0)
const WARNING_COLORS: Array[Color] = [Color(0.5, 0.8, 1.0), Color(1.0, 0.62, 0.25)]
const BOMB_FIRST_WAIT := 0.5
const BOMB_GAP := 0.16
## A cuánta distancia de una camioneta puede caer un rayo.
const STORM_REACH := 520.0
## Lo que se separa la chatarra de los suministros.
const SUPPLY_GAP := 46.0
const PLACE_MARGIN := 220.0
const HOTSPOT_COLOR := Color(1.0, 0.62, 0.15)
## Cuánto se aparta de las camionetas la franja de un camión, y desde cuánto antes de entrar al mapa sale.
const RUNAWAY_REACH := 170.0
const RUNAWAY_RUN_UP := 320.0
## Cuántas veces más grande que el blindado es el camión, y de qué color.
const RUNAWAY_SCALE := 1.55
const RUNAWAY_COLOR := Color(1.25, 0.72, 0.5)

## En la computadora de un invitado: no decide nada, muestra lo que cuenta el anfitrión.
var mirrored := false
## Hay una misión o un jefe: el próximo evento espera, y arranca después de un respiro.
var is_held := false
var players: Array[Player] = []
var enemies: EnemyManager
var loot: LootManager
var effects: EffectLayer

## El evento en curso, o NONE, y los segundos que le quedan.
var current := NONE
var time_left := 0.0
## Dónde cayeron los suministros, o el centro de la zona caliente.
var place := Vector2.ZERO
## La ventaja de esta noche, o NONE de día.
var boon := NONE
## Segundos que quedan de los premios de las misiones.
var damage_time := 0.0
var rate_time := 0.0

var _random := RandomNumberGenerator.new()
var _wait := GameConfig.EVENT_FIRST_WAIT
var _last := NONE
## Los que ya salieron de la bolsa, un bit cada uno: no se repite ninguno hasta que pasaron todos.
var _seen := 0
var _is_night := false
var _storm_timer := 0.0
## Las tandas de la estampida o la muralla que faltan llegar, y cuánto falta para la próxima.
var _groups_left := 0
var _group_timer := 0.0
## Lo que está por caer: lugar (x, y), segundos que faltan (z) y qué es (w). En un camión, por dónde pasa; ya en marcha,
## los segundos van bajo cero.
var _strikes := PackedVector4Array()
var _time := 0.0


func set_seed(value: int) -> void:
	_random.seed = value


func step(delta: float, is_night: bool) -> void:
	damage_time = maxf(0.0, damage_time - delta)
	rate_time = maxf(0.0, rate_time - delta)
	_step_strikes(delta)
	if current != NONE:
		time_left -= delta
		if current == Kind.HOTSPOT:
			_time += delta
			queue_redraw()
		if time_left <= 0.0:
			current = NONE
			_wait = GameConfig.EVENT_WAIT + _random.randf() * GameConfig.EVENT_WAIT_EXTRA + delta
	if mirrored:
		return
	if is_night != _is_night:
		_is_night = is_night
		set_night(_random.randi_range(0, Boon.size() - 1) if is_night else NONE)
	if current == Kind.STORM:
		_storm_timer -= delta
		if _storm_timer <= 0.0:
			_storm_timer = GameConfig.EVENT_STORM_INTERVAL
			_warn_lightning()
	elif current == Kind.RUNAWAY:
		_storm_timer -= delta
		if _storm_timer <= 0.0 and time_left > GameConfig.EVENT_RUNAWAY_WARNING:
			_storm_timer = GameConfig.EVENT_RUNAWAY_INTERVAL
			_warn_runaway()
	elif current == Kind.STAMPEDE or current == Kind.SHIELDS:
		_step_swarm(delta)
	elif current == NONE and is_held:
		_wait = maxf(_wait, GameConfig.CALM_TIME)
	elif current == NONE:
		_wait -= delta
		if _wait <= 0.0:
			start(_pick())


## Empieza un evento. Sirve también para probarlos.
func start(kind: Kind) -> void:
	var where := Vector2.ZERO
	if kind == Kind.SUPPLIES:
		where = _pick_place()
	elif kind == Kind.HOTSPOT:
		# Cerca de alguno: si queda en la otra punta, se va el tiempo en llegar
		var margin := Vector2.ONE * PLACE_MARGIN
		where = _near_point(STORM_REACH).clamp(margin, Arena.size - margin)
	begin(kind, where)
	if kind == Kind.STAMPEDE or kind == Kind.SHIELDS:
		_groups_left = GameConfig.EVENT_STAMPEDE_GROUPS if kind == Kind.STAMPEDE else GameConfig.EVENT_SHIELDS_GROUPS
		_group_timer = 0.0
		_step_swarm(0.0)
	elif kind == Kind.SUPPLIES and loot != null:
		for i in GameConfig.EVENT_SUPPLIES:
			loot.add_item(LootManager.Kind.SCRAP, place + Vector2.from_angle(i * TAU / GameConfig.EVENT_SUPPLIES) * SUPPLY_GAP)
		if enemies != null:
			enemies.send_guards(place, int(GameConfig.EVENT_SUPPLIES_GUARDS + GameConfig.EVENT_SUPPLIES_GUARDS_PER_WAVE * maxi(0, enemies.current_wave - 1)))


## Lo que se ve igual en todas las computadoras.
func begin(kind: Kind, where: Vector2) -> void:
	current = kind
	_last = kind
	_seen |= 1 << kind
	time_left = GameConfig.EVENT_TIME
	_time = 0.0
	place = where
	_storm_timer = 0.0
	if kind == Kind.SUPPLIES and effects != null:
		effects.heavy_landing(place, 95.0)
	started.emit(kind, place)


func set_night(new_boon: int) -> void:
	boon = new_boon
	night_changed.emit(boon)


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
	return (GameConfig.EVENT_FRENZY_WEAPONS if current == Kind.FRENZY else 1.0) * (GameConfig.MISSION_DAMAGE if damage_time > 0.0 else 1.0)


func weapon_rate() -> float:
	return (GameConfig.EVENT_RUSH_TRUCK if current == Kind.RUSH else 1.0) * (GameConfig.MISSION_RATE if rate_time > 0.0 else 1.0)


## Cuánto más rápido dispara el que está en `point`: adentro de la zona caliente, bastante.
func spot_rate(point: Vector2) -> float:
	return GameConfig.EVENT_HOTSPOT_RATE if current == Kind.HOTSPOT and point.distance_to(place) < GameConfig.EVENT_HOTSPOT_RADIUS else 1.0


func truck_speed() -> float:
	return GameConfig.EVENT_RUSH_TRUCK if current == Kind.RUSH else 1.0


func fuel_use() -> float:
	return GameConfig.NIGHT_FUEL if boon == Boon.FUEL else 1.0


## La Furia y la noche se suman, no se multiplican: juntas dan 60 % más.
func zombie_damage() -> float:
	return 1.0 + (GameConfig.EVENT_FRENZY_DAMAGE - 1.0 if current == Kind.FRENZY else 0.0) + (GameConfig.NIGHT_ZOMBIE_DAMAGE - 1.0 if boon != NONE else 0.0)


func zombie_pace() -> float:
	return GameConfig.EVENT_RUSH_SPEED if current == Kind.RUSH else 1.0


## La estampida y la muralla vienen solas: mientras duran no entran más zombis de la oleada.
func is_swarm() -> bool:
	return current == Kind.STAMPEDE or current == Kind.SHIELDS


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


## Hay una zona caliente a la que conviene ir.
func has_hotspot() -> bool:
	return current == Kind.HOTSPOT


func _step_swarm(delta: float) -> void:
	_group_timer -= delta
	if _groups_left == 0 or _group_timer > 0.0 or enemies == null:
		return
	var waves := maxi(0, enemies.current_wave - 1)
	if current == Kind.STAMPEDE:
		_group_timer = GameConfig.EVENT_STAMPEDE_GAP
		enemies.send_stampede(int(GameConfig.EVENT_STAMPEDE_COUNT + GameConfig.EVENT_STAMPEDE_PER_WAVE * waves))
	elif enemies.send_shields(int(GameConfig.EVENT_SHIELDS_COUNT + GameConfig.EVENT_SHIELDS_PER_WAVE * waves)):
		_group_timer = GameConfig.EVENT_SHIELDS_GAP
	else:
		# Con el mapa lleno, la tanda espera a que haya lugar
		return
	_groups_left -= 1


func _pick() -> Kind:
	var count := _count_choices()
	if count == 0:
		_seen = 0
		count = _count_choices()
	var left := _random.randi_range(1, count)
	for kind in Kind.size():
		left -= int(_can_come(kind))
		if left == 0:
			return kind as Kind
	return Kind.FRENZY


func _count_choices() -> int:
	var count := 0
	for kind in Kind.size():
		count += int(_can_come(kind))
	return count


## Si entra en el sorteo: que le toque por la oleada, que siga en la bolsa y que no sea el que acaba de pasar.
func _can_come(kind: int) -> bool:
	return kind != _last and _seen & (1 << kind) == 0 and MIN_WAVES[kind] <= (enemies.current_wave if enemies != null else 0)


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


## Un camión que pasa cerca de alguno, a lo ancho o a lo alto. Con varios que juegan, salen más seguido.
func _warn_runaway() -> void:
	_storm_timer /= sqrt(maxf(1.0, players.size()))
	warn(_random.randi_range(Strike.TRUCK_RIGHT, Strike.TRUCK_UP) as Strike, _near_point(RUNAWAY_REACH), GameConfig.EVENT_RUNAWAY_WARNING)


static func is_runaway(kind: int) -> bool:
	return kind >= Strike.TRUCK_RIGHT


## Hacia dónde va ese camión.
static func runaway_way(kind: int) -> Vector2:
	return Vector2.RIGHT.rotated((kind - Strike.TRUCK_RIGHT) * PI / 2.0).round()


## Dónde está la trompa del camión, medido a lo largo de su franja desde el lugar por donde pasa.
static func runaway_front(place_: Vector2, way: Vector2, time: float) -> float:
	var entry := (place_ if way.x + way.y > 0.0 else Arena.size - place_).dot(way.abs())
	return time * GameConfig.EVENT_RUNAWAY_SPEED - entry - RUNAWAY_RUN_UP


## Avanza y aplasta a los que agarra la trompa en este cuadro. Devuelve si ya cruzó todo el mapa.
func _run_truck(center: Vector2, kind: int, time: float, delta: float) -> bool:
	var way := runaway_way(kind)
	var front := runaway_front(center, way, time)
	var before := front - GameConfig.EVENT_RUNAWAY_SPEED * delta
	var half := GameConfig.EVENT_RUNAWAY_WIDTH / 2.0
	if effects != null and Enemy.view.has_point(center + way * front):
		effects.charge_dust(center + way * (front - 40.0), way)
		effects.add_shake(1.5)
	if not mirrored:
		for player in players:
			var gap := player.position - center
			if player.alive and gap.dot(way) > before and gap.dot(way) <= front and absf(gap.cross(way)) < half + Player.HALF_SIZE * 0.6:
				player.damage(GameConfig.EVENT_RUNAWAY_DAMAGE / player.fragility, &"Camión")
	if enemies != null:
		var damage := GameConfig.EVENT_RUNAWAY_ZOMBIE_DAMAGE * enemies.health_scale()
		for enemy in enemies.enemies:
			var gap := enemy.position - center
			if enemy.alive and gap.dot(way) > before and gap.dot(way) <= front and absf(gap.cross(way)) < half + enemy.size / 2.0:
				if effects != null and Enemy.view.has_point(enemy.position):
					effects.ram(enemy.position, way.angle(), enemy.blood)
				enemy.take_damage(damage)
	return front > Arena.size.dot(way.abs()) + RUNAWAY_RUN_UP


func _step_strikes(delta: float) -> void:
	if _strikes.is_empty():
		return
	queue_redraw()
	for i in range(_strikes.size() - 1, -1, -1):
		var strike := _strikes[i]
		strike.z -= delta
		_strikes[i] = strike
		if strike.z > 0.0:
			continue
		if is_runaway(int(strike.w)):
			if _run_truck(Vector2(strike.x, strike.y), int(strike.w), -strike.z, delta):
				_strikes.remove_at(i)
		else:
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
				# De noche pegan más los zombis, no los rayos
				player.damage(GameConfig.EVENT_STORM_DAMAGE / player.fragility, &"Rayo")
	if enemies == null:
		return
	var damage := (GameConfig.MISSION_BOMB_DAMAGE if is_bomb else GameConfig.EVENT_STORM_ZOMBIE_DAMAGE) * enemies.health_scale()
	for enemy in enemies.enemies:
		if enemy.alive and enemy.position.distance_squared_to(center) < (radius + enemy.size / 2.0) ** 2:
			enemy.take_damage(damage)


## Un círculo que se va cerrando: cuando llega al centro, cae.
func _draw() -> void:
	if current == Kind.HOTSPOT:
		_draw_hotspot()
	for strike in _strikes:
		var center := Vector2(strike.x, strike.y)
		if is_runaway(int(strike.w)):
			_draw_runaway(center, runaway_way(int(strike.w)), strike.z)
			continue
		if not Enemy.view.has_point(center):
			continue
		var is_bomb := int(strike.w) == Strike.BOMB
		var radius := GameConfig.MISSION_BOMB_RADIUS if is_bomb else GameConfig.EVENT_STORM_RADIUS
		var left := clampf(strike.z / GameConfig.EVENT_STORM_WARNING, 0.0, 1.0)
		var color := WARNING_COLORS[int(strike.w)]
		DrawUtil.disc(self, center, radius, Color(color, 0.1 + 0.16 * (1.0 - left)))
		draw_arc(center, radius, 0.0, TAU, 32, Color(color, 0.85), 3.0)
		draw_arc(center, maxf(4.0, radius * left), 0.0, TAU, 32, Color(color, 0.6), 2.0)


## La franja por la que va a pasar, con flechas, y el camión cuando ya viene.
func _draw_runaway(center: Vector2, way: Vector2, left: float) -> void:
	var length := Arena.size.dot(way.abs())
	var from := center - way * (center if way.x + way.y > 0.0 else Arena.size - center).dot(way.abs())
	var width := GameConfig.EVENT_RUNAWAY_WIDTH
	var progress := clampf(1.0 - left / GameConfig.EVENT_RUNAWAY_WARNING, 0.0, 1.0)
	draw_set_transform(from, way.angle())
	DrawUtil.rect(self, Rect2(0, -width / 2.0, length, width), Color(1.0, 0.45, 0.1, 0.12 + 0.12 * progress))
	for side: float in [-1.0, 1.0]:
		DrawUtil.rect(self, Rect2(0, side * width / 2.0 - 2.5, length, 5.0), Color(1.0, 0.7, 0.2, 0.75))
	var along := fposmod(-left * 700.0, 170.0)
	while along < length:
		for side: float in [-1.0, 1.0]:
			draw_set_transform(from + way * along, way.angle() + side * 2.4)
			DrawUtil.rect(self, Rect2(0, -4.0, 42.0, 8.0), Color(1.0, 0.75, 0.25, 0.35 + 0.45 * progress))
		along += 170.0
	if left <= 0.0:
		var region := Vehicle.of(Vehicle.Type.ARMORED).region
		var size := region.size * Vehicle.DRAW_SCALE * RUNAWAY_SCALE
		var place_ := center + way * (runaway_front(center, way, -left) - size.y / 2.0)
		draw_set_transform(place_, way.angle() + PI / 2.0)
		DrawUtil.sprite(self, Atlas.SHADOW, Rect2(-size * 0.62, size * 1.24))
		# Los faros prendidos, que se ven venir
		for side: float in [-1.0, 1.0]:
			DrawUtil.oval(self, Rect2(side * size.x * 0.27 - 34.0, -size.y * 0.5 - 210.0, 68.0, 230.0), Color(1.0, 0.93, 0.65, 0.2))
		DrawUtil.sprite(self, region, Rect2(-size / 2.0, size), RUNAWAY_COLOR)
	draw_set_transform(Vector2.ZERO)


## El círculo prendido, con un borde que late y marcas que giran.
func _draw_hotspot() -> void:
	var radius := GameConfig.EVENT_HOTSPOT_RADIUS
	if not Enemy.view.grow(radius).has_point(place):
		return
	var beat := 0.5 + 0.5 * sin(_time * 5.0)
	var fade := minf(1.0, time_left / 1.5) * minf(1.0, _time / 0.3 + 0.2)
	DrawUtil.disc(self, place, radius, Color(HOTSPOT_COLOR, 0.13 * fade))
	DrawUtil.disc(self, place, radius * fposmod(_time * 0.6, 1.0), Color(HOTSPOT_COLOR, 0.12 * fade * (1.0 - fposmod(_time * 0.6, 1.0))))
	draw_arc(place, radius, 0.0, TAU, 56, Color(HOTSPOT_COLOR, (0.65 + 0.35 * beat) * fade), 5.0)
	for i in 12:
		var turn := i * TAU / 12.0 + _time * 0.5
		draw_set_transform(place + Vector2.from_angle(turn) * (radius - 14.0), turn)
		DrawUtil.rect(self, Rect2(-9, -3, 18, 6), Color(HOTSPOT_COLOR.lightened(0.4), 0.9 * fade))
	draw_set_transform(Vector2.ZERO)
