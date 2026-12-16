# res://scenes/npc/thief_spawner.gd
class_name ThiefSpawner
extends Node
## Main keeps one. In busy places (the Argiletum, the Forum) a pickpocket
## may try his luck once you have money worth stealing.

const THIEF_SCENE: PackedScene = preload("res://scenes/npc/thief.tscn")
const MIN_PURSE: int = 12
const STEAL_SHARE: float = 0.5
const MAX_STEAL: int = 40
const CATCH_BONUS: int = 6
const WAIT: Vector2 = Vector2(10.0, 22.0)
const CHANCE: float = 0.6             # per visit
const ALARM_COLOR: Color = Color("#D98656")

var _map: Node2D = null
var _wait: float = 0.0
var _thief: Thief = null


## A new map was loaded. Thieves work only where it is crowded.
func set_map(map: Node2D, crowded: bool) -> void:
	_map = map if crowded and randf() < CHANCE else null
	_thief = null
	_wait = randf_range(WAIT.x, WAIT.y)


func _process(delta: float) -> void:
	if _map == null or not is_instance_valid(_map) or _thief != null:
		return
	if GameState.mode != GameState.Mode.EXPLORE or QuestLog.purse_asses < MIN_PURSE:
		return
	if GameState.has_buff("stink"):  # garum bread: no thief comes that close
		return
	_wait -= delta
	if _wait <= 0.0:
		_steal()


func _steal() -> void:
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	_thief = THIEF_SCENE.instantiate()
	_thief.position = player.position
	_thief.stolen = mini(int(QuestLog.purse_asses * STEAL_SHARE), MAX_STEAL)
	_thief.finished.connect(_on_thief_finished)
	_map.call("get_entities").add_child(_thief)
	QuestLog.add_asses(-_thief.stolen)
	Events.shake_requested.emit(2.0)
	Events.toast_requested.emit(str(DataStore.get_fun("thief").get("bump", "")), ALARM_COLOR)
	GameState.add_stat("thieves_met")


func _on_thief_finished(caught: bool, stolen: int) -> void:
	_map = null
	if caught:
		QuestLog.add_asses(stolen + CATCH_BONUS)
		GameState.add_stat("thieves_caught")
	var lines: Array = DataStore.fun_lines("thief", "caught" if caught else "escaped")
	Events.dialogue_requested.emit(lines)
