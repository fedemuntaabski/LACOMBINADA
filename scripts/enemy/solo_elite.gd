class_name SoloElite
extends Enemy
## Los mini jefes que no son la versión grande de ningún otro: el carnicero, el electricista y el sepulturero.
##
## Caminan hacia la camioneta más cercana, y lo que los hace distintos es su ataque: el carnicero engancha y arrastra, el
## electricista encierra con un cerco y el sepulturero cava y sale de abajo.

## El sepulturero sale de la tierra con compañía.
signal burst(center: Vector2, scales: Vector3, count: int)

const FIGURE_SHAKE := 3.0

var _brood_scales := Vector3.ONE


func _init(which: Type, corner: Vector2, scales := Vector3.ONE) -> void:
	type = which
	size = GameConfig.SOLO_SIZE
	marks_ground = true
	xp = GameConfig.XP_SOLO_ELITE
	match type:
		Type.ELECTRICIAN:
			max_health = GameConfig.ELECTRICIAN_HEALTH
			speed = GameConfig.ELECTRICIAN_SPEED
			damage = GameConfig.ELECTRICIAN_DAMAGE
			figure = Figure.electrician
			attack = FenceAttack.new(self)
		Type.DIGGER:
			max_health = GameConfig.DIGGER_HEALTH
			speed = GameConfig.DIGGER_SPEED
			damage = GameConfig.DIGGER_DAMAGE
			figure = Figure.digger
			attack = DigAttack.new(self)
			_brood_scales = Vector3(scales.x * GameConfig.DIGGER_BROOD_HEALTH, 1.0, scales.z * GameConfig.DIGGER_BROOD_DAMAGE)
		_:
			max_health = GameConfig.BUTCHER_HEALTH
			speed = GameConfig.BUTCHER_SPEED
			damage = GameConfig.BUTCHER_DAMAGE
			figure = Figure.butcher
			attack = HookAttack.new(self)
	_spawn(corner, scales)


func step(delta: float, player_position: Vector2) -> void:
	if alive and attack.step(delta, player_position):
		_cool_down(delta)
		_animate_walk(attack.facing(player_position) - position, 0.0)
	else:
		super(delta, player_position)


## Bajo tierra casi nada le llega.
func take_damage(amount: float) -> void:
	super(amount * GameConfig.DIGGER_BURIED_DAMAGE if attack.is_buried() else amount)


func push(way: Vector2) -> void:
	if not airborne:
		super(way)


## Los que salen de la tierra con él.
func call_brood() -> void:
	burst.emit(position, _brood_scales, GameConfig.DIGGER_BROOD)


func _facing(way: Vector2) -> Vector2:
	return attack.facing(position + way) - position


func _draw() -> void:
	var depth := attack.depth()
	if depth >= 1.0:
		return
	if depth <= 0.0:
		super()
		return
	# Se hunde: se achica desde los pies, temblando
	draw_set_transform(Vector2(sin(depth * 60.0) * FIGURE_SHAKE, figure.feet * depth), 0.0, Vector2(1.0 + depth * 0.1, 1.0 - depth))
	figure.draw(self, _direction, _frame, Vector2.ZERO, tint)
	draw_set_transform(Vector2.ZERO)
