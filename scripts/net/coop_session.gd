class_name CoopSession
extends Node
## Un equipo conectado: la sala de espera y el reparto de los mensajes de la partida.
##
## El anfitrión (lugar 0) es el que juega "de verdad": decide todo. Los demás mandan hacia dónde manejan y ven el resultado.

## Cambió algo que se muestra en la sala.
signal changed
## Empieza una partida nueva con este equipo.
signal started
## Alguien hizo un gesto.
signal emoted(slot: int, emote: int)
## Alguien dejó la partida.
signal crew_left(slot: int)
## Se terminó: `problem` dice por qué.
signal closed

enum State { IDLE, SEARCHING, CONNECTING, WAITING, PLAYING }
## Primer byte de cada mensaje. El segundo es el número de partida: lo que quedó en camino de la anterior se descarta.
enum Message { LOBBY, START, EVENTS, SNAPSHOT, READY, PICK, DRIVE, VEHICLE, CHAT, EMOTE, READY_UP }

const MAX_CREW := 4
const HOST := 0
## Cuenta que corre recién cuando todos dieron listo: da tiempo a arrepentirse.
const START_COUNT := 3.0
## Lo más que se guarda mientras se arma la partida.
const MAX_BACKLOG := 400
## Largo de un mensaje de la charla, y cuántos se ven.
const CHAT_LENGTH := 60
const CHAT_LINES := 6
## Entre un mensaje o gesto y el siguiente de la misma persona, en milisegundos: para que nadie inunde a los demás.
const TALK_WAIT := 400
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
## Con qué vehículo sale cada lugar.
var vehicles := PackedByteArray([0, 0, 0, 0])
## Quiénes dieron listo, un bit por lugar. Lo decide el anfitrión y se lo cuenta a los demás.
var ready_mask := 0
## Los últimos renglones de la charla de la sala: quién y qué.
var chat: Array[String] = []
var chat_slots: Array[int] = []
## El código para invitar, si la sala es privada.
var code := ""
## Segundos para empezar, o -1 si no hay cuenta.
var countdown := -1.0
var problem := ""
## Se cortó la conexión con el anfitrión y se está rehaciendo: la partida sigue apenas vuelva.
var is_cut := false
var round_number := 0
## Recibe los mensajes de la partida en curso.
var sync: GameSync:
	set(value):
		sync = value
		_deliver_backlog()

var _last_talk := PackedInt64Array([0, 0, 0, 0])
var _backlog: Array[PackedByteArray] = []
var _backlog_slots: Array[int] = []


func _init(net_link: NetLink) -> void:
	link = net_link


func _ready() -> void:
	link.prepare()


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


## Quien juega en esta computadora da listo, o lo saca. Sirve en la sala y, al terminar, para la revancha.
func toggle_ready() -> void:
	ask_ready(not is_ready(slot))


func ask_ready(is_on: bool) -> void:
	if not _is_between_games():
		return
	if is_host():
		_set_ready(slot, is_on)
	else:
		_send_byte(Message.READY_UP, int(is_on))


## En la sala, o con la partida ya terminada: en el medio de una no se puede arrancar otra ni cambiar de vehículo.
func _is_between_games() -> bool:
	return state == State.WAITING or state == State.PLAYING and sync != null and sync.game.is_over()


func is_ready(who: int) -> bool:
	return ready_mask & 1 << who != 0


## A quiénes se espera, para mostrar en pantalla.
func waiting_for() -> String:
	var names := PackedStringArray()
	for who in crew:
		if not is_ready(who):
			names.append("VOS" if who == slot else Truck.NAMES[who])
	return ", ".join(names)


func _set_ready(who: int, is_on: bool) -> void:
	if is_ready(who) == is_on:
		return
	ready_mask ^= 1 << who
	_refresh_countdown()


## Con todos listos corre la cuenta; si cambia algo se corta o empieza de nuevo.
func _refresh_countdown() -> void:
	countdown = START_COUNT if crew.size() > 1 and ready_mask == _crew_mask() else -1.0
	_tell_lobby()


