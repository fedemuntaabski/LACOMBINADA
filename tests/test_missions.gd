extends TestCase
## Las misiones cortas: cuándo salen, cómo avanzan y cómo terminan.

var _started := 0
var _results: Array[bool] = []


func _create(player: Player = null) -> MissionManager:
	var manager := MissionManager.new()
	manager.set_seed(7)
	if player != null:
		manager.players.append(player)
	manager.started.connect(func(_mission: Mission) -> void: _started += 1)
	manager.finished.connect(func(_mission: Mission, success: bool) -> void: _results.append(success))
	add_child(manager)
	return manager


func test_first_mission_waits() -> void:
	var manager := _create()
	manager.step(GameConfig.MISSION_FIRST_WAIT - 0.1)
	check(manager.current == null, "arrancó antes de tiempo")
	manager.step(0.2)
	check(manager.current != null, "no arrancó")
	check_equal(_started, 1, "avisos de comienzo")


func test_never_repeats_kind() -> void:
	var manager := _create()
	manager.wave = 10
	var last := -1
	for i in 60:
		manager.step(1000.0)
		check(manager.current.kind != last, "repitió el tipo %d" % last)
		last = manager.current.kind
		manager.step(1000.0)
	check_equal(_results.size(), 60, "misiones terminadas")


func test_heavies_wait_for_their_wave() -> void:
	var manager := _create()
	for i in 60:
		manager.step(1000.0)
		check(manager.current.kind != Mission.Kind.HUNT, "pidió pesados en la primera oleada")
		manager.step(1000.0)


func test_kills_and_orbs() -> void:
	var manager := _create()
	manager.start(Mission.Kind.KILLS)
	manager.on_orb()
	check_equal(manager.current.progress, 0.0, "los orbes no cuentan")
	for i in int(manager.current.goal):
		manager.on_kill(Enemy.Type.FAST, false)
	manager.step(FRAME)
	manager.start(Mission.Kind.HUNT)
	manager.on_kill(Enemy.Type.FAST, false)
	check_equal(manager.current.progress, 0.0, "los livianos no cuentan")
	for i in int(manager.current.goal):
		manager.on_kill(Enemy.Type.SLOW, true)
	manager.step(FRAME)
	manager.start(Mission.Kind.COLLECT)
	for i in int(manager.current.goal):
		manager.on_orb()
	manager.step(FRAME)
	check_equal(_results, [true, true, true] as Array[bool], "resultados")


func test_hurt_restarts_survive() -> void:
	var manager := _create()
	manager.start(Mission.Kind.SURVIVE)
	manager.step(5.0)
	manager.on_hurt()
	check_equal(manager.current.progress, 0.0, "la cuenta después del golpe")
	manager.step(manager.current.goal)
	check_equal(_results, [true] as Array[bool], "resultado")


func test_zone_needs_a_standing_truck() -> void:
	var player := create_player(Arena.size / 2.0)
	var manager := _create(player)
	manager.start(Mission.Kind.ZONE)
	var place := manager.current.place
	var inside := Rect2(Vector2.ZERO, Arena.size).grow(-GameConfig.MISSION_ZONE_MARGIN)
	check(inside.has_point(place), "la zona quedó contra el borde")
	check(player.position.distance_to(place) > GameConfig.MISSION_ZONE_RADIUS, "la zona salió encima")
	manager.step(1.0)
	check_equal(manager.current.progress, 0.0, "afuera no avanza")
	player.position = place
	player.alive = false
	manager.step(1.0)
	check_equal(manager.current.progress, 0.0, "caída no avanza")
	player.alive = true
	manager.step(1.0)
	check_equal(manager.current.progress, 1.0, "adentro avanza")


func test_goals_grow() -> void:
	var player := create_player(Vector2(500, 500))
	var manager := _create(player)
	manager.start(Mission.Kind.KILLS)
	var first := manager.current.goal
	manager.wave = 6
	manager.start(Mission.Kind.KILLS)
	var later := manager.current.goal
	manager.players.append(create_player(Vector2(700, 500)))
	manager.start(Mission.Kind.KILLS)
	check(later > first, "no crece con la oleada")
	check(manager.current.goal > later, "no crece con el equipo")


func test_mirror_only_counts_down() -> void:
	var manager := _create()
	manager.mirrored = true
	manager.step(1000.0)
	check(manager.current == null, "el invitado inventó una misión")
	manager.mirror_start(Mission.Kind.KILLS, 10.0, Vector2.ZERO, 30.0, Mission.Reward.FUEL)
	manager.on_kill(Enemy.Type.FAST, false)
	manager.step(1.0)
	check_equal(manager.current.progress, 0.0, "el invitado contó solo")
	check_near(manager.current.time_left, 29.0, 0.001, "reloj")
	manager.mirror_progress(4.0, 20.0)
	check_equal(manager.current.progress, 4.0, "avance recibido")
	manager.step(100.0)
	check(manager.current != null, "el invitado la terminó solo")
	manager.mirror_finish(true)
	check_equal(_results, [true] as Array[bool], "resultado")


func test_panel_shows_result() -> void:
	var player := create_player(Vector2(300, 300))
	var manager := _create(player)
	var panel := MissionPanel.new()
	panel.missions = manager
	panel.player = player
	add_child(panel)
	for kind: int in Mission.Kind.values():
		manager.start(kind as Mission.Kind)
		check(not manager.current.text().is_empty() and not manager.current.progress_text().is_empty() \
				and not manager.current.reward_text().is_empty(), "textos vacíos")
		panel._process(FRAME)
		await get_tree().process_frame
	manager.step(1000.0)
	panel._process(FRAME)
	check(panel._result_left > 0.0, "no muestra cómo terminó")
	panel._process(10.0)
	check_equal(panel._state, 0, "el cartel no se va")
