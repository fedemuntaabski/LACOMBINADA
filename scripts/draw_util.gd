class_name DrawUtil
## Dibujos que se repiten en todo el juego.

## El círculo del atlas deja un borde libre.
const DISC_MARGIN := 64.0 / 60.0

static var _plate := _stretched(HUDAtlas.PLATE, 16.0)
static var _window := _stretched(HUDAtlas.WINDOW, 6.0)


## Una imagen del atlas.
static func sprite(item: CanvasItem, region: Rect2, rect: Rect2, color := Color.WHITE) -> void:
	item.draw_texture_rect_region(Atlas.TEXTURE, rect, region, color)


## Rectángulo relleno. Sale del atlas, igual que los círculos y las líneas, para no cortar la pasada de dibujo.
static func rect(item: CanvasItem, area: Rect2, color: Color) -> void:
	item.draw_texture_rect_region(Atlas.TEXTURE, area, Atlas.WHITE, color)


## Charco de ácido que se desparrama al caer y burbujea. `age` son los segundos que lleva.
static func puddle(item: CanvasItem, center: Vector2, radius: float, age: float, alpha: float) -> void:
	var spread := 1.0 - pow(1.0 - minf(age / 0.25, 1.0), 3.0)
	# Cada uno con un giro distinto, para que no parezcan el mismo
	item.draw_set_transform(center, center.x * 0.7 + center.y)
	sprite(item, Atlas.PUDDLE, Rect2(-radius * spread, -radius * spread, radius * spread * 2.0, radius * spread * 2.0), Color(1, 1, 1, alpha))
	item.draw_set_transform(Vector2.ZERO)
	for i in 4:
		var cycle := age * 0.8 + i * 0.27
		var place := center + Vector2.from_angle(floorf(cycle) * 2.4 + i * 1.9) * radius * (0.18 + 0.13 * i)
		var growth := fposmod(cycle, 1.0)
		disc(item, place, radius * 0.1 * growth, Color(0.72, 0.95, 0.35, alpha * 0.6 * (1.0 - growth)))


static func disc(item: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	var half := radius * DISC_MARGIN
	item.draw_texture_rect_region(Atlas.TEXTURE, Rect2(center.x - half, center.y - half, half * 2.0, half * 2.0), Atlas.DISC, color)


static func oval(item: CanvasItem, area: Rect2, color: Color) -> void:
	var size := area.size * DISC_MARGIN
	item.draw_texture_rect_region(Atlas.TEXTURE, Rect2(area.get_center() - size / 2.0, size), Atlas.DISC, color)


## Texto centrado en `center_x`; `baseline` es la línea sobre la que se apoya.
static func text_centered(item: CanvasItem, font: Font, center_x: float, baseline: float,
		text: String, size: int, color: Color) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	item.draw_string(font, Vector2(center_x - width / 2.0, baseline), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## Chapa oxidada del tamaño que haga falta, como la del tablero.
static func plate(item: CanvasItem, area: Rect2, highlighted := false) -> void:
	_plate.modulate_color = Color(1.4, 1.32, 1.2) if highlighted else Color.WHITE
	item.draw_style_box(_plate, area)


## Hueco hundido en una chapa.
static func window(item: CanvasItem, area: Rect2) -> void:
	item.draw_style_box(_window, area)


## Botón de chapa: al elegirlo se aclara y el texto se prende.
static func button(item: CanvasItem, area: Rect2, label: String, selected: bool, font_size: int) -> void:
	rect(item, Rect2(area.position + Vector2(4, 5), area.size), Color(0, 0, 0, 0.45))
	plate(item, area, selected)
	var baseline := area.get_center().y + font_size * 0.42
	text_centered(item, Fonts.plate, area.get_center().x + 2, baseline + 2, label, font_size, Color(0, 0, 0, 0.8))
	text_centered(item, Fonts.plate, area.get_center().x, baseline, label, font_size, GameHUD.AMBER if selected else GameHUD.BONE)


static func _stretched(region: Rect2, margin: float) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = HUDAtlas.TEXTURE
	style.region_rect = region
	style.set_texture_margin_all(margin)
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	return style
