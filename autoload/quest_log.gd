# res://autoload/quest_log.gd
extends Node
## The rent_day quest. Moves forward only. reset() at the title.

signal changed(state: State)

enum State { NOT_STARTED, GO, RETURN, COMPLETE }

const SAVE_PATH: String = "user://save.json"
const REWARD_ASSES: int = 224

var state: State = State.NOT_STARTED
var purse_asses: int = 0
var _pending: String = ""


func _ready() -> void:
	Events.dialogue_finished.connect(_on_dialogue_finished)


func reset() -> void:
	state = State.NOT_STARTED
	purse_asses = 0
	_pending = ""
	GameState.flags.clear()
	DataStore.reset_talks()
	changed.emit(state)


func advance() -> void:
	if state == State.COMPLETE:
		return
	state = (state + 1) as State
	changed.emit(state)


## What an NPC says now. Quest talks win; otherwise their own chat.
## A quest cutaway is asked for through Events and returns no lines.
func lines_for(npc_id: String) -> Array:
	if npc_id == "crispus":
		return _crispus_lines()
	if npc_id == target_npc_id() and state == State.GO:
		Events.cutaway_requested.emit("cut_04")
		return []
	if npc_id == target_npc_id() and state == State.RETURN:
		return DataStore.get_default_line(npc_id)
	return DataStore.get_npc_talk(npc_id)


## cut_03: Crispus sees your item and gives the quest.
func cut_03_lines() -> Array:
	return DataStore.get_scene_lines("cut_03_open") + DataStore.patch_lines("reactions", "merchant_first_sight")


## cut_04: the target scene, after you press "<Use> <item>".
func cut_04_lines() -> Array:
	return DataStore.patch_lines("quest_override", "target_scene")


## The button in cut_04, e.g. "Use Pocket Knife".
func cut_04_action() -> String:
	var patch: Dictionary = DataStore.current_patch()
	var action: String = str(patch.get("quest_override", {}).get("item_action", "use"))
	var item_name: String = str(patch.get("item", {}).get("display_name", ""))
	return DataStore.get_ui_text("action_" + action) % item_name


## cut_05: cut_05_open, then the billing painted on the wall, then the ending.
func cut_05_lines() -> Array:
	return DataStore.get_scene_lines("cut_05_open")


func cut_05_billing() -> String:
	return str(DataStore.current_patch().get("ending", {}).get("billing", ""))


func cut_05_ending_lines() -> Array:
	return DataStore.patch_lines("ending", "lines")


## Main calls these when a quest cutaway ends.
func finish_cutaway(cutaway_id: String) -> void:
	if cutaway_id == "cut_03" and state == State.NOT_STARTED:
		advance()
	elif cutaway_id == "cut_04" and state == State.GO:
		if target_npc_id() != "hermeros":
			purse_asses += REWARD_ASSES
		advance()


func _crispus_lines() -> Array:
	match state:
		State.NOT_STARTED:
			Events.cutaway_requested.emit("cut_03")
			return []
		State.GO:
			return DataStore.patch_lines("reactions", "merchant_waiting") + DataStore.get_npc_talk("crispus")
		State.RETURN:
			_pending = "returned"
			return DataStore.patch_lines("quest_override", "merchant_return")
	return DataStore.get_npc_talk("crispus")


## merchant_return ends: the quest is done, save it and play cut_05.
func _on_dialogue_finished() -> void:
	if _pending != "returned":
		return
	_pending = ""
	advance()
	save_completed(GameState.item_id)
	Events.cutaway_requested.emit("cut_05")


func is_complete() -> bool:
	return state == State.COMPLETE


func target_npc_id() -> String:
	return str(DataStore.current_patch().get("quest_override", {}).get("target_npc_id", ""))


## The HUD line: quest title and what to do now. Empty before and after.
func objective() -> String:
	var quest: Dictionary = DataStore.current_patch().get("quest_override", {})
	match state:
		State.GO:
			return "%s\n%s" % [quest.get("title", ""), quest.get("objective_go", "")]
		State.RETURN:
			return "%s\n%s" % [quest.get("title", ""), quest.get("objective_return", "")]
	return ""


## Adds the finished item to user://save.json.
func save_completed(item_id: String) -> void:
	var completed: Array = []
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file != null:
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if parsed is Dictionary and parsed.get("completed_items") is Array:
			completed = parsed["completed_items"]
		file.close()
	if not item_id in completed:
		completed.append(item_id)
	file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("QuestLog: could not write " + SAVE_PATH)
		return
	file.store_string(JSON.stringify({"save_version": 1, "completed_items": completed}))
