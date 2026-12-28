class_name LobbyScreen
extends Screen
## Jugar en equipo: buscar una partida, armar una sala privada o entrar a una, y la espera hasta que arranca.

enum Choice { SEARCH, CREATE, JOIN }

const CHOICES: Array[String] = ["Buscar partida", "Crear sala privada", "Entrar con un código"]
const BUTTON_SIZE := Vector2(420, 62)
const CODE_LETTERS := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
const CODE_SIZE := 5
const CARD := Vector2(188, 292)
const CARD_GAP := 12.0
const CARDS := Vector2(34, 206)
const CHAT := Rect2(838, 206, 408, 292)
const CHAT_ENTRY := Rect2(850, 452, 384, 34)
const CHAT_WIDTH := 372.0
const START_BUTTON := Rect2(660, 560, 300, 58)
const COPY_BUTTON := Rect2(320, 560, 300, 58)
## Mientras no se puede empezar, queda solo y en el medio.
const LONE_COPY_BUTTON := Rect2(490, 560, 300, 58)
const COPIED_TIME := 2.0

var session: CoopSession

var _selected := 0
var _typing := false
var _typed := ""
var _copied := 0.0
## Lo que se está escribiendo en la charla.
var _chatting := false
var _draft := ""


func _init(coop: CoopSession) -> void:
	super()
	session = coop
	session.changed.connect(queue_redraw)


func _process(delta: float) -> void:
	super(delta)
	if _copied > 0.0:
		_copied -= delta
		set_process(true)
		queue_redraw()


