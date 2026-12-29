class_name GameHUD
extends Control
## El tablero de la camioneta (combustible, vida, testigos y hora), la experiencia, la oleada, las armas y los avisos.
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
## La lista de compañeros, y hasta dónde llegan las flechas que los señalan.
const CREW := Vector2(20, 16)
const CREW_STEP := 24.0
const POINTER_AREA := Rect2(30, 110, 1220, 430)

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
## Con menos que esto, una flecha señala el surtidor que conviene.
const SEEK_FUEL := 0.4
const LOW_HEALTH := 0.3
## Marco del arma que ya tiene su mejora especial.
const SPECIAL_SLOT := Color(1.25, 0.95, 1.6)
const EVOLVED_SLOT := Color(2.1, 1.5, 0.6)
const BANNER_TIME := 2.4
## El cartel que además explica algo queda más tiempo.
const LONG_BANNER_TIME := 4.0
## Cuánto queda el aviso de que llegó un mini jefe. Va debajo del cartel, para que no se tapen.
const ELITE_TIME := 3.4
const ELITE_LINE := 266.0
## El cartel de derrota espera a que se vea la explosión, y aparece de a poco.
const DEFEAT_WAIT := 0.6
const DEFEAT_FADE := 0.7

var game: Game
var player: Player
var enemies: EnemyManager
var weapons: WeaponManager
var day: DayCycle
var events: EventManager:
	set(value):
		events = value
		events.started.connect(func(kind: EventManager.Kind, _place: Vector2) -> void:
			announce(EventManager.NAMES[kind], EventManager.DETAILS[kind]))
		events.night_changed.connect(_on_night_changed)
		events.hunt_ended.connect(_on_hunt_ended)
		var panel := EventPanel.new()
		panel.events = events
		add_child(panel)
## Todas las camionetas. Con más de una se muestra cómo están los compañeros.
var trucks: Array[Truck] = []

var _plates := _layer(_draw_plates, true)
var _dials := _layer(_draw_dials, true)
var _texts := _layer(_draw_texts)
var _vignette := _layer(_draw_vignette)
var _banner := _layer(_draw_banner)
var _notices := _layer(_draw_notices)
var _crew := _layer(_draw_crew)
var _elites := _layer(_draw_elites)

var _plates_state := 0
var _dials_state := 0
var _texts_state := 0
var _notices_state := 0
## La vida que muestra la barra: baja de a poco detrás de la real.
var _lagging_health := 0.0
var _last_health := 0.0
var _hurt := 0.0
var _banner_text := ""
## Un renglón más chico, debajo.
var _banner_detail := ""
var _banner_time := BANNER_TIME
var _banner_left := 0.0
var _announced_wave := 0
## Qué parte de la pelea con el jefe de ahora ya se avisó.
var _announced_stage := 0
## Adónde manda el jefe a ir, si pide algo. INF si no.
var _goal := Vector2.INF
## Cuál de Enemy.ELITES llegó, y cuánto falta para que se vaya el aviso.
var _elite_index := 0
var _elite_left := 0.0
var _defeat_time := 0.0


func _ready() -> void:
	for layer: Control in [_vignette, _crew, _elites, _plates, _dials, _texts, _banner, _notices]:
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
	var points_to_fuel := game != null and player.alive and player.fuel < player.max_fuel * SEEK_FUEL
	_crew.visible = trucks.size() > 1 or points_to_fuel
	if _crew.visible:
		_crew.queue_redraw()
	var is_over := _is_over()
	_elite_left = maxf(0.0, _elite_left - delta)
	_goal = enemies.boss.goal_for(player.position) if enemies.boss != null and player.alive else Vector2.INF
	_elites.visible = not is_over and (not enemies.elites.is_empty() or _goal != Vector2.INF)
	if _elites.visible:
		_elites.queue_redraw()
	if is_over:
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
			enemies.total_kills, levels)) ^ hash(day.clock_tens()) ^ (1 + enemies.boss.type * 100 + enemies.boss.rank + enemies.boss.stage() * 50 + hash(enemies.boss.order()) if enemies.boss else 0))
	var rematch := 0
	if is_over and game != null and game.session != null:
		rematch = game.session.ready_mask + (ceili(game.session.countdown) + 1) * 16 + game.session.crew.size() * 128
	_notices_state = _refresh(_notices, _notices_state, rematch * 32 + 1 + int(is_over) + int(player.has_fuel()) * 2 + blink * 4 * int(is_over or not player.has_fuel())
			+ int(player.alive) * 8 + int(_is_waiting()) * 16)


