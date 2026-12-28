class_name Mission
extends RefCounted
## Un encargo corto durante la partida: qué hay que hacer, cuánto falta y qué se gana.

enum Kind { KILLS, HUNT, SURVIVE, ZONE, COLLECT }
enum Reward { XP, REPAIR, FUEL }

var kind := Kind.KILLS
var reward := Reward.XP
var goal := 1.0
var progress := 0.0
## Segundos que quedan para cumplirla.
var time_left := 0.0
## El centro de la zona, si es de defender.
var place := Vector2.ZERO


func is_done() -> bool:
	return progress >= goal


func ratio() -> float:
	return clampf(progress / goal, 0.0, 1.0)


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
	return "Juntá %d orbes" % int(goal)


func progress_text() -> String:
	var unit := " s" if kind == Kind.SURVIVE or kind == Kind.ZONE else ""
	return "%d / %d%s" % [int(minf(progress, goal)), int(goal), unit]


func reward_text() -> String:
	match reward:
		Reward.REPAIR:
			return "+%d de blindaje" % int(GameConfig.MISSION_REPAIR)
		Reward.FUEL:
			return "+%d de combustible" % int(GameConfig.MISSION_FUEL)
	return "+%d %% de un nivel" % roundi(GameConfig.MISSION_XP_SHARE * 100.0)
