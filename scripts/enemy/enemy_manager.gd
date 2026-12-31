class_name EnemyManager
extends Node2D
## Oleadas, aparición de enemigos, ácido y choques con las camionetas.

## Las usa el anfitrión para avisarles a los demás.
signal acid_spat(enemy: Enemy, shot: AcidShot)
signal acid_landed(index: int, center: Vector2)
signal bomb_thrown(center: Vector2)
signal volley_thrown(center: Vector2, angle: float, pattern: int)
signal blast_set(kind: int, center: Vector2, fuse: float)
signal special_started(center: Vector2, angle: float, kind: int)
signal leapt(enemy: Enemy, target: Vector2)
## Cayó la oleada final.
signal won
## La invocadora trajo una tanda, o la bruja largó su onda.
signal summoned(enemy: Enemy)
## La invocadora abrió las tumbas de la próxima tanda.
signal tombs_opened(enemy: Enemy, center: Vector2)
## Un mini jefe marcó su ataque en el piso.
signal elite_warned(enemy: Enemy, target: Vector2)
## `is_heavy`: de los que aguantan mucho, jefes incluidos.
signal enemy_killed(type: int, is_heavy: bool)
## Dónde murió uno, crías incluidas. Lo miran las reliquias.
signal fell(center: Vector2)

## Los que cuentan como pesados para las misiones.
const HEAVY: Array[Enemy.Type] = [Enemy.Type.SLOW, Enemy.Type.BROOD_CARRIER, Enemy.Type.ARMORED]
## Cuánto manda a volar el paragolpes, en píxeles.
const RAM_PUSH := 70.0
## Lo que falta para que un punto entre en la pantalla.
const HIDDEN := 40.0
## Desde qué oleada puede venir el mini jefe de cada tipo, en el orden de Enemy.ELITES.
const ELITE_WAVES: Array[int] = [GameConfig.ARMORED_MIN_WAVE, GameConfig.BUFFER_MIN_WAVE, GameConfig.BROOD_CARRIER_MIN_WAVE, GameConfig.LEAPER_MIN_WAVE,
		GameConfig.BUTCHER_MIN_WAVE, GameConfig.ELECTRICIAN_MIN_WAVE, GameConfig.DIGGER_MIN_WAVE]
## Cada cuánto larga chispas un mini jefe (segundos).
const EMBER_TIME := 0.06
## Cuántos zombis por cuadro se fija si quedaron lejos de todos.
const RECALLS := 2
## En lugar del número de escupitajo, cuando el charco no lo dejó ninguno.
const NO_SHOT := 255
## Los que revientan: no queda nada que caiga.
const BURSTING: Array[Enemy.Type] = [Enemy.Type.EXPLOSIVE, Enemy.Type.BROOD_CARRIER, Enemy.Type.BOSS_INFECTOR, Enemy.Type.BOSS_NIGHT_GUARD]

var enemies: Array[Enemy] = []
## Los que son mini jefes.
var elites: Array[Enemy] = []
## Las camionetas de la partida. Cada zombi va hacia la que tiene más cerca.
var players: Array[Player] = []
var loot: LootManager
var effects: EffectLayer

var current_wave := 0
var total_kills := 0
var spawn_enabled := true
## Los que faltan de la oleada esperan: hay un enjambre.
var is_wave_paused := false
## Cuántas veces más zombis trae cada oleada, y más vida el Sereno y los jefes de ronda, cuando juegan varios.
var crowd := 1.0
var toughness := 1.0
var boss_toughness := 1.0
## Cuánto más se endurecen los zombis en cada oleada, y cuántos entran a la vez.
var wave_toughness := 1.0
var max_enemies := GameConfig.MAX_ENEMIES_ON_MAP
## Lo que cambian la noche y los eventos: qué tan rápido se mueve y ataca la horda, y cuánta experiencia deja.
var pace := 1.0
var bounty := 1.0
## En la computadora de un invitado no decide nada.
var is_mirror := false
## El jefe vivo de esta oleada, o null.
var boss: Boss

var _random := RandomNumberGenerator.new()
var _remaining_in_wave := 0
var _elites_left := 0
## Cuál fue el último mini jefe: el siguiente es otro.
var _last_elite := -1
## En la oleada final, cuánto falta para que llegue el Sereno.
var _final_timer := GameConfig.FINAL_ARRIVAL
var _is_won := false
var _ember_timer := 0.0
var _spawn_timer := 0.0
var _wave_in_progress := false
## Cuánto va de esta oleada, cada cuánto entra un zombi, y lo que falta del respiro antes de la siguiente.
var _wave_time := 0.0
var _spawn_gap := 0.0
var _break_left := 0.0
## Los que faltan del grupo que está entrando y por dónde entra, y los de la horda.
var _pack_left := 0
var _pack_place := Vector2.ZERO
var _horde_left := 0
var _horde_places: Array[Vector2] = []
## A cuál le toca que se fijen si quedó lejos.
var _recall_index := 0
var _boss_spawned := false
## Los que nacen durante el recorrido se suman al terminarlo.
var _pending: Array[Enemy] = []
var _acid_shots: Array[AcidShot] = []
var _acid_puddles: Array[AcidPuddle] = []
var _bullets: Array[EnemyBullet] = []
var _fallen := Fallen.new()
var _had_ground := false
var _target := Vector2.ZERO
## Dónde están las camionetas en pie, cuando juegan varias.
var _prey := PackedVector2Array()


func _init() -> void:
	# Los que están más abajo en la pantalla tapan a los de atrás
	y_sort_enabled = true
	add_child(_fallen)


## Los que estaban por nacer todavía no cuelgan de nadie: hay que soltarlos a mano.
func _exit_tree() -> void:
	for enemy in _pending:
		enemy.free()
	_pending.clear()


