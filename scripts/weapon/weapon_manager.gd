class_name WeaponManager
extends Node2D
## Las armas de la camioneta y sus proyectiles.

## Cada cuántos píxeles el francotirador deja un tramo de estela.
const SNIPER_TRAIL_PIECE := 70.0

var weapons: Array[Weapon] = [Weapon.create(Weapon.Type.PISTOL)]
var effects: EffectLayer
## El movimiento del vehículo que las lleva: acusa el retroceso.
var motion: TruckMotion
## Cuánto más rápido disparan todas (1 = normal).
var fire_rate := 1.0
## Cuántas armas entran.
var room := GameConfig.MAX_WEAPONS
## Cuánto más pegan todas, también las que consiga después (1 = normal). Se cambia con strengthen().
var strength := 1.0
## Son de otra camioneta: disparan sin sonido.
var quiet := false:
	set(value):
		quiet = value
		for weapon in weapons:
			weapon.quiet = value
var shots_fired := 0
var shots_hit := 0

var _projectiles: Array[Projectile] = []
## Granadas chicas que nacen durante el recorrido: se suman al terminarlo.
var _fragments: Array[Projectile] = []


## El arma con la que sale el vehículo.
func start_with(type: Weapon.Type, reach := 1.0) -> void:
	weapons = [Weapon.create(type)]
	weapons[0].attack_range *= reach
	weapons[0].quiet = quiet


func step(delta: float, origin: Vector2, enemies: Array[Enemy]) -> void:
	for weapon in weapons:
		var shots := weapon.step(delta * fire_rate, origin, enemies)
		shots_fired += shots.size()
		for shot in shots:
			_add_projectile(shot)
		if effects != null:
			_show_shots(weapon, origin, shots, delta)
		if motion != null:
			motion.on_shots(weapon, shots)
	for projectile in _projectiles:
		projectile.step(delta)
		if projectile.active and projectile.check_hits(enemies) and not projectile is Grenade:
			_count_hit(projectile)
			if effects != null and not projectile.blocked:
				effects.hit(projectile.position, projectile.velocity.angle(), projectile.last_hit.blood)
		if effects != null:
			_show_trail(projectile, delta)
		if not projectile.active:
			if projectile.finish(enemies):
				_count_hit(projectile)
			if projectile is ScrapMine and projectile.chains and projectile.has_burst():
				_chain_mines(projectile)
			if projectile is Grenade and projectile.is_cluster:
				for i in projectile.cluster_count:
					_fragments.append(projectile.fragment(i))
	for fragment in _fragments:
		_add_projectile(fragment)
	_fragments.clear()
	# Se redibuja también al quedar vacío, para borrar la última bala
	if not _projectiles.is_empty():
		queue_redraw()
	for i in range(_projectiles.size() - 1, -1, -1):
		if not _projectiles[i].active:
			_projectiles.remove_at(i)


func _add_projectile(projectile: Projectile) -> void:
	if projectile is Grenade or projectile is SniperShot or projectile is ScrapMine:
		projectile.exploded.connect(_on_exploded)
	_projectiles.append(projectile)


## La mina que reventó enciende la mecha de las que alcanza.
func _chain_mines(mine: ScrapMine) -> void:
	for other in _projectiles:
		if other is ScrapMine:
			other.chain_from(mine.position, mine.reach())


## Una bala que atraviesa o rebota cuenta como un solo acierto.
func _count_hit(projectile: Projectile) -> void:
	if not projectile.counted:
		projectile.counted = true
		shots_hit += 1


func add_weapon(type: Weapon.Type) -> bool:
	if not can_add_weapon() or get_weapon(type) != null:
		return false
	var weapon := Weapon.create(type)
	weapon.quiet = quiet
	weapon.damage *= strength
	weapons.append(weapon)
	return true


func strengthen(factor: float) -> void:
	strength *= factor
	for weapon in weapons:
		weapon.damage *= factor


func can_add_weapon() -> bool:
	return weapons.size() < room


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


func _show_shots(weapon: Weapon, origin: Vector2, shots: Array[Projectile], delta: float) -> void:
	if weapon is Flamethrower:
		effects.flame(weapon, delta)
	elif weapon is Shotgun and not shots.is_empty():
		effects.shot(weapon.type, _muzzle(origin, weapon.aim_angle), weapon.aim_angle)
		if weapon.evolved:
			effects.shot(weapon.type, _muzzle(origin, weapon.aim_angle + PI), weapon.aim_angle + PI)
	elif not weapon is ScrapMines:
		for shot in shots:
			var angle := shot.velocity.angle()
			effects.shot(weapon.type, _muzzle(origin, angle), angle)


func _show_trail(projectile: Projectile, delta: float) -> void:
	if projectile is Grenade:
		if projectile.smokes(delta):
			effects.grenade_trail(projectile.position)
	elif projectile is SniperShot and (not projectile.active
			or projectile.trail_start.distance_squared_to(projectile.position) > SNIPER_TRAIL_PIECE ** 2):
		effects.sniper_trail(projectile.trail_start, projectile.position)
		projectile.trail_start = projectile.position


func _muzzle(origin: Vector2, angle: float) -> Vector2:
	return origin + Vector2.from_angle(angle) * Projectile.MUZZLE_DISTANCE


func _on_exploded(center: Vector2, radius: float) -> void:
	if effects != null:
		effects.add_explosion(center, radius)
	Sound.play_explosion()


func _draw() -> void:
	for projectile in _projectiles:
		projectile.draw_on(self)
