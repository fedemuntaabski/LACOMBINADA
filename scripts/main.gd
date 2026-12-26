extends Control
## Raíz del juego: cambia entre los menús y la partida.

const GAME_SCENE := preload("res://scenes/game.tscn")

var _screen: Screen
var _game: Game
var _debug := DebugTools.new()


func _ready() -> void:
	add_child(_debug)
	_show_main_menu()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed:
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
	add_child(_screen)


func _close_screen() -> void:
	if _screen != null:
		_screen.queue_free()
		_screen = null


func _show_main_menu() -> void:
	_end_game()
	Sound.stop_effects()
	Sound.play_menu_music()
	var menu := MainMenu.new()
	menu.play_requested.connect(_start_game)
	menu.instructions_requested.connect(func() -> void: _open_screen(InstructionsScreen.new(), _show_main_menu))
	menu.options_requested.connect(func() -> void: _open_screen(OptionsScreen.new(), _show_main_menu))
	menu.exit_requested.connect(get_tree().quit)
	_open_screen(menu, func() -> void: pass)


func _start_game() -> void:
	_close_screen()
	_end_game()
	_game = GAME_SCENE.instantiate()
	_game.restart_requested.connect(_start_game)
	_game.menu_requested.connect(_return_to_menu)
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
		_close_screen()
		_game.show()
		_game.pause_menu.open())