func step(delta: float, player_position: Vector2) -> void:
	_target = player_position
	step_bodies(delta)
	_update_wave(delta)
	_recall_far()
	_show_embers(delta)
	var has_ground := not _acid_shots.is_empty() or not _acid_puddles.is_empty() or not _bullets.is_empty()
	var steps := delta * pace
	_prey.clear()
	if players.size() > 1:
		for player in players:
			if player.alive:
				_prey.append(player.position)
	var is_shared := not _prey.is_empty()
	for enemy in enemies:
		if enemy.timers_running:
			enemy.update_buff(delta)
		var target := player_position
		if enemy.errand != Vector2.INF:
			target = enemy.errand
		elif is_shared:
			# La camioneta en pie más cercana, sin llamar a Player.closest cientos de veces por cuadro
			var place := enemy.get_position()
			var best := INF
			for prey in _prey:
				var gap := place.distance_squared_to(prey)
				if gap < best:
					best = gap
					target = prey
		enemy.step(steps, target)
		has_ground = has_ground or enemy.marks_ground
	for enemy in _pending:
		add_enemy(enemy)
	_pending.clear()
	_update_acid(delta)
	_update_bullets(delta)
	_check_player_contact()
	_remove_dead()
	# Acá solo se dibuja lo que va en el piso; un cuadro de más borra lo último
	if has_ground or _had_ground:
		queue_redraw()
	_had_ground = has_ground


## Lo que solo se ve: los que se bambolean y los que caen.
func step_bodies(delta: float) -> void:
	Lively.step(delta)
	_fallen.step(delta)


## Lo mismo en la computadora de un invitado: el anfitrión decide y acá solo se ve.
func step_mirror(delta: float) -> void:
	is_mirror = true
	step_bodies(delta)
	_show_embers(delta)
	var has_ground := not _acid_shots.is_empty() or not _acid_puddles.is_empty() or not _bullets.is_empty()
	for enemy in enemies:
		if enemy.timers_running:
			enemy.update_buff(delta)
		has_ground = has_ground or enemy.marks_ground
	for shot in _acid_shots:
		shot.step(delta)
	for puddle in _acid_puddles:
		puddle.step(delta)
	_remove_dry_puddles()
	_update_bullets(delta)
	if has_ground or _had_ground:
		queue_redraw()
	_had_ground = has_ground


## Las chispas que suben alrededor de los mini jefes, y el rugido cuando entran en la pantalla.
func _show_embers(delta: float) -> void:
	_ember_timer += delta
	if _ember_timer < EMBER_TIME or effects == null:
		return
	_ember_timer = 0.0
	for enemy in elites:
		if enemy.alive and Enemy.view.has_point(enemy.position):
			effects.ember(enemy.position, enemy.size, enemy.glow)
			if not enemy.was_presented and Enemy.view.grow(HIDDEN - Enemy.DRAW_MARGIN).has_point(enemy.position):
				enemy.was_presented = true
				effects.elite_arrival(enemy.position, enemy.size, enemy.glow)
				Sound.play_roar()


## Un escupitajo terminó en ese lugar y deja un charco.
func land_acid(index: int, center: Vector2) -> void:
	if index < _acid_shots.size():
		_acid_shots.remove_at(index)
	_acid_puddles.append(AcidPuddle.new(center))


## Un charco que no viene de un escupitajo: el de un mini jefe o un tóxico.
func spill_acid(center: Vector2) -> void:
	_acid_puddles.append(AcidPuddle.new(center))
	acid_landed.emit(NO_SHOT, center)


func add_acid(shot: AcidShot) -> void:
	_acid_shots.append(shot)


func add_enemy(enemy: Enemy) -> void:
	enemy.effects = effects
	if enemy is ExplosiveZombie:
		enemy.exploded.connect(_on_exploded)
	elif enemy is SpitterZombie:
		enemy.acid_spat.connect(func(shot: AcidShot) -> void:
			_acid_shots.append(shot)
			acid_spat.emit(enemy, shot))
	elif enemy is BroodCarrier or enemy is SoloElite:
		enemy.burst.connect(_on_brood_burst)
	elif enemy is LeaperZombie:
		enemy.leapt.connect(leapt.emit)
		if not enemy.mirrored:
			enemy.players = players
			if enemy.is_elite:
				enemy.landed.connect(spill_acid)
	elif enemy is ArmoredZombie:
		enemy.players = players
	elif enemy is Witch:
		enemy.allies = enemies
		if enemy is SummonerZombie:
			enemy.brood_called.connect(_on_brood_called)
			enemy.tombs_opened.connect(tombs_opened.emit)
		elif enemy is BufferZombie:
			enemy.wave_cast.connect(summoned.emit)
	elif enemy is Boss:
		enemy.help_called.connect(_on_help_called)
		enemy.blast_set.connect(blast_set.emit)
		enemy.special_started.connect(special_started.emit)
		enemy.volley_thrown.connect(volley_thrown.emit)
		enemy.built.connect(_on_built)
		enemy.prey = players
		enemy.kin_called.connect(_on_help_called.bind(Boss.KIN.get(enemy.type, Enemy.Type.FAST)))
		if not enemy.mirrored:
			enemy.players = players
			enemy.allies = enemies
		if enemy is InfectorBoss:
			enemy.bomb_thrown.connect(bomb_thrown.emit)
		elif enemy is NightGuard:
			enemy.phase_started.connect(_drop_scrap.bind(enemy))
	elif enemy is ScrapTurret:
		enemy.players = players
		if boss is ScrapperBoss:
			boss.turrets.append(enemy)
	elif enemy is Cocoon:
		enemy.hatched.connect(_on_hatched)
	if enemy.attack != null:
		enemy.attack.warned.connect(elite_warned.emit)
		enemy.attack.acid_fell.connect(spill_acid)
		enemy.attack.players = players
		if enemy.attack is AimAttack:
			enemy.attack.shot_fired.connect(_on_shot_fired)
	enemies.append(enemy)
	add_child(enemy)
	if enemy.is_elite:
		elites.append(enemy)


