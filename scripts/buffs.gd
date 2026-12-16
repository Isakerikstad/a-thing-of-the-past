# res://scripts/buffs.gd
class_name Buffs
extends Node
## Runs the clocks that tick while you walk Rome: street food working on you
## (GameState.buffs, bought at Porcia's stall) and Celer's parcel clock
## (QuestLog.courier). Talks, games and map fades stop them. Main keeps one.
## Text: hustles.json "fun" -> "buffs".

## "quick" (hot dormouse): run speed times this.
const QUICK_RUN: float = 1.35

var in_rome: bool = false


func _process(delta: float) -> void:
	if not in_rome or GameState.mode != GameState.Mode.EXPLORE:
		return
	QuestLog.courier.tick(delta)
	for id: Variant in GameState.buffs.keys():
		var left: float = float(GameState.buffs[id])
		if left < 0.0:
			continue
		left -= delta
		if left <= 0.0:
			GameState.end_buff(str(id))
			Events.toast_requested.emit(str(text().get("end", "%s")) % name_of(str(id)), MinigamePanel.CREAM_DIM)
		else:
			GameState.buffs[id] = left


## Run speed for the player: faster on dormouse legs.
static func run_factor() -> float:
	return QUICK_RUN if GameState.has_buff("quick") else 1.0


static func name_of(id: String) -> String:
	return str(text().get(id, id))


## The HUD line: what is working on you, with seconds left. "" if nothing.
static func hud_text() -> String:
	var parts: PackedStringArray = []
	for id: Variant in GameState.buffs.keys():
		var left: float = float(GameState.buffs[id])
		parts.append(name_of(str(id)) if left < 0.0 else "%s %d" % [name_of(str(id)), ceili(left)])
	return "   ".join(parts)


static func text() -> Dictionary:
	return DataStore.get_fun("buffs")
