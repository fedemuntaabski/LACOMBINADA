extends Node
## Repite las situaciones medidas en el juego original y guarda números e imágenes para compararlos.
## Uso: Godot --path . res://tests/comparar.tscn -- <carpeta> [fotos]

## No es 1/60 a propósito: así ningún plazo cae justo en el borde y el redondeo no cambia el resultado.
const DT := 0.01631
const CENTER := Vector2(1280, 720)
const TYPE_NAMES: Array[String] = ["FAST", "SLOW", "EXPLOSIVE", "SPITTER", "BUFFER", "BROOD_CARRIER", "BOSS_BRUISER", "BOSS_INFECTOR"]
const WEAPON_NAMES: Array[String] = ["PISTOL", "LIGHT_MACHINE_GUN", "GRENADE_LAUNCHER", "FLAMETHROWER", "SHOTGUN", "SNIPER_RAILGUN"]

var _folder := ""
var _file: FileAccess


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_folder = args[0]
	if "fotos" in args:
		await _take_photos()
	else:
		_file = FileAccess.open(_folder.path_join("godot.txt"), FileAccess.WRITE)
		_measure_player()
		_measure_enemies()
		_measure_weapons()
		_measure_waves_and_orbs()
		_file.close()
	get_tree().quit()


func _line(key: String, values: Array) -> void:
	_file.store_line(key + " " + " ".join(values.map(func(value: Variant) -> String: return "%.4f" % float(value))))


func _add(manager: EnemyManager, type: Enemy.Type, center: Vector2) -> Enemy:
	var enemy: Enemy
	if type == Enemy.Type.BOSS_BRUISER:
		enemy = BruiserBoss.new(Vector2.ZERO)
	elif type == Enemy.Type.BOSS_INFECTOR:
		enemy = InfectorBoss.new(Vector2.ZERO)
	else:
		enemy = manager._create(type, Vector2.ZERO)
	enemy.position = center
	manager.add_enemy(enemy)
	return enemy


func _create_manager(wave: int) -> EnemyManager:
	var manager := EnemyManager.new()
	manager.player = Player.new()
	manager.player.max_health = 8000.0
	manager.player.health = 8000.0
	manager.spawn_enabled = false
	manager.current_wave = wave
	add_child(manager)
	manager.add_child(manager.player)
	return manager


func _measure_player() -> void:
	var player := Player.new()
	add_child(player)
	player.position = CENTER + Vector2(Player.HALF_SIZE, Player.HALF_SIZE)
	var directions: Array[Vector2] = [Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(-1, 1), Vector2(-1, 0),
			Vector2.ZERO, Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1)]
	for i in 5400:
		player.set_movement(directions[(i / 90) % 9 if i < 3600 else 0])
		player.step(DT)
		if i % 30 == 0:
			_line("camioneta/%d" % i, [player.position.x, player.position.y, cos(player.rotation), sin(player.rotation), player.fuel])
	player.position = Vector2(1000, 700)
	player.rotation = 0.7
	for x in range(-60, 61, 12):
		for y in range(-60, 61, 12):
			var center := player.position + Vector2(x, y)
			var touches := player.collides_with_circle(center, 20.0)
			var push := player.push_vector(center, 20.0) if touches else Vector2.ZERO
			_line("choque/%d,%d" % [x, y], [touches, push.x, push.y])
	player.free()


