class_name Boss
extends Enemy
## Base de los jefes: a la mitad de la vida se enfurecen, y cada vez que vuelven son más fuertes y traen ataques nuevos.
##
## Lo que revienta con demora (anillos, grietas, sombras, esporas) es un `Blast`: avisa en el piso y después pega.

## Pide zombis que lleguen desde los bordes.
signal help_called(count: int)
## Pide zombis de su misma clase.
signal kin_called(count: int)
## Marcó un lugar que va a reventar: la misma cuenta la sigue cada invitado.
signal blast_set(kind: Blast.Kind, center: Vector2, fuse: float)

class Blast:
	enum Kind { RING, CRACK, CLAW, SHADOW, SPORE }
	var kind := Kind.RING
	var position: Vector2
	## Adentro de esto no pega: solo el anillo lo usa.
	var inner := 0.0
	var radius := 0.0
	var fuse := 0.0
	var total := 1.0

const WARNING := Color(1.0, 0.16, 0.08)
const FURY := Color(1.35, 0.95, 0.86)
const GUARD_COLOR := Color(1.0, 0.75, 0.3)
## Cómo se llama cada vez que vuelve.
const RANKS: Array[String] = ["", " II", " III", " IV", " V", " VI", " VII", " VIII", " IX", " X"]
## Lo más que tarda en reventar algo: así viaja la mecha en un byte.
const MAX_FUSE := 5.0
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
## Cuántas veces volvió ya: 0 la primera. Cada una suma ataques.
var rank := 0
## Las camionetas de la partida: un ataque en área les pega a todas las que alcanza. En un invitado está vacía.
var players: Array[Player] = []
## Las mismas, también en un invitado: hacia ellas va lo que persigue.
var prey: Array[Player] = []
var blasts: Array[Blast] = []
## Cuánto multiplica el daño de todos sus ataques.
var _strength := 1.0
## Recién enfurecido no recibe daño: cuánto le queda.
var _guard := 0.0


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


## `toughness` multiplica la vida: es más de 1 cuando juegan varios. `level` es el del personaje: con uno pasado de
## fuerza el jefe aguanta más. Lo que suma por eso o por `BOSS_RANK_HEALTH` no da más experiencia.
static func create(wave: int, corner: Vector2, toughness := 1.0, level := 1) -> Boss:
	var which := type_for_wave(wave) as Type
	var visits: int = (wave - FIRST_WAVES[which]) / GameConfig.BOSS_REPEAT_WAVES
	var boss := of_type(which, corner, Vector3(pow(GameConfig.BOSS_REPEAT_HEALTH, visits) * toughness, 1.0, pow(GameConfig.BOSS_REPEAT_DAMAGE, visits)))
	boss.rank = visits
	boss.max_health *= pow(GameConfig.BOSS_RANK_HEALTH, visits) * level_factor(wave, level)
	boss.health = boss.max_health
	return boss


## Uno de los de la oleada final: hace todo lo que sabe, pero aguanta menos.
static func create_final(which: Type, corner: Vector2, toughness := 1.0, level := 1) -> Boss:
	var health := GameConfig.BOSS_REPEAT_HEALTH * GameConfig.FINAL_BOSS_HEALTH * toughness * level_factor(GameConfig.FINAL_WAVE, level)
	var boss := of_type(which, corner, Vector3(health, 1.0, GameConfig.BOSS_REPEAT_DAMAGE))
	boss.rank = 2
	return boss


## Cuánto más aguanta por el nivel del personaje, comparado con el que se espera en esa oleada.
static func level_factor(wave: int, level: int) -> float:
	var extra := level - GameConfig.BOSS_LEVEL_BASE - GameConfig.BOSS_LEVEL_PER_WAVE * wave
	return clampf(1.0 + extra * GameConfig.BOSS_LEVEL_HEALTH, 1.0, GameConfig.BOSS_LEVEL_HEALTH_MAX)


## El nombre con la cuenta de las veces que volvió: APLASTADOR II.
func title() -> String:
	return str(NAMES[type]).to_upper() + RANKS[mini(rank, RANKS.size() - 1)]


## Lo que cada jefe agrega en la red para que los invitados vean venir sus ataques.
func write_state(packet: Packet) -> void:
	packet.add_byte(rank)


func read_state(packet: Packet) -> void:
	rank = packet.read_byte()


func take_damage(amount: float) -> void:
	if _guard > 0.0:
		return
	# Desde la segunda visita un golpe enorme no se saltea la furia
	if rank > 0 and not enraged and not mirrored:
		amount = minf(amount, (health - max_health * GameConfig.BOSS_FURY_HEALTH * 0.99) / weakness)
	super(amount)
	if alive and not enraged and not mirrored and health <= max_health * GameConfig.BOSS_FURY_HEALTH:
		_enrage()


func _enrage() -> void:
	enraged = true
	_raise_guard()
	_base_speed *= GameConfig.BOSS_FURY_SPEED
	_refresh_speed()
	help_called.emit(GameConfig.BOSS_FURY_HELP)
	if effects != null:
		effects.roar(position)


## Les pega a las camionetas que estén en ese círculo, menos a las que estén más cerca que `inner`. Devuelve si alcanzó a alguna.
func _strike(amount: float, center: Vector2, radius: float, inner := 0.0) -> bool:
	var hit := false
	for player in players:
		var distance := center.distance_to(player.position)
		if player.alive and distance <= radius and distance >= inner:
			player.damage(boosted(amount * _strength), NAMES[type])
			hit = true
	return hit


