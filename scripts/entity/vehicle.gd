class_name Vehicle
extends RefCounted
## Con qué se puede salir a jugar. Cada uno tiene sus números, su arma y mejoras que no le salen a ningún otro.

enum Type { PICKUP, CAR, MOTORCYCLE, ARMORED }

## El más largo entra justo: más lejos que esto del centro no los toca nada.
const REACH := 81.0
## Las imágenes están casi al doble de lo que se ve.
const DRAW_SCALE := GameConfig.PLAYER_SIZE * 4.5 / 256.0
## Lo que marca la barra llena al elegir.
const TOP_HEALTH := 160.0
const TOP_SPEED := 270.0
const TOP_RANGE := 90.0

static var ALL: Array[Vehicle] = [
	Vehicle.new(Type.PICKUP, "CAMIONETA", "Pareja en todo", GameConfig.PLAYER_MAX_HEALTH, GameConfig.PLAYER_SPEED, 1.0,
			Vector2(GameConfig.PLAYER_WIDTH, GameConfig.PLAYER_HEIGHT), Weapon.Type.PISTOL, NO_SPECIAL,
			[UpgradeOption.Type.VEHICLE_TOOLBOX, UpgradeOption.Type.VEHICLE_TURRET, UpgradeOption.Type.VEHICLE_AMMO_BELT], Atlas.PLAYER),
	Vehicle.new(Type.CAR, "AUTO", "Si está por romperse, acelera", GameConfig.CAR_HEALTH, GameConfig.CAR_SPEED,
			GameConfig.CAR_CONSUMPTION, Vector2(GameConfig.CAR_WIDTH, GameConfig.CAR_HEIGHT), Weapon.Type.LIGHT_MACHINE_GUN,
			UpgradeOption.Type.VEHICLE_ADRENALINE, [UpgradeOption.Type.VEHICLE_NITRO, UpgradeOption.Type.VEHICLE_DRIFT], Atlas.CAR),
	Vehicle.new(Type.MOTORCYCLE, "MOTO", "Atrae la experiencia. Difícil", GameConfig.MOTORCYCLE_HEALTH,
			GameConfig.MOTORCYCLE_SPEED, GameConfig.MOTORCYCLE_CONSUMPTION,
			Vector2(GameConfig.MOTORCYCLE_WIDTH, GameConfig.MOTORCYCLE_HEIGHT), Weapon.Type.SHOTGUN,
			UpgradeOption.Type.VEHICLE_MAGNET, [UpgradeOption.Type.VEHICLE_DODGE, UpgradeOption.Type.VEHICLE_STREAK], Atlas.MOTORCYCLE),
	Vehicle.new(Type.ARMORED, "BLINDADO", "Aplasta lo que lleva adelante", GameConfig.ARMORED_HEALTH,
			GameConfig.ARMORED_SPEED, GameConfig.ARMORED_CONSUMPTION,
			Vector2(GameConfig.ARMORED_WIDTH, GameConfig.ARMORED_HEIGHT), Weapon.Type.GRENADE_LAUNCHER,
			UpgradeOption.Type.VEHICLE_BUMPER, [UpgradeOption.Type.VEHICLE_BURST_ARMOR, UpgradeOption.Type.VEHICLE_BULLDOZER], Atlas.ARMORED),
]
const NO_SPECIAL := -1

var type: Type
var name: String
## En una línea, qué tiene de distinto.
var trait_text: String
var health: float
var speed: float
## Cuánto gasta, comparado con la camioneta.
var consumption: float
var half_hitbox: Vector2
var weapon: Weapon.Type
## La mejora especial con la que arranca, o NO_SPECIAL.
var special: int
## Las mejoras que solo le salen a él.
var own: Array[UpgradeOption.Type]
## Su dibujo en el atlas.
var region: Rect2


func _init(type_: Type, name_: String, trait_: String, health_: float, speed_: float, consumption_: float,
		hitbox: Vector2, weapon_: Weapon.Type, special_: int, own_: Array[UpgradeOption.Type], region_: Rect2) -> void:
	type = type_
	name = name_
	trait_text = trait_
	health = health_
	speed = speed_
	consumption = consumption_
	half_hitbox = hitbox / 2.0
	weapon = weapon_
	special = special_
	own = own_
	region = region_


static func of(which: int) -> Vehicle:
	return ALL[clampi(which, 0, ALL.size() - 1)]


## El vehículo que tiene esa mejora propia, o null si es para todos.
static func owner_of(type: UpgradeOption.Type) -> Vehicle:
	for vehicle in ALL:
		if type in vehicle.own:
			return vehicle
	return null


## Segundos que anda con el tanque lleno.
func fuel_range() -> float:
	return GameConfig.PLAYER_MAX_FUEL / maxf(0.01, GameConfig.FUEL_CONSUMPTION_RATE * consumption)


## `size` es cuántas veces más grande que en la partida.
func draw_on(item: CanvasItem, center: Vector2, size := 1.0, color := Color.WHITE) -> void:
	var area := region.size * DRAW_SCALE * size
	DrawUtil.sprite(item, region, Rect2(center - area / 2.0, area), color)
