class_name ExplosionEffect
extends RefCounted
## Partículas y chispas de una explosión.

class Particle:
	var position: Vector2
	var velocity: Vector2
	var size: float
	var life: float
	var max_life: float
	var color: Color

const COLORS: Array[Color] = [Color(1.0, 0.784, 0.196), Color(1.0, 0.392, 0.0), Color(0.784, 0.196, 0.0)]

var _timer := 0.0
var _particles: Array[Particle] = []
var _sparks: Array[Particle] = []


func _init(center: Vector2, radius: float) -> void:
	var scale := radius / GameConfig.GRENADE_EXPLOSION_RADIUS
	for i in int(GameConfig.VFX_EXPLOSION_PARTICLE_COUNT * minf(scale, 2.0)):
		var roll := randf()
		var color := COLORS[0] if roll < 0.3 else COLORS[1] if roll < 0.6 else COLORS[2]
		_particles.append(_particle(center, randf_range(100, 300) * scale, randf_range(4, 12), randf_range(0.3, 0.7), color))
	for i in int(GameConfig.VFX_EXPLOSION_SPARK_COUNT * minf(scale, 2.0)):
		_sparks.append(_particle(center, randf_range(200, 500) * scale, randf_range(10, 30), randf_range(0.2, 0.5), Color.from_rgba8(255, 255, 100)))


static func _particle(center: Vector2, speed: float, size: float, life: float, color: Color) -> Particle:
	var particle := Particle.new()
	particle.position = center
	particle.velocity = Vector2.from_angle(randf() * TAU) * speed
	particle.size = size
	particle.life = life
	particle.max_life = life
	particle.color = color
	return particle


func step(delta: float) -> void:
	_timer += delta
	# El frenado está pensado por cuadro a 60 por segundo
	var particle_drag := pow(0.98, delta * 60.0)
	var spark_drag := pow(0.95, delta * 60.0)
	for particle in _particles:
		particle.position += particle.velocity * delta
		particle.velocity.y += 200.0 * delta
		particle.velocity *= particle_drag
		particle.life -= delta
	for spark in _sparks:
		spark.position += spark.velocity * delta
		spark.velocity *= spark_drag
		spark.life -= delta


func is_alive() -> bool:
	return _timer < GameConfig.VFX_EXPLOSION_DURATION


func draw_on(item: CanvasItem) -> void:
	for spark in _sparks:
		if spark.life > 0.0:
			var alpha := spark.life / spark.max_life
			var tail := spark.position - spark.velocity.normalized() * spark.size * alpha
			DrawUtil.line(item, spark.position, tail, Color(spark.color, alpha), 2.0)
			DrawUtil.disc(item, spark.position, 2.0, Color(1, 1, 1, alpha))
	for particle in _particles:
		if particle.life > 0.0:
			var alpha := particle.life / particle.max_life
			DrawUtil.disc(item, particle.position, particle.size * alpha / 2.0, Color(particle.color, alpha))
