class_name EnemyManager
extends Node2D
## Oleadas, aparición de enemigos, ácido y choques con las camionetas.

## Las usa el anfitrión para avisarles a los demás.
signal acid_spat(enemy: Enemy, shot: AcidShot)
signal acid_landed(index: int, center: Vector2)
signal bomb_thrown(center: Vector2)
signal volley_thrown(center: Vector2, angle: float, is_ring: bool)
signal leapt(enemy: Enemy, target: Vector2)
## `is_heavy`: de los que aguantan mucho, jefes incluidos.
signal enemy_killed(type: int, is_heavy: bool)

## Los que cuentan como pesados para las misiones.
const HEAVY: Array[Enemy.Type] = [Enemy.Type.SLOW, Enemy.Type.BROOD_CARRIER, Enemy.Type.ARMORED]
## Cuánto manda a volar el paragolpes, en píxeles.
const RAM_PUSH := 70.0
## Lo que falta para que un punto entre en la pantalla.
const HIDDEN := 40.0

var enemies: Array[Enemy] = []
## Las camionetas de la partida. Cada zombi va hacia la que tiene más cerca.
var players: Array[Player] = []
var loot: LootManager
var effects: EffectLayer

var current_wave := 0
var total_kills := 0
var spawn_enabled := true
## Cuántas veces más zombis trae cada oleada, y más vida los jefes, cuando juegan varios.
var crowd := 1.0
var toughness := 1.0
## Cuánto más se endurecen los zombis en cada oleada, y cuántos entran a la vez.
var wave_toughness := 1.0
var max_enemies := GameConfig.MAX_ENEMIES_ON_MAP
## El jefe vivo de esta oleada, o null.
var boss: Boss

var _random := RandomNumberGenerator.new()
var _remaining_in_wave := 0
var _spawn_timer := 0.0
var _wave_in_progress := false
var _boss_spawned := false
## Los que nacen durante el recorrido se suman al terminarlo.
var _pending: Array[Enemy] = []
var _acid_shots: Array[AcidShot] = []
var _acid_puddles: Array[AcidPuddle] = []
var _had_ground := false
var _target := Vector2.ZERO


func _init() -> void:
	# Los que están más abajo en la pantalla tapan a los de atrás
	y_sort_enabled = true


## Los que estaban por nacer todavía no cuelgan de nadie: hay que soltarlos a mano.
func _exit_tree() -> void:
	for enemy in _pending:
		enemy.free()
	_pending.clear()


func step(delta: float, player_position: Vector2) -> void:
	_target = player_position
	_update_wave(delta)
	var has_ground := not _acid_shots.is_empty() or not _acid_puddles.is_empty()
	for enemy in enemies:
		if enemy.timers_running:
			enemy.update_buff(delta)
		enemy.step(delta, player_position if players.size() < 2 else _target_for(enemy))
		has_ground = has_ground or enemy.marks_ground
	for enemy in _pending:
		add_enemy(enemy)
	_pending.clear()
	_update_acid(delta)
	_check_player_contact()
	_remove_dead()
	# Acá solo se dibuja lo que va en el piso; un cuadro de más borra lo último
	if has_ground or _had_ground:
		queue_redraw()
	_had_ground = has_ground


## Lo mismo en la computadora de un invitado: el anfitrión decide y acá solo se ve.
func step_mirror(delta: float) -> void:
	var has_ground := not _acid_shots.is_empty() or not _acid_puddles.is_empty()
	for enemy in enemies:
		if enemy.timers_running:
			enemy.update_buff(delta)
		has_ground = has_ground or enemy.marks_ground
	for shot in _acid_shots:
		shot.step(delta)
	for puddle in _acid_puddles:
		puddle.step(delta)
	_remove_dry_puddles()
	if has_ground or _had_ground:
		queue_redraw()
	_had_ground = has_ground


## Un escupitajo terminó en ese lugar y deja un charco.
func land_acid(index: int, center: Vector2) -> void:
	if index < _acid_shots.size():
		_acid_shots.remove_at(index)
	_acid_puddles.append(AcidPuddle.new(center))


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
	elif enemy is BroodCarrier:
		enemy.burst.connect(_on_brood_burst)
	elif enemy is LeaperZombie:
		enemy.leapt.connect(leapt.emit)
		if not enemy.mirrored:
			enemy.players = players
	elif enemy is BufferZombie:
		enemy.allies = enemies
	elif enemy is Boss:
		enemy.help_called.connect(_on_help_called)
		enemy.kin_called.connect(_on_help_called.bind(Boss.KIN[enemy.type]))
		if not enemy.mirrored:
			enemy.players = players
		if enemy is InfectorBoss:
			enemy.bomb_thrown.connect(bomb_thrown.emit)
		elif enemy is ScrapperBoss:
			enemy.volley_thrown.connect(volley_thrown.emit)
	enemies.append(enemy)
	add_child(enemy)


