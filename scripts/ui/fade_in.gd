class_name FadeIn
extends Control
## Base de lo que aparece de a poco: pantallas, menú de pausa y tarjetas.

const TIME := 0.18
## Un cuadro largo (el de armar la pantalla) no se come la animación.
const MAX_STEP := 1.0 / 30.0

## Muestra todo de entrada. Lo usan las fotos.
static var instant := false

## De 0 (recién abierto) a 1 (quieto).
var shown := 1.0


func appear() -> void:
	shown = 0.0
	modulate.a = 0.0
	show()
	set_process(true)


func _process(delta: float) -> void:
	shown = 1.0 if instant else minf(1.0, shown + minf(delta, MAX_STEP) / TIME)
	modulate.a = shown
	if shown >= 1.0:
		set_process(false)
