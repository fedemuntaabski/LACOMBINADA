class_name RelicGear
extends Node2D
## Las reliquias de una camioneta que hacen algo por su cuenta o que se ven: el dron, las bolas, los rayos, la escarcha…
##
## Lo que corre todo el tiempo lo hace cada computadora por su lado, igual que TruckGear: a un invitado los golpes solo se
## le ven. Lo que salta de golpe lo decide el anfitrión y sale por `fired`, para que los demás lo vean en el mismo lugar.
## Las demás reliquias son datos que consultan la camioneta, sus armas y la experiencia.

## Saltó una reliquia en ese lugar.
signal fired(type: UpgradeOption.Type, center: Vector2)

## Entre un rayo de la tormenta y el siguiente (segundos).
const BOLT_GAP := 0.12
## Cuánto aparta la explosión del segundo aliento (píxeles).
const WIND_PUSH := 120.0
## Un raspón más chico que esto no gasta el corazón de hielo.
const ICE_MIN_DAMAGE := 2.0
## A qué distancia vuela el dron, a lo ancho y a lo alto, y cuánto tarda en dar la vuelta (radianes por segundo).
const DRONE_PATH := Vector2(92, 74)
const DRONE_TURN := 1.5
const MEND_TIME := 0.25
const RAGE_TIME := 0.05
const GOLD := Color(1.0, 0.8, 0.25)

var player: Player
var enemies: EnemyManager:
	set(value):
		enemies = value
		enemies.fell.connect(_on_enemy_fell)
var effects: EffectLayer
## En la computadora de un invitado: lo que salta de golpe lo cuenta el anfitrión.
var mirrored := false

var _clock := 0.0
var _drone_wait := 0.0
var _drone_angle := 0.0
var _balls_timer := 0.0
var _bond_timer := 0.0
var _mend_timer := 0.0
var _rage_timer := 0.0
## Las muertes cercanas que van para la próxima tormenta y para la próxima cura.
var _storm_kills := 0
var _blood_kills := 0
var _bolts_left := 0
var _bolt_wait := 0.0
## Dónde va a explotar el próximo de la cadena (INF: ninguno), y cuánto falta para que pueda.
var _next_blast := Vector2.INF
var _chain_wait := 0.0
var _ice_wait := 0.0
var _was_hurt := false
var _nobody: Array[Enemy] = []


func _ready() -> void:
	player.hurt.connect(_on_hurt)


func step(delta: float) -> void:
	position = player.position
	visible = not player.relics.is_empty()
	if player.rage_time > 0.0 and effects != null:
		_rage_timer += delta
		if _rage_timer >= RAGE_TIME:
			_rage_timer = 0.0
			effects.ember(position, 62.0, GOLD)
	if not visible:
		return
	_clock += delta
	if player.has_relic(UpgradeOption.Type.RELIC_DRONE):
		_step_drone(delta)
	if player.has_relic(UpgradeOption.Type.RELIC_BALLS):
		_step_balls(delta)
	if player.has_relic(UpgradeOption.Type.RELIC_BOND):
		_step_bond(delta)
	if player.has_relic(UpgradeOption.Type.RELIC_CREW):
		_step_crew(delta)
	if not mirrored:
		_step_triggers(delta)
	queue_redraw()


