class_name FlameEffect
extends RefCounted
## Llama del lanzallamas: partículas de fuego y brasas.

class Flame:
	var position: Vector2
	var velocity: Vector2
	var size: float
	var life: float
	var max_life: float
	var color: int
	var twinkle: float

const COLORS: Array[Color] = [
	Color(1.0, 1.0, 0.863, 0.941), Color(1.0, 0.863, 0.392, 0.902), Color(1.0, 0.588, 0.196, 0.824),
	Color(1.0, 0.314, 0.078, 0.706), Color(0.784, 0.196, 0.039, 0.549),
]

## Cada cuánto nacen llamas. El original las sacaba por cuadro, a unos 65 cuadros por segundo.
const SPAWN_INTERVAL := 1.0 / 65.0

var active := false

var _origin := Vector2.ZERO
var _angle := 0.0
var _cone := GameConfig.FLAMETHROWER_CONE_ANGLE
var _range := GameConfig.FLAMETHROWER_RANGE
var _spawn_timer := 0.0
var _flames: Array[Flame] = []
var _embers: Array[Flame] = []


func aim(weapon: Flamethrower) -> void:
	active = weapon.active
	_origin = weapon.nozzle
	_angle = weapon.aim_angle
	_cone = weapon.cone_angle
	_range = weapon.attack_range


func step(delta: float) -> void:
	var flame_drag := pow(0.96, delta * 60.0)
	var ember_drag := pow(0.98, delta * 60.0)
	for flame in _flames:
		flame.position += flame.velocity * delta
		flame.velocity = flame.velocity * flame_drag + Vector2(0, -20.0 * delta)
		flame.life -= delta
	for ember in _embers:
		ember.position += ember.velocity * delta
		ember.velocity += Vector2(randf_range(-25, 25), -30.0) * delta
		ember.velocity *= ember_drag
		ember.life -= delta
		ember.twinkle += delta * 15.0
	_flames = _flames.filter(func(flame: Flame) -> bool: return flame.life > 0.0)
	_embers = _embers.filter(func(ember: Flame) -> bool: return ember.life > 0.0)
	if active:
		_spawn(delta)


func _spawn(delta: float) -> void:
	var half_cone := deg_to_rad(_cone / 2.0)
	var per_second := GameConfig.VFX_FLAME_PARTICLES_PER_SECOND * _cone / GameConfig.FLAMETHROWER_CONE_ANGLE
	_spawn_timer += delta
	var count := 0
	while _spawn_timer >= SPAWN_INTERVAL:
		_spawn_timer -= SPAWN_INTERVAL
		count += maxi(1, int(per_second * SPAWN_INTERVAL))
	for i in count:
		var side := randf_range(-1.0, 1.0)
		var speed := randf_range(150, 250) * _range / GameConfig.FLAMETHROWER_RANGE
		var size := 25.0 * (1.0 - absf(side) * 0.4) + randf() * 15.0
		var life := randf_range(0.4, 0.7) * (1.0 - absf(side) * 0.2)
		_flames.append(_flame(_angle + side * half_cone, speed, size, life))
	if randf() < GameConfig.VFX_FLAME_EMBER_CHANCE * delta * 60.0:
		_embers.append(_flame(_angle + randf_range(-half_cone, half_cone), randf_range(50, 150),
				randf_range(4, 9), randf_range(0.6, 1.2)))


func _flame(angle: float, speed: float, size: float, life: float) -> Flame:
	var flame := Flame.new()
	flame.position = _origin
	flame.velocity = Vector2.from_angle(angle) * speed
	flame.size = size
	flame.life = life
	flame.max_life = life
	flame.color = randi() % COLORS.size()
	flame.twinkle = randf() * TAU
	return flame


func draw_on(item: CanvasItem) -> void:
	for flame in _flames:
		var ratio := flame.life / flame.max_life
		var color := COLORS[flame.color].lerp(COLORS[mini(flame.color + 1, COLORS.size() - 1)], 1.0 - ratio)
		color.a = COLORS[flame.color].a * ratio
		DrawUtil.disc(item, flame.position, flame.size * (0.5 + ratio * 0.5) / 2.0, color)
	for ember in _embers:
		var ratio := ember.life / ember.max_life
		var alpha := ratio * (0.5 + sin(ember.twinkle) * 0.5)
		DrawUtil.disc(item, ember.position, maxf(1.0, ember.size * ratio) / 2.0, Color(1.0, 0.784, 0.392, alpha))
