class_name GameSync
extends RefCounted
## Mantiene igual la partida en todas las computadoras. Hay uno para el anfitrión y otro para los invitados.

## Lo que avisa el anfitrión y no se puede perder, en orden.
enum Event { ITEM_ADDED, ORB_ADDED, TAKEN, ACID_SPAT, ACID_LANDED, BOMB, CHOOSE, PICKED, RESUME, LEFT, OVER, LEAPT, MISSION_STARTED, MISSION_FINISHED, VOLLEY,
		EVENT_STARTED, NIGHT, STRIKE, BLAST, WON, SPECIAL, SUMMONED, ELITE_WARNED, PRIZE, RELIC, TOMBS_OPENED, CURSED }
## Qué le pasa a cada zombi. La vida viaja solo si está lastimado, y de qué tipo es, solo con TOLD.
enum Flag { CHILLED = 1, BURNING = 2, DYING = 4, WOUNDED = 8, TOLD = 16 }
const FLAG_BITS := 5
## El tipo ocupa cinco bits; los otros tres dicen si es un mini jefe, si es la versión distinta y si lo trajo una invocadora.
enum Look { ELITE = 32, VARIANT = 64, SUMMONED = 128 }
const LOOK_BITS := 8
const TYPE_MASK := 31
## Lo mismo para las camionetas, en los que sobran del lugar. REACTION cambia cada vez que esquiva o le salta la coraza.
## Con EXTRAS vienen también el combustible y cuánto falta para levantarla.
enum TruckFlag { ALIVE = 4, MOVING = 8, SHIELD = 16, GRACE = 32, REACTION = 64, EXTRAS = 128 }

## Hasta cuánto se adivina dónde está algo cuando no llegan noticias, en segundos.
const MAX_GUESS := 0.45
## Los zombis que un invitado no ve se reparten en tantos grupos (según el resto de su número) y en cada foto va uno solo.
const GROUPS := 4
## En las fotos que solo traen camionetas, y en las que traen los números del tablero.
const TRUCKS_ONLY := 1
const WITH_BOARD := 2
## En las que repiten los avisos de recién, para el que pierde mensajes.
const WITH_EVENTS := 4
## Con más zombis que estos, los números de los vivos viajan como una lista de sí o no: 32 bytes para todos.
const MAX_LISTED := 32
const ALIVE_MASK_BYTES := 32
## Lo que se ve y un poco más: ahí adentro el lugar de un zombi se mide desde la esquina de la pantalla del invitado y
## ocupa menos, con el mismo detalle.
const SCREEN_MARGIN := 110.0
const SCREEN_BITS := 10
const SCREEN_STEPS := 1023.0
const SCREEN_SIZE := Game.VIEW_SIZE + Vector2(SCREEN_MARGIN, SCREEN_MARGIN) * 2.0

## Qué parte de la demora habitual se actualiza con cada mensaje, y cuándo la diferencia es tanta que se empieza de nuevo
## (la partida estuvo frenada).
const LAG_BLEND := 0.08
const LAG_JUMP := 250.0
## Lo que falta del reloj de 16 bits hasta dar la vuelta.
const CLOCK_TURN := 65536.0

var game: Game
var session: CoopSession

## Qué partida es: en una revancha, la anterior sigue viva hasta que baja el telón y no puede mezclarse.
var _round := 0


func _init(game_: Game, session_: CoopSession) -> void:
	game = game_
	session = session_
	_round = session.round_number


## Corre en todos los cuadros, aunque la partida esté frenada.
func process(_delta: float) -> void:
	pass


func receive(_from: int, _type: CoopSession.Message, _packet: Packet) -> void:
	pass


## Se abrió la elección de una mejora para los lugares de `_choosers`: a los demás no les queda nada por conseguir.
func on_choice_opened(_level: int, _choosers: Array[int]) -> void:
	pass


## La camioneta de ese lugar cobró un premio sin elegir.
func on_prize_given(_slot: int, _prize: UpgradeOption) -> void:
	pass


## La camioneta de ese lugar eligió su mejora.
func on_picked(_slot: int, _option: UpgradeOption) -> void:
	pass


## Ya eligieron todos.
func on_resumed() -> void:
	pass


## Los mensajes no tardan todos lo mismo. Compara la hora en que salió uno con la hora en que llegó y devuelve
## cuántos segundos más viejo que lo habitual es: sin esto, el que se demora hace saltar lo que muestra.
## `usual` es la diferencia habitual entre los dos relojes, y queda en `lags[slot]`.
func _lateness(lags: PackedFloat32Array, slot: int, sent: int, now: float) -> float:
	var gap := fposmod(now * 1000.0 - sent, CLOCK_TURN)
	var off := wrapf(gap - lags[slot], -CLOCK_TURN / 2.0, CLOCK_TURN / 2.0)
	if lags[slot] < 0.0 or absf(off) > LAG_JUMP:
		lags[slot] = gap
		return 0.0
	lags[slot] = fposmod(lags[slot] + off * LAG_BLEND, CLOCK_TURN)
	return off / 1000.0


## La esquina de lo que ve la camioneta que está en `point`, con el margen.
static func screen_corner(point: Vector2) -> Vector2:
	return Game.camera_for(point) - Vector2(SCREEN_MARGIN, SCREEN_MARGIN)


func _message(type: CoopSession.Message) -> Packet:
	var packet := Packet.new()
	packet.add_byte(type)
	packet.add_byte(_round)
	return packet


## La mejora que viaja como dos bytes, o null si no existe.
static func read_option(packet: Packet) -> UpgradeOption:
	var type := packet.read_byte()
	var weapon := packet.read_byte()
	if packet.broken or type >= UpgradeOption.Type.size() or weapon >= Weapon.Type.size():
		return null
	return UpgradeOption.new(type as UpgradeOption.Type, "", "", weapon as Weapon.Type)


## Hacia dónde manejan, en un byte: -1, 0 o 1 en cada eje.
static func pack_direction(direction: Vector2) -> int:
	return (signi(roundi(direction.x)) + 1) * 3 + signi(roundi(direction.y)) + 1


static func unpack_direction(value: int) -> Vector2:
	return Vector2(clampi(value / 3, 0, 2) - 1, value % 3 - 1)