## Lo que decide el anfitrión.
func _step_triggers(delta: float) -> void:
	_chain_wait -= delta
	if _next_blast != Vector2.INF and _chain_wait <= 0.0:
		_chain_wait = GameConfig.RELIC_CHAIN_GAP
		_fire(UpgradeOption.Type.RELIC_CHAIN, _next_blast)
		_blast(_next_blast, GameConfig.RELIC_CHAIN_RADIUS, GameConfig.RELIC_CHAIN_DAMAGE)
		_next_blast = Vector2.INF
	_bolt_wait -= delta
	if _bolts_left > 0 and _bolt_wait <= 0.0:
		var target := _random_near()
		# Sin nadie cerca espera: la tormenta no se pierde
		if target != null:
			_bolts_left -= 1
			_bolt_wait = BOLT_GAP
			var place := target.position
			_fire(UpgradeOption.Type.RELIC_STORM, place)
			_blast(place, GameConfig.RELIC_STORM_RADIUS, GameConfig.RELIC_STORM_DAMAGE)
	_ice_wait -= delta
	if _was_hurt and _ice_wait <= 0.0 and player.has_relic(UpgradeOption.Type.RELIC_ICE):
		_ice_wait = GameConfig.RELIC_ICE_COOLDOWN
		_fire(UpgradeOption.Type.RELIC_ICE, player.position)
		for enemy in enemies.enemies:
			if enemy.alive and enemy.position.distance_squared_to(player.position) < (GameConfig.RELIC_ICE_RADIUS + enemy.size / 2.0) ** 2:
				enemy.chill(GameConfig.RELIC_ICE_TIME)
	_was_hurt = false
	if player.was_saved:
		player.was_saved = false
		_fire(UpgradeOption.Type.RELIC_WIND, player.position)
		_blast(player.position, GameConfig.RELIC_WIND_RADIUS, GameConfig.RELIC_WIND_DAMAGE, WIND_PUSH)


func _fire(type: UpgradeOption.Type, center: Vector2) -> void:
	show_fired(type, center)
	fired.emit(type, center)


## Cómo se ve cada una al saltar. En un invitado la llama el aviso del anfitrión.
func show_fired(type: UpgradeOption.Type, center: Vector2) -> void:
	if type == UpgradeOption.Type.RELIC_WIND:
		player.has_wind = false
	if effects == null:
		return
	match type:
		UpgradeOption.Type.RELIC_CHAIN:
			effects.add_explosion(center, GameConfig.RELIC_CHAIN_RADIUS)
			Sound.play_explosion()
		UpgradeOption.Type.RELIC_STORM:
			effects.sky_lightning(center, GameConfig.RELIC_STORM_RADIUS)
			Sound.play_explosion()
		UpgradeOption.Type.RELIC_ICE:
			effects.frost(center, GameConfig.RELIC_ICE_RADIUS)
		UpgradeOption.Type.RELIC_WIND:
			effects.second_wind(center, GameConfig.RELIC_WIND_RADIUS)
			effects.say(center, UpgradeOption.RELICS[type][0].to_upper(), GOLD)
			Sound.play_explosion()


## Alguien murió en el mapa. Si fue cerca, suma. Acá no se le pega a nadie: la lista de zombis se está recorriendo.
func _on_enemy_fell(center: Vector2) -> void:
	if mirrored or player.relics.is_empty() or not player.alive \
			or center.distance_squared_to(player.position) > GameConfig.RELIC_DEATH_REACH ** 2:
		return
	if player.has_relic(UpgradeOption.Type.RELIC_CHAIN) and randf() < GameConfig.RELIC_CHAIN_CHANCE:
		_next_blast = center
	if player.has_relic(UpgradeOption.Type.RELIC_STORM):
		_storm_kills += 1
		if _storm_kills >= GameConfig.RELIC_STORM_KILLS:
			_storm_kills = 0
			_bolts_left = GameConfig.RELIC_STORM_BOLTS
	if player.has_relic(UpgradeOption.Type.RELIC_BLOOD):
		_blood_kills += 1
		if _blood_kills >= GameConfig.RELIC_BLOOD_KILLS:
			_blood_kills = 0
			var gained := minf(GameConfig.RELIC_BLOOD_HEAL, player.max_health - player.health)
			player.salvaged += gained
			player.heal(gained)


func _on_hurt(amount: float, _source: StringName) -> void:
	_was_hurt = _was_hurt or amount >= ICE_MIN_DAMAGE


## Uno cualquiera de los que están cerca, o null. Empieza a mirar por un lugar al azar y se queda con el primero.
func _random_near() -> Enemy:
	var count := enemies.enemies.size()
	if count == 0:
		return null
	var start := randi() % count
	for i in count:
		var enemy := enemies.enemies[(start + i) % count]
		if enemy.alive and enemy.position.distance_squared_to(player.position) < GameConfig.RELIC_DEATH_REACH ** 2:
			return enemy
	return null


