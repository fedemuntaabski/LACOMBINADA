class_name SummonerZombie
extends Witch
## La invocadora: cada dos segundos llama una tanda de crías débiles alrededor suyo, hasta tener cierta cantidad vivas.
##
## Al morir ella, las que hay quedan, pero no nacen más. Un círculo verde se carga en el piso antes de cada tanda y marca
## dónde va a salir cada una. Si tiene todas las crías vivas, queda cargado hasta que cae alguna.
##
## La mayor (`is_variant`, ver `mutate`) es más grande y dorada, y trae de a dos zombis con escudo o escupidores.

## Terminó de cargar y hay lugar para `count` más.
signal brood_called(summoner: SummonerZombie, count: int)

const VENOM := Color(0.62, 1.0, 0.25)
const SKIN := Color(0.62, 1.35, 0.42)
## Lo mismo en la mayor.
const GOLD := Color(1.0, 0.7, 0.16)
const GREAT_SKIN := Color(1.6, 1.85, 0.35)
## Ya cargada y sin lugar para más, cada cuánto vuelve a contar las que tiene (segundos).
const RECOUNT_TIME := 0.25
const MOTE_TIME := 0.2
## Cuánto mide el círculo, comparado con la distancia a la que nacen.
const CIRCLE := 1.45

## Vida, velocidad y daño de las crías.
var brood_scales := Vector3.ONE
## Cuántas trae cada tanda, cuántas puede tener vivas, cada cuánto y a qué distancia nacen.
var brood := GameConfig.SUMMONER_BROOD
var max_brood := GameConfig.SUMMONER_MAX_BROOD
var charge_time := GameConfig.SUMMONER_TIME
var reach := GameConfig.SUMMONER_RADIUS
var color := VENOM

## Segundos que lleva cargando la tanda.
var _charge := 0.0
var _recount := 0.0
var _time := 0.0
var _mote_timer := 0.0


func _init(corner: Vector2, scales := Vector3.ONE) -> void:
	super()
	type = Type.SUMMONER
	max_health = GameConfig.SUMMONER_HEALTH
	speed = GameConfig.SUMMONER_SPEED
	size = GameConfig.SUMMONER_SIZE
	damage = GameConfig.SUMMONER_DAMAGE
	xp = GameConfig.XP_SUMMONER
	xp_rarity = XPOrb.Rarity.SPECIAL
	figure = Figure.buffer
	skin = SKIN
	tint = SKIN
	blood = Color(0.3, 0.5, 0.05)
	marks_ground = true
	brood_scales = Vector3(scales.x * GameConfig.SUMMONER_BROOD_HEALTH, 1.0, scales.z * GameConfig.SUMMONER_BROOD_DAMAGE)
	_spawn(corner, scales)


## La convierte en la mayor. Se usa apenas nace.
func mutate() -> void:
	is_variant = true
	skin = GREAT_SKIN
	tint = skin
	color = GOLD
	blood = Color(0.5, 0.3, 0.04)
	xp = GameConfig.XP_GREAT_SUMMONER
	xp_rarity = XPOrb.Rarity.UNIQUE
	brood = GameConfig.GREAT_SUMMONER_BROOD
	max_brood = GameConfig.GREAT_SUMMONER_MAX_BROOD
	charge_time = GameConfig.GREAT_SUMMONER_TIME
	reach = GameConfig.GREAT_SUMMONER_RADIUS
	toughen(GameConfig.GREAT_SUMMONER_HEALTH, 1.0)
	_resize(GameConfig.GREAT_SUMMONER_SIZE)


func step(delta: float, player_position: Vector2) -> void:
	if not alive:
		return
	_cool_down(delta)
	_keep_away(delta, player_position)
	_load(delta)
	if _charge < charge_time:
		return
	_recount -= delta
	if _recount <= 0.0:
		_recount = RECOUNT_TIME
		var room := max_brood - _count_brood()
		if room > 0:
			brood_called.emit(self, mini(room, brood))


## Nació la tanda: empieza a cargar la siguiente. En un invitado lo avisa el anfitrión.
func start_over() -> void:
	_charge = 0.0
	_recount = 0.0
	if effects != null and view.has_point(position):
		effects.summoning(position, reach, brood, color)


## Dónde nace cada una de las `count` de una tanda, medido desde ella. De a dos salen a los costados.
static func brood_place(index: int, count: int, distance: float) -> Vector2:
	return Vector2.from_angle(index * TAU / count - (PI / 2.0 if count > 2 else 0.0)) * distance


## En un invitado el círculo se carga solo, y la tanda la avisa el anfitrión.
func follow(delta: float, target: Vector2, blend: float) -> void:
	super(delta, target, blend)
	_load(delta)


func _load(delta: float) -> void:
	_time += delta
	_charge = minf(_charge + delta, charge_time)
	_mote_timer += delta
	if _mote_timer >= MOTE_TIME:
		_mote_timer = 0.0
		if effects != null and view.has_point(position):
			effects.aura_mote(position, reach, color)
		_check_seen()


func _count_brood() -> int:
	var count := 0
	var id := get_instance_id()
	for enemy in allies:
		if enemy.summoner == id and enemy.alive:
			count += 1
	return count


## El círculo de invocación: gira cada vez más prendido, y en cada punta crece la mancha de donde sale una cría.
func draw_ground(item: CanvasItem) -> void:
	var progress := _charge / charge_time
	var side := reach * CIRCLE * 2.0
	var area := Rect2(-side / 2.0, -side / 2.0, side, side)
	item.draw_set_transform(position, _time * 0.9)
	DrawUtil.sprite(item, Atlas.RUNES, area, Color(color, 0.3 + progress * 0.65))
	if is_variant:
		# Otro círculo adentro, que gira al revés: de lejos se nota que es la mayor
		item.draw_set_transform(position, -_time * 1.3)
		DrawUtil.sprite(item, Atlas.RUNES, Rect2(area.position * 0.6, area.size * 0.6), Color(color, 0.35 + progress * 0.6))
	item.draw_set_transform(position)
	DrawUtil.disc(item, Vector2.ZERO, side / 2.0 * progress, Color(color, 0.13))
	var growth := scale.x
	for i in brood:
		var place := brood_place(i, brood, reach)
		var spot := (6.0 + 15.0 * progress) * growth
		DrawUtil.disc(item, place, spot, Color(0.08, 0.08, 0.02, 0.35 + 0.4 * progress))
		DrawUtil.disc(item, place, spot * 0.62, Color(color, 0.25 + 0.65 * progress))
	item.draw_set_transform(Vector2.ZERO)
