class_name Grenade
extends Projectile
## Granada: explota al tocar un enemigo o al llegar a donde estaba el objetivo.

const SMOKE_INTERVAL := 0.03

## Si al explotar suelta granadas más chicas.
var is_cluster := false
## Cuántas suelta.
var cluster_count := GameConfig.GRENADE_CLUSTER_COUNT
## Daño por segundo con que deja prendidos a los que toca (0 = no prende).
var burn := 0.0

## Las chicas pasan por arriba de los zombis y explotan recién al caer.
var _flies_over := false
var _radius: float
var _smoke_timer := 0.0


func _init(start: Vector2, target: Vector2, shot_damage: float, max_range: float, radius: float) -> void:
	super(start, target, shot_damage, minf(max_range, start.distance_to(target)),
			GameConfig.GRENADE_PROJECTILE_SPEED, 20.0)
	_radius = radius


## Una de las que suelta la de racimo: sale de la explosión y cae cerca.
func fragment(index: int) -> Grenade:
	var way := Vector2.from_angle(velocity.angle() + TAU * (index + 0.5) / cluster_count)
	var small := Grenade.new(position + way * 18.0, position + way * _radius, damage * GameConfig.GRENADE_CLUSTER_SCALE, _radius,
			_radius * GameConfig.GRENADE_CLUSTER_SCALE)
	small._travelled = MUZZLE_DISTANCE
	small.counted = true
	small._flies_over = true
	small.burn = burn
	return small


## Si en este cuadro toca largar una bocanada de humo.
func smokes(delta: float) -> bool:
	_smoke_timer += delta
	if _smoke_timer < SMOKE_INTERVAL or _travelled < MUZZLE_DISTANCE:
		return false
	_smoke_timer = 0.0
	return true


func check_hits(enemies: Array[Enemy]) -> bool:
	if _flies_over:
		return false
	for enemy in enemies:
		if enemy.alive and position.distance_to(enemy.position) <= (size + enemy.size) / 2.0:
			active = false
			return true
	return false


## En el borde de la explosión el daño es la mitad.
func finish(enemies: Array[Enemy]) -> bool:
	exploded.emit(position, _radius)
	var hit := false
	for enemy in enemies:
		var distance := position.distance_to(enemy.position)
		if enemy.alive and distance <= _radius:
			enemy.take_damage(damage * (1.0 - distance / _radius * 0.5))
			if burn > 0.0:
				enemy.ignite(burn, GameConfig.GRENADE_EVOLUTION_BURN_TIME)
			hit = true
	return hit


## Cilindro que gira en el aire, con una luz roja que titila.
func draw_on(item: CanvasItem) -> void:
	if _travelled < MUZZLE_DISTANCE:
		return
	item.draw_set_transform(position, _travelled * 0.06)
	DrawUtil.oval(item, Rect2(-9, -5, 18, 10), Color.from_rgba8(30, 34, 24))
	DrawUtil.oval(item, Rect2(-8, -4, 16, 8), Color.from_rgba8(86, 100, 58))
	DrawUtil.rect(item, Rect2(-2, -4, 3, 8), Color.from_rgba8(190, 150, 60))
	if fmod(_travelled, 40.0) < 20.0:
		DrawUtil.disc(item, Vector2(6, 0), 6.0, Color(1.0, 0.25, 0.1, 0.35))
		DrawUtil.disc(item, Vector2(6, 0), 2.0, Color(1.0, 0.45, 0.3))
	item.draw_set_transform(Vector2.ZERO)
