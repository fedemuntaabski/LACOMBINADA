class_name Truck
extends RefCounted
## Una de las camionetas de la partida, con sus armas y su equipo. Jugando solo hay una.

const NAMES: Array[String] = ["GRIS", "ROJA", "CELESTE", "VERDE"]
const PAINTS: Array[Color] = [Color.WHITE, Color(1.45, 0.62, 0.55), Color(0.62, 0.95, 1.5), Color(0.72, 1.3, 0.6)]

## Su lugar en el equipo: el 0 es el anfitrión.
var slot := 0
var player: Player
var weapons: WeaponManager
var gear := TruckGear.new()
## Va colgado del mapa: se dibuja solo.
var relics := RelicGear.new()
## Hacia dónde la manejan: -1, 0 o 1 en cada eje. La del que juega en esta computadora no lo usa.
var direction := Vector2.ZERO
## Estaba en pie en el cuadro anterior.
var standing := true


func _init(crew_slot: int, player_: Player, weapons_: WeaponManager, enemies: EnemyManager, effects: EffectLayer) -> void:
	slot = crew_slot
	player = player_
	weapons = weapons_
	weapons.effects = effects
	weapons.motion = player.motion
	player.motion.enemies = enemies
	player.motion.effects = effects
	gear.player = player
	gear.enemies = enemies
	gear.effects = effects
	relics.player = player
	relics.enemies = enemies
	relics.effects = effects
