# res://scripts/item_patch_validator.gd
class_name ItemPatchValidator
extends RefCounted
## Checks an item patch by hand, with the same rules as
## data/item_patch_schema.json plus the extra rules in ai-guide part 5.
## Returns a list of problems. Empty means the patch is fine.

const SPEAKERS: Array[String] = ["stranger", "crispus", "hermeros", "asellina", "scaurus", "player", "narrator"]
const MOODS: Array[String] = ["neutral", "amused", "alarmed"]
const TARGETS: Array[String] = ["hermeros", "asellina", "scaurus"]
const ACTIONS: Array[String] = ["show", "give", "use"]
const ICONS: Array[String] = ["smartphone", "pocket_knife", "bible", "ibuprofen", "custom"]
const TAGS: Array[String] = ["glows", "sharp", "book", "medicine", "metal", "tool", "food",
	"noisy", "clothing", "religious", "fragile", "weird"]
const MAX_LINE: int = 110


static func validate(patch: Dictionary) -> PackedStringArray:
	var errors: PackedStringArray = []
	_check_keys(patch, ["schema_version", "source", "item", "reactions", "quest_override", "ending"], "patch", errors)
	if int(patch.get("schema_version", 0)) != 1:
		errors.append("schema_version must be 1")
	if not str(patch.get("source", "")) in ["preset", "llm"]:
		errors.append("source must be preset or llm")
	_check_item(_dict(patch, "item"), errors)
	_check_reactions(_dict(patch, "reactions"), errors)
	_check_quest(_dict(patch, "quest_override"), errors)
	_check_ending(_dict(patch, "ending"), errors)
	if errors.is_empty():
		_check_narrator_count(patch, errors)
	return errors


static func _check_item(item: Dictionary, errors: PackedStringArray) -> void:
	_check_keys(item, ["id", "display_name", "description", "icon_id", "tags"], "item", errors)
	var regex: RegEx = RegEx.create_from_string("^[a-z][a-z0-9_]{2,31}$")
	if regex.search(str(item.get("id", ""))) == null:
		errors.append("item.id is not snake_case")
	_check_text(item.get("display_name"), 24, "item.display_name", errors)
	_check_text(item.get("description"), 90, "item.description", errors)
	if not str(item.get("icon_id", "")) in ICONS:
		errors.append("item.icon_id is not allowed")
	var tags: Variant = item.get("tags")
	if not tags is Array or (tags as Array).is_empty() or (tags as Array).size() > 3:
		errors.append("item.tags needs 1-3 tags")
		return
	for tag: Variant in tags:
		if not str(tag) in TAGS or (tags as Array).count(tag) > 1:
			errors.append("item.tags has a bad tag: %s" % str(tag))


static func _check_reactions(reactions: Dictionary, errors: PackedStringArray) -> void:
	_check_keys(reactions, ["stranger_reply", "merchant_first_sight", "merchant_waiting"], "reactions", errors)
	_check_lines(reactions.get("stranger_reply"), 1, 2, ["stranger", "player"], "stranger_reply", errors)
	_check_lines(reactions.get("merchant_first_sight"), 4, 8, ["crispus", "player", "narrator"], "merchant_first_sight", errors)
	_check_lines(reactions.get("merchant_waiting"), 1, 2, ["crispus", "player", "narrator"], "merchant_waiting", errors)


static func _check_quest(quest: Dictionary, errors: PackedStringArray) -> void:
	_check_keys(quest, ["quest_id", "title", "target_npc_id", "item_action", "objective_go",
		"objective_return", "target_scene", "merchant_return"], "quest_override", errors)
	if str(quest.get("quest_id", "")) != "rent_day":
		errors.append("quest_id must be rent_day")
	_check_text(quest.get("title"), 32, "quest.title", errors)
	_check_text(quest.get("objective_go"), 60, "quest.objective_go", errors)
	_check_text(quest.get("objective_return"), 60, "quest.objective_return", errors)
	var target: String = str(quest.get("target_npc_id", ""))
	if not target in TARGETS:
		errors.append("target_npc_id is not allowed")
	if not str(quest.get("item_action", "")) in ACTIONS:
		errors.append("item_action is not allowed")
	_check_lines(quest.get("target_scene"), 4, 8, [target, "player", "narrator"], "target_scene", errors)
	_check_lines(quest.get("merchant_return"), 3, 6, ["crispus", "player", "narrator"], "merchant_return", errors)


static func _check_ending(ending: Dictionary, errors: PackedStringArray) -> void:
	_check_keys(ending, ["billing", "lines"], "ending", errors)
	_check_text(ending.get("billing"), 40, "ending.billing", errors)
	_check_lines(ending.get("lines"), 2, 4, ["crispus", "player", "narrator"], "ending.lines", errors)


## Lines: count limits, allowed speakers, moods, text length, no brackets.
static func _check_lines(value: Variant, low: int, high: int, allowed: Array, where: String, errors: PackedStringArray) -> void:
	if not value is Array or (value as Array).size() < low or (value as Array).size() > high:
		errors.append("%s needs %d-%d lines" % [where, low, high])
		return
	for line: Variant in value:
		if not line is Dictionary:
			errors.append("%s has a line that is not an object" % where)
			continue
		_check_keys(line, ["speaker", "mood", "text"], where, errors)
		var speaker: String = str(line.get("speaker", ""))
		var mood: String = str(line.get("mood", ""))
		if not speaker in SPEAKERS or not speaker in allowed:
			errors.append("%s: %s may not speak here" % [where, speaker])
		if not mood in MOODS:
			errors.append("%s: bad mood %s" % [where, mood])
		if speaker in ["player", "narrator"] and mood != "neutral":
			errors.append("%s: %s must be neutral" % [where, speaker])
		_check_text(line.get("text"), MAX_LINE, where, errors)


static func _check_narrator_count(patch: Dictionary, errors: PackedStringArray) -> void:
	var count: int = JSON.stringify(patch).count("\"speaker\":\"narrator\"")
	if count > 1:
		errors.append("only one narrator line is allowed")


static func _check_text(value: Variant, max_length: int, where: String, errors: PackedStringArray) -> void:
	if not value is String or (value as String).is_empty() or (value as String).length() > max_length:
		errors.append("%s must be 1-%d letters" % [where, max_length])
	elif "[" in value or "]" in value:
		errors.append("%s may not contain [ or ]" % where)


## Every required key is present and no other key is.
static func _check_keys(dict: Dictionary, required: Array, where: String, errors: PackedStringArray) -> void:
	for key: String in required:
		if not dict.has(key):
			errors.append("%s is missing %s" % [where, key])
	for key: Variant in dict.keys():
		if not str(key) in required:
			errors.append("%s has an unknown key %s" % [where, str(key)])


static func _dict(source: Dictionary, key: String) -> Dictionary:
	var value: Variant = source.get(key)
	return value if value is Dictionary else {}
