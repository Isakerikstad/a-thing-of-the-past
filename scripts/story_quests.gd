# res://scripts/story_quests.gd
class_name StoryQuests
extends RefCounted
## Side stories you stumble into all over Rome (data/dialogue/stories.json).
## Each story is a list of steps, played in order, and several can run at
## once. A step is "talk to someone" or "walk into a place". Its lines play,
## then its rewards apply and the next step starts. The first step starts the
## story; until then it shows nothing on the HUD. A step's "objective" is
## what the HUD says once that step is done: where to go next.
##
## A step may end in a beating: "beaten": {"map", "spot", "cost", "lines"}.
## The screen shakes, everything goes black, and you wake up at that spot.
##
## Romances are stories too. A step may need trust ("min_trust": 3 means the
## person you talk to must trust you 3 or more). "stop_unless": flag ends
## the story after that step unless a choice set the flag (you stayed
## friends). "night": {"map", "spot", "lines"} fades to black with no shakes
## and you wake up there: the love scene happens off screen.
## "moved": {"map", "spot", "lines"} is the same walk without the beating
## (someone takes you there). "game": "trial" opens that mini-game after
## ("battle:<id>" a squad battle; lose it and the step plays again, with its
## "retry_lines" if it has them).
##
## Missions (data/dialogue/missions.json) are stories that use more keys:
## "goal": the HUD text while this step is the one to do (wins over the
## step before's "objective"). "if": flag (or a list, all needed) and
## "unless": flag: the step is skipped when it doesn't fit, so choices
## branch the story.
## Choices may carry "act" (your pretending lands, or flops if negative) and
## "learn" (you found something out). A step's "check" judges them when its
## talk ends: see scripts/mission_rules.gd.

signal changed

const BEATING_SHAKES: Array[float] = [6.0, 9.0, 12.0]
const BEATING_GAP: float = 0.18
const MAX_SHOWN: int = 2
## Black before the morning after, in seconds.
const NIGHT_PAUSE: float = 0.6
const LOVE_COLOR: Color = Color("#E89AB0")

## Story id -> index of its current step.
var progress: Dictionary = {}
var beatings: int = 0
## The story the player chose to follow (journal or G). It shows first on
## the HUD and gets the guide arrow. "" lets the newest stories show.
var followed: String = ""
## Story ids in the order you started them.
var _started: Array[String] = []
var _pending: String = ""
var _wake_lines: Array = []
## A beating earned by a choice (saying the wrong thing). Lands after the talk.
var _choice_beating: Dictionary = {}
## Story id -> {"act": n, "learn": n}, counted since the last check.
var _cover: Dictionary = {}
var _owner: Node


func _init(owner: Node) -> void:
	_owner = owner


func reset() -> void:
	progress.clear()
	_started.clear()
	beatings = 0
	_pending = ""
	_wake_lines = []
	_choice_beating = {}
	_cover = {}
	followed = ""


## A choice with "beaten": {map, spot, cost, lines}. You get it once the talk ends.
func beat_after_talk(beaten: Dictionary) -> void:
	_choice_beating = beaten


## A lost battle (scripts/battles.gd): the step that started it plays again.
func rewind(story_id: String) -> void:
	if step_index(story_id) <= 0:
		return
	progress[story_id] = step_index(story_id) - 1
	GameState.flags.erase("story_%s_done" % story_id)
	changed.emit()


## An answer during a story's talk: count its acting and learning.
func on_choice(choice: Dictionary) -> void:
	if _pending.is_empty() or not (choice.has("act") or choice.has("learn")):
		return
	var cover: Dictionary = _cover.get(_pending, {"act": 0, "learn": 0})
	for key: String in ["act", "learn"]:
		cover[key] = int(cover[key]) + int(choice.get(key, 0))
	_cover[_pending] = cover
	MissionRules.show_cover(choice)


func is_done(story_id: String) -> bool:
	return step_index(story_id) >= _steps(story_id).size()


func step_index(story_id: String) -> int:
	return int(progress.get(story_id, 0))


