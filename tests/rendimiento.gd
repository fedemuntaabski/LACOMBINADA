extends Node
## Mide el peor caso: 100 enemigos, 4 armas mejoradas, ácido, orbes y explosiones.
## Uso: Godot --path . res://tests/rendimiento.tscn (sin --headless para medir también el dibujo)

const FRAMES := 600

var _game: Game
var _frame := 0
var _step_total := 0
var _step_worst := 0
var _render_cpu := 0.0
var _render_gpu := 0.0
var _draw_calls := 0.0
var _parts := {}
var _started := 0


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if OS.has_feature("web"):
		RenderingServer.viewport_set_render_direct_to_screen(get_viewport().get_viewport_rid(), true)  # como en main.gd
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	seed(7)
	_game = preload("res://scenes/game.tscn").instantiate()
	add_child(_game)
	_game.set_process(false)
	_game.player.god_mode = true
	_game.enemies.current_wave = 12
	_game.day.moment = 0.75  # de noche se dibuja una capa más
	_game.enemies._wave_in_progress = true
	for type: Weapon.Type in [Weapon.Type.LIGHT_MACHINE_GUN, Weapon.Type.FLAMETHROWER, Weapon.Type.GRENADE_LAUNCHER]:
		_game.weapons.add_weapon(type)
	for weapon in _game.weapons.weapons:
		weapon.upgrade_target_count(1)
	for i in 100:
		_game.loot.spawn_xp_orb(Vector2(randf() * Arena.size.x, randf() * Arena.size.y), 0, XPOrb.Rarity.NORMAL)


## Lo mismo que Game.step, anotando cuánto tarda cada parte.
func _step_in_parts(delta: float, direction: Vector2) -> void:
	_game.player.set_movement(direction)
	_game.player.step(delta)
	var target := _game.player.position
	_measure("botín", func() -> void:
		_game.loot.step(delta)
		_game.loot.collect(_game.player))
	_measure("enemigos", _game.enemies.step.bind(delta, target))
	_measure("armas", _game.weapons.step.bind(delta, target, _game.enemies.enemies))
	_measure("dibujo del vehículo", _game.player.animate.bind(delta))
	_measure("efectos", _game.effects.step.bind(delta))
	_measure("día y cámara", func() -> void:
		_game.day.step(delta)
		_game.effects.set_ambient(_game.day.ambient)
		_game._update_camera())


func _measure(part: String, action: Callable) -> void:
	var start := Time.get_ticks_usec()
	action.call()
	_parts[part] = _parts.get(part, 0) + Time.get_ticks_usec() - start


func _process(_delta: float) -> void:
	if _frame == 0:
		_started = Time.get_ticks_usec()
	var manager := _game.enemies
	while manager.enemies.size() < GameConfig.MAX_ENEMIES_ON_MAP:
		var enemy := manager.create(manager.random_type(12), manager._random_edge_point())
		enemy.max_health = 1500.0
		enemy.health = 1500.0
		manager.add_enemy(enemy)
	if _frame % 20 == 0:
		_game.effects.add_explosion(_game.player.position + Vector2(randf_range(-400, 400), randf_range(-300, 300)), 75.0)
	var start := Time.get_ticks_usec()
	_step_in_parts(1.0 / 60.0, Vector2.from_angle(_frame * 0.01).round())
	var elapsed := Time.get_ticks_usec() - start
	_game.loot.orbs.resize(mini(_game.loot.orbs.size(), 150))
	_step_total += elapsed
	_step_worst = maxi(_step_worst, elapsed)
	var viewport := get_viewport().get_viewport_rid()
	_render_cpu += RenderingServer.viewport_get_measured_render_time_cpu(viewport)
	_render_gpu += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
	_draw_calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	_frame += 1
	if _frame == FRAMES:
		print("lógica %.2f ms (peor %.2f) | dibujo procesador %.2f ms, placa %.2f ms | %d llamadas de dibujo | total %.2f ms por cuadro" % [
				_step_total / 1000.0 / FRAMES, _step_worst / 1000.0, _render_cpu / FRAMES, _render_gpu / FRAMES,
				_draw_calls / FRAMES, (Time.get_ticks_usec() - _started) / 1000.0 / FRAMES])
		for part: String in _parts:
			print("  %s %.2f ms" % [part, _parts[part] / 1000.0 / FRAMES])
		print("memoria: %.1f MB del juego, %.1f MB de imágenes en la placa" % [
				Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
				Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
		get_tree().quit()
