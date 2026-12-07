# res://scripts/politics.gd
class_name Politics
extends RefCounted
## The later game: from crank on a fish crate to senator of Rome. All text
## is in data/dialogue/politics.json. Rules and numbers: bible part 3 POLITICS.
##
## "rise" is one long chain of steps (talk or enter), played in order. A step
## may wait for "followers_min" followers or a "needs" flag; until then the
## person says their "waiting" lines. A step with "debate" ends only when
## you win that debate (scenes/minigames/debate_game.gd). A step with
## "until" ends only if a choice set that flag during the talk.
## "chains" are short side quests that prove you know the future (Felix's
## sums, the doctor's hands). Each finished proof brings followers.
## The fish crate below the Rostra is where you make prophecies (they come
## true after a few doors, and a herald brings the news) and give speeches.

signal changed

## The dog never leaves you.
const MIN_FOLLOWERS: int = 1
const UP_COLOR: Color = Color("#EBC873")
const DOWN_COLOR: Color = Color("#D98656")
const MILESTONE_COLOR: Color = Color("#8FBCC4")
const SOAPBOX: String = "forum_soapbox"
## Speeches offered at once on the crate (a text box shows 3 answers).
const SPEECHES_SHOWN: int = 3
## News only reaches you outdoors, where heralds shout.
const NEWS_MAPS: Array[String] = ["onion_street", "argiletum", "forum", "amphitheatre", "riverbank", "via_nomentana"]
const PROOF_FLAGS: Array[String] = ["proof_zero", "proof_washing", "prophecy_commodus_true", "prophecy_cassius_true"]

var followers: int = 0
var debates_won: int = 0
## Index of the current step of "rise".
var rise_step: int = 0
## Chain id -> index of its current step.
var chain_steps: Dictionary = {}
## Prophecy id -> doors left before it comes true (0 = due, -1 = came true).
var prophecies: Dictionary = {}
var speeches_given: Dictionary = {}
## The debate the debate game should play.
var current_debate: String = ""
var _attempted: Dictionary = {}
var _waited: Dictionary = {}
var _news_due: Array[String] = []
## What the open text box will finish: {"kind": "rise"/"chain"/"news"/"smelly", "id": ...}.
var _pending: Dictionary = {}


func reset() -> void:
	followers = 0
	debates_won = 0
	rise_step = 0
	chain_steps.clear()
	prophecies.clear()
	speeches_given.clear()
	current_debate = ""
	_attempted.clear()
	_waited.clear()
	_news_due.clear()
	_pending = {}


func is_started() -> bool:
	return GameState.flags.has("politics_started")


func is_senator() -> bool:
	return GameState.flags.has("politics_senator")


func is_proven() -> bool:
	for flag: String in PROOF_FLAGS:
		if GameState.flags.has(flag):
			return true
	return false


# ------------------------------------------------------------ who says what

## Lines for a step that can be played now, or [].
func lines_for(npc_id: String) -> Array:
	_pending = {}
	if npc_id == SOAPBOX and rise_step == 0 and QuestLog.is_complete():
		rise_step = 1  # walked to the crate before the Forum hint played
	if npc_id == SOAPBOX and is_started():
		return _soapbox_lines()
	var step: Dictionary = _rise_step()
	if str(step.get("talk", "")) == npc_id and _is_open(step):
		_pending = {"kind": "rise"}
		return _step_lines(step, "rise:%d" % rise_step)
	for chain_id: Variant in _chains().keys():
		var now: Dictionary = _chain_step(str(chain_id))
		if str(now.get("talk", "")) == npc_id and _chain_open(str(chain_id)) and _is_open(now):
			_pending = {"kind": "chain", "id": str(chain_id)}
			return _step_lines(now, "chain:%s" % chain_id)
	return []


## Someone the rise needs, but not yet (too few followers, no letter).
## Politicians always say it; others only once, then chat as usual.
func waiting_for(npc_id: String) -> Array:
	var step: Dictionary = _rise_step()
	if str(step.get("talk", "")) != npc_id or _is_open(step) or not _is_reached(step):
		return []
	var key: String = "%s:%d" % [npc_id, rise_step]
	var own: bool = DataStore.get_politics_section("npc_default").has(npc_id)
	if _waited.has(key) and not own:
		return []
	_waited[key] = true
	var lines: Variant = step.get("waiting", [])
	return lines if lines is Array else []