func clear_all() -> void:
	for enemy in enemies:
		enemy.queue_free()
	enemies.clear()
	elites.clear()
	boss = null
	_boss_spawned = false
	_remaining_in_wave = 0


func random_type(wave: int) -> Enemy.Type:
	var weights := {
		Enemy.Type.FAST: GameConfig.FAST_ZOMBIE_SPAWN_CHANCE,
		Enemy.Type.SLOW: GameConfig.SLOW_ZOMBIE_SPAWN_CHANCE,
		Enemy.Type.EXPLOSIVE: GameConfig.EXPLOSIVE_ZOMBIE_SPAWN_CHANCE,
	}
	if wave >= GameConfig.SPITTER_MIN_WAVE:
		weights[Enemy.Type.SPITTER] = GameConfig.SPITTER_ZOMBIE_SPAWN_CHANCE
	if wave >= GameConfig.HUNTER_MIN_WAVE:
		weights[Enemy.Type.HUNTER] = GameConfig.HUNTER_SPAWN_CHANCE
	if wave >= GameConfig.LEAPER_MIN_WAVE:
		weights[Enemy.Type.LEAPER] = GameConfig.LEAPER_ZOMBIE_SPAWN_CHANCE
	if wave >= GameConfig.BUFFER_MIN_WAVE:
		weights[Enemy.Type.BUFFER] = GameConfig.BUFFER_ZOMBIE_SPAWN_CHANCE
	if wave >= GameConfig.SUMMONER_MIN_WAVE:
		weights[Enemy.Type.SUMMONER] = GameConfig.SUMMONER_SPAWN_CHANCE
	if wave >= GameConfig.ARMORED_MIN_WAVE:
		weights[Enemy.Type.ARMORED] = GameConfig.ARMORED_ZOMBIE_SPAWN_CHANCE
	if wave >= GameConfig.BROOD_CARRIER_MIN_WAVE:
		weights[Enemy.Type.BROOD_CARRIER] = GameConfig.BROOD_CARRIER_SPAWN_CHANCE
	# La oleada de un jefe trae más de los suyos
	var boss_type := Boss.type_for_wave(wave)
	if boss_type >= 0 and weights.has(Boss.KIN[boss_type]):
		weights[Boss.KIN[boss_type]] *= GameConfig.BOSS_KIN_FACTOR
	return weights.keys()[_random.rand_weighted(PackedFloat32Array(weights.values()))]


## El que sigue en la oleada.
func _next_type() -> Enemy.Type:
	return _allowed(random_type(current_wave))


## El mismo tipo, o un rápido si es una bruja o un cazador y ya hay demasiados vivos.
func _allowed(type: Enemy.Type) -> Enemy.Type:
	if type == Enemy.Type.HUNTER:
		return type if _count_alive(type) < GameConfig.HUNTER_MAX_ALIVE else Enemy.Type.FAST
	if type != Enemy.Type.BUFFER and type != Enemy.Type.SUMMONER:
		return type
	var summoners := _count_alive(Enemy.Type.SUMMONER)
	if summoners + _count_alive(Enemy.Type.BUFFER) >= GameConfig.WITCH_MAX_ALIVE \
			or (type == Enemy.Type.SUMMONER and summoners >= GameConfig.SUMMONER_MAX_ALIVE):
		return Enemy.Type.FAST
	return type


## Cuántos hay vivos de ese tipo, contando los que están por entrar.
func _count_alive(type: Enemy.Type) -> int:
	var count := 0
	for enemy in enemies:
		count += int(enemy.type == type and enemy.alive)
	for enemy in _pending:
		count += int(enemy.type == type)
	return count


## Si la próxima invocadora puede salir mayor.
func _great_can_come() -> bool:
	if current_wave < GameConfig.GREAT_SUMMONER_MIN_WAVE:
		return false
	for enemy in enemies:
		if enemy.type == Enemy.Type.SUMMONER and enemy.is_variant and enemy.alive:
			return false
	return true


## Si quedan tan pocos que puede venir la oleada siguiente. Las crías de una invocadora no cuentan: nacen sin parar.
func _is_almost_clear() -> bool:
	if enemies.size() <= GameConfig.NEXT_WAVE_ENEMIES:
		return true
	if enemies.size() > GameConfig.NEXT_WAVE_ENEMIES + GameConfig.SUMMONER_MAX_BROOD * GameConfig.SUMMONER_MAX_ALIVE:
		return false
	var count := 0
	for enemy in enemies:
		count += int(enemy.summoner == 0)
	return count <= GameConfig.NEXT_WAVE_ENEMIES


func _update_wave(delta: float) -> void:
	if not spawn_enabled or _is_won:
		return
	if not _wave_in_progress:
		_start_next_wave()
		return
	if current_wave == GameConfig.FINAL_WAVE:
		_step_final(delta)
		return
	if is_wave_paused:
		return
	if _break_left > 0.0:
		_break_left -= delta
		if _break_left <= 0.0:
			_start_next_wave()
		return
	_wave_time += delta
	_step_spawns(delta)
	if boss == null and (_wave_time >= GameConfig.WAVE_TIME or (_remaining_in_wave <= 0 and _horde_left <= 0 and _is_almost_clear())):
		_remaining_in_wave = 0
		_horde_left = 0
		_break_left = GameConfig.WAVE_BREAK


