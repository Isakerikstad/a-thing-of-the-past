# res://scripts/debug_jump.gd
class_name DebugJump
extends RefCounted
## What the testing menu (F1) can jump to: every map and its spots, who
## stands where, the story steps, and the start states in data/debug.json.
## Main owns one. It looks inside the map scenes once, the first time.

const DATA_PATH: String = "res://data/debug.json"
const OPENING_PATH: String = "res://data/opening.json"
const STREET_PEOPLE_PATH: String = "res://scenes/npc/street_people.tscn"
const STREET_MAP_ID: String = "onion_street"

var _map_paths: Dictionary = {}
## map id -> spot names; map id -> npc ids; npc id -> map id.
var _spots: Dictionary = {}
var _people: Dictionary = {}
var _home_of: Dictionary = {}
var _scanned: bool = false
var _data: Dictionary = {}


func _init(map_paths: Dictionary) -> void:
	_map_paths = map_paths


func maps() -> Array:
	return _map_paths.keys()


func spots(map_id: String) -> Array:
	_scan()
	return _spots.get(map_id, [])


func people(map_id: String) -> Array:
	_scan()
	return _people.get(map_id, [])


## The map this person (or readable wall) is on, or "".
func map_of(npc_id: String) -> String:
	_scan()
	return str(_home_of.get(npc_id, ""))


func presets() -> Array:
	return _list("presets")


func tweaks() -> Array:
	return _list("tweaks")


## Mini-games, then one row per "Talk them round" talk (debug.json "games").
func games() -> Array:
	var all: Array = _list("games").duplicate()
	var label: String = str(ui().get("talk_round", "%s"))
	for talk_id: Variant in DataStore.get_sway_talks().keys():
		var talk: Dictionary = DataStore.get_sway(str(talk_id))
		var who: String = DataStore.get_speaker_name(str(talk.get("npc", "")))
		all.append({"label": label % [who, str(talk.get("title", ""))], "game": "sway", "sway": str(talk_id), "asses": 12})
	return all


func ui() -> Dictionary:
	var words: Variant = _load().get("ui", {})
	return words if words is Dictionary else {}


func items() -> Array:
	return _list("item_ids")


func _load() -> Dictionary:
	if _data.is_empty():
		_data = DataStore.read_json(DATA_PATH)
		_data["item_ids"] = DataStore.read_json(OPENING_PATH).get("item_ids", [])
	return _data


func _list(key: String) -> Array:
	var list: Variant = _load().get(key, [])
	return list if list is Array else []


func stories() -> Array:
	return DataStore.get_stories().keys()


## "3. talk Felix" for each step, then "done" (the story finished).
func story_steps(story_id: String) -> Array[String]:
	var labels: Array[String] = []
	var steps: Variant = DataStore.get_story(story_id).get("steps", [])
	for step: Variant in (steps if steps is Array else []):
		var each: Dictionary = step if step is Dictionary else {}
		var talk: String = str(each.get("talk", ""))
		var label: String = "talk to " + DataStore.get_speaker_name(talk) if not talk.is_empty() else "walk into " + DataStore.get_place_name(str(each.get("enter", "")))
		labels.append("%d. %s" % [labels.size() + 1, label])
	labels.append("%d. (story finished)" % (labels.size() + 1))
	return labels


## Where to stand for a story step: {"map", "npc"}. Empty if anywhere will do.
func story_target(story_id: String, step: int) -> Dictionary:
	var steps: Variant = DataStore.get_story(story_id).get("steps", [])
	if not steps is Array or step >= (steps as Array).size() or not steps[step] is Dictionary:
		return {}
	var each: Dictionary = steps[step]
	if each.has("enter"):
		return {"map": str(each["enter"]), "npc": ""}
	var npc_id: String = str(each.get("talk", ""))
	return {"map": map_of(npc_id), "npc": npc_id}


## A new game set up as the preset says. Returns where to go:
## {"map", "spot", "npc", "then", "arrival"} (Main does the going).
func apply_preset(preset: Dictionary) -> Dictionary:
	_new_game(str(preset.get("item", "")))
	var rent: String = str(preset.get("rent", ""))
	if rent == "done":
		QuestLog.skip_rent_quest()
	if preset.has("home"):
		QuestLog.skip_to_home_quest(str(preset["home"]))
	if preset.has("politics"):
		QuestLog.skip_to_politics(int(preset["politics"]))
	var target: Dictionary = {"map": "", "spot": "", "npc": ""}
	if preset.has("story"):
		target = apply_story(str(preset["story"]), int(preset.get("step", 0)), false)
	if preset.has("map"):
		target = {"map": str(preset["map"]), "spot": str(preset.get("spot", "")), "npc": ""}
	target["then"] = str(preset.get("then", ""))
	target["arrival"] = rent == "start"
	return target


## A new game (unless fresh is false) with this story ready at this step.
## Returns where its person or place is: {"map", "spot", "npc"}.
func apply_story(story_id: String, step: int, fresh: bool = true) -> Dictionary:
	var story: Dictionary = DataStore.get_story(story_id)
	if fresh:
		_new_game(str(story.get("item", "")))
	elif story.has("item"):
		GameState.item_id = str(story["item"])
	if story.get("after_quest", false) and not QuestLog.is_complete():
		QuestLog.skip_rent_quest()
	QuestLog.stories.skip_to(story_id, step)
	var target: Dictionary = story_target(story_id, step)
	target["spot"] = ""
	return target


## Forgets the game so far. Keeps the item you have (or takes the one given).
func _new_game(item_id: String) -> void:
	var keep: String = item_id if not item_id.is_empty() else GameState.item_id
	QuestLog.reset()
	GameState.item_id = keep if not keep.is_empty() else DataStore.FALLBACK_ITEM_ID


func _scan() -> void:
	if _scanned:
		return
	_scanned = true
	for map_id: Variant in _map_paths.keys():
		var scene: PackedScene = load(str(_map_paths[map_id])) as PackedScene
		if scene == null:
			continue
		var map: Node = scene.instantiate()
		var spot_holder: Node = map.get_node_or_null("Spots")
		var names: Array = []
		if spot_holder != null:
			for spot: Node in spot_holder.get_children():
				names.append(str(spot.name))
		_spots[map_id] = names
		_collect_people(map, str(map_id))
		map.free()
	var street: PackedScene = load(STREET_PEOPLE_PATH) as PackedScene
	if street != null:
		var people_node: Node = street.instantiate()
		_collect_people(people_node, STREET_MAP_ID)
		people_node.free()
	var visitors: Dictionary = DataStore.get_visitors()
	for npc_id: Variant in visitors.keys():
		if visitors[npc_id] is Dictionary:
			_add_person(str(npc_id), str((visitors[npc_id] as Dictionary).get("map", "")))


func _collect_people(node: Node, map_id: String) -> void:
	var npc_id: Variant = node.get("npc_id")
	if npc_id is String and not (npc_id as String).is_empty():
		_add_person(npc_id, map_id)
	for child: Node in node.get_children():
		_collect_people(child, map_id)


func _add_person(npc_id: String, map_id: String) -> void:
	if map_id.is_empty():
		return
	var list: Array = _people.get(map_id, [])
	if not npc_id in list:
		list.append(npc_id)
	_people[map_id] = list
	if not _home_of.has(npc_id):
		_home_of[npc_id] = map_id
