extends TestCase


func test_xp_carries_over() -> void:
	var player := create_player(Vector2(500, 500))
	var levels := []
	player.leveled_up.connect(func(level: int) -> void: levels.append(level))
	player.add_xp(_xp_for(5) + 7)
	check_equal(levels, [2, 3, 4, 5, 6], "niveles")
	check_equal(player.current_xp, 7, "experiencia que sobra")
	check_equal(player.xp_to_next_level, _xp_for(6) - _xp_for(5), "próximo nivel")


## La experiencia que hace falta para subir tantos niveles desde el primero.
func _xp_for(levels: int) -> int:
	var total := 0
	for i in levels:
		total += int(GameConfig.XP_BASE_TO_LEVEL_UP * pow(GameConfig.XP_LEVEL_SCALING, i))
	return total


func test_each_level_gives_one_upgrade() -> void:
	var game := create_game()
	game.player.add_xp(_xp_for(5))
	var choices := 0
	while game.upgrade_menu.visible and choices < 20:
		game.handle_key(KEY_1)
		choices += 1
	check_equal(choices, 5, "mejoras elegidas")
	check(not game.is_paused(), "la partida sigue")


func test_leveling_up_stops_the_frame() -> void:
	var game := create_game()
	var zombie := FastZombie.new(Vector2(200, 200))
	game.enemies.add_enemy(zombie)
	var before := zombie.position
	game.loot.orbs.append(XPOrb.new(game.player.position, _xp_for(1), XPOrb.Rarity.NORMAL))
	game.step(FRAME, Vector2.ZERO)
	check(game.upgrade_menu.visible, "se abre el menú de mejoras")
	check_equal(zombie.position, before, "posición del zombi")


func test_long_frame_is_limited() -> void:
	var game := create_game()
	var x := game.player.position.x
	game.step(3.0, Vector2.RIGHT)
	check_near(game.player.position.x - x, GameConfig.PLAYER_SPEED * 0.05, 0.01, "avance en un cuadro larguísimo")


func test_pause_and_restart() -> void:
	var game := create_game()
	var restarts := [0]
	game.restart_requested.connect(func() -> void: restarts[0] += 1)
	game.handle_key(KEY_ESCAPE)
	check(game.pause_menu.visible and game.is_paused(), "Esc pausa")
	game.handle_key(KEY_ESCAPE)
	check(not game.is_paused(), "Esc reanuda")
	game.handle_key(KEY_ESCAPE)
	game.handle_key(KEY_RIGHT)
	game.handle_key(KEY_ENTER)
	check_equal(restarts[0], 1, "reinicios desde la pausa")


func test_hidden_game_hides_its_hud() -> void:
	var game := create_game()
	game.hide()
	check(not game.hud.is_visible_in_tree(), "el tablero no queda encima de las opciones")
	game.show()
	check(game.hud.is_visible_in_tree(), "y vuelve con la partida")


func test_restart_with_r_only_after_dying() -> void:
	var game := create_game()
	var restarts := [0]
	game.restart_requested.connect(func() -> void: restarts[0] += 1)
	game.handle_key(KEY_R)
	game.player.damage(99999.0)
	game.handle_key(KEY_ESCAPE)
	check(not game.pause_menu.visible, "muerto no se pausa")
	_wait_for_the_end_menu(game)
	game.handle_key(KEY_R)
	check_equal(restarts[0], 1, "reinicios")


func _wait_for_the_end_menu(game: Game) -> void:
	for i in ceili((EndMenu.WAIT + EndMenu.FADE) / FRAME) + 1:
		game.step(FRAME, Vector2.RIGHT)


func _click(menu: Control, at: Vector2) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = at
	menu._gui_input(click)


