class_name InstructionsScreen
extends Screen
## Controles y objetivo del juego.

const CONTROLS: Array[String] = [
	"WASD o flechas: manejar la camioneta",
	"ESC: pausar el juego",
	"Las armas apuntan y disparan solas",
]
const GOALS: Array[String] = [
	"Aguantá la mayor cantidad de oleadas",
	"Eliminá zombis para ganar experiencia",
	"Subí de nivel para mejorar la camioneta y las armas",
	"Juntá combustible para seguir andando y chatarra para reparar el blindaje",
]


func _draw() -> void:
	_draw_title("INSTRUCCIONES", 60, 100.0, 4.0, 0.72)
	var baseline := _draw_section("Controles:", CONTROLS, 180.0)
	_draw_section("Objetivo:", GOALS, baseline + 30.0)
	_draw_back_hint()
