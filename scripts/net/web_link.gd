class_name WebLink
extends NetLink
## La red de verdad: conecta los navegadores entre sí con web/red.js.
##
## Usa WebRTC desde la página y no las clases de Godot: así el motor recortado no necesita llevarlas.

var _page: JavaScriptObject = JavaScriptBridge.get_interface("redCombinada")


static func is_available() -> bool:
	return OS.has_feature("web") and JavaScriptBridge.get_interface("redCombinada") != null


func poll() -> PackedByteArray:
	var message: Variant = _page.leer()
	return JavaScriptBridge.js_buffer_to_packed_byte_array(message) if message != null else PackedByteArray()


func send(slot: int, reliable: bool, bytes: PackedByteArray) -> void:
	_page.enviar(slot, reliable, Marshalls.raw_to_base64(bytes))


func delay(slot: int) -> float:
	return float(_page.latencia(slot)) / 2000.0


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
