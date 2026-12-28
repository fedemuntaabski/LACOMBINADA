class_name Boss
extends Enemy
## Base de los jefes: a la mitad de la vida se enfurecen, y cada vez que vuelven son más fuertes.

## Pide zombis que lleguen desde los bordes.
signal help_called(count: int)

const WARNING := Color(1.0, 0.16, 0.08)
const FURY := Color(1.35, 0.95, 0.86)

var enraged := false
## Las camionetas de la partida: un ataque en área les pega a todas las que alcanza.
var players: Array[Player] = []
## Cuánto multiplica el daño de todos sus ataques.
var _strength := 1.0


## Qué jefe trae una oleada: Type.BOSS_BRUISER, Type.BOSS_INFECTOR o -1 si no trae ninguno.
static func type_for_wave(wave: int) -> int:
	if _comes_back(wave, GameConfig.BRUISER_BOSS_WAVE):
		return Type.BOSS_BRUISER
	if _comes_back(wave, GameConfig.INFECTOR_BOSS_WAVE):
		return Type.BOSS_INFECTOR
	return -1


## `toughness` multiplica la vida: es más de 1 cuando juegan varios.
static func create(wave: int, corner: Vector2, toughness := 1.0) -> Boss:
	var is_bruiser := type_for_wave(wave) == Type.BOSS_BRUISER
	var visits := (wave - (GameConfig.BRUISER_BOSS_WAVE if is_bruiser else GameConfig.INFECTOR_BOSS_WAVE)) / GameConfig.BOSS_REPEAT_WAVES
	var scales := Vector3(pow(GameConfig.BOSS_REPEAT_HEALTH, visits) * toughness, 1.0, pow(GameConfig.BOSS_REPEAT_DAMAGE, visits))
	return BruiserBoss.new(corner, scales) if is_bruiser else InfectorBoss.new(corner, scales)


static func _comes_back(wave: int, first: int) -> bool:
	return wave >= first and (wave - first) % GameConfig.BOSS_REPEAT_WAVES == 0


func take_damage(amount: float) -> void:
	super(amount)
	if alive and not enraged and not mirrored and health <= max_health * GameConfig.BOSS_FURY_HEALTH:
		_enrage()


func _enrage() -> void:
	enraged = true
	_base_speed *= GameConfig.BOSS_FURY_SPEED
	_refresh_speed()
	help_called.emit(GameConfig.BOSS_FURY_HELP)
	if effects != null:
		effects.roar(position)


## Les pega a las camionetas que estén en ese círculo. Devuelve si alcanzó a alguna.
func _strike(amount: float, center: Vector2, radius: float) -> bool:
	var hit := false
	for player in players:
		if player.alive and center.distance_to(player.position) <= radius:
			player.damage(boosted(amount * _strength), NAMES[type])
			hit = true
	return hit


## Se enfureció en la computadora del anfitrión.
func mirror_fury() -> void:
	enraged = true
	if effects != null:
		effects.roar(position)


## Círculo rojo que avisa dónde va a caer un golpe; `progress` va de 0 a 1.
func _draw_warning(item: CanvasItem, center: Vector2, radius: float, progress: float) -> void:
	DrawUtil.disc(item, center, radius, Color(WARNING, 0.16))
	DrawUtil.disc(item, center, radius * clampf(progress, 0.0, 1.0), Color(WARNING, 0.22))
