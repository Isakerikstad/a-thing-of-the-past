# res://scripts/json_file.gd
class_name JsonFile
extends RefCounted
## Small JSON reader for the opening scenes. Move into DataStore once it exists.

const FALLBACK_ITEM_ID: String = "pocket_knife"


static func read_dict(path: String) -> Dictionary:
	var text: String = FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("Could not read %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	push_error("Not a JSON object: %s" % path)
	return {}


## Loads data/items/<id>.json. A broken file falls back to the pocket knife.
static func read_item(item_id: String) -> Dictionary:
	var patch: Dictionary = read_dict("res://data/items/%s.json" % item_id)
	if patch.get("item") is Dictionary and patch.get("reactions") is Dictionary:
		return patch
	push_error("Broken item file %s, using %s" % [item_id, FALLBACK_ITEM_ID])
	return read_dict("res://data/items/%s.json" % FALLBACK_ITEM_ID)
