class_name DebugOverlay
extends Control
## Datos de rendimiento y de la partida (F3).

const PADDING := 8.0
const LINE_HEIGHT := 16.0
const SAMPLE_SIZE := 100
const GREEN := Color(0, 1, 0)

## Qué se muestra. Las mismas claves son comandos de la consola.
var flags := {
	fps = true, memory = true, entities = true, player = true, collision = false, grid = false, camera = false,
}
var game: Game

var _frame_times: Array[float] = []
var _min_frame := INF
var _max_frame := 0.0


func _init() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


func set_all(enabled: bool) -> void:
	for flag: String in flags:
		flags[flag] = enabled


func _process(delta: float) -> void:
	if not visible:
		return
	_frame_times.append(delta * 1000.0)
	if _frame_times.size() > SAMPLE_SIZE:
		_frame_times.pop_front()
	_min_frame = minf(_min_frame, delta * 1000.0)
	_max_frame = maxf(_max_frame, delta * 1000.0)
	queue_redraw()


func _lines() -> PackedStringArray:
	var lines := PackedStringArray()
	if flags.fps or flags.memory:
		lines.append("=== PERFORMANCE ===")
	if flags.fps:
		var fps := Engine.get_frames_per_second()
		var average: float = _frame_times.reduce(func(sum: float, time: float) -> float: return sum + time, 0.0) / maxi(1, _frame_times.size())
		lines.append("FPS: %d%s" % [fps, " [!]" if fps < 30 else ""])
		lines.append("Frame Time: %.2fms (avg)" % average)
		lines.append("  Min: %.2fms | Max: %.2fms" % [_min_frame, _max_frame])
	if flags.memory:
		lines.append("Memory: %dMB" % (OS.get_static_memory_usage() / 1048576))
		lines.append("Video: %dMB" % (int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / 1048576))
	if flags.entities:
		var loot := game.loot.fuel.size() + game.loot.scrap.size() + game.loot.orbs.size()
		var counts := [game.enemies.enemies.size(), game.weapons.projectile_count(), loot]
		lines.append_array(["", "=== ENTITIES ===", "Total: %d" % (counts[0] + counts[1] + counts[2]),
				"  Enemies: %d" % counts[0], "  Projectiles: %d" % counts[1], "  Loot: %d" % counts[2]])
	if flags.player:
		var player := game.player
		lines.append_array(["", "=== PLAYER ===", "Position: (%.1f, %.1f)" % [player.position.x, player.position.y],
				"Health: %.1f / %.1f" % [player.health, player.max_health],
				"Level: %d (XP: %d/%d)" % [player.level, player.current_xp, player.xp_to_next_level],
				"Speed: %.2f" % player.speed])
	if flags.camera:
		lines.append_array(["", "=== CAMERA ===", "Position: (%.1f, %.1f)" % [game.camera_offset.x, game.camera_offset.y],
				"Viewport: 1280x720"])
	return lines


func _draw() -> void:
	if game == null:
		return
	if flags.grid:
		_draw_grid()
	if flags.collision:
		_draw_hitbox()
	var lines := _lines()
	if lines.is_empty():
		return
	var width := 0.0
	for line in lines:
		width = maxf(width, Fonts.mono.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size(line)).x)
	var panel := Rect2(10, 10, width + PADDING * 2.0, lines.size() * LINE_HEIGHT + PADDING * 2.0)
	draw_rect(panel, Color(0, 0, 0, 0.67))
	draw_rect(panel, GREEN, false, 1.0)
	var y := panel.position.y + PADDING + LINE_HEIGHT
	for line in lines:
		var color := Color(1, 0, 0) if "[!]" in line else Color(1, 1, 0) if line.begins_with("===") else GREEN
		draw_string(Fonts.mono, Vector2(panel.position.x + PADDING, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size(line), color)
		y += LINE_HEIGHT


func _font_size(line: String) -> int:
	return 14 if line.begins_with("===") else 12


func _draw_grid() -> void:
	var offset := game.camera_offset.posmod(100.0)
	for x in range(0, 1400, 100):
		draw_line(Vector2(x - offset.x, 0), Vector2(x - offset.x, 720), Color(1, 1, 1, 0.2), 1.0)
	for y in range(0, 900, 100):
		draw_line(Vector2(0, y - offset.y), Vector2(1280, y - offset.y), Color(1, 1, 1, 0.2), 1.0)


func _draw_hitbox() -> void:
	var center := game.player.position - game.camera_offset
	draw_set_transform(center, game.player.rotation)
	draw_rect(Rect2(-Player.HALF_HITBOX, Player.HALF_HITBOX * 2.0), Color(0, 1, 0, 0.5), false, 2.0)
	draw_line(Vector2.ZERO, Vector2(0, -30), Color(1, 1, 0, 0.78), 3.0)
	draw_circle(Vector2.ZERO, 3.0, Color(1, 0, 0, 0.78))
	draw_set_transform(Vector2.ZERO)