## Los que entran en este cuadro. De a uno, aunque vengan en grupo: crear veinte juntos da un tirón.
func _step_spawns(delta: float) -> void:
	if _horde_left > 0 and _wave_time >= GameConfig.WAVE_SPAWN_TIME / 2.0:
		_spawn_horde()
	if _remaining_in_wave <= 0:
		return
	_spawn_timer += delta
	if _pack_left <= 0:
		var pack := mini(pack_size(current_wave), _remaining_in_wave)
		if _spawn_timer < _spawn_gap * pack:
			return
		_spawn_timer = 0.0
		_pack_left = pack
		_pack_place = _random_edge_point()
	# El jefe entra aunque el mapa esté lleno
	if enemies.size() < max_enemies or not _boss_spawned and Boss.type_for_wave(current_wave) >= 0:
		_spawn_next()
		_remaining_in_wave -= 1
		_pack_left -= 1


## Cuántos entran juntos en esa oleada.
static func pack_size(wave: int) -> int:
	return 1 if wave < GameConfig.PACK_MIN_WAVE else int(GameConfig.PACK_SIZE + GameConfig.PACK_PER_WAVE * (wave - GameConfig.PACK_MIN_WAVE))


## Cuántos trae la horda de esa oleada, para uno solo.
static func horde_size(wave: int) -> int:
	if wave < GameConfig.HORDE_MIN_WAVE or Boss.type_for_wave(wave) >= 0 or wave >= GameConfig.FINAL_WAVE:
		return 0
	return int(GameConfig.HORDE_COUNT + GameConfig.HORDE_PER_WAVE * (wave - GameConfig.HORDE_MIN_WAVE))


## Uno por cada lado: entran corriendo todos seguidos y caen de un par de tiros.
func _spawn_horde() -> void:
	if _horde_places.is_empty():
		for i in GameConfig.HORDE_SIDES:
			_horde_places.append(_random_edge_point())
	for place in _horde_places:
		if _horde_left <= 0 or enemies.size() >= max_enemies:
			return
		var enemy := create(Enemy.Type.FAST, _around(place), Vector3(GameConfig.HORDE_HEALTH, 1.0, GameConfig.HORDE_DAMAGE))
		enemy.xp = GameConfig.XP_HORDE
		add_enemy(enemy)
		_horde_left -= 1


## Un lugar cerca de `place` que tampoco se vea.
func _around(place: Vector2) -> Vector2:
	var spread := GameConfig.PACK_SPREAD
	var point := (place + Vector2(_random.randf_range(-spread, spread), _random.randf_range(-spread, spread))).clamp(Vector2.ZERO, Arena.size)
	return place if _is_seen(point) else point


## En equipo el mapa es grande: el que quedó lejos de todos y nadie ve vuelve a entrar más cerca.
func _recall_far() -> void:
	if _prey.size() < 1 or enemies.is_empty():
		return
	for i in RECALLS:
		_recall_index = (_recall_index + 1) % enemies.size()
		var enemy := enemies[_recall_index]
		if enemy.is_boss or enemy.is_rooted or enemy.airborne or not enemy.alive or enemy.errand != Vector2.INF:
			continue
		if _gap(enemy.position) > GameConfig.COOP_RECALL_DISTANCE ** 2 and not _is_seen(enemy.position):
			enemy.position = enemy.clamped_to_world(_random_edge_point())


## La oleada final es la pelea contra el Sereno: cuando cae, se gana. Lo acompañan pocos zombis, y solo de los más simples,
## para que se entienda lo que hace él.
func _step_final(delta: float) -> void:
	_final_timer -= delta
	if not _boss_spawned:
		if _final_timer <= 0.0:
			_boss_spawned = true
			_fall_before_final()
			boss = NightGuard.create_final(_final_place(), toughness, _crew_level())
			add_enemy(boss)
		return
	if boss == null:
		_is_won = true
		won.emit()
		return
	_spawn_timer += delta
	if _spawn_timer >= GameConfig.FINAL_SPAWN_INTERVAL / crowd and boss.alive:
		_spawn_timer = 0.0
		if enemies.size() < GameConfig.FINAL_ENEMIES * crowd:
			add_enemy(create(random_type(1), _random_edge_point()))


## Los que quedaban de la oleada anterior caen cuando llega el Sereno: la pelea es con él. Dejan su experiencia, pero ni
## explotan ni largan crías.
func _fall_before_final() -> void:
	for enemy in enemies:
		enemy.health = 0.0
		enemy.alive = false


## Aparece adentro del mapa y a la vista, del lado donde hay más lugar.
func _final_place() -> Vector2:
	var middle := Arena.size / 2.0
	var way := _target.direction_to(middle) if _target.distance_to(middle) > 60.0 else Vector2.UP
	return _target + way * GameConfig.FINAL_ARRIVAL_GAP


## Cada vez que el Sereno cambia de parte se le caen pedazos que sirven para reparar.
func _drop_scrap(enemy: Enemy) -> void:
	if loot == null:
		return
	for i in GameConfig.FINAL_SCRAP:
		var place := enemy.position + Vector2.from_angle(i * TAU / GameConfig.FINAL_SCRAP + 0.5) * enemy.size
		loot.add_item(LootManager.Kind.SCRAP, Player.clamped_to_world(place))


func _crew_level() -> int:
	return 1 if players.is_empty() else players[0].level


