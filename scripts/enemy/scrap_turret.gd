class_name ScrapTurret
extends Enemy
## Una torreta que arma el Chatarrero: clavada en el piso, sigue con el caño a la camioneta más cercana. Cuándo tira lo decide
## él; el pedazo que sale es uno más de su chatarra. Rompiéndola se corta el tiro que estaba por salir.

const BUILD_TIME := 0.9
## Qué tan rápido gira el caño (radianes por segundo).
const TURN := 2.6
const DARK := Color(0.09, 0.08, 0.08)
const RUST := Color(0.62, 0.34, 0.18)
const STEEL := Color(0.52, 0.55, 0.58)
const LAMP := Color(0.45, 0.8, 1.0)

var players: Array[Player] = []
## Hacia dónde apunta.
var aim := 0.0

var _age := 0.0
## Mientras avisa que va a tirar no gira más.
var _lock := 0.0


func _init(corner: Vector2, scales := Vector3.ONE) -> void:
	type = Type.SCRAP_TURRET
	is_rooted = true
	blood = Color(0.3, 0.2, 0.14)
	max_health = 100.0
	size = GameConfig.SCRAPPER_TURRET_SIZE
	damage = GameConfig.SCRAPPER_TURRET_CONTACT_DAMAGE
	xp = GameConfig.XP_BOSS_THING
	figure = Figure.fast
	_spawn(corner, scales)


func is_ready() -> bool:
	return alive and _age > BUILD_TIME and _lock <= 0.0


## Va a tirar para ese lado: se queda firme.
func lock(angle: float) -> void:
	aim = angle
	_lock = GameConfig.SCRAPPER_TURRET_AIM + 0.2


func step(delta: float, _player_position: Vector2) -> void:
	_cool_down(delta)
	_track(delta)


func follow(delta: float, target: Vector2, _blend: float) -> void:
	position = target
	_track(delta)


func _track(delta: float) -> void:
	_age += delta
	_lock -= delta
	var target := Player.closest(players, position)
	if target != null and _lock <= 0.0:
		aim = rotate_toward(aim, position.angle_to_point(target.position), TURN * delta)
	if view.has_point(get_position()):
		queue_redraw()


func _draw() -> void:
	var built := minf(1.0, _age / BUILD_TIME)
	var grown := ease(built, 0.4)
	draw_texture_rect_region(Atlas.TEXTURE, Rect2(-44, 0, 88, 44), Atlas.SHADOW)
	# Tres patas de viga y una base de chapas cruzadas
	for i in 3:
		draw_set_transform(Vector2(0, 12), 0.5 + i * TAU / 3.0)
		DrawUtil.rect(self, Rect2(0, -6, 38.0 * grown, 12), DARK * tint)
		DrawUtil.rect(self, Rect2(0, -4, 36.0 * grown, 7), RUST * tint)
	for i in 2:
		draw_set_transform(Vector2(0, 6 - i * 5), i * 0.8 + 0.3, Vector2.ONE * grown)
		DrawUtil.rect(self, Rect2(-22, -19, 44, 38), DARK * tint)
		DrawUtil.rect(self, Rect2(-19, -16, 38, 32), (STEEL.darkened(0.3) if i == 0 else RUST) * tint)
		DrawUtil.rect(self, Rect2(-19, -16, 38, 7), Color(0.78, 0.62, 0.46) * tint)
	if built > 0.55:
		# El caño retrocede al tirar
		var recoil := maxf(0.0, 1.0 - absf(_lock - 0.08) / 0.12) * 11.0
		draw_set_transform(Vector2(0, -6), aim)
		DrawUtil.rect(self, Rect2(-20.0 - recoil, -13, 40, 26), DARK * tint)
		DrawUtil.rect(self, Rect2(-17.0 - recoil, -10, 34, 20), STEEL * tint)
		DrawUtil.rect(self, Rect2(10.0 - recoil, -8, 38, 16), DARK * tint)
		DrawUtil.rect(self, Rect2(10.0 - recoil, -5, 35, 10), Color(0.4, 0.42, 0.45) * tint)
		DrawUtil.rect(self, Rect2(38.0 - recoil, -9, 9, 18), RUST * tint)
		var alarm := 0.5 + 0.5 * sin(_age * (30.0 if _lock > 0.0 else 5.0))
		DrawUtil.disc(self, Vector2(-6.0 - recoil, 0), 12.0, Color(LAMP, 0.2 + 0.4 * alarm))
		DrawUtil.disc(self, Vector2(-6.0 - recoil, 0), 5.5, LAMP.lerp(Color.WHITE, alarm))
	draw_set_transform(Vector2.ZERO)
	_draw_health_bar()
