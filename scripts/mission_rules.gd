# res://scripts/mission_rules.gd
class_name MissionRules
extends RefCounted
## The rules that make missions branch (data/dialogue/missions.json).
##
## PRETENDING. A choice may carry "act" and "learn". Playing a part ("I'm
## from the Senate") is act +1. Asking straight out is learn +1, and often
## act -1: too many questions and they stop believing you. A step's "check"
## judges both when its talk ends:
##   "check": {"act": 2, "learn": 1,
##             "too_honest": {...}, "too_fake": {...}, "pass": {...}}
## Act below the bar: "too_honest" (they won't give you the job). Else learn
## below the bar: "too_fake" (they bought it, but you don't know enough to do
## the job). Else "pass". An outcome is {"lines", "sets", "asses", "trust",
## "rep", "beaten"} plus "retry": true (play the step again) or "end": true
## (the mission fails, story_<id>_failed).
##
## YOUR NAME IN ROME. A choice or outcome may carry "rep": "liar", "honest",
## "brute" or "charmer". Each counts up (stat rep_<kind>). At NAME_AT the
## flag known_<kind> is set: later choices can need it, passers-by talk
## about it (flag_barks) and people remember (echoes).
##
## ECHOES. backbone "echoes": [{"flag", "npc", "lines"}]. Once the flag (or
## every flag in a list) is set, the next talk with that person plays those
## lines first, once.

const NAME_AT: int = 3
const ACT_COLOR: Color = Color("#C9A0DC")
const LEARN_COLOR: Color = Color("#8FBCC4")
const NAME_COLOR: Color = Color("#EBC873")


## Which outcome of a check fits what you did in the talk.
static func judge(cover: Dictionary, check: Dictionary) -> Dictionary:
	var key: String = "pass"
	if int(cover.get("act", 0)) < int(check.get("act", 0)):
		key = "too_honest"
	elif int(cover.get("learn", 0)) < int(check.get("learn", 0)):
		key = "too_fake"
	var outcome: Variant = check.get(key, {})
	return outcome if outcome is Dictionary else {}


## A small float over the street: "They buy it." / "You learn something."
static func show_cover(choice: Dictionary) -> void:
	var act: int = int(choice.get("act", 0))
	if act != 0:
		Events.toast_requested.emit(_ui("act_up" if act > 0 else "act_down"), ACT_COLOR)
	if int(choice.get("learn", 0)) > 0:
		Events.toast_requested.emit(_ui("learn_up"), LEARN_COLOR)


## A choice made anywhere: count what it says about you.
static func on_choice(choice: Dictionary) -> void:
	add_name(str(choice.get("rep", "")))


## One more thing Rome holds against you (or for you).
static func add_name(kind: String) -> void:
	if kind.is_empty():
		return
	GameState.add_stat("rep_" + kind)
	var flag: String = "known_" + kind
	if GameState.get_stat("rep_" + kind) >= NAME_AT and not GameState.flags.has(flag):
		GameState.flags[flag] = true
		Events.toast_requested.emit(_ui("known_" + kind), NAME_COLOR)


## What Rome calls you, for the journal. "" until you are known for something.
static func known_as() -> String:
	var best: String = ""
	for kind: String in ["liar", "honest", "brute", "charmer"]:
		if GameState.flags.has("known_" + kind) and (best.is_empty() or GameState.get_stat("rep_" + kind) > GameState.get_stat("rep_" + best)):
			best = kind
	return "" if best.is_empty() else _ui("name_" + best)


## Lines someone says once because of something you did. [] if none.
static func echo_lines(npc_id: String) -> Array:
	var echoes: Array = DataStore.get_echoes()
	for index: int in echoes.size():
		var echo: Variant = echoes[index]
		if not echo is Dictionary or str(echo.get("npc", "")) != npc_id:
			continue
		var heard: String = "echo_%s_%d" % [npc_id, index]
		var flags: Variant = echo.get("flag", "")
		if GameState.flags.has_all(flags if flags is Array else [flags]) and not GameState.flags.has(heard):
			GameState.flags[heard] = true
			var lines: Variant = echo.get("lines", [])
			return lines if lines is Array else []
	return []


static func _ui(key: String) -> String:
	return str(DataStore.get_mission_ui().get(key, ""))
