class_name ArmoredZombie
extends Enemy
## Lento y con mucha vida. La coraza le descuenta una parte fija a cada golpe hasta que se rompe.

## Sin la coraza se lo ve más apagado.
const BARE_COLOR := Color(0.86, 0.74, 0.7)

var has_armor := true


func _init(corner: Vector2, scales := Vector3.ONE) -> void:
	type = Type.ARMORED
	max_health = GameConfig.ARMORED_ZOMBIE_HEALTH
	speed = GameConfig.ARMORED_ZOMBIE_SPEED
	size = GameConfig.ARMORED_ZOMBIE_SIZE
	damage = GameConfig.ARMORED_ZOMBIE_DAMAGE
	xp = GameConfig.XP_ARMORED_ZOMBIE
	figure = Figure.armored
	_spawn(corner, scales)


func take_damage(amount: float) -> void:
	if has_armor:
		amount = maxf(amount - GameConfig.ARMORED_ARMOR, amount * GameConfig.ARMORED_MIN_DAMAGE_PART)
	super(amount)
	_check_armor()


func push(way: Vector2) -> void:
	if not has_armor:
		super(way)


## En un invitado la vida la manda el anfitrión: la coraza se rompe cuando llega la noticia.
func follow(delta: float, target: Vector2, blend: float) -> void:
	super(delta, target, blend)
	_check_armor()


func _check_armor() -> void:
	if not has_armor or not alive or health > max_health * GameConfig.ARMORED_BREAK_HEALTH:
		return
	has_armor = false
	if effects != null and view.has_point(position):
		effects.shield_hit(position)
	queue_redraw()


func _draw() -> void:
	_draw_figure(Color.WHITE if has_armor else BARE_COLOR)
	_draw_health_bar()
