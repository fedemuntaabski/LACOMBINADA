class_name LiveVehicle
extends Node2D
## Un vehículo quieto con el motor en marcha, para los menús. Es un nodo aparte para no redibujar toda la pantalla.

const MAX_STEP := 0.05

var has_shadow := false

var _motion := TruckMotion.new()
var _size := 1.0


## Lo pone en marcha: da una acelerada. `size` es cuántas veces más grande que en la partida.
func start(vehicle: Vehicle, size: float) -> void:
	_motion.vehicle = vehicle
	_size = size
	_motion.settle(rotation)
	_motion.kick(Vector2.DOWN.rotated(rotation), 95.0)


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	_motion.advance(minf(delta, MAX_STEP), Vector2.ZERO, rotation)
	queue_redraw()


func _draw() -> void:
	_motion.place_at(Vector2.ZERO, rotation, _size)
	if has_shadow:
		_motion.draw_shadow(self)
	_motion.draw(self, Color.WHITE)
