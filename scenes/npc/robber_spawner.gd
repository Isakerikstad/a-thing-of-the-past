# res://scenes/npc/robber_spawner.gd
class_name RobberSpawner
extends Node
## Main keeps one. Once in every hour of play in Rome, at a random minute,
## a man with a knife walks up and wants your purse. Pay him, fight him (a
## knife fight, scenes/minigames/knife_fight) or run. Lose the fight and you
## wake up in the sick ward on the Tiber Island with an empty purse.
## Only outdoors: if the minute comes while you're inside, he waits.
## Text: data/dialogue/robbery.json. Numbers: bible part 3, ROBBER.

const ROBBER_SCENE: PackedScene = preload("res://scenes/npc/robber.tscn")
const HOUR_SECONDS: float = 3600.0
const HOUR_MARGIN: float = 180.0      # never in the first or last 3 minutes of an hour
const SPAWN_PX: float = 72.0
const RUN_CHANCE: float = 0.5
const LOOT: Vector2i = Vector2i(8, 30)
const STINK_SECONDS: float = 60.0
const BEATING_SHAKES: Array[float] = [6.0, 9.0, 12.0]
const BEATING_GAP: float = 0.18
const HOSPITAL_MAP: String = "hospital"
const HOSPITAL_SPOT: String = "Bed"
const ALARM_COLOR: Color = Color("#D98656")
const STINK_COLOR: Color = Color("#A3A557")

## Where the robbery is: talking, then what the answer led to, then the
## fight, then what happened after it, then waking up in the sick ward.
enum Step { NONE, MEETING, OUTCOME, FIGHTING, AFTER_FIGHT, WAKING }

var _map: Node2D = null
var _outdoors: bool = false
var _played: float = 0.0
var _due: float = 0.0
var _step: Step = Step.NONE
var _answer: String = ""
var _fight_next: bool = false
var _taken: int = 0
var _lost: bool = false
var _robber: Robber = null


func _ready() -> void:
	_due = _pick_time(0)
	Events.choice_made.connect(_on_choice_made)
	Events.dialogue_finished.connect(_on_dialogue_finished)
	Events.knife_fight_ended.connect(_on_fight_ended)
	Events.map_entered.connect(_on_map_entered)


## A new map was loaded. He only works in Rome, and only out in the street.
func set_map(map: Node2D, in_rome: bool, outdoors: bool) -> void:
	_map = map if in_rome else null
	_outdoors = outdoors
	_robber = null


func _process(delta: float) -> void:
	if _map == null or not is_instance_valid(_map):
		return
	if GameState.mode != GameState.Mode.TRANSITION:
		_played += delta
	if _played >= _due and _outdoors and _step == Step.NONE and GameState.mode == GameState.Mode.EXPLORE:
		start()


## A random minute in this hour of play (counted from 0).
func _pick_time(hour: int) -> float:
	return hour * HOUR_SECONDS + randf_range(HOUR_MARGIN, HOUR_SECONDS - HOUR_MARGIN)


## He comes now. Key 8 calls this too, for testing.
func start() -> void:
	var player: CharacterBody2D = get_tree().get_first_node_in_group("player") as CharacterBody2D
	if player == null or _map == null or _step != Step.NONE or GameState.mode != GameState.Mode.EXPLORE:
		return
	_due = _pick_time(int(_played / HOUR_SECONDS) + 1)
	_step = Step.MEETING
	_answer = ""
	_robber = ROBBER_SCENE.instantiate()
	_robber.position = _free_spot_near(player)
	_map.call("get_entities").add_child(_robber)
	GameState.mode = GameState.Mode.CUTAWAY      # you freeze while he walks up
	GameState.talking_to = ""
	GameState.add_stat("robbers_met")
	Events.shake_requested.emit(2.0)
	_robber.shout(DataStore.robbery_text("robber", "shouts"))
	await _robber.arrived
	GameState.mode = GameState.Mode.EXPLORE
	Events.talk_started.emit(_robber)
	var lines: Array = DataStore.robbery_lines("robber", "meet")
	lines.append(DataStore.get_robbery("robber").get("answers", {}))
	Events.dialogue_requested.emit(lines)


## A spot SPAWN_PX away that the player could walk to (not inside a wall).
func _free_spot_near(player: CharacterBody2D) -> Vector2:
	var ways: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN,
		Vector2(1, 1).normalized(), Vector2(-1, 1).normalized(),
		Vector2(1, -1).normalized(), Vector2(-1, -1).normalized()]
	ways.shuffle()
	for way: Vector2 in ways:
		if not player.test_move(player.global_transform, way * SPAWN_PX):
			return player.position + way * SPAWN_PX
	return player.position + Vector2(SPAWN_PX / 3.0, 0.0)


func _on_choice_made(choice: Dictionary) -> void:
	if _step == Step.MEETING:
		_answer = str(choice.get("robber", ""))


