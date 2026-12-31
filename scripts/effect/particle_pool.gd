class_name ParticlePool
extends MultiMeshInstance2D
## Partículas que mueve la placa de video (shaders/particles.gdshader). Acá solo se anotan al nacer.
##
## El lugar es fijo: cuando se llena, cada partícula nueva reemplaza a la más vieja. Así la memoria
## no crece durante la partida.

## En el orden de efectos.png y de la tabla del shader. SKID no tiene dibujo propio, y sus dos tamaños son largo y ancho.
enum Kind {
	GLOW, SPARK, SMOKE_A, SMOKE_B, FIRE_A, FIRE_B, MUZZLE, SHOCKWAVE,
	CASING, DROPS, SPLAT_A, SCORCH, DEBRIS, BURST, TRAIL, SPLAT_B, SKID,
}

const SHEET := preload("res://assets/img/efectos.png")
const SHADER := preload("res://shaders/particles.gdshader")

var now := 0.0

var _capacity: int
var _next := 0
var _last_death := 0.0
var _rid: RID
var _shader := ShaderMaterial.new()


func _init(capacity: int) -> void:
	_capacity = capacity
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = _square()
	multimesh.instance_count = capacity
	# Sin esto Godot recorre todas las partículas en cada cuadro para calcular cuánto ocupan
	multimesh.custom_aabb = AABB(Vector3(-1000, -1000, -1), Vector3(Arena.size.x + 2000, Arena.size.y + 2000, 2))
	_rid = multimesh.get_rid()
	_shader.shader = SHADER
	material = _shader
	texture = SHEET
	hide()


func step(delta: float) -> void:
	now += delta
	visible = now < _last_death
	if visible:
		_shader.set_shader_parameter("now", now)


func set_ambient(color: Color) -> void:
	_shader.set_shader_parameter("ambient", Vector3(color.r, color.g, color.b))


func is_idle() -> bool:
	return now >= _last_death


## `sizes` es el tamaño al nacer y al morir; `delay`, cuánto tarda en aparecer.
func emit(kind: Kind, center: Vector2, velocity: Vector2, sizes: Vector2, life: float, color: Color,
		angle := 0.0, delay := 0.0) -> void:
	var birth := now + delay
	RenderingServer.multimesh_instance_set_transform_2d(_rid, _next, Transform2D(velocity, Vector2(birth, life), center))
	RenderingServer.multimesh_instance_set_color(_rid, _next, color)
	RenderingServer.multimesh_instance_set_custom_data(_rid, _next, Color(kind, sizes.x, sizes.y, angle))
	_next = (_next + 1) % _capacity
	_last_death = maxf(_last_death, birth + life)


## Un cuadrado de lado 1. No usa QuadMesh porque el motor recortado de la web no lo trae.
static func _square() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5)])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
	return mesh
