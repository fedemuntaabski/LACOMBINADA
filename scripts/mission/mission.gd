class_name Mission
extends RefCounted
## Un encargo corto durante la partida: qué hay que hacer, cuánto falta y qué se gana.

enum Kind { KILLS, HUNT, SURVIVE, ZONE, COLLECT, ROUTE, TARGET }
enum Reward { XP, REPAIR, FUEL, DAMAGE, RATE, SHIELD, SLOW, BOMBS }

var kind := Kind.KILLS
var reward := Reward.XP
var goal := 1.0
var progress := 0.0
## Segundos que quedan para cumplirla.
var time_left := 0.0
## Adónde hay que ir, si `has_place`: el centro de la zona, el próximo punto o dónde anda el marcado.
var place := Vector2.ZERO


func is_done() -> bool:
	return progress >= goal


func ratio() -> float:
	return clampf(progress / goal, 0.0, 1.0)


## Las que se cumplen en un lugar del mapa.
func has_place() -> bool:
	return kind == Kind.ZONE or kind == Kind.ROUTE or kind == Kind.TARGET


func text() -> String:
	match kind:
		Kind.KILLS:
			return "Matá %d zombis" % int(goal)
		Kind.HUNT:
			return "Matá %d pesados" % int(goal)
		Kind.SURVIVE:
			return "Aguantá %d s sin que te peguen" % int(goal)
		Kind.ZONE:
			return "Defendé la zona marcada"
		Kind.ROUTE:
			return "Pasá por los %d puntos" % int(goal)
		Kind.TARGET:
			return "Cazá al marcado, que escapa"
	return "Juntá %d orbes" % int(goal)


## Lo que dice la flecha que lleva al lugar.
func place_text() -> String:
	match kind:
		Kind.ROUTE:
			return "PUNTO %d" % (int(progress) + 1)
		Kind.TARGET:
			return "EL MARCADO"
	return "DEFENDÉ ACÁ"


func progress_text() -> String:
	if kind == Kind.TARGET:
		return "SIGUE SUELTO"
	var unit := " s" if kind == Kind.SURVIVE or kind == Kind.ZONE else ""
	return "%d / %d%s" % [int(minf(progress, goal)), int(goal), unit]


func reward_text() -> String:
	match reward:
		Reward.REPAIR:
			return "+%d de blindaje" % int(GameConfig.MISSION_REPAIR)
		Reward.FUEL:
			return "+%d de combustible" % int(GameConfig.MISSION_FUEL)
		Reward.DAMAGE:
			return "+%d %% de daño, %d s" % [roundi((GameConfig.MISSION_DAMAGE - 1.0) * 100.0), int(GameConfig.MISSION_BOOST_TIME)]
		Reward.RATE:
			return "+%d %% de cadencia, %d s" % [roundi((GameConfig.MISSION_RATE - 1.0) * 100.0), int(GameConfig.MISSION_BOOST_TIME)]
		Reward.SHIELD:
			return "Escudo total por %d s" % int(GameConfig.MISSION_SHIELD_TIME)
		Reward.SLOW:
			return "Zombis lentos por %d s" % int(GameConfig.MISSION_SLOW_TIME)
		Reward.BOMBS:
			return "Bombardeo a los zombis"
	return "+%d %% de un nivel" % roundi(GameConfig.MISSION_XP_SHARE * 100.0)
