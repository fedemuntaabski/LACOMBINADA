class_name EndMenu
extends Control
## El final de la partida, se gane o se pierda: cómo les fue y qué hacer ahora. En equipo muestra además con qué sale
## cada uno y quién falta para la revancha, que arranca sola cuando todos los que quedan dieron listo.

signal retry_requested
signal vehicles_requested
signal menu_requested

enum Choice { RETRY, VEHICLES, MENU }

## Espera a que se vea la explosión, y aparece de a poco. Hasta que está entero no se puede elegir nada: el que recién
## pierde todavía está apretando las teclas de manejar.
const WAIT := 0.6
const FADE := 0.7
const CENTER := 640.0
const BUTTON := Vector2(280, 62)
const BUTTON_GAP := 24.0
const MATE := Vector2(214, 104)
const MATE_GAP := 14.0

var game: Game

var _time := 0.0
var _selected := 0
var _state := 0


func _init(game_: Game) -> void:
	game = game_
	size = Screen.SCREEN_SIZE
	hide()


## Corre en cada cuadro desde que terminó la partida.
func step(delta: float) -> void:
	_time += delta
	show()
	modulate.a = 1.0 if FadeIn.instant else clampf((_time - WAIT) / FADE, 0.0, 1.0)
	var session := game.session
	var state := _selected + 1
	if session != null:
		state = hash(Vector4i(state, session.ready_mask * 256 + ceili(session.countdown), session.vehicles.decode_u32(0), session.crew.hash()))
	if state != _state:
		_state = state
		queue_redraw()


## La partida seguía: el anfitrión avisó que alguien quedó en pie.
func close() -> void:
	_time = 0.0
	hide()


func is_ready_to_choose() -> bool:
	return visible and (FadeIn.instant or _time >= WAIT + FADE)


func handle_key(key: Key) -> void:
	if not is_ready_to_choose():
		return
	match key:
		KEY_LEFT, KEY_A, KEY_UP, KEY_W:
			_select(maxi(0, _selected - 1))
		KEY_RIGHT, KEY_D, KEY_DOWN, KEY_S:
			_select(mini(Choice.size() - 1, _selected + 1))
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_press(_selected)
		KEY_R:
			_press(Choice.RETRY)
		KEY_ESCAPE:
			_press(Choice.MENU)


func _gui_input(event: InputEvent) -> void:
	if not is_ready_to_choose():
		return
	if event is InputEventMouseMotion:
		var hovered := _button_at(event.position)
		if hovered >= 0:
			_select(hovered)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_press(_button_at(event.position))


func _select(index: int) -> void:
	if _selected != index:
		_selected = index
		queue_redraw()


func _press(index: int) -> void:
	match index:
		Choice.RETRY:
			retry_requested.emit()
		Choice.VEHICLES:
			vehicles_requested.emit()
		Choice.MENU:
			menu_requested.emit()


func button_rect(index: int) -> Rect2:
	var width := BUTTON.x * Choice.size() + BUTTON_GAP * (Choice.size() - 1)
	return Rect2(Vector2(CENTER - width / 2.0 + index * (BUTTON.x + BUTTON_GAP), 440.0 if game.session == null else 484.0), BUTTON)


func _button_at(point: Vector2) -> int:
	for i in Choice.size():
		if button_rect(i).has_point(point):
			return i
	return -1


