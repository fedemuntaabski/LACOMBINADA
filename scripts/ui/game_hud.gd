class_name GameHUD
extends Control
## El tablero de la camioneta (combustible, blindaje, testigos y hora), la experiencia, la oleada, las armas y los avisos.
##
## Está partido en capas para redibujar poco: las chapas casi nunca cambian, y las agujas y los números
## solo cuando se mueve lo que muestran.

## Cada píxel de las chapas ocupa dos de la pantalla.
const PIXEL := 2.0
const DASHBOARD := Vector2(16, 552)
const XP := Vector2(404, 12)
const WAVE := Vector2(1088, 12)
const BOSS := Vector2(396, 52)
const SLOT := Vector2(1200, 640)
const SLOT_STEP := 70.0
const CENTER := 640.0

## Ventanas de las chapas, en píxeles de la chapa.
const HEALTH_BAR := Rect2(82, 18, 80, 12)
const XP_BAR := Rect2(34, 5, 196, 6)
const BOSS_BAR := Rect2(6, 5, 232, 6)
const GAUGE_CENTER := Vector2(38, 38)

const BONE := Color(0.81, 0.78, 0.7)
const AMBER := Color(0.92, 0.64, 0.22)
const RED := Color(0.8, 0.2, 0.14)
const GREEN := Color(0.46, 0.66, 0.32)
const LAMP_OFF := Color(1, 1, 1, 0.09)
const ICON_SIZE := Vector2(24, 18)
const LOW_FUEL := 0.2
const LOW_HEALTH := 0.3
## Marco del arma que ya tiene su mejora especial.
const SPECIAL_SLOT := Color(1.25, 0.95, 1.6)
const BANNER_TIME := 2.4
## El cartel de derrota espera a que se vea la explosión, y aparece de a poco.
const DEFEAT_WAIT := 0.6
const DEFEAT_FADE := 0.7

var player: Player
var enemies: EnemyManager
var weapons: WeaponManager
var day: DayCycle

var _plates := _layer(_draw_plates, true)
var _dials := _layer(_draw_dials, true)
var _texts := _layer(_draw_texts)
var _vignette := _layer(_draw_vignette)
var _banner := _layer(_draw_banner)
var _notices := _layer(_draw_notices)

var _plates_state := 0
var _dials_state := 0
var _texts_state := 0
var _notices_state := 0
## La vida que muestra la barra: baja de a poco detrás de la real.
var _lagging_health := 0.0
var _last_health := 0.0
var _hurt := 0.0
var _banner_text := ""
var _banner_left := 0.0
var _announced_wave := 0
var _was_night := false
var _defeat_time := 0.0


func _ready() -> void:
	for layer: Control in [_vignette, _plates, _dials, _texts, _banner, _notices]:
		add_child(layer)
	_vignette.hide()
	_banner.hide()


func _layer(draw_function: Callable, pixelated := false) -> Control:
	var layer := Control.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if pixelated:
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layer.draw.connect(draw_function.bind(layer))
	return layer


func _process(delta: float) -> void:
	if _last_health == 0.0:
		_last_health = player.health
		_lagging_health = player.health
	_update_hurt(delta)
	_update_banner(delta)
	if not player.alive:
		_defeat_time += delta
		_notices.modulate.a = 1.0 if FadeIn.instant else clampf((_defeat_time - DEFEAT_WAIT) / DEFEAT_FADE, 0.0, 1.0)
	var health := ceili(player.health)
	var blink := int(_blink_on())
	var warnings := int(_is_health_low()) * blink + int(_is_fuel_low()) * blink * 2 + int(day.is_night()) * 4
	_plates_state = _refresh(_plates, _plates_state, hash(weapons.weapons.size() + (100 if enemies.boss else 0) + player.specials.size() * 1000 + _special_weapons() * 100000))
	_dials_state = _refresh(_dials, _dials_state, hash(Vector4i(int(_lagging_health * 2.0) * 4000 + int(player.health * 2.0),
			int(player.fuel / player.max_fuel * 240.0) * 10 + warnings, int(player.xp_progress() * 392.0),
			int(enemies.boss.health) if enemies.boss else -1)))
	var levels := 0
	for weapon in weapons.weapons:
		levels = levels * 64 + weapon.type * 100 + weapon.level
	_texts_state = _refresh(_texts, _texts_state, hash(Vector4i(health * 10000 + int(player.max_health), player.level * 1000 + enemies.current_wave,
			enemies.total_kills, levels)) ^ hash(day.clock_tens()) ^ (1 if enemies.boss else 0))
	_notices_state = _refresh(_notices, _notices_state, 1 + int(player.alive) + int(player.has_fuel()) * 2 + blink * 4 * int(not player.alive or not player.has_fuel()))