## Lines if talking to this person is a current step, else [].
func lines_for(npc_id: String) -> Array:
	return _lines_if("talk", npc_id)


## Lines if walking into this place is a current step, else [].
func lines_on_enter(map_id: String) -> Array:
	if not _wake_lines.is_empty():
		var wake: Array = _wake_lines
		_wake_lines = []
		return wake
	return _lines_if("enter", map_id)


func _lines_if(kind: String, id: String) -> Array:
	for story_id: Variant in DataStore.get_stories().keys():
		var now: Dictionary = _current(str(story_id))
		if now.is_empty() or str(now.get(kind, "")) != id or not _is_open(str(story_id), now):
			continue
		_pending = str(story_id)
		var lines: Variant = now.get("lines", [])
		if GameState.flags.has("retry_" + str(story_id)) and now.get("retry_lines") is Array:
			lines = now["retry_lines"]
		return lines if lines is Array else []
	return []


## A story's first step waits for its "needs" flag; any step may have one too.
## A story may also need an item ("item") or the rent quest done ("after_quest").
func _is_open(story_id: String, step: Dictionary) -> bool:
	var story: Dictionary = DataStore.get_story(story_id)
	var item: String = str(story.get("item", ""))
	if not item.is_empty() and item != GameState.item_id:
		return false
	if story.get("after_quest", false) and not QuestLog.is_complete():
		return false
	for gate: Variant in [story.get("needs", ""), step.get("needs", "")]:
		if not str(gate).is_empty() and not GameState.flags.has(str(gate)):
			return false
	return GameState.get_trust(str(step.get("talk", ""))) >= int(step.get("min_trust", 0))


## The text box closed. If it showed a current step, that step is done.
func on_dialogue_finished() -> void:
	var story_id: String = _pending
	_pending = ""
	var choice_beating: Dictionary = _choice_beating
	_choice_beating = {}
	if not choice_beating.is_empty() and not _current(story_id).get("beaten") is Dictionary:
		_beat_up(choice_beating)
	if story_id.is_empty() or is_done(story_id):
		return
	var done: Dictionary = _current(story_id)
	if done.get("check") is Dictionary and not _judge(story_id, done["check"]):
		return
	progress[story_id] = step_index(story_id) + 1
	if not story_id in _started:
		_started.append(story_id)
	_reward(done)
	_skip_closed(story_id)
	var friends_only: String = str(done.get("stop_unless", ""))
	if not friends_only.is_empty() and not GameState.flags.has(friends_only):
		progress[story_id] = _steps(story_id).size()
	if is_done(story_id):
		GameState.flags["story_%s_done" % story_id] = true
	changed.emit()
	if done.get("beaten") is Dictionary:
		_beat_up(done["beaten"])
	elif done.get("night") is Dictionary:
		_spend_night(done["night"])
	elif done.get("moved") is Dictionary:
		_move(done["moved"])
	var game: String = str(done.get("game", ""))
	if not game.is_empty():
		Events.minigame_requested.emit.call_deferred(game)


## The check at the end of a talk. False if the step must be played again.
func _judge(story_id: String, check: Dictionary) -> bool:
	var outcome: Dictionary = MissionRules.judge(_cover.get(story_id, {}), check)
	_cover.erase(story_id)
	_reward(outcome)
	var lines: Variant = outcome.get("lines", [])
	if lines is Array and not lines.is_empty():
		Events.dialogue_requested.emit.call_deferred(lines)
	if outcome.get("beaten") is Dictionary:
		_beat_up(outcome["beaten"])
	if outcome.get("end", false):
		progress[story_id] = _steps(story_id).size()
		GameState.flags["story_%s_failed" % story_id] = true
		changed.emit()
		return false
	return not outcome.get("retry", false)


## Steps whose "if" flag is missing, or whose "unless" flag is set, are passed by.
func _skip_closed(story_id: String) -> void:
	while not is_done(story_id):
		var step: Dictionary = _current(story_id)
		var needed: Variant = step.get("if", [])
		var all_set: bool = GameState.flags.has_all(needed if needed is Array else [needed])
		var unless: String = str(step.get("unless", ""))
		if all_set and (unless.is_empty() or not GameState.flags.has(unless)):
			return
		progress[story_id] = step_index(story_id) + 1


