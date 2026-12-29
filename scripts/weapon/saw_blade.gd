class_name SawBlade
extends Projectile
## Disco de sierra: atraviesa todo, llega a su alcance y vuelve a la camioneta. A cada zombi le pega una vez a la ida y otra a la vuelta.

const TEETH := 8

## Cuánto más pega a la vuelta.
var return_factor := 1.0

## La que la tiró, para saber dónde está ahora la camioneta.
var _launcher: SawLauncher
var _returning := false
var _damaged: Array[Enemy] = []


func _init(launcher: SawLauncher, start: Vector2, target: Vector2, shot_damage: float, max_range: float, blade_size: float) -> void:
	super(start, target, shot_damage, max_range, GameConfig.SAW_PROJECTILE_SPEED, blade_size)
	_launcher = launcher


func step(delta: float) -> void:
	if not active:
		return
	if _returning:
		velocity = position.direction_to(_launcher.home) * GameConfig.SAW_PROJECTILE_SPEED
	var advance := GameConfig.SAW_PROJECTILE_SPEED * delta
	if _returning and position.distance_to(_launcher.home) <= advance:
		active = false
		return
	position += velocity * delta
	_travelled += advance
	_range_left -= advance
	if not _returning and (_range_left <= 0.0 or not Rect2(Vector2.ZERO, Arena.size).has_point(position)):
		_returning = true
		damage *= return_factor
		_damaged.clear()


func check_hits(enemies: Array[Enemy]) -> bool:
	var hit := false
	for enemy in enemies:
		var reach := (size + enemy.size) / 2.0
		if position.distance_squared_to(enemy.get_position()) <= reach * reach and enemy.alive and not enemy in _damaged:
			blocked = not enemy.hit_from(damage, velocity)
			_damaged.append(enemy)
			last_hit = enemy
			hit = true
	return hit


## Disco gris con dientes que gira.
func draw_on(item: CanvasItem) -> void:
	if _travelled < MUZZLE_DISTANCE:
		return
	var radius := size / 2.0
	for i in TEETH / 2:
		item.draw_set_transform(position, _travelled * 0.08 + i * PI / TEETH)
		DrawUtil.rect(item, Rect2(-radius - 2.0, -2.5, size + 4.0, 5.0), Color.from_rgba8(150, 152, 148))
		DrawUtil.rect(item, Rect2(-2.5, -radius - 2.0, 5.0, size + 4.0), Color.from_rgba8(112, 114, 112))
	DrawUtil.disc(item, Vector2.ZERO, radius, Color.from_rgba8(58, 58, 56))
	DrawUtil.disc(item, Vector2.ZERO, radius - 1.5, Color.from_rgba8(148, 150, 146))
	DrawUtil.disc(item, Vector2.ZERO, radius * 0.5, Color.from_rgba8(134, 70, 36))
	DrawUtil.disc(item, Vector2.ZERO, radius * 0.2, Color.from_rgba8(30, 30, 28))
	item.draw_set_transform(Vector2.ZERO)
