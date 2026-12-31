class_name EffectLayer
extends Node2D
## Disparos, impactos, explosiones y fuego. También los destellos que iluminan la noche y el temblor de la cámara.

const LIGHTS := 6
## Cuántas de esas se pueden dejar fijas: al menos una queda para los disparos.
const MAX_HELD := 4
const FLASH := Color(1.0, 0.86, 0.6)
const FIRE := Color(1.0, 0.95, 0.85, 0.95)
const SMOKE := Color(0.62, 0.6, 0.58, 0.5)
const DARK_SMOKE := Color(0.2, 0.19, 0.18, 0.75)
const BRASS := Color(0.86, 0.66, 0.3)
const RED_SHELL := Color(0.66, 0.16, 0.12)
const DUST := Color(0.5, 0.44, 0.36, 0.55)
const FUMES := Color(0.42, 0.72, 0.2, 0.42)
const ACID := Color(0.36, 0.6, 0.1)
const REPAIR := Color(0.45, 1.0, 0.4)
## El número verde de la vida recuperada: cuánto dura, cuánto sube y hasta cuándo se le suma lo que sigue llegando.
const TALLY_TIME := 0.9
const TALLY_RISE := 46.0
const TALLY_JOIN := 0.35
## Una palabra que sube desde una camioneta: cuánto dura.
const WORD_TIME := 1.5
## Las cruces verdes de los que curó una bruja: cuántas puede haber a la vez, cuánto duran y cuánto suben.
const MAX_MENDS := 40
const MEND_TIME := 0.85
const MEND_RISE := 34.0
const MEND := Color(0.4, 1.0, 0.45)
const MAX_SHAKE := 9.0
## Hasta dónde llevan el temblor las explosiones, por más seguidas que vengan.
const MAX_EXPLOSION_SHAKE := 4.0

## Marcas en el piso: las dibuja otro nodo, debajo de los zombis.
var ground_marks: ParticlePool
## Cuánto tiembla la cámara, en píxeles.
var shake := 0.0
## Destellos: x, y, radio y fuerza. Los usa DayCycle.
var lights := PackedVector4Array()
## Cuántos de los últimos lugares están tomados por luces fijas.
var held_lights := 0

var _pool := ParticlePool.new(900)
var _light_lives := PackedFloat32Array()
var _next_light := 0
var _flame_timer := 0.0
## Los números verdes: lugar (x, y), cuánto dicen (z) y hace cuánto salieron (w), del más viejo al más nuevo.
var _tallies := PackedVector4Array()
## Las palabras que suben, y de cada una el lugar (x, y) y hace cuánto salió (z).
var _words: Array[String] = []
var _word_places := PackedVector3Array()
var _word_colors := PackedColorArray()
var _tally_layer := Node2D.new()
## Las cruces: lugar (x, y), tamaño (z) y hace cuánto salieron (w). Y cuánto falta para que se apague la última.
var _mends := PackedVector4Array()
var _next_mend := 0
var _mends_left := 0.0


func _init() -> void:
	lights.resize(LIGHTS)
	_light_lives.resize(LIGHTS)
	_mends.resize(MAX_MENDS)
	_mends.fill(Vector4(0, 0, 0, MEND_TIME))
	add_child(_pool)
	_tally_layer.draw.connect(_draw_tallies)
	add_child(_tally_layer)


func step(delta: float) -> void:
	_pool.step(delta)
	if ground_marks != null:
		ground_marks.step(delta)
	shake = maxf(0.0, shake - delta * (12.0 + shake * 5.0))
	for i in LIGHTS:
		if lights[i].w > 0.0:
			lights[i].w = maxf(0.0, lights[i].w - delta / _light_lives[i])
	if not _tallies.is_empty():
		for i in _tallies.size():
			_tallies[i].w += delta
		if _tallies[0].w >= TALLY_TIME:
			_tallies.remove_at(0)
		_tally_layer.queue_redraw()
	if not _words.is_empty():
		for i in _words.size():
			_word_places[i].z += delta
		if _word_places[0].z >= WORD_TIME:
			_words.remove_at(0)
			_word_places.remove_at(0)
			_word_colors.remove_at(0)
		_tally_layer.queue_redraw()
	if _mends_left > 0.0:
		_mends_left -= delta
		for i in MAX_MENDS:
			_mends[i].w += delta
		_tally_layer.queue_redraw()


func set_ambient(color: Color) -> void:
	_pool.set_ambient(color)


## Cuántas cosas siguen en pantalla: 0 si no hay nada que dibujar.
func is_idle() -> bool:
	return _pool.is_idle() and _tallies.is_empty() and _words.is_empty() and _mends_left <= 0.0


func shake_offset() -> Vector2:
	if shake < 0.1 or Settings.shake <= 0.0:
		return Vector2.ZERO
	return Vector2(sin(_pool.now * 71.0), cos(_pool.now * 93.0)) * shake * Settings.shake


## Fogonazo, humo y vaina de un disparo. `muzzle` es la boca del arma.
func shot(type: Weapon.Type, muzzle: Vector2, angle: float) -> void:
	var forward := Vector2.from_angle(angle)
	match type:
		Weapon.Type.PISTOL:
			_muzzle_flash(muzzle, angle, 64.0, 0.08)
			_smoke(muzzle, forward * 30.0, Vector2(8, 24), 0.4, SMOKE)
			_casing(muzzle, angle, BRASS, 7.0)
		Weapon.Type.LIGHT_MACHINE_GUN:
			_muzzle_flash(muzzle, angle, randf_range(48, 68), 0.055)
			_casing(muzzle, angle, BRASS, 7.0)
		Weapon.Type.SHOTGUN:
			_muzzle_flash(muzzle, angle, 122.0, 0.11)
			_pool.emit(ParticlePool.Kind.BURST, muzzle, Vector2.ZERO, Vector2(70, 90), 0.09, FLASH, randf() * TAU)
			for i in 9:
				_spark(muzzle, angle + randf_range(-0.42, 0.42), randf_range(250, 620), randf_range(14, 26), randf_range(0.1, 0.24))
			for i in 3:
				_smoke(muzzle, forward.rotated(randf_range(-0.4, 0.4)) * randf_range(50, 130), Vector2(14, 46), randf_range(0.5, 0.8), SMOKE)
			_casing(muzzle, angle, RED_SHELL, 10.0)
			add_shake(1.6)
		Weapon.Type.SNIPER_RAILGUN:
			_muzzle_flash(muzzle, angle, 150.0, 0.13)
			_pool.emit(ParticlePool.Kind.SHOCKWAVE, muzzle, Vector2.ZERO, Vector2(10, 80), 0.18, Color(1, 0.9, 0.75, 0.7))
			for side: float in [-1.0, 1.0]:
				_smoke(muzzle, forward.rotated(side * 1.45) * 120.0, Vector2(12, 44), 0.6, SMOKE)
			_smoke(muzzle, forward * 90.0, Vector2(14, 50), 0.8, SMOKE)
			_casing(muzzle, angle, BRASS, 11.0)
			add_shake(2.6)
		Weapon.Type.GRENADE_LAUNCHER:
			_muzzle_flash(muzzle, angle, 54.0, 0.07)
			for i in 4:
				_smoke(muzzle, forward.rotated(randf_range(-0.35, 0.35)) * randf_range(40, 150), Vector2(10, 38), randf_range(0.4, 0.8), SMOKE)
			add_shake(0.8)


