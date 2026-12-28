class_name TestCase
extends Node
## Base de las pruebas: cada función `test_...` es una prueba.

const FRAME := 1.0 / 60.0

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func check_equal(actual: Variant, expected: Variant, what: String) -> void:
	check(actual == expected, "%s: dio %s y se esperaba %s" % [what, actual, expected])


func check_near(actual: float, expected: float, tolerance: float, what: String) -> void:
	check(absf(actual - expected) <= tolerance, "%s: dio %f y se esperaba %f" % [what, actual, expected])


func create_player(center: Vector2) -> Player:
	var player := Player.new()
	player.position = center
	add_child(player)
	return player


func create_manager(player: Player = null) -> EnemyManager:
	var manager := EnemyManager.new()
	if player != null:
		manager.players.append(player)
	manager.spawn_enabled = false
	add_child(manager)
	return manager


func create_game() -> Game:
	var game: Game = preload("res://scenes/game.tscn").instantiate()
	add_child(game)
	game.set_process(false)
	game.enemies.spawn_enabled = false
	return game