## Redibuja la capa si cambió lo que muestra.
func _refresh(layer: Control, before: int, now: int) -> int:
	if now != before:
		layer.queue_redraw()
	return now


func _update_hurt(delta: float) -> void:
	if player.health < _last_health:
		_hurt = minf(0.55, _hurt + (_last_health - player.health) * 0.045)
	_last_health = player.health
	_lagging_health = maxf(player.health, _lagging_health - player.max_health * 0.45 * delta)
	_hurt = maxf(0.0, _hurt - delta * 1.1)
	var pulse := 0.0
	if _is_health_low() and player.alive:
		pulse = 0.26 + 0.12 * sin(Time.get_ticks_msec() * 0.006)
	_vignette.visible = _hurt > 0.0 or pulse > 0.0
	_vignette.modulate.a = maxf(_hurt, pulse)


func _update_banner(delta: float) -> void:
	if enemies.current_wave != _announced_wave:
		_announced_wave = enemies.current_wave
		var is_boss := Boss.type_for_wave(_announced_wave) >= 0
		_announce("OLEADA %d%s" % [_announced_wave, " · JEFE" if is_boss else ""])
	elif day.is_night() != _was_night:
		_was_night = day.is_night()
		_announce("CAE LA NOCHE" if _was_night else "AMANECE")
	if _banner_left > 0.0:
		_banner_left -= delta
		_banner.visible = _banner_left > 0.0 and player.alive
		_banner.modulate.a = clampf(minf(_banner_left / 0.7, (BANNER_TIME - _banner_left) / 0.2), 0.0, 1.0)


func _announce(text: String) -> void:
	_banner_text = text
	_banner_left = BANNER_TIME
	_banner.queue_redraw()


func _is_health_low() -> bool:
	return player.health < player.max_health * LOW_HEALTH


func _is_fuel_low() -> bool:
	return player.fuel < player.max_fuel * LOW_FUEL


func _blink_on() -> bool:
	return (Time.get_ticks_msec() / 400) % 2 == 0


func _special_weapons() -> int:
	var count := 0
	for weapon in weapons.weapons:
		count += int(weapon.special)
	return count


func _slot(index: int) -> Vector2:
	return SLOT - Vector2(index * SLOT_STEP, 0)


## Pieza de hud.png con la esquina en `corner`.
func _piece(layer: Control, region: Rect2, corner: Vector2, color := Color.WHITE) -> void:
	layer.draw_texture_rect_region(HUDAtlas.TEXTURE, Rect2(corner, region.size * PIXEL), region, color)


static func weapon_icon(type: Weapon.Type) -> Rect2:
	return Rect2(HUDAtlas.WEAPONS.position + Vector2(type * ICON_SIZE.x, 0), ICON_SIZE)


func _draw_plates(layer: Control) -> void:
	_piece(layer, HUDAtlas.DASHBOARD, DASHBOARD)
	_piece(layer, HUDAtlas.XP, XP)
	_piece(layer, HUDAtlas.WAVE, WAVE)
	_piece(layer, HUDAtlas.ICON_SKULL, WAVE + Vector2(22, 50), BONE)
	for i in weapons.weapons.size():
		_piece(layer, HUDAtlas.SLOT, _slot(i), SPECIAL_SLOT if weapons.weapons[i].special else Color.WHITE)
		_piece(layer, weapon_icon(weapons.weapons[i].type), _slot(i) + Vector2(8, 7))
	for i in player.specials.size():
		_piece(layer, UpgradeMenu.special_icon(player.specials[i]), DASHBOARD + Vector2(i * 54, -44))
	if enemies.boss != null:
		_piece(layer, HUDAtlas.BOSS, BOSS)


