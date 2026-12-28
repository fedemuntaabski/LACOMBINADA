class_name Ground
extends Node2D
## El estacionamiento: baldosas de asfalto que se repiten y, encima, pintura, manchas y tapas.
##
## Nada de esto cambia durante la partida, así que se dibuja una sola vez. Está partido en sectores
## para que Godot saltee los que no se ven.

const SMOOTH_TILE := preload("res://assets/img/asfalto.png")
const BROKEN_TILE := preload("res://assets/img/asfalto_roto.png")
const WORLD_MAP := preload("res://assets/img/luces.png")
const SHADER := preload("res://shaders/ground.gdshader")
const SECTOR := Vector2(600, 504)

const BAY_WIDTH := 90.0
const BAY_DEPTH := 125.0
const BAYS := 6
const LINE_WIDTH := 7.0
## Esquina izquierda y altura central del primer bloque de cocheras. Los demás van cada `Arena.BLOCK`.
const FIRST_BLOCK := Vector2(230, 300)
const CURB_DEPTH := 48.0

## Tamaño del mapa, y dónde van las cocheras, las calles que suben y las que cruzan.
var _size := Vector2.ZERO
var _blocks: Array[Vector2] = []
var _avenues: Array[float] = []
var _streets: Array[float] = []
var _rows := 0
var _sector_count := Vector2i.ZERO
## Lo que hay que dibujar en cada sector: [región, transformación, tamaño, color].
var _sectors: Array[Array] = []


func _init(arena := Arena.size) -> void:
	_size = arena
	var columns := 2 + roundi((arena.x - Arena.SOLO.x) / Arena.BLOCK.x)
	_rows = 2 + roundi((arena.y - Arena.SOLO.y) / Arena.BLOCK.y)
	for column in columns:
		for row in _rows:
			_blocks.append(FIRST_BLOCK + Vector2(column, row) * Arena.BLOCK)
	for i in columns - 1:
		_avenues.append(Arena.SOLO.x / 2.0 + i * Arena.BLOCK.x)
	for i in _rows - 1:
		_streets.append(Arena.SOLO.y / 2.0 + i * Arena.BLOCK.y)
	_sector_count = Vector2i((arena / SECTOR).ceil())
	for i in _sector_count.x * _sector_count.y:
		_sectors.append([])


## Los shaders que pintan según el lugar del mapa (el piso y la noche) usan la misma imagen.
static func set_world_map(shader: ShaderMaterial, arena: Vector2) -> void:
	shader.set_shader_parameter("world_map", WORLD_MAP)
	shader.set_shader_parameter("world_size", arena)
	shader.set_shader_parameter("map_size", Arena.SOLO)
	shader.set_shader_parameter("block_size", Arena.BLOCK)


func _ready() -> void:
	var asphalt := Node2D.new()
	asphalt.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var material_ := ShaderMaterial.new()
	material_.shader = SHADER
	material_.set_shader_parameter("broken", BROKEN_TILE)
	set_world_map(material_, _size)
	asphalt.material = material_
	asphalt.draw.connect(func() -> void:
		asphalt.draw_texture_rect_region(SMOOTH_TILE, Rect2(Vector2.ZERO, _size), Rect2(Vector2.ZERO, _size)))
	add_child(asphalt)
	_place_wear()
	_place_paint()
	_place_objects()
	_place_curb()
	for decals in _sectors:
		var sector := Node2D.new()
		sector.draw.connect(_draw_sector.bind(sector, decals))
		add_child(sector)


func _draw_sector(sector: Node2D, decals: Array) -> void:
	for decal: Array in decals:
		sector.draw_set_transform_matrix(decal[1])
		sector.draw_texture_rect_region(GroundAtlas.TEXTURE, Rect2(-decal[2] / 2.0, decal[2]), decal[0], decal[3])