func _measure_enemies() -> void:
	for type in TYPE_NAMES.size():
		for mode in 2:
			for wave: int in [1, 8]:
				var manager := _create_manager(wave)
				var enemy := _add(manager, type, Vector2(700, 400))
				_add(manager, Enemy.Type.FAST, Vector2(760, 500))
				_add(manager, Enemy.Type.SLOW, Vector2(640, 300))
				var last := []
				for i in 1500:
					var target := CENTER if mode == 0 else CENTER + Vector2(cos(i * 0.01) * 400.0, sin(i * 0.01) * 300.0)
					manager.player.position = target
					manager.step(DT, target)
					if i == 900:
						for other: Enemy in manager.enemies.duplicate():
							other.take_damage(45.0)
					if i == 1300 and is_instance_valid(enemy):
						enemy.take_damage(1e6)
					if is_instance_valid(enemy):
						last = [enemy.position.x, enemy.position.y, enemy.health, enemy.speed]
					if i % 20 == 0:
						_line("enemigo/%s/%d/%d/%d" % [TYPE_NAMES[type], mode, wave, i],
								last + [8000.0 - manager.player.health, manager.enemies.size(), manager.total_kills])
				manager.free()


func _measure_weapons() -> void:
	for type in WEAPON_NAMES.size():
		for upgraded in 2:
			var manager := _create_manager(3)
			var weapons := WeaponManager.new()
			add_child(weapons)
			var weapon := Weapon.create(type)
			weapons.weapons = [weapon]
			if upgraded == 1:
				weapon.upgrade_damage(GameConfig.UPGRADE_WEAPON_DAMAGE_FACTOR)
				weapon.upgrade_fire_rate(GameConfig.UPGRADE_WEAPON_FIRE_RATE_FACTOR)
				weapon.upgrade_impact_area(1.3)
				weapon.upgrade_target_count(1)
				weapon.upgrade_cone_angle(15)
			for i in 14:
				_add(manager, i % 6, CENTER + Vector2.from_angle(i * 0.9) * (250.0 + i * 25.0))
			for i in 1500:
				manager.player.position = CENTER
				manager.step(DT, CENTER)
				weapons.step(DT, CENTER, manager.enemies)
				var health := 0.0
				for enemy in manager.enemies:
					health += enemy.health
				if i % 20 == 0:
					_line("arma/%s/%d/%d" % [WEAPON_NAMES[type], upgraded, i], [weapons.shots_fired, weapons.shots_hit,
							manager.total_kills, manager.enemies.size(), health, 8000.0 - manager.player.health])
			_line("arma/%s/%d/valores" % [WEAPON_NAMES[type], upgraded], [weapon.damage, weapon.attack_range,
					weapon.fire_delay, weapon.impact_area, weapon.target_count])
			manager.free()
			weapons.free()


func _measure_waves_and_orbs() -> void:
	var manager := EnemyManager.new()
	add_child(manager)
	for i in 6000:
		manager.step(DT, CENTER)
		if i % 600 == 599 and manager._remaining_in_wave == 0:
			for enemy in manager.enemies:
				enemy.queue_free()
			manager.enemies.clear()
		if i % 30 == 0:
			_line("oleada/%d" % i, [manager.current_wave, manager._remaining_in_wave])
	manager.free()
	for rarity: XPOrb.Rarity in XPOrb.Rarity.values():
		var corner := Vector2(1000, 1000)
		var orb := XPOrb.new(corner + Vector2(XPOrb.RADIUS, XPOrb.RADIUS), 17, rarity)
		for i in 60:
			orb.step(DT, Vector2(1090, 1060))
			if i % 5 == 0:
				_line("orbe/%s/%d" % [XPOrb.Rarity.keys()[rarity], i], [orb.position.x - 1000.0, orb.position.y - 1000.0, orb.value])


func _photo(photo_name: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_folder.path_join("godot_%s.png" % photo_name))


func _create_game() -> Game:
	var game: Game = preload("res://scenes/game.tscn").instantiate()
	add_child(game)
	game.set_process(false)
	game.loot.fuel.clear()
	game.loot.scrap.clear()
	game.enemies.spawn_enabled = false
	game.player.god_mode = true
	game.player.position = CENTER
	game._update_camera()
	return game


func _photo_screen(screen: Screen, photo_name: String) -> void:
	add_child(screen)
	await _photo(photo_name)
	screen.free()