## Estela del francotirador: una raya de luz y un hilo de humo que quedan un momento en el aire.
func sniper_trail(from: Vector2, to: Vector2) -> void:
	var length := from.distance_to(to)
	if length < 1.0:
		return
	_pool.emit(ParticlePool.Kind.TRAIL, (from + to) / 2.0, Vector2.ZERO, Vector2(length, length) * 1.6, 0.28,
			Color(0.75, 0.9, 1.0, 0.75), from.angle_to_point(to))
	_smoke(from.lerp(to, randf()), Vector2.ZERO, Vector2(6, 22), 0.55, SMOKE)


func grenade_trail(center: Vector2) -> void:
	_smoke(center, Vector2.ZERO, Vector2(6, 18), 0.45, SMOKE)


## Una bala que pega en un zombi.
func hit(center: Vector2, angle: float, blood: Color) -> void:
	_pool.emit(ParticlePool.Kind.DROPS, center, Vector2.from_angle(angle + randf_range(-0.5, 0.5)) * randf_range(60, 190),
			Vector2(12, 24), 0.32, blood, randf() * TAU)
	_spark(center, angle + PI + randf_range(-0.8, 0.8), randf_range(120, 260), 12.0, 0.12)


func death(center: Vector2, size: float, blood: Color) -> void:
	for i in 3:
		_pool.emit(ParticlePool.Kind.DROPS, center, Vector2.from_angle(randf() * TAU) * randf_range(60, 220),
				Vector2(size * 0.5, size), 0.42, blood, randf() * TAU)
	var side := size * randf_range(1.9, 2.6)
	_mark(ParticlePool.Kind.SPLAT_A if randf() < 0.5 else ParticlePool.Kind.SPLAT_B, center + Vector2(0, size * 0.5), side,
			Color(blood.darkened(0.35), 0.8), 14.0)


func add_explosion(center: Vector2, radius: float) -> void:
	var power := radius / GameConfig.GRENADE_EXPLOSION_RADIUS
	var amount := minf(power, 2.0)
	_pool.emit(ParticlePool.Kind.GLOW, center, Vector2.ZERO, Vector2(radius * 3.4, radius * 2.2), 0.22, Color(1.0, 0.75, 0.4))
	_pool.emit(ParticlePool.Kind.BURST, center, Vector2.ZERO, Vector2(radius * 1.8, radius * 2.8), 0.12, FLASH, randf() * TAU)
	# La onda termina justo en el borde del daño
	_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(radius * 0.4, radius * 2.15), 0.28, Color(1.0, 0.82, 0.6, 0.8))
	for i in int(7 * amount):
		var direction := Vector2.from_angle(randf() * TAU)
		_smoke(center + direction * radius * 0.2, direction * randf_range(30, 120) * power, Vector2(radius * 0.4, radius * 1.15),
				randf_range(0.7, 1.3), DARK_SMOKE, 0.06)
	for i in int(15 * amount):
		_fire(center, Vector2.from_angle(randf() * TAU) * randf_range(40, 260) * power,
				Vector2(radius * 0.7, radius * 0.95), randf_range(0.3, 0.62))
	for i in int(16 * amount):
		_spark(center, randf() * TAU, randf_range(260, 760) * power, randf_range(16, 34), randf_range(0.2, 0.5))
	for i in int(6 * amount):
		_pool.emit(ParticlePool.Kind.DEBRIS, center, Vector2.from_angle(randf() * TAU) * randf_range(120, 380) * power,
				Vector2(8, 5), randf_range(0.6, 1.1), Color(0.24, 0.22, 0.2), randf() * TAU)
	_mark(ParticlePool.Kind.SCORCH, center, radius * 1.9, Color(0.04, 0.035, 0.03, 0.8), 18.0)
	flash(center, radius * 5.0, 1.5, 0.35)
	shake = maxf(shake, minf(shake + 2.2 * amount, MAX_EXPLOSION_SHAKE))


## El Aplastador cae y parte el piso. La onda termina en el borde del daño.
func earthquake(center: Vector2, radius: float) -> void:
	for i in 2:
		_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(radius * 0.3, radius * 2.15), 0.36, Color(0.8, 0.7, 0.55, 0.75), 0.0, i * 0.09)
	for i in 20:
		var direction := Vector2.from_angle(i * TAU / 20.0 + randf_range(-0.1, 0.1))
		_smoke(center + direction * radius * 0.25, direction * randf_range(120, 330), Vector2(26, 86), randf_range(0.6, 1.1), DUST)
	for i in 16:
		_pool.emit(ParticlePool.Kind.DEBRIS, center, Vector2.from_angle(randf() * TAU) * randf_range(140, 460),
				Vector2(11, 7), randf_range(0.6, 1.2), Color(0.3, 0.28, 0.26), randf() * TAU)
	add_shake(9.0)


## Un jefe se enfurece.
func roar(center: Vector2) -> void:
	for i in 3:
		_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(60, 620), 0.55, Color(1.0, 0.3, 0.15, 0.6), 0.0, i * 0.13)
	flash(center, 520.0, 1.2, 0.6)
	add_shake(8.0)


## El Acechador cae de un salto. La onda termina en el borde del daño.
func heavy_landing(center: Vector2, radius: float) -> void:
	_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(radius * 0.3, radius * 2.15), 0.3, Color(0.85, 0.75, 0.6, 0.75))
	for i in 12:
		var direction := Vector2.from_angle(i * TAU / 12.0 + randf_range(-0.15, 0.15))
		_smoke(center + direction * radius * 0.25, direction * randf_range(90, 230), Vector2(20, 64), randf_range(0.5, 0.9), DUST)
	add_shake(4.0)


## Revienta algo que un jefe había marcado en el piso. Pueden ser varios seguidos: tiembla poco.
func ground_burst(center: Vector2, radius: float) -> void:
	_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(radius * 0.3, radius * 2.15), 0.26, Color(1.0, 0.6, 0.35, 0.8))
	for i in 7:
		var direction := Vector2.from_angle(i * TAU / 7.0 + randf_range(-0.2, 0.2))
		_smoke(center + direction * radius * 0.25, direction * randf_range(50, 140), Vector2(18, 52), randf_range(0.4, 0.8), DUST)
		_pool.emit(ParticlePool.Kind.DEBRIS, center, direction * randf_range(90, 260), Vector2(9, 5), randf_range(0.4, 0.8), Color(0.3, 0.28, 0.26), randf() * TAU)
	shake = maxf(shake, minf(shake + 1.2, MAX_EXPLOSION_SHAKE))


## El Acechador llama a los suyos.
func howl(center: Vector2) -> void:
	for i in 3:
		_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(40, 420), 0.6, Color(0.75, 0.5, 1.0, 0.5), 0.0, i * 0.2)


## El Acechador aparece o se deshace en humo.
func vanish(center: Vector2, color: Color) -> void:
	_pool.emit(ParticlePool.Kind.GLOW, center, Vector2.ZERO, Vector2(150, 40), 0.25, Color(color, 0.8))
	for i in 7:
		var direction := Vector2.from_angle(i * TAU / 7.0 + randf_range(-0.3, 0.3))
		_smoke(center + direction * 14.0, direction * randf_range(30, 90), Vector2(34, 74), randf_range(0.35, 0.6), Color(color.darkened(0.45), 0.6))


