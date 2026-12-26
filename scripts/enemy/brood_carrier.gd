class_name BroodCarrier
extends Enemy
## Al morir se infla medio segundo y revienta en varios zombis rápidos.

signal burst(center: Vector2, scales: Vector3)

const BURST_TIME := 0.5
const BODY_COLOR := Color(100 / 255.0, 70 / 255.0, 60 / 255.0)
const BELLY_COLOR := Color(140 / 255.0, 90 / 255.0, 70 / 255.0)
const EGG_COLOR := Color(180 / 255.0, 160 / 255.0, 120 / 255.0)
const VEIN_COLOR := Color(120 / 255.0, 60 / 255.0, 70 / 255.0)

var _has_burst := false
var _death_timer := 0.0
var _pulse_timer := 0.0
## Vida, velocidad y daño de los zombis que lleva adentro.
var _brood_scales := Vector3.ONE


func _init(corner: Vector2, scales := Vector3.ONE) -> void:
	type = Type.BROOD_CARRIER
	max_health = GameConfig.BROOD_CARRIER_HEALTH
	speed = GameConfig.BROOD_CARRIER_SPEED
	size = GameConfig.BROOD_CARRIER_SIZE
	damage = GameConfig.BROOD_CARRIER_DAMAGE
	xp = GameConfig.XP_BROOD_CARRIER
	xp_rarity = XPOrb.Rarity.SPECIAL
	_brood_scales = Vector3(scales.x * GameConfig.BROOD_CARRIER_SPAWN_HEALTH_SCALE, 1.0,
			scales.z * GameConfig.BROOD_CARRIER_SPAWN_DAMAGE_SCALE)
	_spawn(corner, scales)


func step(delta: float, player_position: Vector2) -> void:
	_pulse_timer += delta
	if alive:
		super(delta, player_position)
	elif not _has_burst:
		_death_timer += delta
		if _death_timer >= BURST_TIME:
			_has_burst = true
			burst.emit(position, _brood_scales)
	_redraw_if_seen()


func can_be_removed() -> bool:
	return not alive and _has_burst


func _draw() -> void:
	if not alive:
		_draw_burst()
		return
	if moving:
		_draw_frame(Atlas.TEXTURE, Atlas.BROOD_MOVING, 4, int(animation_time / 0.12) % 4, size)
	else:
		_draw_frame(Atlas.TEXTURE, Atlas.BROOD_IDLE, 2, int(animation_time / 0.35) % 2, size)
	_draw_belly()
	_draw_health_bar()


func _draw_belly() -> void:
	var belly := size * 0.6 * (sin(_pulse_timer * 2.0) * 0.1 + 1.0)
	var corner := Vector2(-belly / 2.0, size * 0.1)
	DrawUtil.oval(self, Rect2(corner, Vector2(belly, belly * 0.8)), BELLY_COLOR)
	var middle := corner + Vector2(belly, belly) / 2.0
	DrawUtil.line(self, corner + Vector2(belly, belly) / 4.0, middle, VEIN_COLOR, 1.0)
	DrawUtil.line(self, corner + Vector2(belly * 0.75, belly / 4.0), middle, VEIN_COLOR, 1.0)
	for i in 4:
		var angle := _pulse_timer * 1.5 + i * PI / 2.0
		var egg := corner + Vector2(belly / 2.0 + cos(angle) * belly * 0.2, belly * 0.4 + sin(angle) * belly * 0.1)
		DrawUtil.oval(self, Rect2(egg - Vector2(4, 3), Vector2(8, 6)), Color(EGG_COLOR, 150 / 255.0))


func _draw_burst() -> void:
	var progress := minf(1.0, _death_timer / BURST_TIME)
	var inflation := 1.0 + progress * 0.5
	var body := size * inflation
	var alpha := 1.0 - progress * 0.3
	DrawUtil.disc(self, Vector2.ZERO, body / 2.0, Color(BODY_COLOR, alpha))
	var belly := body * 0.7 * inflation
	DrawUtil.oval(self, Rect2(-belly / 2.0, 0.0, belly, belly * 0.8), Color(BELLY_COLOR, alpha * 0.8))
	for i in 5:
		var direction := Vector2.from_angle(i * TAU / 5.0) * body
		DrawUtil.line(self, direction * 0.2, direction * 0.4 * (1.0 + progress), Color.from_rgba8(60, 40, 30, int(progress * 200)), 1.0)
	for i in GameConfig.BROOD_CARRIER_SPAWN_COUNT:
		var egg := Vector2.from_angle(i * TAU / GameConfig.BROOD_CARRIER_SPAWN_COUNT) * body * 0.3 * progress
		DrawUtil.oval(self, Rect2(egg - Vector2(5, 4), Vector2(10, 8)), EGG_COLOR)