## Lines when walking into a map: news first, then a rise step.
func lines_on_enter(map_id: String) -> Array:
	_pending = {}
	if not _news_due.is_empty() and map_id in NEWS_MAPS:
		var prophecy_id: String = _news_due.pop_front()
		_pending = {"kind": "news", "id": prophecy_id}
		return _as_array(DataStore.get_prophecy(prophecy_id).get("news", []))
	var step: Dictionary = _rise_step()
	if str(step.get("enter", "")) == map_id and _is_open(step):
		_pending = {"kind": "rise"}
		return _as_array(step.get("lines", []))
	return []


## A door was walked through: time passes, prophecies ripen.
func on_map_entered() -> void:
	for prophecy_id: Variant in prophecies.keys():
		var left: int = int(prophecies[prophecy_id])
		if left > 0:
			prophecies[prophecy_id] = left - 1
			if left - 1 == 0:
				_news_due.append(str(prophecy_id))


func _step_lines(step: Dictionary, key: String) -> Array:
	if _attempted.has(key) and step.get("rematch") is Array:
		return step["rematch"]
	return _as_array(step.get("lines", []))


## A step can start: after the rent quest, enough followers, its flag.
## A debate you have already tried is always open again (losing costs
## followers, and that must never lock you out of the rematch).
func _is_open(step: Dictionary) -> bool:
	if not _is_reached(step):
		return false
	var tried: bool = _attempted.has("rise:%d" % rise_step) and step == _rise_step()
	if followers < int(step.get("followers_min", 0)) and not tried:
		return false
	var needs: String = str(step.get("needs", ""))
	return needs.is_empty() or GameState.flags.has(needs)


func _is_reached(step: Dictionary) -> bool:
	return not step.is_empty() and (not step.get("after_quest", false) or QuestLog.is_complete())


func _chain_open(chain_id: String) -> bool:
	var needs: String = str(DataStore.get_politics_chain(chain_id).get("needs", ""))
	return needs.is_empty() or GameState.flags.has(needs)


# ------------------------------------------------------------ the crate

## Climb up, then: predict, speak or get down. Smelly prophets lose people.
func _soapbox_lines() -> Array:
	var box: Dictionary = DataStore.get_politics_section("soapbox")
	var lines: Array = [_narrator(_climb_text(box))]
	if GameState.flags.has(GameState.SMELLY_FLAG):
		_pending = {"kind": "smelly"}
		return lines + _as_array(box.get("smelly", []))
	var menu: Dictionary = box.get("menu", {}) if box.get("menu") is Dictionary else {}
	var choices: Array = [
		{"text": str(menu.get("predict", "")), "lines": _prophecy_menu(box)},
		{"text": str(menu.get("speech", "")), "lines": _speech_menu(box)},
		{"text": str(menu.get("leave", "")), "lines": _as_array(box.get("leave", []))},
	]
	lines.append({"choices": choices})
	return lines


func _climb_text(box: Dictionary) -> String:
	var texts: Array = _as_array(box.get("climb", []))
	var steps: Array = _as_array(box.get("climb_steps", []))
	var pick: int = 0
	for i: int in mini(texts.size(), steps.size()):
		if followers >= int(steps[i]):
			pick = i
	return str(texts[pick]) if pick < texts.size() else ""


func _prophecy_menu(box: Dictionary) -> Array:
	for prophecy_id: Variant in prophecies.keys():
		if int(prophecies[prophecy_id]) >= 0:
			return _as_array(box.get("waiting", []))
	var choices: Array = []
	for prophecy_id: Variant in DataStore.get_politics_section("prophecies").keys():
		if prophecies.has(prophecy_id):
			continue
		var prophecy: Dictionary = DataStore.get_prophecy(str(prophecy_id))
		choices.append({"text": str(prophecy.get("choice", "")), "politics": "prophecy:%s" % prophecy_id,
			"lines": prophecy.get("made", [])})
	return [{"choices": choices}] if not choices.is_empty() else _as_array(box.get("nothing_left", []))


## Up to three speeches not given yet. Before you have proved anything,
## every speech gets jeered (and you may try it again later). Once you have
## given them all, you can always say it all again, louder, for a few more.
func _speech_menu(box: Dictionary) -> Array:
	var choices: Array = []
	var speeches: Dictionary = DataStore.get_politics_section("speeches")
	for speech_id: Variant in speeches.keys():
		if speeches_given.has(speech_id) or choices.size() >= SPEECHES_SHOWN:
			continue
		var speech: Dictionary = speeches[speech_id] if speeches[speech_id] is Dictionary else {}
		var proven: bool = is_proven()
		choices.append({"text": str(speech.get("choice", "")),
			"politics": ("speech:%s" if proven else "jeer:%s") % speech_id,
			"lines": speech.get("cheer" if proven else "jeer", [])})
	if choices.is_empty():
		var encore: Dictionary = box.get("encore", {}) if box.get("encore") is Dictionary else {}
		choices.append({"text": str(encore.get("choice", "")), "politics": "encore:again",
			"lines": _as_array(box.get("said_it_all", [])) + _as_array(encore.get("lines", []))})
	return [{"choices": choices}]