## Al Chatarrero se le vuelan las chapas.
func plates_off(center: Vector2) -> void:
	for i in 22:
		var angle := i * TAU / 22.0 + randf_range(-0.2, 0.2)
		_pool.emit(ParticlePool.Kind.DEBRIS, center, Vector2.from_angle(angle) * randf_range(160, 420), Vector2(20, 12), randf_range(0.6, 1.1),
				Color(0.6, 0.3, 0.14), randf() * TAU)
		_spark(center, angle, randf_range(200, 480), 22.0, 0.3)


## Un pedazo de chatarra se clava o pega en una camioneta.
func scrap_hit(center: Vector2, angle: float) -> void:
	for i in 4:
		_spark(center, angle + PI + randf_range(-0.9, 0.9), randf_range(120, 300), 16.0, 0.2)
	_pool.emit(ParticlePool.Kind.DEBRIS, center, Vector2.from_angle(randf() * TAU) * 110.0, Vector2(9, 5), 0.5, Color(0.5, 0.27, 0.14), randf() * TAU)


## Llamita de un zombi que se quema o del rastro del escape.
func small_fire(center: Vector2, size: float) -> void:
	_fire(center + Vector2(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3)) * size, Vector2(randf_range(-14, 14), -42),
			Vector2(size * 0.95, size * 0.4), randf_range(0.35, 0.6))


## Un tiro que rebota en un escudo: destello blanco y chispas que salen para el otro lado. `facing` es hacia dónde apunta la chapa.
func deflect(center: Vector2, facing: float, way: Vector2) -> void:
	var out := way.bounce(Vector2.from_angle(facing)).angle()
	_pool.emit(ParticlePool.Kind.BURST, center, Vector2.ZERO, Vector2(34, 16), 0.1, Color(1.0, 0.97, 0.85), randf() * TAU)
	# La bala desviada
	_spark(center, out + randf_range(-0.35, 0.35), 620.0, 34.0, 0.16)
	for i in 4:
		_spark(center, out + randf_range(-0.9, 0.9), randf_range(180, 420), randf_range(12, 20), randf_range(0.12, 0.26))


## El escudo de un blindado vuela en pedazos.
func shield_break(center: Vector2, facing: float, paint: Color) -> void:
	_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(30, 190), 0.28, Color(1.0, 0.95, 0.8, 0.8))
	_pool.emit(ParticlePool.Kind.BURST, center, Vector2.ZERO, Vector2(80, 120), 0.12, FLASH, randf() * TAU)
	for i in 14:
		var angle := facing + randf_range(-1.5, 1.5)
		_pool.emit(ParticlePool.Kind.DEBRIS, center, Vector2.from_angle(angle) * randf_range(120, 420),
				Vector2(randf_range(16, 30), 12), randf_range(0.6, 1.1), paint, randf() * TAU)
		_spark(center, angle, randf_range(220, 520), 22.0, 0.3)
	add_shake(1.6)


## El paragolpes se lleva puesto a un zombi.
func ram(center: Vector2, angle: float, blood: Color) -> void:
	for i in 3:
		hit(center, angle, blood)
	add_shake(1.1)


## El blindado se arregla con lo que aplastó. Los que caen casi juntos van en un solo número.
func salvage(center: Vector2, amount: int) -> void:
	for i in 3:
		_pool.emit(ParticlePool.Kind.GLOW, center + Vector2(randf_range(-40, 40), randf_range(-40, 40)), Vector2(0, -70), Vector2(26, 5),
				randf_range(0.4, 0.7), REPAIR)
	for i in _tallies.size():
		if _tallies[i].w < TALLY_JOIN and Vector2(_tallies[i].x, _tallies[i].y).distance_squared_to(center) < 120.0 * 120.0:
			_tallies[i].z += amount
			return
	_pool.emit(ParticlePool.Kind.GLOW, center, Vector2.ZERO, Vector2(210, 150), 0.3, Color(REPAIR, 0.55))
	_tallies.append(Vector4(center.x, center.y, amount, 0.0))


## Una bruja curó a un zombi: una cruz verde que sube, y unas chispas. `center` es su cabeza.
func mend(center: Vector2, size: float) -> void:
	_mends[_next_mend] = Vector4(center.x, center.y, size, 0.0)
	_next_mend = (_next_mend + 1) % MAX_MENDS
	_mends_left = MEND_TIME
	for i in 2:
		_pool.emit(ParticlePool.Kind.GLOW, center + Vector2(randf_range(-0.5, 0.5), randf_range(0.2, 0.9)) * size, Vector2(0, -60), Vector2(20, 4),
				randf_range(0.4, 0.7), MEND)


func _draw_mends() -> void:
	for mend_ in _mends:
		if mend_.w >= MEND_TIME:
			continue
		var age := mend_.w / MEND_TIME
		var fade := minf(1.0, (1.0 - age) * 2.5)
		var arm := clampf(mend_.z * 0.27, 7.0, 13.0) * minf(1.0, 0.5 + age * 4.0)
		var place := Vector2(mend_.x, mend_.y - MEND_RISE * ease(age, 0.5))
		for i in 2:
			var edge := 2.0 - i * 2.0
			var color := Color(MEND, fade) if i == 1 else Color(0.02, 0.16, 0.04, 0.85 * fade)
			var long := Vector2(arm + edge, arm * 0.36 + edge)
			DrawUtil.rect(_tally_layer, Rect2(place - long, long * 2.0), color)
			long = Vector2(long.y, long.x)
			DrawUtil.rect(_tally_layer, Rect2(place - long, long * 2.0), color)


func _draw_tallies() -> void:
	if _mends_left > 0.0:
		_draw_mends()
	for tally in _tallies:
		var age := tally.w / TALLY_TIME
		# Nace grande y se acomoda; al final se apaga
		var size := roundi(lerpf(40.0, 30.0, minf(1.0, age * 5.0)))
		var fade := minf(1.0, (1.0 - age) * 3.0)
		var text := "+%d" % int(tally.z)
		var place := Vector2(tally.x - Fonts.plate.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / 2.0, tally.y - 74.0 - TALLY_RISE * ease(age, 0.5))
		_tally_layer.draw_string_outline(Fonts.plate, place, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 7, Color(0, 0, 0, 0.85 * fade))
		_tally_layer.draw_string(Fonts.plate, place, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(REPAIR, fade))
	for i in _words.size():
		var age := _word_places[i].z / WORD_TIME
		var fade := minf(1.0, (1.0 - age) * 3.0)
		var size := roundi(lerpf(34.0, 26.0, minf(1.0, age * 6.0)))
		var place := Vector2(_word_places[i].x - Fonts.plate.get_string_size(_words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / 2.0,
				_word_places[i].y - 92.0 - TALLY_RISE * ease(age, 0.5))
		_tally_layer.draw_string_outline(Fonts.plate, place, _words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, 7, Color(0, 0, 0, 0.85 * fade))
		_tally_layer.draw_string(Fonts.plate, place, _words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(_word_colors[i], fade))


## Una palabra que sube desde ese lugar y se apaga.
func say(center: Vector2, word: String, color: Color) -> void:
	_words.append(word)
	_word_places.append(Vector3(center.x, center.y, 0.0))
	_word_colors.append(color)
	_pool.emit(ParticlePool.Kind.GLOW, center, Vector2.ZERO, Vector2(260, 170), 0.35, Color(color, 0.5))


## La llamarada del nitro.
func nitro(center: Vector2, way: Vector2) -> void:
	_fire(center, way.rotated(randf_range(-0.25, 0.25)) * randf_range(120, 260), Vector2(34, 12), randf_range(0.22, 0.4))
	_spark(center, way.angle() + randf_range(-0.4, 0.4), randf_range(200, 420), 16.0, 0.25)


## Sale el estampido: el aire que se parte en la trompa del auto.
func boom(center: Vector2, way: Vector2) -> void:
	_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(40, 190), 0.24, Color(0.75, 0.92, 1.0, 0.8))
	for i in 7:
		_spark(center, way.angle() + (i - 3) * 0.2, randf_range(320, 560), 26.0, 0.25)
	add_shake(1.0)


