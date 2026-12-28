class_name Game
extends Node2D
## Una partida: hace avanzar el mundo y maneja las pausas. Reiniciar es crear otra.
##
## Puede tener varias camionetas. `player` y `weapons` son siempre los de quien juega en esta computadora. En equipo
## no hay pausa, salvo para elegir las mejoras: suben de nivel todos juntos y cada uno elige la suya.

signal restart_requested
signal options_requested
signal menu_requested

## Una demora larga (la ventana se trabó) no hace saltar el juego.
const MAX_STEP := 0.05
const VIEW_SIZE := Vector2(1280, 720)
## Al perder, cuánto dura la escena de la explosión y a qué velocidad pasa.
const DEATH_TIME := 1.6
const DEATH_SPEED := 0.45
const DEATH_BLAST := 130.0
## Separación entre las camionetas al empezar.
const CREW_GAP := 130.0

## Esquina superior izquierda de lo que se ve del mundo.
var camera_offset := Vector2.ZERO
## La consola de depuración se queda con el teclado.
var input_blocked := false

## El equipo conectado, o null si juega solo. Va antes de sumar la partida al juego, igual que los dos siguientes.
var session: CoopSession
## Qué lugares del equipo juegan, y cuál es el de esta computadora.
var crew: Array[int] = [0]
var my_slot := 0
## Con qué vehículo sale cada lugar.
var vehicles := PackedByteArray([0, 0, 0, 0])
## Todas las camionetas, la propia incluida.
var trucks: Array[Truck] = []
## Hacia dónde maneja quien juega en esta computadora.
var player_direction := Vector2.ZERO
## Falta que los demás terminen de cargar.
var waiting := false
var missions := MissionManager.new()

var _emote_wheel := EmoteWheel.new()
## El globito de cada camioneta, por lugar.
var _bubbles: Dictionary[int, EmoteBubble] = {}
var _gear: TruckGear
var _sync: GameSync
var _players: Array[Player] = []
var _nobody: Array[Enemy] = []
var _choosing_upgrade := false
## Quiénes no eligieron todavía la mejora de este nivel, y cuántas le quedan por elegir a cada lugar.
var _undecided: Array[int] = []
var _owed := PackedInt32Array([0, 0, 0, 0])
var _pending_levels: Array[int] = []
var _death_timer := 0.0

@onready var world: Node2D = $World
@onready var loot: LootManager = $World/Loot
@onready var ground_marks: Node2D = $World/GroundMarks
@onready var day: DayCycle = $World/Day
@onready var enemies: EnemyManager = $World/Enemies
@onready var weapons: WeaponManager = $World/Weapons
@onready var effects: EffectLayer = $World/Effects
@onready var player: Player = $World/Player
@onready var hud: GameHUD = $UI/HUD
@onready var upgrade_menu: UpgradeMenu = $UI/UpgradeMenu
@onready var pause_menu: PauseMenu = $UI/PauseMenu


func _ready() -> void:
	enemies.players = _players
	enemies.loot = loot
	enemies.effects = effects
	loot.players = _players
	_form_crew()
	_set_up_missions()
	$UI.add_child(_emote_wheel)
	$UI.move_child(_emote_wheel, hud.get_index() + 1)
	_emote_wheel.chosen.connect(_on_emote_chosen)
	if session != null:
		session.emoted.connect(show_emote)
	effects.ground_marks = ParticlePool.new(220)
	ground_marks.add_child(effects.ground_marks)
	hud.player = player
	hud.enemies = enemies
	hud.weapons = weapons
	hud.day = day
	hud.trucks = trucks
	hud.game = self
	pause_menu.player = player
	pause_menu.weapons = weapons
	pause_menu.in_company = session != null
	player.leveled_up.connect(_on_leveled_up)
	upgrade_menu.option_chosen.connect(_on_option_chosen)
	pause_menu.resume_requested.connect(pause_menu.close)
	pause_menu.restart_requested.connect(restart_requested.emit)
	pause_menu.options_requested.connect(_on_options_requested)
	pause_menu.menu_requested.connect(menu_requested.emit)
	# Un CanvasLayer no se esconde con su padre: sin esto el tablero queda encima de las opciones
	visibility_changed.connect(func() -> void: $UI.visible = visible)
	_update_camera()
	Sound.stop_effects()
	Sound.play_game_music()
	if session != null:
		_sync = HostSync.new(self, session) if session.is_host() else GuestSync.new(self, session)
		session.sync = _sync