## Apoya una imagen con el centro en `center`, girada `degrees`.
func _put(region: Rect2, center: Vector2, degrees := 0.0, scale_ := Vector2.ONE, alpha := 1.0) -> void:
	var sector := (center / _size * Vector2(_sector_count)).floor().clamp(Vector2.ZERO, Vector2(_sector_count - Vector2i.ONE))
	_sectors[int(sector.y) * _sector_count.x + int(sector.x)].append(
			[region, Transform2D(deg_to_rad(degrees), center), region.size * scale_, Color(1, 1, 1, alpha)])


func _line(from: Vector2, to: Vector2, yellow := false) -> void:
	var region := GroundAtlas.LINEA_AMARILLA if yellow else GroundAtlas.LINEA_BLANCA
	# En tramos, para que el desgaste no se vea estirado
	var pieces := maxi(1, roundi(from.distance_to(to) / region.size.x))
	var piece := (to - from) / pieces
	for i in pieces:
		_put(region, from + piece * (i + 0.5), rad_to_deg(piece.angle()), Vector2(piece.length(), LINE_WIDTH) / region.size)


func _place_paint() -> void:
	for corner in _blocks:
		_line(corner, corner + Vector2(BAY_WIDTH * BAYS, 0))
		for i in BAYS + 1:
			var x := corner.x + i * BAY_WIDTH
			_line(Vector2(x, corner.y - BAY_DEPTH), Vector2(x, corner.y + BAY_DEPTH), i % 3 == 1)
	for avenue in _avenues:
		for i in floori((_size.y - 238.0) / 110.0):
			_line(Vector2(avenue, 155 + i * 110), Vector2(avenue, 215 + i * 110), true)
	for street in _streets:
		_put(GroundAtlas.RAYADO, Vector2(139, street), 0.0, Vector2(1, 0.9), 0.8)
		_put(GroundAtlas.RAYADO, Vector2(_size.x - 139, street), 0.0, Vector2(1, 0.9), 0.8)
	_place_arrows()
	for avenue in _avenues:
		for street in _streets:
			_put(GroundAtlas.PARE, Vector2(avenue - 90, street + 116))
			_put(GroundAtlas.PARE, Vector2(avenue + 90, street - 112), 180)
		_put(GroundAtlas.SALIDA, Vector2(avenue, _size.y - 88))
		_put(GroundAtlas.SALIDA, Vector2(avenue, 88), 180)


## Lugar (x, y) y grados (z) de cada flecha.
func _place_arrows() -> void:
	var arrows: Array[Vector3] = []
	for avenue in _avenues:
		for row in _rows:
			var y := _arrow_height(row, 240, 218)
			arrows.append(Vector3(avenue - 90, y, 0))
			arrows.append(Vector3(avenue + 90, y, 180))
	for row in _rows:
		arrows.append(Vector3(139, _arrow_height(row, 280, 278), 180))
	for row in _rows:
		arrows.append(Vector3(_size.x - 139, _arrow_height(row, 280, 278), 0))
	for street in _streets:
		for i in _avenues.size() + 1:
			var x := FIRST_BLOCK.x + i * Arena.BLOCK.x
			arrows.append(Vector3(x + (118 if i else 110), street, 90))
			arrows.append(Vector3(x + (408 if i else 430), street, 90))
	for i in arrows.size():
		_put(GroundAtlas.FLECHA_A if i % 3 else GroundAtlas.FLECHA_B, Vector2(arrows[i].x, arrows[i].y), arrows[i].z, Vector2(0.9, 0.9))


## La primera y la última van a esa distancia del borde; las del medio, a la altura de las cocheras.
func _arrow_height(row: int, from_top: float, from_bottom: float) -> float:
	if row == 0:
		return from_top
	return _size.y - from_bottom if row == _rows - 1 else FIRST_BLOCK.y + row * Arena.BLOCK.y


