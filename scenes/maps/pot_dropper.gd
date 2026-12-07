# res://scenes/maps/pot_dropper.gd
class_name PotDropper
extends Node
## Now and then someone upstairs empties a pot near the player. Main keeps
## one and points it at streets lined with flats (Onion Street, the
## Argiletum). Indoors it only counts down the smell.
## Hit: the screen jolts, you smell for a while and people say so.
## Dodged: a cheer and a point in the journal. Others can make you smell
## too (Events.stink_requested): the sick ward does.

const FIRST_WAIT: Vector2 = Vector2(8.0, 14.0)
const WAIT: Vector2 = Vector2(14.0, 26.0)
const LEAD_SECONDS: float = 0.5       # aims where you are going
const SCATTER_PX: float = 10.0
const SMELLY_SECONDS: float = 25.0
const HIT_SHAKE_PX: float = 5.0
const MUCK_TINT: Color = Color("#C8B47A")
const DODGE_COLOR: Color = Color("#A3A557")

var _map: Node2D = null
var _wait: float = 0.0
var _smelly_left: float = 0.0


func _ready() -> void:
	Events.stink_requested.connect(stink)


## A new map was loaded. Pots fall only if it has windows above.
func set_map(map: Node2D, has_windows: bool) -> void:
	_map = map if has_windows else null
	_wait = randf_range(FIRST_WAIT.x, FIRST_WAIT.y)
	_tint_player.call_deferred(MUCK_TINT if _smelly_left > 0.0 else Color.WHITE)


func _process(delta: float) -> void:
	_update_smell(delta)
	if GameState.mode != GameState.Mode.EXPLORE or _map == null:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = randf_range(WAIT.x, WAIT.y)
	_drop()


func _drop() -> void:
	var player: CharacterBody2D = get_tree().get_first_node_in_group("player") as CharacterBody2D
	if player == null:
		return
	var pot: FallingPot = FallingPot.new()
	var scatter: Vector2 = Vector2(randf_range(-SCATTER_PX, SCATTER_PX), randf_range(-SCATTER_PX, SCATTER_PX) / 2.0)
	pot.position = player.position + player.velocity * LEAD_SECONDS + scatter
	pot.landed.connect(_on_landed)
	var entities: Node = _map.call("get_entities")
	_map.add_child(pot)
	_map.move_child(pot, entities.get_index())


func _on_landed(hit: bool) -> void:
	if not hit:
		GameState.add_stat("pots_dodged")
		Events.toast_requested.emit(DataStore.pick_fun("pots", "dodged"), DODGE_COLOR)
		return
	GameState.add_stat("pots_hit")
	Events.shake_requested.emit(HIT_SHAKE_PX)
	stink(SMELLY_SECONDS)
	var lines: Array = DataStore.fun_lines("pots", "hit")
	if not lines.is_empty():
		Events.dialogue_requested.emit([lines.pick_random()])


## You smell for this long (or longer, if you already did). People notice.
func stink(seconds: float) -> void:
	_smelly_left = maxf(_smelly_left, seconds)
	GameState.flags[GameState.SMELLY_FLAG] = true
	_tint_player.call_deferred(MUCK_TINT)


func _update_smell(delta: float) -> void:
	if _smelly_left <= 0.0:
		return
	_smelly_left -= delta
	if _smelly_left <= 0.0:
		GameState.flags.erase(GameState.SMELLY_FLAG)
		_tint_player(Color.WHITE)


func _tint_player(color: Color) -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	var sprite: CanvasItem = player.get_node_or_null("Sprite") as CanvasItem if player != null else null
	if sprite != null:
		sprite.modulate = color
