class_name Boss
extends Enemy
## Base de los jefes: a la mitad de la vida se enfurecen, con el último cuarto se transforman y estrenan un ataque que no
## tenían, y cada vez que vuelven son más fuertes y traen otros nuevos.
##
## El último ataque depende solo de dónde y hacia dónde empezó, y del reloj `special_time`: con eso cada invitado lo ve igual.
## Lo que cae o revienta con demora en un lugar es un `Blast`: avisa en el piso y después pega. Lo que sale para un lado
## (grietas, autos, chatarra) es una tanda: con el lugar, el ángulo y un número, cada computadora hace la misma cuenta.

## Pide zombis que lleguen desde los bordes.
signal help_called(count: int)
## Pide zombis de su misma clase.
signal kin_called(count: int)
## Marcó un lugar que va a reventar: la misma cuenta la sigue cada invitado.
signal blast_set(kind: Blast.Kind, center: Vector2, fuse: float)
## Largó algo desde ahí y para ese lado; cada jefe sabe qué quiere decir `pattern`, que viaja en un byte.
signal volley_thrown(center: Vector2, angle: float, pattern: int)
## Dejó algo suyo clavado en el piso: una torreta o un capullo, con esa vida.
signal built(kind: Type, place: Vector2, toughness: float)
## Empezó su último ataque.
signal special_started(center: Vector2, angle: float, kind: int)

class Blast:
	enum Kind { CRACK, CLAW, SHADOW, SPORE, SHEET, TURRET, COCOON }
	var kind := Kind.CRACK
	var position: Vector2
	## Desde dónde lo tiró.
	var from: Vector2
	var radius := 0.0
	var fuse := 0.0
	var total := 1.0

const WARNING := Color(1.0, 0.16, 0.08)
const FURY := Color(1.35, 0.95, 0.86)
const GUARD_COLOR := Color(1.0, 0.75, 0.3)
## Cómo se llama cada vez que vuelve.
const RANKS: Array[String] = ["", " II", " III", " IV", " V", " VI", " VII", " VIII", " IX", " X"]
## Cómo se llama cada uno transformado, y qué hay que hacer para esquivarlo.
const LAST_NAMES := {
	Type.BOSS_BRUISER: "DESATADO",
	Type.BOSS_STALKER: "DIVIDIDO",
	Type.BOSS_INFECTOR: "DESBORDADO",
	Type.BOSS_SCRAPPER: "IMANTADO",
}
const LAST_HINTS := {
	Type.BOSS_BRUISER: "Rebota en los bordes: salí de la franja antes de que pase",
	Type.BOSS_STALKER: "Pega uno solo: salí de la franja que se pone roja",
	Type.BOSS_INFECTOR: "Pasá por los huecos del ácido",
	Type.BOSS_SCRAPPER: "Te atrae y revienta: escapá del círculo",
}
## Se suma al rango cuando viaja: ya se transformó.
const LAST_FLAG := 128
const NO_MARKS: Array[float] = []
## Cada cuánto larga una chispa transformado (segundos).
const LAST_EMBER := 0.05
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
## Ya se transformó: le queda menos de un cuarto de la vida.
var unleashed := false
## Segundos desde que empezó el último ataque; negativo si no lo está haciendo. Y dónde y hacia dónde empezó.
var special_time := -1.0
var special_center := Vector2.ZERO
var special_angle := 0.0
## Cuál es, para el que tiene varios: viaja en un byte y cada jefe sabe qué quiere decir.
var special_kind := 0
## Cuánto oscurece todo, de 0 a 1.
var gloom := 0.0
## Cuántas veces volvió ya: 0 la primera. Cada una suma ataques.
var rank := 0
## Las camionetas de la partida: un ataque en área les pega a todas las que alcanza. En un invitado está vacía.
var players: Array[Player] = []
## Las mismas, también en un invitado: hacia ellas va lo que persigue.
var prey: Array[Player] = []
## Los zombis que hay en el mapa: a ellos también los aplasta lo que él tira. En un invitado está vacía.
var allies: Array[Enemy] = []
var blasts: Array[Blast] = []
## Cuánto multiplica el daño de todos sus ataques.
var _strength := 1.0
## Recién enfurecido no recibe daño: cuánto le queda.
var _guard := 0.0
## Cómo se ve transformado: el color del cuerpo y el del resplandor, y cuánto creció.
var _last_skin := Color.WHITE
var _aura := Color.WHITE
var _growth := 1.0
var _aura_time := 0.0
var _ember_wait := 0.0
var _special_wait := 0.0
## Lo que dibuja por encima de las camionetas: ver `_open_air`.
var _air: Node2D
## De cada camioneta, cuánto falta para que `_graze` la pueda volver a alcanzar.
var _graze_waits := PackedFloat32Array()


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
		Type.BOSS_NIGHT_GUARD:
			return NightGuard.new(corner, scales)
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


