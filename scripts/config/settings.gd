extends Node
## Opciones que se guardan entre partidas (autoload `Settings`).

const DEFAULT_PATH := "user://opciones.cfg"
const DEFAULT_WEAPON_VOLUME := 0.7
const DEFAULT_MUSIC_VOLUME := 0.5

var weapon_volume := DEFAULT_WEAPON_VOLUME
var music_volume := DEFAULT_MUSIC_VOLUME


func _ready() -> void:
	load_from(DEFAULT_PATH)


func load_from(path: String) -> void:
	var file := ConfigFile.new()
	# Si el archivo falta o está roto quedan los valores por defecto
	file.load(path)
	weapon_volume = _read_volume(file, "armas", DEFAULT_WEAPON_VOLUME)
	music_volume = _read_volume(file, "musica", DEFAULT_MUSIC_VOLUME)


func save_to(path: String = DEFAULT_PATH) -> void:
	var file := ConfigFile.new()
	file.set_value("volumen", "armas", weapon_volume)
	file.set_value("volumen", "musica", music_volume)
	file.save(path)


func _read_volume(file: ConfigFile, key: String, default: float) -> float:
	var value: Variant = file.get_value("volumen", key, default)
	if not (value is float or value is int) or is_nan(value):
		return default
	return clampf(value, 0.0, 1.0)
