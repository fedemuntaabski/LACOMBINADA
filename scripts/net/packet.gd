class_name Packet
extends RefCounted
## Un mensaje de la red, byte por byte: ocupa mucho menos que mandar texto o variables de Godot.
##
## Lo que llega puede estar roto o ser mentira: leer de más devuelve ceros y marca `broken`.

## Un lugar del mapa entra en tres bytes, con menos de medio píxel de error.
const POINT_STEPS := 4095.0

var bytes := PackedByteArray()
var broken := false

var _at := 0
## Lo que todavía no completa un byte, al escribir o al leer de a bits.
var _bits := 0
var _bit_count := 0


static func from(received: PackedByteArray, start := 0) -> Packet:
	var packet := Packet.new()
	packet.bytes = received
	packet._at = start
	return packet


func clear() -> void:
	bytes.clear()
	_bits = 0
	_bit_count = 0


func is_finished() -> bool:
	return broken or _at >= bytes.size()


func add_byte(value: int) -> void:
	bytes.append(value)


## Lugar para algo que se completa después.
func add_zeros(count: int) -> void:
	for i in count:
		bytes.append(0)


func add_short(value: int) -> void:
	bytes.append(value & 0xff)
	bytes.append(value >> 8 & 0xff)


func add_int(value: int) -> void:
	add_short(value)
	add_short(value >> 16)


## Un número que ocupa solo `count` bits. Al terminar con los de a bits hay que llamar a `align`.
func add_bits(value: int, count: int) -> void:
	_bits |= value << _bit_count
	_bit_count += count
	# De a cuatro bytes: es bastante más rápido que de a uno
	if _bit_count >= 32:
		var end := bytes.size()
		bytes.resize(end + 4)
		bytes.encode_u32(end, _bits & 0xffffffff)
		_bits >>= 32
		_bit_count -= 32


## Completa el byte empezado: lo que sigue va de a bytes enteros. Al leer se llama en el mismo lugar.
func align() -> void:
	if _at > 0:
		_at -= _bit_count >> 3  # los bytes enteros que se habían adelantado
	else:
		while _bit_count > 0:
			bytes.append(_bits & 0xff)
			_bits >>= 8
			_bit_count -= 8
	_bits = 0
	_bit_count = 0


## Un número de 0 a 1 en un byte. Lo que no es cero nunca se redondea a cero.
func add_ratio(value: float) -> void:
	bytes.append(clampi(ceili(value * 255.0), 0, 255))


func add_angle(angle: float) -> void:
	add_short(roundi(fposmod(angle, TAU) / TAU * 65535.0))


## El ángulo tal como lo va a leer el que lo reciba.
static func rounded_angle(angle: float) -> float:
	return roundi(fposmod(angle, TAU) / TAU * 65535.0) / 65535.0 * TAU


func add_point(point: Vector2) -> void:
	var x := clampi(roundi(point.x / Arena.size.x * POINT_STEPS), 0, 4095)
	var y := clampi(roundi(point.y / Arena.size.y * POINT_STEPS), 0, 4095)
	bytes.append(x & 0xff)
	bytes.append(x >> 8 | (y & 0xf) << 4)
	bytes.append(y >> 4)


## El lugar tal como lo va a leer el que lo reciba.
static func rounded_point(point: Vector2) -> Vector2:
	return Vector2(clampi(roundi(point.x / Arena.size.x * POINT_STEPS), 0, 4095) / POINT_STEPS * Arena.size.x,
			clampi(roundi(point.y / Arena.size.y * POINT_STEPS), 0, 4095) / POINT_STEPS * Arena.size.y)


func read_bits(count: int) -> int:
	if _bit_count < count:
		if _at + 4 <= bytes.size():
			_bits |= bytes.decode_u32(_at) << _bit_count
			_at += 4
			_bit_count += 32
		else:
			while _bit_count < count:
				if _at >= bytes.size():
					broken = true
					return 0
				_bits |= bytes[_at] << _bit_count
				_at += 1
				_bit_count += 8
	var value := _bits & (1 << count) - 1
	_bits >>= count
	_bit_count -= count
	return value


func read_byte() -> int:
	if _at >= bytes.size():
		broken = true
		return 0
	_at += 1
	return bytes[_at - 1]


## Los `size` bytes que siguen, como un mensaje aparte.
func read_part(size: int) -> Packet:
	var part := Packet.from(bytes.slice(_at, _at + size))
	broken = broken or _at + size > bytes.size()
	_at += size
	return part


func read_short() -> int:
	return read_byte() | read_byte() << 8


func read_int() -> int:
	return read_short() | read_short() << 16


func read_ratio() -> float:
	return read_byte() / 255.0


func read_angle() -> float:
	return read_short() / 65535.0 * TAU


func read_point() -> Vector2:
	var first := read_byte()
	var second := read_byte()
	var third := read_byte()
	return Vector2((first | (second & 0xf) << 8) / POINT_STEPS * Arena.size.x,
			(second >> 4 | third << 4) / POINT_STEPS * Arena.size.y)


## Si el reloj `time` es posterior a `before`. Son de 16 bits y dan la vuelta cada 65 segundos.
static func is_newer(time: int, before: int) -> bool:
	return time != before and (time - before & 0xffff) < 0x8000
