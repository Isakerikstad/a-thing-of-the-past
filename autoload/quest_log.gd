# res://autoload/quest_log.gd
extends Node
## The rent_day quest, plus favours: small quests people ask of you that
## change how much they trust you. reset() at the title. Once the rent
## quest is complete, the home quests (scripts/home_quest.gd) take over.
##
## A favour (relationships.json "favours") is tracked with flags:
##   favour_<giver>_go    you said yes (set by a choice in "offer")
##   favour_<giver>_back  you talked to the helper
##   favour_<giver>_done  you went back to the giver
##   favour_<giver>_no    you said no (they ask again after one more chat)

signal changed(state: State)

enum State { NOT_STARTED, GO, RETURN, COMPLETE }

const SAVE_PATH: String = "user://save.json"
const REWARD_ASSES: int = 224
## Trust gained by finishing the rent quest: the target, then Crispus.
const QUEST_TRUST: int = 1
## Favours are offered from this trust up. At 0 people won't talk to you.
const FAVOUR_MIN_TRUST: int = 1
## Friends get a line in the ending.
const FRIEND_TRUST: int = 4

var state: State = State.NOT_STARTED
var purse_asses: int = 0
var _pending: String = ""
var _home: HomeQuest = HomeQuest.new()
## Side stories all over Rome (scripts/story_quests.gd).
var stories: StoryQuests = StoryQuests.new(self)
## The later game: prophet, followers, debates, Senate (scripts/politics.gd).
var politics: Politics = Politics.new()
## "Talk them round" with main characters (scripts/sway_talks.gd).
var talks: SwayTalks = SwayTalks.new()
## Celer's timed parcel runs (scripts/courier.gd).
var courier: Courier = Courier.new()
var _pending_favour: String = ""
var _pending_asses: int = 0
var _pending_game: String = ""


func _ready() -> void:
	Events.dialogue_finished.connect(_on_dialogue_finished)
	Events.map_entered.connect(_on_map_entered)
	_home.changed.connect(func() -> void: changed.emit(state))
	stories.changed.connect(func() -> void: changed.emit(state))
	politics.changed.connect(func() -> void: changed.emit(state))
	talks.changed.connect(func() -> void: changed.emit(state))
	courier.changed.connect(func() -> void: changed.emit(state))
	Events.choice_made.connect(talks.on_choice_made)
	Events.choice_made.connect(_on_choice_made)
	Events.choice_made.connect(politics.on_choice_made)


func reset() -> void:
	state = State.NOT_STARTED
	purse_asses = 0
	_pending = ""
	_home.reset()
	stories.reset()
	politics.reset()
	talks.reset()
	courier.reset()
	GameState.buffs.clear()
	_pending_favour = ""
	_pending_asses = 0
	_pending_game = ""
	GameState.flags.clear()
	GameState.reset_journal()
	GameState.trust.clear()
	DataStore.reset_talks()
	changed.emit(state)


func advance() -> void:
	if state == State.COMPLETE:
		return
	state = (state + 1) as State
	changed.emit(state)


## What an NPC says now. The rent quest wins, then a quarrel (once, from
## the second talk), then favours, then a cold shoulder (trust 0), then chat.
func lines_for(npc_id: String) -> Array:
	GameState.talking_to = "" if DataStore.is_readable(npc_id) else npc_id
	JournalBook.note("read" if DataStore.is_readable(npc_id) else "people", npc_id)
	# A parcel you carry goes first: it's quick, and the clock is running.
	var parcel: Array = courier.lines_for(npc_id)
	if not parcel.is_empty():
		return parcel
	var hustle: Array = Hustles.lines_for(npc_id)
	if not hustle.is_empty():
		return hustle
	if state == State.COMPLETE:
		var home_lines: Array = _home.lines_for(npc_id)
		if not home_lines.is_empty():
			return home_lines
	# The politics path goes first (it only starts after the rent quest).
	# Someone it needs later says why, once (politicians every time).
	var politics_lines: Array = politics.lines_for(npc_id)
	if politics_lines.is_empty():
		politics_lines = politics.waiting_for(npc_id)
	if not politics_lines.is_empty():
		return politics_lines
	# A side story goes next, unless the rent quest needs this person now.
	if npc_id != "crispus" and not (npc_id == target_npc_id() and state == State.GO):
		var story: Array = stories.lines_for(npc_id)
		if not story.is_empty():
			return story
	var rent: Array = _rent_quest_lines(npc_id)
	if not rent.is_empty():
		return rent
	# Someone remembers what you did on a mission, once.
	var echo: Array = MissionRules.echo_lines(npc_id)
	if not echo.is_empty():
		return echo
	# Touchy people pick a quarrel; the wrong answer starts a brawl.
	var quarrel: Array = Justice.quarrel_lines(npc_id)
	if not quarrel.is_empty():
		return quarrel
	var favour: Array = _favour_lines(npc_id)
	if not favour.is_empty():
		return favour
	if GameState.get_trust(npc_id) <= GameState.TRUST_MIN and not DataStore.get_cold_lines(npc_id).is_empty():
		return DataStore.get_cold_lines(npc_id)
	var talked_before: bool = DataStore.has_talked(npc_id)
	var talk: Array = DataStore.get_npc_talk(npc_id)
	_pending_asses = DataStore.take_chat_asses()
	return talk + _end_of_chat_offer(npc_id) if talked_before else talk


