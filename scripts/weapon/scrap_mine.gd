class_name ScrapMine
extends Projectile
## Mina: vuela hasta su lugar, se queda quieta en el piso y revienta cuando se acerca un zombi.

## Hasta dónde sube en el aire (píxeles, solo se ve).
const THROW_HEIGHT := 46.0

## Si al reventar hace explotar a las vecinas.
var chains := false

var _radius: float
var _from: Vector2
var _place: Vector2
## Segundos que lleva en el aire.
var _flight := 0.0
## Segundos desde que cayó.
var _age := 0.0
## Segundos hasta reventar por culpa de una vecina.
var _fuse := INF
var _burst := false


func _init(start: Vector2, place: Vector2, shot_damage: float, radius: float) -> void:
	super(start, place, shot_damage, 1.0)
	_from = start
	_place = place
	_radius = radius


func step(delta: float) -> void:
	if is_flying():
		_flight += delta
		position = _from.lerp(_place, minf(1.0, _flight / GameConfig.MINE_THROW_TIME))
		return
	_age += delta
	_fuse -= delta
	if _age >= GameConfig.MINE_LIFETIME:
		active = false


## En el aire no explota ni la enciende una vecina.
func is_flying() -> bool:
	return _flight < GameConfig.MINE_THROW_TIME


## La saca del piso sin que explote.
func remove() -> void:
	active = false


## Una vecina reventó: si está cerca, esta la sigue. Cada mina explota una sola vez.
func chain_from(center: Vector2, reach: float) -> void:
	if active and not is_flying() and not is_finite(_fuse) and position.distance_to(center) <= reach:
		_fuse = GameConfig.MINE_CHAIN_DELAY


## No pega acá: solo mira si tiene que reventar. El daño lo hace finish().
func check_hits(enemies: Array[Enemy]) -> bool:
	_burst = _fuse <= 0.0
	if not _burst and _age >= GameConfig.MINE_ARM_TIME:
		for enemy in enemies:
			if enemy.alive and position.distance_to(enemy.position) <= GameConfig.MINE_TRIGGER_RADIUS + enemy.size / 2.0:
				_burst = true
				break
	if _burst:
		active = false
	return false


## En el borde de la explosión el daño es la mitad. La distancia se mide hasta el cuerpo, igual que para reventar: midiendo
## hasta el centro, el Sereno la pisaba y no le hacía nada.
func finish(enemies: Array[Enemy]) -> bool:
	if not _burst:
		return false
	exploded.emit(position, _radius)
	var hit := false
	for enemy in enemies:
		var distance := maxf(0.0, position.distance_to(enemy.position) - enemy.size / 2.0)
		if enemy.alive and distance <= _radius:
			enemy.take_damage(damage * (1.0 - distance / _radius * 0.5))
			if chill > 0.0:
				enemy.chill(chill)
			hit = true
	return hit


func has_burst() -> bool:
	return _burst


func reach() -> float:
	return _radius


## Disco oxidado con una luz roja que titila cuando ya está armada. En el aire hace un arco sobre su sombra.
func draw_on(item: CanvasItem) -> void:
	var center := position
	if is_flying():
		DrawUtil.oval(item, Rect2(position - Vector2(10, 6), Vector2(20, 12)), Color(0, 0, 0, 0.35))
		center.y -= sin(_flight / GameConfig.MINE_THROW_TIME * PI) * THROW_HEIGHT
	DrawUtil.disc(item, center, 11.0, Color.from_rgba8(30, 24, 20))
	DrawUtil.disc(item, center, 9.5, Color.from_rgba8(134, 70, 36))
	DrawUtil.disc(item, center, 6.0, Color.from_rgba8(84, 42, 26))
	if _age >= GameConfig.MINE_ARM_TIME and fmod(_age, 0.5) < 0.25:
		DrawUtil.disc(item, position, 7.0, Color(1.0, 0.25, 0.1, 0.35))
		DrawUtil.disc(item, position, 2.5, Color(1.0, 0.45, 0.3))
