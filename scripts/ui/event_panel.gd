class_name EventPanel
extends Control
## Lo que está cambiando las reglas ahora: el evento, la noche y los premios con reloj. Un renglón por cosa.

const CORNER := Vector2(16, 214)
const ROW := 23.0
const WIDTH := 270.0
const FONT_SIZE := 15
const BOOST_COLOR := Color(0.45, 0.8, 1.0)

var events: EventManager

var _state := 0
var _rows := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	var state := hash(Vector4i(events.current * 100 + ceili(events.time_left), events.boon * 10 + events.bane,
			ceili(events.damage_time), ceili(events.rate_time)))
	if state != _state:
		_state = state
		queue_redraw()


func _draw() -> void:
	_rows = 0
	if events.current != EventManager.NONE:
		_row(EventManager.NAMES[events.current], GameHUD.AMBER, events.time_left)
	if events.boon != EventManager.NONE:
		_row(EventManager.BOON_NAMES[events.boon], GameHUD.GREEN.lightened(0.25))
	if events.bane != EventManager.NONE:
		_row(EventManager.BANE_NAMES[events.bane], GameHUD.RED.lightened(0.25))
	if events.damage_time > 0.0:
		_row("Daño x%d" % roundi(GameConfig.MISSION_DAMAGE), BOOST_COLOR, events.damage_time)
	if events.rate_time > 0.0:
		_row("+%d %% de cadencia" % roundi((GameConfig.MISSION_RATE - 1.0) * 100.0), BOOST_COLOR, events.rate_time)


func _row(text: String, color: Color, seconds := 0.0) -> void:
	var area := Rect2(CORNER + Vector2(0, _rows * ROW), Vector2(WIDTH, ROW - 3.0))
	_rows += 1
	DrawUtil.rect(self, area, Color(0.04, 0.05, 0.04, 0.72))
	DrawUtil.rect(self, Rect2(area.position, Vector2(5, area.size.y)), color)
	var baseline := area.end.y - 5.0
	draw_string(Fonts.plate, Vector2(area.position.x + 14.0, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, color)
	if seconds > 0.0:
		var time := "%d s" % ceili(seconds)
		var width := Fonts.plate.get_string_size(time, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		draw_string(Fonts.plate, Vector2(area.end.x - width - 10.0, baseline), time, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, GameHUD.BONE)
