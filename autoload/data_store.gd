# res://autoload/data_store.gd
extends Node
## The only reader of data/. Serves dialogue lines and barks.

const BACKBONE_PATH: String = "res://data/dialogue/backbone.json"
const ITEMS_DIR: String = "res://data/items/"

var _backbone: Dictionary = {}
var _talk_counts: Dictionary = {}


func _ready() -> void:
	_backbone = _load_json(BACKBONE_PATH)


## Lines for one talk with an NPC. Each talk moves to the next chat.
func get_npc_talk(npc_id: String) -> Array:
	var chats: Array = _section("npc_chat").get(npc_id, [])
	var count: int = int(_talk_counts.get(npc_id, 0))
	_talk_counts[npc_id] = count + 1
	if count == 0 and _section("npc_default").has(npc_id):
		return [_section("npc_default")[npc_id]]
	if chats.is_empty():
		return [_fallback_line(npc_id)]
	return chats[count % chats.size()]


func get_speaker_name(speaker: String) -> String:
	return str(_section("speakers").get(speaker, speaker.capitalize()))


## A passer-by's mutter: about your item half the time, else street talk.
func get_bark() -> String:
	var street: Array = _backbone.get("street_barks", [])
	if not street.is_empty() and randf() < 0.5:
		return str(street.pick_random())
	var barks: Dictionary = _section("barks_by_tag")
	return str(barks.get(_item_first_tag(), barks.get("default", "")))


func _item_first_tag() -> String:
	if GameState.item_id.is_empty():
		return "default"
	var item: Dictionary = _load_json(ITEMS_DIR + GameState.item_id + ".json")
	var tags: Array = item.get("item", {}).get("tags", [])
	return "default" if tags.is_empty() else str(tags[0])


func _section(key: String) -> Dictionary:
	var value: Variant = _backbone.get(key, {})
	return value if value is Dictionary else {}


func _fallback_line(npc_id: String) -> Dictionary:
	return {"speaker": npc_id, "mood": "neutral", "text": "..."}


func _load_json(path: String) -> Dictionary:
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	push_error("DataStore: could not read " + path)
	return {}
