class_name Boss
extends Enemy
## Base de los jefes: a la mitad de la vida se enfurecen, y cada vez que vuelven son más fuertes.

## Pide zombis que lleguen desde los bordes.
signal help_called(count: int)
## Pide zombis de su misma clase.
signal kin_called(count: int)

const WARNING := Color(1.0, 0.16, 0.08)
const FURY := Color(1.35, 0.95, 0.86)
## Desde qué oleada viene cada jefe, y qué zombis abundan en la suya.
const FIRST_WAVES := {
	Type.BOSS_BRUISER: GameConfig.BRUISER_BOSS_WAVE,
	Type.BOSS_STALKER: GameConfig.STALKER_BOSS_WAVE,
	Type.BOSS_INFECTOR: GameConfig.INFECTOR_BOSS_WAVE,
	Type.BOSS_SCRAPPER: GameConfig.SCRAPPER_BOSS_WAVE,
}
const KIN := {
	Type.BOSS_BRUISER: Type.SLOW,
	Type.BOSS_STALKER: Type.LEAPER,
	Type.BOSS_INFECTOR: Type.SPITTER,
	Type.BOSS_SCRAPPER: Type.ARMORED,
}

var enraged := false
## Las camionetas de la partida: un ataque en área les pega a todas las que alcanza.
var players: Array[Player] = []
## Cuánto multiplica el daño de todos sus ataques.
var _strength := 1.0


## Qué jefe trae una oleada, o -1 si no trae ninguno.
static func type_for_wave(wave: int) -> int:
	for which: Type in FIRST_WAVES:
		if wave >= FIRST_WAVES[which] and (wave - FIRST_WAVES[which]) % GameConfig.BOSS_REPEAT_WAVES == 0:
			return which
	return -1


static func of_type(which: Type, corner: Vector2, scales := Vector3.ONE) -> Boss:
	match which:
		Type.BOSS_STALKER:
			return StalkerBoss.new(corner, scales)
		Type.BOSS_INFECTOR:
			return InfectorBoss.new(corner, scales)
		Type.BOSS_SCRAPPER:
			return ScrapperBoss.new(corner, scales)
	return BruiserBoss.new(corner, scales)


## `toughness` multiplica la vida: es más de 1 cuando juegan varios.
static func create(wave: int, corner: Vector2, toughness := 1.0) -> Boss:
	var which := type_for_wave(wave) as Type
	var visits: int = (wave - FIRST_WAVES[which]) / GameConfig.BOSS_REPEAT_WAVES
	return of_type(which, corner, Vector3(pow(GameConfig.BOSS_REPEAT_HEALTH, visits) * toughness, 1.0, pow(GameConfig.BOSS_REPEAT_DAMAGE, visits)))


## Lo que cada jefe agrega en la red para que los invitados vean venir sus ataques.
func write_state(_packet: Packet) -> void:
	pass


func read_state(_packet: Packet) -> void:
	pass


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
