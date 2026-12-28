class_name Game
extends Node2D
## Una partida: hace avanzar el mundo y maneja las pausas. Reiniciar es crear otra.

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
const WRECK := Color(0.3, 0.26, 0.24)

## Esquina superior izquierda de lo que se ve del mundo.
var camera_offset := Vector2.ZERO
## La consola de depuración se queda con el teclado.
var input_blocked := false

var _gear := TruckGear.new()
var _choosing_upgrade := false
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
	enemies.player = player
	enemies.loot = loot
	enemies.effects = effects
	weapons.effects = effects
	_gear.player = player
	_gear.enemies = enemies
	_gear.effects = effects
	effects.ground_marks = ParticlePool.new(220)
	ground_marks.add_child(effects.ground_marks)
	hud.player = player
	hud.enemies = enemies
	hud.weapons = weapons
	hud.day = day
	pause_menu.player = player
	pause_menu.weapons = weapons
	# Centro del mapa, medido como en el original: desde la esquina de la camioneta
	player.position = Vector2(GameConfig.WORLD_WIDTH, GameConfig.WORLD_HEIGHT) / 2.0 \
			+ Vector2(Player.HALF_SIZE, Player.HALF_SIZE)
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


func _process(delta: float) -> void:
	step(delta, Vector2.ZERO if input_blocked else _read_direction())


func step(delta: float, direction: Vector2) -> void:
	delta = minf(delta, MAX_STEP)
	if not player.alive:
		_step_death(delta)
		return
	if is_paused():
		return
	player.set_movement(direction)
	player.step(delta)
	loot.step(delta, player.position)
	loot.collect(player)
	if _choosing_upgrade:
		return
	enemies.step(delta, player.position)
	weapons.fire_rate = GameConfig.ADRENALINE_FIRE_RATE if player.has_adrenaline() else 1.0
	weapons.step(delta, player.position, enemies.enemies)
	_gear.step(delta)
	effects.step(delta)
	day.step(delta)
	effects.set_ambient(day.ambient)
	_update_camera()


## La camioneta explota en cámara lenta y todo lo demás queda quieto.
func _step_death(delta: float) -> void:
	if _death_timer == 0.0:
		Sound.set_flame(false)
		Sound.play_explosion()
		effects.add_explosion(player.position, DEATH_BLAST)
		player.modulate = WRECK
	if _death_timer < DEATH_TIME:
		_death_timer += delta
		effects.step(delta * DEATH_SPEED)
		_update_camera()


func is_paused() -> bool:
	return _choosing_upgrade or pause_menu.visible or not visible


func handle_key(key: Key) -> void:
	if pause_menu.visible:
		pause_menu.handle_key(key)
	elif key == KEY_ESCAPE:
		if player.alive and not _choosing_upgrade:
			Sound.stop_effects()
			pause_menu.open()
	elif upgrade_menu.visible:
		upgrade_menu.handle_key(key)
	elif not player.alive and key == KEY_R:
		restart_requested.emit()


func _read_direction() -> Vector2:
	return Vector2(_axis(KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT), _axis(KEY_W, KEY_UP, KEY_S, KEY_DOWN))


func _axis(negative: Key, negative_arrow: Key, positive: Key, positive_arrow: Key) -> float:
	var back := Input.is_physical_key_pressed(negative) or Input.is_physical_key_pressed(negative_arrow)
	var forward := Input.is_physical_key_pressed(positive) or Input.is_physical_key_pressed(positive_arrow)
	return float(forward) - float(back)


func _update_camera() -> void:
	var limit := Vector2(GameConfig.WORLD_WIDTH, GameConfig.WORLD_HEIGHT) - VIEW_SIZE
	camera_offset = (player.position - VIEW_SIZE / 2.0).clamp(Vector2.ZERO, limit)
	world.position = effects.shake_offset() - camera_offset
	day.update_view(camera_offset, player.position, player.rotation, effects.lights)
	Enemy.view = Rect2(camera_offset, VIEW_SIZE).grow(Enemy.DRAW_MARGIN)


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


func _open_next_upgrade() -> void:
	upgrade_menu.open(UpgradeManager.generate_options(player, weapons), _pending_levels.pop_front())


func _on_option_chosen(option: UpgradeOption) -> void:
	UpgradeManager.apply(option, player, weapons)
	if option.type == UpgradeOption.Type.VEHICLE_MAGNET:
		loot.magnet_reach = GameConfig.XP_ORB_MAGNET_DISTANCE * GameConfig.MAGNET_FACTOR
	if _pending_levels.is_empty():
		_choosing_upgrade = false
	else:
		_open_next_upgrade()