## La onda que avanza: tres tramos en punta, con polvo que se abre a los costados.
func boom_front(center: Vector2, way: Vector2, width: float) -> void:
	var side := way.orthogonal()
	for i: int in [-1, 0, 1]:
		_pool.emit(ParticlePool.Kind.TRAIL, center + side * i * width * 0.62 - way * absi(i) * width * 0.24, way * 160.0, Vector2(width, width) * 1.5, 0.13,
				Color(0.75, 0.92, 1.0, 0.85), side.angle() + i * 0.62)
	var edge := 1.0 if randf() < 0.5 else -1.0
	_smoke(center + side * edge * width * 0.7, (way + side * edge * 1.4) * 90.0, Vector2(16, 48), randf_range(0.3, 0.5), DUST)


## Un golpe que pasó de largo: el aire que levanta la moto al correrse.
func dodge(center: Vector2, way: Vector2) -> void:
	_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(50, 150), 0.22, Color(0.9, 1.0, 1.0, 0.7))
	for i in 5:
		_spark(center + way.orthogonal() * (i - 2) * 12.0, way.angle(), randf_range(260, 460), 26.0, 0.25)


## Un rayo entre dos puntos, quebrado en tramos.
func lightning(from: Vector2, to: Vector2) -> void:
	_bolt(from, to, Color(0.6, 0.85, 1.0))
	_pool.emit(ParticlePool.Kind.GLOW, to, Vector2.ZERO, Vector2(70, 30), 0.2, Color(0.5, 0.8, 1.0))
	flash(to, 200.0, 0.9, 0.2)


## El cable que une a dos compañeros. Sale varias veces por segundo: no lleva destello.
func bond(from: Vector2, to: Vector2) -> void:
	_bolt(from, to, Color(1.0, 0.78, 0.3))
	_bolt(from, to, Color(0.75, 0.9, 1.0, 0.8))
	_spark(from.lerp(to, randf()), randf() * TAU, randf_range(80, 220), 16.0, 0.25)


## Un tiro del dron, desde el dron hasta el zombi.
func drone_shot(from: Vector2, to: Vector2, blood: Color) -> void:
	var length := from.distance_to(to)
	var angle := from.angle_to_point(to)
	_pool.emit(ParticlePool.Kind.TRAIL, (from + to) / 2.0, Vector2.ZERO, Vector2(length, length) * 1.7, 0.11, Color(1.0, 0.85, 0.4), angle)
	_pool.emit(ParticlePool.Kind.MUZZLE, from, Vector2.ZERO, Vector2(34, 26), 0.06, Color.WHITE, angle)
	hit(to, angle, blood)


## El corazón de hielo: una onda que escarcha todo hasta el borde.
func frost(center: Vector2, radius: float) -> void:
	for i in 2:
		_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(radius * 0.3, radius * 2.15), 0.4, Color(0.65, 0.92, 1.0, 0.9), 0.0, i * 0.09)
	_pool.emit(ParticlePool.Kind.GLOW, center, Vector2.ZERO, Vector2(radius * 2.2, radius * 1.4), 0.35, Color(0.4, 0.75, 1.0, 0.8))
	for i in 18:
		var way := Vector2.from_angle(i * TAU / 18.0 + randf_range(-0.12, 0.12))
		_pool.emit(ParticlePool.Kind.GLOW, center + way * radius * randf_range(0.3, 0.9), way * randf_range(20, 70), Vector2(24, 6), randf_range(0.6, 1.3), Color(0.8, 0.95, 1.0))
		_smoke(center + way * radius * 0.3, way * randf_range(140, 300), Vector2(24, 76), randf_range(0.5, 0.9), Color(0.75, 0.9, 1.0, 0.4))
	flash(center, radius * 3.5, 1.0, 0.4)
	add_shake(2.0)


## El segundo aliento: una explosión dorada que barre todo alrededor.
func second_wind(center: Vector2, radius: float) -> void:
	add_explosion(center, radius * 0.6)
	for i in 3:
		_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(radius * 0.3, radius * 2.15), 0.5, Color(1.0, 0.85, 0.35, 0.95), 0.0, i * 0.12)
	for i in 20:
		var way := Vector2.from_angle(i * TAU / 20.0)
		_pool.emit(ParticlePool.Kind.GLOW, center + way * 40.0, way * randf_range(120, 300) + Vector2(0, -60), Vector2(34, 6), randf_range(0.6, 1.1), Color(1.0, 0.82, 0.3))
	add_shake(6.0)


## Dos compañeros que se arreglan juntos: cruces de luz verde que suben.
func mend_truck(center: Vector2) -> void:
	for i in 2:
		_pool.emit(ParticlePool.Kind.GLOW, center + Vector2(randf_range(-45, 45), randf_range(-30, 40)), Vector2(0, -60), Vector2(24, 4),
				randf_range(0.5, 0.9), REPAIR)


func _bolt(from: Vector2, to: Vector2, color: Color) -> void:
	var pieces := maxi(2, int(from.distance_to(to) / 34.0))
	var side := from.direction_to(to).orthogonal()
	var start := from
	for i in pieces:
		var end := from.lerp(to, (i + 1.0) / pieces)
		if i < pieces - 1:
			end += side * randf_range(-15, 15)
		var length := start.distance_to(end)
		_pool.emit(ParticlePool.Kind.TRAIL, (start + end) / 2.0, Vector2.ZERO, Vector2(length, length) * 1.9, 0.2,
				color, start.angle_to_point(end))
		start = end


## Un rayo que cae del cielo.
func sky_lightning(center: Vector2, radius: float) -> void:
	lightning(center + Vector2(randf_range(-90, 90), -560), center)
	lightning(center + Vector2(randf_range(-40, 40), -300), center)
	_pool.emit(ParticlePool.Kind.GLOW, center, Vector2.ZERO, Vector2(radius * 2.6, radius * 1.6), 0.25, Color(0.6, 0.85, 1.0))
	_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(radius * 0.3, radius * 2.1), 0.26, Color(0.65, 0.88, 1.0, 0.85))
	for i in 12:
		_spark(center, randf() * TAU, randf_range(200, 520), 24.0, randf_range(0.2, 0.4))
	_mark(ParticlePool.Kind.SCORCH, center, radius * 1.2, Color(0.04, 0.035, 0.05, 0.7), 12.0)
	flash(center, radius * 6.0, 1.6, 0.3)
	add_shake(1.4)


## La chapa reactiva frena un golpe.
func shield_hit(center: Vector2) -> void:
	_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(90, 230), 0.3, Color(0.5, 0.8, 1.0, 0.8))
	for i in 10:
		_spark(center + Vector2.from_angle(i * 0.63) * 50.0, i * 0.63, randf_range(160, 380), 20.0, 0.3)
	add_shake(1.5)


