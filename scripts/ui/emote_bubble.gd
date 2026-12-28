class_name EmoteBubble
extends Node2D
## Globito con un gesto arriba de un vehículo. Su posición es el centro del vehículo.

const DURATION := 2.5
const POP := 0.3
const FADE := 0.4
const RADIUS := 31.0
## Altura del centro del globito sobre el vehículo.
const HEIGHT := 92.0
const ICON_SCALE := 2.0
const INK := Color(0.06, 0.05, 0.05)

var _emote := 0
var _age := 0.0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	set_process(false)


func show_emote(emote: int) -> void:
	if emote < 0 or emote >= EmoteWheel.COUNT:
		return
	_emote = emote
	_age = 0.0
	visible = true
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	if _age >= DURATION:
		visible = false
		set_process(false)
		return
	queue_redraw()


## Tamaño al aparecer: se pasa un poco y vuelve.
func _bounce() -> float:
	var left := 1.0 - minf(_age / POP, 1.0)
	return 1.0 - left * left * (2.7 * left - 1.7)


func _draw() -> void:
	var growth := maxf(_bounce(), 0.01)
	var alpha := clampf((DURATION - _age) / FADE, 0.0, 1.0)
	var paper := Color(GameHUD.BONE, alpha)
	var ink := Color(INK, alpha)
	# Crece desde la punta del globito
	var tip := Vector2(0, RADIUS + 12.0 - HEIGHT)
	var center := Vector2(0, -RADIUS - 12.0)
	var growing := Vector2(growth, growth)
	draw_set_transform(tip + Vector2(0, -14) * growth, PI / 4.0, growing)
	DrawUtil.rect(self, Rect2(-10, -10, 20, 20), ink)
	draw_set_transform(tip, 0.0, growing)
	DrawUtil.disc(self, center, RADIUS + 3.0, ink)
	DrawUtil.disc(self, center, RADIUS, paper)
	draw_set_transform(tip + Vector2(0, -17) * growth, PI / 4.0, growing)
	DrawUtil.rect(self, Rect2(-8, -8, 16, 16), paper)
	draw_set_transform(tip, 0.0, growing)
	var side := EmoteWheel.ICON_SIZE * ICON_SCALE
	draw_texture_rect_region(HUDAtlas.TEXTURE, Rect2(center - Vector2(side, side) / 2.0, Vector2(side, side)),
			EmoteWheel.icon(_emote), Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO)
