class_name SummonerZombie
extends Witch
## La invocadora: cada unos segundos abre unas tumbas en el piso, cerca de la camioneta, y de ahí salen crías débiles.
##
## Un círculo verde se carga a su alrededor. Cuando está listo y hay lugar para más, las tumbas se abren y un rayo la une con
## ellas; un momento después salen todas juntas. Si la matan antes, no sale ninguna. Al morir se deshacen todas sus crías.
##
## La mayor (`is_variant`, ver `mutate`) es más grande y dorada: abre sus tumbas al lado de ella, y trae de a dos zombis con
## escudo o escupidores. Mientras vive los protege una coraza dorada; al morir se les rompe y quedan atontados.

## Abrió las tumbas alrededor de `center`.
signal tombs_opened(summoner: SummonerZombie, center: Vector2)
## Es la hora: salen `count`.
signal brood_called(summoner: SummonerZombie, count: int)

const VENOM := Color(0.62, 1.0, 0.25)
const SKIN := Color(0.62, 1.35, 0.42)
## Lo mismo en la mayor.
const GOLD := Color(1.0, 0.7, 0.16)
const GREAT_SKIN := Color(1.6, 1.85, 0.35)
## El verde de las crías.
const CUB_SKIN := Color(0.85, 1.9, 0.6)
const STONE := Color(0.5, 0.52, 0.48)
const STONE_EDGE := Color(0.08, 0.09, 0.07)
## Ya cargada y sin lugar para más, cada cuánto vuelve a contar las que tiene (segundos).
const RECOUNT_TIME := 0.25
const MOTE_TIME := 0.2
## Cuánto mide el círculo, comparado con la distancia a la que se abren las tumbas.
const CIRCLE := 1.45

## Vida, velocidad y daño de las crías.
var brood_scales := Vector3.ONE
## Cuántas trae cada tanda, cuántas puede tener vivas, cada cuánto y a qué distancia del centro nacen.
var brood := GameConfig.SUMMONER_BROOD
var max_brood := GameConfig.SUMMONER_MAX_BROOD
var charge_time := GameConfig.SUMMONER_TIME
var reach := GameConfig.SUMMONER_RADIUS
var color := VENOM
## El centro de las tumbas, si están abiertas.
var tombs := Vector2.ZERO
var is_open := false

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
	if _charge < _charge_limit():
		return
	_recount -= delta
	if _recount > 0.0:
		return
	_recount = RECOUNT_TIME
	var room := max_brood - _count_brood()
	if room <= 0:
		return
	if is_open:
		brood_called.emit(self, mini(room, brood))
	else:
		open_tombs(_choose_place(player_position))
		tombs_opened.emit(self, tombs)


## Hasta dónde carga: se frena antes de abrir las tumbas, y no sigue hasta que haya lugar para más.
func _charge_limit() -> float:
	return charge_time if is_open else charge_time - GameConfig.SUMMONER_WARNING


## Entre ella y la camioneta, cortándole el paso. Las de la mayor, alrededor suyo.
func _choose_place(prey: Vector2) -> Vector2:
	if is_variant:
		return position
	var place := prey + (position - prey).limit_length(GameConfig.SUMMONER_TOMB_GAP)
	place = position + (place - position).limit_length(GameConfig.SUMMONER_TOMB_REACH)
	var margin := Vector2(reach, reach) + _low_limit
	return place.clamp(margin, Arena.size - margin)


## Se abren las tumbas. En un invitado lo avisa el anfitrión, y `late` es lo que tardó el aviso.
func open_tombs(center: Vector2, late := 0.0) -> void:
	tombs = center
	is_open = true
	_charge = charge_time - GameConfig.SUMMONER_WARNING + late
	_recount = 0.0
	if effects != null and view.has_point(center):
		effects.open_tombs(center, reach, brood, color)


## Nació la tanda: empieza a cargar la siguiente. En un invitado lo avisa el anfitrión.
func start_over() -> void:
	_charge = 0.0
	_recount = 0.0
	if is_open and effects != null and view.has_point(tombs):
		effects.summoning(tombs, reach, brood, color)
	is_open = false


## Dónde está cada una de sus tumbas.
func tomb_place(index: int) -> Vector2:
	return tombs + brood_place(index, brood, reach)


## Prepara al que sale de una tumba: las crías son verdes, y los de la mayor llevan su coraza.
static func bring_out(cub: Enemy) -> void:
	cub.emerge()
	if cub.type == Type.FAST:
		cub.skin = CUB_SKIN
		cub.tint = CUB_SKIN
	else:
		cub.ward()


## Se deshacen sus crías; a los de la mayor se les rompe la coraza. En un invitado, que cayeron lo avisa el anfitrión.
func break_spell() -> void:
	_burst(reach * CIRCLE * 1.4, color)
	var id := get_instance_id()
	for enemy in allies:
		if not enemy.alive or not (enemy.is_warded() if is_variant else enemy.summoner == id):
			continue
		if effects != null and view.has_point(enemy.position):
			effects.spell_broken(position, enemy.position, color)
		if is_variant:
			enemy.break_ward()
		else:
			enemy.take_damage(enemy.max_health * 100.0)


## Dónde nace cada una de las `count` de una tanda, medido desde el centro. De a dos salen a los costados.
static func brood_place(index: int, count: int, distance: float) -> Vector2:
	return Vector2.from_angle(index * TAU / count - (PI / 2.0 if count > 2 else 0.0)) * distance


