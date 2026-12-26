extends Node
## Efectos y música (autoload `Sound`).
##
## En la web la música la reproduce el navegador con archivos sueltos: se escucha mientras
## baja, no demora la carga del juego y no gasta procesador en Godot.

const MENU_MUSIC: Array[String] = ["sombras_del_fin"]
const GAME_MUSIC: Array[String] = ["danza_de_los_muertos", "danza_de_los_muertos_v2", "the_last_breath"]
## Volumen de la música mientras el juego está en pausa.
const DIMMED := 0.3
## Cuántas veces puede sonar un mismo efecto a la vez.
const VOICES := 3
const EFFECTS := {
	Weapon.Type.PISTOL: "pistol",
	Weapon.Type.LIGHT_MACHINE_GUN: "machine_gun",
	Weapon.Type.GRENADE_LAUNCHER: "grenade_launcher",
	Weapon.Type.FLAMETHROWER: "blaze",
	Weapon.Type.SHOTGUN: "shotgun",
	Weapon.Type.SNIPER_RAILGUN: "sniper_rifle",
}
const LOOPS: Array[Weapon.Type] = [Weapon.Type.LIGHT_MACHINE_GUN, Weapon.Type.FLAMETHROWER]

## Reproductor de música del navegador: una lista que se repite, o un tema en bucle.
const WEB_PLAYER := """
window.laCombinadaMusic = (() => {
	const audio = new Audio();
	let tracks = [], index = 0, wanted = false;
	const start = () => { if (wanted && !document.hidden) audio.play().catch(() => {}); };
	const load = () => { audio.src = 'music/' + tracks[index] + '.mp3'; start(); };
	audio.onended = () => { index = (index + 1) % tracks.length; load(); };
	// El navegador no deja sonar nada hasta el primer clic o tecla
	for (const name of ['pointerup', 'keydown']) {
		window.addEventListener(name, () => { if (audio.paused) start(); }, true);
	}
	document.addEventListener('visibilitychange', () => document.hidden ? audio.pause() : start());
	return {
		play(names) { tracks = names; index = 0; wanted = true; audio.loop = names.length === 1; load(); },
		stop() { wanted = false; audio.pause(); },
		volume(value) { audio.volume = value; },
	};
})();
"""

var _effects := {}
var _explosion: AudioStreamPlayer
var _music: AudioStreamPlayer
var _tracks: Array[String] = []
var _track_index := 0
var _dimmed := false
var _on_web := OS.has_feature("web")


func _ready() -> void:
	for type: Weapon.Type in EFFECTS:
		_effects[type] = _create_player(EFFECTS[type], 1 if type in LOOPS else VOICES)
		if type in LOOPS:
			_effects[type].stream.loop = true
	_explosion = _create_player("explosion", VOICES)
	if _on_web:
		JavaScriptBridge.eval(WEB_PLAYER, true)
	else:
		_music = AudioStreamPlayer.new()
		_music.finished.connect(_play_next_track)
		add_child(_music)
	apply_volumes()


func apply_volumes() -> void:
	for player: AudioStreamPlayer in _effects.values():
		player.volume_linear = Settings.weapon_volume
	_explosion.volume_linear = Settings.weapon_volume
	var music_volume := Settings.music_volume * (DIMMED if _dimmed else 1.0)
	if _on_web:
		JavaScriptBridge.eval("laCombinadaMusic.volume(%f)" % music_volume, true)
	else:
		_music.volume_linear = music_volume


func play_weapon(type: Weapon.Type) -> void:
	_effects[type].play()


## Prende o apaga el sonido continuo de un arma.
func set_weapon_loop(type: Weapon.Type, active: bool) -> void:
	var player: AudioStreamPlayer = _effects[type]
	if player.playing == active:
		return
	if active:
		player.play()
	else:
		player.stop()


func is_looping(type: Weapon.Type) -> bool:
	return type in LOOPS and _effects[type].playing


func play_explosion() -> void:
	_explosion.play()


func stop_weapon_loops() -> void:
	for type in LOOPS:
		_effects[type].stop()


func stop_effects() -> void:
	for player: AudioStreamPlayer in _effects.values():
		player.stop()
	_explosion.stop()


func play_menu_music() -> void:
	if _tracks != MENU_MUSIC:
		_play_music(MENU_MUSIC)


## Empieza siempre por el primer tema.
func play_game_music() -> void:
	_play_music(GAME_MUSIC)


func set_music_dimmed(dimmed: bool) -> void:
	_dimmed = dimmed
	apply_volumes()


func _play_music(tracks: Array[String]) -> void:
	_tracks = tracks
	_track_index = 0
	set_music_dimmed(false)
	if _on_web:
		JavaScriptBridge.eval("laCombinadaMusic.play(%s)" % JSON.stringify(tracks), true)
	else:
		_start_track()


func _play_next_track() -> void:
	_track_index = (_track_index + 1) % _tracks.size()
	_start_track()


func _start_track() -> void:
	_music.stream = load("res://music/%s.mp3" % _tracks[_track_index])
	_music.play()


func _create_player(file: String, voices: int) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = load("res://assets/sfx/%s.mp3" % file)
	player.max_polyphony = voices
	add_child(player)
	return player
