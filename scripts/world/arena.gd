class_name Arena
extends RefCounted
## El tamaño del estacionamiento. En equipo crece de a manzanas enteras de cocheras, para que entren todas las camionetas.

const SOLO := Vector2(GameConfig.WORLD_WIDTH, GameConfig.WORLD_HEIGHT)
## Lo que ocupa una manzana, con su calle.
const BLOCK := Vector2(792, 408)
## Manzanas de más a lo ancho y a lo alto, según cuántas camionetas juegan.
const EXTRA_BLOCKS: Array[Vector2] = [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 2)]

## El de la partida en curso.
static var size := SOLO


## Se llama antes de crear la partida: el suelo y lo que hay tirado se acomodan al nacer.
static func fit(crew: int) -> void:
	size = SOLO + BLOCK * EXTRA_BLOCKS[clampi(crew, 1, EXTRA_BLOCKS.size()) - 1]