func _on_dialogue_finished() -> void:
	match _step:
		Step.MEETING:
			_resolve.call_deferred()
		Step.OUTCOME:
			_after_outcome.call_deferred()
		Step.AFTER_FIGHT:
			_after_fight_talk.call_deferred()
		Step.WAKING:
			_finish()


## What your answer leads to: paying, running, or straight into the fight.
func _resolve() -> void:
	_step = Step.OUTCOME
	_fight_next = false
	GameState.flags.erase(KnifeFight.HURT_FLAG)
	var lines: Array = []
	match _answer:
		"pay":
			lines = _pay()
		"run":
			if randf() < RUN_CHANCE:
				lines = DataStore.robbery_lines("robber", "ran")
				GameState.add_stat("robbers_escaped")
				_robber_leaves(true)
			else:
				lines = DataStore.robbery_lines("robber", "caught")
				GameState.flags[KnifeFight.HURT_FLAG] = true
				_fight_next = true
		_:
			_fight_next = true
	if lines.is_empty():
		_after_outcome()
	else:
		Events.dialogue_requested.emit(lines)


## Hands over the whole purse. An empty purse makes him angry: a fight.
func _pay() -> Array:
	var purse: int = QuestLog.purse_asses
	if purse <= 0:
		_fight_next = true
		return DataStore.robbery_lines("robber", "paid_empty")
	QuestLog.add_asses(-purse)
	Sfx.play_ui(self, Sfx.COIN, -4.0, 0.8)
	_robber_leaves(false)
	var lines: Array = DataStore.robbery_lines("robber", "paid")
	lines.append(_narrator(DataStore.robbery_text("robber", "paid_text") % purse))
	return lines


func _after_outcome() -> void:
	if not _fight_next:
		_finish()
		return
	_step = Step.FIGHTING
	Events.minigame_requested.emit("knife_fight")


## The fight is over. The panel closes first, then we play what happened.
func _on_fight_ended(won: bool) -> void:
	if _step != Step.FIGHTING:
		return
	_step = Step.AFTER_FIGHT
	_lost = not won
	var lines: Array = []
	if won:
		var loot: int = randi_range(LOOT.x, LOOT.y)
		QuestLog.add_asses(loot)
		GameState.add_stat("robbers_beaten")
		_robber_leaves(true)
		lines = DataStore.robbery_lines("robber", "won")
		lines.append(_narrator(DataStore.robbery_text("robber", "loot_text") % loot))
	else:
		_taken = QuestLog.purse_asses
		QuestLog.add_asses(-_taken)
		GameState.add_stat("robbers_lost")
		if is_instance_valid(_robber):
			_robber.gloat()
		lines = DataStore.robbery_lines("robber", "lost")
	await _until_exploring()
	Events.dialogue_requested.emit(lines)


func _after_fight_talk() -> void:
	if _lost:
		_beat_up()
	else:
		_finish()


## Three hits, black, and you wake up in the sick ward.
func _beat_up() -> void:
	_step = Step.WAKING
	for strength: float in BEATING_SHAKES:
		Events.shake_requested.emit(strength)
		await get_tree().create_timer(BEATING_GAP).timeout
	await _until_exploring()
	Events.map_exit_entered.emit(HOSPITAL_MAP, HOSPITAL_SPOT)


## Testing (key 7): straight to the sick ward, as if you'd lost.
func wake_in_hospital() -> void:
	if _step != Step.NONE or GameState.mode != GameState.Mode.EXPLORE:
		return
	_taken = 0
	_step = Step.WAKING
	Events.map_exit_entered.emit(HOSPITAL_MAP, HOSPITAL_SPOT)


func _on_map_entered(map_id: String) -> void:
	if _step != Step.WAKING or map_id != HOSPITAL_MAP:
		return
	var nights: int = GameState.get_stat("hospital_nights")
	GameState.add_stat("hospital_nights")
	var lines: Array = DataStore.robbery_lines("hospital", "wake_first" if nights == 0 else "wake_again")
	if _taken > 0:
		lines.append(_narrator(DataStore.robbery_text("hospital", "robbed_text") % _taken))
	Events.stink_requested.emit(STINK_SECONDS)
	Events.toast_requested.emit(DataStore.robbery_text("hospital", "stink_toast"), STINK_COLOR)
	await _until_exploring()
	Events.dialogue_requested.emit(lines)


func _robber_leaves(running: bool) -> void:
	if is_instance_valid(_robber):
		_robber.leave(running)


func _finish() -> void:
	_step = Step.NONE
	_answer = ""
	_taken = 0
	_lost = false
	_fight_next = false


func _until_exploring() -> void:
	while GameState.mode != GameState.Mode.EXPLORE:
		await get_tree().process_frame


func _narrator(text: String) -> Dictionary:
	return {"speaker": "narrator", "mood": "neutral", "text": text}
