class_name FakeLink
extends NetLink
## Una red de mentira para las pruebas: varias partidas en el mismo programa, con demora y mensajes perdidos.

## Lo que comparten todos los que están conectados.
class Wire:
	var now := 0.0
	var lag := 0.0
	## Qué parte se pierde de lo que no se manda como seguro.
	var loss := 0.0
	## El lugar que tiene la conexión tapada, o -1.
	var clogged := -1
	var links: Array[FakeLink] = []
	var random := RandomNumberGenerator.new()
	## Si lo seguro también se pierde, y llega más tarde porque hubo que mandarlo de nuevo: como en internet de verdad.
	var resends := false
	var _resend_random := RandomNumberGenerator.new()
	## Bytes y mensajes que mandó el anfitrión a cada invitado, y el mensaje más grande.
	var sent := 0
	var messages := 0
	var biggest := 0
	var guest_sent := 0


	func _init() -> void:
		_resend_random.seed = 7


	## Lo que se atrasa un mensaje seguro porque se perdió y hubo que mandarlo de nuevo.
	func resend_time() -> float:
		return lag * 2.0 + RESEND_TIME if resends and _resend_random.randf() < loss else 0.0


class Letter:
	var time := 0.0
	var bytes := PackedByteArray()


## Lo que tarda el navegador en darse cuenta de que algo seguro se perdió, además de la ida y la vuelta.
const RESEND_TIME := 0.12

var wire: Wire
var slot := 0

var _inbox: Array[Letter] = []
## Lo seguro llega en orden: nunca antes que lo anterior.
var _last_reliable := 0.0


func _init(wire_: Wire) -> void:
	wire = wire_
	slot = wire.links.size()
	wire.links.append(self)


func poll() -> PackedByteArray:
	for i in _inbox.size():
		if _inbox[i].time <= wire.now:
			return (_inbox.pop_at(i) as Letter).bytes
	return PackedByteArray()


func send(to: int, reliable: bool, bytes: PackedByteArray) -> void:
	if slot == 0:
		wire.biggest = maxi(wire.biggest, bytes.size())
	for link in wire.links:
		# Es una estrella: los invitados solo hablan con el anfitrión
		if link == self or (to != EVERYONE and to != link.slot) or (slot != 0 and link.slot != 0):
			continue
		if slot == 0:
			wire.sent += bytes.size()
			wire.messages += 1
		else:
			wire.guest_sent += bytes.size()
		if not reliable and wire.random.randf() < wire.loss:
			continue
		var time := wire.now + wire.lag * wire.random.randf_range(0.8, 1.4)
		if reliable:
			time = maxf(time + wire.resend_time(), link._last_reliable)
			link._last_reliable = time
		link.deliver(Kind.DATA, slot, bytes, time)


func delay(_slot: int) -> float:
	return wire.lag


func loss(_slot: int) -> float:
	return wire.loss


func is_clogged(to: int) -> bool:
	return to == wire.clogged


func leave() -> void:
	for link in wire.links:
		if link != self and (slot == 0 or link.slot == 0):
			link.deliver(Kind.LEFT, slot, PackedByteArray(), wire.now)
	wire.links.erase(self)


func deliver(kind: Kind, from: int, bytes: PackedByteArray, time := 0.0) -> void:
	var letter := Letter.new()
	letter.time = time
	letter.bytes = PackedByteArray([kind, from])
	letter.bytes.append_array(bytes)
	_inbox.append(letter)
