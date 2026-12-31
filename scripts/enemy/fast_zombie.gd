class_name FastZombie
extends Enemy
## Rápido y con poca vida.


func _init(corner: Vector2, scales := Vector3.ONE) -> void:
	type = Type.FAST
	max_health = GameConfig.FAST_ZOMBIE_HEALTH
	speed = GameConfig.FAST_ZOMBIE_SPEED
	size = GameConfig.FAST_ZOMBIE_SIZE
	damage = GameConfig.FAST_ZOMBIE_DAMAGE
	xp = GameConfig.XP_FAST_ZOMBIE
	xp_rarity = XPOrb.Rarity.NORMAL
	figure = Figure.fast
	is_walker = true
	_spawn(corner, scales)
