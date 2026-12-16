# res://scenes/ui/guide.gd
class_name Guide
extends Control
## Shows where to go. A gold arrow bobs over the person or thing your goal
## needs. If it is off screen, the arrow sits at the edge of the screen and
## points its way. If it is on another map, the arrow points at the door that
## leads there. G switches between your goals. Walk near something and its
## name shows under it. Words: data/guide.json. Part of the HUD (Rome only).

const DATA_PATH: String = "res://data/guide.json"
const GOLD: Color = Color("#EBC873")
const INK: Color = Color("#1E1419")
const CREAM: Color = Color("#F4E9D0")
## How close (world pixels) you must be to see a name.
const NAME_RANGE: float = 56.0
const NAME_FONT_SIZE: int = 8
const LABEL_FONT_SIZE: int = 10
## Above a person's head, in world pixels (their "E" is at -38). Things get
## the arrow just above their picture.
const HEAD_PX: float = 42.0
const THING_GAP_PX: float = 3.0
const BOB_PX: float = 3.0
const BOB_SPEED: float = 6.0
const ARROW_SIZE: float = 7.0
const EDGE_MARGIN: float = 18.0
## Below the purse; the objective box (if it is taller) pushes it down more.
const TOP_MARGIN: float = 36.0

## The map your goal is on ("" if none): the world map (M) marks it.
static var goal_map: String = ""

var _atlas: GuideAtlas = GuideAtlas.new()
var _data: Dictionary = {}
var _goals: Array = []
var _follow: int = 0
var _time: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_data = DataStore.read_json(DATA_PATH)
	QuestLog.changed.connect(func(_state: QuestLog.State) -> void: _refresh_goals())
	Events.map_entered.connect(func(_map_id: String) -> void: _refresh_goals())


## Main calls this once with its map id -> scene path table.
func start(map_paths: Dictionary) -> void:
	_atlas.start(map_paths)


## A step's goal: {"talk": id} or {"enter": map id}, plus "text", or {}.
static func step_target(step: Dictionary, text: String) -> Dictionary:
	for kind: String in ["talk", "enter"]:
		if not str(step.get(kind, "")).is_empty():
			return {kind: str(step[kind]), "text": text}
	return {}


## A goal that just turned up gets the arrow; otherwise it stays on the same one.
func _refresh_goals() -> void:
	var before: Array = _goals
	var followed: Dictionary = _goal()
	_goals = QuestLog.guide_targets()
	_follow = maxi(_goals.find(followed), 0)
	for index: int in _goals.size():
		if not before.has(_goals[index]) and not before.is_empty():
			_follow = index
			break
	# A story the player chose to follow keeps the arrow.
	var chosen: int = _goals.find(QuestLog.stories.followed_target())
	if chosen >= 0:
		_follow = chosen
	# A parcel on the clock beats everything.
	var parcel: int = _goals.find(QuestLog.courier.guide_target())
	if parcel >= 0:
		_follow = parcel
	goal_map = _goal_map(_goal())


func _goal() -> Dictionary:
	return _goals[_follow] if _follow < _goals.size() else {}


func _goal_map(goal: Dictionary) -> String:
	if goal.has("enter"):
		return str(goal["enter"])
	if goal.has("talk"):
		return GameState.map_id if _find_npc(str(goal["talk"])) != null else _atlas.map_of(str(goal["talk"]))
	return ""


func _process(delta: float) -> void:
	_time += delta
	if not _atlas.is_ready() and _atlas.poll():
		_refresh_goals()
	queue_redraw()


## G: follow the next goal.
func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or key.keycode != KEY_G:
		return
	if not is_visible_in_tree() or GameState.mode != GameState.Mode.EXPLORE:
		return
	get_viewport().set_input_as_handled()
	_refresh_goals()
	if _goals.is_empty():
		Events.toast_requested.emit(_ui("no_goal"), CREAM)
		return
	_follow = (_follow + 1) % _goals.size()
	goal_map = _goal_map(_goal())
	QuestLog.stories.followed = QuestLog.stories.story_of(_goal())
	QuestLog.changed.emit(QuestLog.state)
	Events.toast_requested.emit(_ui("following") % str(_goal().get("text", "")).trim_prefix("- "), GOLD)


func _draw() -> void:
	if GameState.mode != GameState.Mode.EXPLORE:
		return
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	_draw_names(player)
	var aim: Dictionary = _aim(player)
	if not aim.is_empty():
		_draw_arrow(_to_screen(aim["at"]), str(aim.get("label", "")))


# ------------------------------------------------------------ where to point

## {"at": world position, "label": what is there}, or {} when there is
## nothing to point at (no goal, or you are already where it wants you).
func _aim(player: Node2D) -> Dictionary:
	var goal: Dictionary = _goal()
	var npc_id: String = str(goal.get("talk", ""))
	if not npc_id.is_empty():
		var npc: Node2D = _find_npc(npc_id)
		if npc != null:
			var near: bool = npc.global_position.distance_to(player.global_position) <= NAME_RANGE
			return {"at": _top_of(npc), "label": "" if near else _name_of(npc_id)}
	var map_id: String = _goal_map(goal)
	if map_id.is_empty() or map_id == GameState.map_id:
		return {}
	var door: Node2D = _door_towards(map_id, player)
	if door == null:
		return {}
	var place: String = DataStore.get_place_name(str(door.get("target_map")))
	return {"at": door.global_position, "label": _ui("to") % place.trim_prefix("The ")}


