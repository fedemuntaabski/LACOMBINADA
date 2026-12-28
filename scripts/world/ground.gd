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
const SIZE := Vector2(GameConfig.WORLD_WIDTH, GameConfig.WORLD_HEIGHT)
const SECTORS := Vector2i(3, 2)

const BAY_WIDTH := 90.0
const BAY_DEPTH := 125.0
const BAYS := 6
const LINE_WIDTH := 7.0
## Esquina izquierda y altura central de cada bloque de cocheras.
const BLOCKS: Array[Vector2] = [Vector2(230, 300), Vector2(230, 708), Vector2(1022, 300), Vector2(1022, 708)]
const CURB_DEPTH := 48.0

## Lo que hay que dibujar en cada sector: [región, transformación, tamaño, color].
var _sectors: Array[Array] = []


func _init() -> void:
	for i in SECTORS.x * SECTORS.y:
		_sectors.append([])


func _ready() -> void:
	var asphalt := Node2D.new()
	asphalt.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var material_ := ShaderMaterial.new()
	material_.shader = SHADER
	material_.set_shader_parameter("broken", BROKEN_TILE)
	material_.set_shader_parameter("world_map", WORLD_MAP)
	material_.set_shader_parameter("world_size", SIZE)
	asphalt.material = material_
	asphalt.draw.connect(func() -> void:
		asphalt.draw_texture_rect_region(SMOOTH_TILE, Rect2(Vector2.ZERO, SIZE), Rect2(Vector2.ZERO, SIZE)))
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
	var sector := (center / SIZE * Vector2(SECTORS)).floor().clamp(Vector2.ZERO, Vector2(SECTORS - Vector2i.ONE))
	_sectors[int(sector.y) * SECTORS.x + int(sector.x)].append(
			[region, Transform2D(deg_to_rad(degrees), center), region.size * scale_, Color(1, 1, 1, alpha)])


func _line(from: Vector2, to: Vector2, yellow := false) -> void:
	var region := GroundAtlas.LINEA_AMARILLA if yellow else GroundAtlas.LINEA_BLANCA
	# En tramos, para que el desgaste no se vea estirado
	var pieces := maxi(1, roundi(from.distance_to(to) / region.size.x))
	var piece := (to - from) / pieces
	for i in pieces:
		_put(region, from + piece * (i + 0.5), rad_to_deg(piece.angle()), Vector2(piece.length(), LINE_WIDTH) / region.size)


func _place_paint() -> void:
	for corner in BLOCKS:
		_line(corner, corner + Vector2(BAY_WIDTH * BAYS, 0))
		for i in BAYS + 1:
			var x := corner.x + i * BAY_WIDTH
			_line(Vector2(x, corner.y - BAY_DEPTH), Vector2(x, corner.y + BAY_DEPTH), i % 3 == 1)
	for i in 7:
		_line(Vector2(896, 155 + i * 110), Vector2(896, 215 + i * 110), true)
	for x: float in [139.0, 1653.0]:
		_put(GroundAtlas.RAYADO, Vector2(x, 504), 0.0, Vector2(1, 0.9), 0.8)
	var arrows: Array[Vector3] = [
		Vector3(806, 240, 0), Vector3(986, 240, 180), Vector3(806, 790, 0), Vector3(986, 790, 180), Vector3(139, 280, 180), Vector3(139, 730, 180),
		Vector3(1653, 280, 0), Vector3(1653, 730, 0), Vector3(340, 504, 90), Vector3(660, 504, 90), Vector3(1140, 504, 90), Vector3(1430, 504, 90),
	]
	for i in arrows.size():
		_put(GroundAtlas.FLECHA_A if i % 3 else GroundAtlas.FLECHA_B, Vector2(arrows[i].x, arrows[i].y), arrows[i].z, Vector2(0.9, 0.9))
	_put(GroundAtlas.PARE, Vector2(806, 620))
	_put(GroundAtlas.PARE, Vector2(986, 392), 180)
	_put(GroundAtlas.SALIDA, Vector2(896, 920))
	_put(GroundAtlas.SALIDA, Vector2(896, 88), 180)


## Grietas, aceite, frenadas y sangre: siempre en el mismo lugar.
func _place_wear() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 77
	var kinds: Array[Array] = [
		[13, [GroundAtlas.GRIETA_A, GroundAtlas.GRIETA_B, GroundAtlas.GRIETA_C], 0.8, 1.5, 0.75],
		[10, [GroundAtlas.ACEITE_A, GroundAtlas.ACEITE_B], 0.5, 1.3, 0.8],
		[5, [GroundAtlas.GOMA], 0.8, 1.2, 0.7],
		[7, [GroundAtlas.SANGRE_A, GroundAtlas.SANGRE_B, GroundAtlas.SANGRE_C], 0.6, 1.25, 0.8],
	]
	for kind in kinds:
		for i in kind[0]:
			var center := Vector2(random.randf_range(120, SIZE.x - 120), random.randf_range(120, SIZE.y - 120))
			var stretch := Vector2(random.randf_range(kind[2], kind[3]), random.randf_range(kind[2], kind[3]))
			_put(kind[1][random.randi() % kind[1].size()], center, random.randf_range(0, 360), stretch, kind[4] * random.randf_range(0.7, 1.0))


func _place_objects() -> void:
	for b in BLOCKS.size():
		for i in BAYS:
			if (i * 7 + b * 3) % 5 != 0:  # faltan algunos topes
				for side: float in [-1.0, 1.0]:
					_put(GroundAtlas.TOPE, BLOCKS[b] + Vector2((i + 0.5) * BAY_WIDTH, side * 15.0), (i * 37 + b * 11) % 7 - 3.0, Vector2(0.86, 0.86))
	for center: Vector2 in [Vector2(896, 404), Vector2(139, 420), Vector2(1653, 392)]:
		_put(GroundAtlas.TAPA, center, center.x * 0.1, Vector2(0.8, 0.8))
	for center: Vector2 in [Vector2(896, 690), Vector2(500, 504), Vector2(1290, 504), Vector2(1653, 620)]:
		_put(GroundAtlas.REJILLA, center, 0.0, Vector2(0.8, 0.8))
	var random := RandomNumberGenerator.new()
	random.seed = 5
	for i in 9:
		_put(GroundAtlas.PAPELES, Vector2(random.randf_range(90, SIZE.x - 90), random.randf_range(90, SIZE.y - 90)), random.randf_range(0, 360))


## Vereda en los cuatro bordes del mapa.
func _place_curb() -> void:
	var length := GroundAtlas.CORDON.size.x
	var thickness := Vector2(1.0, CURB_DEPTH / GroundAtlas.CORDON.size.y)
	for i in ceili(SIZE.x / length):
		_put(GroundAtlas.CORDON, Vector2((i + 0.5) * length, CURB_DEPTH / 2.0), 180, thickness)
		_put(GroundAtlas.CORDON, Vector2((i + 0.5) * length, SIZE.y - CURB_DEPTH / 2.0), 0, thickness)
	for i in ceili((SIZE.y - CURB_DEPTH * 2.0) / length):
		var y := CURB_DEPTH + (i + 0.5) * length
		_put(GroundAtlas.CORDON, Vector2(CURB_DEPTH / 2.0, y), 90, thickness)
		_put(GroundAtlas.CORDON, Vector2(SIZE.x - CURB_DEPTH / 2.0, y), 270, thickness)
