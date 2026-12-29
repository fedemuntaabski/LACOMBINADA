extends Control
## Raíz del juego: cambia entre los menús y la partida.

const GAME_SCENE := preload("res://scenes/game.tscn")

var _screen: Screen
## El fondo de los menús: queda puesto al pasar de uno a otro.
var _backdrop: Backdrop
var _game: Game
## El equipo conectado, mientras se juega o se espera en la sala.
var _session: CoopSession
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
	# Abrió el juego con un enlace de invitación
	if WebLink.is_available():
		var code := WebLink.new().invitation()
		if not code.is_empty():
			_show_lobby()
			_session.join_room(code)


## En los menús y en pausa solo se dibuja cuando algo cambia: ahorra batería.
func _process(_delta: float) -> void:
	OS.low_processor_usage_mode = _game == null or _game.is_paused()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or _curtain.is_closing():
		return
	if _screen != null:
		if _screen.is_writing() and event.unicode >= 32:
			_screen.write(char(event.unicode))
		elif not event.echo or event.keycode == KEY_BACKSPACE:
			_screen.handle_key(event.keycode)
	elif _session == null and _debug.handle_event(event):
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
	_end_session()
	Sound.stop_effects()
	Sound.play_menu_music()
	var menu := MainMenu.new()
	menu.play_requested.connect(_show_vehicles)
	menu.team_requested.connect(_show_lobby)
	menu.instructions_requested.connect(func() -> void: _open_screen(InstructionsScreen.new(), _show_main_menu))
	menu.options_requested.connect(func() -> void: _open_screen(OptionsScreen.new(), _show_main_menu))
	menu.credits_requested.connect(func() -> void: _open_screen(CreditsScreen.new(), _show_main_menu))
	menu.exit_requested.connect(get_tree().quit)
	_open_screen(menu, func() -> void: pass)


func _show_vehicles() -> void:
	var screen := VehicleScreen.new()
	screen.chosen.connect(_curtain.change.bind(_start_game))
	_open_screen(screen, _show_main_menu)


func _start_game() -> void:
	_close_menus()
	_end_game()
	Arena.fit(_session.crew.size() if _session != null else 1)
	_game = GAME_SCENE.instantiate()
	if _session != null:
		_game.session = _session
		_game.crew = _session.crew.duplicate()
		_game.my_slot = _session.slot
		_game.vehicles = _session.vehicles.duplicate()
		_game.restart_requested.connect(_restart_team)
	else:
		_game.vehicles[0] = Settings.vehicle
		_game.restart_requested.connect(_curtain.change.bind(_start_game))
	_game.menu_requested.connect(_curtain.change.bind(_return_to_menu))
	_game.vehicles_requested.connect(_change_vehicle)
	_game.options_requested.connect(_show_options_from_game)
	add_child(_game)
	# La consola cambiaría la partida de los demás
	_debug.game = _game if _session == null else null


## La sala de espera. Si ya había un equipo (se cortó la conexión), muestra qué pasó.
func _show_lobby() -> void:
	_end_game()
	Sound.stop_effects()
	Sound.play_menu_music()
	if _session == null:
		_session = CoopSession.new(WebLink.new())
		_session.started.connect(_curtain.change.bind(_start_game))
		_session.closed.connect(_on_session_closed)
		add_child(_session)
	_open_screen(LobbyScreen.new(_session), _show_main_menu)


## Terminó la partida y quiere otro vehículo. En equipo la partida queda escondida, así nadie pierde la conexión: elige y
## vuelve con el listo dado. Mientras mira no puede arrancar la revancha sin él.
func _change_vehicle() -> void:
	if _session == null:
		_curtain.change(func() -> void:
			_debug.close()
			_end_game()
			Sound.stop_effects()
			Sound.play_menu_music()
			_show_vehicles())
		return
	_session.ask_ready(false)
	_game.hide()
	var screen := VehicleScreen.new("LISTO CON ESTE")
	screen.chosen.connect(func() -> void:
		_session.pick_vehicle(Settings.vehicle)
		_session.ask_ready(true)
		_return_to_game())
	_open_screen(screen, _return_to_game)


func _return_to_game() -> void:
	_close_menus()
	_game.show()


## La revancha arranca cuando todos los que quedan dan listo. Si se fueron todos, a buscar otros.
func _restart_team() -> void:
	if _session.crew.size() > 1:
		_session.toggle_ready()
	else:
		_session.leave()
		_curtain.change(_show_lobby)


func _on_session_closed() -> void:
	if _game != null:
		_curtain.change(_show_lobby)


func _end_session() -> void:
	if _session != null:
		_session.leave()
		_session.queue_free()
		_session = null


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
		_return_to_game()
		_game.pause_menu.open())
