class_name EnemyManager
extends Node2D
## Oleadas, aparición de enemigos, ácido y choques con la camioneta.

var enemies: Array[Enemy] = []
var player: Player
var loot: LootManager
var effects: EffectLayer

var current_wave := 0
var total_kills := 0
var spawn_enabled := true
## El jefe vivo de esta oleada, o null.
var boss: Enemy

var _random := RandomNumberGenerator.new()
var _remaining_in_wave := 0
var _spawn_timer := 0.0
var _wave_in_progress := false
var _boss_spawned := false
## Los que nacen durante el recorrido se suman al terminarlo.
var _pending: Array[Enemy] = []
var _acid_shots: Array[AcidShot] = []
var _acid_puddles: Array[AcidPuddle] = []
var _target := Vector2.ZERO


func step(delta: float, player_position: Vector2) -> void:
	_target = player_position
	_update_wave(delta)
	for enemy in enemies:
		enemy.update_buff(delta)
		enemy.step(delta, player_position)
	for enemy in _pending:
		add_enemy(enemy)
	_pending.clear()
	_update_acid(delta, player_position)
	_check_player_contact()
	_remove_dead()
	queue_redraw()


func add_enemy(enemy: Enemy) -> void:
	enemy.hurt_player.connect(_hurt_player)
	if enemy is ExplosiveZombie:
		enemy.exploded.connect(_on_exploded)
	elif enemy is SpitterZombie:
		enemy.acid_spat.connect(func(shot: AcidShot) -> void: _acid_shots.append(shot))
	elif enemy is BroodCarrier:
		enemy.burst.connect(_on_brood_burst)
	elif enemy is BufferZombie:
		enemy.allies = enemies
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
	if wave >= GameConfig.BUFFER_MIN_WAVE:
		weights[Enemy.Type.BUFFER] = GameConfig.BUFFER_ZOMBIE_SPAWN_CHANCE
	if wave >= GameConfig.BROOD_CARRIER_MIN_WAVE:
		weights[Enemy.Type.BROOD_CARRIER] = GameConfig.BROOD_CARRIER_SPAWN_CHANCE
	return weights.keys()[_random.rand_weighted(PackedFloat32Array(weights.values()))]


func _update_wave(delta: float) -> void:
	if not spawn_enabled:
		return
	if not _wave_in_progress:
		_start_next_wave()
	elif _remaining_in_wave > 0:
		_spawn_timer += delta
		if _spawn_timer >= GameConfig.ENEMY_SPAWN_INTERVAL:
			_spawn_timer = 0.0
			if enemies.size() < GameConfig.MAX_ENEMIES_ON_MAP:
				_spawn_next()
				_remaining_in_wave -= 1
	elif enemies.is_empty():
		_start_next_wave()


func _start_next_wave() -> void:
	current_wave += 1
	_wave_in_progress = true
	_boss_spawned = false
	boss = null
	_remaining_in_wave = GameConfig.WAVE_BASE_ENEMIES + (current_wave - 1) * GameConfig.WAVE_ENEMY_INCREMENT


func _spawn_next() -> void:
	var corner := _random_edge_point()
	if not _boss_spawned and current_wave in [GameConfig.BRUISER_BOSS_WAVE, GameConfig.INFECTOR_BOSS_WAVE]:
		_boss_spawned = true
		if current_wave == GameConfig.BRUISER_BOSS_WAVE:
			boss = BruiserBoss.new(corner)
		else:
			boss = InfectorBoss.new(corner)
		add_enemy(boss)
	else:
		add_enemy(_create(random_type(current_wave), corner))


func _random_edge_point() -> Vector2:
	var margin := GameConfig.ENEMY_SPAWN_MARGIN
	var x := _random.randf() * GameConfig.WORLD_WIDTH
	var y := _random.randf() * GameConfig.WORLD_HEIGHT
	match _random.randi_range(0, 3):
		0:
			return Vector2(x, margin)
		1:
			return Vector2(x, GameConfig.WORLD_HEIGHT - margin)
		2:
			return Vector2(margin, y)
		_:
			return Vector2(GameConfig.WORLD_WIDTH - margin, y)


