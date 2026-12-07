# res://scripts/guide_atlas.gd
class_name GuideAtlas
extends RefCounted
## Knows which map each person and readable thing is on, and which doors lead
## where, so the guide arrow can point at the right door when your goal is on
## another map. It reads the map scenes themselves (in the background, at the
## start), so a new map or person needs no extra data.

## People not in the map scene itself: Onion Street loads its own crowd.
const EXTRA_SCENES: Dictionary = {"onion_street": "res://scenes/npc/street_people.tscn"}

## npc_id -> map ids it stands on.
var _homes: Dictionary = {}
## map id -> map ids its doors lead to.
var _links: Dictionary = {}
## path -> map id, still loading.
var _loading: Dictionary = {}


## Starts loading every map in the background. map_paths: map id -> scene path.
func start(map_paths: Dictionary) -> void:
	for map_id: Variant in map_paths.keys():
		_request(str(map_paths[map_id]), str(map_id))
	for map_id: Variant in EXTRA_SCENES.keys():
		_request(str(EXTRA_SCENES[map_id]), str(map_id))


func _request(path: String, map_id: String) -> void:
	if ResourceLoader.load_threaded_request(path) == OK:
		_loading[path] = map_id
	else:
		push_error("GuideAtlas: can't load " + path)


## Call every frame until it returns true.
func poll() -> bool:
	for path: Variant in _loading.keys():
		var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(str(path))
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		var map_id: String = str(_loading[path])
		_loading.erase(path)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			_read(ResourceLoader.load_threaded_get(str(path)) as PackedScene, map_id)
	return is_ready()


func is_ready() -> bool:
	return _loading.is_empty()


## Notes every npc_id and door target in a scene, without building it.
func _read(scene: PackedScene, map_id: String) -> void:
	if scene == null:
		return
	var state: SceneState = scene.get_state()
	for node: int in state.get_node_count():
		for prop: int in state.get_node_property_count(node):
			var key: StringName = state.get_node_property_name(node, prop)
			var value: String = str(state.get_node_property_value(node, prop))
			if key == &"npc_id":
				_add(_homes, value, map_id)
			elif key == &"target_map":
				_add(_links, map_id, value)


static func _add(table: Dictionary, key: String, value: String) -> void:
	if key.is_empty() or value.is_empty():
		return
	if not table.has(key):
		table[key] = []
	if not value in table[key]:
		(table[key] as Array).append(value)


## Where this person (or readable thing) is: a map id, or "".
## People a story places somewhere (backbone "visitors") count too.
func map_of(npc_id: String) -> String:
	var visit: Variant = DataStore.get_visitors().get(npc_id)
	if visit is Dictionary:
		return str(visit.get("map", ""))
	var maps: Array = _homes.get(npc_id, [])
	return str(maps[0]) if not maps.is_empty() else ""


## The next map on the shortest walk from one map to another, or "".
func next_map(from: String, to: String) -> String:
	if from == to:
		return ""
	var came_from: Dictionary = {from: ""}
	var queue: Array[String] = [from]
	while not queue.is_empty():
		var here: String = queue.pop_front()
		for next: Variant in _links.get(here, []):
			if came_from.has(next):
				continue
			came_from[next] = here
			if str(next) == to:
				return _first_step(came_from, from, to)
			queue.append(str(next))
	return ""


static func _first_step(came_from: Dictionary, from: String, to: String) -> String:
	var step: String = to
	while str(came_from[step]) != from:
		step = str(came_from[step])
	return step