func _start_next_wave() -> void:
	current_wave += 1
	_wave_in_progress = true
	_boss_spawned = false
	boss = null
	_remaining_in_wave = roundi((GameConfig.WAVE_BASE_ENEMIES + (current_wave - 1) * GameConfig.WAVE_ENEMY_INCREMENT) * crowd)
	_elites_left = elite_count(current_wave)
	_wave_time = 0.0
	_break_left = 0.0
	_spawn_timer = 0.0
	_pack_left = 0
	_spawn_gap = minf(GameConfig.ENEMY_SPAWN_INTERVAL / crowd, GameConfig.WAVE_SPAWN_TIME / _remaining_in_wave)
	_horde_left = roundi(horde_size(current_wave) * crowd)
	_horde_places.clear()


## Cuántos mini jefes trae esa oleada.
static func elite_count(wave: int) -> int:
	if wave < GameConfig.ELITE_MIN_WAVE or Boss.type_for_wave(wave) >= 0:
		return 0
	return 1 + (wave - GameConfig.ELITE_MIN_WAVE) / GameConfig.ELITE_WAVES_PER_EXTRA


func _spawn_next() -> void:
	var corner := _pack_place if pack_size(current_wave) == 1 else _around(_pack_place)
	if not _boss_spawned and Boss.type_for_wave(current_wave) >= 0:
		_boss_spawned = true
		boss = Boss.create(current_wave, corner, boss_toughness, _crew_level())
		add_enemy(boss)
	elif _elites_left > 0 and elites.size() < GameConfig.ELITE_MAX_ALIVE and _random.randf() * _remaining_in_wave < _elites_left:
		# Repartidos en cualquier momento de la oleada
		_elites_left -= 1
		add_enemy(create_elite(_random_elite(), corner))
	else:
		var enemy := create(_next_type(), corner)
		var index := Enemy.VARIANTS.find(enemy.type)
		if index >= 0 and current_wave >= Enemy.VARIANT_WAVES[index] and _random.randf() < GameConfig.VARIANT_CHANCE:
			enemy.mutate()
		elif enemy.type == Enemy.Type.SUMMONER and _great_can_come() and _random.randf() < GameConfig.GREAT_SUMMONER_CHANCE:
			enemy.mutate()
		add_enemy(enemy)


func _random_elite() -> Enemy.Type:
	var index := _random.randi_range(0, Enemy.ELITES.size() - 1)
	while current_wave < ELITE_WAVES[index] or index == _last_elite or _allowed(Enemy.ELITES[index]) != Enemy.ELITES[index]:
		index = (index + 1) % Enemy.ELITES.size()
	_last_elite = index
	return Enemy.ELITES[index]


func create_elite(type: Enemy.Type, corner: Vector2) -> Enemy:
	var enemy := create(type, corner)
	enemy.promote()
	return enemy


## Los zombis que llama un jefe llegan corriendo desde los bordes.
func _on_help_called(count: int, type := Enemy.Type.FAST) -> void:
	for i in mini(count, max_enemies - enemies.size()):
		_pending.append(create(_allowed(type), _random_edge_point()))


## Un jefe clavó algo suyo en el piso.
func _on_built(kind: Enemy.Type, place: Vector2, toughness_: float) -> void:
	var enemy := create(kind, place)
	enemy.max_health = toughness_
	enemy.health = toughness_
	enemy.position = enemy.clamped_to_world(place)
	_pending.append(enemy)


## Nadie rompió el capullo a tiempo: salen todos corriendo, y un escupidor.
func _on_hatched(center: Vector2) -> void:
	for i in GameConfig.INFECTOR_COCOON_BROOD:
		var type := Enemy.Type.SPITTER if i == 0 else Enemy.Type.FAST
		var enemy := create(type, center)
		enemy.position = enemy.clamped_to_world(center + Vector2.from_angle(i * TAU / GameConfig.INFECTOR_COCOON_BROOD) * 40.0)
		_pending.append(enemy)


## Una tanda de la estampida: llegan todos juntos por el mismo lado, corriendo, y algunos son escupidores. Entran aunque el
## mapa ya esté cargado.
func send_stampede(count: int) -> void:
	var from := _random_edge_point()
	for i in mini(roundi(count * crowd), maxi(max_enemies, GameConfig.COOP_MAX_ENEMIES) - enemies.size() - _pending.size()):
		var spits := current_wave >= GameConfig.SPITTER_MIN_WAVE and (i + 1) % GameConfig.EVENT_STAMPEDE_SPITTER_EVERY == 0
		var enemy := create(Enemy.Type.SPITTER if spits else Enemy.Type.FAST, from + Vector2(_random.randf_range(-190, 190), _random.randf_range(-190, 190)))
		enemy.toughen(GameConfig.EVENT_STAMPEDE_HEALTH, 1.0)
		enemy.xp = GameConfig.XP_FAST_ZOMBIE
		_pending.append(enemy)


## Una tanda de la muralla: una fila de zombis con escudo, más débiles, a lo largo de un borde. Devuelve si entró alguno.
func send_shields(count: int) -> bool:
	count = mini(roundi(count * crowd), max_enemies - enemies.size() - _pending.size())
	if count <= 0:
		return false
	var middle := _map_edge_point()
	var is_side := middle.x <= 0.0 or middle.x >= Arena.size.x
	var row := Vector2.DOWN if is_side else Vector2.RIGHT
	# Que la fila entre entera, aunque toque cerca de una esquina
	var half := (count - 1) / 2.0 * GameConfig.EVENT_SHIELDS_SPREAD
	var margin := row * (half + GameConfig.EVENT_SHIELDS_SPREAD)
	middle = middle.clamp(margin, Arena.size - margin)
	for i in count:
		var place := middle + row * (i * GameConfig.EVENT_SHIELDS_SPREAD - half)
		var enemy := create(Enemy.Type.ARMORED, place, Vector3(GameConfig.EVENT_SHIELDS_HEALTH, GameConfig.EVENT_SHIELDS_SPEED, GameConfig.EVENT_SHIELDS_DAMAGE))
		enemy.position = enemy.clamped_to_world(place)
		enemy.xp = GameConfig.EVENT_SHIELDS_XP
		_pending.append(enemy)
	return true


