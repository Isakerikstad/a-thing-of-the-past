# res://scenes/minigames/tali_game.gd
class_name TaliGame
extends MinigamePanel
## Knucklebones (tali) with Tertulla on the steps of the Basilica Julia.
## Romans really gambled like this, scratching boards into the steps.
## Four bones each, landing on 1, 3, 4 or 6. Highest total wins. All four
## different is a Venus and beats anything; two or more 1s is the Dogs and
## loses. Bet asses, or walnuts if you are broke. She cheats a little.

enum Step { BET, ROLL, RESULT }

const FACES: Array[int] = [1, 3, 4, 6]
const FACE_WEIGHTS: Array[float] = [0.1, 0.4, 0.4, 0.1]
const STAKES: Array[int] = [0, 2, 4, 8, 16, 32]
const VENUS_PAYS: int = 3             # times the stake
const VENUS_RANK: int = 100
const DOGS_RANK: int = -1
const ROLL_SECONDS: float = 0.9
const CHEAT_CHANCE: float = 0.2
const BONE_SIZE: Vector2 = Vector2(26.0, 32.0)
const BONE_COLOR: Color = Color("#E8DCC0")
const BONE_SHADE: Color = Color("#B8A888")
const PIP_COLOR: Color = Color("#3D2A2E")

var _step: Step = Step.BET
var _stake_index: int = 2
var _yours: Array[int] = [3, 4, 3, 4]
var _hers: Array[int] = [4, 3, 4, 3]
var _rolling: float = 0.0
var _outcome: String = ""
var _outcome_color: Color = CREAM
var _she_says: String = ""


func _ready() -> void:
	_fit_stake()
	_she_says = text_of("tali", "rules")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if _step != Step.ROLL:
			finished.emit([])
		return
	if _step == Step.BET and (event.is_action_pressed("move_left") or event.is_action_pressed("move_right")):
		get_viewport().set_input_as_handled()
		_stake_index += 1 if event.is_action_pressed("move_right") else -1
		_fit_stake()
		Sfx.play_ui(self, Sfx.TICK, -12.0, 1.3)
	elif event.is_action_pressed("interact") and _step != Step.ROLL:
		get_viewport().set_input_as_handled()
		_throw()


func _process(delta: float) -> void:
	super(delta)
	if _step != Step.ROLL:
		return
	_rolling -= delta
	if int(_rolling * 20.0) % 2 == 0:
		_yours = _random_throw()
		_hers = _random_throw()
	if _rolling <= 0.0:
		_settle()


## Keeps the stake within the list and within your purse.
func _fit_stake() -> void:
	_stake_index = clampi(_stake_index, 0, STAKES.size() - 1)
	while _stake_index > 0 and STAKES[_stake_index] > QuestLog.purse_asses:
		_stake_index -= 1


func _throw() -> void:
	_fit_stake()
	_step = Step.ROLL
	_rolling = ROLL_SECONDS
	_outcome = ""
	Sfx.play_ui(self, Sfx.RATTLE, -4.0, randf_range(0.9, 1.1))


func _settle() -> void:
	_step = Step.RESULT
	_yours = _random_throw()
	_hers = _random_throw()
	var mine: int = _rank(_yours)
	if mine > _rank(_hers) and randf() < CHEAT_CHANCE:
		_hers = _random_throw()
		_she_says = DataStore.pick_fun("tali", "say_cheat")
		_judge(mine, _rank(_hers), true)
		return
	_judge(mine, _rank(_hers), false)


func _judge(mine: int, hers: int, cheated: bool) -> void:
	var stake: int = STAKES[_stake_index]
	var said: String = ""
	if mine > hers:
		var won: int = stake * (VENUS_PAYS if mine == VENUS_RANK else 1)
		QuestLog.add_asses(won)
		GameState.add_stat("tali_won")
		_set_outcome(text_of("tali", "win") % _money(won), GREEN)
		said = DataStore.pick_fun("tali", "say_venus" if mine == VENUS_RANK else "say_win")
	elif mine < hers:
		QuestLog.add_asses(-stake)
		GameState.add_stat("tali_lost")
		_set_outcome(text_of("tali", "lose") % _money(stake), RED)
		said = DataStore.pick_fun("tali", "say_dogs" if mine == DOGS_RANK else "say_lose")
	else:
		_set_outcome(text_of("tali", "draw"), CREAM)
	if not cheated and not said.is_empty():
		_she_says = said
	Sfx.play_ui(self, Sfx.COIN if mine > hers else Sfx.POP, -8.0)
	_fit_stake()


func _set_outcome(text: String, color: Color) -> void:
	_outcome = text
	_outcome_color = color


func _money(amount: int) -> String:
	return text_of("tali", "walnuts") if amount == 0 else text_of("tali", "asses") % amount


func _random_throw() -> Array[int]:
	var bones: Array[int] = []
	for i: int in 4:
		var roll: float = randf()
		for face: int in FACES.size():
			roll -= FACE_WEIGHTS[face]
			if roll <= 0.0 or face == FACES.size() - 1:
				bones.append(FACES[face])
				break
	return bones


## Venus beats all, the Dogs lose to all, otherwise the total.
static func _rank(bones: Array[int]) -> int:
	if bones.count(1) >= 2:
		return DOGS_RANK
	var different: Dictionary = {}
	for bone: int in bones:
		different[bone] = true
	if different.size() == 4:
		return VENUS_RANK
	var total: int = 0
	for bone: int in bones:
		total += bone
	return total


func _draw() -> void:
	draw_box()
	write_centred(320.0, 60.0, text_of("tali", "title"), 16, GOLD)
	write(Vector2(92.0, 82.0), "\"%s\"" % _she_says, 11, CREAM, 456.0)
	_draw_row(122.0, text_of("tali", "you"), _yours, TEAL)
	_draw_row(176.0, text_of("tali", "her"), _hers, RED)
	write_centred(320.0, 238.0, _outcome, 14, _outcome_color)
	write(Vector2(92.0, 262.0), text_of("tali", "stake") % _money(STAKES[_stake_index]), 12, GOLD)
	var help: String = text_of("tali", "again") if _step == Step.RESULT else "%s     %s     %s" % [
		text_of("tali", "throw"), text_of("tali", "change"), text_of("tali", "leave")]
	write(Vector2(92.0, 284.0), help, 10, CREAM_DIM)


func _draw_row(top: float, who: String, bones: Array[int], color: Color) -> void:
	write(Vector2(92.0, top + 22.0), who, 13, color)
	for i: int in bones.size():
		var jiggle: Vector2 = Vector2(randf_range(-2.0, 2.0), randf_range(-3.0, 1.0)) if _step == Step.ROLL else Vector2.ZERO
		var pos: Vector2 = Vector2(176.0 + i * 36.0, top) + jiggle
		draw_rect(Rect2(pos + Vector2(0.0, 3.0), BONE_SIZE), BONE_SHADE)
		draw_rect(Rect2(pos, BONE_SIZE), BONE_COLOR)
		write_centred(pos.x + BONE_SIZE.x / 2.0, pos.y + 22.0, str(bones[i]), 15, PIP_COLOR)
	if _step == Step.ROLL:
		return
	var rank: int = _rank(bones)
	var label: String = str(rank)
	if rank == VENUS_RANK:
		label = text_of("tali", "venus")
	elif rank == DOGS_RANK:
		label = text_of("tali", "dogs")
	write(Vector2(332.0, top + 22.0), label, 15, GOLD if rank == VENUS_RANK else CREAM)