func _draw_dials(layer: Control) -> void:
	_draw_bar(layer, DASHBOARD, HEALTH_BAR, _lagging_health / player.max_health, BONE)
	var health := player.health / player.max_health
	_draw_bar(layer, DASHBOARD, HEALTH_BAR, health, RED if _is_health_low() else AMBER if health < 0.6 else GREEN)
	# Divisiones cada 25 puntos: al mejorar el blindaje se agregan
	for i in range(1, ceili(player.max_health / 25.0)):
		var x := HEALTH_BAR.position.x + roundf(HEALTH_BAR.size.x * i * 25.0 / player.max_health)
		layer.draw_rect(Rect2(DASHBOARD + Vector2(x, HEALTH_BAR.position.y) * PIXEL, Vector2(PIXEL, HEALTH_BAR.size.y * PIXEL)), Color(0, 0, 0, 0.45))
	_draw_bar(layer, XP, XP_BAR, player.xp_progress(), Color(0.3, 0.56, 0.72))
	if enemies.boss != null:
		_draw_bar(layer, BOSS, BOSS_BAR, enemies.boss.health / enemies.boss.max_health, RED)
	_draw_lamps(layer)
	_draw_needle(layer)


func _draw_bar(layer: Control, plate: Vector2, bar: Rect2, ratio: float, color: Color) -> void:
	var width := ceilf(clampf(ratio, 0.0, 1.0) * bar.size.x) * PIXEL
	var corner := plate + bar.position * PIXEL
	layer.draw_rect(Rect2(corner, Vector2(width, bar.size.y * PIXEL)), color)
	layer.draw_rect(Rect2(corner, Vector2(width, PIXEL)), color.lightened(0.3))
	layer.draw_rect(Rect2(corner + Vector2(0, (bar.size.y - 1.0) * PIXEL), Vector2(width, PIXEL)), color.darkened(0.35))


## Testigos: motor, combustible y luces.
func _draw_lamps(layer: Control) -> void:
	var blink := _blink_on()
	var corner := DASHBOARD + Vector2(83, 47) * PIXEL
	_piece(layer, HUDAtlas.ICON_ENGINE, corner + Vector2(0, 3), RED if _is_health_low() and blink else LAMP_OFF)
	_piece(layer, HUDAtlas.ICON_FUEL, corner + Vector2(24, 1), AMBER if _is_fuel_low() and blink else LAMP_OFF)
	_piece(layer, HUDAtlas.ICON_LIGHTS, corner + Vector2(43, 4), Color(0.42, 0.72, 0.92) if day.is_night() else LAMP_OFF)
	_piece(layer, HUDAtlas.ICON_MOON if day.is_night() else HUDAtlas.ICON_SUN, DASHBOARD + Vector2(123, 47) * PIXEL,
			Color(0.62, 0.74, 0.95) if day.is_night() else AMBER)


func _draw_needle(layer: Control) -> void:
	var center := DASHBOARD + (GAUGE_CENTER + Vector2(0.5, 0.5)) * PIXEL
	_piece(layer, HUDAtlas.ICON_FUEL, center + Vector2(-8, 24), Color(BONE, 0.55))
	var angle := deg_to_rad(150.0 + 240.0 * player.fuel / player.max_fuel)
	var direction := Vector2.from_angle(angle)
	layer.draw_line(center - direction * 10.0, center + direction * 46.0, Color.BLACK, 6.0)
	layer.draw_line(center - direction * 8.0, center + direction * 44.0, RED, 3.0)
	layer.draw_circle(center, 7.0, Color(0.1, 0.1, 0.09))
	layer.draw_circle(center, 5.0, Color(0.45, 0.46, 0.4))


