# res://scenes/ui/world_map.gd
class_name WorldMap
extends MinigamePanel
## The map of Rome (M): every street and room you can walk into, the roads
## between them, the Tiber, and a blinking "You" where you stand. Places you
## haven't been to yet are dim. Layout and words: data/world_map.json.

const DATA_PATH: String = "res://data/world_map.json"
const FRAME: Rect2 = Rect2(8.0, 8.0, 624.0, 344.0)
const STREET_SIZE: Vector2 = Vector2(74.0, 18.0)
const ROOM_SIZE: Vector2 = Vector2(58.0, 14.0)
const RIVER_COLOR: Color = Color("#4F7A8C")
const ROAD_COLOR: Color = Color("#7A6448")
const STREET_COLOR: Color = Color("#3A2A22")
const ROOM_COLOR: Color = Color("#2A1E1A")
const BLINK_SPEED: float = 5.0

var _data: Dictionary = {}
var _guide_data: Dictionary = {}
var _time: float = 0.0


func _ready() -> void:
	_data = DataStore.read_json(DATA_PATH)
	var guide_ui: Variant = DataStore.read_json(Guide.DATA_PATH).get("ui", {})
	_guide_data = guide_ui if guide_ui is Dictionary else {}


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	var close_key: bool = key != null and key.pressed and not key.echo and key.keycode == KEY_M
	if close_key or event.is_action_pressed("pause") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		Sfx.play_ui(self, Sfx.TICK, -8.0, 0.8)
		finished.emit([])


func _draw() -> void:
	draw_box(FRAME)
	_draw_river()
	_draw_roads()
	var places: Dictionary = _places()
	for map_id: Variant in places.keys():
		_draw_place(str(map_id), places[map_id])
	write(Vector2(20.0, 28.0), str(_data.get("title", "")), 16, GOLD)
	write(Vector2(20.0, 42.0), str(_data.get("subtitle", "")), 10, CREAM_DIM)
	_draw_objective()
	write(Vector2(20.0, 344.0), str(_data.get("help", "")), 10, CREAM_DIM)


func _draw_river() -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for point: Variant in _as_array(_data.get("river", [])):
		points.append(_vec(point))
	if points.size() < 2:
		return
	for i: int in points.size():
		points[i] = points[i].clamp(FRAME.position + Vector2(2.0, 2.0), FRAME.end - Vector2(2.0, 2.0))
	draw_polyline(points, RIVER_COLOR, 10.0)
	write(points[2] + Vector2(-34.0, 0.0), str(_data.get("river_name", "")), 10, TEAL)


func _draw_roads() -> void:
	var places: Dictionary = _places()
	for road: Variant in _as_array(_data.get("roads", [])):
		var ends: Array = _as_array(road)
		if ends.size() != 2 or not places.has(ends[0]) or not places.has(ends[1]):
			continue
		var a: Vector2 = _vec((places[ends[0]] as Dictionary).get("at"))
		var b: Vector2 = _vec((places[ends[1]] as Dictionary).get("at"))
		draw_line(a, b, ROAD_COLOR, 3.0)


func _draw_place(map_id: String, place: Dictionary) -> void:
	var inside: bool = bool(place.get("inside", false))
	var box_size: Vector2 = ROOM_SIZE if inside else STREET_SIZE
	var box: Rect2 = Rect2(_vec(place.get("at")) - box_size / 2.0, box_size)
	var here: bool = map_id == GameState.map_id
	var been: bool = (GameState.seen.get("places", {}) as Dictionary).has(map_id) or here
	draw_rect(box, ROOM_COLOR if inside else STREET_COLOR)
	draw_rect(box, GOLD if here else (BORDER if been else Color(CREAM_DIM, 0.4)), false, 2.0 if here else 1.0)
	var name: String = DataStore.get_place_name(map_id)
	if name.is_empty():
		name = map_id.capitalize()
	var font_size: int = 8 if inside else 10
	var colour: Color = (GOLD if here else CREAM) if been else Color(CREAM_DIM, 0.7)
	_write_fitted(box, name.trim_prefix("The "), font_size, colour)
	if _hustle_maps().has(map_id):
		_draw_coin(box.position + Vector2(box.size.x - 2.0, 2.0))
	if map_id == Guide.goal_map and not here:
		_draw_goal(box)
	if here and fmod(_time * BLINK_SPEED, 2.0) < 1.4:
		_draw_you(box)


## Maps with a street hustler (a game or job any time): a gold coin.
func _hustle_maps() -> Dictionary:
	var maps: Dictionary = {}
	var visitors: Dictionary = DataStore.get_visitors()
	for npc_id: Variant in visitors.keys():
		if Hustles.is_hustler(str(npc_id)) and visitors[npc_id] is Dictionary:
			maps[str(visitors[npc_id].get("map", ""))] = true
	return maps


func _draw_coin(at: Vector2) -> void:
	draw_circle(at, 4.0, Color("#9A6A24"))
	draw_circle(at, 3.0, GOLD)


## Shrinks the font until the name fits in its box.
func _write_fitted(box: Rect2, text: String, font_size: int, colour: Color) -> void:
	var fitted: int = font_size
	while fitted > 6 and _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted).x > box.size.x - 4.0:
		fitted -= 1
	write_centred(box.get_center().x, box.get_center().y + fitted * 0.35, text, fitted, colour)


func _draw_you(box: Rect2) -> void:
	var tip: Vector2 = Vector2(box.get_center().x, box.position.y - 2.0)
	var arrow: PackedVector2Array = PackedVector2Array([tip, tip + Vector2(-5.0, -8.0), tip + Vector2(5.0, -8.0)])
	draw_colored_polygon(arrow, RED)
	write_centred(tip.x, tip.y - 10.0, str(_data.get("you_are_here", "")), 10, RED)


## Where your goal is: a pulsing gold ring and "Go here" under the box.
func _draw_goal(box: Rect2) -> void:
	var pulse: float = 2.0 + absf(sin(_time * 3.0)) * 3.0
	draw_rect(box.grow(pulse), GOLD, false, 2.0)
	write_centred(box.get_center().x, box.end.y + pulse + 10.0, str(_guide_data.get("map_goal", "")), 10, GOLD)


func _draw_objective() -> void:
	var lines: PackedStringArray = QuestLog.objective().split("\n", false)
	for i: int in lines.size():
		lines[i] = lines[i].trim_prefix("- ")
	var objective: String = " - ".join(lines.slice(0, 2))
	if objective.is_empty():
		return
	write(Vector2(20.0, 326.0), "%s %s" % [_data.get("doing", ""), objective], 10, CREAM, 600.0)


func _places() -> Dictionary:
	var places: Variant = _data.get("places", {})
	return places if places is Dictionary else {}


static func _vec(value: Variant) -> Vector2:
	var pair: Array = _as_array(value)
	return Vector2(float(pair[0]), float(pair[1])) if pair.size() == 2 else Vector2.ZERO


static func _as_array(value: Variant) -> Array:
	return value if value is Array else []