func _blast(center: Vector2, radius: float, damage: float, push := 0.0) -> void:
	for enemy in enemies.enemies:
		if enemy.alive and enemy.position.distance_squared_to(center) < (radius + enemy.size / 2.0) ** 2:
			if push > 0.0:
				enemy.push(center.direction_to(enemy.position) * push)
			_strike(enemy, damage)


## Todas pegan más con las oleadas, y a los jefes les hacen bastante menos.
func _strike(enemy: Enemy, damage: float) -> void:
	enemy.take_damage(damage * enemies.health_scale() * (GameConfig.RELIC_BOSS_DAMAGE if enemy.is_boss else 1.0))


## Dónde vuela el dron, medido desde la camioneta.
func _drone_place() -> Vector2:
	return Vector2.from_angle(_clock * DRONE_TURN) * DRONE_PATH


func _step_drone(delta: float) -> void:
	_drone_wait -= delta
	if _drone_wait > 0.0:
		return
	var from := position + _drone_place()
	var target := Enemy.closest(enemies.enemies, from, GameConfig.RELIC_DRONE_RANGE, _nobody)
	if target == null:
		return
	_drone_wait = GameConfig.RELIC_DRONE_DELAY
	_drone_angle = from.angle_to_point(target.position)
	if effects != null:
		effects.drone_shot(from + Vector2.from_angle(_drone_angle) * 16.0, target.position, target.blood)
	_strike(target, GameConfig.RELIC_DRONE_DAMAGE)


## Dónde está cada bola, medido desde la camioneta.
func _ball_place(index: int) -> Vector2:
	return Vector2.from_angle(_clock * GameConfig.RELIC_BALLS_TURN + index * PI) * GameConfig.RELIC_BALLS_ORBIT


func _step_balls(delta: float) -> void:
	_balls_timer += delta
	if _balls_timer < GameConfig.RELIC_BALLS_TICK:
		return
	_balls_timer = 0.0
	var first := position + _ball_place(0)
	var second := position + _ball_place(1)
	for enemy in enemies.enemies:
		if not enemy.alive:
			continue
		var place := enemy.get_position()
		var reach := (GameConfig.RELIC_BALLS_RADIUS + enemy.size / 2.0) ** 2
		if place.distance_squared_to(first) < reach or place.distance_squared_to(second) < reach:
			if effects != null:
				for i in 2:
					effects.hit(place, position.angle_to_point(place), enemy.blood)
			enemy.push(position.direction_to(place) * GameConfig.RELIC_BALLS_PUSH)
			_strike(enemy, GameConfig.RELIC_BALLS_DAMAGE)


## Si ese compañero está en pie y a menos de `reach`.
func _is_near(mate: Player, reach: float) -> bool:
	return mate != player and mate.alive and mate.position.distance_squared_to(position) < reach * reach


func _step_bond(delta: float) -> void:
	_bond_timer += delta
	if _bond_timer < GameConfig.RELIC_BOND_TICK:
		return
	_bond_timer = 0.0
	for mate in enemies.players:
		if not _is_near(mate, GameConfig.RELIC_BOND_REACH):
			continue
		if effects != null:
			effects.bond(position, mate.position)
		var way := mate.position - position
		var length := maxf(1.0, way.length_squared())
		for enemy in enemies.enemies:
			if not enemy.alive:
				continue
			var offset := enemy.get_position() - position
			var along := clampf(offset.dot(way) / length, 0.0, 1.0)
			if offset.distance_squared_to(way * along) < (GameConfig.RELIC_BOND_WIDTH + enemy.size / 2.0) ** 2:
				_strike(enemy, GameConfig.RELIC_BOND_DAMAGE)


func _step_crew(delta: float) -> void:
	var healed := GameConfig.RELIC_CREW_HEAL * delta
	var has_company := false
	_mend_timer += delta
	var is_shown := _mend_timer >= MEND_TIME and effects != null
	for mate in enemies.players:
		if not _is_near(mate, GameConfig.RELIC_CREW_REACH):
			continue
		has_company = true
		if not mirrored:
			mate.heal(healed)
		if is_shown and mate.health < mate.max_health:
			effects.mend_truck(mate.position)
	if has_company and not mirrored:
		player.heal(healed)
	if is_shown:
		_mend_timer = 0.0
		if has_company and player.health < player.max_health:
			effects.mend_truck(position)