## Una camioneta por cada uno, en fila en el centro del mapa. Las de los demás se crean acá.
func _form_crew() -> void:
	# Medido como en el original: desde la esquina de la camioneta
	var center := Arena.size / 2.0 + Vector2(Player.HALF_SIZE, Player.HALF_SIZE)
	for i in crew.size():
		var is_mine := crew[i] == my_slot
		var truck_player := player if is_mine else Player.new()
		var truck_weapons := weapons if is_mine else WeaponManager.new()
		if not is_mine:
			truck_weapons.quiet = true
			player.add_sibling(truck_player)
			weapons.add_sibling(truck_weapons)
		truck_player.position = center + Vector2((i - (crew.size() - 1) / 2.0) * CREW_GAP, 0)
		truck_player.vehicle = Vehicle.of(vehicles[crew[i]])
		truck_weapons.start_with(truck_player.vehicle.weapon)
		var truck := Truck.new(crew[i], truck_player, truck_weapons, enemies, effects)
		if crew.size() > 1:
			truck_player.paint = Truck.PAINTS[truck.slot]
			truck_player.label = "VOS" if is_mine else Truck.NAMES[truck.slot]
		if is_mine:
			_gear = truck.gear
		trucks.append(truck)
		_players.append(truck_player)
	for truck in trucks:
		var bubble := EmoteBubble.new()
		world.add_child(bubble)
		_bubbles[truck.slot] = bubble
	_match_crew_size()


## Las misiones van en el piso, debajo de los zombis.
func _set_up_missions() -> void:
	missions.players = _players
	missions.set_seed(randi())
	ground_marks.add_sibling(missions)
	missions.finished.connect(_on_mission_finished)
	enemies.enemy_killed.connect(missions.on_kill)
	loot.taken.connect(func(kind: LootManager.Kind, _index: int) -> void:
		if kind == LootManager.Kind.ORB:
			missions.on_orb())
	for truck_player in _players:
		truck_player.hurt.connect(func(_amount: float, _source: StringName) -> void: missions.on_hurt())
	var panel := MissionPanel.new()
	panel.missions = missions
	panel.player = player
	hud.add_child(panel)


## El premio es para todo el equipo.
func _on_mission_finished(mission: Mission, success: bool) -> void:
	if not success or _is_guest():
		return
	for truck_player in _players:
		match mission.reward:
			Mission.Reward.REPAIR:
				if truck_player.alive:
					truck_player.heal(GameConfig.MISSION_REPAIR)
			Mission.Reward.FUEL:
				truck_player.add_fuel(GameConfig.MISSION_FUEL)
			_:
				truck_player.add_xp(int(truck_player.xp_to_next_level * GameConfig.MISSION_XP_SHARE))


func show_emote(slot: int, emote: int) -> void:
	if _bubbles.has(slot):
		_bubbles[slot].show_emote(emote)


func _on_emote_chosen(emote: int) -> void:
	if session != null:
		session.send_emote(emote)
	else:
		show_emote(my_slot, emote)


## Más camionetas, más zombis y más experiencia por nivel: la que junta cada una es de todas.
func _match_crew_size() -> void:
	enemies.crowd = 1.0 + (trucks.size() - 1) * GameConfig.COOP_ENEMIES
	enemies.wave_toughness = 1.0 + (trucks.size() - 1) * GameConfig.COOP_WAVE_HEALTH
	enemies.max_enemies = GameConfig.MAX_ENEMIES_ON_MAP if crew.size() == 1 else GameConfig.COOP_MAX_ENEMIES
	enemies.toughness = 1.0 + (trucks.size() - 1) * GameConfig.COOP_BOSS_HEALTH
	for truck_player in _players:
		truck_player.xp_scale = enemies.crowd


## La camioneta de ese lugar, o null.
func truck_at(slot: int) -> Truck:
	for truck in trucks:
		if truck.slot == slot:
			return truck
	return null


## Alguien se fue: su camioneta desaparece y los demás siguen.
func remove_truck(slot: int) -> void:
	var truck := truck_at(slot)
	if truck == null or slot == my_slot:
		return
	trucks.erase(truck)
	_players.erase(truck.player)
	truck.player.queue_free()
	truck.weapons.queue_free()
	_bubbles[slot].queue_free()
	_bubbles.erase(slot)
	_match_crew_size()
	hud.announce("LA %s SE FUE" % Truck.NAMES[slot])
	_undecided.erase(slot)
	if _choosing_upgrade and not _is_guest():
		_continue_if_all_chose()


