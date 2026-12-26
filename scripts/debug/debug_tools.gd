class_name DebugTools
extends CanvasLayer
## Une la consola (F1) y los datos en pantalla (F3) con la partida.

var game: Game:
	set(value):
		game = value
		overlay.game = value
		_apply_wave_info()

var console := DebugConsole.new()
var overlay := DebugOverlay.new()

var _show_wave_info := false


func _init() -> void:
	layer = 10
	add_child(overlay)
	add_child(console)
	_register_display_commands()
	_register_game_commands()


## Devuelve si la tecla era para la depuración.
func handle_event(event: InputEventKey) -> bool:
	if event.keycode == KEY_F3 and not event.echo:
		overlay.visible = not overlay.visible
		_show_wave_info = overlay.visible
		_apply_wave_info()
	elif event.keycode == KEY_F1 and not event.echo:
		console.toggle()
	elif console.visible:
		console.handle_event(event)
	else:
		return false
	return true


func close() -> void:
	overlay.hide()
	console.hide()
	_show_wave_info = false


func _apply_wave_info() -> void:
	if game != null:
		game.hud.show_wave_info = _show_wave_info


func _register_display_commands() -> void:
	_register_flag("fps", "Alterna visualización de FPS", "FPS display")
	_register_flag("memory", "Alterna visualización de memoria", "Memory display")
	_register_flag("entities", "Alterna visualización de entidades", "Entity count display")
	_register_flag("player", "Alterna estadísticas del jugador", "Player stats display")
	_register_flag("collision", "Alterna cajas de colisión", "Collision boxes")
	_register_flag("grid", "Alterna grilla de posicionamiento", "Grid overlay")
	_register_all("all", "Activa todas las opciones de debug", true)
	_register_all("none", "Desactiva todas las opciones de debug", false)


func _register_flag(flag: String, description: String, label: String) -> void:
	console.register(flag, description, func(_args: PackedStringArray) -> void:
		overlay.flags[flag] = not overlay.flags[flag]
		console.print_line("%s: %s" % [label, overlay.flags[flag]]))


func _register_all(command: String, description: String, enabled: bool) -> void:
	console.register(command, description, func(_args: PackedStringArray) -> void:
		overlay.set_all(enabled)
		_show_wave_info = enabled
		_apply_wave_info()
		console.print_line("All debug options %s" % ("enabled" if enabled else "disabled")))


func _register_game_commands() -> void:
	console.register("addxp", "Agrega XP al jugador (uso: addxp <cantidad>)", _add_xp)
	console.register("addfuel", "Agrega combustible (uso: addfuel [cantidad], default: 100)", _add_fuel)
	console.register("heal", "Restaura la vida del jugador al máximo", func(_args: PackedStringArray) -> void:
		game.player.heal(game.player.max_health)
		console.print_line("Player healed to full health"))
	console.register("levelup", "Sube de nivel al jugador", func(_args: PackedStringArray) -> void:
		game.player.add_xp(game.player.xp_to_next_level - game.player.current_xp)
		console.print_line("Player leveled up!"))
	console.register("stopspawn", "Detiene el spawn de enemigos", func(_args: PackedStringArray) -> void:
		game.enemies.spawn_enabled = false
		console.print_line("Enemy spawning disabled"))
	console.register("startspawn", "Reactiva el spawn de enemigos", func(_args: PackedStringArray) -> void:
		game.enemies.spawn_enabled = true
		console.print_line("Enemy spawning enabled"))
	console.register("clearwave", "Elimina todos los enemigos actuales", func(_args: PackedStringArray) -> void:
		console.print_line("Cleared %d enemies" % game.enemies.enemies.size())
		game.enemies.clear_all())
	console.register("god", "Alterna modo invulnerable", func(_args: PackedStringArray) -> void:
		game.player.god_mode = not game.player.god_mode
		if game.player.god_mode:
			console.print_line("God mode ENABLED - You are invincible!")
		else:
			console.print_line("God mode DISABLED - You can take damage again"))


func _add_xp(args: PackedStringArray) -> void:
	if args.is_empty():
		console.print_line("Usage: addxp <amount>", DebugConsole.ERROR)
	elif not args[0].is_valid_int():
		console.print_line("Invalid amount: " + args[0], DebugConsole.ERROR)
	else:
		game.player.add_xp(args[0].to_int())
		console.print_line("Added %s XP to player" % args[0])


func _add_fuel(args: PackedStringArray) -> void:
	var amount := "100" if args.is_empty() else args[0]
	if not amount.is_valid_float():
		console.print_line("Invalid amount: " + amount, DebugConsole.ERROR)
		return
	game.player.add_fuel(amount.to_float())
	console.print_line("Added %s fuel" % amount)