func _draw_texts(layer: Control) -> void:
	_text(layer, DASHBOARD + Vector2(164, 28), "BLINDAJE", 15)
	_text_right(layer, DASHBOARD + Vector2(324, 28), "%d / %d" % [ceili(player.health), int(player.max_health)], 15)
	layer.draw_string(Fonts.mono, DASHBOARD + Vector2(271, 111), day.clock_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, AMBER)
	DrawUtil.text_centered(layer, Fonts.plate, XP.x + 34, XP.y + 23, "NIV %d" % player.level, 17, BONE)
	DrawUtil.text_centered(layer, Fonts.plate, WAVE.x + 88, WAVE.y + 42, "OLEADA %d" % enemies.current_wave, 24, AMBER)
	_text(layer, WAVE + Vector2(48, 67), "%d BAJAS" % enemies.total_kills, 18)
	for i in weapons.weapons.size():
		_draw_weapon(layer, _slot(i), weapons.weapons[i])
	if enemies.boss != null:
		var boss_name := "EL APLASTADOR" if enemies.boss is BruiserBoss else "EL INFECTADOR"
		_text_outlined(layer, BOSS.y + 52, boss_name, 20, RED.lightened(0.25))


func _draw_weapon(layer: Control, corner: Vector2, weapon: Weapon) -> void:
	DrawUtil.text_centered(layer, Fonts.plate, corner.x + 32, corner.y + 54, "NIV %d" % weapon.level, 12, BONE)


func _draw_vignette(layer: Control) -> void:
	layer.draw_texture_rect_region(HUDAtlas.TEXTURE, Rect2(0, 0, 1280, 720), HUDAtlas.VIGNETTE.grow(-0.5), Color(0.62, 0.03, 0.02))


func _draw_banner(layer: Control) -> void:
	_text_outlined(layer, 190, _banner_text, 46, BONE)


func _draw_notices(layer: Control) -> void:
	if not player.alive:
		_draw_game_over(layer)
	elif not player.has_fuel() and _blink_on():
		_text_outlined(layer, 610, "¡SIN COMBUSTIBLE!", 30, RED.lightened(0.15))


func _draw_game_over(layer: Control) -> void:
	layer.draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.72))
	DrawUtil.text_centered(layer, Fonts.impact, CENTER + 4, 314, "GAME OVER", 84, Screen.DARK_RED)
	DrawUtil.text_centered(layer, Fonts.impact, CENTER, 310, "GAME OVER", 84, Screen.RED)
	DrawUtil.text_centered(layer, Fonts.plate, CENTER, 362, "La camioneta no aguantó más", 22, Screen.TEXT)
	DrawUtil.text_centered(layer, Fonts.plate, CENTER, 400, "OLEADA %d   ·   %d BAJAS   ·   NIVEL %d" % [
			enemies.current_wave, enemies.total_kills, player.level], 24, AMBER)
	if _blink_on():
		DrawUtil.text_centered(layer, Fonts.plate, CENTER, 460, "PRESIONÁ R PARA VOLVER A EMPEZAR", 22, BONE)


func _text(layer: Control, at: Vector2, text: String, font_size: int) -> void:
	layer.draw_string(Fonts.plate, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, 0.8))
	layer.draw_string(Fonts.plate, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, BONE)


func _text_right(layer: Control, at: Vector2, text: String, font_size: int) -> void:
	_text(layer, at - Vector2(Fonts.plate.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x, 0), text, font_size)


## Texto suelto en el medio de la pantalla: el contorno lo separa del piso.
func _text_outlined(layer: Control, baseline: float, text: String, font_size: int, color: Color) -> void:
	var width := Fonts.plate.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var at := Vector2(CENTER - width / 2.0, baseline)
	layer.draw_string_outline(Fonts.plate, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, maxi(4, font_size / 5), Color(0.05, 0.03, 0.03, 0.9))
	layer.draw_string(Fonts.plate, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