## A "Talk them round" offer if one is open, else a game offer.
func _end_of_chat_offer(npc_id: String) -> Array:
	var sway: Array = talks.offer_for(npc_id)
	return sway if not sway.is_empty() else _game_offer(npc_id)


## From the second talk on, Tertulla and Gallus offer their games. An offer
## may be {"needs": flag, "lines": [...]}: then only once that flag is set.
func _game_offer(npc_id: String) -> Array:
	var offer: Variant = DataStore.get_fun("offers").get(npc_id, [])
	if offer is Dictionary:
		var needs: String = str(offer.get("needs", ""))
		if not needs.is_empty() and not GameState.flags.has(needs):
			return []
		offer = offer.get("lines", [])
	return offer if offer is Array else []


## Money from games, thieves and gifts. Negative takes it away (never below 0).
func add_asses(amount: int) -> void:
	purse_asses = maxi(purse_asses + amount, 0)
	changed.emit(state)


func _rent_quest_lines(npc_id: String) -> Array:
	if npc_id == "crispus":
		return _crispus_lines()
	if npc_id == target_npc_id() and state == State.GO:
		_pending = "target_done"
		return DataStore.patch_lines("quest_override", "target_scene")
	if npc_id == target_npc_id() and state == State.RETURN:
		return DataStore.get_default_line(npc_id)
	return []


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
	return []


## cut_05 in a text box: the wall, your name, the billing, then what your
## friends (trust 4+) and enemies (trust 0) do about it.
func _ending_lines() -> Array:
	var ending: Dictionary = DataStore.current_patch().get("ending", {})
	var billing: Dictionary = {"speaker": "narrator", "mood": "neutral", "text": str(ending.get("billing", ""))}
	return DataStore.get_scene_lines("cut_05_open") + [billing] + ending.get("lines", []) + _relationship_ending_lines()


func _relationship_ending_lines() -> Array:
	var lines: Array = []
	for npc_id: Variant in GameState.trust.keys():
		var trust: int = GameState.get_trust(str(npc_id))
		if trust >= FRIEND_TRUST or trust <= GameState.TRUST_MIN:
			var line: Dictionary = DataStore.get_ending_line(str(npc_id), trust >= FRIEND_TRUST)
			if not line.is_empty():
				lines.append(line)
	return lines


## Saves favour progress and gifts once the talk is over.
func _finish_favour_talk() -> void:
	if not _pending_favour.is_empty():
		GameState.flags[_pending_favour] = true
		_pending_favour = ""
	if _pending_asses > 0:
		purse_asses += _pending_asses
		_pending_asses = 0
	changed.emit(state)


## Favour talks: the helper first, then the giver (offer, waiting, return).
func _favour_lines(npc_id: String) -> Array:
	for giver: Variant in DataStore.get_favour_givers():
		var favour: Dictionary = DataStore.get_favour(str(giver))
		if str(favour.get("helper", "")) == npc_id and favour_step(str(giver)) == "go":
			_pending_favour = "favour_%s_back" % giver
			return favour.get("helper_lines", [])
	match favour_step(npc_id):
		"offer":
			return _offer_lines(npc_id)
		"go":
			return DataStore.get_favour(npc_id).get("waiting", [])
		"back":
			_pending_favour = "favour_%s_done" % npc_id
			return DataStore.first_open_chat(DataStore.get_favour(npc_id).get("return", []), npc_id)
	return []


## Asks on the second talk, and again one chat after you said no.
func _offer_lines(giver: String) -> Array:
	if not DataStore.has_talked(giver) or GameState.get_trust(giver) < FAVOUR_MIN_TRUST:
		return []
	var refused: String = "favour_%s_no" % giver
	if GameState.flags.has(refused):
		GameState.flags.erase(refused)
		return []
	return DataStore.get_favour(giver).get("offer", [])


## "none" (nobody asks), "offer", "go", "back" or "done".
func favour_step(giver: String) -> String:
	if DataStore.get_favour(giver).is_empty():
		return "none"
	for step: String in ["done", "back", "go"]:
		if GameState.flags.has("favour_%s_%s" % [giver, step]):
			return step
	return "offer"


