class_name InstructionsScreen
extends Screen
## Controles y objetivo del juego.

const CONTROLS: Array[String] = [
	"WASD o flechas: manejar     ·     ESC: pausar     ·     G: gestos",
	"Las armas apuntan y disparan solas",
]
const GOALS: Array[String] = [
	"Llegá a la oleada %d: es la última, y te espera el Sereno. Si cae, ganás" % GameConfig.FINAL_WAVE,
	"Eliminá zombis para ganar experiencia y subir de nivel",
	"El blindaje frena parte de cada golpe: con 25 %, uno de 20 te saca 15",
	"Un arma con su mejora especial evoluciona en el nivel %d, y ahí termina" % GameConfig.EVOLUTION_WEAPON_LEVEL,
	"Quedate al lado del surtidor para armarlo: llena el tanque, se rompe y aparece otro lejos",
	"Seguí la flecha para cumplir las misiones, y juntá chatarra para reparar",
]
const TEAM: Array[String] = [
	"Hasta cuatro vehículos: suben de nivel juntos y ESC no frena la partida",
	"Si cae un compañero, quedate cerca unos segundos para levantarlo",
]


func _draw() -> void:
	_draw_title("INSTRUCCIONES", 56, 82.0, 4.0, 0.72)
	var baseline := _draw_section("Controles:", CONTROLS, 132.0)
	baseline = _draw_section("Objetivo:", GOALS, baseline + 24.0)
	if OS.has_feature("web"):
		_draw_section("En equipo:", TEAM, baseline + 24.0)
	_draw_back_hint()
