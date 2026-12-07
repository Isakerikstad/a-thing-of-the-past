# res://autoload/game_state.gd
extends Node
## Run-wide state: the chosen item, the input mode, story flags and how
## much each person trusts you.

enum Mode { EXPLORE, DIALOGUE, CUTAWAY, TRANSITION }

const TRUST_MIN: int = 0
const TRUST_MAX: int = 5
const TRUST_START: int = 2

var item_id: String = ""
var mode: Mode = Mode.EXPLORE
## Flags set by chats and choices, e.g. "r3_1". Keys only.
var flags: Dictionary = {}
## How much each person trusts you, 0-5 (0 means they won't talk to you). Missing means TRUST_START.
var trust: Dictionary = {}
## Who the player is talking to now ("" for a wall). Choices change their trust.
var talking_to: String = ""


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