## An answer in the text box: trust, flags and money change at once.
func _on_choice_made(choice: Dictionary) -> void:
	GameState.change_trust(GameState.talking_to, int(choice.get("trust", 0)))
	var others: Variant = choice.get("others", {})
	if others is Dictionary:
		for npc_id: Variant in others.keys():
			GameState.change_trust(str(npc_id), int(others[npc_id]))
	var sets: String = str(choice.get("sets", ""))
	if not sets.is_empty():
		GameState.flags[sets] = true
	purse_asses += int(choice.get("asses", 0)) - int(choice.get("cost", 0))
	_pending_game = str(choice.get("game", ""))
	if bool(choice.get("courier", false)):
		courier.start()
	if choice.get("beaten") is Dictionary:
		stories.beat_after_talk(choice["beaten"])
	stories.on_choice(choice)
	MissionRules.on_choice(choice)
	changed.emit(state)


func _on_dialogue_finished() -> void:
	_home.on_dialogue_finished()
	stories.on_dialogue_finished()
	politics.on_dialogue_finished()
	_finish_favour_talk()
	if not _pending_game.is_empty():
		Events.minigame_requested.emit.call_deferred(_pending_game)
		_pending_game = ""
	var step: String = _pending
	_pending = ""
	match step:
		"arrived":
			advance()
		"target_done":
			if target_npc_id() != "hermeros":
				purse_asses += REWARD_ASSES
			GameState.change_trust(target_npc_id(), QUEST_TRUST)
			advance()
		"returned":
			GameState.change_trust("crispus", QUEST_TRUST)
			advance()
			save_completed(GameState.item_id)
			Events.dialogue_requested.emit(_ending_lines())


func is_complete() -> bool:
	return state == State.COMPLETE


func target_npc_id() -> String:
	return str(DataStore.current_patch().get("quest_override", {}).get("target_npc_id", ""))


## The HUD text: the rent quest title and what to do now, then one line
## per favour under way. Empty when there is nothing to do.
func objective() -> String:
	var parts: PackedStringArray = []
	var quest: Dictionary = DataStore.current_patch().get("quest_override", {})
	match state:
		State.GO:
			parts.append("%s\n%s" % [quest.get("title", ""), quest.get("objective_go", "")])
		State.RETURN:
			parts.append("%s\n%s" % [quest.get("title", ""), quest.get("objective_return", "")])
		State.COMPLETE:
			var home: String = _home.objective()
			if not home.is_empty():
				parts.append(home)
	if courier.is_running():
		parts.append(courier.objective())
	parts.append_array(politics.objectives())
	parts.append_array(stories.objectives())
	for giver: Variant in DataStore.get_favour_givers():
		var step: String = favour_step(str(giver))
		if step == "go" or step == "back":
			parts.append("- " + str(DataStore.get_favour(str(giver)).get("objective_" + ("go" if step == "go" else "return"), "")))
	return "\n".join(parts)


## Where the objectives send you, in HUD order (the arrow follows one):
## {"talk": npc_id, "text"} or {"enter": map_id, "text"}.
func guide_targets() -> Array:
	var found: Array = []
	var quest: Dictionary = DataStore.current_patch().get("quest_override", {})
	match state:
		State.GO:
			found.append({"talk": target_npc_id(), "text": str(quest.get("objective_go", ""))})
		State.RETURN:
			found.append({"talk": "crispus", "text": str(quest.get("objective_return", ""))})
		State.COMPLETE:
			found.append(_home.target())
	if courier.is_running():
		found.push_front(courier.guide_target())
	found.append_array(politics.targets())
	found.append_array(stories.targets())
	for giver: Variant in DataStore.get_favour_givers():
		var favour: Dictionary = DataStore.get_favour(str(giver))
		match favour_step(str(giver)):
			"go":
				found.append({"talk": str(favour.get("helper", "")), "text": str(favour.get("objective_go", ""))})
			"back":
				found.append({"talk": str(giver), "text": str(favour.get("objective_return", ""))})
	return found.filter(func(each: Dictionary) -> bool: return not str(each.get("talk", each.get("enter", ""))).is_empty())


## Walking into your garret (and other places) can be a home quest step.
func _on_map_entered(map_id: String) -> void:
	JournalBook.note("places", map_id)
	politics.on_map_entered()
	var lines: Array = stories.lines_on_enter(map_id)
	if lines.is_empty():
		lines = politics.lines_on_enter(map_id)
	if lines.is_empty() and state == State.COMPLETE:
		lines = _home.lines_on_enter(map_id)
	if not lines.is_empty():
		Events.dialogue_requested.emit(lines)


## Testing: the rent quest is done, with its pay.
func skip_rent_quest() -> void:
	state = State.COMPLETE
	purse_asses = maxi(purse_asses, REWARD_ASSES)
	changed.emit(state)


## Testing: the rent quest is done (with its pay), and the home quests
## start at the first step of "house" or "villa".
func skip_to_home_quest(quest: String) -> void:
	state = State.COMPLETE
	purse_asses = REWARD_ASSES
	_home.skip_to(quest)


## Testing: the rent quest is done, and the politics path starts at a stage
## (1 = the crate, 2 = ready for Bibulus, 3 = the Senate is open).
func skip_to_politics(stage: int) -> void:
	state = State.COMPLETE
	purse_asses = REWARD_ASSES
	politics.skip_to(stage)
	changed.emit(state)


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
