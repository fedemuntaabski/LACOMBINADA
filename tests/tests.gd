extends Node
## Corre las pruebas: Godot --headless --path . res://tests/tests.tscn [-- test_game.gd ...]
## Sin nombres corre todas. probar.py abre un Godot por archivo, para que vayan a la vez.


func _ready() -> void:
	var count := 0
	var failed := 0
	var wanted := OS.get_cmdline_user_args()
	for file in DirAccess.get_files_at("res://tests"):
		if not (file.begins_with("test_") and file.ends_with(".gd")) or file == "test_case.gd" \
				or not (wanted.is_empty() or file in wanted):
			continue
		var script: GDScript = load("res://tests/" + file)
		for method in script.get_script_method_list():
			if not method.name.begins_with("test_"):
				continue
			var test: TestCase = script.new()
			add_child(test)
			await test.call(method.name)
			count += 1
			if not test.failures.is_empty():
				failed += 1
				print("FALLA %s · %s\n    %s" % [file, method.name, "\n    ".join(test.failures)])
			test.free()
			# Las de equipo agrandan el mapa: la que sigue arranca de a uno
			Arena.fit(1)
	print("%d pruebas, %d con fallas" % [count, failed])
	get_tree().quit(1 if failed > 0 or count == 0 else 0)
