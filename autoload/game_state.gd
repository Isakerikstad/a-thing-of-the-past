# res://autoload/game_state.gd
extends Node
## Run-wide state: the chosen item, the input mode, story flags and how
## much each person trusts you.

enum Mode { EXPLORE, DIALOGUE, CUTAWAY, TRANSITION }

const TRUST_MIN: int = 0
const TRUST_MAX: int = 5
const TRUST_START: int = 2
## Set while you wear a chamber pot. Passers-by notice.
const SMELLY_FLAG: String = "smelly"

var item_id: String = ""
## The map you are on now ("" before Rome). Main sets it.
var map_id: String = ""
var mode: Mode = Mode.EXPLORE
## Flags set by chats and choices, e.g. "r3_1". Keys only.
var flags: Dictionary = {}
## How much each person trusts you, 0-5 (0 means they won't talk to you). Missing means TRUST_START.
var trust: Dictionary = {}
## Who the player is talking to now ("" for a wall). Choices change their trust.
var talking_to: String = ""
## What the journal counts: "read", "places", "people" -> {id: true}.
var seen: Dictionary = {"read": {}, "places": {}, "people": {}}
## Feats for the journal, e.g. "pots_dodged", "tali_won". Missing means 0.
var stats: Dictionary = {}
## Street food working on you now: id -> seconds left (-1: until used).
## "quick" runs faster, "stink" keeps thieves off, "lucky" pays a win more.
var buffs: Dictionary = {}


## A new run: forget the journal and the feats.
func reset_journal() -> void:
	seen = {"read": {}, "places": {}, "people": {}}
	stats.clear()


func has_buff(id: String) -> bool:
	return buffs.has(id)


## seconds <= 0 lasts until end_buff (the lucky cake: your next win).
func start_buff(id: String, seconds: float) -> void:
	buffs[id] = seconds if seconds > 0.0 else -1.0


func end_buff(id: String) -> void:
	buffs.erase(id)


func add_stat(key: String, amount: int = 1) -> void:
	stats[key] = get_stat(key) + amount


func get_stat(key: String) -> int:
	return int(stats.get(key, 0))


## Marks something as found. True the first time only.
func mark_seen(kind: String, id: String) -> bool:
	var found: Dictionary = seen.get(kind, {})
	if id.is_empty() or found.has(id):
		return false
	found[id] = true
	seen[kind] = found
	return true


func get_trust(npc_id: String) -> int:
	return int(trust.get(npc_id, TRUST_START))


## Moves trust up or down, kept within 0-5. Tells everyone what changed.
func change_trust(npc_id: String, amount: int) -> void:
	if npc_id.is_empty() or amount == 0:
		return
	var before: int = get_trust(npc_id)
	var after: int = clampi(before + amount, TRUST_MIN, TRUST_MAX)
	trust[npc_id] = after
	if after != before:
		Events.trust_changed.emit(npc_id, after, after - before)
