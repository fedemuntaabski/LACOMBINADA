extends Node
## Opciones que se guardan entre partidas (autoload `Settings`).

const DEFAULT_PATH := "user://opciones.cfg"
const DEFAULT_WEAPON_VOLUME := 0.7
const DEFAULT_MUSIC_VOLUME := 0.5
const DEFAULT_SHAKE := 0.6

var weapon_volume := DEFAULT_WEAPON_VOLUME
var music_volume := DEFAULT_MUSIC_VOLUME
## Cuánto tiembla la pantalla: 0 es nada y 1, todo.
var shake := DEFAULT_SHAKE
## El último vehículo elegido.
var vehicle := 0


func _ready() -> void:
	load_from(DEFAULT_PATH)


func load_from(path: String) -> void:
	var file := ConfigFile.new()
	# Si el archivo falta o está roto quedan los valores por defecto
	file.load(path)
	weapon_volume = _read_fraction(file, "volumen", "armas", DEFAULT_WEAPON_VOLUME)
	music_volume = _read_fraction(file, "volumen", "musica", DEFAULT_MUSIC_VOLUME)
	shake = _read_fraction(file, "pantalla", "temblor", DEFAULT_SHAKE)
	var saved: Variant = file.get_value("juego", "vehiculo", 0)
	vehicle = clampi(saved, 0, Vehicle.Type.size() - 1) if saved is int else 0


func save_to(path: String = DEFAULT_PATH) -> void:
	var file := ConfigFile.new()
	file.set_value("volumen", "armas", weapon_volume)
	file.set_value("volumen", "musica", music_volume)
	file.set_value("pantalla", "temblor", shake)
	file.set_value("juego", "vehiculo", vehicle)
	file.save(path)


func _read_fraction(file: ConfigFile, section: String, key: String, default: float) -> float:
	var value: Variant = file.get_value(section, key, default)
	if not (value is float or value is int) or is_nan(value):
		return default
	return clampf(value, 0.0, 1.0)