## The nearest door on this map that starts the walk to map_id.
func _door_towards(map_id: String, player: Node2D) -> Node2D:
	var next: String = _atlas.next_map(GameState.map_id, map_id)
	var best: Node2D = null
	for door: Node in get_tree().get_nodes_in_group("map_exits"):
		var exit: Node2D = door as Node2D
		if exit == null or str(exit.get("target_map")) != next:
			continue
		if best == null or player.global_position.distance_to(exit.global_position) < player.global_position.distance_to(best.global_position):
			best = exit
	return best


## Where the arrow tip goes: over a person's head, or just above a thing.
func _top_of(npc: Node2D) -> Vector2:
	var sprite: Sprite2D = npc.get_node_or_null("Sprite") as Sprite2D
	if DataStore.is_readable(str(npc.get("npc_id"))) and sprite != null and sprite.texture != null:
		return sprite.to_global(Vector2(0.0, sprite.get_rect().position.y - THING_GAP_PX))
	return npc.global_position - Vector2(0.0, HEAD_PX)


func _find_npc(npc_id: String) -> Node2D:
	for node: Node in get_tree().get_nodes_in_group("npcs"):
		var npc: Node2D = node as Node2D
		if npc != null and npc.visible and str(npc.get("npc_id")) == npc_id:
			return npc
	return null


# ------------------------------------------------------------ drawing

func _draw_names(player: Node2D) -> void:
	for node: Node in get_tree().get_nodes_in_group("npcs"):
		var npc: Node2D = node as Node2D
		if npc == null or not npc.visible:
			continue
		if npc.global_position.distance_to(player.global_position) > NAME_RANGE:
			continue
		var name_text: String = _name_of(str(npc.get("npc_id")))
		if not name_text.is_empty():
			_write_centred(_to_screen(npc.global_position + Vector2(0.0, 3.0)) + Vector2(0.0, NAME_FONT_SIZE), name_text, NAME_FONT_SIZE, CREAM)


## On screen: bobbing down over the spot. Off screen: at the edge, pointing.
func _draw_arrow(at: Vector2, label: String) -> void:
	var top: float = maxf(TOP_MARGIN, _objective_bottom() + ARROW_SIZE * 2.0 + LABEL_FONT_SIZE + 4.0)
	var area: Rect2 = Rect2(Vector2(EDGE_MARGIN, top), size - Vector2(EDGE_MARGIN * 2.0, top + EDGE_MARGIN))
	var bob: float = absf(sin(_time * BOB_SPEED)) * BOB_PX
	if area.has_point(at):
		_draw_triangle(at - Vector2(0.0, bob), Vector2.DOWN)
		_write_centred(at - Vector2(0.0, bob + ARROW_SIZE * 2.0 + 2.0), label, LABEL_FONT_SIZE, GOLD)
		return
	var centre: Vector2 = size / 2.0
	var way: Vector2 = (at - centre).normalized()
	var edge: Vector2 = Vector2(clampf(at.x, area.position.x, area.end.x), clampf(at.y, area.position.y, area.end.y))
	_draw_triangle(edge + way * bob, way)
	var text_at: Vector2 = edge - way * (ARROW_SIZE * 2.0 + 8.0)
	_write_centred(text_at + Vector2(0.0, LABEL_FONT_SIZE * 0.35), label, LABEL_FONT_SIZE, GOLD)


func _objective_bottom() -> float:
	var box: Control = get_parent().get_node_or_null("Objective") as Control
	return box.get_global_rect().end.y if box != null and box.visible else 0.0


## A gold triangle with its tip at tip, pointing along way.
func _draw_triangle(tip: Vector2, way: Vector2) -> void:
	var back: Vector2 = tip - way * ARROW_SIZE * 2.0
	var side: Vector2 = way.orthogonal() * ARROW_SIZE
	var points: PackedVector2Array = PackedVector2Array([tip, back + side, back - side])
	var outline: PackedVector2Array = PackedVector2Array([tip + way * 2.0, back + side * 1.35 - way * 1.5, back - side * 1.35 - way * 1.5])
	draw_colored_polygon(outline, INK)
	draw_colored_polygon(points, GOLD)


func _write_centred(at: Vector2, text: String, font_size: int, colour: Color) -> void:
	if text.is_empty():
		return
	var font: Font = get_theme_default_font()
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var start: Vector2 = Vector2(clampf(at.x - width / 2.0, 2.0, size.x - width - 2.0), at.y)
	draw_string_outline(font, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, INK)
	draw_string(font, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)


func _to_screen(world: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform() * world


## A person's name, or a readable thing's name from guide.json ("" if none).
func _name_of(npc_id: String) -> String:
	if DataStore.is_readable(npc_id):
		return str((_data.get("landmarks", {}) as Dictionary).get(npc_id, ""))
	return DataStore.get_speaker_name(npc_id)


func _ui(key: String) -> String:
	return str((_data.get("ui", {}) as Dictionary).get(key, ""))
