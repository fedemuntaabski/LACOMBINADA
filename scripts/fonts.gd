class_name Fonts
## Fuentes del juego. Las de Arimo agregan los símbolos (★ ☣ ⚔ 🚗) que no traen.

static var regular := _with_symbols(preload("res://assets/fonts/Arimo-Regular.ttf"))
static var bold := _with_symbols(preload("res://assets/fonts/Arimo-Bold.ttf"))
static var italic := _with_symbols(preload("res://assets/fonts/Arimo-Italic.ttf"))
static var bold_italic := _with_symbols(preload("res://assets/fonts/Arimo-BoldItalic.ttf"))
## Más anchas y gruesas que las originales, para que midan lo mismo que Impact y Arial Black en negrita.
static var impact := _widened(preload("res://assets/fonts/Anton-Regular.ttf"), 0.7, 5, Vector2(1.08, 0.93))
static var black := _widened(preload("res://assets/fonts/ArchivoBlack-Regular.ttf"), 0.4, 1, Vector2.ONE)
static var mono: Font = preload("res://assets/fonts/Cousine-Regular.ttf")


static func _with_symbols(base: Font) -> Font:
	var font := FontVariation.new()
	font.base_font = base
	font.fallbacks = [preload("res://assets/fonts/Simbolos.ttf"), preload("res://assets/fonts/Camioneta.ttf")]
	return font


static func _widened(base: Font, boldness: float, spacing: int, stretch: Vector2) -> Font:
	var font := FontVariation.new()
	font.base_font = base
	font.variation_embolden = boldness
	font.variation_transform = Transform2D(0.0, stretch, 0.0, Vector2.ZERO)
	font.spacing_glyph = spacing
	return font
