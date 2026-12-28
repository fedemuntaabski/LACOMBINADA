extends SceneTree
## Guarda en un archivo la licencia de Godot y las de las bibliotecas que trae. Lo usa exportar.py.


func _init() -> void:
	var file := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	file.store_line("Godot Engine\n\n" + Engine.get_license_text())
	file.store_line("\nBibliotecas que puede traer el motor:\n")
	for component in Engine.get_copyright_info():
		file.store_line(component.name)
		for part: Dictionary in component.parts:
			for owner: String in part.copyright:
				file.store_line("  Copyright (c) " + owner)
			file.store_line("  Licencia: " + part.license)
	var licenses := Engine.get_license_info()
	for license: String in licenses:
		file.store_line("\n" + "-".repeat(70) + "\n" + license + "\n\n" + licenses[license])
	quit()