## Las tres opciones, al ganar y al perder, con el teclado y con el mouse. Lo que se aprieta antes de tiempo no elige.
func test_end_menu_has_three_choices() -> void:
	for wins: bool in [false, true]:
		var game := create_game()
		var asked: Array[String] = []
		game.restart_requested.connect(func() -> void: asked.append("reintentar"))
		game.vehicles_requested.connect(func() -> void: asked.append("vehiculo"))
		game.menu_requested.connect(func() -> void: asked.append("menu"))
		game.step(FRAME, Vector2.ZERO)
		check(not game.end_menu.visible, "en la partida no está")
		if wins:
			game.enemies.won.emit()
		else:
			game.player.damage(99999.0)
		for i in 30:
			game.step(FRAME, Vector2.RIGHT)
			for key: Key in [KEY_D, KEY_RIGHT, KEY_ENTER, KEY_SPACE, KEY_R, KEY_ESCAPE]:
				game.handle_key(key)
			_click(game.end_menu, game.end_menu.button_rect(EndMenu.Choice.MENU).get_center())
		check(asked.is_empty() and not game.pause_menu.visible, "apenas termina no elige nada: %s" % [asked])
		_wait_for_the_end_menu(game)
		game.handle_key(KEY_ENTER)
		game.handle_key(KEY_RIGHT)
		game.handle_key(KEY_ENTER)
		game.handle_key(KEY_D)
		game.handle_key(KEY_SPACE)
		check_equal(asked, ["reintentar", "vehiculo", "menu"] as Array[String], "con las flechas")
		asked.clear()
		for choice in EndMenu.Choice.size():
			_click(game.end_menu, game.end_menu.button_rect(choice).get_center())
		_click(game.end_menu, Vector2(20, 20))
		game.handle_key(KEY_R)
		game.handle_key(KEY_ESCAPE)
		check_equal(asked, ["reintentar", "vehiculo", "menu", "reintentar", "menu"] as Array[String], "con el mouse, R y ESC")


func _open_main() -> Node:
	var main: Node = preload("res://scenes/main.tscn").instantiate()
	add_child(main)
	_pass_curtain(main)
	return main


func _pass_curtain(main: Node) -> void:
	for i in 60:
		main._curtain._process(FRAME)


## Del final se puede ir a elegir otro vehículo y salir a jugar con él, o volver al menú.
func test_choosing_another_vehicle_after_the_end() -> void:
	var before := Settings.vehicle
	Settings.vehicle = Vehicle.Type.PICKUP
	var main := _open_main()
	main._start_game()
	var first: Game = main._game
	first.player.damage(99999.0)
	_wait_for_the_end_menu(first)
	first.handle_key(KEY_RIGHT)
	first.handle_key(KEY_ENTER)
	_pass_curtain(main)
	check(main._game == null and main._screen is VehicleScreen, "va a elegir vehículo")
	main._screen._select(Vehicle.Type.MOTORCYCLE)
	Settings.vehicle = Vehicle.Type.MOTORCYCLE  # ya elegido: así la prueba no toca las opciones guardadas
	main._screen.handle_key(KEY_ENTER)
	_pass_curtain(main)
	check(main._game != null and main._game.player.vehicle.type == Vehicle.Type.MOTORCYCLE, "y sale con la moto")
	first = main._game
	first.player.damage(99999.0)
	_wait_for_the_end_menu(first)
	first.handle_key(KEY_R)
	_pass_curtain(main)
	check(main._game != first and main._game.player.vehicle.type == Vehicle.Type.MOTORCYCLE, "reintentar es con el mismo")
	first = main._game
	first.enemies.won.emit()
	_wait_for_the_end_menu(first)
	first.handle_key(KEY_ESCAPE)
	_pass_curtain(main)
	check(main._game == null and main._screen is MainMenu, "vuelve al menú")
	Settings.vehicle = before


