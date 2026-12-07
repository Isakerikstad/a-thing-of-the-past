# res://scripts/justice.gd
class_name Justice
extends Node
## Main keeps one. Say the wrong thing to a touchy person and it ends in a
## brawl (scenes/minigames/brawl_game.gd). Win or lose, the watch arrests
## you. The first time, you wake in the Carcer and the "trial" story runs:
## the jailer, the praetor's court in the Basilica Julia, then Sabinus, who
## sponsors you as a gladiator. Later arrests: a night in the cell and a fine.
## Text lives in data/dialogue/justice.json.
##
## Flags: quarrel_<npc> (that quarrel is over), arrest_pending (the watch is
## on its way), arrested (you have been arrested once), verdict_free or
## verdict_ludus, sponsored, gladiator_sponsored.

const ARREST_PENDING: String = "arrest_pending"
const ARRESTED: String = "arrested"
const SPONSORED: String = "sponsored"
const CELL_MAP: String = "carcer"
const CELL_SPOT: String = "Cell"
const OUT_MAP: String = "forum"
const OUT_SPOT: String = "FromBasilica"
## A second offence costs this much (asses), if you have it.
const REPEAT_FINE: int = 20
## People quarrel from the second talk, unless they like you more than this.
const QUARREL_MAX_TRUST: int = 2
const TEST_OPPONENT: String = "scaurus"

## Who you fought last (an npc id). The court calls them as your accuser.
static var opponent: String = ""

var _repeat: bool = false
var _releasing: bool = false


func _ready() -> void:
	Events.dialogue_finished.connect(_on_dialogue_finished)
	Events.map_entered.connect(_on_map_entered)


## A quarrel if this person is touchy today, else []. Each quarrel happens once.
static func quarrel_lines(npc_id: String) -> Array:
	if GameState.flags.has("quarrel_" + npc_id) or GameState.flags.has(ARREST_PENDING):
		return []
	if not DataStore.has_talked(npc_id) or GameState.get_trust(npc_id) > QUARREL_MAX_TRUST:
		return []
	var lines: Variant = DataStore.get_justice("quarrels").get(npc_id, [])
	return lines if lines is Array else []


## How someone fights: "default" with their own numbers and lines on top.
static func fighter(npc_id: String) -> Dictionary:
	var all: Dictionary = DataStore.get_justice("fighters")
	var stats: Dictionary = (all.get("default", {}) as Dictionary).duplicate()
	var own: Variant = all.get(npc_id, {})
	if own is Dictionary:
		stats.merge(own, true)
	return stats


## Copies of lines with "opponent" turned into who you fought, and
## %name%, %claim%, %blame%, %purse%, %fine% filled in.
static func fill(lines: Array, npc_id: String) -> Array:
	var stats: Dictionary = fighter(npc_id)
	var out: Array = []
	for line: Variant in lines:
		if not line is Dictionary:
			continue
		var copy: Dictionary = (line as Dictionary).duplicate()
		if str(copy.get("speaker", "")) == "opponent":
			copy["speaker"] = npc_id
		copy["text"] = fill_text(str(copy.get("text", "")), npc_id, stats)
		out.append(copy)
	return out


static func fill_text(text: String, npc_id: String, stats: Dictionary) -> String:
	return text.replace("%name%", DataStore.get_speaker_name(npc_id)) \
		.replace("%claim%", str(stats.get("claim", ""))) \
		.replace("%blame%", str(stats.get("blame", ""))) \
		.replace("%purse%", str(QuestLog.purse_asses)) \
		.replace("%fine%", str(REPEAT_FINE))


## Testing (key 8 in Rome): pick a fight with Scaurus right now.
func test_fight() -> void:
	if GameState.mode != GameState.Mode.EXPLORE:
		return
	GameState.talking_to = TEST_OPPONENT
	Events.minigame_requested.emit("brawl")


func _on_dialogue_finished() -> void:
	if GameState.flags.has(ARREST_PENDING):
		GameState.flags.erase(ARREST_PENDING)
		_repeat = GameState.flags.has(ARRESTED)
		GameState.flags[ARRESTED] = true
		GameState.add_stat("arrests")
		_go(CELL_MAP, CELL_SPOT)
	elif _releasing:
		_releasing = false
		_go(OUT_MAP, OUT_SPOT)


## Fades to a map once the text box has closed.
func _go(map_id: String, spot: String) -> void:
	await get_tree().process_frame
	while GameState.mode != GameState.Mode.EXPLORE:
		await get_tree().process_frame
	Events.map_exit_entered.emit(map_id, spot)


## A second arrest: no trial, a fine, and out you go.
func _on_map_entered(map_id: String) -> void:
	if map_id != CELL_MAP or not _repeat:
		return
	_repeat = false
	_releasing = true
	Events.dialogue_requested.emit.call_deferred(_repeat_lines())


func _repeat_lines() -> Array:
	var text: Dictionary = DataStore.get_justice("repeat")
	var cell: Variant = text.get("cell", [])
	var lines: Array = fill(cell if cell is Array else [], "custos")
	var said: String = ""
	if GameState.flags.has(SPONSORED):
		said = str(text.get("sabinus", ""))
	elif QuestLog.purse_asses > 0:
		var paid: int = mini(REPEAT_FINE, QuestLog.purse_asses)
		QuestLog.add_asses(-paid)
		said = str(text.get("paid", "%d")) % paid
	else:
		said = str(text.get("broke", ""))
	lines.append({"speaker": "narrator", "mood": "neutral", "text": said})
	lines.append({"speaker": "narrator", "mood": "neutral", "text": str(text.get("out", ""))})
	return lines
