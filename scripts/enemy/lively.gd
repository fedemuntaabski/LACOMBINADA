class_name Lively
## Lo que le da vida a un zombi entre un cuadro de la caminata y el siguiente, sin volver a dibujarlo.
##
## Al dibujarlo se anota adentro del color cuánto está corrida la cabeza y en qué momento, y shaders/lively.gdshader la
## devuelve a su lugar como un resorte. Así cuesta lo mismo que antes: solo se dibuja cuando cambia de cuadro.

## Cada cuánto da la vuelta el reloj, en segundos: el del shader es igual.
const LAP := 8.0
## Hasta dónde se puede correr la cabeza, en píxeles.
const LIMIT := Vector2(62, 60)

static var material := _make_material()
static var clock := 0.0


## Una vez por cuadro.
static func step(delta: float) -> void:
	clock = fposmod(clock + delta, LAP)
	RenderingServer.material_set_param(material.get_rid(), &"now", clock)


## Cuánto queda de un empujón que empezó en el momento `since`.
static func swing(since: float) -> float:
	var age := clock - since
	if age < 0.0:
		age += LAP
	return exp(age * -7.0) * cos(age * 10.0)


## Lo que va en la transparencia. Entra justo en los 24 bits que un número de estos guarda sin redondear.
static func pack(bend: Vector2) -> float:
	bend = bend.clamp(-LIMIT, LIMIT)
	return 4.0 + (int(clock * 128.0) & 1023) + ((roundi(bend.x) + 64) << 10) + ((roundi(bend.y / 2.0) + 32) << 17)


static func _make_material() -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = preload("res://shaders/lively.gdshader")
	return made
