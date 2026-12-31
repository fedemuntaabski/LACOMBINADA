class_name ExplosiveZombie
extends Enemy
## Explota al morir: daña a la camioneta y a los demás zombis.

signal exploded(zombie: ExplosiveZombie)


func _init(corner: Vector2, scales := Vector3.ONE) -> void:
	type = Type.EXPLOSIVE
	max_health = GameConfig.EXPLOSIVE_ZOMBIE_HEALTH
	speed = GameConfig.EXPLOSIVE_ZOMBIE_SPEED
	size = GameConfig.EXPLOSIVE_ZOMBIE_SIZE
	damage = GameConfig.EXPLOSIVE_ZOMBIE_DAMAGE
	xp = GameConfig.XP_EXPLOSIVE_ZOMBIE
	xp_rarity = XPOrb.Rarity.NORMAL
	figure = Figure.explosive
	is_walker = true
	_spawn(corner, scales)


func _die() -> void:
	if not alive:
		return
	alive = false
	exploded.emit(self)


func _draw() -> void:
	if alive:
		super()
