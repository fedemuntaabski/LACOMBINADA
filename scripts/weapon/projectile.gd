class_name Projectile
extends RefCounted
## Bala: avanza en línea recta y daña al primer enemigo que toca.

## Una granada, o la bala explosiva del francotirador.
signal exploded(center: Vector2, radius: float)

## Hasta dónde busca otro zombi una bala que rebota.
const BOUNCE_REACH := 220.0
## La bala recién se ve al salir de abajo de la camioneta.
const MUZZLE_DISTANCE := 42.0

var position: Vector2
var velocity: Vector2
var damage: float
var active := true
var size := float(GameConfig.PROJECTILE_SIZE)

## El último enemigo al que le pegó.
var last_hit: Enemy
## El último golpe lo frenó un escudo.
var blocked := false
## Ya se contó como acierto.
var counted := false

## Lo que agregan las mejoras especiales: saltos a otro zombi, zombis que atraviesa, frío (segundos) y empujón (píxeles).
var bounces := 0
var pierce := 0
var chill := 0.0
var push := 0.0

var _range_left: float
var _travelled := 0.0


func _init(start: Vector2, target: Vector2, shot_damage: float, max_range: float,
		speed: float = GameConfig.PROJECTILE_SPEED, collision_size: float = GameConfig.PROJECTILE_SIZE) -> void:
	position = start
	velocity = start.direction_to(target) * speed
	damage = shot_damage
	size = collision_size
	_range_left = max_range
	active = start != target


func step(delta: float) -> void:
	if not active:
		return
	var advance := velocity.length() * delta
	position += velocity * delta
	_range_left -= advance
	_travelled += advance
	var world := Rect2(Vector2.ZERO, Arena.size)
	if _range_left <= 0.0 or not world.has_point(position):
		active = false


## Devuelve si acertó.
func check_hits(enemies: Array[Enemy]) -> bool:
	for enemy in enemies:
		var reach := (size + enemy.size) / 2.0
		if position.distance_squared_to(enemy.get_position()) <= reach * reach and enemy.alive and enemy != last_hit:
			last_hit = enemy
			blocked = not enemy.hit_from(damage, velocity)
			if blocked:
				pierce = 0
			elif chill > 0.0:
				enemy.chill(chill)
			if push > 0.0 and not blocked:
				enemy.push(velocity.normalized() * push)
			_continue_after_hit(enemies)
			return true
	return false


## Se termina acá, salvo que atraviese o rebote hacia otro.
func _continue_after_hit(enemies: Array[Enemy]) -> void:
	if pierce > 0:
		pierce -= 1
		return
	active = false
	if bounces > 0:
		bounces -= 1
		var next := Enemy.closest(enemies, position, BOUNCE_REACH, [last_hit])
		if next != null:
			active = true
			velocity = position.direction_to(next.position) * velocity.length()
			_range_left = BOUNCE_REACH * 1.2


## Lo que pasa al terminar el recorrido. Devuelve si acertó.
func finish(_enemies: Array[Enemy]) -> bool:
	return false


func draw_on(item: CanvasItem) -> void:
	_draw_tracer(item, Vector2(34, 7))


## Raya de luz con la punta en `position`. La cola no asoma por atrás de la boca del arma.
func _draw_tracer(item: CanvasItem, size_: Vector2) -> void:
	var length := minf(size_.x, _travelled - MUZZLE_DISTANCE)
	if length <= 0.0:
		return
	item.draw_set_transform(position, velocity.angle())
	DrawUtil.sprite(item, Atlas.TRACER, Rect2(-length, -size_.y / 2.0, length, size_.y))
	item.draw_set_transform(Vector2.ZERO)