## Cuánto más aguanta por el nivel del personaje, comparado con el que se espera en esa oleada.
static func level_factor(wave: int, level: int) -> float:
	var extra := level - GameConfig.BOSS_LEVEL_BASE - GameConfig.BOSS_LEVEL_PER_WAVE * wave \
			- GameConfig.BOSS_LEVEL_LATE * maxi(0, wave - GameConfig.XP_LATE_WAVE + 1)
	return clampf(1.0 + extra * GameConfig.BOSS_LEVEL_HEALTH, 1.0, GameConfig.BOSS_LEVEL_HEALTH_MAX)


## El nombre con la cuenta de las veces que volvió: APLASTADOR II. Transformado, APLASTADOR DESATADO.
func title() -> String:
	if unleashed:
		return "%s %s" % [str(NAMES[type]).to_upper(), LAST_NAMES[type]]
	return str(NAMES[type]).to_upper() + RANKS[mini(rank, RANKS.size() - 1)]


## En qué parte de la pelea está: cada vez que cambia lo dice un cartel. Cero si todavía no hay nada que avisar.
func stage() -> int:
	return int(unleashed)


## Lo que dice ese cartel, y abajo qué hay que hacer.
func stage_title() -> String:
	return title()


func stage_hint() -> String:
	return LAST_HINTS[type]


## Con qué parte de la vida cambia: lo marca su barra.
func stage_marks() -> Array[float]:
	return NO_MARKS


## Lo que hay que hacer ahora mismo, para mostrar debajo de su barra. Vacío: nada en especial.
func order() -> String:
	return ""


## Adónde tiene que ir una camioneta que está en `point`, o INF si alcanza con esquivar.
func goal_for(_point: Vector2) -> Vector2:
	return Vector2.INF


## Lo que cada jefe agrega en la red para que los invitados vean venir sus ataques.
func write_state(packet: Packet) -> void:
	packet.add_byte(rank | (LAST_FLAG if unleashed else 0))


func read_state(packet: Packet) -> void:
	var header := packet.read_byte()
	rank = header & ~LAST_FLAG
	if header & LAST_FLAG and not unleashed and not packet.broken:
		_transform()


func take_damage(amount: float) -> void:
	if _guard > 0.0:
		return
	# Un golpe enorme no se saltea ninguna fase
	var next := _next_health()
	if next > 0.0 and not mirrored:
		amount = minf(amount, (health - max_health * next * 0.99) / weakness)
	super(amount)
	if alive and not mirrored:
		_check_stage()


## Con qué parte de la vida cambia la próxima vez, o cero si ya se lo puede matar.
func _next_health() -> float:
	if unleashed:
		return 0.0
	return GameConfig.BOSS_LAST_HEALTH if enraged else GameConfig.BOSS_FURY_HEALTH


## Recibió un golpe: se fija si le toca cambiar.
func _check_stage() -> void:
	if not enraged:
		if health <= max_health * GameConfig.BOSS_FURY_HEALTH:
			_enrage()
	elif not unleashed and health <= max_health * GameConfig.BOSS_LAST_HEALTH:
		_unleash()


func _enrage() -> void:
	enraged = true
	_raise_guard()
	_base_speed *= GameConfig.BOSS_FURY_SPEED
	_refresh_speed()
	help_called.emit(GameConfig.BOSS_FURY_HELP)
	if effects != null:
		effects.roar(position)


## Deja lo que estaba haciendo y se transforma. Apenas termina, estrena su último ataque.
func _unleash() -> void:
	_transform()


## Lo que se ve de la transformación, también en un invitado.
func _transform() -> void:
	unleashed = true
	_guard = GameConfig.BOSS_LAST_GUARD
	if effects != null:
		effects.roar(position)
		effects.elite_death(position, size, _aura)