## Arranca la partida, o la revancha con los que quedan.
func _start() -> void:
	link.close_room()
	round_number = (round_number + 1) & 0xff
	var packet := Packet.new()
	packet.add_byte(Message.START)
	packet.add_byte(round_number)
	packet.add_byte(_crew_mask())
	_add_vehicles(packet)
	link.send(NetLink.EVERYONE, true, packet.bytes)
	_begin()


func send(to: int, reliable: bool, packet: Packet) -> void:
	link.send(to, reliable, packet.bytes)


## Quien juega en esta computadora eligió con qué salir, en la sala o antes de la revancha.
func pick_vehicle(which: int) -> void:
	if not _is_between_games():
		return
	vehicles[slot] = which
	if is_host():
		_tell_lobby()
	else:
		_send_byte(Message.VEHICLE, which)
		changed.emit()


## Escribe en la charla de la sala. El anfitrión se lo reparte a todos, así la ven en el mismo orden.
func say(text: String) -> void:
	text = clean(text)
	if text.is_empty() or state != State.WAITING:
		return
	if is_host():
		_spread_chat(slot, text)
	else:
		var packet := Packet.new()
		packet.add_byte(Message.CHAT)
		packet.add_byte(round_number)
		packet.add_byte(slot)
		packet.bytes.append_array(text.to_utf8_buffer())
		link.send(HOST, true, packet.bytes)


## Un gesto en la partida. El propio se muestra en el acto.
func send_emote(emote: int) -> void:
	emoted.emit(slot, emote)
	if is_host():
		_spread_emote(slot, emote)
	else:
		_send_byte(Message.EMOTE, emote)


## Sin renglones ni caracteres raros, y no más largo que lo que entra.
static func clean(text: String) -> String:
	var result := ""
	for letter in text.left(CHAT_LENGTH * 2):
		if Fonts.regular.has_char(letter.unicode_at(0)) and letter.unicode_at(0) >= 32:
			result += letter
	return result.strip_edges().left(CHAT_LENGTH)


func _spread_chat(who: int, text: String) -> void:
	var packet := Packet.new()
	packet.add_byte(Message.CHAT)
	packet.add_byte(round_number)
	packet.add_byte(who)
	packet.bytes.append_array(text.to_utf8_buffer())
	link.send(NetLink.EVERYONE, true, packet.bytes)
	_add_chat(who, text)


func _add_chat(who: int, text: String) -> void:
	chat.append(text)
	chat_slots.append(who)
	if chat.size() > CHAT_LINES:
		chat.pop_front()
		chat_slots.pop_front()
	changed.emit()


func _spread_emote(who: int, emote: int) -> void:
	var packet := Packet.new()
	packet.add_byte(Message.EMOTE)
	packet.add_byte(round_number)
	packet.add_byte(who)
	packet.add_byte(emote)
	link.send(NetLink.EVERYONE, true, packet.bytes)


func _send_byte(type: Message, value: int) -> void:
	var packet := Packet.new()
	packet.add_byte(type)
	packet.add_byte(round_number)
	packet.add_byte(value)
	link.send(HOST, true, packet.bytes)


## Si pasó el tiempo mínimo desde lo último que dijo.
func _can_talk(who: int) -> bool:
	var now := Time.get_ticks_msec()
	if who >= MAX_CREW or now - _last_talk[who] < TALK_WAIT:
		return false
	_last_talk[who] = now
	return true


func _process(delta: float) -> void:
	while true:
		var message := link.poll()
		if message.size() < 2:
			break
		_receive(message)
	if is_host() and countdown >= 0.0:
		var before := ceili(countdown)
		countdown = maxf(0.0, countdown - delta)
		if countdown == 0.0:
			_start()
		elif ceili(countdown) != before:
			_tell_lobby()


