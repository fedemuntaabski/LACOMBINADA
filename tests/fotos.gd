extends Node
## Arma situaciones del juego y les saca una foto. Se usa con: python herramientas/fotos.py [nombres]

const DT := 1.0 / 60.0
const CENTER := Vector2(GameConfig.WORLD_WIDTH, GameConfig.WORLD_HEIGHT) / 2.0
const NOON := 0.2
const SUNSET := 0.49
const NIGHT := 0.75

var _folder := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_folder = args[0]
	FadeIn.instant = true
	var scenes := {
		"menu": _screen.bind(MainMenu), "instrucciones": _screen.bind(InstructionsScreen), "opciones": _screen.bind(OptionsScreen), "creditos": _screen.bind(CreditsScreen),
		"dia": _battle.bind(NOON), "atardecer": _battle.bind(SUNSET), "noche": _battle.bind(NIGHT),
		"pistola": _weapon.bind(Weapon.Type.PISTOL, 3, 230), "ametralladora": _weapon.bind(Weapon.Type.LIGHT_MACHINE_GUN, 36, 205),
		"escopeta": _weapon.bind(Weapon.Type.SHOTGUN, 5, 140), "francotirador": _weapon.bind(Weapon.Type.SNIPER_RAILGUN, 12, 230),
		"granada": _weapon.bind(Weapon.Type.GRENADE_LAUNCHER, 42, 190), "lanzallamas": _weapon.bind(Weapon.Type.FLAMETHROWER, 60, 125),
		"jefes": _bosses, "embestida": _charge, "terremoto": _earthquake, "infectador": _infector, "reventon": _infector_death, "mejoras": _upgrades, "especiales": _specials, "pausa": _pause, "sin_combustible": _no_fuel, "derrota": _defeat, "mapa": _map, "arena": _arena, "equipo": _crew,
	}
	if args.size() > 1 and args[1] == "lista":
		print("FOTOS ", " ".join(scenes.keys()))
		get_tree().quit()
		return
	var wanted := args.slice(1) if args.size() > 1 else PackedStringArray(scenes.keys())
	for scene_name in wanted:
		if not scenes.has(scene_name):
			print("No existe la foto «%s». Opciones: %s" % [scene_name, ", ".join(scenes.keys())])
			continue
		seed(11)  # la misma suerte, se saque sola o con las demás
		Arena.fit(1)
		var node: Node = scenes[scene_name].call()
		await _save(scene_name)
		node.free()
	get_tree().quit()


func _save(photo_name: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_folder.path_join(photo_name + ".png"))


func _screen(type: GDScript) -> Node:
	var backdrop := Backdrop.new()
	add_child(backdrop)
	backdrop.add_child(type.new())
	backdrop.get_child(-1).position = -backdrop.position
	return backdrop


func _game(moment: float, wave := 1) -> Game:
	var game: Game = preload("res://scenes/game.tscn").instantiate()
	add_child(game)
	game.set_process(false)
	game.day.moment = moment
	game.enemies.spawn_enabled = false
	game.enemies.current_wave = wave
	game.player.god_mode = true
	game.player.position = CENTER
	return game


func _add(game: Game, type: Enemy.Type, center: Vector2, health := 0.0) -> Enemy:
	var enemy: Enemy
	match type:
		Enemy.Type.BOSS_BRUISER:
			enemy = BruiserBoss.new(center)
			game.enemies.boss = enemy
		Enemy.Type.BOSS_INFECTOR:
			enemy = InfectorBoss.new(center)
			game.enemies.boss = enemy
		_:
			enemy = game.enemies.create(type, center)
	enemy.position = center
	if health > 0.0:
		enemy.max_health = health
		enemy.health = health
	game.enemies.add_enemy(enemy)
	return enemy


func _run(game: Game, frames: int, direction := Vector2.ZERO) -> void:
	for i in frames:
		game.step(DT, direction)


## Una pelea completa, con varias armas y zombis de todos los tipos.
func _battle(moment: float) -> Game:
	var game := _game(moment, 7)
	game.enemies.total_kills = 143
	for type: Weapon.Type in [Weapon.Type.SHOTGUN, Weapon.Type.GRENADE_LAUNCHER, Weapon.Type.FLAMETHROWER]:
		game.weapons.add_weapon(type)
	for i in 34:
		var type: Enemy.Type = [Enemy.Type.FAST, Enemy.Type.SLOW, Enemy.Type.FAST, Enemy.Type.EXPLOSIVE, Enemy.Type.SPITTER, Enemy.Type.SLOW][i % 6]
		_add(game, type, CENTER + Vector2.from_angle(i * 2.4) * Vector2(230 + i * 15, 190 + i * 8))
	game.player.xp_to_next_level = 100000
	game.player.current_xp = 62000
	game.player.level = 9
	_run(game, 60, Vector2.RIGHT)
	_run(game, 48, Vector2(1, -1))
	game.player.health = 71.0
	game.player.fuel = 58.0
	return game


## Un arma sola contra blancos que no se mueren; `frames` elige el momento más vistoso.
func _weapon(type: Weapon.Type, frames: int, distance: float) -> Game:
	var game := _game(SUNSET)
	game.weapons.weapons.clear()
	game.weapons.add_weapon(type)
	for i in 3:
		_add(game, Enemy.Type.SLOW, CENTER + Vector2(distance + i * 62, -30 + i * 34), 5000.0)
	_run(game, frames)
	return game


