class_name SpitterZombie
extends Enemy
## Mantiene distancia y escupe ácido.

signal acid_spat(shot: AcidShot)

var _fire_timer := 0.0
var _shot_damage := 0.0
var _bar_pixels := 0


func _init(corner: Vector2, scales := Vector3.ONE) -> void:
	type = Type.SPITTER
	max_health = GameConfig.SPITTER_ZOMBIE_HEALTH
	speed = GameConfig.SPITTER_ZOMBIE_SPEED
	size = GameConfig.SPITTER_ZOMBIE_SIZE
	damage = GameConfig.SPITTER_ZOMBIE_DAMAGE
	xp = GameConfig.XP_SPITTER_ZOMBIE
	blood = Color(0.32, 0.5, 0.08)
	figure = Figure.spitter
	_shot_damage = GameConfig.SPITTER_PROJECTILE_DAMAGE * scales.z
	_spawn(corner, scales)


func step(delta: float, player_position: Vector2) -> void:
	if not alive:
		return
	_cool_down(delta)
	var here := get_position()
	var distance := here.distance_to(player_position)
	_fire_timer += delta
	if distance <= GameConfig.SPITTER_ATTACK_RANGE and _fire_timer >= GameConfig.SPITTER_FIRE_RATE:
		_spit(player_position)
		_fire_timer = 0.0
	var walked := 0.0
	if distance < GameConfig.SPITTER_ATTACK_RANGE * 0.6 * 0.7:
		here += player_position.direction_to(here) * speed * delta
		walked = -speed * delta  # retrocede sin dejar de mirar a la camioneta
	elif distance > GameConfig.SPITTER_ATTACK_RANGE * 0.9:
		here += here.direction_to(player_position) * speed * delta
		walked = speed * delta
	if walked != 0.0:
		set_position(clamped_to_world(here))
	_animate_walk(player_position - here, walked)
	_refresh_bar()


## Escupió en la computadora del anfitrión.
func mirror_spit() -> void:
	_fire_timer = 0.0


func follow(delta: float, target: Vector2, blend: float) -> void:
	super(delta, target, blend)
	_fire_timer += delta
	_refresh_bar()


func _refresh_bar() -> void:
	# La barra de carga crece de a un píxel: no hace falta redibujar en cada cuadro
	var pixels := int(minf(_fire_timer / GameConfig.SPITTER_FIRE_RATE, 1.0) * size)
	if pixels != _bar_pixels:
		_bar_pixels = pixels
		queue_redraw()


func _spit(target: Vector2) -> void:
	if target != position:
		var velocity := position.direction_to(target) * GameConfig.SPITTER_PROJECTILE_SPEED
		acid_spat.emit(AcidShot.new(position, velocity, boosted(_shot_damage)))


func _draw() -> void:
	_draw_figure()
	if not alive:
		return
	_draw_health_bar()
	if _fire_timer < GameConfig.SPITTER_FIRE_RATE:
		var corner := Vector2(-size / 2.0, figure.head - 12.0)
		_rect(Rect2(corner, Vector2(size, 3)), Color.from_rgba8(64, 64, 64))
		_rect(Rect2(corner, Vector2(size * _fire_timer / GameConfig.SPITTER_FIRE_RATE, 3)), Color.from_rgba8(180, 255, 50))
