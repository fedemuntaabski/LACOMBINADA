class_name HunterZombie
extends Enemy
## El cazador: se planta lejos, apunta con una línea roja y dispara una ráfaga corta. No deja nada en el piso.


func _init(corner: Vector2, scales := Vector3.ONE) -> void:
	type = Type.HUNTER
	max_health = GameConfig.HUNTER_HEALTH
	speed = GameConfig.HUNTER_SPEED
	size = GameConfig.HUNTER_SIZE
	damage = GameConfig.HUNTER_DAMAGE
	xp = GameConfig.XP_HUNTER
	figure = Figure.hunter
	attack = AimAttack.new(self, GameConfig.HUNTER_SHOT_DAMAGE * scales.z)
	marks_ground = true
	_spawn(corner, scales)


func step(delta: float, player_position: Vector2) -> void:
	if not alive:
		return
	_cool_down(delta)
	if attack.step(delta, player_position):
		_animate_walk(attack.facing(player_position) - position, 0.0)
		return
	var here := get_position()
	var distance := here.distance_to(player_position)
	var walked := 0.0
	if distance < GameConfig.HUNTER_NEAR:
		here += player_position.direction_to(here) * speed * delta
		walked = -speed * delta  # retrocede sin dejar de mirar a la camioneta
	elif distance > GameConfig.HUNTER_FAR:
		here += here.direction_to(player_position) * speed * delta
		walked = speed * delta
	if walked != 0.0:
		set_position(clamped_to_world(here))
	_animate_walk(player_position - here, walked)


func _facing(way: Vector2) -> Vector2:
	return attack.facing(position + way) - position
