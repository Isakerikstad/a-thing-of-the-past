# res://scripts/home_quest.gd
class_name HomeQuest
extends RefCounted
## The home quests, after the rent quest: a garret in the city, then
## Hermeros's vineyard. Steps come from data/dialogue/homes.json, in order.
## A step is "talk to someone" or "walk into a place". Its lines play, it
## sets its flag (house_key opens the garret door), then the next step starts.

signal changed

var step: int = 0
var _pending: int = -1


func reset() -> void:
	step = 0
	_pending = -1


func is_done() -> bool:
	return step >= DataStore.get_home_steps().size()


func current() -> Dictionary:
	var steps: Array = DataStore.get_home_steps()
	return steps[step] if step < steps.size() else {}


## Lines if talking to this person is the current step, else [].
func lines_for(npc_id: String) -> Array:
	return _lines_if("talk", npc_id)


## Lines if walking into this place is the current step, else [].
func lines_on_enter(map_id: String) -> Array:
	return _lines_if("enter", map_id)


func _lines_if(kind: String, id: String) -> Array:
	var now: Dictionary = current()
	if now.is_empty() or str(now.get(kind, "")) != id:
		return []
	_pending = step
	var lines: Variant = now.get("lines", [])
	return lines if lines is Array else []


## The text box closed. If it showed the current step, that step is done.
func on_dialogue_finished() -> void:
	var finished: int = _pending
	_pending = -1
	if finished != step or is_done():
		return
	_finish(current())
	step += 1
	changed.emit()


func _finish(done: Dictionary) -> void:
	var sets: String = str(done.get("sets", ""))
	if not sets.is_empty():
		GameState.flags[sets] = true


## The HUD line: quest title and what to do now. Empty when all are done.
func objective() -> String:
	if is_done():
		return ""
	var now: Dictionary = current()
	return "%s\n%s" % [DataStore.get_home_title(str(now.get("quest", ""))), now.get("objective", "")]


## Where the current step sends you: {"talk": id} or {"enter": map}, with
## "text" (its HUD line). Empty when all are done.
func target() -> Dictionary:
	return {} if is_done() else Guide.step_target(current(), str(current().get("objective", "")))


## Testing: start at the first step of a quest ("house" or "villa"), as if
## every step before it was played.
func skip_to(quest: String) -> void:
	reset()
	for index: int in DataStore.get_home_steps().size():
		var each: Dictionary = DataStore.get_home_steps()[index]
		if str(each.get("quest", "")) == quest:
			break
		_finish(each)
		step = index + 1
	changed.emit()