## Los que cuidan los suministros: aparecen alrededor, nunca encima de una camioneta.
func send_guards(center: Vector2, count: int) -> void:
	for i in mini(roundi(count * crowd), max_enemies - enemies.size() - _pending.size()):
		_pending.append(create(_next_type(), _guard_place(center)))


func _guard_place(center: Vector2) -> Vector2:
	for i in 12:
		var reach := _random.randf_range(GameConfig.EVENT_SUPPLIES_GUARDS_NEAR, GameConfig.EVENT_SUPPLIES_GUARDS_FAR)
		var place := (center + Vector2.from_angle(_random.randf() * TAU) * reach).clamp(Vector2.ZERO, Arena.size)
		var is_free := place.distance_to(center) >= GameConfig.EVENT_SUPPLIES_GUARDS_NEAR
		for player in players:
			is_free = is_free and place.distance_to(player.position) >= GameConfig.EVENT_SUPPLIES_GUARDS_GAP
		if is_free:
			return place
	return _random_edge_point()


## Cuánto más aguantan los zombis de esta oleada que los de la primera.
func health_scale() -> float:
	return pow(GameConfig.WAVE_HEALTH_SCALING * wave_toughness, maxi(0, current_wave - 1))


## Por dónde entra un zombi: sin que nadie lo vea aparecer. Solo, por el borde del mapa. En equipo, apenas afuera de la
## pantalla de alguno de los que juegan, para que no tenga que cruzar todo el mapa.
func _random_edge_point() -> Vector2:
	if players.size() > 1:
		var crew := _random.randi_range(0, players.size() - 1)
		for i in 12:
			var player := players[(crew + i) % players.size()]
			if not player.alive:
				continue
			var area := Rect2(Game.camera_for(player.position), Game.VIEW_SIZE).grow(GameConfig.COOP_ARRIVAL_GAP)
			var point := area.position + area.size * Vector2(_random.randf(), _random.randf())
			match _random.randi_range(0, 3):
				0:
					point.y = area.position.y
				1:
					point.y = area.end.y
				2:
					point.x = area.position.x
				_:
					point.x = area.end.x
			if Rect2(Vector2.ZERO, Arena.size).has_point(point) and not _is_seen(point):
				return point
	return _map_edge_point()


## Un punto del borde del mapa que no se vea. El mapa es apenas más grande que la pantalla,
## así que si no aparece ninguno en unos intentos va el más lejano.
func _map_edge_point() -> Vector2:
	var visible_area := Enemy.view.grow(HIDDEN - Enemy.DRAW_MARGIN)
	var farthest := Vector2.ZERO
	for i in 8:
		var along := Vector2(_random.randf() * Arena.size.x, _random.randf() * Arena.size.y)
		var point := along
		match _random.randi_range(0, 3):
			0:
				point.y = 0.0
			1:
				point.y = Arena.size.y
			2:
				point.x = 0.0
			_:
				point.x = Arena.size.x
		if not visible_area.has_point(point) and (players.size() < 2 or not _is_seen(point)):
			return point
		if i == 0 or _gap(point) > _gap(farthest):
			farthest = point
	# Mala suerte: todos los sorteados se veían. Alguna esquina del estacionamiento siempre queda afuera
	for i in 4:
		var corner := Arena.size * Vector2(i % 2, i / 2)
		if not visible_area.has_point(corner) and not _is_seen(corner):
			return corner
	return farthest


## Si alguno de los que juegan lo tiene en su pantalla.
func _is_seen(point: Vector2) -> bool:
	for player in players:
		if Rect2(Game.camera_for(player.position), Game.VIEW_SIZE).grow(HIDDEN).has_point(point):
			return true
	return false


## Distancia al cuadrado hasta la camioneta más cercana.
func _gap(point: Vector2) -> float:
	var player := Player.closest(players, point) if players.size() > 1 else null
	return point.distance_squared_to(player.position if player != null else _target)


## `factor` cambia su vida, su velocidad y su daño. Los blindados que nacen más débiles traen el escudo más simple.
func create(type: Enemy.Type, corner: Vector2, factor := Vector3.ONE) -> Enemy:
	var scales := factor * Vector3(pow(GameConfig.WAVE_HEALTH_SCALING * wave_toughness, current_wave - 1),
			pow(GameConfig.WAVE_SPEED_SCALING, current_wave - 1),
			pow(GameConfig.WAVE_DAMAGE_SCALING, current_wave - 1))
	match type:
		Enemy.Type.SLOW:
			return SlowZombie.new(corner, scales)
		Enemy.Type.EXPLOSIVE:
			return ExplosiveZombie.new(corner, scales)
		Enemy.Type.SPITTER:
			return SpitterZombie.new(corner, scales)
		Enemy.Type.HUNTER:
			return HunterZombie.new(corner, scales)
		Enemy.Type.BUTCHER, Enemy.Type.ELECTRICIAN, Enemy.Type.DIGGER:
			return SoloElite.new(type, corner, scales)
		Enemy.Type.BUFFER:
			return BufferZombie.new(corner, scales, current_wave - GameConfig.BUFFER_MIN_WAVE)
		Enemy.Type.SUMMONER:
			return SummonerZombie.new(corner, scales)
		Enemy.Type.BROOD_CARRIER:
			return BroodCarrier.new(corner, scales)
		Enemy.Type.LEAPER:
			return LeaperZombie.new(corner, scales)
		Enemy.Type.ARMORED:
			return ArmoredZombie.new(corner, scales, ArmoredZombie.level_for_wave(current_wave) if factor.x >= 1.0 else 0)
		Enemy.Type.SCRAP_TURRET:
			return ScrapTurret.new(corner, scales)
		Enemy.Type.COCOON:
			return Cocoon.new(corner, scales)
		_:
			return FastZombie.new(corner, scales)


