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


static func from(received: PackedByteArray, start := 0) -> Packet:
	var packet := Packet.new()
	packet.bytes = received
	packet._at = start
	return packet


func clear() -> void:
	bytes.clear()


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


func read_byte() -> int:
	if _at >= bytes.size():
		broken = true
		return 0
	_at += 1
	return bytes[_at - 1]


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
