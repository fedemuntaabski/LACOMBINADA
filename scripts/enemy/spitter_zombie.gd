class_name SpitterZombie
extends Enemy
## Mantiene distancia y escupe ácido.

signal acid_spat(shot: AcidShot)

var _fire_timer := 0.0
var _shot_damage := 0.0


func _init(corner: Vector2, scales := Vector3.ONE) -> void:
	type = Type.SPITTER
	max_health = GameConfig.SPITTER_ZOMBIE_HEALTH
	speed = GameConfig.SPITTER_ZOMBIE_SPEED
	size = GameConfig.SPITTER_ZOMBIE_SIZE
	damage = GameConfig.SPITTER_ZOMBIE_DAMAGE
	xp = GameConfig.XP_SPITTER_ZOMBIE
	sprite = Atlas.SPITTER_ZOMBIE
	_shot_damage = GameConfig.SPITTER_PROJECTILE_DAMAGE * scales.z
	_spawn(corner, scales)


func step(delta: float, player_position: Vector2) -> void:
	if not alive:
		return
	_cool_down(delta)
	var distance := position.distance_to(player_position)
	_fire_timer += delta
	if distance <= GameConfig.SPITTER_ATTACK_RANGE and _fire_timer >= GameConfig.SPITTER_FIRE_RATE:
		_spit(player_position)
		_fire_timer = 0.0
	if distance < GameConfig.SPITTER_ATTACK_RANGE * 0.6 * 0.7:
		position += player_position.direction_to(position) * speed * delta
	elif distance > GameConfig.SPITTER_ATTACK_RANGE * 0.9:
		_move_towards(player_position, delta)
	_clamp_to_world()
	_redraw_if_seen()


func _spit(target: Vector2) -> void:
	if target != position:
		var velocity := position.direction_to(target) * GameConfig.SPITTER_PROJECTILE_SPEED
		acid_spat.emit(AcidShot.new(position, velocity, boosted(_shot_damage)))


func _draw() -> void:
	_draw_sprite()
	if not alive:
		return
	_draw_health_bar()
	if _fire_timer < GameConfig.SPITTER_FIRE_RATE:
		var corner := Vector2(-size / 2.0, -size / 2.0 - 12.0)
		DrawUtil.rect(self, Rect2(corner, Vector2(size, 3)), Color.from_rgba8(64, 64, 64))
		DrawUtil.rect(self, Rect2(corner, Vector2(size * _fire_timer / GameConfig.SPITTER_FIRE_RATE, 3)), Color.from_rgba8(180, 255, 50))