func _is_over() -> bool:
	if _is_won():
		return true
	for truck in trucks:
		if truck.player.alive:
			return false
	return true


func _is_won() -> bool:
	return game != null and game.is_won


## Falta que los demás carguen, o que elijan su mejora.
func _is_waiting() -> bool:
	return game != null and game.session != null and game.is_paused() and not game.upgrade_menu.visible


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
		if _announced_wave == GameConfig.FINAL_WAVE:
			announce("OLEADA FINAL", "Queda uno solo: el que cuida el estacionamiento. Si cae, ganás")
		else:
			announce("OLEADA %d%s" % [_announced_wave, " · JEFE" if is_boss else ""])
	var stage := enemies.boss.stage() if enemies.boss != null else 0
	if stage > _announced_stage:
		announce(enemies.boss.stage_title(), enemies.boss.stage_hint())
	_announced_stage = stage
	if _banner_left > 0.0:
		_banner_left -= delta
		_banner.visible = _banner_left > 0.0 and player.alive and not _is_won()
		_banner.modulate.a = clampf(minf(_banner_left / 0.7, (_banner_time - _banner_left) / 0.2), 0.0, 1.0)


func _on_hunt_ended(caught: bool) -> void:
	if caught:
		announce("¡CAYÓ EL MINI JEFE!", "Dejó chatarra para reparar")
	else:
		announce("SE ENOJÓ EL MINI JEFE", "Sigue suelto y ahora va %d %% más rápido" % roundi((GameConfig.EVENT_HUNT_ANGER - 1.0) * 100.0))


func _on_night_changed(boon: int) -> void:
	if boon == EventManager.NONE:
		announce("AMANECE")
	else:
		announce("CAE LA NOCHE", "A favor: %s     En contra: %s" % [EventManager.BOON_NAMES[boon].to_lower(), EventManager.NIGHT_DRAWBACK.to_lower()])


## Con una explicación debajo queda más tiempo, para que se llegue a leer.
func announce(text: String, detail := "") -> void:
	_banner_text = text
	_banner_detail = detail
	_banner_time = BANNER_TIME if detail.is_empty() else LONG_BANNER_TIME
	_banner_left = _banner_time
	_banner.queue_redraw()


## Llegó un mini jefe.
func welcome_elite(enemy: Enemy) -> void:
	_elite_index = Enemy.ELITES.find(enemy.type)
	_elite_left = ELITE_TIME


## Quién llegó, y una flecha con una calavera hacia cada mini jefe que no se ve. También hacia donde manda ir el jefe.
func _draw_elites(layer: Control) -> void:
	var corner := Game.camera_for(player.position)
	for elite in enemies.elites:
		if elite.alive:
			_draw_edge_arrow(layer, elite.position - corner, HUDAtlas.ICON_SKULL, elite.glow)
	if _goal != Vector2.INF:
		_draw_edge_arrow(layer, _goal - corner, HUDAtlas.ICON_LIGHTS, NightGuard.LIGHT)
	if _elite_left > 0.0:
		var fade := clampf(minf(_elite_left / 0.5, (ELITE_TIME - _elite_left) / 0.2), 0.0, 1.0)
		var color := Enemy.ELITE_GLOWS[_elite_index].lightened(0.25)
		_text_outlined(layer, ELITE_LINE, "MINI JEFE: " + Enemy.ELITE_NAMES[_elite_index], 32, Color(color, fade))
		_text_outlined(layer, ELITE_LINE + 28.0, Enemy.ELITE_HINTS[_elite_index], 20, Color(BONE, fade))


## Una flecha en el borde hacia algo que quedó afuera de la pantalla.
func _draw_edge_arrow(layer: Control, place: Vector2, icon: Rect2, color: Color) -> void:
	if Rect2(Vector2.ZERO, Game.VIEW_SIZE).has_point(place):
		return
	var edge := POINTER_AREA.position.max(place.min(POINTER_AREA.end))
	var way := edge.direction_to(place)
	var beat := 1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.008)
	layer.draw_circle(edge - way * 16.0, 19.0 * beat, Color(0.05, 0.03, 0.03, 0.75))
	_draw_arrow(layer, edge + way * 4.0, way, color)
	_piece(layer, icon, edge - way * 16.0 - icon.size, color.lightened(0.3))


