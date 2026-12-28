class_name FuelStation
extends Node2D
## Un tanque abandonado. Quedándose cerca se lo pone en marcha; después carga solo a quien se arrime, y cuando se
## vacía necesita un rato para volver a llenarse.
## Se dibuja solo cuando cambia: es lo más grande del piso y casi siempre está igual.

const DRAW_SIZE := Vector2(130, 110)
const OFF := Color(0.55, 0.56, 0.62)
const RING_DOTS := 28
## El aro y la barra: anda, se está llenando, falta armarlo.
const READY_COLOR := Color(1.0, 0.72, 0.2)
const REST_COLOR := Color(0.62, 0.42, 0.3)
const BUILD_COLOR := Color(0.75, 0.78, 0.8)

## Cuánto falta para que ande, de 0 a 1.
var built := 0.0
## Cuánto tiene, de 0 a 1.
var charge := 1.0
## Se vació: no carga a nadie hasta que se llene del todo.
var resting := false

## Lo que se dibujó por última vez, como en `pack`.
var _drawn := -1


func _init(center: Vector2) -> void:
	position = center
	show_behind_parent = true


func is_built() -> bool:
	return built >= 1.0


func is_ready() -> bool:
	return is_built() and not resting


## Avanza un cuadro. Devuelve si alguien está usándolo.
func step(delta: float, players: Array[Player]) -> bool:
	var in_use := false
	for player in players:
		if not player.alive or player.position.distance_squared_to(position) > GameConfig.STATION_REACH ** 2:
			continue
		if not is_built():
			# Entre varios se arma más rápido
			built = minf(1.0, built + delta / GameConfig.STATION_BUILD_TIME)
			in_use = true
		elif not resting and player.fuel < player.max_fuel:
			var poured := minf(minf(GameConfig.STATION_FLOW * delta, charge * GameConfig.STATION_FUEL), player.max_fuel - player.fuel)
			player.add_fuel(poured)
			charge -= poured / GameConfig.STATION_FUEL
			in_use = true
			if charge <= 0.001:
				charge = 0.0
				resting = true
	if is_built() and not in_use and charge < 1.0:
		charge = minf(1.0, charge + delta / GameConfig.STATION_COOLDOWN)
		if charge >= 1.0:
			resting = false
	return in_use


## Todo lo que se ve de él, en un byte: así viaja a los invitados.
func pack() -> int:
	if not is_built():
		return int(built * 63.0)
	return (128 if resting else 64) | int(charge * 63.0)


func unpack(value: int) -> void:
	var amount := (value & 63) / 63.0
	built = amount * 0.99 if value < 64 else 1.0
	charge = 1.0 if value < 64 else amount
	resting = value >= 128


func refresh() -> void:
	var state := pack()
	if state != _drawn:
		_drawn = state
		queue_redraw()


func _draw() -> void:
	var works := is_built()
	var reach := GameConfig.STATION_REACH
	var color := READY_COLOR if is_ready() else REST_COLOR if works else BUILD_COLOR
	DrawUtil.disc(self, Vector2.ZERO, reach, Color(color, 0.09))
	for i in RING_DOTS:
		DrawUtil.disc(self, Vector2.from_angle(i * TAU / RING_DOTS) * reach, 3.0, Color(color, 0.5))
	DrawUtil.sprite(self, Atlas.SHADOW, Rect2(-62, 4, 128, 62))
	DrawUtil.sprite(self, Atlas.STATION, Rect2(-DRAW_SIZE / 2.0, DRAW_SIZE), Color.WHITE if is_ready() else OFF)
	var amount := charge if works else built
	if works and amount >= 1.0:
		return
	var bar := Rect2(-34, 54, 68, 9)
	DrawUtil.rect(self, bar.grow(2.0), Color(0, 0, 0, 0.75))
	DrawUtil.rect(self, Rect2(bar.position, Vector2(bar.size.x * amount, bar.size.y)), color)