## Grietas, aceite, frenadas y sangre: siempre en el mismo lugar.
func _place_wear() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 77
	var area := _size.x * _size.y / (Arena.SOLO.x * Arena.SOLO.y)
	var kinds: Array[Array] = [
		[13, [GroundAtlas.GRIETA_A, GroundAtlas.GRIETA_B, GroundAtlas.GRIETA_C], 0.8, 1.5, 0.75],
		[10, [GroundAtlas.ACEITE_A, GroundAtlas.ACEITE_B], 0.5, 1.3, 0.8],
		[5, [GroundAtlas.GOMA], 0.8, 1.2, 0.7],
		[7, [GroundAtlas.SANGRE_A, GroundAtlas.SANGRE_B, GroundAtlas.SANGRE_C], 0.6, 1.25, 0.8],
	]
	for kind in kinds:
		for i in roundi(kind[0] * area):
			var center := Vector2(random.randf_range(120, _size.x - 120), random.randf_range(120, _size.y - 120))
			var stretch := Vector2(random.randf_range(kind[2], kind[3]), random.randf_range(kind[2], kind[3]))
			_put(kind[1][random.randi() % kind[1].size()], center, random.randf_range(0, 360), stretch, kind[4] * random.randf_range(0.7, 1.0))


func _place_objects() -> void:
	for b in _blocks.size():
		for i in BAYS:
			if (i * 7 + b * 3) % 5 != 0:  # faltan algunos topes
				for side: float in [-1.0, 1.0]:
					_put(GroundAtlas.TOPE, _blocks[b] + Vector2((i + 0.5) * BAY_WIDTH, side * 15.0), (i * 37 + b * 11) % 7 - 3.0, Vector2(0.86, 0.86))
	for street in _streets:
		for avenue in _avenues:
			_put(GroundAtlas.TAPA, Vector2(avenue, street - 100), avenue * 0.1, Vector2(0.8, 0.8))
			_put(GroundAtlas.REJILLA, Vector2(avenue, street + 186), 0.0, Vector2(0.8, 0.8))
		_put(GroundAtlas.TAPA, Vector2(139, street - 84), 13.9, Vector2(0.8, 0.8))
		_put(GroundAtlas.TAPA, Vector2(_size.x - 139, street - 112), 165.3, Vector2(0.8, 0.8))
		_put(GroundAtlas.REJILLA, Vector2(_size.x - 139, street + 116), 0.0, Vector2(0.8, 0.8))
		for i in _avenues.size() + 1:
			_put(GroundAtlas.REJILLA, Vector2(500 + i * 790, street), 0.0, Vector2(0.8, 0.8))
	var random := RandomNumberGenerator.new()
	random.seed = 5
	for i in roundi(9 * _size.x * _size.y / (Arena.SOLO.x * Arena.SOLO.y)):
		_put(GroundAtlas.PAPELES, Vector2(random.randf_range(90, _size.x - 90), random.randf_range(90, _size.y - 90)), random.randf_range(0, 360))


## Vereda en los cuatro bordes del mapa.
func _place_curb() -> void:
	var length := GroundAtlas.CORDON.size.x
	var thickness := Vector2(1.0, CURB_DEPTH / GroundAtlas.CORDON.size.y)
	for i in ceili(_size.x / length):
		_put(GroundAtlas.CORDON, Vector2((i + 0.5) * length, CURB_DEPTH / 2.0), 180, thickness)
		_put(GroundAtlas.CORDON, Vector2((i + 0.5) * length, _size.y - CURB_DEPTH / 2.0), 0, thickness)
	for i in ceili((_size.y - CURB_DEPTH * 2.0) / length):
		var y := CURB_DEPTH + (i + 0.5) * length
		_put(GroundAtlas.CORDON, Vector2(CURB_DEPTH / 2.0, y), 90, thickness)
		_put(GroundAtlas.CORDON, Vector2(_size.x - CURB_DEPTH / 2.0, y), 270, thickness)
