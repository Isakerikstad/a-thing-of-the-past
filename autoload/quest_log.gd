# res://autoload/quest_log.gd
extends Node
## The rent_day quest. Moves forward only. reset() at the title.
## Once it is complete, the home quests (scripts/home_quest.gd) take over.

signal changed(state: State)

enum State { NOT_STARTED, GO, RETURN, COMPLETE }

const SAVE_PATH: String = "user://save.json"
const REWARD_ASSES: int = 224

var state: State = State.NOT_STARTED
var purse_asses: int = 0
var _pending: String = ""
var _home: HomeQuest = HomeQuest.new()


func _ready() -> void:
	Events.dialogue_finished.connect(_on_dialogue_finished)
	Events.map_entered.connect(_on_map_entered)
	_home.changed.connect(func() -> void: changed.emit(state))


func reset() -> void:
	state = State.NOT_STARTED
	purse_asses = 0
	_pending = ""
	_home.reset()
	GameState.flags.clear()
	DataStore.reset_talks()
	changed.emit(state)


func advance() -> void:
	if state == State.COMPLETE:
		return
	state = (state + 1) as State
	changed.emit(state)


## What an NPC says now. Quest talks win; otherwise their own chat.
func lines_for(npc_id: String) -> Array:
	if state == State.COMPLETE:
		var home_lines: Array = _home.lines_for(npc_id)
		if not home_lines.is_empty():
			return home_lines
	if npc_id == "crispus":
		return _crispus_lines()
	if npc_id == target_npc_id() and state == State.GO:
		_pending = "target_done"
		return DataStore.patch_lines("quest_override", "target_scene")
	if npc_id == target_npc_id() and state == State.RETURN:
		return DataStore.get_default_line(npc_id)
	return DataStore.get_npc_talk(npc_id)


## cut_03 in a text box: Crispus sees your item and gives the quest.
func arrival_lines() -> Array:
	if state != State.NOT_STARTED:
		return []
	_pending = "arrived"
	return DataStore.get_scene_lines("cut_03_open") + DataStore.patch_lines("reactions", "merchant_first_sight")


func _crispus_lines() -> Array:
	match state:
		State.NOT_STARTED:
			return arrival_lines()
		State.GO:
			return DataStore.patch_lines("reactions", "merchant_waiting") + DataStore.get_npc_talk("crispus")
		State.RETURN:
			_pending = "returned"
			return DataStore.patch_lines("quest_override", "merchant_return")
	return DataStore.get_npc_talk("crispus")


## cut_05 in a text box: the wall, your name, the billing.
func _ending_lines() -> Array:
	var ending: Dictionary = DataStore.current_patch().get("ending", {})
	var billing: Dictionary = {"speaker": "narrator", "mood": "neutral", "text": str(ending.get("billing", ""))}
	return DataStore.get_scene_lines("cut_05_open") + [billing] + ending.get("lines", [])


func _on_dialogue_finished() -> void:
	_home.on_dialogue_finished()
	var step: String = _pending
	_pending = ""
	match step:
		"arrived":
			advance()
		"target_done":
			if target_npc_id() != "hermeros":
				purse_asses += REWARD_ASSES
			advance()
		"returned":
			advance()
			save_completed(GameState.item_id)
			Events.dialogue_requested.emit(_ending_lines())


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
		State.COMPLETE:
			return _home.objective()
	return ""


## Walking into your garret (and other places) can be a home quest step.
func _on_map_entered(map_id: String) -> void:
	if state != State.COMPLETE:
		return
	var lines: Array = _home.lines_on_enter(map_id)
	if not lines.is_empty():
		Events.dialogue_requested.emit(lines)


## Testing: the rent quest is done (with its pay), and the home quests
## start at the first step of "house" or "villa".
func skip_to_home_quest(quest: String) -> void:
	state = State.COMPLETE
	purse_asses = REWARD_ASSES
	_home.skip_to(quest)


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