func _check_player_contact() -> void:
	for player in players:
		if player.alive:
			_check_contact(player)


func _check_contact(player: Player) -> void:
	var center := player.position
	var half := player.half_hitbox
	# Para mirar a cada zombi como si la camioneta estuviera derecha: girar punto por punto cuesta mucho más
	var straighten := Transform2D(-player.rotation, Vector2.ZERO)
	var ram := player.ram_damage() if player.is_moving() else 0.0
	for enemy in enemies:
		var radius := enemy.size / 2.0
		# La mayoría está lejos: esta cuenta rápida evita la completa
		var reach := Player.REACH + radius
		var place := enemy.get_position()
		if center.distance_squared_to(place) > reach * reach:
			continue
		if not enemy.alive or enemy.airborne:
			continue
		var local := straighten * (place - center)
		if local.distance_squared_to(local.clamp(-half, half)) > radius * radius:
			continue
		if enemy.can_damage():
			var hit := enemy.contact_damage()
			if ram > 0.0 and not enemy.is_boss and player.is_ahead(enemy.position):
				hit *= GameConfig.BULLDOZER_PROTECTION if player.has_special(UpgradeOption.Type.VEHICLE_BULLDOZER) else GameConfig.BUMPER_PROTECTION
				_run_over(player, enemy, ram)
				# Al blindado, el que queda aplastado no llega a morderlo y encima lo arregla; si son demasiados juntos, sí
				if not enemy.alive and player.salvage():
					continue
			player.damage(hit, Enemy.NAMES[enemy.type])
			enemy.reset_damage_cooldown()
			enemy.bite()
		var push := player.push_vector(enemy.position, radius)
		if push != Vector2.ZERO and not enemy.is_rooted:
			enemy.position = enemy.clamped_to_world(enemy.position + push)


## El paragolpes con púas lo lastima y lo manda a volar.
func _run_over(player: Player, enemy: Enemy, ram: float) -> void:
	enemy.take_damage(ram * health_scale())
	enemy.push(player.position.direction_to(enemy.position) * RAM_PUSH)
	if effects != null:
		effects.ram(enemy.position, player.position.angle_to_point(enemy.position), enemy.blood)


func _update_acid(delta: float) -> void:
	for shot in _acid_shots:
		shot.step(delta)
		var hit := false
		for player in players:
			if not hit and player.alive and shot.position.distance_to(player.position) < 20.0:
				hit = true
				player.damage(shot.damage, &"Ácido")
		if hit or shot.is_expired():
			_acid_puddles.append(AcidPuddle.new(shot.position))
			shot.lifetime = AcidShot.MAX_LIFETIME
	for i in range(_acid_shots.size() - 1, -1, -1):
		if _acid_shots[i].is_expired():
			acid_landed.emit(i, _acid_shots[i].position)
			_acid_shots.remove_at(i)
	for puddle in _acid_puddles:
		puddle.step(delta)
		for player in players:
			if player.alive and puddle.contains_point(player.position):
				player.damage(GameConfig.SPITTER_PUDDLE_DAMAGE * delta, &"Ácido")
	_remove_dry_puddles()


func _on_shot_fired(from: Vector2, angle: float, damage: float) -> void:
	_bullets.append(EnemyBullet.new(from, angle, damage))
	if effects != null and Enemy.view.has_point(from):
		effects.enemy_shot(from, angle)
		Sound.play_weapon(Weapon.Type.SHOTGUN)


## En un invitado se frenan al tocar a cualquiera, pero el golpe lo decide el anfitrión.
func _update_bullets(delta: float) -> void:
	for i in range(_bullets.size() - 1, -1, -1):
		var bullet := _bullets[i]
		var is_flying := bullet.step(delta)
		for player in players:
			if is_flying and player.alive and player.collides_with_circle(bullet.position, GameConfig.HUNTER_BULLET_SIZE):
				is_flying = false
				if effects != null:
					effects.scrap_hit(bullet.position, bullet.velocity.angle())
				if not is_mirror:
					player.damage(bullet.damage, Enemy.NAMES[Enemy.Type.HUNTER])
		if not is_flying:
			_bullets.remove_at(i)


func _remove_dry_puddles() -> void:
	for i in range(_acid_puddles.size() - 1, -1, -1):
		if _acid_puddles[i].is_expired():
			_acid_puddles.remove_at(i)


## El daño baja con la distancia. El aumento de la bruja solo cuenta contra la camioneta.
func _on_exploded(zombie: ExplosiveZombie) -> void:
	var radius := GameConfig.EXPLOSIVE_ZOMBIE_RADIUS
	var damage := GameConfig.EXPLOSIVE_ZOMBIE_EXPLOSION_DAMAGE
	if effects != null:
		effects.add_explosion(zombie.position, radius)
	Sound.play_explosion()
	for player in players:
		var player_distance := zombie.position.distance_to(player.position)
		if player.alive and player_distance <= radius:
			player.damage(zombie.boosted(damage) * (1.0 - player_distance / radius), &"Explosión")
	for enemy in enemies:
		var distance := zombie.position.distance_to(enemy.position)
		if enemy != zombie and enemy.alive and distance <= radius:
			enemy.take_damage(damage * (1.0 - distance / radius))