## En equipo se elige con la partida escondida atrás: la conexión sigue, y se vuelve con el listo dado.
func test_choosing_another_vehicle_in_a_crew() -> void:
	var before := Settings.vehicle
	Settings.vehicle = Vehicle.Type.PICKUP
	var main := _open_main()
	var session := CoopSession.new(NetLink.new())
	session.set_process(false)
	session.state = CoopSession.State.PLAYING
	session.crew = [0, 1]
	main._session = session
	main.add_child(session)
	main._start_game()
	var game: Game = main._game
	for truck in game.trucks:
		truck.player.damage(99999.0)
	_wait_for_the_end_menu(game)
	game.handle_key(KEY_R)
	check(session.is_ready(0), "da el listo")
	game.end_menu.vehicles_requested.emit()
	check(main._screen is VehicleScreen and not game.visible and not session.is_ready(0), "mientras elige no está listo")
	main._screen.handle_key(KEY_ESCAPE)
	check(main._screen == null and game.visible and not session.is_ready(0), "ESC vuelve sin cambiar nada")
	game.end_menu.vehicles_requested.emit()
	main._screen._select(Vehicle.Type.CAR)
	Settings.vehicle = Vehicle.Type.CAR
	main._screen.handle_key(KEY_ENTER)
	check(main._screen == null and main._game == game and game.visible, "vuelve a la misma pantalla")
	check(session.vehicles[0] == Vehicle.Type.CAR and session.is_ready(0), "con el auto y listo")
	check_equal(session.state, CoopSession.State.PLAYING, "sin cortar la conexión")
	Settings.vehicle = before


## Los textos salen de las mejoras y pueden cambiar: tienen que entrar enteros al elegir y en la sala.
func test_vehicle_details_fit() -> void:
	for vehicle in Vehicle.ALL:
		var entries: Array[VehicleDetails.Entry] = [VehicleDetails.factory(vehicle)]
		check(entries[0] != null, "%s trae algo puesto" % vehicle.name)
		for type in vehicle.own:
			entries.append(VehicleDetails.upgrade(type))
			check_equal(entries[-1].text, UpgradeOption.OWN_SPECIALS[type][1], "el texto de la mejora")
		for compact: bool in [false, true]:
			for entry in entries:
				_check_whole(VehicleDetails.title_lines(entry, compact), entry.title)
				_check_whole(VehicleDetails.text_lines(entry, compact), entry.text)
			for text: String in [VehicleDetails.armor_text(vehicle), VehicleDetails.tank_text(vehicle)]:
				_check_whole(VehicleDetails.info_lines(text, compact), text)
	check(VehicleDetails.armor_text(Vehicle.of(Vehicle.Type.MOTORCYCLE)).contains("No frena nada"), "sin blindaje lo dice")


func _check_whole(lines: Array[String], text: String) -> void:
	check_equal(" ".join(lines), text, "entra entero")


## El número de ejemplo es el de verdad.
func test_armor_example_is_true() -> void:
	for vehicle in Vehicle.ALL:
		var player := create_player(Vector2(500, 500))
		player.vehicle = vehicle
		var health := player.health
		player.damage(VehicleDetails.SAMPLE_HIT)
		var shown := VehicleDetails.armor_text(vehicle).get_slice("saca ", 1).replace(",", ".").to_float()
		check_near(health - player.health, shown, 0.051, "lo que saca el golpe al %s" % vehicle.name)


func test_death_is_in_slow_motion() -> void:
	var game := create_game()
	var zombie := SlowZombie.new(game.player.position + Vector2(400, 0))
	game.enemies.add_enemy(zombie)
	game.player.damage(99999.0)
	game.step(FRAME, Vector2.ZERO)
	check(not game.effects.is_idle(), "la camioneta explota")
	for i in 300:
		game.step(FRAME, Vector2.RIGHT)
	var position := zombie.position
	var player_position := game.player.position
	game.step(FRAME, Vector2.RIGHT)
	check_equal(zombie.position, position, "al final todo queda quieto")
	check_equal(game.player.position, player_position, "muerto no se maneja")