func _bosses() -> Game:
	var game := _game(NIGHT, 5)
	_add(game, Enemy.Type.BOSS_INFECTOR, CENTER + Vector2(320, 40))
	_add(game, Enemy.Type.BUFFER, CENTER + Vector2(140, -200))
	_add(game, Enemy.Type.BROOD_CARRIER, CENTER + Vector2(-160, -160))
	var bruiser := _add(game, Enemy.Type.BOSS_BRUISER, CENTER + Vector2(-320, 0))
	bruiser.health = bruiser.max_health * 0.62
	_run(game, 24)
	return game


func _charge() -> Game:
	var game := _game(SUNSET, 5)
	_add(game, Enemy.Type.BOSS_BRUISER, CENTER + Vector2(-520, 60))._charge_cooldown = 0.0
	_run(game, 30)
	return game


func _earthquake() -> Game:
	var game := _game(NOON, 5)
	_add(game, Enemy.Type.BOSS_BRUISER, CENTER + Vector2(-120, 20))._charge_cooldown = 9.0
	_run(game, 26)
	return game


func _infector() -> Game:
	var game := _game(NOON, 10)
	_add(game, Enemy.Type.BOSS_INFECTOR, CENTER + Vector2(270, 0))._bomb_cooldown = 0.0
	for i in 5:
		_add(game, Enemy.Type.SPITTER, CENTER + Vector2(-190, -160 + i * 80))
	_run(game, 170)
	return game


func _infector_death() -> Game:
	var game := _game(NOON, 10)
	var boss := _add(game, Enemy.Type.BOSS_INFECTOR, CENTER + Vector2(230, 0))
	_run(game, 40)
	boss.take_damage(99999.0)
	_run(game, 69)
	return game


func _upgrades() -> Game:
	var game := _battle(NOON)
	var machine_gun := Weapon.Type.LIGHT_MACHINE_GUN
	var tesla := UpgradeOption.Type.VEHICLE_TESLA
	game.upgrade_menu.open([UpgradeOption.new(tesla, UpgradeOption.VEHICLE_SPECIALS[tesla][0], UpgradeOption.VEHICLE_SPECIALS[tesla][1]),
			UpgradeOption.new(UpgradeOption.Type.VEHICLE_HEALTH, "Blindaje +", "+%d Salud Máxima" % GameConfig.UPGRADE_HEALTH_AMOUNT),
			UpgradeOption.new(UpgradeOption.Type.WEAPON_MULTI_TARGET, "Ametralladora Ligera: Multi-Objetivo", "+1 Objetivo Simultáneo", machine_gun)], 10)
	return game


## Una pelea con todo el equipo especial puesto.
func _specials() -> Game:
	var game := _battle(SUNSET)
	for type in UpgradeOption.VEHICLE_SPECIALS:
		game.player.add_special(type)
	for weapon in game.weapons.weapons:
		weapon.special = true
	_run(game, 40, Vector2(-1, 0))
	game._gear._tesla_timer = GameConfig.TESLA_COOLDOWN
	_run(game, 3, Vector2(-1, 0))
	return game


func _pause() -> Game:
	var game := _battle(NOON)
	game.pause_menu.open()
	return game


func _no_fuel() -> Game:
	var game := _battle(NIGHT)
	game.player.fuel = 0.0
	game.player.health = 18.0
	return game


func _defeat() -> Game:
	var game := _battle(NIGHT)
	game.player.health = 0.0
	game.player.alive = false
	return game


## El mapa entero, achicado para que entre en la ventana.
## La arena más grande, entera.
func _arena() -> Game:
	Arena.fit(4)
	var game: Game = preload("res://scenes/game.tscn").instantiate()
	game.crew.assign(range(4))
	add_child(game)
	game.set_process(false)
	game.world.position = Vector2.ZERO
	game.world.scale = Vector2.ONE * minf(Game.VIEW_SIZE.x / Arena.size.x, Game.VIEW_SIZE.y / Arena.size.y)
	game.day.hide()
	game.hud.hide()
	return game


## Tres en pie y una caída que están levantando.
func _crew() -> Game:
	Arena.fit(4)
	var game: Game = preload("res://scenes/game.tscn").instantiate()
	game.crew.assign(range(4))
	add_child(game)
	game.set_process(false)
	game.day.moment = NIGHT
	game.player.position = Arena.size / 2.0
	game.trucks[1].player.position = game.player.position + Vector2(190, -60)
	game.trucks[2].player.position = game.player.position + Vector2(-330, 120)
	game.trucks[1].player.damage(9999.0)
	game.trucks[2].player.damage(40.0)
	for i in 80:
		game.trucks[2].direction = Vector2.UP
		game.step(DT, Vector2.UP if i < 8 else Vector2.ZERO)
	return game


func _map() -> Game:
	var game := _game(NOON)
	game.world.position = Vector2.ZERO
	game.world.scale = Vector2(0.714, 0.714)
	game.day.hide()
	game.hud.hide()
	return game