func _take_photos() -> void:
	Settings.weapon_volume = Settings.DEFAULT_WEAPON_VOLUME
	Settings.music_volume = Settings.DEFAULT_MUSIC_VOLUME
	await _photo_screen(MainMenu.new(), "menu")
	var menu := MainMenu.new()
	menu._hovered = 0
	await _photo_screen(menu, "menu_boton")
	await _photo_screen(InstructionsScreen.new(), "instrucciones")
	await _photo_screen(OptionsScreen.new(), "opciones")
	await _photo_game()
	await _photo_bosses()
	await _photo_shots()


func _photo_game() -> void:
	var game := _create_game()
	game.loot.fuel.append(Vector2(1000, 900))
	game.loot.scrap.append(Vector2(1100, 900))
	for rarity: XPOrb.Rarity in XPOrb.Rarity.values():
		var orb := XPOrb.new(Vector2(1200 + 60 * rarity, 900), 10, rarity)
		orb._glow_phase = 1.0
		game.loot.orbs.append(orb)
	game.enemies.current_wave = 1
	for type in 6:
		var enemy := _add(game.enemies, type, Vector2(780 + type * 200, 520))
		enemy.take_damage(enemy.max_health * (0.2 + 0.1 * type))
	for i in 30:
		game.enemies.step(DT, CENTER)
	game.player.health = 60.0
	game.player.fuel = 15.0
	game.player.queue_redraw()
	game.player.add_xp(40)
	await _photo("partida")
	game.hud.show_wave_info = true
	await _photo("oleada")
	game.hud.show_wave_info = false
	game.pause_menu.open()
	await _photo("pausa")
	game.pause_menu.handle_key(KEY_RIGHT)
	game.pause_menu._scroll_by(120.0)
	await _photo("pausa_abajo")
	game.pause_menu.close()
	var sniper := Weapon.Type.SNIPER_RAILGUN
	game.upgrade_menu.open([UpgradeOption.new(UpgradeOption.Type.VEHICLE_HEALTH, "Blindaje +", "+25 Salud Máxima"),
			UpgradeOption.new(UpgradeOption.Type.NEW_WEAPON, Weapon.NAMES[sniper], Weapon.DESCRIPTIONS[sniper], sniper),
			UpgradeOption.new(UpgradeOption.Type.WEAPON_MULTI_TARGET, "Rifle de Francotirador: Multi-Objetivo", "+1 Objetivo Simultáneo", sniper)], 2)
	await _photo("mejoras")
	game.upgrade_menu.hide()
	game.player.fuel = 0.0
	game.player.queue_redraw()
	await _photo("sin_combustible")
	game.player.alive = false
	await _photo("derrota")
	game.free()


func _photo_bosses() -> void:
	var game := _create_game()
	game.enemies.current_wave = 5
	var bruiser := _add(game.enemies, Enemy.Type.BOSS_BRUISER, Vector2(950, 720))
	_add(game.enemies, Enemy.Type.BOSS_INFECTOR, Vector2(1650, 720))
	bruiser.take_damage(bruiser.max_health * 0.3)
	for i in 20:
		game.enemies.step(DT, CENTER)
	await _photo("jefes")
	game.free()


func _photo_shots() -> void:
	var game := _create_game()
	game.enemies.current_wave = 1
	for type: Weapon.Type in [Weapon.Type.FLAMETHROWER, Weapon.Type.GRENADE_LAUNCHER, Weapon.Type.SNIPER_RAILGUN]:
		game.weapons.add_weapon(type)
	_add(game.enemies, Enemy.Type.SLOW, Vector2(1400, 720))
	_add(game.enemies, Enemy.Type.SLOW, Vector2(1280, 560))
	_add(game.enemies, Enemy.Type.SPITTER, Vector2(1130, 800))
	for enemy in game.enemies.enemies:
		enemy.max_health = 9999.0
		enemy.health = 9999.0
	for i in 34:
		game.step(DT, Vector2.ZERO)
	await _photo("disparos")
	game.free()