## Polvo que levanta el Aplastador cuando embiste.
func charge_dust(center: Vector2, direction: Vector2) -> void:
	_smoke(center, direction.rotated(randf_range(-0.7, 0.7)) * -90.0, Vector2(20, 62), randf_range(0.4, 0.8), DUST)
	_pool.emit(ParticlePool.Kind.DEBRIS, center, direction.rotated(randf_range(-1.0, 1.0)) * -randf_range(80, 240), Vector2(6, 4), 0.5,
			Color(0.3, 0.28, 0.26), randf() * TAU)
	add_shake(0.35)


## Vapor que despide el Infectador, dentro de su nube.
func fumes(center: Vector2, radius: float) -> void:
	var place := center + Vector2.from_angle(randf() * TAU) * radius * randf_range(0.1, 0.75)
	_smoke(place, Vector2(randf_range(-14, 14), -12), Vector2(26, 78), randf_range(1.0, 1.6), FUMES)


## Una bomba química que cae y deja una poza.
func toxic_splash(center: Vector2, radius: float) -> void:
	_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(radius * 0.3, radius * 2.1), 0.25, Color(0.6, 0.9, 0.3, 0.6))
	for i in 7:
		_pool.emit(ParticlePool.Kind.DROPS, center, Vector2.from_angle(randf() * TAU) * randf_range(90, 300),
				Vector2(radius * 0.25, radius * 0.6), randf_range(0.3, 0.5), ACID, randf() * TAU)
	for i in 4:
		_smoke(center, Vector2.from_angle(randf() * TAU) * 50.0, Vector2(24, 70), randf_range(0.6, 1.0), FUMES)


## El Infectador revienta.
func toxic_explosion(center: Vector2, radius: float) -> void:
	_pool.emit(ParticlePool.Kind.GLOW, center, Vector2.ZERO, Vector2(radius * 3.0, radius * 2.0), 0.3, Color(0.5, 0.9, 0.25))
	for i in 2:
		_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(radius * 0.4, radius * 2.15), 0.35, Color(0.65, 1.0, 0.35, 0.8), 0.0, i * 0.08)
	for i in 22:
		var direction := Vector2.from_angle(randf() * TAU)
		_smoke(center + direction * radius * 0.2, direction * randf_range(40, 240), Vector2(radius * 0.4, radius * 1.2), randf_range(0.9, 1.8), Color(FUMES, 0.7))
	for i in 18:
		_pool.emit(ParticlePool.Kind.DROPS, center, Vector2.from_angle(randf() * TAU) * randf_range(120, 520),
				Vector2(radius * 0.25, radius * 0.6), randf_range(0.4, 0.8), ACID, randf() * TAU)
	for i in 5:
		_mark(ParticlePool.Kind.SPLAT_A if i % 2 else ParticlePool.Kind.SPLAT_B, center + Vector2.from_angle(i * 1.3) * radius * 0.45 * (i % 3), radius * 1.1,
				Color(0.16, 0.28, 0.05, 0.85), 18.0)
	add_shake(8.0)


## El portador revienta y larga a los que llevaba adentro.
func brood_burst(center: Vector2) -> void:
	for i in 9:
		_pool.emit(ParticlePool.Kind.DROPS, center, Vector2.from_angle(randf() * TAU) * randf_range(90, 340),
				Vector2(18, 44), randf_range(0.35, 0.6), Color(0.5, 0.12, 0.06), randf() * TAU)
	_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(16, 130), 0.25, Color(1.0, 0.7, 0.5, 0.5))
	add_shake(1.5)


## Chispa que sube dentro del círculo de una bruja.
func aura_mote(center: Vector2, radius: float, color: Color) -> void:
	_pool.emit(ParticlePool.Kind.GLOW, center + Vector2.from_angle(randf() * TAU) * radius * sqrt(randf()), Vector2(0, -26), Vector2(15, 3),
			randf_range(0.8, 1.4), Color(color, 0.8))


## La invocadora abre las tumbas donde van a salir sus crías: se parte la tierra.
func open_tombs(center: Vector2, radius: float, count: int, color: Color) -> void:
	for i in count:
		var place := center + SummonerZombie.brood_place(i, count, radius)
		_pool.emit(ParticlePool.Kind.GLOW, place, Vector2.ZERO, Vector2(24, 84), 0.3, color)
		for j in 3:
			_pool.emit(ParticlePool.Kind.DEBRIS, place, Vector2.from_angle(randf() * TAU) * randf_range(50, 160), Vector2(8, 5), randf_range(0.4, 0.7),
					Color(0.3, 0.26, 0.2), randf() * TAU)
	flash(center, radius * 4.0, 0.6, 0.3)


## La invocadora trae una tanda: una onda, y un chorro de luz y tierra donde sale cada cría.
func summoning(center: Vector2, radius: float, count: int, color: Color) -> void:
	_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(radius * 0.4, radius * 3.0), 0.35, Color(color, 0.8))
	for i in count:
		var place := center + SummonerZombie.brood_place(i, count, radius)
		_pool.emit(ParticlePool.Kind.GLOW, place, Vector2.ZERO, Vector2(110, 30), 0.45, color)
		# La columna de luz
		_pool.emit(ParticlePool.Kind.TRAIL, place - Vector2(0, 52), Vector2.ZERO, Vector2(150, 190), 0.4, color, PI / 2.0)
		for j in 4:
			_pool.emit(ParticlePool.Kind.GLOW, place + Vector2(randf_range(-14, 14), 0), Vector2(randf_range(-14, 14), randf_range(-170, -70)),
					Vector2(24, 4), randf_range(0.35, 0.7), color)
			_pool.emit(ParticlePool.Kind.DEBRIS, place, Vector2.from_angle(randf() * TAU) * randf_range(80, 230), Vector2(9, 5), randf_range(0.4, 0.8),
					Color(0.3, 0.26, 0.2), randf() * TAU)
		_smoke(place, Vector2(randf_range(-20, 20), -18), Vector2(24, 66), randf_range(0.5, 0.8), Color(color.darkened(0.35), 0.45))
	flash(center, radius * 5.0, 1.0, 0.35)
	shake = maxf(shake, minf(shake + 1.5, MAX_EXPLOSION_SHAKE))


## Revienta la maldición de la bruja mini jefe. La onda termina en el borde del daño.
func hex_burst(center: Vector2, radius: float, color: Color) -> void:
	for i in 2:
		_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(radius * 0.3, radius * 2.15), 0.34, Color(color, 0.9), 0.0, i * 0.08)
	_pool.emit(ParticlePool.Kind.GLOW, center, Vector2.ZERO, Vector2(radius * 2.4, radius), 0.3, color)
	for i in 16:
		var way := Vector2.from_angle(i * TAU / 16.0 + randf_range(-0.15, 0.15))
		_pool.emit(ParticlePool.Kind.GLOW, center + way * radius * 0.4, way * randf_range(60, 170) + Vector2(0, -40), Vector2(26, 5), randf_range(0.4, 0.8), color.lightened(0.2))
	flash(center, radius * 4.0, 1.0, 0.35)
	add_shake(2.5)


## Una chispa que sube al lado de un mini jefe.
func ember(center: Vector2, size: float, color: Color) -> void:
	_pool.emit(ParticlePool.Kind.GLOW, center + Vector2(randf_range(-0.8, 0.8), randf_range(-0.2, 0.7)) * size, Vector2(randf_range(-12, 12), -55),
			Vector2(17, 3), randf_range(0.5, 0.9), Color(color, 0.95))