func _is_health_low() -> bool:
	return player.health < player.max_health * LOW_HEALTH


func _is_fuel_low() -> bool:
	return player.fuel < player.max_fuel * LOW_FUEL


func _blink_on() -> bool:
	return (Time.get_ticks_msec() / 400) % 2 == 0


func _special_weapons() -> int:
	var count := 0
	for weapon in weapons.weapons:
		count += int(weapon.special) + int(weapon.evolved) * 10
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
		_piece(layer, HUDAtlas.SLOT, _slot(i), EVOLVED_SLOT if weapons.weapons[i].evolved else SPECIAL_SLOT if weapons.weapons[i].special else Color.WHITE)
		_piece(layer, weapon_icon(weapons.weapons[i].type), _slot(i) + Vector2(8, 7))
	for i in player.specials.size():
		_piece(layer, UpgradeMenu.special_icon(player.specials[i]), DASHBOARD + Vector2(i * 54, -44))
	if enemies.boss != null:
		_piece(layer, HUDAtlas.BOSS, BOSS)


func _draw_dials(layer: Control) -> void:
	_draw_bar(layer, DASHBOARD, HEALTH_BAR, _lagging_health / player.max_health, BONE)
	var health := player.health / player.max_health
	_draw_bar(layer, DASHBOARD, HEALTH_BAR, health, RED if _is_health_low() else AMBER if health < 0.6 else GREEN)
	# Divisiones cada 25 puntos: al mejorar la vida se agregan
	for i in range(1, ceili(player.max_health / 25.0)):
		var x := HEALTH_BAR.position.x + roundf(HEALTH_BAR.size.x * i * 25.0 / player.max_health)
		layer.draw_rect(Rect2(DASHBOARD + Vector2(x, HEALTH_BAR.position.y) * PIXEL, Vector2(PIXEL, HEALTH_BAR.size.y * PIXEL)), Color(0, 0, 0, 0.45))
	_draw_bar(layer, XP, XP_BAR, player.xp_progress(), Color(0.3, 0.56, 0.72))
	if enemies.boss != null:
		var marks := enemies.boss.stage_marks()
		_draw_bar(layer, BOSS, BOSS_BAR, enemies.boss.health / enemies.boss.max_health, RED if marks.is_empty() else AMBER)
		for mark in marks:
			layer.draw_rect(Rect2(BOSS + Vector2(BOSS_BAR.position.x + roundf(BOSS_BAR.size.x * mark) - 1.0, BOSS_BAR.position.y - 1.0) * PIXEL,
					Vector2(2.0, BOSS_BAR.size.y + 2.0) * PIXEL), BONE)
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
	_text(layer, DASHBOARD + Vector2(164, 28), "VIDA", 15)
	_text_right(layer, DASHBOARD + Vector2(324, 28), "%d / %d" % [ceili(player.health), int(player.max_health)], 15)
	layer.draw_string(Fonts.mono, DASHBOARD + Vector2(271, 111), day.clock_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, AMBER)
	DrawUtil.text_centered(layer, Fonts.plate, XP.x + 34, XP.y + 23, "NIV %d" % player.level, 17, BONE)
	DrawUtil.text_centered(layer, Fonts.plate, WAVE.x + 88, WAVE.y + 42, "OLEADA %d / %d" % [enemies.current_wave, GameConfig.FINAL_WAVE], 22, AMBER)
	_text(layer, WAVE + Vector2(48, 67), "%d BAJAS" % enemies.total_kills, 18)
	for i in weapons.weapons.size():
		_draw_weapon(layer, _slot(i), weapons.weapons[i])
	if enemies.boss != null:
		_text_outlined(layer, BOSS.y + 52, "EL " + enemies.boss.title(), 20, RED.lightened(0.25))
		_text_outlined(layer, BOSS.y + 86, enemies.boss.order(), 26, NightGuard.LIGHT)


