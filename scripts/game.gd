class_name Game
extends Node2D
## Una partida: hace avanzar el mundo y maneja las pausas. Reiniciar es crear otra.

signal restart_requested
signal options_requested
signal menu_requested

## Una demora larga (la ventana se trabó) no hace saltar el juego.
const MAX_STEP := 0.05
const VIEW_SIZE := Vector2(1280, 720)

## Esquina superior izquierda de lo que se ve del mundo.
var camera_offset := Vector2.ZERO
## La consola de depuración se queda con el teclado.
var input_blocked := false

var _choosing_upgrade := false
var _pending_levels: Array[int] = []

@onready var world: Node2D = $World
@onready var loot: LootManager = $World/Loot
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
	hud.player = player
	hud.enemies = enemies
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
	_update_camera()
	Sound.stop_effects()
	Sound.play_game_music()


func _process(delta: float) -> void:
	step(delta, Vector2.ZERO if input_blocked else _read_direction())


func step(delta: float, direction: Vector2) -> void:
	if not player.alive:
		Sound.stop_weapon_loops()
		return
	if is_paused():
		return
	delta = minf(delta, MAX_STEP)
	player.set_movement(direction)
	player.step(delta)
	loot.step(delta, player.position)
	loot.collect(player)
	if _choosing_upgrade:
		return
	enemies.step(delta, player.position)
	weapons.step(delta, player.position, enemies.enemies)
	effects.step(delta)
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
	world.position = -camera_offset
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
	upgrade_menu.open(UpgradeManager.generate_options(weapons), _pending_levels.pop_front())


func _on_option_chosen(option: UpgradeOption) -> void:
	UpgradeManager.apply(option, player, weapons)
	if _pending_levels.is_empty():
		_choosing_upgrade = false
	else:
		_open_next_upgrade()
