class_name InstructionsScreen
extends Screen
## Controles y objetivo del juego.

const CONTROLS: Array[String] = [
	"WASD o Flechas - Mover el camión",
	"ESC - Pausar el juego",
	"Las armas disparan automáticamente",
]
const GOALS: Array[String] = [
	"Sobrevive el mayor tiempo posible",
	"Elimina zombies para ganar experiencia",
	"Sube de nivel para mejorar tus habilidades",
	"Recolecta combustible y chatarra para recuperarte",
]


func _draw() -> void:
	_draw_title("INSTRUCCIONES", 60, 100.0, 4.0)
	var baseline := _draw_section("Controles:", CONTROLS, 180.0)
	_draw_section("Objetivo:", GOALS, baseline + 30.0)
	_draw_back_hint()


## Devuelve dónde sigue el texto.
func _draw_section(title: String, lines: Array[String], baseline: float) -> float:
	draw_string(Fonts.bold, Vector2(100, baseline), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, MUTED_TEXT)
	baseline += 50.0
	for line in lines:
		draw_string(Fonts.regular, Vector2(120, baseline), "• " + line, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, TEXT)
		baseline += 35.0
	return baseline
