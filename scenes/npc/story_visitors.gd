# res://scenes/npc/story_visitors.gd
class_name StoryVisitors
extends Node
## People a story puts somewhere for a while, like the army's recruiting
## sergeant in the Forum. backbone "visitors" (or an extra file):
##   "npc_id": {"map", "spot", "offset": [x, y], "texture",
##              "item" (only for this item), "needs" (a flag), "until" (a flag)}
## Main calls set_map() each time a map loads. Street hustlers (hustles.json)
## come this way too, with a gold coin over their heads.

const NPC_SCENE: PackedScene = preload("res://scenes/npc/npc.tscn")
const TEXTURE_PATH: String = "res://assets/sprites/npc/%s.png"


func set_map(map: Node, map_id: String) -> void:
	if not map.has_method("get_spot") or not map.has_method("get_entities"):
		return
	var visitors: Dictionary = DataStore.get_visitors()
	for npc_id: Variant in visitors.keys():
		var visit: Variant = visitors[npc_id]
		if visit is Dictionary and str(visit.get("map", "")) == map_id and _is_due(visit):
			_place(map, str(npc_id), visit)


func _is_due(visit: Dictionary) -> bool:
	var item: String = str(visit.get("item", ""))
	var needs: String = str(visit.get("needs", ""))
	var until: String = str(visit.get("until", ""))
	if not item.is_empty() and item != GameState.item_id:
		return false
	if not needs.is_empty() and not GameState.flags.has(needs):
		return false
	return until.is_empty() or not GameState.flags.has(until)


func _place(map: Node, npc_id: String, visit: Dictionary) -> void:
	var spot: Vector2 = map.get_spot(str(visit.get("spot", "")))
	var texture_path: String = TEXTURE_PATH % str(visit.get("texture", npc_id))
	if spot == Vector2.ZERO or not ResourceLoader.exists(texture_path):
		push_error("StoryVisitors: can't place " + npc_id)
		return
	var offset: Variant = visit.get("offset", [0, 0])
	var npc: Npc = NPC_SCENE.instantiate()
	npc.npc_id = npc_id
	npc.texture = load(texture_path)
	npc.name = npc_id.to_pascal_case()
	if offset is Array and (offset as Array).size() == 2:
		npc.position = spot + Vector2(float(offset[0]), float(offset[1]))
	else:
		npc.position = spot
	map.get_entities().add_child(npc)
	if Hustles.is_hustler(npc_id):
		npc.add_child(HustleSign.new())
