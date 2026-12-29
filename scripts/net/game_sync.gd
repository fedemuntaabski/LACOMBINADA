class_name GameSync
extends RefCounted
## Mantiene igual la partida en todas las computadoras. Hay uno para el anfitrión y otro para los invitados.

## Lo que avisa el anfitrión y no se puede perder, en orden.
enum Event { ITEM_ADDED, ORB_ADDED, TAKEN, ACID_SPAT, ACID_LANDED, BOMB, CHOOSE, PICKED, RESUME, LEFT, OVER, LEAPT, MISSION_STARTED, MISSION_FINISHED, VOLLEY,
		EVENT_STARTED, NIGHT, STRIKE, BLAST, WON, HUNT_ENDED, SPECIAL, SUMMONED, ELITE_WARNED }
## Qué le pasa a cada zombi, en los cuatro bits que sobran del tipo. La vida viaja solo si está lastimado.
## VARIANT es el mismo bit que DYING: los que tienen variante mueren en el acto y nunca viajan muriéndose. En una bruja
## quiere decir que es la invocadora, en una bruja mini jefe, que es la invocadora mayor, y en un Aplastador, que es el Sereno.
enum Flag { CHILLED = 16, BURNING = 32, DYING = 64, VARIANT = 64, WOUNDED = 128 }
## Lo mismo para las camionetas, en los que sobran del lugar. REACTION cambia cada vez que esquiva o le salta la coraza.
## Con EXTRAS vienen también el combustible y cuánto falta para levantarla.
enum TruckFlag { ALIVE = 4, MOVING = 8, SHIELD = 16, GRACE = 32, REACTION = 64, EXTRAS = 128 }

## Hasta cuánto se adivina dónde está algo cuando no llegan noticias, en segundos.
const MAX_GUESS := 0.45
## Los zombis lejanos se reparten en tantos grupos (según el resto de su número) y en cada foto va uno solo.
const GROUPS := 4
## En lugar del grupo, en las fotos que solo traen camionetas.
const TRUCKS_ONLY := 7
## Se suma al grupo en las fotos que traen los números del tablero.
const WITH_BOARD := 8
## Con más zombis que estos en el grupo, sus números viajan como una lista de sí o no: ocho bytes para todos.
const MAX_LISTED := 8
const GROUP_MASK_BYTES := 8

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


## Se abrió la elección de una mejora para todos.
func on_choice_opened(_level: int) -> void:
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