func test_curtain_acts_in_the_dark_and_only_once() -> void:
	var curtain := Curtain.new()
	add_child(curtain)
	curtain.set_process(false)
	for i in 60:
		curtain._process(FRAME)
	check(not curtain.visible, "empieza abriéndose")
	var changes := [0]
	var change := func() -> void:
		changes[0] += 1
		check_near(curtain._cover.modulate.a, 1.0, 0.001, "cambia con todo negro")
	curtain.change(change)
	curtain.change(change)
	check(curtain.is_closing(), "se está cerrando")
	for i in 60:
		curtain._process(FRAME)
	check_equal(changes[0], 1, "cambios")
	check(not curtain.visible, "vuelve a abrirse")


func test_fade_in_survives_a_long_frame() -> void:
	var fade := FadeIn.new()
	add_child(fade)
	fade.appear()
	fade._process(2.0)
	check(fade.modulate.a > 0.0 and fade.modulate.a < 0.5, "un cuadro larguísimo no se come la animación")
	for i in 30:
		fade._process(FRAME)
	check_equal(fade.modulate.a, 1.0, "termina entera")


func test_flame_sound_stops_when_the_player_dies() -> void:
	var game := create_game()
	game.weapons.add_weapon(Weapon.Type.FLAMETHROWER)
	game.enemies.add_enemy(SlowZombie.new(game.player.position + Vector2(100, 0)))
	game.step(FRAME, Vector2.ZERO)
	check(Sound.is_flame_on(), "suena el lanzallamas")
	game.player.damage(99999.0)
	game.step(FRAME, Vector2.ZERO)
	check(not Sound.is_flame_on(), "se calla al morir")


func test_new_game_has_no_old_effects() -> void:
	create_game().effects.add_explosion(Vector2(100, 100), 50.0)
	check(create_game().effects.is_idle(), "la partida nueva empieza sin efectos")


func test_settings_survive_and_reject_garbage() -> void:
	var settings: Node = preload("res://scripts/config/settings.gd").new()
	add_child(settings)
	var path := "user://prueba_opciones.cfg"
	settings.weapon_volume = 0.25
	settings.music_volume = 0.75
	settings.shake = 0.3
	settings.save_to(path)
	settings.weapon_volume = 0.0
	settings.shake = 0.0
	settings.load_from(path)
	check_near(settings.weapon_volume, 0.25, 0.001, "volumen guardado")
	check_near(settings.shake, 0.3, 0.001, "temblor guardado")
	var file := ConfigFile.new()
	file.set_value("volumen", "armas", "fuerte")
	file.set_value("volumen", "musica", 7.0)
	file.set_value("pantalla", "temblor", -3)
	file.save(path)
	settings.load_from(path)
	check_near(settings.weapon_volume, 0.7, 0.001, "valor inválido")
	check_near(settings.music_volume, 1.0, 0.001, "valor fuera de rango")
	check_near(settings.shake, 0.0, 0.001, "temblor fuera de rango")
	DirAccess.remove_absolute(path)
	settings.load_from(path)
	check_near(settings.music_volume, 0.5, 0.001, "sin archivo")
	check_near(settings.shake, 0.6, 0.001, "temblor sin archivo")


func test_emote_wheel_picks_with_keys_and_mouse() -> void:
	var wheel := EmoteWheel.new()
	add_child(wheel)
	var picked: Array[int] = []
	wheel.chosen.connect(func(emote: int) -> void: picked.append(emote))
	check(not wheel.handle_key(KEY_1), "cerrada no usa teclas")
	wheel.open()
	check(wheel.handle_key(KEY_8) and not wheel.visible, "elegir la cierra")
	wheel.open()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = EmoteWheel.CENTER + Vector2(150, 0)
	wheel._gui_input(click)
	check_equal(picked, [EmoteWheel.Emote.BRAIN, EmoteWheel.Emote.THUMBS_UP] as Array[int], "gestos elegidos")
	wheel.open()
	check(wheel.handle_key(KEY_G) and not wheel.visible, "la G la cierra")
	check_equal(wheel.mouse_filter, Control.MOUSE_FILTER_IGNORE, "cerrada deja pasar el mouse")


