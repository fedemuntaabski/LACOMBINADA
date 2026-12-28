class_name EmoteWheel
extends Control
## Rueda de gestos para el equipo: se elige con el mouse o con las teclas del 1 al 8.

signal chosen(emote: int)

## En el orden de la tira `emotes` de hud.png.
enum Emote { LAUGH, SKULL, THUMBS_UP, ANGRY, CRY, HEART, HELP, BRAIN }

const COUNT := 8
const ICON_SIZE := 20.0
const CENTER := Vector2(640, 360)
const RADIUS := 170.0
const TILE := Vector2(92, 92)
## Más cerca del centro que esto no se elige nada.
const DEAD_ZONE := 50.0

var _hovered := -1


func _init() -> void:
	size = Vector2(1280, 720)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## Dónde está el dibujo de un gesto dentro de hud.png.
static func icon(emote: int) -> Rect2:
	return Rect2(HUDAtlas.EMOTES.position + Vector2(ICON_SIZE * emote, 0), Vector2(ICON_SIZE, ICON_SIZE))


func open() -> void:
	_hovered = -1
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()


func close() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Devuelve si la rueda usó la tecla. Cerrada no usa ninguna.
func handle_key(key: Key) -> bool:
	if not visible:
		return false
	if key == KEY_G or key == KEY_ESCAPE:
		close()
		return true
	if key >= KEY_1 and key <= KEY_8:
		_choose(key - KEY_1)
		return true
	if key >= KEY_KP_1 and key <= KEY_KP_8:
		_choose(key - KEY_KP_1)
		return true
	return false


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion:
		var sector := _sector_at(event.position)
		if sector != _hovered:
			_hovered = sector
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		var sector := _sector_at(event.position)
		if event.button_index == MOUSE_BUTTON_LEFT and sector >= 0:
			_choose(sector)
		elif event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT:
			close()
	accept_event()


func _choose(emote: int) -> void:
	close()
	chosen.emit(emote)


## El primer gesto va arriba y siguen como las agujas del reloj. -1 en el centro.
func _sector_at(point: Vector2) -> int:
	var from_center := point - CENTER
	if from_center.length() < DEAD_ZONE:
		return -1
	return posmod(roundi((from_center.angle() + PI / 2.0) / (TAU / COUNT)), COUNT)


func _tile_center(emote: int) -> Vector2:
	return (CENTER + Vector2.from_angle(emote * TAU / COUNT - PI / 2.0) * RADIUS).round()


func _draw() -> void:
	draw_circle(CENTER, RADIUS + 80.0, Color(0, 0, 0, 0.5), true, -1.0, true)
	for i in COUNT:
		var active := i == _hovered
		var center := _tile_center(i)
		var area := Rect2(center - TILE / 2.0, TILE)
		DrawUtil.plate(self, area.grow(5.0) if active else area, active)
		DrawUtil.window(self, area.grow(-10.0))
		var side := ICON_SIZE * 3.0
		draw_texture_rect_region(HUDAtlas.TEXTURE, Rect2(center - Vector2(side, side) / 2.0, Vector2(side, side)), icon(i))
		var corner := area.position + Vector2(17, 25)
		DrawUtil.text_centered(self, Fonts.plate, corner.x + 1, corner.y + 1, str(i + 1), 16, Color.BLACK)
		DrawUtil.text_centered(self, Fonts.plate, corner.x, corner.y, str(i + 1), 16, GameHUD.AMBER if active else GameHUD.BONE)
	DrawUtil.plate(self, Rect2(CENTER - Vector2(52, 24), Vector2(104, 48)))
	DrawUtil.text_centered(self, Fonts.plate, CENTER.x, CENTER.y + 7, "GESTOS", 18, GameHUD.BONE)
