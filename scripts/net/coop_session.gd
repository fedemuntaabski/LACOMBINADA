class_name CoopSession
extends Node
## Un equipo conectado: la sala de espera y el reparto de los mensajes de la partida.
##
## El anfitrión (lugar 0) es el que juega "de verdad": decide todo. Los demás mandan hacia dónde manejan y ven el resultado.

## Cambió algo que se muestra en la sala.
signal changed
## Empieza una partida nueva con este equipo.
signal started
## Alguien dejó la partida.
signal crew_left(slot: int)
## Se terminó: `problem` dice por qué.
signal closed

enum State { IDLE, SEARCHING, CONNECTING, WAITING, PLAYING }
## Primer byte de cada mensaje. El segundo es el número de partida: lo que quedó en camino de la anterior se descarta.
enum Message { LOBBY, START, EVENTS, SNAPSHOT, READY, PICK, DRIVE }

const MAX_CREW := 4
const HOST := 0
## En una sala pública, cuánto se espera por si llega alguien más: con dos, y ya completa.
const START_WAIT := 12.0
const FULL_WAIT := 3.0
## Lo más que se guarda mientras se arma la partida.
const MAX_BACKLOG := 400
const PROBLEMS := {
	"sin_servidor": "No se pudo buscar. Fijate si tenés internet y probá de nuevo.",
	"no_existe": "No hay ninguna sala con ese código.",
	"llena": "Esa sala está completa o ya empezó a jugar.",
	"sin_conexion": "No se pudo conectar con la otra computadora. Hay redes que no lo permiten.",
	"navegador": "Este navegador no permite jugar en equipo.",
	"cortado": "Se cortó la conexión con el anfitrión.",
}

var link: NetLink
var state := State.IDLE
var slot := HOST
## Los lugares ocupados, de menor a mayor.
var crew: Array[int] = [HOST]
## El código para invitar, si la sala es privada.
var code := ""
## Segundos para empezar, o -1 si no hay cuenta.
var countdown := -1.0
var problem := ""
var round_number := 0
## Recibe los mensajes de la partida en curso.
var sync: GameSync:
	set(value):
		sync = value
		_deliver_backlog()

var _backlog: Array[PackedByteArray] = []
var _backlog_slots: Array[int] = []


func _init(net_link: NetLink) -> void:
	link = net_link


func is_host() -> bool:
	return slot == HOST


func search() -> void:
	_reset(State.SEARCHING)
	link.search()


func create_room() -> void:
	_reset(State.SEARCHING)
	link.create_room()


func join_room(room_code: String) -> void:
	_reset(State.CONNECTING)
	link.join_room(room_code)


func leave() -> void:
	link.leave()
	_reset(State.IDLE)


## El anfitrión arranca la partida, o una revancha con los mismos.
func start() -> void:
	if not is_host() or crew.size() < 2:
		return
	link.close_room()
	round_number = (round_number + 1) & 0xff
	var packet := Packet.new()
	packet.add_byte(Message.START)
	packet.add_byte(round_number)
	packet.add_byte(_crew_mask())
	link.send(NetLink.EVERYONE, true, packet.bytes)
	_begin()


func send(to: int, reliable: bool, packet: Packet) -> void:
	link.send(to, reliable, packet.bytes)


func _process(delta: float) -> void:
	while true:
		var message := link.poll()
		if message.size() < 2:
			break
		_receive(message)
	if state == State.WAITING and is_host() and countdown >= 0.0:
		var before := ceili(countdown)
		countdown = maxf(0.0, countdown - delta)
		if countdown == 0.0:
			start()
		elif ceili(countdown) != before:
			_tell_lobby()


func _reset(new_state: State) -> void:
	state = new_state
	slot = HOST
	crew = [HOST]
	code = ""
	countdown = -1.0
	problem = ""
	sync = null
	_clear_backlog()
	changed.emit()


func _receive(message: PackedByteArray) -> void:
	var from := message[1]
	match message[0]:
		NetLink.Kind.STATUS:
			_on_status(message.slice(2).get_string_from_utf8())
		NetLink.Kind.JOINED:
			if is_host() and from not in crew and from < MAX_CREW:
				crew.append(from)
				crew.sort()
				_on_crew_changed()
		NetLink.Kind.LEFT:
			_on_left(from)
		NetLink.Kind.DATA:
			_on_data(from, message)


func _on_status(status: String) -> void:
	var value := status.get_slice(":", 1)
	match status.get_slice(":", 0):
		"buscando":
			state = State.SEARCHING
		"conectando":
			state = State.CONNECTING
		"anfitrion":
			state = State.WAITING
			code = value
		"unido":
			state = State.WAITING
			slot = clampi(value.to_int(), 1, MAX_CREW - 1)
			crew = [HOST, slot]
		"error":
			_close(value)
			return
	changed.emit()


func _on_left(who: int) -> void:
	if not is_host():
		_close("cortado")
		return
	if who not in crew or who == HOST:
		return
	crew.erase(who)
	if state == State.PLAYING:
		crew_left.emit(who)
	else:
		_on_crew_changed()


func _close(reason: String) -> void:
	leave()
	problem = PROBLEMS.get(reason, PROBLEMS["sin_conexion"])
	changed.emit()
	closed.emit()


func _on_crew_changed() -> void:
	# Las privadas las arranca el anfitrión cuando quiere
	if code.is_empty():
		if crew.size() < 2:
			countdown = -1.0
		elif crew.size() == MAX_CREW:
			countdown = FULL_WAIT
		elif countdown < 0.0:
			countdown = START_WAIT
	_tell_lobby()


func _tell_lobby() -> void:
	var packet := Packet.new()
	packet.add_byte(Message.LOBBY)
	packet.add_byte(round_number)
	packet.add_byte(_crew_mask())
	packet.add_byte(ceili(countdown) if countdown >= 0.0 else 255)
	link.send(NetLink.EVERYONE, true, packet.bytes)
	changed.emit()


func _crew_mask() -> int:
	var mask := 0
	for who in crew:
		mask |= 1 << who
	return mask


func _read_crew(mask: int) -> void:
	crew.clear()
	for who in MAX_CREW:
		if mask & 1 << who:
			crew.append(who)


func _on_data(from: int, message: PackedByteArray) -> void:
	var packet := Packet.from(message, 2)
	var type := packet.read_byte()
	var round_ := packet.read_byte()
	if type == Message.LOBBY or type == Message.START:
		if is_host() or packet.is_finished():
			return
		_read_crew(packet.read_byte())
		if type == Message.START and slot in crew:
			round_number = round_
			_begin()
		else:
			var seconds := packet.read_byte()
			countdown = -1.0 if seconds == 255 else float(seconds)
			changed.emit()
	elif round_ == round_number and state == State.PLAYING:
		if sync != null:
			sync.receive(from, type, packet)
		elif _backlog.size() < MAX_BACKLOG and type != Message.SNAPSHOT:
			_backlog.append(message)
			_backlog_slots.append(from)


func _begin() -> void:
	state = State.PLAYING
	countdown = -1.0
	sync = null
	_clear_backlog()
	started.emit()


## Lo que llegó mientras la partida se estaba armando.
func _deliver_backlog() -> void:
	if sync == null:
		return
	for i in _backlog.size():
		var packet := Packet.from(_backlog[i], 2)
		var type := packet.read_byte()
		packet.read_byte()
		sync.receive(_backlog_slots[i], type, packet)
	_clear_backlog()


func _clear_backlog() -> void:
	_backlog.clear()
	_backlog_slots.clear()
