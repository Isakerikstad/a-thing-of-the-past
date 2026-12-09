# res://scripts/sway_talks.gd
class_name SwayTalks
extends RefCounted
## "Talk them round": the debate game in ordinary conversations. From the
## second talk, a main character with an open talk offers it at the end of
## their chat. A choice with "game": "sway" and "sway": <talk id> opens
## scenes/minigames/sway_game.gd. Win once and that talk is done for good
## (flag sway_<id>_won); lose and you can try again, a bit less trusted.
## Text: data/dialogue/talks.json "fun" -> "sway".

signal changed

## The talk the next sway game plays (set by the choice that opens it).
var current: String = ""


func reset() -> void:
	current = ""


## The offer at the end of a chat: the first open talk of this person.
func offer_for(npc_id: String) -> Array:
	var talk_id: String = open_talk(npc_id)
	if talk_id.is_empty():
		return []
	var lines: Variant = DataStore.get_sway(talk_id).get("offer", [])
	return lines if lines is Array else []


## The first talk of this person you could have now, or "".
func open_talk(npc_id: String) -> String:
	var talks: Dictionary = DataStore.get_sway_talks()
	for talk_id: Variant in talks.keys():
		var talk: Dictionary = talks[talk_id] if talks[talk_id] is Dictionary else {}
		if str(talk.get("npc", "")) == npc_id and is_open(str(talk_id)):
			return str(talk_id)
	return ""


## Not won yet, and its gates are open (rent quest, a flag, an item, trust).
func is_open(talk_id: String) -> bool:
	var talk: Dictionary = DataStore.get_sway(talk_id)
	if talk.is_empty() or GameState.flags.has(won_flag(talk_id)):
		return false
	if talk.get("after_quest", false) and not QuestLog.is_complete():
		return false
	var needs: String = str(talk.get("needs", ""))
	if not needs.is_empty() and not GameState.flags.has(needs):
		return false
	var item: String = str(talk.get("item", ""))
	if not item.is_empty() and item != GameState.item_id:
		return false
	return GameState.get_trust(str(talk.get("npc", ""))) >= int(talk.get("min_trust", 1))


static func won_flag(talk_id: String) -> String:
	return "sway_%s_won" % talk_id


## Remembers which talk a "Talk them round" choice starts.
func on_choice_made(choice: Dictionary) -> void:
	var talk_id: String = str(choice.get("sway", ""))
	if not talk_id.is_empty():
		current = talk_id


## The game is over. Rewards (or the sulk), then the lines to play.
func on_finished(won: bool) -> Array:
	var talk: Dictionary = DataStore.get_sway(current)
	var end_value: Variant = talk.get("won" if won else "lost", {})
	var end: Dictionary = end_value if end_value is Dictionary else {}
	var npc_id: String = str(talk.get("npc", ""))
	GameState.change_trust(npc_id, int(end.get("trust", 1 if won else -1)))
	QuestLog.add_asses(int(end.get("asses", 0)))
	var sets: String = str(end.get("sets", ""))
	if not sets.is_empty():
		GameState.flags[sets] = true
	if won:
		GameState.flags[won_flag(current)] = true
	GameState.add_stat("sway_won" if won else "sway_lost")
	current = ""
	changed.emit()
	var lines: Variant = end.get("lines", [])
	return lines if lines is Array else []
