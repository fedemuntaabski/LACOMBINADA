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
	game.handle_key(KEY_R)
	check_equal(restarts[0], 1, "reinicios")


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
