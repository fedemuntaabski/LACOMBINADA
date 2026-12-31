class_name NetLink
extends RefCounted
## Por dónde viajan los mensajes del multijugador. El de verdad es WebLink; las pruebas usan uno de mentira.

## Lo que trae `poll`: el primer byte es el tipo, el segundo de quién es, y después el contenido.
enum Kind { STATUS, JOINED, LEFT, DATA }

const EVERYONE := 255


## El próximo aviso que llegó, o vacío si no queda ninguno.
func poll() -> PackedByteArray:
	return PackedByteArray()


## `reliable`: llega seguro y en orden. Si no, puede perderse: es más rápido.
func send(_slot: int, _reliable: bool, _bytes: PackedByteArray) -> void:
	pass


## Segundos que tarda un mensaje en llegar hasta ese lugar.
func delay(_slot: int) -> float:
	return 0.0


## Qué parte de lo que se manda sin confirmar no llega hasta ese lugar, de 0 a 1.
func loss(_slot: int) -> float:
	return 0.0


## Si la conexión con ese lugar no da abasto: lo que se manda se va juntando en el camino y llega cada vez más tarde.
func is_clogged(_slot: int) -> bool:
	return false


## Se abrió la pantalla del equipo: lo que tarda en conectarse se puede ir adelantando.
func prepare() -> void:
	pass


func search() -> void:
	pass


func create_room() -> void:
	pass


func join_room(_code: String) -> void:
	pass


## La partida empieza: no entra nadie más.
func close_room() -> void:
	pass


func leave() -> void:
	pass


## El código que venía en el enlace con el que se abrió el juego, o vacío.
func invitation() -> String:
	return ""


func copy_invitation(_code: String) -> void:
	pass