## The text box picked an answer (QuestLog passes it on). Crate answers
## carry "politics": "prophecy:<id>", "speech:<id>" or "jeer:<id>".
func on_choice_made(choice: Dictionary) -> void:
	var parts: PackedStringArray = str(choice.get("politics", "")).split(":")
	if parts.size() != 2:
		return
	match parts[0]:
		"prophecy":
			prophecies[parts[1]] = int(DataStore.get_prophecy(parts[1]).get("doors", 3))
			changed.emit()
		"speech":
			speeches_given[parts[1]] = true
			var speech: Variant = DataStore.get_politics_section("speeches").get(parts[1], {})
			add_followers(int(speech.get("followers", 0)) if speech is Dictionary else 0)
		"encore":
			var encore: Variant = DataStore.get_politics_section("soapbox").get("encore", {})
			add_followers(int(encore.get("followers", 0)) if encore is Dictionary else 0)


# ------------------------------------------------------------ finishing talks

## The text box closed: the step it showed is done (or a debate starts).
func on_dialogue_finished() -> void:
	var pending: Dictionary = _pending
	_pending = {}
	match str(pending.get("kind", "")):
		"rise":
			_finish_rise_step()
		"chain":
			_finish_chain_step(str(pending.get("id", "")))
		"news":
			_news_arrived(str(pending.get("id", "")))
		"smelly":
			add_followers(-int(DataStore.get_politics_section("soapbox").get("smelly_loss", 0)))


func _finish_rise_step() -> void:
	var step: Dictionary = _rise_step()
	var until: String = str(step.get("until", ""))
	if not until.is_empty() and not GameState.flags.has(until):
		return
	var debate: String = str(step.get("debate", ""))
	if not debate.is_empty():
		_attempted["rise:%d" % rise_step] = true
		current_debate = debate
		Events.minigame_requested.emit.call_deferred("debate")
		return
	rise_step += 1
	_reward(step)


func _finish_chain_step(chain_id: String) -> void:
	var step: Dictionary = _chain_step(chain_id)
	var until: String = str(step.get("until", ""))
	if step.is_empty() or (not until.is_empty() and not GameState.flags.has(until)):
		return
	chain_steps[chain_id] = int(chain_steps.get(chain_id, 0)) + 1
	_reward(step)


## The debate game is over. Returns the lines to play after it.
func on_debate_finished(won: bool) -> Array:
	var debate: Dictionary = DataStore.get_debate(current_debate)
	var lines: Array = _as_array(debate.get("win_lines" if won else "lose_lines", [])).duplicate()
	if won:
		debates_won += 1
		add_followers(int(debate.get("followers", 0)))
		var step: Dictionary = _rise_step()
		if str(step.get("debate", "")) == current_debate:
			rise_step += 1
			_reward(step)
	else:
		var ui: Dictionary = DataStore.get_politics_section("debate_ui")
		add_followers(-int(ui.get("lose_loss", 0)))
		lines.append_array(_as_array(ui.get("lose_lines", [])))
	current_debate = ""
	return lines


func _news_arrived(prophecy_id: String) -> void:
	prophecies[prophecy_id] = -1
	GameState.flags["prophecy_%s_true" % prophecy_id] = true
	add_followers(int(DataStore.get_prophecy(prophecy_id).get("followers", 0)))


func _reward(step: Dictionary) -> void:
	var sets: String = str(step.get("sets", ""))
	if not sets.is_empty():
		GameState.flags[sets] = true
	QuestLog.add_asses(int(step.get("asses", 0)))
	var trust: Variant = step.get("trust", {})
	if trust is Dictionary:
		for npc_id: Variant in trust.keys():
			GameState.change_trust(str(npc_id), int(trust[npc_id]))
	add_followers(int(step.get("followers", 0)))
	changed.emit()


## Followers come and go. Floats "+6 followers", and milestones.
func add_followers(amount: int) -> void:
	if amount == 0:
		return
	var before: int = followers
	followers = maxi(followers + amount, MIN_FOLLOWERS)
	var moved: int = followers - before
	if moved > 0:
		Events.toast_requested.emit(_ui("toast_up") % moved, UP_COLOR)
	elif moved < 0:
		Events.toast_requested.emit(_ui("toast_down") % -moved, DOWN_COLOR)
	for milestone: Variant in _as_array(DataStore.get_politics("milestones")):
		var at: int = int(milestone.get("at", 0)) if milestone is Dictionary else 0
		if before < at and followers >= at:
			Events.toast_requested.emit(str(milestone.get("text", "")), MILESTONE_COLOR)
	changed.emit()


