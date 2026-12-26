class_name GameHUD
extends Control
## Vida, combustible y experiencia, y los avisos de la partida.

const PANEL := preload("res://assets/img/hud.png")
const PANEL_RECT := Rect2(20, 20, 307, 307)
const HEALTH_BAR := Rect2(92, 105, 164, 20)
const FUEL_BAR := Rect2(98, 168, 159, 20)
const XP_BAR := Rect2(92, 230, 160, 20)
const CENTER := 640.0

var player: Player
var enemies: EnemyManager
## Oleada, bajas y vida del jefe: se muestran con F3.
var show_wave_info := false

var _drawn_state := []


func _process(_delta: float) -> void:
	# Solo se redibuja si cambió algo de lo que muestra
	var state := [int(player.health / player.max_health * HEALTH_BAR.size.x), int(player.fuel / player.max_fuel * FUEL_BAR.size.x),
			int(player.xp_progress() * XP_BAR.size.x), player.alive, player.has_fuel(), _blink_on() if _is_blinking() else true, show_wave_info]
	if show_wave_info:
		state.append_array([enemies.current_wave, enemies.total_kills, enemies.enemies.size(), enemies.boss.health if enemies.boss else 0.0])
	if state != _drawn_state:
		_drawn_state = state
		queue_redraw()


func _is_blinking() -> bool:
	return not player.alive or not player.has_fuel()


func _blink_on() -> bool:
	return (Time.get_ticks_msec() / 500) % 2 == 0


func _draw() -> void:
	draw_texture_rect(PANEL, PANEL_RECT, false)
	_draw_bar(HEALTH_BAR, player.health / player.max_health, Color.from_rgba8(139, 37, 37, 220))
	_draw_bar(FUEL_BAR, player.fuel / player.max_fuel, Color.from_rgba8(139, 90, 43, 220))
	_draw_bar(XP_BAR, player.xp_progress(), Color.from_rgba8(100, 100, 100, 220))
	if not player.alive:
		_draw_game_over()
	elif not player.has_fuel():
		_draw_no_fuel()
	if show_wave_info:
		_draw_wave_info()


func _draw_bar(rect: Rect2, ratio: float, color: Color) -> void:
	draw_rect(Rect2(rect.position, Vector2(int(ratio * rect.size.x), rect.size.y)), color)


func _draw_game_over() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color.from_rgba8(0, 0, 0, 180))
	DrawUtil.text_centered(self, Fonts.bold, CENTER + 3, 323, "GAME OVER", 48, Color.BLACK)
	DrawUtil.text_centered(self, Fonts.bold, CENTER, 320, "GAME OVER", 48, Color(1, 0, 0))
	DrawUtil.text_centered(self, Fonts.regular, CENTER, 360, "Te has quedado sin salud", 18, Color.WHITE)
	if _blink_on():
		var text := "Presiona R para reiniciar"
		var width := Fonts.bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		DrawUtil.round_rect(self, Rect2(CENTER - width / 2.0 - 15, 380, width + 30, 40), 5,
				Color.from_rgba8(50, 50, 50, 200), Color.from_rgba8(100, 200, 100), 1)
		DrawUtil.text_centered(self, Fonts.bold, CENTER, 408, text, 20, Color.from_rgba8(100, 255, 100))


func _draw_no_fuel() -> void:
	var text := "¡SIN COMBUSTIBLE!"
	var width := Fonts.bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	DrawUtil.round_rect(self, Rect2(CENTER - width / 2.0 - 10, 595, width + 20, 35), 5, Color.from_rgba8(0, 0, 0, 150))
	if _blink_on():
		DrawUtil.text_centered(self, Fonts.bold, CENTER, 620, text, 24, Color(1, 0, 0))


func _draw_wave_info() -> void:
	var corner := Vector2(1130, 30)
	for shadow: bool in [true, false]:
		var offset := Vector2.ONE if shadow else Vector2.ZERO
		var color := Color.BLACK if shadow else Color.WHITE
		_text(corner + offset, "Oleada: %d" % enemies.current_wave, 16, color)
		_text(corner + offset + Vector2(0, 20), "Kills: %d" % enemies.total_kills, 16, color)
	if enemies.boss != null and enemies.boss.alive:
		_text(corner + Vector2(-40, 40), "★ ¡JEFE ACTIVO! ★", 18, Color.from_rgba8(218, 165, 32))
		_text(corner + Vector2(-10, 58), "Salud: %d%%" % int(enemies.boss.health / enemies.boss.max_health * 100.0), 14, Color(1, 0, 0))
	else:
		_text(corner + Vector2(0, 40), "Enemigos: %d" % enemies.enemies.size(), 16, Color.from_rgba8(255, 200, 0))


func _text(at: Vector2, text: String, font_size: int, color: Color) -> void:
	draw_string(Fonts.bold, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