func _create(type: Enemy.Type, corner: Vector2) -> Enemy:
	var scales := Vector3(pow(GameConfig.WAVE_HEALTH_SCALING, current_wave - 1),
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
		_:
			return FastZombie.new(corner, scales)


func _check_player_contact() -> void:
	if player == null or not player.alive:
		return
	for enemy in enemies:
		var radius := enemy.size / 2.0
		if not enemy.alive or not player.collides_with_circle(enemy.position, radius):
			continue
		if enemy.can_damage():
			player.damage(enemy.contact_damage())
			enemy.reset_damage_cooldown()
		var push := player.push_vector(enemy.position, radius)
		if push != Vector2.ZERO:
			enemy.position = enemy.clamped_to_world(enemy.position + push)


func _update_acid(delta: float, player_position: Vector2) -> void:
	for shot in _acid_shots:
		shot.step(delta)
		var hit := shot.position.distance_to(player_position) < 20.0
		if hit:
			_hurt_player(shot.damage)
		if hit or shot.is_expired():
			_acid_puddles.append(AcidPuddle.new(shot.position))
			shot.lifetime = AcidShot.MAX_LIFETIME
	_acid_shots = _acid_shots.filter(func(shot: AcidShot) -> bool: return not shot.is_expired())
	for puddle in _acid_puddles:
		puddle.step(delta)
		if puddle.contains_point(player_position):
			_hurt_player(GameConfig.SPITTER_PUDDLE_DAMAGE * delta)
	_acid_puddles = _acid_puddles.filter(func(puddle: AcidPuddle) -> bool: return not puddle.is_expired())


func _hurt_player(damage: float) -> void:
	if player != null and player.alive:
		player.damage(damage)


## El daño baja con la distancia. El aumento del potenciador solo cuenta contra la camioneta.
func _on_exploded(zombie: ExplosiveZombie) -> void:
	var radius := GameConfig.EXPLOSIVE_ZOMBIE_RADIUS
	var damage := GameConfig.EXPLOSIVE_ZOMBIE_EXPLOSION_DAMAGE
	if effects != null:
		effects.add_explosion(zombie.position, radius)
	Sound.play_explosion()
	var player_distance := zombie.position.distance_to(_target)
	if player_distance <= radius:
		_hurt_player(zombie.boosted(damage) * (1.0 - player_distance / radius))
	for enemy in enemies:
		var distance := zombie.position.distance_to(enemy.position)
		if enemy != zombie and enemy.alive and distance <= radius:
			enemy.take_damage(damage * (1.0 - distance / radius))


func _on_brood_burst(center: Vector2, scales: Vector3) -> void:
	for i in GameConfig.BROOD_CARRIER_SPAWN_COUNT:
		var angle := i * TAU / GameConfig.BROOD_CARRIER_SPAWN_COUNT
		var corner := center + Vector2.from_angle(angle) * GameConfig.BROOD_CARRIER_SPAWN_RADIUS
		var limit := Vector2(GameConfig.WORLD_WIDTH - 20, GameConfig.WORLD_HEIGHT - 20)
		_pending.append(FastZombie.new(corner.clamp(Vector2(20, 20), limit), scales))


func _remove_dead() -> void:
	for i in range(enemies.size() - 1, -1, -1):
		var enemy := enemies[i]
		if not enemy.can_be_removed():
			continue
		if enemy == boss:
			boss = null
		_drop_xp(enemy)
		total_kills += 1
		enemies.remove_at(i)
		enemy.queue_free()


func _drop_xp(enemy: Enemy) -> void:
	if loot == null:
		return
	var amount := enemy.xp
	if not enemy.is_boss:
		amount = roundi(enemy.xp * pow(GameConfig.WAVE_XP_SCALING, current_wave - 1) * enemy.xp_multiplier)
	loot.spawn_xp_orb(enemy.position, amount, enemy.xp_rarity)


func _draw() -> void:
	for puddle in _acid_puddles:
		puddle.draw_on(self)
	for shot in _acid_shots:
		shot.draw_on(self)
