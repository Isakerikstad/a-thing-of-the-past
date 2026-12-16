# res://scenes/minigames/hustle_panel.gd
class_name HustlePanel
extends MinigamePanel
## Shared by the street hustlers' games (scripts/hustles.gd): first you pick
## a stake (Left/Right, E), it leaves your purse, then the game plays, then
## E hands back to the street with the hustler's last words. A game that
## has no stake (fishing, the wine counter) sets has_stake false.
## Text: hustles.json "fun" -> "stakes".

enum Phase { STAKE, PLAY, OVER }

const STAKES: Array[int] = [0, 5, 10, 20, 40]

var phase: Phase = Phase.STAKE
var stake: int = 0
var has_stake: bool = true
var _stake_index: int = 0
var _end_lines: Array = []


func _ready() -> void:
	if not has_stake:
		_begin.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).echo:
		return
	match phase:
		Phase.STAKE:
			_stake_input(event)
		Phase.PLAY:
			play_input(event)
		Phase.OVER:
			if event.is_action_pressed("interact"):
				get_viewport().set_input_as_handled()
				set_process_unhandled_input(false)
				finished.emit(_end_lines)


func _stake_input(event: InputEvent) -> void:
	var step: int = 0
	if event.is_action_pressed("move_left"):
		step = -1
	elif event.is_action_pressed("move_right"):
		step = 1
	elif event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_begin()
		return
	if step == 0:
		return
	get_viewport().set_input_as_handled()
	var next: int = clampi(_stake_index + step, 0, STAKES.size() - 1)
	if STAKES[next] <= QuestLog.purse_asses:
		_stake_index = next
		Sfx.play_ui(self, Sfx.TICK, -8.0)


func _begin() -> void:
	stake = STAKES[_stake_index] if has_stake else 0
	QuestLog.add_asses(-stake)
	phase = Phase.PLAY
	Sfx.play_ui(self, Sfx.COIN if stake > 0 else Sfx.POP, -6.0)
	play_started()


## The game ends: these lines play back on the street (after E).
func end_game(lines: Array) -> void:
	phase = Phase.OVER
	_end_lines = lines


## Overridden by each game.
func play_input(_event: InputEvent) -> void:
	pass


func play_started() -> void:
	pass


## The stake screen: title, the stake with arrows, your purse.
func draw_stake_screen(title: String) -> void:
	var text: Dictionary = DataStore.get_fun("stakes")
	write_centred(320.0, 70.0, title, 16, GOLD)
	write_centred(320.0, 118.0, str(text.get("title", "")), 12, CREAM_DIM)
	var amount: String = str(text.get("none", "")) if stake_choice() == 0 else str(text.get("amount", "%d")) % stake_choice()
	write_centred(320.0, 156.0, "<   %s   >" % amount, 18, CREAM)
	write_centred(320.0, 186.0, str(text.get("broke", "%d")) % QuestLog.purse_asses, 11, CREAM_DIM)
	if GameState.has_buff("lucky"):
		write_centred(320.0, 210.0, str(text.get("lucky", "")), 11, GREEN)
	write_centred(320.0, 282.0, str(text.get("help", "")), 11, TEAL)


func stake_choice() -> int:
	return STAKES[_stake_index]


## A line from this game's text (hustles.json "fun" -> section).
static func one_of(section: String, list: String) -> String:
	return DataStore.pick_fun(section, list)


static func result_lines(section: String, key: String) -> Array:
	var results: Variant = DataStore.get_fun(section).get("result_lines", {})
	var lines: Variant = results.get(key, []) if results is Dictionary else []
	return (lines as Array).duplicate() if lines is Array else []
