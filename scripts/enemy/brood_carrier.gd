class_name BroodCarrier
extends Enemy
## Al morir se infla medio segundo y revienta en varios zombis rápidos.

signal burst(center: Vector2, scales: Vector3, count: int)

const BURST_TIME := 0.5
const SWOLLEN := Color(1.7, 1.05, 0.85)

var _has_burst := false
var _death_timer := 0.0
## Vida, velocidad y daño de los zombis que lleva adentro.
var _brood_scales := Vector3.ONE
var _brood_count := GameConfig.BROOD_CARRIER_SPAWN_COUNT


func _init(corner: Vector2, scales := Vector3.ONE) -> void:
	type = Type.BROOD_CARRIER
	max_health = GameConfig.BROOD_CARRIER_HEALTH
	speed = GameConfig.BROOD_CARRIER_SPEED
	size = GameConfig.BROOD_CARRIER_SIZE
	damage = GameConfig.BROOD_CARRIER_DAMAGE
	xp = GameConfig.XP_BROOD_CARRIER
	xp_rarity = XPOrb.Rarity.SPECIAL
	figure = Figure.brood
	_brood_scales = Vector3(scales.x * GameConfig.BROOD_CARRIER_SPAWN_HEALTH_SCALE, 1.0,
			scales.z * GameConfig.BROOD_CARRIER_SPAWN_DAMAGE_SCALE)
	is_walker = true
	_spawn(corner, scales)


func promote() -> void:
	super()
	_brood_count *= GameConfig.ELITE_BROOD
	attack = EliteAttack.new(self)
	marks_ground = true


func step(delta: float, player_position: Vector2) -> void:
	if attack != null and alive and attack.step(delta, player_position):
		_cool_down(delta)
		_animate_walk(player_position - position, 0.0)
	else:
		super(delta, player_position)
	if alive or _has_burst:
		return
	_death_timer += delta
	queue_redraw()
	if _death_timer >= BURST_TIME:
		_has_burst = true
		if effects != null:
			effects.brood_burst(position)
		burst.emit(position, _brood_scales, _brood_count)


## Se está hinchando en la computadora del anfitrión.
func mirror_death() -> void:
	alive = false


func follow(delta: float, target: Vector2, blend: float) -> void:
	super(delta, target, blend)
	if not alive:
		_death_timer += delta
		queue_redraw()


func can_be_removed() -> bool:
	return not alive and _has_burst


func _draw() -> void:
	if alive:
		super()
		return
	# Se hincha a los tirones y se pone rojo
	var progress := minf(1.0, _death_timer / BURST_TIME)
	var swelling := 1.0 + progress * 0.3 + sin(_death_timer * 50.0) * 0.05 * progress
	figure.draw_shadow(self)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(swelling, 2.0 - swelling + progress * 0.3))
	figure.draw(self, _direction, _frame, Vector2.ZERO, Color.WHITE.lerp(SWOLLEN, progress) * tint)
	draw_set_transform(Vector2.ZERO)
