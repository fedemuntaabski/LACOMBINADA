class_name XPOrb
extends RefCounted
## Orbe de experiencia: vuela hacia la camioneta cuando está cerca.

enum Rarity { NORMAL, SPECIAL, UNIQUE }

const MULTIPLIERS: Array[float] = [1.0, 1.5, 3.0]
const SPRITES: Array[Rect2] = [Atlas.ORB_NORMAL, Atlas.ORB_SPECIAL, Atlas.ORB_UNIQUE]
const GLOW_COLORS: Array[Color] = [Color(0.588, 0.784, 1.0), Color(1.0, 0.863, 0.588), Color(1.0, 0.588, 1.0)]
const RADIUS := GameConfig.XP_ORB_SIZE / 2.0
const SIDE := Vector2(RADIUS, RADIUS) * 2.0
const HALO := Vector2(RADIUS + 0.7, RADIUS + 0.7) * 2.0 * DrawUtil.DISC_MARGIN

## Centro del orbe.
var position: Vector2
var value: int
var rarity: Rarity

## Va hacia una camioneta.
var attracted := false

var _glow_phase := randf() * TAU


func _init(center: Vector2, base_value: int, orb_rarity: Rarity) -> void:
	position = center
	rarity = orb_rarity
	value = roundi(base_value * MULTIPLIERS[rarity])


## Se acerca a la camioneta, que está a menos de `reach`: más rápido cuanto más cerca.
func pull(delta: float, player_position: Vector2, reach: float) -> void:
	attracted = true
	var strength := 1.0 + (1.0 - sqrt(position.distance_squared_to(player_position)) / reach) * 2.0
	position += position.direction_to(player_position) * GameConfig.XP_ORB_MAGNET_SPEED * strength * delta


## `clock` son los segundos que lleva la partida: el brillo sube y baja.
func draw_on(item: CanvasItem, clock: float) -> void:
	var glow := 0.7 + 0.3 * sin(_glow_phase + clock * 3.0)
	var color := GLOW_COLORS[rarity]
	if attracted:
		DrawUtil.disc(item, position, RADIUS + 4.0, Color(color, 80 / 255.0 * glow))
	item.draw_texture_rect_region(Atlas.TEXTURE, Rect2(position - HALO / 2.0, HALO), Atlas.DISC, Color(color, 100 / 255.0 * glow))
	item.draw_texture_rect_region(Atlas.TEXTURE, Rect2(position - SIDE / 2.0, SIDE), SPRITES[rarity])