func _reset(new_state: State) -> void:
	state = new_state
	slot = HOST
	crew = [HOST]
	code = ""
	countdown = -1.0
	ready_mask = 0
	problem = ""
	is_cut = false
	vehicles.fill(0)
	vehicles[HOST] = Settings.vehicle
	chat.clear()
	chat_slots.clear()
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
				_refresh_countdown()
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
			vehicles[HOST] = 0
			pick_vehicle(Settings.vehicle)
		"reconectando":
			is_cut = true
		"volvio":
			is_cut = false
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
	vehicles[who] = 0
	ready_mask &= ~(1 << who)
	if state == State.PLAYING:
		crew_left.emit(who)
	_refresh_countdown()


func _close(reason: String) -> void:
	leave()
	problem = PROBLEMS.get(reason, PROBLEMS["sin_conexion"])
	changed.emit()
	closed.emit()


func _tell_lobby() -> void:
	var packet := Packet.new()
	packet.add_byte(Message.LOBBY)
	packet.add_byte(round_number)
	packet.add_byte(_crew_mask())
	packet.add_byte(ready_mask)
	packet.add_byte(ceili(countdown) if countdown >= 0.0 else 255)
	_add_vehicles(packet)
	link.send(NetLink.EVERYONE, true, packet.bytes)
	changed.emit()


func _add_vehicles(packet: Packet) -> void:
	for who in MAX_CREW:
		packet.add_byte(vehicles[who])


func _read_vehicles(packet: Packet, is_starting: bool) -> void:
	for who in MAX_CREW:
		var which := packet.read_byte()
		# El propio ya se sabe: el aviso del anfitrión puede ser de antes de cambiarlo
		if not packet.broken and (who != slot or is_starting):
			vehicles[who] = mini(which, Vehicle.Type.size() - 1)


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
		var mask := packet.read_byte()
		if type == Message.START:
			# El que entró justo cuando arrancaba no está en la lista: espera en la sala
			if mask & 1 << slot:
				_read_crew(mask)
				round_number = round_
				state = State.PLAYING
				_read_vehicles(packet, true)
				_begin()
		else:
			_read_crew(mask)
			if state == State.WAITING:
				round_number = round_
			ready_mask = packet.read_byte() & mask
			var seconds := packet.read_byte()
			countdown = -1.0 if seconds == 255 else float(seconds)
			_read_vehicles(packet, false)
			changed.emit()
	elif type == Message.VEHICLE:
		var which := packet.read_byte()
		if is_host() and _is_between_games() and from in crew and not packet.broken:
			vehicles[from] = mini(which, Vehicle.Type.size() - 1)
			_tell_lobby()
	elif type == Message.READY_UP:
		var is_on := packet.read_byte() == 1
		if is_host() and round_ == round_number and from in crew and not packet.broken and _is_between_games():
			_set_ready(from, is_on)
	elif type == Message.CHAT:
		_on_chat(from, packet.read_byte(), message)
	elif type == Message.EMOTE:
		_on_emote(from, packet)
	elif round_ == round_number and state == State.PLAYING:
		if sync != null:
			sync.receive(from, type, packet)
		elif _backlog.size() < MAX_BACKLOG and type != Message.SNAPSHOT:
			_backlog.append(message)
			_backlog_slots.append(from)


func _on_chat(from: int, who: int, message: PackedByteArray) -> void:
	if state != State.WAITING:
		return
	# Antes del texto van el sobre (dos bytes), el tipo, la partida y quién habla
	var text := clean(message.slice(5).get_string_from_utf8())
	if text.is_empty():
		return
	if not is_host():
		if from == HOST:
			_add_chat(mini(who, MAX_CREW - 1), text)
	elif from in crew and _can_talk(from):
		_spread_chat(from, text)


func _on_emote(from: int, packet: Packet) -> void:
	if state != State.PLAYING:
		return
	if is_host():
		var emote := packet.read_byte()
		if from in crew and not packet.broken and emote < EmoteWheel.Emote.size() and _can_talk(from):
			_spread_emote(from, emote)
			emoted.emit(from, emote)
	elif from == HOST:
		var who := packet.read_byte()
		var emote := packet.read_byte()
		if who != slot and not packet.broken and emote < EmoteWheel.Emote.size():
			emoted.emit(who, emote)


func _begin() -> void:
	state = State.PLAYING
	countdown = -1.0
	ready_mask = 0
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