func handle_key(key: Key) -> void:
	if _chatting:
		_handle_chat_key(key)
	elif session.state != CoopSession.State.IDLE:
		match key:
			KEY_LEFT, KEY_A:
				_switch_vehicle(-1)
			KEY_RIGHT, KEY_D:
				_switch_vehicle(1)
			KEY_T:
				_chatting = session.state == CoopSession.State.WAITING
			KEY_ESCAPE:
				session.leave()
			KEY_ENTER, KEY_KP_ENTER:
				_start()
			KEY_C:
				_copy()
	elif _typing:
		_type(key)
	else:
		match key:
			KEY_ESCAPE:
				back_requested.emit()
			KEY_UP, KEY_W:
				_selected = maxi(0, _selected - 1)
			KEY_DOWN, KEY_S:
				_selected = mini(CHOICES.size() - 1, _selected + 1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_choose(_selected)
	queue_redraw()


func is_writing() -> bool:
	return _chatting and session.state == CoopSession.State.WAITING


func write(letter: String) -> void:
	if _draft.length() < CoopSession.CHAT_LENGTH:
		_draft += letter
		queue_redraw()


func _handle_chat_key(key: Key) -> void:
	match key:
		KEY_ESCAPE:
			_chatting = false
			_draft = ""
		KEY_BACKSPACE:
			_draft = _draft.left(-1)
		KEY_ENTER, KEY_KP_ENTER:
			session.say(_draft)
			_chatting = false
			_draft = ""


func _switch_vehicle(step: int) -> void:
	if session.state != CoopSession.State.WAITING:
		return
	Settings.vehicle = posmod(Settings.vehicle + step, Vehicle.ALL.size())
	Settings.save_to()
	session.pick_vehicle(Settings.vehicle)


func _type(key: Key) -> void:
	if key == KEY_ESCAPE:
		_typing = false
	elif key == KEY_BACKSPACE:
		_typed = _typed.left(-1)
	elif key >= KEY_KP_0 and key <= KEY_KP_9:
		_add_letter(str(key - KEY_KP_0))
	elif key >= KEY_0 and key <= KEY_Z:
		_add_letter(char(key))
	if _typed.length() == CODE_SIZE:
		_typing = false
		session.join_room(_typed)


func _add_letter(letter: String) -> void:
	if letter in CODE_LETTERS:
		_typed += letter


func _choose(index: int) -> void:
	session.problem = ""
	match index:
		Choice.SEARCH:
			session.search()
		Choice.CREATE:
			session.create_room()
		Choice.JOIN:
			_typing = true
			_typed = ""


## En una sala privada, el anfitrión decide cuándo.
func _can_start() -> bool:
	return session.state == CoopSession.State.WAITING and session.is_host() and not session.code.is_empty() and session.crew.size() > 1


func _copy_button() -> Rect2:
	return COPY_BUTTON if _can_start() else LONE_COPY_BUTTON


func _start() -> void:
	if _can_start():
		session.start()


func _copy() -> void:
	if not session.code.is_empty():
		session.link.copy_invitation(session.code)
		_copied = COPIED_TIME
		set_process(true)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var hovered := _choice_at(event.position)
		if hovered >= 0 and hovered != _selected:
			_selected = hovered
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if session.state == CoopSession.State.WAITING:
			_chatting = CHAT.has_point(event.position)
			var card := _card_rect(session.slot)
			if card.has_point(event.position):
				_switch_vehicle(-1 if event.position.x < card.get_center().x else 1)
		if START_BUTTON.has_point(event.position):
			_start()
		if _copy_button().has_point(event.position) and session.state == CoopSession.State.WAITING:
			_copy()
		elif _choice_at(event.position) >= 0:
			_choose(_choice_at(event.position))
		queue_redraw()


func _choice_rect(index: int) -> Rect2:
	return Rect2(Vector2((SCREEN_SIZE.x - BUTTON_SIZE.x) / 2.0, 250.0 + index * 80.0), BUTTON_SIZE)


func _choice_at(point: Vector2) -> int:
	if session.state == CoopSession.State.IDLE and not _typing:
		for i in CHOICES.size():
			if _choice_rect(i).has_point(point):
				return i
	return -1


func _draw() -> void:
	_draw_title("EN EQUIPO", 64, 120.0, 4.0, 0.6)
	match session.state:
		CoopSession.State.IDLE:
			if _typing:
				_draw_code_entry()
			else:
				_draw_choices()
		CoopSession.State.SEARCHING:
			_draw_message("Buscando una partida abierta…", "Suele tardar unos segundos")
		CoopSession.State.CONNECTING:
			_draw_message("Conectando…", "Puede tardar unos segundos")
		_:
			_draw_room()


func _draw_choices() -> void:
	_centered(Fonts.plate, 180.0, "Hasta cuatro vehículos contra la misma horda", 24, TEXT)
	if not session.problem.is_empty():
		_centered(Fonts.bold, 222.0, session.problem, 19, GameHUD.RED.lightened(0.3))
	for i in CHOICES.size():
		DrawUtil.button(self, _choice_rect(i), CHOICES[i].to_upper(), i == _selected, 26)
	_centered(Fonts.regular, 540.0, "Suben de nivel todos juntos y cada uno elige su mejora. A un compañero caído se lo levanta quedándose cerca.", 17, TEXT)
	_centered(Fonts.regular, 568.0, "Los navegadores se conectan directo entre sí, así que los demás podrían ver tu dirección de internet (IP).", 15, MUTED_TEXT)
	_draw_back_hint()


func _draw_code_entry() -> void:
	_centered(Fonts.plate, 250.0, "ESCRIBÍ EL CÓDIGO DE LA SALA", 28, GameHUD.AMBER)
	for i in CODE_SIZE:
		var box := Rect2(SCREEN_SIZE.x / 2.0 + (i - CODE_SIZE / 2.0) * 90.0 + 5.0, 300, 80, 96)
		DrawUtil.window(self, box)
		if i < _typed.length():
			DrawUtil.text_centered(self, Fonts.plate, box.get_center().x, box.position.y + 68, _typed[i], 52, GameHUD.BONE)
		elif i == _typed.length():
			DrawUtil.rect(self, Rect2(box.position + Vector2(20, 76), Vector2(40, 4)), GameHUD.AMBER)
	_draw_back_hint()


func _draw_message(message: String, detail: String) -> void:
	_centered(Fonts.plate, 340.0, message, 34, GameHUD.AMBER)
	_centered(Fonts.regular, 380.0, detail, 18, MUTED_TEXT)
	_draw_cancel_hint()


func _draw_room() -> void:
	if session.code.is_empty():
		_centered(Fonts.plate, 180.0, _wait_text(), 28, GameHUD.AMBER)
	else:
		_centered(Fonts.plate, 180.0, "CÓDIGO DE LA SALA:  " + session.code, 34, GameHUD.AMBER)
	for i in CoopSession.MAX_CREW:
		_draw_card(i, _card_rect(i))
	_draw_chat()
	if not session.code.is_empty():
		DrawUtil.button(self, _copy_button(), "¡COPIADA!" if _copied > 0.0 else "COPIAR INVITACIÓN", _copied > 0.0, 22)
		if _can_start():
			DrawUtil.button(self, START_BUTTON, "EMPEZAR", true, 26)
		else:
			_centered(Fonts.regular, 538.0, "Pasales el código o la invitación a tus amigos", 18, TEXT)
	_draw_cancel_hint()


func _wait_text() -> String:
	if session.countdown >= 0.0:
		return "EMPIEZA EN %d" % ceili(session.countdown)
	if session.is_host():
		return "ESPERANDO QUE SE SUME ALGUIEN…"
	return "EL ANFITRIÓN YA EMPIEZA…"


func _card_rect(index: int) -> Rect2:
	return Rect2(CARDS + Vector2(index * (CARD.x + CARD_GAP), 0), CARD)


func _draw_card(index: int, area: Rect2) -> void:
	var is_mine := index == session.slot
	if index not in session.crew:
		DrawUtil.plate(self, area)
		DrawUtil.window(self, area.grow(-14.0))
		DrawUtil.text_centered(self, Fonts.plate, area.get_center().x, area.get_center().y + 8.0, "LIBRE", 24, MUTED_TEXT)
		return
	var vehicle := Vehicle.of(session.vehicles[index])
	VehicleCard.draw(self, area, vehicle, vehicle.name, Truck.PAINTS[index], is_mine, true)
	var title := "VOS" if is_mine else Truck.NAMES[index]
	DrawUtil.text_centered(self, Fonts.plate, area.get_center().x, area.end.y - 14.0, title, 20, Truck.PAINTS[index].clamp().lightened(0.2))
	if is_mine:
		for side: float in [-1.0, 1.0]:
			var tip := Vector2(area.get_center().x + side * 78.0, area.position.y + 82.0)
			draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-side * 14.0, -13), tip + Vector2(-side * 14.0, 13)]), GameHUD.AMBER)