func _process(delta: float) -> void:
	if _sync != null:
		_sync.process(minf(delta, MAX_STEP))
	var is_driving := not input_blocked and not pause_menu.visible and visible
	step(delta, _read_direction() if is_driving else Vector2.ZERO)


func step(delta: float, direction: Vector2) -> void:
	delta = minf(delta, MAX_STEP)
	player_direction = direction
	if is_lost():
		_step_death(delta)
		return
	if is_paused():
		return
	player.set_movement(direction)
	player.step(delta)
	if _sync is GuestSync:
		_sync.step(delta)
		loot.step(delta)
		missions.step(delta)
	else:
		_step_rules(delta)
		if _choosing_upgrade:
			return
	for truck in trucks:
		_step_truck(truck, delta)
		_bubbles[truck.slot].position = truck.player.position
	effects.step(delta)
	day.step(delta)
	effects.set_ambient(day.ambient)
	_update_camera()
	if _sync is HostSync:
		_sync.after_step(delta)


## Lo que decide la partida. Un invitado no lo corre: se lo cuenta el anfitrión.
func _step_rules(delta: float) -> void:
	if _sync is HostSync:
		_sync.drive(delta)
	else:
		for truck in trucks:
			if truck.player != player:
				truck.player.set_movement(truck.direction)
				truck.player.step(delta)
	loot.step(delta)
	var experience := 0
	for truck in trucks:
		if truck.player.alive:
			experience += loot.collect(truck.player)
	if experience > 0:
		for truck in trucks:
			truck.player.add_xp(experience)
	if _choosing_upgrade:
		return
	enemies.step(delta, player.position)
	missions.wave = enemies.current_wave
	missions.step(delta)
	if _choosing_upgrade:
		return
	if trucks.size() > 1:
		_step_repairs(delta)


func _step_truck(truck: Truck, delta: float) -> void:
	if truck.standing and not truck.player.alive and not is_lost():
		_wreck(truck)
	if truck.standing:
		truck.weapons.fire_rate = GameConfig.ADRENALINE_FIRE_RATE if truck.player.has_adrenaline() else 1.0
		truck.weapons.step(delta, truck.player.position, enemies.enemies)
		truck.gear.step(delta)
	else:
		# Caída no dispara, pero lo que ya había tirado sigue su camino
		truck.weapons.step(delta, truck.player.position, _nobody)


## Un compañero que se queda cerca levanta a la caída.
func _step_repairs(delta: float) -> void:
	for fallen in _players:
		if fallen.alive:
			continue
		var helper := Player.closest(_players, fallen.position)
		var is_near := helper != null and helper.position.distance_to(fallen.position) < GameConfig.COOP_REPAIR_REACH
		fallen.repair = clampf(fallen.repair + (delta if is_near else -delta) / GameConfig.COOP_REPAIR_TIME, 0.0, 1.0)
	for truck in trucks:
		if not truck.player.alive and truck.player.repair >= 1.0:
			raise_truck(truck)


func raise_truck(truck: Truck) -> void:
	truck.player.stand_up()
	truck.standing = true
	effects.shield_hit(truck.player.position)


func _wreck(truck: Truck) -> void:
	truck.standing = false
	truck.player.fall()
	Sound.play_explosion()
	effects.add_explosion(truck.player.position, DEATH_BLAST)


## Se terminó: no queda ninguna en pie.
func is_lost() -> bool:
	for truck_player in _players:
		if truck_player.alive:
			return false
	return true


## La camioneta explota en cámara lenta y todo lo demás queda quieto.
func _step_death(delta: float) -> void:
	if _death_timer == 0.0:
		Sound.set_flame(false)
		for truck in trucks:
			if truck.standing:
				_wreck(truck)
	if _death_timer < DEATH_TIME:
		_death_timer += delta
		effects.step(delta * DEATH_SPEED)
		_update_camera()


func is_paused() -> bool:
	if session != null:
		return _choosing_upgrade or waiting
	return _choosing_upgrade or pause_menu.visible or not visible


func handle_key(key: Key) -> void:
	if pause_menu.visible:
		pause_menu.handle_key(key)
	elif _emote_wheel.visible and _emote_wheel.handle_key(key):
		pass
	elif key == KEY_G and player.alive and not is_paused():
		_emote_wheel.open()
	elif key == KEY_ESCAPE:
		if (player.alive or session != null) and not _choosing_upgrade:
			if session == null:
				Sound.stop_effects()
			pause_menu.open()
	elif upgrade_menu.visible:
		upgrade_menu.handle_key(key)
	elif is_lost() and key == KEY_R and not _is_guest():
		restart_requested.emit()


