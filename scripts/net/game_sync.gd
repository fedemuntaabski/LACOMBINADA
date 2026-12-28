class_name GameSync
extends RefCounted
## Mantiene igual la partida en todas las computadoras. Hay uno para el anfitrión y otro para los invitados.

## Lo que avisa el anfitrión y no se puede perder, en orden.
enum Event { ITEM_ADDED, ORB_ADDED, TAKEN, ACID_SPAT, ACID_LANDED, BOMB, CHOOSE, PICKED, RESUME, LEFT, OVER }
## Qué le pasa a cada zombi, en los cinco bits que sobran del tipo. La vida viaja solo si está lastimado.
enum Flag { CHILLED = 8, BURNING = 16, DYING = 32, ENRAGED = 64, WOUNDED = 128 }
## Lo mismo para las camionetas, en los que sobran del lugar.
enum TruckFlag { ALIVE = 4, MOVING = 8, SHIELD = 16, GRACE = 32 }

## Hasta cuánto se adivina dónde está algo cuando no llegan noticias, en segundos.
const MAX_GUESS := 0.3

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