func _draw_chat() -> void:
	DrawUtil.plate(self, CHAT)
	draw_string(Fonts.plate, CHAT.position + Vector2(18, 28), "CHARLA", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, GameHUD.AMBER)
	var y := CHAT_ENTRY.position.y - 12.0
	# De abajo para arriba: lo último siempre se ve entero
	for i in range(session.chat.size() - 1, -1, -1):
		var who := session.chat_slots[i]
		var name_text := ("VOS" if who == session.slot else Truck.NAMES[who]) + ":  "
		var text := name_text + session.chat[i]
		var height := Fonts.regular.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, CHAT_WIDTH, 16).y
		y -= height
		if y < CHAT.position.y + 34.0:
			break
		var at := Vector2(CHAT_ENTRY.position.x + 4.0, y + Fonts.regular.get_ascent(16))
		draw_multiline_string(Fonts.regular, at, text, HORIZONTAL_ALIGNMENT_LEFT, CHAT_WIDTH, 16, -1, TEXT)
		draw_string(Fonts.regular, at, name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Truck.PAINTS[who].clamp().lightened(0.2))
		y -= 5.0
	DrawUtil.window(self, CHAT_ENTRY)
	var entry := _draft + "|" if _chatting else "Tocá T o hacé clic acá para escribir"
	var width := CHAT_ENTRY.size.x - 20.0
	while Fonts.regular.get_string_size(entry, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > width:
		entry = entry.substr(1)
	draw_string(Fonts.regular, CHAT_ENTRY.position + Vector2(10, 23), entry, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, TEXT if _chatting else MUTED_TEXT)


func _draw_cancel_hint() -> void:
	_centered(Fonts.italic, SCREEN_SIZE.y - 40.0, "Presioná ESC para cancelar", 18, MUTED_TEXT)


func _centered(font: Font, baseline: float, text: String, font_size: int, color: Color) -> void:
	DrawUtil.text_centered(self, font, SCREEN_SIZE.x / 2.0, baseline, text, font_size, color)
