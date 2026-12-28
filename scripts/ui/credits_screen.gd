class_name CreditsScreen
extends Screen
## Quién hizo cada cosa, con el botón que abre los textos de las licencias.

const GAME: Array[String] = [
	"La Combinada, de fedemuntaabski",
	"Código libre (MIT) e imágenes con licencia CC BY 4.0",
]
const OTHERS: Array[String] = [
	"Motor: Godot Engine (MIT), de Juan Linietsky, Ariel Manzur y colaboradores",
	"Cuerpos: Human Base Meshes, de Blender Studio (CC0)",
	"Texturas y objetos: Poly Haven (CC0)",
	"Sonidos: The Free Firearm Sound Library y OpenGameArt (CC0)",
	"Fuentes: Anton, Arimo, Cousine y Noto Emoji (SIL OFL), y DejaVu Sans",
]
const BUTTON := Rect2(490, 580, 300, 60)

var _hovered := false


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var hovered := BUTTON.has_point(event.position)
		if hovered != _hovered:
			_hovered = hovered
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and BUTTON.has_point(event.position):
		OS.shell_open(_licenses())


## El archivo lo escribe herramientas/exportar.py al lado del juego.
static func _licenses() -> String:
	if OS.has_feature("web"):
		return "licencias.txt"
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://CREDITOS.md")
	return OS.get_executable_path().get_base_dir().path_join("licencias.txt")


func _draw() -> void:
	_draw_title("CRÉDITOS", 60, 100.0, 4.0, 0.72)
	var baseline := _draw_section("El juego:", GAME, 175.0)
	_draw_section("Hecho con:", OTHERS, baseline + 30.0)
	DrawUtil.button(self, BUTTON, "LICENCIAS", _hovered, 28)
	_draw_back_hint()
