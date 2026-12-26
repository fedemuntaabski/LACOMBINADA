class_name DrawUtil
## Dibujos que se repiten en todo el juego.

## Los círculos de las imágenes dejan un borde libre.
const DISC_MARGIN := 1024.0 / 1007.0
const SMALL_DISC_MARGIN := 64.0 / 60.0


## Una imagen del atlas.
static func sprite(item: CanvasItem, region: Rect2, rect: Rect2, color := Color.WHITE) -> void:
	item.draw_texture_rect_region(Atlas.TEXTURE, rect, region, color)


## Rectángulo relleno. Sale del atlas, igual que los círculos y las líneas, para no cortar la pasada de dibujo.
static func rect(item: CanvasItem, area: Rect2, color: Color) -> void:
	item.draw_texture_rect_region(Atlas.TEXTURE, area, Atlas.WHITE, color)


## Línea recta. Deja sin efecto la transformación de dibujo que hubiera puesta.
static func line(item: CanvasItem, from: Vector2, to: Vector2, color: Color, width: float) -> void:
	item.draw_set_transform(from, from.angle_to_point(to))
	rect(item, Rect2(0.0, -width / 2.0, from.distance_to(to), width), color)
	item.draw_set_transform(Vector2.ZERO)


static func disc(item: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	oval(item, Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0), color)


static func oval(item: CanvasItem, area: Rect2, color: Color) -> void:
	var small := area.size.x < 48.0
	var size := area.size * (SMALL_DISC_MARGIN if small else DISC_MARGIN)
	sprite(item, Atlas.SMALL_DISC if small else Atlas.DISC, Rect2(area.get_center() - size / 2.0, size), color)


static func ring(item: CanvasItem, center: Vector2, radius: float, color: Color, width: float) -> void:
	if radius > 0.0:
		item.draw_arc(center, radius, 0.0, TAU, 64, color, width, true)


## Texto centrado en `center_x`; `baseline` es la línea sobre la que se apoya.
static func text_centered(item: CanvasItem, font: Font, center_x: float, baseline: float,
		text: String, size: int, color: Color) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	item.draw_string(font, Vector2(center_x - width / 2.0, baseline), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## Rectángulo de esquinas redondeadas. El borde va centrado en el contorno y corrido medio píxel,
## para que quede nítido.
static func round_rect(item: CanvasItem, area: Rect2, radius: float, fill: Color,
		border := Color.TRANSPARENT, border_width := 0.0) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.draw_center = fill.a > 0.0
	style.border_color = border
	style.set_border_width_all(ceili(border_width))
	style.set_corner_radius_all(roundi(radius + border_width / 2.0))
	if border_width > 0.0:
		area = Rect2(area.position + Vector2(0.5, 0.5), area.size).grow(border_width / 2.0)
	item.draw_style_box(style, area)