# ------------------------------------------------------------ HUD and journal

## HUD lines: your movement, what the rise wants now, proofs under way.
func objectives() -> PackedStringArray:
	var parts: PackedStringArray = []
	if not is_started() and rise_step == 0:
		return parts
	if is_started():
		parts.append(followers_line())
	var done: Dictionary = _rise_done_step()
	if not str(done.get("objective", "")).is_empty():
		parts.append("- " + str(done["objective"]))
	for chain_id: Variant in chain_steps.keys():
		var index: int = int(chain_steps[chain_id])
		var steps: Array = _chain_steps(str(chain_id))
		if index > 0 and index < steps.size():
			parts.append("- " + str(steps[index - 1].get("objective", "")))
	return parts


## Where the rise and the proofs send you (same order as the HUD). Short of
## followers, the crate is where you win them.
func targets() -> Array:
	var found: Array = []
	if not is_started() and rise_step == 0:
		return found
	var step: Dictionary = _rise_step()
	var text: String = str(_rise_done_step().get("objective", ""))
	if _is_reached(step) and followers < int(step.get("followers_min", 0)) and not _is_open(step):
		found.append({"talk": SOAPBOX, "text": text})
	elif _is_reached(step):
		found.append(Guide.step_target(step, text))
	for chain_id: Variant in chain_steps.keys():
		var index: int = int(chain_steps[chain_id])
		var steps: Array = _chain_steps(str(chain_id))
		if index > 0 and index < steps.size():
			found.append(Guide.step_target(_chain_step(str(chain_id)), str(steps[index - 1].get("objective", ""))))
	return found


func followers_line() -> String:
	if is_senator():
		return _ui("hud_senator") % followers
	return _ui("hud_dog") if followers <= MIN_FOLLOWERS else _ui("hud") % followers


func journal_line() -> String:
	return _ui("journal") % [followers, debates_won]


## Something a passer-by says about you once you are known, or "".
func fame_bark() -> String:
	var key: String = "senator_barks" if is_senator() else "fame_barks"
	if followers < int(DataStore.get_politics("fame_barks_from")) and not is_senator():
		return ""
	var barks: Array = _as_array(DataStore.get_politics(key))
	return str(barks.pick_random()) if not barks.is_empty() else ""


# ------------------------------------------------------------ testing

## Testing: the rent quest is done; you stand in the Forum, crate ahead.
## stage 1 = just started, 2 = enough for Bibulus, 3 = ready for the Senate.
func skip_to(stage: int) -> void:
	reset()
	rise_step = 1
	if stage >= 2:
		rise_step = 2
		GameState.flags["politics_started"] = true
		GameState.flags["proof_zero"] = true
		chain_steps["zero"] = 1
		followers = 25
	if stage >= 3:
		rise_step = 6
		debates_won = 2
		followers = 70
		GameState.flags["prophecy_cassius_true"] = true
		GameState.flags["politics_curia_open"] = true
		prophecies["cassius"] = -1
	changed.emit()


# ------------------------------------------------------------ data helpers

func _rise_step() -> Dictionary:
	var steps: Array = _as_array(DataStore.get_politics("rise"))
	return steps[rise_step] if rise_step < steps.size() and steps[rise_step] is Dictionary else {}


func _rise_done_step() -> Dictionary:
	var steps: Array = _as_array(DataStore.get_politics("rise"))
	var index: int = rise_step - 1
	return steps[index] if index >= 0 and index < steps.size() and steps[index] is Dictionary else {}


func _chains() -> Dictionary:
	return DataStore.get_politics_section("chains")


func _chain_steps(chain_id: String) -> Array:
	return _as_array(DataStore.get_politics_chain(chain_id).get("steps", []))


func _chain_step(chain_id: String) -> Dictionary:
	var steps: Array = _chain_steps(chain_id)
	var index: int = int(chain_steps.get(chain_id, 0))
	return steps[index] if index < steps.size() and steps[index] is Dictionary else {}


func _ui(key: String) -> String:
	return str(DataStore.get_politics_section("ui").get(key, "%d"))


static func _as_array(value: Variant) -> Array:
	return value if value is Array else []


static func _narrator(text: String) -> Dictionary:
	return {"speaker": "narrator", "mood": "neutral", "text": text}