## Con él cae lo que dejó clavado en el piso.
func _die() -> void:
	super()
	special_time = -1.0
	for ally in allies:
		if ally.is_rooted:
			ally.alive = false


## Se está transformando o haciendo su último ataque: no camina ni hace otra cosa.
func is_busy() -> bool:
	return special_time >= 0.0 or (unleashed and _guard > 0.0)


## Ya puede volver a hacer su último ataque.
func _is_special_due() -> bool:
	return unleashed and _special_wait <= 0.0


func _start_special(center: Vector2, angle: float, kind := 0) -> void:
	# Redondeado como viaja: así todos sacan exactamente las mismas cuentas
	angle = Packet.rounded_angle(angle)
	special_kind = kind
	begin_special(center, angle)
	special_started.emit(center, angle, kind)


## `late` es cuánto hace que empezó, si la noticia tardó en llegar.
func begin_special(center: Vector2, angle: float, late := 0.0) -> void:
	special_center = center
	special_angle = angle
	special_time = late
	_graze_waits.resize(players.size())
	_graze_waits.fill(0.0)


## Cuánto dura entero, con el aviso.
func special_length() -> float:
	return 0.0


## Lo hace avanzar un cuadro. En un invitado `players` está vacía, así que no lastima a nadie.
func _step_special(_delta: float) -> void:
	pass


## Si su último ataque avisa que va a pegar en `point` dentro de `ahead` segundos, con `margin` píxeles de más.
## Con esto lastiman los que barren una zona, y con esto los ven venir los conductores del simulador.
func threatens(_point: Vector2, _ahead := 0.0, _margin := 0.0) -> bool:
	return false


func _end_special() -> void:
	_special_wait = _pause(GameConfig.BOSS_LAST_COOLDOWN)


## Un golpe de algo que sigue ahí: a la misma camioneta la vuelve a alcanzar recién después de `wait` segundos.
func _graze(index: int, amount: float, wait: float) -> void:
	while _graze_waits.size() <= index:
		_graze_waits.append(0.0)
	if _graze_waits[index] <= 0.0:
		_graze_waits[index] = wait
		players[index].damage(boosted(amount * _strength), NAMES[type])


## Distancia de `point` al tramo que va de `from` a `to`.
static func distance_to_line(point: Vector2, from: Vector2, to: Vector2) -> float:
	var way := to - from
	var along := clampf((point - from).dot(way) / maxf(way.length_squared(), 1.0), 0.0, 1.0)
	return point.distance_to(from + way * along)


## Les pega a las camionetas que estén en ese círculo. Devuelve si alcanzó a alguna.
func _strike(amount: float, center: Vector2, radius: float) -> bool:
	var hit := false
	for player in players:
		if player.alive and center.distance_to(player.position) <= radius:
			player.damage(boosted(amount * _strength), NAMES[type])
			hit = true
	return hit


## Aplasta a los zombis de ese círculo: los comunes no la cuentan y los mini jefes pierden una parte.
func _crush(center: Vector2, radius: float) -> void:
	for ally in allies:
		if ally.alive and not ally.is_boss and not ally.is_rooted and not ally.airborne and center.distance_squared_to(ally.position) < radius * radius:
			ally.take_damage(ally.max_health * (GameConfig.BOSS_CRUSH_ELITE if ally.is_elite else 1.5))


## Para los que tienen algo que vuela o que se les pega encima a las camionetas: lo pinta `_draw_air`, arriba de todo.
func _open_air() -> void:
	_air = Node2D.new()
	_air.z_index = 1
	_air.draw.connect(func() -> void: _draw_air(_air))
	draw.connect(_air.queue_redraw)
	add_child(_air)


## Igual que `_draw`, con el centro en él.
func _draw_air(_item: CanvasItem) -> void:
	pass


## La camioneta en pie a la que le toca en la vuelta número `turn`: así reparte sus ataques entre todas. Null si no hay.
func _prey_for(turn: int) -> Player:
	var standing := _count_prey()
	if standing == 0:
		return null
	turn = posmod(turn, standing)
	for player in prey:
		if player.alive:
			if turn == 0:
				return player
			turn -= 1
	return null


