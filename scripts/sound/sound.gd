extends Node
## Efectos y música (autoload `Sound`).
##
## En la web la música la reproduce el navegador con archivos sueltos: se escucha mientras
## baja, no demora la carga del juego y no gasta procesador en Godot.

const MENU_MUSIC: Array[String] = ["sombras_del_fin"]
const GAME_MUSIC: Array[String] = ["danza_de_los_muertos", "danza_de_los_muertos_v2", "the_last_breath"]
## Volumen de la música mientras el juego está en pausa.
const DIMMED := 0.3
## Cuántos efectos suenan a la vez; el que sigue reemplaza al más viejo.
const VOICES := 10
## Un mismo efecto no se repite antes de este tiempo: con la cadencia al máximo serían ruido.
const MIN_GAP_MSEC := 65
## Cuánto varía el tono de cada disparo, para que no suenen todos iguales.
const PITCH_SPREAD := 0.06
const EXPLOSION := -1
const ROAR := -2
## El rugido de un mini jefe es una explosión mucho más grave.
const ROAR_PITCH := 0.42
## Nombre de los archivos y cuántas variantes hay de cada uno.
const SHOTS := {
	Weapon.Type.PISTOL: ["pistola", 3],
	Weapon.Type.LIGHT_MACHINE_GUN: ["ametralladora", 3],
	Weapon.Type.GRENADE_LAUNCHER: ["lanzagranadas", 1],
	Weapon.Type.SHOTGUN: ["escopeta", 2],
	Weapon.Type.SNIPER_RAILGUN: ["francotirador", 2],
	Weapon.Type.SAW_LAUNCHER: ["escopeta", 2],
	Weapon.Type.SCRAP_MINES: ["lanzagranadas", 1],
}

## Reproductor de música del navegador: una lista que se repite, o un tema en bucle.
const WEB_PLAYER := """
window.laCombinadaMusic = (() => {
	const audio = new Audio();
	let tracks = [], index = 0, wanted = false, target = 1;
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
		// De a poco, para que no salte al pausar
		volume(value) {
			const moving = audio.volume !== target;
			target = value;
			const step = () => {
				const left = target - audio.volume;
				audio.volume = Math.abs(left) < 0.03 ? target : audio.volume + left * 0.2;
				if (audio.volume !== target) setTimeout(step, 30);
			};
			if (!moving) step();
		},
	};
})();
"""

var _voices: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _flame := AudioStreamPlayer.new()
var _shots := {}
var _explosions: Array[AudioStream] = []
## Cuándo sonó por última vez cada grupo de efectos.
var _last_played := {}
var _music: AudioStreamPlayer
var _tracks: Array[String] = []
var _track_index := 0
var _dimmed := false
var _on_web := OS.has_feature("web")
## Azar propio: los sonidos dependen del reloj, y con el azar común ninguna partida simulada se podía repetir.
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	for i in VOICES:
		_voices.append(AudioStreamPlayer.new())
		add_child(_voices[i])
	for type: Weapon.Type in SHOTS:
		_shots[type] = _load_variants(SHOTS[type][0], SHOTS[type][1])
	_explosions = _load_variants("explosion", 2)
	_flame.stream = load("res://assets/sfx/lanzallamas.wav")
	add_child(_flame)
	if _on_web:
		JavaScriptBridge.eval(WEB_PLAYER, true)
	else:
		_music = AudioStreamPlayer.new()
		_music.finished.connect(_play_next_track)
		add_child(_music)
	apply_volumes()


func apply_volumes() -> void:
	for voice in _voices:
		voice.volume_linear = Settings.weapon_volume
	_flame.volume_linear = Settings.weapon_volume
	var music_volume := Settings.music_volume * (DIMMED if _dimmed else 1.0)
	if _on_web:
		JavaScriptBridge.eval("laCombinadaMusic.volume(%f)" % music_volume, true)
	else:
		_music.volume_linear = music_volume


func play_weapon(type: Weapon.Type) -> void:
	_play(_shots[type], type)


func play_explosion() -> void:
	_play(_explosions, EXPLOSION)


func play_roar() -> void:
	_play(_explosions, ROAR, ROAR_PITCH)


## Prende o apaga el soplido continuo del lanzallamas.
func set_flame(active: bool) -> void:
	if active and not _flame.playing:
		_flame.play()
	elif not active and _flame.playing:
		_flame.stop()


func is_flame_on() -> bool:
	return _flame.playing


func stop_effects() -> void:
	set_flame(false)
	for voice in _voices:
		voice.stop()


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


func _load_variants(file: String, count: int) -> Array[AudioStream]:
	var variants: Array[AudioStream] = []
	for i in count:
		variants.append(load("res://assets/sfx/%s_%d.wav" % [file, i + 1]))
	return variants


## Hace sonar una de las variantes del grupo.
func _play(variants: Array[AudioStream], group: int, pitch := 1.0) -> void:
	var time := Time.get_ticks_msec()
	if time - _last_played.get(group, -MIN_GAP_MSEC) < MIN_GAP_MSEC:
		return
	_last_played[group] = time
	var voice := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	voice.stream = variants[_random.randi() % variants.size()]
	voice.pitch_scale = pitch * _random.randf_range(1.0 - PITCH_SPREAD, 1.0 + PITCH_SPREAD)
	voice.play()