func _draw_weapon(layer: Control, corner: Vector2, weapon: Weapon) -> void:
	DrawUtil.text_centered(layer, Fonts.plate, corner.x + 32, corner.y + 54, "MÁXIMO" if weapon.evolved else "NIV %d" % weapon.level, 12, AMBER if weapon.evolved else BONE)


func _draw_vignette(layer: Control) -> void:
	layer.draw_texture_rect_region(HUDAtlas.TEXTURE, Rect2(0, 0, 1280, 720), HUDAtlas.VIGNETTE.grow(-0.5), Color(0.62, 0.03, 0.02))


func _draw_banner(layer: Control) -> void:
	_text_outlined(layer, 190, _banner_text, 46, BONE)
	if not _banner_detail.is_empty():
		_text_outlined(layer, 224, _banner_detail, 22, AMBER)


func _draw_notices(layer: Control) -> void:
	if _is_over():
		_draw_game_over(layer)
	elif _is_waiting():
		_text_outlined(layer, 330, "ESPERANDO AL EQUIPO…", 36, AMBER)
	elif not player.alive:
		_text_outlined(layer, 600, "QUEDASTE FUERA DE COMBATE", 34, RED.lightened(0.25))
		_text_outlined(layer, 634, "Un compañero te levanta si se queda cerca", 20, BONE)
	elif not player.has_fuel() and _blink_on():
		_text_outlined(layer, 610, "¡SIN COMBUSTIBLE!", 30, RED.lightened(0.15))


func _draw_game_over(layer: Control) -> void:
	layer.draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.45 if _is_won() else 0.72))
	var title := "¡GANASTE!" if _is_won() else "GAME OVER"
	var color := AMBER if _is_won() else Screen.RED
	var reason := _wreck_text() if trucks.size() == 1 else "No quedó nadie en pie"
	if _is_won():
		reason = "Limpiaste el estacionamiento: no quedó un zombi en pie"
	DrawUtil.text_centered(layer, Fonts.impact, CENTER + 4, 314, title, 84, color.darkened(0.6))
	DrawUtil.text_centered(layer, Fonts.impact, CENTER, 310, title, 84, color)
	DrawUtil.text_centered(layer, Fonts.plate, CENTER, 362, reason, 22, Screen.TEXT)
	DrawUtil.text_centered(layer, Fonts.plate, CENTER, 400, "OLEADA %d   ·   %d BAJAS   ·   NIVEL %d" % [
			enemies.current_wave, enemies.total_kills, player.level], 24, AMBER)
	if game != null and game.session != null:
		_draw_rematch(layer, game.session)
	elif _blink_on():
		DrawUtil.text_centered(layer, Fonts.plate, CENTER, 460, "PRESIONÁ R PARA VOLVER A EMPEZAR", 22, BONE)


## La revancha arranca sola recién cuando todos los que quedan dieron listo.
func _draw_rematch(layer: Control, session: CoopSession) -> void:
	var hint := "PRESIONÁ R SI QUERÉS LA REVANCHA"
	if session.crew.size() < 2:
		hint = "PRESIONÁ R PARA BUSCAR OTRO EQUIPO"
	elif session.countdown >= 0.0:
		hint = "LA REVANCHA EMPIEZA EN %d" % ceili(session.countdown)
	elif session.is_ready(session.slot):
		hint = "ESTÁS LISTO PARA LA REVANCHA"
	DrawUtil.text_centered(layer, Fonts.plate, CENTER, 460, hint, 24, AMBER if session.is_ready(session.slot) else BONE)
	if session.crew.size() > 1 and session.countdown < 0.0:
		DrawUtil.text_centered(layer, Fonts.plate, CENTER, 492, "FALTA QUE DEN LISTO:  " + session.waiting_for(), 18, Screen.TEXT)
	DrawUtil.text_centered(layer, Fonts.plate, CENTER, 526, "ESC PARA SALIR", 18, Screen.MUTED_TEXT)


