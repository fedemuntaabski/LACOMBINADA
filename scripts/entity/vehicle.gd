class_name Vehicle
extends RefCounted
## Con qué se puede salir a jugar. Cada uno tiene sus números, su arma y mejoras que no le salen a ningún otro.

enum Type { PICKUP, CAR, MOTORCYCLE, ARMORED }

## El más largo entra justo: más lejos que esto del centro no los toca nada.
const REACH := 81.0
## Las imágenes están casi al doble de lo que se ve.
const DRAW_SCALE := GameConfig.PLAYER_SIZE * 4.5 / 256.0
## Lo que marca la barra llena al elegir.
const TOP_HEALTH := 200.0
const TOP_SPEED := 280.0
const TOP_ARMOR := 0.4
const TOP_TANK := 140.0

static var ALL: Array[Vehicle] = [
	Vehicle.new(Type.PICKUP, "CAMIONETA", "Dispara más seguido que nadie", GameConfig.PLAYER_MAX_HEALTH,
			GameConfig.PICKUP_ARMOR, GameConfig.PLAYER_SPEED, GameConfig.PLAYER_MAX_FUEL, 1.0,
			Vector2(GameConfig.PLAYER_WIDTH, GameConfig.PLAYER_HEIGHT), Weapon.Type.PISTOL, NO_SPECIAL,
			[UpgradeOption.Type.VEHICLE_TOOLBOX, UpgradeOption.Type.VEHICLE_TURRET, UpgradeOption.Type.VEHICLE_AMMO_BELT], Atlas.PLAYER),
	Vehicle.new(Type.CAR, "AUTO", "Su estampido abre camino", GameConfig.CAR_HEALTH,
			GameConfig.CAR_ARMOR, GameConfig.CAR_SPEED, GameConfig.CAR_FUEL, GameConfig.CAR_CONSUMPTION,
			Vector2(GameConfig.CAR_WIDTH, GameConfig.CAR_HEIGHT), Weapon.Type.LIGHT_MACHINE_GUN,
			UpgradeOption.Type.VEHICLE_BOOM,
			[UpgradeOption.Type.VEHICLE_NITRO, UpgradeOption.Type.VEHICLE_TWIN_BOOM, UpgradeOption.Type.VEHICLE_AIR_INTAKE], Atlas.CAR),
	Vehicle.new(Type.MOTORCYCLE, "MOTO", "Vuela y atrae la experiencia", GameConfig.MOTORCYCLE_HEALTH,
			GameConfig.MOTORCYCLE_ARMOR, GameConfig.MOTORCYCLE_SPEED, GameConfig.MOTORCYCLE_FUEL, GameConfig.MOTORCYCLE_CONSUMPTION,
			Vector2(GameConfig.MOTORCYCLE_WIDTH, GameConfig.MOTORCYCLE_HEIGHT), Weapon.Type.SHOTGUN,
			UpgradeOption.Type.VEHICLE_MAGNET,
			[UpgradeOption.Type.VEHICLE_DODGE, UpgradeOption.Type.VEHICLE_STREAK, UpgradeOption.Type.VEHICLE_CHAINS], Atlas.MOTORCYCLE),
	Vehicle.new(Type.ARMORED, "BLINDADO", "Aplasta a la horda y se cura", GameConfig.ARMORED_HEALTH,
			GameConfig.ARMORED_ARMOR, GameConfig.ARMORED_SPEED, GameConfig.ARMORED_FUEL, GameConfig.ARMORED_CONSUMPTION,
			Vector2(GameConfig.ARMORED_WIDTH, GameConfig.ARMORED_HEIGHT), Weapon.Type.FLAMETHROWER,
			UpgradeOption.Type.VEHICLE_BUMPER,
			[UpgradeOption.Type.VEHICLE_BURST_ARMOR, UpgradeOption.Type.VEHICLE_BULLDOZER, UpgradeOption.Type.VEHICLE_GRINDER], Atlas.ARMORED),
]
const NO_SPECIAL := -1

var type: Type
var name: String
## En una línea, qué tiene de distinto.
var trait_text: String
var health: float
## Qué parte de cada golpe frena la chapa, de 0 a 1.
var armor: float
var speed: float
## Combustible que entra en el tanque: sale lleno.
var tank: float
## Cuánto gasta, comparado con la camioneta.
var consumption: float
var half_hitbox: Vector2
var weapon: Weapon.Type
## La mejora especial con la que arranca, o NO_SPECIAL.
var special: int
## Las mejoras que solo le salen a él.
var own: Array[UpgradeOption.Type]
## Cuánto más seguido disparan sus armas que las de los demás.
var fire_rate := 1.0
## Cuánto más lejos llega el arma con la que sale.
var weapon_reach := 1.0
## Con el paragolpes: cuánto lastima al atropellar, y cuánta vida recupera con cada zombi que mata así.
var ram_damage := GameConfig.BUMPER_DAMAGE
var ram_repair := 0.0
## Su carrocería en el atlas. Las ruedas y lo que se mueve aparte los sabe TruckMotion.
var region: Rect2


func _init(type_: Type, name_: String, trait_: String, health_: float, armor_: float, speed_: float, tank_: float,
		consumption_: float, hitbox: Vector2, weapon_: Weapon.Type, special_: int, own_: Array[UpgradeOption.Type], region_: Rect2) -> void:
	type = type_
	name = name_
	trait_text = trait_
	health = health_
	armor = armor_
	speed = speed_
	tank = tank_
	consumption = consumption_
	half_hitbox = hitbox / 2.0
	weapon = weapon_
	special = special_
	own = own_
	region = region_
	match type:
		Type.PICKUP:
			fire_rate = GameConfig.PICKUP_FIRE_RATE
		Type.MOTORCYCLE:
			fire_rate = GameConfig.MOTORCYCLE_FIRE_RATE
		Type.ARMORED:
			weapon_reach = GameConfig.ARMORED_WEAPON_REACH
			ram_damage = GameConfig.ARMORED_RAM_DAMAGE
			ram_repair = GameConfig.ARMORED_RAM_REPAIR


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
	return tank / maxf(0.01, GameConfig.FUEL_CONSUMPTION_RATE * consumption)


## Quieto. `size` es cuántas veces más grande que en la partida.
func draw_on(item: CanvasItem, center: Vector2, size := 1.0, color := Color.WHITE) -> void:
	TruckMotion.draw_still(item, self, center, size, color)
