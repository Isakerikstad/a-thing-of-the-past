# res://scripts/journal_book.gd
class_name JournalBook
extends RefCounted
## What the journal counts: walls read, places seen, people met, and feats
## (pots, knucklebones, clapping, thieves). Ranks go up as you find more.
## The text lives in data/dialogue/fun.json "journal".

const FIND_COLOR: Color = Color("#8FBCC4")
const RANK_COLOR: Color = Color("#EBC873")
## Finds needed for each rank (ranks in fun.json, same order).
const RANK_STEPS: Array[int] = [0, 6, 16, 30, 48]


## Notes a find. Floats "Journal: Walls read 3 of 42" the first time.
static func note(kind: String, id: String) -> void:
	var rank_before: int = rank_index()
	if not GameState.mark_seen(kind, id):
		return
	var text: String = DataStore.get_fun("journal").get("toast", "%s") % count_line(kind)
	Events.toast_requested.emit(text, FIND_COLOR)
	if rank_index() > rank_before:
		var rank_text: String = str(DataStore.get_fun("journal").get("new_rank", "%s"))
		Events.toast_requested.emit(rank_text % rank_name(), RANK_COLOR)


## "Walls read: 3 of 42" for "read", "places" or "people".
static func count_line(kind: String) -> String:
	var keys: Dictionary = {"read": "walls", "places": "places", "people": "people_met"}
	var totals: Dictionary = {
		"read": DataStore.count_readables(),
		"places": DataStore.count_places(),
		"people": DataStore.count_people(),
	}
	var found: int = (GameState.seen.get(kind, {}) as Dictionary).size()
	return str(DataStore.get_fun("journal").get(keys.get(kind, ""), "%d / %d")) % [found, int(totals.get(kind, 0))]


static func total_found() -> int:
	var found: int = 0
	for kind: Variant in GameState.seen.keys():
		found += (GameState.seen[kind] as Dictionary).size()
	return found + GameState.get_stat("pots_dodged") + GameState.get_stat("thieves_caught") * 3


static func rank_index() -> int:
	var index: int = 0
	for i: int in RANK_STEPS.size():
		if total_found() >= RANK_STEPS[i]:
			index = i
	return index


static func rank_name() -> String:
	if QuestLog.politics.is_senator():
		return str(DataStore.get_politics_section("ui").get("journal_rank", ""))
	var ranks: Variant = DataStore.get_fun("journal").get("ranks", [])
	if not ranks is Array or ranks.is_empty():
		return ""
	return str(ranks[mini(rank_index(), ranks.size() - 1)])
