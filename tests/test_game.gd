extends TestCase


func test_xp_carries_over() -> void:
	var player := create_player(Vector2(500, 500))
	var levels := []
	player.leveled_up.connect(func(level: int) -> void: levels.append(level))
	player.add_xp(800)
	check_equal(levels, [2, 3, 4, 5, 6], "niveles")
	check_equal(player.current_xp, 144, "experiencia que sobra")
	check_equal(player.xp_to_next_level, 244, "próximo nivel")


func test_each_level_gives_one_upgrade() -> void:
	var game := create_game()
	game.player.add_xp(800)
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
	game.loot.orbs.append(XPOrb.new(game.player.position, 100, XPOrb.Rarity.NORMAL))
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


func test_loops_stop_when_the_player_dies() -> void:
	var game := create_game()
	game.weapons.add_weapon(Weapon.Type.LIGHT_MACHINE_GUN)
	game.enemies.add_enemy(SlowZombie.new(game.player.position + Vector2(100, 0)))
	game.step(FRAME, Vector2.ZERO)
	check(Sound.is_looping(Weapon.Type.LIGHT_MACHINE_GUN), "suena la ametralladora")
	game.player.damage(99999.0)
	game.step(FRAME, Vector2.ZERO)
	check(not Sound.is_looping(Weapon.Type.LIGHT_MACHINE_GUN), "se calla al morir")


func test_new_game_has_no_old_effects() -> void:
	create_game().effects.add_explosion(Vector2(100, 100), 50.0)
	check_equal(create_game().effects.active_count(), 0, "efectos")


func test_settings_survive_and_reject_garbage() -> void:
	var settings: Node = preload("res://scripts/config/settings.gd").new()
	add_child(settings)
	var path := "user://prueba_opciones.cfg"
	settings.weapon_volume = 0.25
	settings.music_volume = 0.75
	settings.save_to(path)
	settings.weapon_volume = 0.0
	settings.load_from(path)
	check_near(settings.weapon_volume, 0.25, 0.001, "volumen guardado")
	var file := ConfigFile.new()
	file.set_value("volumen", "armas", "fuerte")
	file.set_value("volumen", "musica", 7.0)
	file.save(path)
	settings.load_from(path)
	check_near(settings.weapon_volume, 0.7, 0.001, "valor inválido")
	check_near(settings.music_volume, 1.0, 0.001, "valor fuera de rango")
	DirAccess.remove_absolute(path)
	settings.load_from(path)
	check_near(settings.music_volume, 0.5, 0.001, "sin archivo")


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