func _read_direction() -> Vector2:
	return Vector2(_axis(KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT), _axis(KEY_W, KEY_UP, KEY_S, KEY_DOWN))


func _axis(negative: Key, negative_arrow: Key, positive: Key, positive_arrow: Key) -> float:
	var back := Input.is_physical_key_pressed(negative) or Input.is_physical_key_pressed(negative_arrow)
	var forward := Input.is_physical_key_pressed(positive) or Input.is_physical_key_pressed(positive_arrow)
	return float(forward) - float(back)


func _update_camera() -> void:
	camera_offset = camera_for(player.position)
	world.position = effects.shake_offset() - camera_offset
	day.update_view(camera_offset, player.position, player.rotation, effects.lights)
	Enemy.view = Rect2(camera_offset, VIEW_SIZE).grow(Enemy.DRAW_MARGIN)


## Esquina de lo que ve una camioneta que está en ese lugar.
static func camera_for(center: Vector2) -> Vector2:
	var limit := Arena.size - VIEW_SIZE
	return (center - VIEW_SIZE / 2.0).clamp(Vector2.ZERO, limit)


func _on_options_requested() -> void:
	pause_menu.close()
	options_requested.emit()


## Con varios niveles juntos se elige una mejora por cada uno.
func _on_leveled_up(new_level: int) -> void:
	_pending_levels.append(new_level)
	if not _choosing_upgrade:
		_choosing_upgrade = true
		Sound.stop_effects()
		_open_next_upgrade()


func is_choosing() -> bool:
	return _choosing_upgrade


func _is_guest() -> bool:
	return session != null and not session.is_host()


## El anfitrión avisa que el equipo subió de nivel.
func open_choice(level: int) -> void:
	for truck in trucks:
		truck.player.level = level
	if upgrade_menu.visible:
		_pending_levels.append(level)
	else:
		_choosing_upgrade = true
		Sound.stop_effects()
		_open_upgrade(level)


func _open_next_upgrade() -> void:
	var level: int = _pending_levels.pop_front()
	_undecided.clear()
	for truck in trucks:
		_undecided.append(truck.slot)
		_owed[truck.slot] += 1
	if _sync != null:
		_sync.on_choice_opened(level)
	_open_upgrade(level)


func _open_upgrade(level: int) -> void:
	if session != null:
		upgrade_menu.time_left = GameConfig.COOP_CHOICE_TIME
	upgrade_menu.open(UpgradeManager.generate_options(player, weapons), level)


func _on_option_chosen(option: UpgradeOption) -> void:
	if _is_guest():
		_apply(truck_at(my_slot), option)
		if not _pending_levels.is_empty():
			_open_upgrade(_pending_levels.pop_front())
	else:
		choose(my_slot, option)


## Anota la mejora que eligió una camioneta. Cuando están todas, la partida sigue.
func choose(slot: int, option: UpgradeOption) -> void:
	var truck := truck_at(slot)
	if truck == null:
		return
	if _is_guest():
		_apply(truck, option)
		return
	if _owed[slot] <= 0:
		return
	_owed[slot] -= 1
	_apply(truck, option)
	_undecided.erase(slot)
	_continue_if_all_chose()


## El que tardó demasiado elige después: los demás no lo esperan más.
func skip_undecided() -> void:
	_undecided.clear()
	if upgrade_menu.visible:
		upgrade_menu.choose_selected()
	else:
		_continue_if_all_chose()


## El anfitrión avisa que la partida sigue.
func resume_from_host() -> void:
	while upgrade_menu.visible:
		upgrade_menu.choose_selected()
	waiting = false
	_choosing_upgrade = false


func _apply(truck: Truck, option: UpgradeOption) -> void:
	UpgradeManager.apply(option, truck.player, truck.weapons)
	if _sync != null:
		_sync.on_picked(truck.slot, option)


func _continue_if_all_chose() -> void:
	if not _undecided.is_empty() or not _choosing_upgrade or upgrade_menu.visible:
		return
	if _pending_levels.is_empty():
		_choosing_upgrade = false
		if _sync != null:
			_sync.on_resumed()
	else:
		_open_next_upgrade()