## Cómo está cada compañero, y una flecha hacia los que no se ven o están caídos.
func _draw_crew(layer: Control) -> void:
	if game != null and player.alive and player.fuel < player.max_fuel * SEEK_FUEL:
		_draw_station_pointer(layer)
	var y := CREW.y
	for truck in trucks:
		if truck.player == player:
			continue
		var mate := truck.player
		var color := mate.paint.clamp().lightened(0.15)
		layer.draw_rect(Rect2(CREW.x - 8, y - 4, 200 if mate.alive else 252, 24), Color(0.04, 0.05, 0.04, 0.72))
		_text(layer, Vector2(CREW.x, y + 14), Truck.NAMES[truck.slot], 16, color)
		var bar := Rect2(CREW.x + 72, y + 3, 110, 10)
		layer.draw_rect(bar.grow(2), Color(0, 0, 0, 0.6))
		if mate.alive:
			var ratio := clampf(mate.health / mate.max_health, 0.0, 1.0)
			layer.draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), RED if ratio < LOW_HEALTH else GREEN)
		else:
			layer.draw_rect(Rect2(bar.position, Vector2(bar.size.x * mate.repair, bar.size.y)), AMBER)
			_text(layer, Vector2(CREW.x + 190, y + 14), "CAÍDA", 16, RED.lightened(0.25))
		_draw_pointer(layer, mate, color)
		y += CREW_STEP


func _draw_station_pointer(layer: Control) -> void:
	var station := game.loot.best_station(player.position)
	if station == null:
		return
	var place := station.position - Game.camera_for(player.position)
	if Rect2(Vector2.ZERO, Game.VIEW_SIZE).has_point(place):
		var hint := "QUEDATE CERCA PARA CARGAR" if station.is_built() else "QUEDATE CERCA PARA ARMARLO"
		DrawUtil.text_centered(layer, Fonts.plate, place.x + 1, place.y - 61, hint, 16, Color(0, 0, 0, 0.8))
		DrawUtil.text_centered(layer, Fonts.plate, place.x, place.y - 62, hint, 16, AMBER)
		return
	var edge := POINTER_AREA.position.max(place.min(POINTER_AREA.end))
	_draw_arrow(layer, edge, edge.direction_to(place), AMBER)
	_piece(layer, HUDAtlas.ICON_FUEL, edge - edge.direction_to(place) * 22.0 - HUDAtlas.ICON_FUEL.size, AMBER)


func _wreck_text() -> String:
	var article := "La" if player.vehicle.type in [Vehicle.Type.PICKUP, Vehicle.Type.MOTORCYCLE] else "El"
	return "%s %s no aguantó más" % [article, player.vehicle.name.to_lower()]


func _draw_arrow(layer: Control, tip: Vector2, way: Vector2, color: Color) -> void:
	var side := way.orthogonal() * 11.0
	layer.draw_colored_polygon(PackedVector2Array([tip + way * 20.0, tip + side, tip - side]), color)


func _draw_pointer(layer: Control, mate: Player, color: Color) -> void:
	var place := mate.position - Game.camera_for(player.position)
	if Rect2(Vector2.ZERO, Game.VIEW_SIZE).has_point(place):
		if not mate.alive:
			var reach := GameConfig.COOP_REPAIR_REACH
			DrawUtil.disc(layer, place, reach, Color(AMBER, 0.1))
			layer.draw_arc(place, 62.0, -PI / 2.0, -PI / 2.0 + TAU * mate.repair, 32, AMBER, 7.0)
			DrawUtil.text_centered(layer, Fonts.plate, place.x, place.y - 70, "ACERCATE PARA LEVANTARLA", 16, AMBER)
		return
	var edge := POINTER_AREA.position.max(place.min(POINTER_AREA.end))
	_draw_arrow(layer, edge, edge.direction_to(place), color if mate.alive or _blink_on() else RED)


func _text(layer: Control, at: Vector2, text: String, font_size: int, color := BONE) -> void:
	layer.draw_string(Fonts.plate, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, 0.8))
	layer.draw_string(Fonts.plate, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _text_right(layer: Control, at: Vector2, text: String, font_size: int) -> void:
	_text(layer, at - Vector2(Fonts.plate.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x, 0), text, font_size)


## Texto suelto en el medio de la pantalla: el contorno lo separa del piso.
func _text_outlined(layer: Control, baseline: float, text: String, font_size: int, color: Color) -> void:
	var width := Fonts.plate.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var at := Vector2(CENTER - width / 2.0, baseline)
	layer.draw_string_outline(Fonts.plate, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, maxi(4, font_size / 5), Color(0.05, 0.03, 0.03, 0.9 * color.a))
	layer.draw_string(Fonts.plate, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
