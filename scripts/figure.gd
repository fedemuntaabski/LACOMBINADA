class_name Figure
extends RefCounted
## Un personaje que camina: qué cuadro del atlas va según hacia dónde mira y cuánto avanzó.
##
## El atlas trae cinco direcciones (abajo, abajo-derecha, derecha, arriba-derecha y arriba). Las otras
## tres son el reflejo. Los zombis comparten imagen, así que toda la horda sale en una sola pasada de dibujo.

const FRAMES := 6
const EIGHTH := PI / 4.0

static var fast := Figure.new(Atlas.TEXTURE, Atlas.FAST_ZOMBIE, Atlas.FAST_ZOMBIE_AT, Atlas.FAST_ZOMBIE_CELL, 94.0, 62.0)
static var slow := Figure.new(Atlas.TEXTURE, Atlas.SLOW_ZOMBIE, Atlas.SLOW_ZOMBIE_AT, Atlas.SLOW_ZOMBIE_CELL, 124.0, 40.0)
static var explosive := Figure.new(Atlas.TEXTURE, Atlas.EXPLOSIVE_ZOMBIE, Atlas.EXPLOSIVE_ZOMBIE_AT, Atlas.EXPLOSIVE_ZOMBIE_CELL, 100.0, 42.0)
static var spitter := Figure.new(Atlas.TEXTURE, Atlas.SPITTER_ZOMBIE, Atlas.SPITTER_ZOMBIE_AT, Atlas.SPITTER_ZOMBIE_CELL, 102.0, 42.0)
static var buffer := Figure.new(Atlas.TEXTURE, Atlas.BUFFER_ZOMBIE, Atlas.BUFFER_ZOMBIE_AT, Atlas.BUFFER_ZOMBIE_CELL, 106.0, 56.0)
static var brood := Figure.new(Atlas.TEXTURE, Atlas.BROOD_CARRIER, Atlas.BROOD_CARRIER_AT, Atlas.BROOD_CARRIER_CELL, 124.0, 30.0)
static var leaper := Figure.new(Atlas.TEXTURE, Atlas.LEAPER_ZOMBIE, Atlas.LEAPER_ZOMBIE_AT, Atlas.LEAPER_ZOMBIE_CELL, 104.0, 72.0)
static var armored := Figure.new(Atlas.TEXTURE, Atlas.ARMORED_ZOMBIE, Atlas.ARMORED_ZOMBIE_AT, Atlas.ARMORED_ZOMBIE_CELL, 132.0, 38.0)
static var hunter := Figure.new(Atlas.TEXTURE, Atlas.HUNTER_ZOMBIE, Atlas.HUNTER_ZOMBIE_AT, Atlas.HUNTER_ZOMBIE_CELL, 116.0, 27.9)
static var butcher := Figure.new(NightGuardAtlas.TEXTURE, NightGuardAtlas.BUTCHER_ZOMBIE, NightGuardAtlas.BUTCHER_ZOMBIE_AT, NightGuardAtlas.BUTCHER_ZOMBIE_CELL, 155.9, 36.3)
static var electrician := Figure.new(NightGuardAtlas.TEXTURE, NightGuardAtlas.ELECTRICIAN_ZOMBIE, NightGuardAtlas.ELECTRICIAN_ZOMBIE_AT, NightGuardAtlas.ELECTRICIAN_ZOMBIE_CELL, 128.0, 29.9)
static var digger := Figure.new(NightGuardAtlas.TEXTURE, NightGuardAtlas.DIGGER_ZOMBIE, NightGuardAtlas.DIGGER_ZOMBIE_AT, NightGuardAtlas.DIGGER_ZOMBIE_CELL, 148.4, 42.3)
static var bruiser := Figure.new(BossAtlas.TEXTURE, BossAtlas.BRUISER_BOSS, BossAtlas.BRUISER_BOSS_AT, BossAtlas.BRUISER_BOSS_CELL, 246.0, 92.0)
static var infector := Figure.new(BossAtlas.TEXTURE, BossAtlas.INFECTOR_BOSS, BossAtlas.INFECTOR_BOSS_AT, BossAtlas.INFECTOR_BOSS_CELL, 196.0, 58.0)
static var stalker := Figure.new(BossAtlas.TEXTURE, BossAtlas.STALKER_BOSS, BossAtlas.STALKER_BOSS_AT, BossAtlas.STALKER_BOSS_CELL, 204.0, 80.0)
static var scrapper := Figure.new(BossAtlas.TEXTURE, BossAtlas.SCRAPPER_BOSS, BossAtlas.SCRAPPER_BOSS_AT, BossAtlas.SCRAPPER_BOSS_CELL, 222.0, 60.0)
static var night_guard := Figure.new(NightGuardAtlas.TEXTURE, NightGuardAtlas.NIGHT_GUARD, NightGuardAtlas.NIGHT_GUARD_AT, NightGuardAtlas.NIGHT_GUARD_CELL, 410.0, 124.0)

## Píxeles que avanza en un paso completo: así los pies no patinan.
var stride: float
## Altura de la cabeza y de los pies respecto del centro.
var head: float
var feet: float
## A qué altura está la cabeza en cada cuadro de los que vienen de frente: cuánto sube y baja al caminar.
var tops := PackedFloat32Array()

var _texture: Texture2D
var _sources: Array[Rect2] = []
var _places: Array[Rect2] = []
var _shadow: Rect2


## `side` es cuánto mide en pantalla la celda entera, que en el atlas mide `cell`.
func _init(texture: Texture2D, regions: Array[Rect2], corners: Array[Vector2], cell: float, side: float, stride_: float) -> void:
	_texture = texture
	stride = stride_
	var ratio := side / cell
	for direction in 8:
		for frame in FRAMES:
			var index := (direction if direction <= 4 else 8 - direction) * FRAMES + frame
			var place := Rect2(corners[index] * ratio, regions[index].size * ratio)
			if direction > 4:
				# Con ancho negativo Godot dibuja la imagen espejada en el mismo lugar
				place.position.x = -place.end.x
				place.size.x = -place.size.x
			_sources.append(regions[index])
			_places.append(place)
			# De espaldas levantan los brazos: para la barra de vida cuenta la cabeza de los que vienen de frente
			if direction == 0:
				tops.append(place.position.y)
			if direction <= 1:
				head = minf(head, place.position.y)
			elif direction == 2:
				feet = maxf(feet, place.end.y - side * 0.05)
	_shadow = Rect2(-side * 0.24, feet - side * 0.12, side * 0.48, side * 0.24)


## De 0 (abajo) a 7, en sentido contrario a las agujas del reloj. `current` evita que titile en el límite entre dos.
static func direction_of(way: Vector2, current: int) -> int:
	var turn := atan2(way.x, way.y) / EIGHTH
	if absf(wrapf(turn - current, -4.0, 4.0)) < 0.62:
		return current
	return roundi(turn) & 7


func draw(item: CanvasItem, direction: int, frame: int, center := Vector2.ZERO, color := Color.WHITE) -> void:
	var index := direction * FRAMES + frame
	var place := _places[index]
	place.position += center
	item.draw_texture_rect_region(_texture, place, _sources[index], color)


func draw_shadow(item: CanvasItem, center := Vector2.ZERO, strength := 1.0) -> void:
	item.draw_texture_rect_region(Atlas.TEXTURE, Rect2(_shadow.position + center, _shadow.size), Atlas.SHADOW, Color(1, 1, 1, strength))