func _reward(done: Dictionary) -> void:
	var sets: String = str(done.get("sets", ""))
	if not sets.is_empty():
		GameState.flags[sets] = true
	QuestLog.purse_asses += int(done.get("asses", 0))
	var trust: Variant = done.get("trust", {})
	if trust is Dictionary:
		for npc_id: Variant in trust.keys():
			GameState.change_trust(str(npc_id), int(trust[npc_id]))
	MissionRules.add_name(str(done.get("rep", "")))


## Three hits, a thud, black, and you wake up somewhere else, poorer.
func _beat_up(beaten: Dictionary) -> void:
	beatings += 1
	var cost: int = mini(int(beaten.get("cost", 0)), QuestLog.purse_asses)
	QuestLog.purse_asses -= cost
	_wake_lines = []
	var lines: Variant = beaten.get("lines", [])
	if lines is Array:
		_wake_lines = lines.duplicate()
	_wake_lines.append(_bruise_line(cost))
	for strength: float in BEATING_SHAKES:
		Events.shake_requested.emit(strength)
		await _owner.get_tree().create_timer(BEATING_GAP).timeout
	while GameState.mode != GameState.Mode.EXPLORE:
		await _owner.get_tree().process_frame
	Events.map_exit_entered.emit(str(beaten.get("map", "")), str(beaten.get("spot", "")))


## Fade to black, a pause, and the morning after somewhere else.
func _spend_night(night: Dictionary) -> void:
	GameState.add_stat("nights")
	var lines: Variant = night.get("lines", [])
	_wake_lines = lines.duplicate() if lines is Array else []
	var toast: String = str(night.get("toast", ""))
	while GameState.mode != GameState.Mode.EXPLORE:
		await _owner.get_tree().process_frame
	await _owner.get_tree().create_timer(NIGHT_PAUSE).timeout
	Events.map_exit_entered.emit(str(night.get("map", "")), str(night.get("spot", "")))
	if not toast.is_empty():
		Events.toast_requested.emit(toast, LOVE_COLOR)
## Fade out and in somewhere else, with lines to play on arrival.
func _move(moved: Dictionary) -> void:
	var lines: Variant = moved.get("lines", [])
	_wake_lines = lines.duplicate() if lines is Array else []
	while GameState.mode != GameState.Mode.EXPLORE:
		await _owner.get_tree().process_frame
	Events.map_exit_entered.emit(str(moved.get("map", "")), str(moved.get("spot", "")))


## A narrator line that counts your beatings, from stories.json "bruises".
func _bruise_line(cost: int) -> Dictionary:
	var texts: Array = DataStore.get_story_text("bruises")
	var text: String = str(texts[mini(beatings, texts.size()) - 1]) if not texts.is_empty() else ""
	if cost > 0:
		text += " " + DataStore.get_story_text("robbed_one")[0] % cost
	return {"speaker": "narrator", "mood": "neutral", "text": text.strip_edges()}


## HUD lines: what to do now in the stories under way. The followed one
## comes first, marked; then the newest, MAX_SHOWN in all. The rest are
## counted ("+2 more stories").
func objectives() -> PackedStringArray:
	var parts: PackedStringArray = []
	for story_id: String in running():
		if story_id != followed:
			parts.append("- " + _goal_text(story_id))
	if running().has(followed):
		parts.append(DataStore.get_mission_ui().get("followed", "> %s") % _goal_text(followed))
		parts = parts.slice(parts.size() - 1) + parts.slice(0, parts.size() - 1)
		if parts.size() > MAX_SHOWN:
			parts = PackedStringArray([parts[0]]) + parts.slice(parts.size() - MAX_SHOWN + 1)
			parts.append(DataStore.get_story_text("more")[0] % (running().size() - MAX_SHOWN))
		return parts
	var hidden: int = parts.size() - MAX_SHOWN
	if hidden > 0:
		parts = parts.slice(parts.size() - MAX_SHOWN)
		parts.append(DataStore.get_story_text("more")[0] % hidden)
	return parts