## Un mini jefe entra en la pantalla.
func elite_arrival(center: Vector2, size: float, color: Color) -> void:
	for i in 3:
		_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(size, size * 9.0), 0.6, Color(color, 0.75), 0.0, i * 0.14)
	_pool.emit(ParticlePool.Kind.GLOW, center, Vector2.ZERO, Vector2(size * 6.0, size * 2.0), 0.5, color)
	for i in 12:
		var way := Vector2.from_angle(i * TAU / 12.0 + randf_range(-0.15, 0.15))
		_smoke(center + way * size * 0.5, way * randf_range(70, 180), Vector2(20, 64), randf_range(0.5, 0.9), DUST)
	flash(center, size * 9.0, 1.1, 0.6)
	add_shake(5.0)


## Cae un mini jefe.
func elite_death(center: Vector2, size: float, color: Color) -> void:
	_pool.emit(ParticlePool.Kind.GLOW, center, Vector2.ZERO, Vector2(size * 7.0, size * 3.0), 0.35, color)
	for i in 2:
		_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(size, size * 6.0), 0.42, Color(color, 0.85), 0.0, i * 0.1)
	for i in 22:
		_spark(center, i * TAU / 22.0 + randf_range(-0.1, 0.1), randf_range(220, 560), 28.0, randf_range(0.3, 0.55))
	for i in 8:
		_pool.emit(ParticlePool.Kind.GLOW, center, Vector2.from_angle(randf() * TAU) * randf_range(60, 220), Vector2(34, 8), randf_range(0.5, 0.9), color)
	flash(center, size * 11.0, 1.4, 0.45)
	add_shake(5.0)


## La bruja larga su onda: un estallido en ella y un anillo que corre hasta el borde del círculo.
func aura_pulse(center: Vector2, radius: float, color: Color) -> void:
	_pool.emit(ParticlePool.Kind.GLOW, center, Vector2.ZERO, Vector2(170, 60), 0.35, color)
	for i in 2:
		_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(20, radius * 2.15), GameConfig.BUFFER_WAVE_SPREAD * 1.3, Color(color, 1.0), 0.0, i * 0.07)
	flash(center, radius * 2.4, 0.8, 0.4)


## Murió una bruja: toda su magia estalla y se apaga, hasta el borde de lo que alcanzaba.
func spell_end(center: Vector2, radius: float, color: Color) -> void:
	_pool.emit(ParticlePool.Kind.GLOW, center, Vector2.ZERO, Vector2(radius * 2.6, radius * 1.2), 0.45, color)
	_pool.emit(ParticlePool.Kind.BURST, center, Vector2.ZERO, Vector2(120, 220), 0.16, Color.WHITE, randf() * TAU)
	for i in 3:
		_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(40, radius * 2.3), 0.6, Color(color, 1.0), 0.0, i * 0.1)
	for i in 18:
		var way := Vector2.from_angle(i * TAU / 18.0 + randf_range(-0.15, 0.15))
		_pool.emit(ParticlePool.Kind.GLOW, center + way * 16.0, way * randf_range(120, 330) + Vector2(0, -30), Vector2(38, 6), randf_range(0.5, 0.9), color)
	for i in 6:
		_smoke(center, Vector2.from_angle(randf() * TAU) * randf_range(20, 90), Vector2(34, 96), randf_range(0.6, 1.1), Color(color.darkened(0.55), 0.65))
	flash(center, radius * 4.0, 1.4, 0.5)
	add_shake(3.0)


## El hilo que unía a la bruja con un zombi se corta en pedazos.
func spell_broken(from: Vector2, to: Vector2, color: Color) -> void:
	for i in 4:
		_pool.emit(ParticlePool.Kind.GLOW, from.lerp(to, (i + 0.5) / 4.0), Vector2.from_angle(randf() * TAU) * randf_range(30, 90),
				Vector2(26, 4), randf_range(0.3, 0.6), color)
	_pool.emit(ParticlePool.Kind.SHOCKWAVE, to, Vector2.ZERO, Vector2(20, 90), 0.4, Color(color, 0.9))


## Llamas del lanzallamas mientras dispara.
func flame(weapon: Flamethrower, delta: float) -> void:
	if not weapon.active:
		return
	_flame_timer += delta * GameConfig.VFX_FLAME_PARTICLES_PER_SECOND * minf(weapon.cone_angle / GameConfig.FLAMETHROWER_CONE_ANGLE, 2.0)
	var reach := weapon.attack_range / GameConfig.FLAMETHROWER_RANGE
	var half_cone := deg_to_rad(weapon.cone_angle / 2.0)
	while _flame_timer >= 1.0:
		_flame_timer -= 1.0
		var side := randf_range(-1.0, 1.0)
		var direction := Vector2.from_angle(weapon.aim_angle + side * half_cone)
		_fire(weapon.nozzle, direction * randf_range(180, 310) * reach, Vector2(12, randf_range(40, 64)),
				randf_range(0.35, 0.65) * (1.0 - absf(side) * 0.2))
		var roll := randf()
		if roll < 0.14:
			_spark(weapon.nozzle, direction.angle(), randf_range(300, 520) * reach, 12.0, randf_range(0.3, 0.6))
		elif roll < 0.24:
			_smoke(weapon.nozzle + direction * weapon.attack_range * 0.55, direction * 60.0, Vector2(20, 58), randf_range(0.6, 1.0), DARK_SMOKE)
		elif roll < 0.255:
			_mark(ParticlePool.Kind.SCORCH, weapon.nozzle + direction * weapon.attack_range * randf_range(0.2, 0.7), 60.0,
					Color(0.04, 0.035, 0.03, 0.35), 8.0)
	_set_light(0, Vector4(weapon.nozzle.x, weapon.nozzle.y, weapon.attack_range * 3.0, randf_range(0.8, 1.0)), 0.18)


## Humo o polvo de un vehículo. `luck`, de 0 a 1, elige el dibujo y el giro: TruckMotion trae su propia suerte para no
## correr la de la partida.
func puff(center: Vector2, velocity: Vector2, sizes: Vector2, life: float, color: Color, luck: float) -> void:
	_pool.emit(ParticlePool.Kind.SMOKE_A if luck < 0.5 else ParticlePool.Kind.SMOKE_B, center, velocity, sizes, life, color, luck * TAU)


## Una chispa que salta de un motor a punto de romperse.
func engine_spark(center: Vector2, angle: float) -> void:
	_spark(center, angle, 170.0, 13.0, 0.28)


## Un tramo de goma marcada en el piso.
func skid(from: Vector2, to: Vector2, width: float, strength: float) -> void:
	if ground_marks != null:
		ground_marks.emit(ParticlePool.Kind.SKID, (from + to) / 2.0, Vector2.ZERO, Vector2(from.distance_to(to) + 2.0, width), 7.0,
				Color(0.03, 0.028, 0.026, strength), from.angle_to_point(to))


## Un destello de luz que ilumina la noche y se apaga en `life` segundos.
func flash(center: Vector2, radius: float, strength: float, life: float) -> void:
	# El lugar 0 queda para el lanzallamas, que se renueva en cada cuadro
	_next_light = _next_light % (LIGHTS - 1 - held_lights) + 1
	_set_light(_next_light, Vector4(center.x, center.y, radius, strength), life)


## Una luz que sigue prendida mientras se la pida en cada cuadro. Los lugares se cuentan desde el final.
func hold_light(place: int, center: Vector2, radius: float, strength: float) -> void:
	_set_light(LIGHTS - 1 - place, Vector4(center.x, center.y, radius, strength), 0.2)