func test_emote_bubble_goes_away() -> void:
	var bubble := EmoteBubble.new()
	add_child(bubble)
	bubble.show_emote(EmoteWheel.Emote.HEART)
	check(bubble.visible and bubble.is_processing(), "se muestra")
	bubble._process(3.0)
	check(not bubble.visible and not bubble.is_processing(), "se va solo")


func test_slider_is_highlighted_where_it_is_drawn() -> void:
	var options := OptionsScreen.new()
	add_child(options)
	var handle := Vector2(440 + Settings.weapon_volume * 400.0, 290)
	check_equal(options._handle_at(handle), OptionsScreen.Bar.WEAPONS, "manija de armas")
	check_equal(options._handle_at(handle + Vector2(40, 0)), OptionsScreen.Bar.NONE, "fuera de la manija")


func test_text_wraps() -> void:
	var lines := UpgradeMenu.wrap_text("Una descripción larga que no entra de ninguna manera en un solo renglón de la tarjeta "
			+ "ni tampoco en dos porque sigue y sigue", Fonts.regular, 14, 260.0)
	check_equal(lines.size(), 2, "renglones")
	check(lines[1].ends_with("..."), "termina en puntos suspensivos")
	for weapon_description in Weapon.DESCRIPTIONS:
		for line in UpgradeMenu.wrap_text(weapon_description, Fonts.regular, 14, 260.0):
			check(not line.ends_with("..."), "entra completa: " + weapon_description)


func test_debug_commands() -> void:
	var game := create_game()
	var tools := DebugTools.new()
	add_child(tools)
	tools.game = game
	for command: String in ["god", "stopspawn", "addxp 5", "addxp nada", "help", "all", "none", "noexiste"]:
		tools.console._input = command
		tools.console._execute()
	check(game.player.god_mode, "modo invulnerable")
	check_equal(game.player.current_xp, 5, "experiencia")


func test_truck_gear() -> void:
	var game := create_game()
	for type in UpgradeOption.VEHICLE_SPECIALS:
		game.player.add_special(type)
	game.player.damage(30.0)
	check_equal(game.player.health, game.player.max_health, "la chapa frena el primer golpe")
	game.player.damage(30.0)
	check_equal(game.player.health, game.player.max_health - 30.0 * (1.0 - game.player.armor), "el segundo entra")
	var near := SlowZombie.new(Vector2.ZERO)
	game.enemies.add_enemy(near)
	near.position = game.player.position + Vector2(200, 0)
	game._gear._tesla_timer = GameConfig.TESLA_COOLDOWN
	game._gear.step(FRAME)
	check(near.health < near.max_health, "el rayo le pega")
	near.health = near.max_health
	game._gear._tesla_timer = -100.0
	near.position = game.player.position + game._gear.exhaust_point()
	game.player.set_movement(Vector2.UP)
	for i in 20:
		game._gear.step(FRAME)
	check(near.health < near.max_health, "el escape lo quema")
	game.player.health = 10.0
	check(game.player.has_adrenaline(), "motor al límite")


func test_bumper_runs_over_only_ahead() -> void:
	for ahead: bool in [true, false]:
		var player := create_player(Vector2(900, 500))
		player.add_special(UpgradeOption.Type.VEHICLE_BUMPER)
		player.set_movement(Vector2.UP)
		var manager := create_manager(player)
		var zombie := SlowZombie.new(Vector2.ZERO)
		manager.add_enemy(zombie)
		zombie.position = player.position + Vector2(0, -80 if ahead else 80)
		manager._check_player_contact()
		check_equal(zombie.health < zombie.max_health, ahead, "atropella")


## Pone un zombi pegado a la trompa y hace un choque.
func _ram(player: Player, manager: EnemyManager, enemy: Enemy) -> void:
	manager.add_enemy(enemy)
	enemy.position = player.position + Vector2(0, -80)
	manager._check_player_contact()


