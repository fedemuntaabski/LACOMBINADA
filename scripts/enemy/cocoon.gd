class_name Cocoon
extends Enemy
## Un capullo del Infectador: clavado en el piso, late cada vez más rápido y al final nacen los que lleva adentro.
## Si lo rompen antes, no sale nadie.

## Nadie lo rompió a tiempo.
signal hatched(center: Vector2)

const SHELL := Color(0.3, 0.46, 0.1)
const GLOW := Color(0.62, 1.0, 0.2)
const VEIN := Color(0.12, 0.2, 0.04)

var _age := 0.0


func _init(corner: Vector2, scales := Vector3.ONE) -> void:
	type = Type.COCOON
	is_rooted = true
	blood = Color(0.25, 0.5, 0.1)
	max_health = 100.0
	size = GameConfig.INFECTOR_COCOON_SIZE
	damage = GameConfig.INFECTOR_COCOON_DAMAGE
	xp = GameConfig.XP_BOSS_THING
	figure = Figure.fast
	_spawn(corner, scales)


func step(delta: float, _player_position: Vector2) -> void:
	_cool_down(delta)
	_grow(delta)
	if alive and _age >= GameConfig.INFECTOR_COCOON_TIME:
		# Nació: lo que valía era romperlo
		xp = 0
		alive = false
		hatched.emit(position)


func follow(delta: float, target: Vector2, _blend: float) -> void:
	position = target
	_grow(delta)


func _grow(delta: float) -> void:
	_age += delta
	if view.has_point(get_position()):
		queue_redraw()


func _draw() -> void:
	var ripe := clampf(_age / GameConfig.INFECTOR_COCOON_TIME, 0.0, 1.0)
	# Late cada vez más rápido y en el último tramo tiembla
	var beat := 0.5 + 0.5 * sin(_age * (4.0 + 7.0 * ripe * ripe))
	var shiver := sin(_age * 70.0) * 3.0 * maxf(0.0, ripe - 0.75) * 4.0
	var born := ease(minf(1.0, _age / 0.35), 0.35)
	var half := Vector2(29, 39) * (0.72 + 0.32 * ripe + 0.05 * beat) * born
	var center := Vector2(shiver, 20.0 - half.y)
	DrawUtil.oval(self, Rect2(-half.x * 1.5, 8.0, half.x * 3.0, half.x * 1.3), Color(GLOW, 0.16 + 0.12 * beat))
	draw_texture_rect_region(Atlas.TEXTURE, Rect2(-half.x * 1.5, 6.0, half.x * 3.0, half.x * 1.2), Atlas.SHADOW)
	# Raíces que lo agarran al piso
	for i in 7:
		draw_set_transform(Vector2(shiver * 0.3, 18.0), i * PI / 6.0)
		DrawUtil.rect(self, Rect2(0, -4, half.x * (1.25 + 0.2 * sin(i * 5.0)), 8), VEIN * tint)
	draw_set_transform(Vector2.ZERO)
	DrawUtil.oval(self, Rect2(center - half - Vector2(4, 4), (half + Vector2(4, 4)) * 2.0), VEIN * tint)
	DrawUtil.oval(self, Rect2(center - half, half * 2.0), SHELL * tint)
	# Por dentro brilla más a medida que madura, y se ve al que está por nacer
	var core := half * (0.66 + 0.1 * beat)
	DrawUtil.oval(self, Rect2(center - core, core * 2.0), Color(GLOW.lerp(Color(1.0, 0.95, 0.4), ripe * 0.6), 0.45 + 0.45 * ripe) * tint)
	# Encogido, con la cabeza abajo, y patea cuando le falta poco
	var cub := half.y * (0.3 + 0.16 * ripe)
	var kick := Vector2(sin(_age * 5.3), cos(_age * 3.7)) * 3.0 * ripe
	for i in 5:
		var bend := -1.9 + i * 0.75
		DrawUtil.disc(self, center + kick + Vector2(cos(bend) * 0.5, sin(bend) * 0.95) * cub, cub * (0.34 + 0.09 * i), Color(0.07, 0.13, 0.02, 0.55))
	for i: int in [-1, 0, 1]:
		draw_set_transform(center + Vector2(i * half.x * 0.5, half.y * 0.8), -PI / 2.0 + i * 0.28)
		DrawUtil.rect(self, Rect2(0, -1.5, half.y * 1.4, 3), Color(VEIN, 0.8))
	draw_set_transform(Vector2.ZERO)
	DrawUtil.oval(self, Rect2(center + half * Vector2(-0.6, -0.72), half * Vector2(0.45, 0.42)), Color(1, 1, 0.85, 0.5))
	_draw_health_bar()
