class_name BruiserBoss
extends Enemy
## El Aplastador, jefe de la oleada 5: embiste desde lejos y hace temblar el piso de cerca.

enum State { WALKING, CHARGING, EARTHQUAKE, COOLDOWN }

const SPRITE := preload("res://assets/img/bruiser_boss.png")
const EARTHQUAKE_TIME := 0.5
## Primera fila visible de la imagen, como parte del alto.
const SPRITE_TOP := 178.0 / 1024.0

var state := State.WALKING

var _earthquake_cooldown := 0.0
var _charge_cooldown := 3.0
var _state_timer := 0.0
var _charge_direction := Vector2.ZERO


func _init(corner: Vector2) -> void:
	type = Type.BOSS_BRUISER
	is_boss = true
	max_health = GameConfig.BRUISER_BOSS_HEALTH
	speed = GameConfig.BRUISER_BOSS_SPEED
	size = GameConfig.BRUISER_BOSS_SIZE
	damage = GameConfig.BRUISER_BOSS_CONTACT_DAMAGE
	xp = GameConfig.XP_BRUISER_BOSS
	xp_rarity = XPOrb.Rarity.UNIQUE
	_spawn(corner, Vector3.ONE)


func step(delta: float, player_position: Vector2) -> void:
	_cool_down(delta)
	_earthquake_cooldown -= delta
	_charge_cooldown -= delta
	match state:
		State.WALKING:
			_walk(delta, player_position)
		State.CHARGING:
			_charge(delta, player_position)
		State.EARTHQUAKE:
			_shake(delta, player_position)
		State.COOLDOWN:
			_state_timer -= delta
			if _state_timer <= 0.0:
				state = State.WALKING
	_clamp_to_world()
	queue_redraw()


func _walk(delta: float, player_position: Vector2) -> void:
	var distance := position.distance_to(player_position)
	if _charge_cooldown <= 0.0 and distance > GameConfig.BRUISER_CHARGE_MIN_DISTANCE:
		state = State.CHARGING
		_state_timer = GameConfig.BRUISER_CHARGE_DURATION
		_charge_direction = position.direction_to(player_position)
	elif _earthquake_cooldown <= 0.0 and distance < GameConfig.BRUISER_EARTHQUAKE_RADIUS * 0.8:
		state = State.EARTHQUAKE
		_state_timer = EARTHQUAKE_TIME
	else:
		position += position.direction_to(player_position) * speed * delta


func _charge(delta: float, player_position: Vector2) -> void:
	_state_timer -= delta
	if _state_timer <= 0.0:
		_end_charge(0.5)
		return
	position += _charge_direction * GameConfig.BRUISER_CHARGE_SPEED * delta
	if position.distance_to(player_position) < size:
		hurt_player.emit(boosted(GameConfig.BRUISER_CHARGE_DAMAGE))
		_end_charge(0.8)


func _end_charge(pause: float) -> void:
	_rest(pause)
	_charge_cooldown = GameConfig.BRUISER_CHARGE_COOLDOWN


## El golpe llega a la mitad de la animación.
func _shake(delta: float, player_position: Vector2) -> void:
	var before := _state_timer
	_state_timer -= delta
	var half := EARTHQUAKE_TIME / 2.0
	if before > half and _state_timer <= half \
			and position.distance_to(player_position) <= GameConfig.BRUISER_EARTHQUAKE_RADIUS:
		hurt_player.emit(boosted(GameConfig.BRUISER_EARTHQUAKE_DAMAGE))
	if _state_timer <= 0.0:
		_rest(0.3)
		_earthquake_cooldown = GameConfig.BRUISER_EARTHQUAKE_COOLDOWN


func _rest(pause: float) -> void:
	state = State.COOLDOWN
	_state_timer = pause


## Altura local de la barra: encima de la cabeza y sin salirse del mapa por arriba.
func bar_top() -> float:
	return maxf((SPRITE_TOP - 0.5) * size * SPRITE_SCALE - 12.0, 18.0 - position.y)


func _draw_sprite() -> void:
	var side := size * SPRITE_SCALE
	draw_texture_rect(SPRITE, Rect2(-side / 2.0, -side / 2.0, side, side), false)


func _draw() -> void:
	if state == State.EARTHQUAKE:
		_draw_earthquake()
	_draw_sprite()
	if state == State.CHARGING:
		DrawUtil.oval(self, Rect2(-size / 2.0 - 10.0, -size / 2.0 - 5.0, size + 20.0, size + 10.0), Color.from_rgba8(255, 100, 50, 100))
	_draw_boss_bar(bar_top(), bar_top() - 5.0, Color.from_rgba8(180, 20, 20), "★ APLASTADOR ★", Color.from_rgba8(218, 165, 32))


func _draw_earthquake() -> void:
	var progress := 1.0 - _state_timer / EARTHQUAKE_TIME
	var radius := GameConfig.BRUISER_EARTHQUAKE_RADIUS * progress
	var alpha := 150.0 / 255.0 * (1.0 - progress)
	DrawUtil.ring(self, Vector2.ZERO, radius, Color(Color.from_rgba8(139, 90, 43), alpha), 8.0)
	DrawUtil.disc(self, Vector2.ZERO, radius / 2.0, Color(Color.from_rgba8(139, 90, 43), alpha / 2.0))