func _draw() -> void:
	if player.has_relic(UpgradeOption.Type.RELIC_CREW):
		_draw_crew()
	if player.has_relic(UpgradeOption.Type.RELIC_BALLS):
		for i in 2:
			_draw_ball(_ball_place(i))
	if player.has_relic(UpgradeOption.Type.RELIC_DRONE):
		_draw_drone(_drone_place())


## Una línea de puntos verdes hasta cada compañero que se está arreglando con él.
func _draw_crew() -> void:
	for mate in enemies.players:
		if not _is_near(mate, GameConfig.RELIC_CREW_REACH):
			continue
		var way := mate.position - position
		var count := maxi(2, int(way.length() / 26.0))
		for i in count:
			var part := fposmod((i + _clock * 1.6) / count, 1.0)
			DrawUtil.disc(self, way * part, 4.5, Color(EffectLayer.REPAIR, 0.75 * sin(part * PI)))


func _draw_ball(center: Vector2) -> void:
	for i in range(3, 9):
		DrawUtil.disc(self, center * i / 9.5, 4.6, Color(0.06, 0.06, 0.06))
		DrawUtil.disc(self, center * i / 9.5, 3.0, Color(0.74, 0.76, 0.76) if i % 2 else Color(0.5, 0.52, 0.52))
	var radius := GameConfig.RELIC_BALLS_RADIUS
	DrawUtil.disc(self, center + Vector2(4, 7), radius, Color(0, 0, 0, 0.35))
	for i in 8:
		var spike := Vector2.from_angle(i * TAU / 8.0 + _clock * 5.0)
		DrawUtil.disc(self, center + spike * radius * 1.02, 5.5, Color(0.06, 0.06, 0.06))
		DrawUtil.disc(self, center + spike * radius * 1.02, 3.8, Color(0.82, 0.83, 0.8))
	DrawUtil.disc(self, center, radius, Color(0.06, 0.06, 0.07))
	DrawUtil.disc(self, center, radius - 2.0, Color(0.33, 0.35, 0.37))
	DrawUtil.disc(self, center + Vector2(-4, -5), radius * 0.5, Color(0.55, 0.58, 0.6))
	DrawUtil.disc(self, center + Vector2(-6, -7), radius * 0.2, Color(0.85, 0.87, 0.86))


func _draw_drone(center: Vector2) -> void:
	DrawUtil.oval(self, Rect2(center + Vector2(-16, 24), Vector2(32, 14)), Color(0, 0, 0, 0.35))
	center.y += sin(_clock * 4.0) * 3.0
	for i in 4:
		var arm := Vector2.from_angle(PI / 4.0 + i * PI / 2.0) * 17.0
		for piece in 3:
			DrawUtil.disc(self, center + arm * (piece + 1) / 3.0, 3.2, Color(0.12, 0.13, 0.14))
		# Las hélices: un círculo claro y la pala que da vueltas
		DrawUtil.disc(self, center + arm, 10.0, Color(0.8, 0.88, 0.95, 0.28))
		var blade := Vector2.from_angle(_clock * 31.0 + i) * 8.0
		DrawUtil.disc(self, center + arm + blade, 2.4, Color(0.92, 0.95, 0.96, 0.8))
		DrawUtil.disc(self, center + arm - blade, 2.4, Color(0.92, 0.95, 0.96, 0.8))
	DrawUtil.disc(self, center, 10.5, Color(0.07, 0.07, 0.08))
	DrawUtil.disc(self, center, 8.8, Color(0.9, 0.64, 0.16))
	DrawUtil.disc(self, center + Vector2(-2, -3), 4.0, Color(1.0, 0.86, 0.45))
	var barrel := Vector2.from_angle(_drone_angle)
	for i in 3:
		DrawUtil.disc(self, center + barrel * (8.0 + i * 3.5), 3.0, Color(0.1, 0.1, 0.11))
	DrawUtil.disc(self, center + barrel * 4.0, 2.6, Color(1.0, 0.25, 0.15))