func add_shake(amount: float) -> void:
	shake = minf(shake + amount, MAX_SHAKE)


func _set_light(index: int, light: Vector4, life: float) -> void:
	lights[index] = light
	_light_lives[index] = life


func _muzzle_flash(muzzle: Vector2, angle: float, size: float, life: float) -> void:
	_pool.emit(ParticlePool.Kind.MUZZLE, muzzle, Vector2.ZERO, Vector2(size, size * 0.8), life, Color.WHITE, angle)
	_pool.emit(ParticlePool.Kind.GLOW, muzzle, Vector2.ZERO, Vector2(size * 1.7, size), life * 1.3, Color(1.0, 0.7, 0.35, 0.65))
	flash(muzzle, size * 3.6, 0.7, life * 1.6)


func _casing(muzzle: Vector2, angle: float, color: Color, size: float) -> void:
	var side := angle + PI / 2.0 + randf_range(-0.4, 0.4)
	_pool.emit(ParticlePool.Kind.CASING, muzzle, Vector2.from_angle(side) * randf_range(90, 190), Vector2(size, size),
			randf_range(0.9, 1.5), color, randf() * TAU)


func _spark(center: Vector2, angle: float, speed: float, size: float, life: float) -> void:
	_pool.emit(ParticlePool.Kind.SPARK, center, Vector2.from_angle(angle) * speed, Vector2(size, size * 0.3), life,
			Color(1.0, 0.85, 0.5), angle)


func _smoke(center: Vector2, velocity: Vector2, sizes: Vector2, life: float, color: Color, delay := 0.0) -> void:
	_pool.emit(ParticlePool.Kind.SMOKE_A if randf() < 0.5 else ParticlePool.Kind.SMOKE_B, center, velocity, sizes, life, color,
			randf() * TAU, delay)


func _fire(center: Vector2, velocity: Vector2, sizes: Vector2, life: float) -> void:
	_pool.emit(ParticlePool.Kind.FIRE_A if randf() < 0.5 else ParticlePool.Kind.FIRE_B, center, velocity, sizes, life, FIRE, randf() * TAU)


func _mark(kind: ParticlePool.Kind, center: Vector2, size: float, color: Color, life: float) -> void:
	if ground_marks != null:
		ground_marks.emit(kind, center, Vector2.ZERO, Vector2(size * 0.8, size), life, color, randf() * TAU)


## El fogonazo de un cazador.
func enemy_shot(muzzle: Vector2, angle: float) -> void:
	_muzzle_flash(muzzle, angle, 46.0, 0.07)
	_smoke(muzzle, Vector2.from_angle(angle) * 40.0, Vector2(10, 34), 0.45, Color(0.5, 0.48, 0.45, 0.35))


## Se abre un tramo de una grieta del Aplastador: el piso salta para arriba. `way` es hacia dónde corre.
func rift_burst(center: Vector2, way: Vector2) -> void:
	_pool.emit(ParticlePool.Kind.GLOW, center, Vector2.ZERO, Vector2(130, 60), 0.28, Color(1.0, 0.5, 0.15, 0.8))
	for i in 3:
		var side := way.orthogonal() * (1.0 if i % 2 == 0 else -1.0)
		_pool.emit(ParticlePool.Kind.DEBRIS, center, side * randf_range(40, 150) + Vector2(0, -randf_range(90, 240)), Vector2(randf_range(14, 24), 9),
				randf_range(0.4, 0.8), Color(0.36, 0.32, 0.29), randf() * TAU)
		_fire(center, side * randf_range(10, 60) + Vector2(0, -randf_range(60, 170)), Vector2(34, 12), randf_range(0.25, 0.5))
	_smoke(center, Vector2(randf_range(-40, 40), -60), Vector2(26, 80), randf_range(0.6, 1.0), DUST)
	shake = maxf(shake, minf(shake + 0.9, MAX_EXPLOSION_SHAKE))


## Cae un auto y sigue de largo.
func car_crash(center: Vector2, way: Vector2) -> void:
	_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(40, 210), 0.3, Color(1.0, 0.75, 0.45, 0.85))
	_pool.emit(ParticlePool.Kind.BURST, center, Vector2.ZERO, Vector2(130, 180), 0.12, FLASH, randf() * TAU)
	for i in 16:
		var angle := way.angle() + randf_range(-1.1, 1.1)
		_spark(center, angle, randf_range(260, 700), 28.0, randf_range(0.2, 0.45))
		_pool.emit(ParticlePool.Kind.DEBRIS, center, Vector2.from_angle(angle) * randf_range(120, 460), Vector2(randf_range(10, 22), 8), randf_range(0.5, 1.0),
				Color(0.55, 0.3, 0.2) if i % 2 == 0 else Color(0.5, 0.52, 0.54), randf() * TAU)
	for i in 8:
		_smoke(center, Vector2.from_angle(i * TAU / 8.0) * randf_range(60, 190), Vector2(26, 84), randf_range(0.5, 1.0), DUST)
	_mark(ParticlePool.Kind.SCORCH, center, 150.0, Color(0.04, 0.035, 0.03, 0.75), 12.0)
	flash(center, 420.0, 1.2, 0.25)
	add_shake(5.0)


## El auto que da vuelcos va dejando chispas y pedazos.
func car_scrape(center: Vector2, way: Vector2) -> void:
	if randf() < 0.55:
		_spark(center, way.angle() + randf_range(-0.7, 0.7), randf_range(180, 420), 20.0, 0.25)
		_smoke(center, way * -40.0, Vector2(20, 56), randf_range(0.4, 0.7), DUST)


## Se frena y se deshace en humo.
func car_wreck(center: Vector2) -> void:
	for i in 14:
		_pool.emit(ParticlePool.Kind.DEBRIS, center, Vector2.from_angle(randf() * TAU) * randf_range(80, 320), Vector2(randf_range(12, 30), 12), randf_range(0.5, 1.1),
				Color(0.55, 0.3, 0.2) if i % 2 == 0 else Color(0.42, 0.44, 0.46), randf() * TAU)
	for i in 6:
		_smoke(center, Vector2.from_angle(randf() * TAU) * randf_range(20, 90), Vector2(40, 110), randf_range(0.8, 1.4), DARK_SMOKE)
		_fire(center, Vector2.from_angle(randf() * TAU) * randf_range(20, 110), Vector2(50, 70), randf_range(0.3, 0.6))
	add_shake(1.5)


## Descubrieron al Acechador mientras cazaba.
func unmasked(center: Vector2, size: float) -> void:
	_pool.emit(ParticlePool.Kind.BURST, center, Vector2.ZERO, Vector2(size * 2.0, size * 3.6), 0.16, Color(1.0, 0.95, 0.7), randf() * TAU)
	for i in 2:
		_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(size, size * 5.0), 0.4, Color(1.0, 0.88, 0.45, 0.9), 0.0, i * 0.1)
	for i in 16:
		_spark(center, i * TAU / 16.0, randf_range(220, 480), 26.0, 0.35)
	flash(center, 460.0, 1.3, 0.35)
	add_shake(3.0)