## Se enfureció en la computadora del anfitrión.
func mirror_fury() -> void:
	enraged = true
	_raise_guard()
	if effects != null:
		effects.roar(position)


## Círculo rojo que avisa dónde va a caer un golpe; `progress` va de 0 a 1.
func _draw_warning(item: CanvasItem, center: Vector2, radius: float, progress: float) -> void:
	DrawUtil.disc(item, center, radius, Color(WARNING, 0.16))
	DrawUtil.disc(item, center, radius * clampf(progress, 0.0, 1.0), Color(WARNING, 0.22))


func is_guarded() -> bool:
	return _guard > 0.0


func _raise_guard() -> void:
	if rank > 0:
		_guard = GameConfig.BOSS_FURY_GUARD


## Descanso entre ataques: cada vez que vuelve, más corto.
func _pause(seconds: float) -> float:
	return seconds * maxf(GameConfig.BOSS_RANK_HASTE_MIN, 1.0 - rank * GameConfig.BOSS_RANK_HASTE)


func _cool_down(delta: float) -> void:
	super(delta)
	_step_base(delta)


func follow(delta: float, target: Vector2, blend: float) -> void:
	super(delta, target, blend)
	_step_base(delta)


func _step_base(delta: float) -> void:
	_guard = maxf(0.0, _guard - delta)
	for i in range(blasts.size() - 1, -1, -1):
		var blast := blasts[i]
		blast.fuse -= delta
		if blast.kind == Blast.Kind.SPORE and blast.fuse > GameConfig.INFECTOR_SPORE_LOCK:
			var target := Player.closest(prey, blast.position)
			if target != null:
				blast.position = blast.position.move_toward(target.position, GameConfig.INFECTOR_SPORE_SPEED * delta)
		if blast.fuse <= 0.0:
			_burst(blast)
			blasts.remove_at(i)


## Marca un lugar que revienta cuando se le termina la mecha.
func set_blast(kind: Blast.Kind, center: Vector2, fuse: float) -> void:
	add_blast(kind, center, fuse)
	blast_set.emit(kind, center, fuse)


func add_blast(kind: Blast.Kind, center: Vector2, fuse: float) -> void:
	var blast := Blast.new()
	blast.kind = kind
	blast.position = center
	blast.fuse = fuse
	blast.total = maxf(fuse, 0.01)
	match kind:
		Blast.Kind.RING:
			blast.inner = GameConfig.BRUISER_EARTHQUAKE_RADIUS
			blast.radius = blast.inner * GameConfig.BRUISER_RING_FACTOR
		Blast.Kind.CRACK:
			blast.radius = GameConfig.BRUISER_CRACK_RADIUS
		Blast.Kind.CLAW:
			blast.radius = GameConfig.STALKER_CLAW_RADIUS
		Blast.Kind.SHADOW:
			blast.radius = GameConfig.STALKER_SHADOW_RADIUS
		Blast.Kind.SPORE:
			blast.radius = GameConfig.INFECTOR_SPORE_RADIUS
	blasts.append(blast)


func _burst(blast: Blast) -> void:
	_strike(_blast_damage(blast.kind), blast.position, blast.radius, blast.inner)
	if effects == null:
		return
	match blast.kind:
		Blast.Kind.RING:
			effects.ground_ring(blast.position, blast.inner, blast.radius)
		Blast.Kind.SPORE:
			effects.toxic_splash(blast.position, blast.radius)
		_:
			effects.ground_burst(blast.position, blast.radius)


static func _blast_damage(kind: Blast.Kind) -> float:
	match kind:
		Blast.Kind.RING:
			return GameConfig.BRUISER_RING_DAMAGE
		Blast.Kind.CRACK:
			return GameConfig.BRUISER_CRACK_DAMAGE
		Blast.Kind.CLAW:
			return GameConfig.STALKER_CLAW_DAMAGE
		Blast.Kind.SHADOW:
			return GameConfig.STALKER_SHADOW_DAMAGE
	return GameConfig.INFECTOR_SPORE_DAMAGE


## Los avisos de lo que está por reventar.
func draw_ground(item: CanvasItem) -> void:
	for blast in blasts:
		var progress := 1.0 - blast.fuse / blast.total
		if blast.kind == Blast.Kind.RING:
			_draw_ring_warning(item, blast, progress)
		else:
			_draw_warning(item, blast.position, blast.radius, progress)


func _draw_ring_warning(item: CanvasItem, blast: Blast, progress: float) -> void:
	var width := blast.radius - blast.inner
	item.draw_arc(blast.position, blast.inner + width / 2.0, 0.0, TAU, 56, Color(WARNING, 0.18), width)
	var filled := width * clampf(progress, 0.01, 1.0)
	item.draw_arc(blast.position, blast.inner + filled / 2.0, 0.0, TAU, 56, Color(WARNING, 0.24), filled)


## Mientras no recibe daño lo envuelve un resplandor que late.
func _draw_guard() -> void:
	if _guard <= 0.0:
		return
	var pulse := 0.5 + 0.5 * sin(_guard * 22.0)
	var fade := minf(1.0, _guard / 0.3)
	DrawUtil.disc(self, Vector2.ZERO, size * 1.15, Color(GUARD_COLOR, (0.16 + 0.1 * pulse) * fade))
	draw_arc(Vector2.ZERO, size * 1.15, 0.0, TAU, 40, Color(GUARD_COLOR, (0.65 + 0.35 * pulse) * fade), 4.0)