## En un invitado el círculo se carga solo, y la tanda la avisa el anfitrión.
func follow(delta: float, target: Vector2, blend: float) -> void:
	super(delta, target, blend)
	_load(delta)


func _load(delta: float) -> void:
	_time += delta
	_charge = minf(_charge + delta, _charge_limit())
	_mote_timer += delta
	if _mote_timer >= MOTE_TIME:
		_mote_timer = 0.0
		if effects != null and view.has_point(position):
			effects.aura_mote(position, reach, color)


func _count_brood() -> int:
	var count := 0
	var id := get_instance_id()
	for enemy in allies:
		if enemy.summoner == id and enemy.alive:
			count += 1
	return count


## El círculo de invocación gira cada vez más prendido alrededor de ella. Con las tumbas abiertas, un rayo la une con ellas.
func draw_ground(item: CanvasItem) -> void:
	var progress := _charge / charge_time
	var side := reach * CIRCLE * 2.0
	var area := Rect2(-side / 2.0, -side / 2.0, side, side)
	item.draw_set_transform(position, _time * 0.9)
	DrawUtil.sprite(item, Atlas.GAS, area, Color(color, 0.18 + progress * 0.3))
	DrawUtil.sprite(item, Atlas.RUNES, area, Color(color, 0.35 + progress * 0.6))
	if is_variant:
		# Otro círculo adentro, que gira al revés: de lejos se nota que es la mayor
		item.draw_set_transform(position, -_time * 1.3)
		DrawUtil.sprite(item, Atlas.RUNES, Rect2(area.position * 0.6, area.size * 0.6), Color(color, 0.35 + progress * 0.6))
		_draw_wards(item)
	item.draw_set_transform(position)
	DrawUtil.disc(item, Vector2.ZERO, side / 2.0 * progress, Color(color, 0.13))
	if is_open:
		_draw_tombs(item, clampf(1.0 - (charge_time - _charge) / GameConfig.SUMMONER_WARNING, 0.0, 1.0), area)
	item.draw_set_transform(Vector2.ZERO)


## Un rayo hasta el ritual, su círculo, y las tumbas: se abren de golpe y después se van llenando de luz.
func _draw_tombs(item: CanvasItem, progress: float, area: Rect2) -> void:
	_draw_ray(item, tombs, 3.0 + 3.0 * absf(sin(_time * 16.0)))
	item.draw_set_transform(tombs, -_time * 1.4)
	DrawUtil.sprite(item, Atlas.GAS, area, Color(color, 0.25 + progress * 0.3))
	DrawUtil.sprite(item, Atlas.RUNES, area, Color(color, 0.5 + progress * 0.5))
	item.draw_set_transform(Vector2.ZERO)
	var opening := minf(1.0, progress * 5.0) * scale.x
	for i in brood:
		var place := tomb_place(i)
		var half := Vector2(25.0, 15.0) * opening
		DrawUtil.oval(item, Rect2(place - half * 1.35, half * 2.7), Color(color, 0.35 + 0.5 * progress))
		DrawUtil.oval(item, Rect2(place - half, half * 2.0), Color(0.03, 0.04, 0.02, 0.95))
		half *= progress * 0.85
		DrawUtil.oval(item, Rect2(place - half, half * 2.0), Color(color.lightened(0.3 * progress), 0.9))
		_draw_stone(item, place - Vector2(0, 13.0 * opening), opening)


## La lápida, clavada detrás del pozo.
func _draw_stone(item: CanvasItem, foot: Vector2, growth: float) -> void:
	for i in 2:
		var edge := (1.0 - i) * 2.0
		var paint := STONE if i == 1 else STONE_EDGE
		var half := 9.0 * growth + edge
		DrawUtil.disc(item, foot - Vector2(0, 17.0 * growth), half, paint)
		DrawUtil.rect(item, Rect2(foot.x - half, foot.y - 17.0 * growth, half * 2.0, 17.0 * growth + edge), paint)
	DrawUtil.rect(item, Rect2(foot.x - 1.5, foot.y - 21.0 * growth, 3.0, 13.0 * growth), STONE_EDGE)
	DrawUtil.rect(item, Rect2(foot.x - 5.0 * growth, foot.y - 17.5 * growth, 10.0 * growth, 3.0), STONE_EDGE)


## De la mayor sale un hilo de oro hasta cada uno de los que protege.
func _draw_wards(item: CanvasItem) -> void:
	for enemy in allies:
		if enemy.is_warded() and enemy.alive:
			_draw_ray(item, enemy.get_position(), 2.0)


func _draw_ray(item: CanvasItem, to: Vector2, width: float) -> void:
	var gap := to - get_position()
	var length := gap.length()
	item.draw_set_transform(get_position(), gap.angle())
	DrawUtil.rect(item, Rect2(0, -width * 1.8, length, width * 3.6), Color(color, 0.25))
	DrawUtil.rect(item, Rect2(0, -width / 2.0, length, width), Color(color.lightened(0.5), 0.85))
	for i in 3:
		DrawUtil.disc(item, Vector2(length * fposmod(_time * 1.3 + i / 3.0, 1.0), 0), 3.0 + width, Color(color.lightened(0.6), 0.9))