func clear_all() -> void:
	for enemy in enemies:
		enemy.queue_free()
	enemies.clear()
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
	if wave >= GameConfig.LEAPER_MIN_WAVE:
		weights[Enemy.Type.LEAPER] = GameConfig.LEAPER_ZOMBIE_SPAWN_CHANCE
	if wave >= GameConfig.BUFFER_MIN_WAVE:
		weights[Enemy.Type.BUFFER] = GameConfig.BUFFER_ZOMBIE_SPAWN_CHANCE
	if wave >= GameConfig.ARMORED_MIN_WAVE:
		weights[Enemy.Type.ARMORED] = GameConfig.ARMORED_ZOMBIE_SPAWN_CHANCE
	if wave >= GameConfig.BROOD_CARRIER_MIN_WAVE:
		weights[Enemy.Type.BROOD_CARRIER] = GameConfig.BROOD_CARRIER_SPAWN_CHANCE
	# La oleada de un jefe trae más de los suyos
	var boss_type := Boss.type_for_wave(wave)
	if boss_type >= 0 and weights.has(Boss.KIN[boss_type]):
		weights[Boss.KIN[boss_type]] *= GameConfig.BOSS_KIN_FACTOR
	return weights.keys()[_random.rand_weighted(PackedFloat32Array(weights.values()))]


func _update_wave(delta: float) -> void:
	if not spawn_enabled:
		return
	if not _wave_in_progress:
		_start_next_wave()
	elif _remaining_in_wave > 0:
		_spawn_timer += delta
		if _spawn_timer >= GameConfig.ENEMY_SPAWN_INTERVAL / crowd:
			_spawn_timer = 0.0
			if enemies.size() < max_enemies:
				_spawn_next()
				_remaining_in_wave -= 1
	elif enemies.size() <= GameConfig.NEXT_WAVE_ENEMIES and boss == null:
		_start_next_wave()


func _start_next_wave() -> void:
	current_wave += 1
	_wave_in_progress = true
	_boss_spawned = false
	boss = null
	_remaining_in_wave = roundi((GameConfig.WAVE_BASE_ENEMIES + (current_wave - 1) * GameConfig.WAVE_ENEMY_INCREMENT) * crowd)


func _spawn_next() -> void:
	var corner := _random_edge_point()
	if not _boss_spawned and Boss.type_for_wave(current_wave) >= 0:
		_boss_spawned = true
		boss = Boss.create(current_wave, corner, toughness)
		add_enemy(boss)
	else:
		add_enemy(create(random_type(current_wave), corner))


## Los zombis que llama un jefe llegan corriendo desde los bordes.
func _on_help_called(count: int, type := Enemy.Type.FAST) -> void:
	for i in mini(count, max_enemies - enemies.size()):
		_pending.append(create(type, _random_edge_point()))


## Cuánto más aguantan los zombis de esta oleada que los de la primera.
func health_scale() -> float:
	return pow(GameConfig.WAVE_HEALTH_SCALING * wave_toughness, maxi(0, current_wave - 1))


## Un punto del borde del mapa que no se vea. El mapa es apenas más grande que la pantalla,
## así que si no aparece ninguno en unos intentos va el más lejano.
func _random_edge_point() -> Vector2:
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


func _target_for(enemy: Enemy) -> Vector2:
	var player := Player.closest(players, enemy.position)
	return player.position if player != null else _target


func create(type: Enemy.Type, corner: Vector2) -> Enemy:
	var scales := Vector3(pow(GameConfig.WAVE_HEALTH_SCALING * wave_toughness, current_wave - 1),
			pow(GameConfig.WAVE_SPEED_SCALING, current_wave - 1),
			pow(GameConfig.WAVE_DAMAGE_SCALING, current_wave - 1))
	match type:
		Enemy.Type.SLOW:
			return SlowZombie.new(corner, scales)
		Enemy.Type.EXPLOSIVE:
			return ExplosiveZombie.new(corner, scales)
		Enemy.Type.SPITTER:
			return SpitterZombie.new(corner, scales)
		Enemy.Type.BUFFER:
			return BufferZombie.new(corner, scales)
		Enemy.Type.BROOD_CARRIER:
			return BroodCarrier.new(corner, scales)
		Enemy.Type.LEAPER:
			return LeaperZombie.new(corner, scales)
		Enemy.Type.ARMORED:
			return ArmoredZombie.new(corner, scales)
		_:
			return FastZombie.new(corner, scales)


