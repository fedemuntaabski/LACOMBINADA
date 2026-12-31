class_name PauseMenu
extends FadeIn
## Menú de pausa, con las estadísticas de la partida.

signal resume_requested
signal restart_requested
signal options_requested
signal menu_requested

const MENU := Rect2(340, 70, 600, 580)
const STATS := Rect2(360, 160, 560, 280)
const BUTTON_SIZE := Vector2(250, 60)
const BUTTON_SPACING := 15.0
const LABELS: Array[String] = ["REANUDAR", "REINICIAR", "OPCIONES", "MENÚ PRINCIPAL"]
## En equipo la partida no se frena ni se reinicia.
const COMPANY_LABELS: Array[String] = ["VOLVER", "", "OPCIONES", "DEJAR AL EQUIPO"]
const TEXT := Color(220 / 255.0, 210 / 255.0, 200 / 255.0)

var in_company := false
var player: Player
var weapons: WeaponManager

var _selected := 0
var _scroll := 0.0
var _max_scroll := 0.0
var _stats := Control.new()


func _init() -> void:
	# Recorta el texto que se desplaza
	_stats.position = STATS.position + Vector2(5, 5)
	_stats.size = STATS.size - Vector2(10, 10)
	_stats.clip_contents = true
	_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stats.draw.connect(_draw_stats)
	add_child(_stats)
	hide()


func open() -> void:
	_selected = 0
	_scroll = 0.0
	Sound.set_music_dimmed(true)
	appear()
	_redraw()


func close() -> void:
	Sound.set_music_dimmed(false)
	hide()


func handle_key(key: Key) -> void:
	match key:
		KEY_LEFT, KEY_A:
			_selected -= _selected % 2
		KEY_RIGHT, KEY_D:
			_selected += 1 - _selected % 2
		KEY_UP, KEY_W:
			if _selected >= 2:
				_selected -= 2
			else:
				_scroll_by(-30.0)
		KEY_DOWN, KEY_S:
			if _selected < 2:
				_selected += 2
			else:
				_scroll_by(30.0)
		KEY_ENTER, KEY_SPACE:
			_press(_selected)
		KEY_ESCAPE:
			resume_requested.emit()
	_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var hovered := _button_at(event.position)
		if hovered >= 0 and hovered != _selected:
			_selected = hovered
			_redraw()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_press(_button_at(event.position))
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_scroll_by(-40.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_scroll_by(40.0)


func _press(index: int) -> void:
	match index:
		0:
			resume_requested.emit()
		1:
			if not in_company:
				restart_requested.emit()
		2:
			options_requested.emit()
		3:
			menu_requested.emit()


func _scroll_by(amount: float) -> void:
	_scroll = clampf(_scroll + amount, 0.0, _max_scroll)
	_redraw()


func _redraw() -> void:
	queue_redraw()
	_stats.queue_redraw()


func _button_rect(index: int) -> Rect2:
	var first := Vector2(382.5, 495)
	var cell := Vector2(index % 2, index / 2)
	return Rect2(first + cell * (BUTTON_SIZE + Vector2(BUTTON_SPACING, BUTTON_SPACING)), BUTTON_SIZE)


func _button_at(point: Vector2) -> int:
	for i in LABELS.size():
		if _button_rect(i).has_point(point) and not _label(i).is_empty():
			return i
	return -1


func _label(index: int) -> String:
	return COMPANY_LABELS[index] if in_company else LABELS[index]


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color.from_rgba8(0, 0, 0, 200))
	DrawUtil.plate(self, MENU)
	var title := "LA PARTIDA SIGUE" if in_company else "PAUSA"
	DrawUtil.text_centered(self, Fonts.impact, 643, 143, title, 56, Color.from_rgba8(0, 0, 0, 200))
	DrawUtil.text_centered(self, Fonts.impact, 640, 140, title, 56, Screen.RED)
	DrawUtil.window(self, STATS)
	for i in LABELS.size():
		if not _label(i).is_empty():
			DrawUtil.button(self, _button_rect(i), _label(i), i == _selected, 22)


func _draw_stats() -> void:
	var y := 15.0 - _scroll
	var start := y
	y = _heading(y, "JUGADOR")
	y = _stat(15, y, "Nivel:", str(player.level))
	y = _stat(15, y, "Experiencia:", "%d / %d" % [player.current_xp, player.xp_to_next_level])
	y = _stat(15, y, "Salud:", "%.0f / %.0f" % [player.health, player.max_health])
	y = _stat(15, y, "Combustible:", "%.0f / %.0f" % [player.fuel, player.max_fuel])
	y = _stat(15, y, "Velocidad:", "%.0f" % player.speed)
	if not player.relics.is_empty():
		y = _heading(y + 20, "RELIQUIAS")
		for type in player.relics:
			_text(Fonts.bold, 15, y, UpgradeOption.RELICS[type][0], 16, UpgradeMenu.GOLD)
			_text(Fonts.regular, 25, y + 20, UpgradeOption.RELICS[type][1], 13, TEXT)
			y += 48
	y = _heading(y + 20, "ARMAS")
	for weapon in weapons.weapons:
		_text(Fonts.bold, 15, y, weapon.get_name(), 16, GameHUD.AMBER)
		y = _stat(25, y + 20, "Daño:", _decimal("%.1f" % weapon.damage))
		y = _stat(25, y, "Cadencia:", _decimal("%.2f/s" % (1.0 / weapon.fire_delay)))
		y = _stat(25, y, "Rango:", "%.0f" % weapon.attack_range)
		y = _stat(25, y, "Nivel:", str(weapon.level)) + 15
	y = _heading(y + 10, "ESTADÍSTICAS")
	y = _stat(15, y, "Disparos realizados:", str(weapons.shots_fired))
	y = _stat(15, y, "Disparos acertados:", str(weapons.shots_hit))
	y = _stat(15, y, "Precisión:", _decimal("%.1f%%" % weapons.accuracy()))
	y = _stat(15, y, "Proyectiles activos:", str(weapons.projectile_count()))
	_max_scroll = maxf(0.0, y - start - STATS.size.y + 40.0)
	var middle := STATS.size.x / 2.0 - 5.0
	if _scroll > 0.0:
		_draw_arrow(Vector2(middle, 5), 10)
	if _scroll < _max_scroll:
		_draw_arrow(Vector2(middle, STATS.size.y - 15), -10)


func _draw_arrow(tip: Vector2, height: float) -> void:
	var points := PackedVector2Array([tip, tip + Vector2(-10, height), tip + Vector2(10, height)])
	_stats.draw_colored_polygon(points, Screen.RED)
	points.append(tip)
	_stats.draw_polyline(points, TEXT, 1.0, true)


func _heading(y: float, text: String) -> float:
	_text(Fonts.plate, 15, y, text, 18, TEXT)
	return y + 25


func _stat(x: float, y: float, label: String, value: String) -> float:
	_text(Fonts.regular, x, y, label, 14, TEXT)
	var width := Fonts.regular.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	_text(Fonts.regular, x + width + 10, y, value, 14, GameHUD.AMBER)
	return y + 20


func _text(font: Font, x: float, y: float, text: String, font_size: int, color: Color) -> void:
	_stats.draw_string(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _decimal(text: String) -> String:
	return text.replace(".", ",")
