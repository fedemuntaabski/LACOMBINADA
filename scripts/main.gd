extends Control
## Raíz del juego: cambia entre los menús y la partida.

const GAME_SCENE := preload("res://scenes/game.tscn")

var _screen: Screen
## El fondo de los menús: queda puesto al pasar de uno a otro.
var _backdrop: Backdrop
var _game: Game
var _debug := DebugTools.new()
var _curtain := Curtain.new()


func _ready() -> void:
	add_child(_debug)
	add_child(_curtain)
	if OS.has_feature("web"):
		# El navegador ya marca el ritmo: esperar acá solo gastaría procesador
		OS.low_processor_usage_mode_sleep_usec = 1
		# Sin una imagen intermedia: ahorra memoria de video y una copia de la pantalla por cuadro
		RenderingServer.viewport_set_render_direct_to_screen(get_viewport().get_viewport_rid(), true)
	_show_main_menu()


## En los menús y en pausa solo se dibuja cuando algo cambia: ahorra batería.
func _process(_delta: float) -> void:
	OS.low_processor_usage_mode = _game == null or _game.is_paused()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or _curtain.is_closing():
		return
	if _screen != null:
		if not event.echo:
			_screen.handle_key(event.keycode)
	elif _debug.handle_event(event):
		_game.input_blocked = _debug.console.visible
	elif not event.echo:
		_game.handle_key(event.keycode)


func _open_screen(screen: Screen, on_back: Callable) -> void:
	_close_screen()
	_screen = screen
	_screen.back_requested.connect(on_back)
	if _backdrop == null:
		_backdrop = Backdrop.new()
		add_child(_backdrop)
	add_child(_screen)


func _close_screen() -> void:
	if _screen != null:
		_screen.queue_free()
		_screen = null


func _close_menus() -> void:
	_close_screen()
	if _backdrop != null:
		_backdrop.queue_free()
		_backdrop = null


func _show_main_menu() -> void:
	_end_game()
	Sound.stop_effects()
	Sound.play_menu_music()
	var menu := MainMenu.new()
	menu.play_requested.connect(_curtain.change.bind(_start_game))
	menu.instructions_requested.connect(func() -> void: _open_screen(InstructionsScreen.new(), _show_main_menu))
	menu.options_requested.connect(func() -> void: _open_screen(OptionsScreen.new(), _show_main_menu))
	menu.credits_requested.connect(func() -> void: _open_screen(CreditsScreen.new(), _show_main_menu))
	menu.exit_requested.connect(get_tree().quit)
	_open_screen(menu, func() -> void: pass)


func _start_game() -> void:
	_close_menus()
	_end_game()
	_game = GAME_SCENE.instantiate()
	_game.restart_requested.connect(_curtain.change.bind(_start_game))
	_game.menu_requested.connect(_curtain.change.bind(_return_to_menu))
	_game.options_requested.connect(_show_options_from_game)
	add_child(_game)
	_debug.game = _game


func _end_game() -> void:
	if _game != null:
		_debug.game = null
		_game.queue_free()
		_game = null


func _return_to_menu() -> void:
	_debug.close()
	_show_main_menu()


## La partida queda escondida y en pausa; al volver se reabre su menú.
func _show_options_from_game() -> void:
	_game.hide()
	_open_screen(OptionsScreen.new(), func() -> void:
		_close_menus()
		_game.show()
		_game.pause_menu.open())