func _on_brood_burst(center: Vector2, scales: Vector3, count: int) -> void:
	for i in count:
		var angle := i * TAU / count
		var corner := center + Vector2.from_angle(angle) * GameConfig.BROOD_CARRIER_SPAWN_RADIUS
		var limit := Vector2(Arena.size.x - 20, Arena.size.y - 20)
		_pending.append(FastZombie.new(corner.clamp(Vector2(20, 20), limit), scales))


## Las crías de una invocadora, hasta donde haya lugar en el mapa.
func _on_brood_called(summoner: SummonerZombie, count: int) -> void:
	count = mini(count, max_enemies - enemies.size() - _pending.size())
	if count <= 0:
		return
	for i in count:
		var cub: Enemy
		var place := summoner.tomb_place(i)
		if summoner.is_variant:
			cub = create(Enemy.Type.ARMORED if _random.randf() < 0.5 else Enemy.Type.SPITTER, place,
					Vector3(GameConfig.GREAT_SUMMONER_BROOD_HEALTH, 1.0, GameConfig.GREAT_SUMMONER_BROOD_DAMAGE))
			cub.xp = GameConfig.XP_GREAT_SUMMONER_BROOD
		else:
			cub = FastZombie.new(place, summoner.brood_scales)
			cub.xp = GameConfig.XP_SUMMONER_BROOD
		cub.position = cub.clamped_to_world(place)
		cub.summoner = summoner.get_instance_id()
		SummonerZombie.bring_out(cub)
		_pending.append(cub)
	summoner.start_over()
	summoned.emit(summoner)


func _remove_dead() -> void:
	for i in range(enemies.size() - 1, -1, -1):
		var enemy := enemies[i]
		if enemy.alive or not enemy.can_be_removed():
			continue
		if enemy == boss:
			boss = null
		if (enemy.is_elite and enemy.type == Enemy.Type.BROOD_CARRIER) or (enemy.is_variant and enemy.type == Enemy.Type.EXPLOSIVE):
			spill_acid(enemy.position)
		_drop_xp(enemy)
		if effects != null:
			_show_death(enemy)
		total_kills += 1
		fell.emit(enemy.position)
		# Las crías no suman para las misiones: con la invocadora viva serían gratis
		if enemy.summoner == 0:
			enemy_killed.emit(enemy.type, enemy.is_boss or enemy.is_elite or enemy.type in HEAVY)
		if enemy.is_elite:
			elites.erase(enemy)
		enemies.remove_at(i)
		enemy.queue_free()


## Se ganó: los que quedaban caen todos juntos. No se borran, porque a un invitado le puede llegar tarde alguna noticia.
func fall_all() -> void:
	for enemy in enemies:
		if enemy.alive:
			_show_death(enemy)
		enemy.visible = false
	queue_redraw()


func _show_death(enemy: Enemy) -> void:
	effects.death(enemy.position, enemy.size, enemy.blood)
	if enemy.type not in BURSTING and Enemy.view.has_point(enemy.position):
		enemy.leave_body(_fallen)
	if enemy.is_elite:
		effects.elite_death(enemy.position, enemy.size, enemy.glow)
		Sound.play_explosion()


## Se murió en la computadora del anfitrión.
func remove_mirror(enemy: Enemy) -> void:
	if enemy == boss:
		boss = null
	enemies.erase(enemy)
	elites.erase(enemy)
	_show_death(enemy)
	if enemy is ExplosiveZombie:
		effects.add_explosion(enemy.position, GameConfig.EXPLOSIVE_ZOMBIE_RADIUS)
		Sound.play_explosion()
	elif enemy is BroodCarrier:
		effects.brood_burst(enemy.position)
	elif enemy is Witch:
		enemy.break_spell()
	elif enemy is InfectorBoss:
		effects.toxic_explosion(enemy.position, GameConfig.INFECTOR_DEATH_EXPLOSION_RADIUS)
	enemy.queue_free()


func _drop_xp(enemy: Enemy) -> void:
	if loot == null or enemy.xp == 0:
		return
	var amount := enemy.xp * enemy.xp_multiplier * bounty * xp_step(current_wave)
	if not enemy.is_boss:
		amount *= pow(GameConfig.WAVE_XP_SCALING, current_wave - 1)
	if enemy.is_elite:
		for i in GameConfig.ELITE_ORBS:
			var place := enemy.position + Vector2.from_angle(i * TAU / GameConfig.ELITE_ORBS) * enemy.size
			loot.spawn_xp_orb(place, roundi(amount / GameConfig.ELITE_ORBS), enemy.xp_rarity)
		for i in GameConfig.ELITE_SCRAP:
			loot.add_item(LootManager.Kind.SCRAP, enemy.position)
		return
	loot.spawn_xp_orb(enemy.position, roundi(amount), enemy.xp_rarity)


## El salto que pega la experiencia cada tantas oleadas, y lo que crece en cada una desde la 10.
static func xp_step(wave: int) -> float:
	var late := pow(GameConfig.XP_LATE_GROWTH, maxi(0, wave - GameConfig.XP_LATE_WAVE + 1))
	return (1.0 + wave / GameConfig.XP_STEP_WAVES * GameConfig.XP_STEP_BONUS) * late


func _draw() -> void:
	for enemy in enemies:
		if enemy.marks_ground and (enemy.is_boss or Enemy.view.has_point(enemy.position) or (enemy.attack != null and enemy.attack.is_warning()) \
				or (enemy is SummonerZombie and enemy.is_open)):
			enemy.draw_ground(self)
	for puddle in _acid_puddles:
		puddle.draw_on(self)
	for shot in _acid_shots:
		shot.draw_on(self)
	for bullet in _bullets:
		bullet.draw_on(self)
	draw_set_transform(Vector2.ZERO)