## Un zarpazo que cruza de punta a punta.
func slash(from: Vector2, to: Vector2, color: Color) -> void:
	var way := from.direction_to(to)
	var length := from.distance_to(to)
	for i: int in [-1, 0, 1]:
		_pool.emit(ParticlePool.Kind.TRAIL, (from + to) / 2.0 + way.orthogonal() * i * 30.0, Vector2.ZERO, Vector2(length, length) * 1.5, 0.26,
				Color(color.lightened(0.45), 0.9), way.angle())
	for i in 9:
		var place := from.lerp(to, i / 8.0)
		_smoke(place, way.orthogonal() * randf_range(-70, 70), Vector2(20, 60), randf_range(0.3, 0.6), Color(color.darkened(0.5), 0.5))
	add_shake(2.0)


## Una camioneta se contagió.
func infect(center: Vector2) -> void:
	_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(260, 60), 0.3, Color(0.6, 1.0, 0.25, 0.9))
	_pool.emit(ParticlePool.Kind.GLOW, center, Vector2.ZERO, Vector2(200, 90), 0.35, Color(0.5, 0.95, 0.2, 0.8))
	for i in 9:
		_pool.emit(ParticlePool.Kind.DROPS, center, Vector2.from_angle(i * TAU / 9.0) * randf_range(80, 220), Vector2(16, 34), 0.4, ACID, randf() * TAU)


## Revienta el parásito. La onda termina en el borde del daño.
func spore_burst(center: Vector2, radius: float) -> void:
	_pool.emit(ParticlePool.Kind.GLOW, center, Vector2.ZERO, Vector2(radius * 2.6, radius * 1.6), 0.26, Color(0.6, 1.0, 0.25))
	for i in 2:
		_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(radius * 0.3, radius * 2.15), 0.32, Color(0.7, 1.0, 0.35, 0.9), 0.0, i * 0.07)
	for i in 14:
		var way := Vector2.from_angle(i * TAU / 14.0 + randf_range(-0.2, 0.2))
		_pool.emit(ParticlePool.Kind.DROPS, center, way * randf_range(140, 430), Vector2(radius * 0.18, radius * 0.42), randf_range(0.35, 0.65), ACID, randf() * TAU)
		if i % 2 == 0:
			_smoke(center + way * radius * 0.3, way * randf_range(40, 150), Vector2(34, 110), randf_range(0.7, 1.3), FUMES)
	flash(center, radius * 3.5, 1.0, 0.3)
	add_shake(3.0)


## Cae un montón de chatarra: chispas, chapas y polvo.
func scrap_drop(center: Vector2, radius: float) -> void:
	_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(radius * 0.3, radius * 2.15), 0.26, Color(0.55, 0.8, 1.0, 0.85))
	for i in 9:
		var angle := i * TAU / 9.0 + randf_range(-0.2, 0.2)
		_spark(center, angle, randf_range(160, 380), 20.0, 0.28)
		_pool.emit(ParticlePool.Kind.DEBRIS, center, Vector2.from_angle(angle) * randf_range(80, 240), Vector2(13, 8), randf_range(0.4, 0.8), Color(0.5, 0.29, 0.17), randf() * TAU)
	for i in 4:
		_smoke(center, Vector2.from_angle(randf() * TAU) * randf_range(40, 120), Vector2(20, 60), randf_range(0.4, 0.8), DUST)
	shake = maxf(shake, minf(shake + 1.2, MAX_EXPLOSION_SHAKE))


## Un estallido de luz que sale de su farol y llega hasta `reach`.
func light_burst(center: Vector2, reach: float, color: Color) -> void:
	_pool.emit(ParticlePool.Kind.GLOW, center, Vector2.ZERO, Vector2(reach * 1.2, reach * 2.4), 0.4, Color(color, 0.85))
	for i in 3:
		_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(80, reach * 2.1), 0.45, Color(color, 0.8), 0.0, i * 0.07)
	for i in 18:
		_spark(center, i * TAU / 18.0 + randf_range(-0.1, 0.1), randf_range(400, 900), 34.0, randf_range(0.3, 0.55))
	flash(center, reach * 1.6, 1.7, 0.5)
	add_shake(4.0)


## El farolazo: un barrido de chispas que se abre hasta donde pega.
func lantern_swing(center: Vector2, angle: float, half: float, reach: float, color: Color) -> void:
	for i in 13:
		var way := Vector2.from_angle(angle + lerpf(-half, half, i / 12.0))
		_spark(center + way * reach * 0.3, way.angle(), randf_range(700, 1100), 36.0, 0.36)
		_pool.emit(ParticlePool.Kind.GLOW, center + way * reach * randf_range(0.45, 0.95), way * 90.0, Vector2(90, 20), randf_range(0.25, 0.45), color)
		if i % 2 == 0:
			_smoke(center + way * reach * 0.85, way * 80.0, Vector2(24, 76), randf_range(0.4, 0.8), DUST)
	flash(center + Vector2.from_angle(angle) * reach * 0.5, reach * 1.6, 1.6, 0.3)
	add_shake(4.0)


## Revienta un farol de la calle y se apaga.
func lamp_pop(center: Vector2) -> void:
	_pool.emit(ParticlePool.Kind.BURST, center, Vector2.ZERO, Vector2(120, 210), 0.14, FLASH, randf() * TAU)
	_pool.emit(ParticlePool.Kind.GLOW, center, Vector2.ZERO, Vector2(260, 60), 0.35, Color(1.0, 0.85, 0.5))
	for i in 16:
		_spark(center, randf() * TAU, randf_range(180, 520), 22.0, randf_range(0.3, 0.7))
	flash(center, 480.0, 1.6, 0.3)
	add_shake(2.0)


## Se pagó una multa.
func paid(center: Vector2, color: Color) -> void:
	_pool.emit(ParticlePool.Kind.GLOW, center, Vector2.ZERO, Vector2(150, 320), 0.35, Color(color, 0.8))
	_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(60, 330), 0.4, Color(color, 0.9))
	for i in 12:
		_pool.emit(ParticlePool.Kind.GLOW, center + Vector2(randf_range(-50, 50), randf_range(-40, 40)), Vector2(0, randf_range(-150, -60)), Vector2(24, 5), randf_range(0.5, 0.9), color)


## Lo que levantan las ruedas de un auto que sale disparado.
func tire_smoke(center: Vector2, way: Vector2) -> void:
	_smoke(center, way.rotated(randf_range(-0.5, 0.5)) * -70.0, Vector2(24, 74), randf_range(0.4, 0.8), DUST)
	_spark(center, way.angle() + PI + randf_range(-0.5, 0.5), randf_range(160, 340), 18.0, 0.3)


## Cae el Sereno: toda la luz que juntó sale de golpe y se hace de día.
func guard_farewell(center: Vector2, size: float) -> void:
	add_explosion(center, size * 1.8)
	elite_death(center, size * 1.6, Color(1.0, 0.84, 0.42))
	_pool.emit(ParticlePool.Kind.GLOW, center, Vector2.ZERO, Vector2(1200, 3000), 1.1, Color(1.0, 0.95, 0.8))
	for i in 5:
		_pool.emit(ParticlePool.Kind.SHOCKWAVE, center, Vector2.ZERO, Vector2(100, 1900), 1.0, Color(1.0, 0.88, 0.55, 0.85), 0.0, i * 0.14)
	for i in 40:
		_pool.emit(ParticlePool.Kind.GLOW, center, Vector2.from_angle(i * TAU / 40.0) * randf_range(120, 620), Vector2(46, 8), randf_range(0.9, 1.7), Color(1.0, 0.85, 0.45))
	roar(center)
	flash(center, 1800.0, 2.0, 1.2)
	add_shake(MAX_SHAKE)