func _label(index: int) -> String:
	match index:
		Choice.VEHICLES:
			return "ELEGIR VEHÍCULO"
		Choice.MENU:
			return "MENÚ"
	var session := game.session
	if session == null:
		return "REINTENTAR"
	if session.crew.size() < 2:
		return "BUSCAR OTRO EQUIPO"
	return "SACAR EL LISTO" if session.is_ready(session.slot) else "REVANCHA"


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Screen.SCREEN_SIZE), Color(0, 0, 0, 0.45 if game.is_won else 0.72))
	var title := "¡GANASTE!" if game.is_won else "GAME OVER"
	var color := GameHUD.AMBER if game.is_won else Screen.RED
	var top := 310.0 if game.session == null else 200.0
	DrawUtil.text_centered(self, Fonts.impact, CENTER + 4, top + 4, title, 84, color.darkened(0.6))
	DrawUtil.text_centered(self, Fonts.impact, CENTER, top, title, 84, color)
	_outlined(top + 48, _reason(), 22, Screen.TEXT)
	_outlined(top + 84, "OLEADA %d   ·   %d BAJAS   ·   NIVEL %d" % [game.enemies.current_wave, game.enemies.total_kills, game.player.level], 24, GameHUD.AMBER)
	if game.session != null:
		_draw_crew(game.session)
	for i in Choice.size():
		DrawUtil.button(self, button_rect(i), _label(i), i == _selected, 24)
	_outlined(button_rect(0).end.y + 34, "← →  y ENTER para elegir   ·   R: %s   ·   ESC: menú" % _label(Choice.RETRY).to_lower(), 16, Screen.MUTED_TEXT)


func _reason() -> String:
	if game.is_won:
		return "Limpiaste el estacionamiento: no quedó un zombi en pie"
	if game.session != null:
		return "No quedó nadie en pie"
	var vehicle := game.player.vehicle
	var article := "La" if vehicle.type in [Vehicle.Type.PICKUP, Vehicle.Type.MOTORCYCLE] else "El"
	return "%s %s no aguantó más" % [article, vehicle.name.to_lower()]


func _draw_crew(session: CoopSession) -> void:
	var width := MATE.x * session.crew.size() + MATE_GAP * (session.crew.size() - 1)
	for i in session.crew.size():
		_draw_mate(session, session.crew[i], Rect2(Vector2(CENTER - width / 2.0 + i * (MATE.x + MATE_GAP), 312), MATE))
	var hint := "FALTA QUE DEN LISTO:  " + session.waiting_for()
	if session.crew.size() < 2:
		hint = "SE FUERON TODOS"
	elif session.countdown >= 0.0:
		hint = "LA REVANCHA EMPIEZA EN %d" % ceili(session.countdown)
	elif session.waiting_for().is_empty():
		hint = "ESTÁN TODOS LISTOS"
	_outlined(456, hint, 22, LobbyScreen.READY_COLOR if session.countdown >= 0.0 else GameHUD.BONE)


## Con qué sale en la revancha y si ya dio listo.
func _draw_mate(session: CoopSession, who: int, area: Rect2) -> void:
	DrawUtil.plate(self, area, who == session.slot)
	var photo := Rect2(area.position + Vector2(10, 10), Vector2(76, 84))
	DrawUtil.window(self, photo)
	var vehicle := Vehicle.of(session.vehicles[who])
	vehicle.draw_on(self, photo.get_center(), photo.size.y / 146.0, Truck.PAINTS[who])
	var x := photo.end.x + 12.0
	draw_string(Fonts.plate, Vector2(x, area.position.y + 32), "VOS" if who == session.slot else Truck.NAMES[who], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Truck.PAINTS[who].clamp().lightened(0.2))
	draw_string(Fonts.plate, Vector2(x, area.position.y + 58), vehicle.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, GameHUD.BONE)
	var is_ready := session.is_ready(who)
	draw_string(Fonts.plate, Vector2(x, area.position.y + 86), "LISTO" if is_ready else "TODAVÍA NO", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, LobbyScreen.READY_COLOR if is_ready else Screen.MUTED_TEXT)


## Al ganar el fondo queda claro: el contorno separa las letras del piso.
func _outlined(baseline: float, text: String, font_size: int, color: Color) -> void:
	var width := Fonts.plate.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var at := Vector2(CENTER - width / 2.0, baseline)
	draw_string_outline(Fonts.plate, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color(0.05, 0.03, 0.03, 0.8))
	draw_string(Fonts.plate, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
