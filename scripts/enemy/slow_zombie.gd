class_name SlowZombie
extends Enemy
## Lento, con mucha vida y golpe fuerte.


func _init(corner: Vector2, scales := Vector3.ONE) -> void:
	type = Type.SLOW
	max_health = GameConfig.SLOW_ZOMBIE_HEALTH
	speed = GameConfig.SLOW_ZOMBIE_SPEED
	size = GameConfig.SLOW_ZOMBIE_SIZE
	damage = GameConfig.SLOW_ZOMBIE_DAMAGE
	xp = GameConfig.XP_SLOW_ZOMBIE
	xp_rarity = XPOrb.Rarity.SPECIAL
	figure = Figure.slow
	is_walker = true
	_spawn(corner, scales)
