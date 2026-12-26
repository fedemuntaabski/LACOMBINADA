class_name Projectile
extends RefCounted
## Bala: avanza en línea recta y daña al primer enemigo que toca.

var position: Vector2
var velocity: Vector2
var damage: float
var active := true
var size := float(GameConfig.PROJECTILE_SIZE)

var _range_left: float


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
	position += velocity * delta
	_range_left -= velocity.length() * delta
	var world := Rect2(0, 0, GameConfig.WORLD_WIDTH, GameConfig.WORLD_HEIGHT)
	if _range_left <= 0.0 or not world.has_point(position):
		active = false


## Devuelve si acertó.
func check_hits(enemies: Array[Enemy]) -> bool:
	for enemy in enemies:
		if enemy.alive and position.distance_to(enemy.position) <= (size + enemy.size) / 2.0:
			enemy.take_damage(damage)
			active = false
			return true
	return false


## Lo que pasa al terminar el recorrido. Devuelve si acertó.
func finish(_enemies: Array[Enemy]) -> bool:
	return false


func draw_on(item: CanvasItem) -> void:
	_draw_bullet(item, 30.0)


func _draw_bullet(item: CanvasItem, side: float) -> void:
	item.draw_set_transform(position, velocity.angle() + PI / 2.0)
	DrawUtil.sprite(item, Atlas.BULLET, Rect2(-side / 2.0, -side / 2.0, side, side))
	item.draw_set_transform(Vector2.ZERO)