func test_armored_heals_by_crushing() -> void:
	for type: Vehicle.Type in [Vehicle.Type.ARMORED, Vehicle.Type.PICKUP]:
		var is_armored := type == Vehicle.Type.ARMORED
		var player := create_player(Vector2(900, 500))
		player.vehicle = Vehicle.of(type)
		if not is_armored:
			player.add_special(UpgradeOption.Type.VEHICLE_BUMPER)
		player.set_movement(Vector2.UP)
		player.health = 50.0
		var manager := create_manager(player)
		# También en oleadas altas: el golpe crece igual que la vida de los zombis
		manager.current_wave = 20
		var zombie := manager.create(Enemy.Type.FAST, Vector2.ZERO)
		_ram(player, manager, zombie)
		check_equal(zombie.alive, not is_armored, "muere aplastado")
		if is_armored:
			check_near(player.health, 50.0 + GameConfig.ARMORED_RAM_REPAIR, 0.01, "lo cura y no llega a morder")
		else:
			check(player.health < 50.0, "a los demás el paragolpes no los cura")
	var truck := create_player(Vector2(900, 500))
	truck.vehicle = Vehicle.of(Vehicle.Type.ARMORED)
	truck.set_movement(Vector2.UP)
	truck.health = 50.0
	var horde := create_manager(truck)
	horde.current_wave = 1
	for risky: Enemy in [horde.create_elite(Enemy.Type.LEAPER, Vector2.ZERO), Boss.create(GameConfig.BRUISER_BOSS_WAVE, Vector2.ZERO)]:
		var before := truck.health
		_ram(truck, horde, risky)
		check(risky.alive and truck.health < before, "contra uno grande pierde vida")
		horde.clear_all()


func test_crushing_repair_has_a_limit() -> void:
	for has_grinder: bool in [false, true]:
		var player := create_player(Vector2(900, 500))
		player.vehicle = Vehicle.of(Vehicle.Type.ARMORED)
		if has_grinder:
			player.add_special(UpgradeOption.Type.VEHICLE_GRINDER)
		var factor := GameConfig.GRINDER_REPAIR if has_grinder else 1.0
		player.health = 10.0
		player.salvage()
		check_near(player.health, 10.0 + GameConfig.ARMORED_RAM_REPAIR * factor, 0.01, "lo que cura uno")
		for i in 30:
			player.salvage()
		var burst := GameConfig.ARMORED_RAM_REPAIR * GameConfig.ARMORED_RAM_REPAIR_BURST * factor
		check_near(player.health, 10.0 + burst, 0.01, "una horda junta no pasa del tope")
		check(not player.salvage(), "y los que sobran lo muerden")
		for i in 600:
			player.step(FRAME)
			player.salvage()
		check_near(player.salvaged, burst + GameConfig.ARMORED_RAM_REPAIR_RATE * 10.0 * factor, GameConfig.ARMORED_RAM_REPAIR * factor, "aplastando sin parar, el tope por segundo")
		player.step(5.0)
		player.health = player.max_health
		var shown := player.salvaged
		check(player.salvage(), "con la vida llena tampoco lo muerde")
		check_equal([player.health, player.salvaged], [player.max_health, shown], "con la vida llena no cuenta nada")


func test_green_number_joins_and_fades() -> void:
	var effects := EffectLayer.new()
	add_child(effects)
	effects.salvage(Vector2(500, 500), 3)
	effects.salvage(Vector2(510, 500), 3)
	check_equal(effects._tallies.size(), 1, "los que caen juntos van en un número")
	check_equal(int(effects._tallies[0].z), 6, "con la suma")
	effects.step(EffectLayer.TALLY_JOIN + 0.01)
	effects.salvage(Vector2(510, 500), 3)
	check_equal(effects._tallies.size(), 2, "el que llega después va aparte")
	for i in ceili(EffectLayer.TALLY_TIME / FRAME) + 2:
		effects.step(FRAME)
	check(effects._tallies.is_empty(), "y se apagan solos")