func _count_prey() -> int:
	var count := 0
	for player in prey:
		count += int(player.alive)
	return count


## Larga algo para ese lado, en todas las computadoras.
func _send_volley(center: Vector2, angle: float, pattern: int) -> void:
	# Redondeado como viaja: así todos sacan exactamente las mismas cuentas
	center = Packet.rounded_point(center)
	angle = Packet.rounded_angle(angle)
	add_volley(center, angle, pattern)
	volley_thrown.emit(center, angle, pattern)


## `late` es cuánto hace que salió, si la noticia tardó en llegar.
func add_volley(_center: Vector2, _angle: float, _pattern: int, _late := 0.0) -> void:
	pass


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
	if unleashed:
		_step_last(delta)
	_advance_special(delta)
	for i in range(blasts.size() - 1, -1, -1):
		var blast := blasts[i]
		blast.fuse -= delta
		if blast.fuse <= 0.0:
			_burst(blast)
			blasts.remove_at(i)


func _step_last(delta: float) -> void:
	_growth = minf(GameConfig.BOSS_LAST_SIZE, _growth + delta * (GameConfig.BOSS_LAST_SIZE - 1.0) / GameConfig.BOSS_LAST_GUARD)
	_special_wait -= delta
	_aura_time += delta
	_ember_wait -= delta
	if _ember_wait <= 0.0:
		_ember_wait = LAST_EMBER
		if effects != null and alive and view.has_point(position):
			effects.ember(position, size, _aura)


func _advance_special(delta: float) -> void:
	for i in _graze_waits.size():
		_graze_waits[i] -= delta
	if special_time < 0.0 or not alive:
		return
	special_time += delta
	_step_special(delta)
	if special_time >= special_length():
		special_time = -1.0
		_end_special()


## Marca un lugar que revienta cuando se le termina la mecha.
func set_blast(kind: Blast.Kind, center: Vector2, fuse: float) -> void:
	add_blast(kind, center, fuse)
	blast_set.emit(kind, center, fuse)


func add_blast(kind: Blast.Kind, center: Vector2, fuse: float) -> void:
	var blast := Blast.new()
	blast.kind = kind
	blast.position = center
	blast.from = position
	blast.fuse = fuse
	blast.total = maxf(fuse, 0.01)
	match kind:
		Blast.Kind.CRACK:
			blast.radius = GameConfig.BRUISER_CRACK_RADIUS
		Blast.Kind.CLAW:
			blast.radius = GameConfig.STALKER_CLAW_RADIUS
		Blast.Kind.SHADOW:
			blast.radius = GameConfig.STALKER_SHADOW_RADIUS
		Blast.Kind.SPORE:
			blast.radius = GameConfig.INFECTOR_SPORE_RADIUS
		Blast.Kind.SHEET:
			blast.radius = GameConfig.SCRAPPER_DROP_RADIUS
		Blast.Kind.TURRET:
			blast.radius = GameConfig.SCRAPPER_TURRET_REACH
		Blast.Kind.COCOON:
			blast.radius = GameConfig.INFECTOR_COCOON_REACH
	blasts.append(blast)


func _burst(blast: Blast) -> void:
	_strike(_blast_damage(blast.kind), blast.position, blast.radius)
	if effects != null:
		_show_burst(blast)


## Cómo revienta: cada jefe a su manera.
func _show_burst(blast: Blast) -> void:
	effects.ground_burst(blast.position, blast.radius)


static func _blast_damage(kind: Blast.Kind) -> float:
	match kind:
		Blast.Kind.CRACK:
			return GameConfig.BRUISER_CRACK_DAMAGE
		Blast.Kind.CLAW:
			return GameConfig.STALKER_CLAW_DAMAGE
		Blast.Kind.SHADOW:
			return GameConfig.STALKER_SHADOW_DAMAGE
		Blast.Kind.SHEET, Blast.Kind.TURRET:
			return GameConfig.SCRAPPER_DROP_DAMAGE
		Blast.Kind.COCOON:
			return GameConfig.INFECTOR_COCOON_DAMAGE
	return GameConfig.INFECTOR_SPORE_DAMAGE


## Los avisos de lo que está por reventar.
func draw_ground(item: CanvasItem) -> void:
	for blast in blasts:
		_draw_blast(item, blast, clampf(1.0 - blast.fuse / blast.total, 0.0, 1.0))