## Where the stories under way send you, newest last (same order as the HUD).
func targets() -> Array:
	var found: Array = []
	for story_id: String in running():
		found.append(target_of(story_id))
	return found


## Where one story sends you now: {"talk"/"enter", "text"}.
func target_of(story_id: String) -> Dictionary:
	return Guide.step_target(_current(story_id), _goal_text(story_id))


## Started and not finished, oldest first.
func running() -> Array[String]:
	var found: Array[String] = []
	for story_id: String in _started:
		if not is_done(story_id):
			found.append(story_id)
	return found


## Follow this story ("" for none). The HUD and the arrow change at once.
func follow(story_id: String) -> void:
	followed = story_id
	changed.emit()


## The goal of the followed story, if it is still running. {} if none.
func followed_target() -> Dictionary:
	return target_of(followed) if running().has(followed) else {}


## The running story whose goal this is, or "".
func story_of(goal: Dictionary) -> String:
	for story_id: String in running():
		if target_of(story_id) == goal:
			return story_id
	return ""


## What to do now: the current step's "goal", else the step before's "objective".
func _goal_text(story_id: String) -> String:
	var goal: String = str(_current(story_id).get("goal", ""))
	if not goal.is_empty():
		return goal
	var just_done: Variant = _steps(story_id)[maxi(step_index(story_id) - 1, 0)]
	return str(just_done.get("objective", "")) if just_done is Dictionary else ""


## Testing (F1 menu): this story is ready at step "step" (0 = not begun),
## as if every step before it was played. Stories it needs come first, and
## every flag a step waits for is set. Choice flags are not.
func skip_to(story_id: String, step: int) -> void:
	var story: Dictionary = DataStore.get_story(story_id)
	var needs: String = str(story.get("needs", ""))
	var before: String = needs.trim_prefix("story_").trim_suffix("_done")
	if needs.begins_with("story_") and not DataStore.get_story(before).is_empty() and not is_done(before):
		skip_to(before, _steps(before).size())
	if not needs.is_empty():
		GameState.flags[needs] = true
	var steps: Array = _steps(story_id)
	for index: int in mini(step + 1, steps.size()):
		var each: Dictionary = steps[index] if steps[index] is Dictionary else {}
		if not str(each.get("needs", "")).is_empty():
			GameState.flags[str(each["needs"])] = true
		if index < step:
			_skip_reward(each)
	progress[story_id] = mini(step, steps.size())
	if step > 0 and not story_id in _started:
		_started.append(story_id)
	if is_done(story_id):
		GameState.flags["story_%s_done" % story_id] = true
	changed.emit()


## A step's flag, money and trust, without the toasts.
func _skip_reward(done: Dictionary) -> void:
	if not str(done.get("sets", "")).is_empty():
		GameState.flags[str(done["sets"])] = true
	QuestLog.purse_asses += int(done.get("asses", 0))
	var trust: Variant = done.get("trust", {})
	if trust is Dictionary:
		for npc_id: Variant in trust.keys():
			var after: int = GameState.get_trust(str(npc_id)) + int(trust[npc_id])
			GameState.trust[str(npc_id)] = clampi(after, GameState.TRUST_MIN, GameState.TRUST_MAX)


## How many stories are finished, of how many.
func count_done() -> Vector2i:
	var done: int = 0
	for story_id: Variant in DataStore.get_stories().keys():
		if is_done(str(story_id)):
			done += 1
	return Vector2i(done, DataStore.get_stories().size())


func _steps(story_id: String) -> Array:
	var steps: Variant = DataStore.get_story(story_id).get("steps", [])
	return steps if steps is Array else []


func _current(story_id: String) -> Dictionary:
	var steps: Array = _steps(story_id)
	var index: int = step_index(story_id)
	return steps[index] if index < steps.size() and steps[index] is Dictionary else {}
