class_name WeaponManager
extends Node2D
## Las armas de la camioneta y sus proyectiles.

var weapons: Array[Weapon] = [Weapon.create(Weapon.Type.PISTOL)]
var effects: EffectLayer
var shots_fired := 0
var shots_hit := 0

var _projectiles: Array[Projectile] = []


func step(delta: float, origin: Vector2, enemies: Array[Enemy]) -> void:
	for weapon in weapons:
		var shots := weapon.step(delta, origin, enemies)
		shots_fired += shots.size()
		for shot in shots:
			if shot is Grenade:
				shot.exploded.connect(_on_grenade_exploded)
			_projectiles.append(shot)
		if weapon is Flamethrower and effects != null:
			effects.flame.aim(weapon)
	for projectile in _projectiles:
		projectile.step(delta)
		if projectile.active and projectile.check_hits(enemies) and not projectile is Grenade:
			shots_hit += 1
		if not projectile.active and projectile.finish(enemies):
			shots_hit += 1
	_projectiles = _projectiles.filter(func(projectile: Projectile) -> bool: return projectile.active)
	queue_redraw()


func add_weapon(type: Weapon.Type) -> bool:
	if not can_add_weapon() or get_weapon(type) != null:
		return false
	weapons.append(Weapon.create(type))
	return true


func can_add_weapon() -> bool:
	return weapons.size() < GameConfig.MAX_WEAPONS


## El arma de ese tipo, o null si no la tiene.
func get_weapon(type: Weapon.Type) -> Weapon:
	for weapon in weapons:
		if weapon.type == type:
			return weapon
	return null


func available_types() -> Array[Weapon.Type]:
	var available: Array[Weapon.Type] = []
	for type: Weapon.Type in Weapon.Type.values():
		if get_weapon(type) == null:
			available.append(type)
	return available


func projectile_count() -> int:
	return _projectiles.size()


## Porcentaje de disparos que acertaron.
func accuracy() -> float:
	return 100.0 * shots_hit / shots_fired if shots_fired > 0 else 0.0


func _on_grenade_exploded(center: Vector2, radius: float) -> void:
	if effects != null:
		effects.add_explosion(center, radius)
	Sound.play_explosion()


func _draw() -> void:
	for projectile in _projectiles:
		projectile.draw_on(self)