## El aviso de algo que va a caer o reventar: cada jefe tiene su forma y su color.
func _draw_blast(item: CanvasItem, blast: Blast, progress: float) -> void:
	_draw_warning(item, blast.position, blast.radius, progress)


## Un trazo de `width` píxeles de ancho. No repone el dibujo a su lugar.
static func _stroke(item: CanvasItem, from: Vector2, to: Vector2, width: float, color: Color) -> void:
	item.draw_set_transform(from, from.angle_to_point(to))
	DrawUtil.rect(item, Rect2(0, -width / 2.0, from.distance_to(to), width), color)


## Una franja por la que va a pasar algo, que se llena hasta que sale.
func _draw_lane(item: CanvasItem, from: Vector2, to: Vector2, half: float, progress: float, color := WARNING) -> void:
	var way := to - from
	var lane := Rect2(0, -half, way.length(), half * 2.0)
	item.draw_set_transform(from, way.angle())
	DrawUtil.rect(item, lane, Color(color, 0.17 * color.a))
	lane.size.x *= clampf(progress, 0.0, 1.0)
	DrawUtil.rect(item, lane, Color(color, 0.23 * color.a))
	item.draw_set_transform(Vector2.ZERO)


## Una flecha en el piso: para ese lado va algo. No repone el dibujo a su lugar.
static func _draw_chevron(item: CanvasItem, tip: Vector2, angle: float, length: float, color: Color) -> void:
	for side: float in [-0.75, 0.75]:
		item.draw_set_transform(tip, angle + PI + side)
		DrawUtil.rect(item, Rect2(-2.0, -length * 0.12, length, length * 0.24), color)


## De qué color va el cuerpo: transformado tiene uno propio, y mientras cambia titila en blanco.
func _body_color(usual := Color.WHITE) -> Color:
	if not unleashed:
		return FURY if enraged and usual == Color.WHITE else usual
	if _guard > 0.0:
		return _last_skin.lerp(Color(2.4, 2.4, 2.4), 0.5 + 0.5 * sin(_guard * 30.0))
	return _last_skin


## Con esto puesto, lo que se dibuja crece desde los pies. `squash` lo aplasta o lo estira.
func _transform_body(offset := Vector2.ZERO, squash := Vector2.ONE) -> void:
	if unleashed and _guard > 0.0:
		offset += Vector2(sin(_guard * 71.0), cos(_guard * 53.0)) * 4.0
	draw_set_transform(offset + Vector2(0, figure.feet * (1.0 - squash.y * _growth)), 0.0, squash * _growth)


## Altura de la cabeza, contando lo que creció.
func _head() -> float:
	return figure.feet + (figure.head - figure.feet) * _growth


## Transformado: un charco de luz a los pies, con puntas que giran.
func _draw_aura() -> void:
	if not unleashed:
		return
	var pulse := 0.5 + 0.5 * sin(_aura_time * 5.0)
	var center := Vector2(0, figure.feet)
	for i in 3:
		var side := size * (0.8 + i * 0.28 + pulse * 0.08) * _growth
		DrawUtil.oval(self, Rect2(center - Vector2(side, side * 0.6), Vector2(side, side * 0.6) * 2.0), Color(_aura, 0.3 - i * 0.07))
	for i in 10:
		var way := Vector2.from_angle(_aura_time * 1.6 + i * TAU / 10.0) * Vector2(1.0, 0.6)
		DrawUtil.disc(self, center + way * size * (1.12 + 0.1 * sin(_aura_time * 7.0 + i * 2.0)) * _growth, 4.5, Color(_aura.lightened(0.35), 0.9))


## Mientras no recibe daño lo envuelve un resplandor que late.
func _draw_guard() -> void:
	if _guard <= 0.0:
		return
	var pulse := 0.5 + 0.5 * sin(_guard * 22.0)
	var fade := minf(1.0, _guard / 0.3)
	DrawUtil.disc(self, Vector2.ZERO, size * 1.15, Color(GUARD_COLOR, (0.16 + 0.1 * pulse) * fade))
	draw_arc(Vector2.ZERO, size * 1.15, 0.0, TAU, 40, Color(GUARD_COLOR, (0.65 + 0.35 * pulse) * fade), 4.0)