func _check_player_contact() -> void:
	for player in players:
		if player.alive:
			_check_contact(player)


func _check_contact(player: Player) -> void:
	var center := player.position
	var has_bumper := player.is_moving() and player.has_special(UpgradeOption.Type.VEHICLE_BUMPER)
	for enemy in enemies:
		var radius := enemy.size / 2.0
		# La mayoría está lejos: esta cuenta rápida evita la completa
		var reach := Player.REACH + radius
		if center.distance_squared_to(enemy.position) > reach * reach:
			continue
		if not enemy.alive or enemy.airborne or not player.collides_with_circle(enemy.position, radius):
			continue
		if enemy.can_damage():
			var hit := enemy.contact_damage()
			if has_bumper and not enemy.is_boss and player.is_ahead(enemy.position):
				hit *= GameConfig.BUMPER_PROTECTION
				_run_over(player, enemy)
			player.damage(hit, Enemy.NAMES[enemy.type])
			enemy.reset_damage_cooldown()
		var push := player.push_vector(enemy.position, radius)
		if push != Vector2.ZERO:
			enemy.position = enemy.clamped_to_world(enemy.position + push)


## El paragolpes con púas lo lastima y lo manda a volar.
func _run_over(player: Player, enemy: Enemy) -> void:
	enemy.take_damage(GameConfig.BUMPER_DAMAGE * health_scale())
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


func _remove_dry_puddles() -> void:
	for i in range(_acid_puddles.size() - 1, -1, -1):
		if _acid_puddles[i].is_expired():
			_acid_puddles.remove_at(i)


## El daño baja con la distancia. El aumento del potenciador solo cuenta contra la camioneta.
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


func _on_brood_burst(center: Vector2, scales: Vector3) -> void:
	for i in GameConfig.BROOD_CARRIER_SPAWN_COUNT:
		var angle := i * TAU / GameConfig.BROOD_CARRIER_SPAWN_COUNT
		var corner := center + Vector2.from_angle(angle) * GameConfig.BROOD_CARRIER_SPAWN_RADIUS
		var limit := Vector2(Arena.size.x - 20, Arena.size.y - 20)
		_pending.append(FastZombie.new(corner.clamp(Vector2(20, 20), limit), scales))


func _remove_dead() -> void:
	for i in range(enemies.size() - 1, -1, -1):
		var enemy := enemies[i]
		if enemy.alive or not enemy.can_be_removed():
			continue
		if enemy == boss:
			boss = null
		_drop_xp(enemy)
		if effects != null:
			effects.death(enemy.position, enemy.size, enemy.blood)
		total_kills += 1
		enemy_killed.emit(enemy.type, enemy.is_boss or enemy.type in HEAVY)
		enemies.remove_at(i)
		enemy.queue_free()


## Se murió en la computadora del anfitrión.
func remove_mirror(enemy: Enemy) -> void:
	if enemy == boss:
		boss = null
	enemies.erase(enemy)
	effects.death(enemy.position, enemy.size, enemy.blood)
	if enemy is ExplosiveZombie:
		effects.add_explosion(enemy.position, GameConfig.EXPLOSIVE_ZOMBIE_RADIUS)
		Sound.play_explosion()
	elif enemy is BroodCarrier:
		effects.brood_burst(enemy.position)
	elif enemy is InfectorBoss:
		effects.toxic_explosion(enemy.position, GameConfig.INFECTOR_DEATH_EXPLOSION_RADIUS)
	enemy.queue_free()


func _drop_xp(enemy: Enemy) -> void:
	if loot == null:
		return
	var amount := roundi(enemy.xp * enemy.xp_multiplier)
	if not enemy.is_boss:
		amount = roundi(enemy.xp * pow(GameConfig.WAVE_XP_SCALING, current_wave - 1) * enemy.xp_multiplier)
	loot.spawn_xp_orb(enemy.position, amount, enemy.xp_rarity)


func _draw() -> void:
	for enemy in enemies:
		if enemy.marks_ground and (enemy.is_boss or Enemy.view.has_point(enemy.position)):
			enemy.draw_ground(self)
	for puddle in _acid_puddles:
		puddle.draw_on(self)
	for shot in _acid_shots:
		shot.draw_on(self)
