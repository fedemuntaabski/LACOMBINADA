class_name WebLink
extends NetLink
## La red de verdad: conecta los navegadores entre sí con web/red.js.
##
## Usa WebRTC desde la página y no las clases de Godot: así el motor recortado no necesita llevarlas.

## Lo que manda web/red.js además de lo que lee el juego: cuánto tarda y cuánto pierde cada conexión, cuando cambia.
const DELAY_KIND := 4

var _page: JavaScriptObject = JavaScriptBridge.get_interface("redCombinada")
## Todo lo que llegó desde la última vez, y hasta dónde se leyó. Se trae de una sola vez: cruzar a la página por cada
## mensaje, o para preguntar la demora en cada cuadro, costaba más que leerlos.
var _batch := PackedByteArray()
var _at := 0
var _delays := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _losses := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _clogged := PackedByteArray([0, 0, 0, 0])


static func is_available() -> bool:
	return OS.has_feature("web") and JavaScriptBridge.get_interface("redCombinada") != null


func poll() -> PackedByteArray:
	if _batch.is_empty():
		var news: Variant = _page.leer()
		if news == null:
			return _batch
		_batch = JavaScriptBridge.js_buffer_to_packed_byte_array(news)
	while _at < _batch.size():
		var start := _at + 2
		_at = start + _batch.decode_u16(_at)
		if _batch[start] != DELAY_KIND:
			return _batch.slice(start, _at)
		var slot := _batch[start + 1]
		if slot < _delays.size():
			_delays[slot] = _batch.decode_u16(start + 2) / 2000.0
			_losses[slot] = _batch[start + 4] / 255.0
			_clogged[slot] = _batch[start + 5]
	# Mientras se leía no pudo llegar nada más: lo próximo, en el cuadro que viene
	_at = 0
	_batch.clear()
	return _batch


func send(slot: int, reliable: bool, bytes: PackedByteArray) -> void:
	_page.enviar(slot, reliable, Marshalls.raw_to_base64(bytes))


func delay(slot: int) -> float:
	return _delays[slot]


func loss(slot: int) -> float:
	return _losses[slot]


func is_clogged(slot: int) -> bool:
	return _clogged[slot] == 1


func prepare() -> void:
	_page.preparar()


func search() -> void:
	_page.buscar()


func create_room() -> void:
	_page.crear()


func join_room(code: String) -> void:
	_page.unirse(code)


func close_room() -> void:
	_page.empezar()


func leave() -> void:
	_page.salir()


func invitation() -> String:
	return str(_page.invitacion())


func copy_invitation(code: String) -> void:
	_page.copiarEnlace(code)
