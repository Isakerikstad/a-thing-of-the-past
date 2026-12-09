# res://autoload/data_store.gd
extends Node
## The only reader of data/. Loads and checks the JSON, serves dialogue
## lines, barks, item patches and relationships (trust, favours). A broken
## file never crashes the game.

const BACKBONE_PATH: String = "res://data/dialogue/backbone.json"
const HOMES_PATH: String = "res://data/dialogue/homes.json"
const STORIES_PATH: String = "res://data/dialogue/stories.json"
const RELATIONSHIPS_PATH: String = "res://data/dialogue/relationships.json"
const MAX_CHOICES: int = 4
const MAX_CHOICE_LETTERS: int = 40
const FUN_PATH: String = "res://data/dialogue/fun.json"
const BANTER_PATH: String = "res://data/dialogue/banter.json"
## The knife robber, the knife fight and the sick ward. Its "backbone" part
## (speakers, people, walls, places) joins backbone.json when loaded.
const ROBBERY_PATH: String = "res://data/dialogue/robbery.json"
## Extra files with their own story lines (the army's, the bakery's). Each one's
## "backbone", "fun" and "stories" parts are added the same way as banter.
const EXTRA_PATHS: Array[String] = [
	"res://data/dialogue/military.json", "res://data/dialogue/bakery.json",
	"res://data/dialogue/talks.json", BATTLES_PATH,
	"res://data/dialogue/missions.json", "res://data/dialogue/hustles.json",
]
## Kinds of answer in "Talk them round" (talks.json "sway").
const SWAY_KINDS: Array[String] = ["future", "filth", "flattery", "bribe"]
## Squad battles: fighters, battles, ambushes, the words in a fight. Its
## "backbone" and "stories" parts are added like the other extra files.
const BATTLES_PATH: String = "res://data/dialogue/battles.json"
const POLITICS_PATH: String = "res://data/dialogue/politics.json"
## Sections of politics.json that add to the ones in backbone.json.
const POLITICS_MERGED: Array[String] = ["speakers", "npc_default", "overheard", "readables", "places"]
## Speakers you can't meet (the journal doesn't count them as people).
const NOT_PEOPLE: Array[String] = ["player", "narrator", "stranger", "crowd", "herald"]
const DEBATE_KINDS: Array[String] = ["future", "filth", "flattery"]
## Once you are known, passers-by talk about you this often.
const FAME_BARK_CHANCE: float = 0.35
## Brawls, the cell, the court and the sponsor. Its people, places and the
## trial story are added to backbone.json's and stories.json's at load.
const JUSTICE_PATH: String = "res://data/dialogue/justice.json"
const ITEMS_DIR: String = "res://data/items/"
const FALLBACK_ITEM_ID: String = "pocket_knife"
const MOODS: Array[String] = ["neutral", "amused", "alarmed"]
## Once Rome talks about your buns, passers-by mutter about them too.
const BUN_FAME_FLAG: String = "buns_talk"
const BUN_BARK_CHANCE: float = 0.3

var _backbone: Dictionary = {}
var _homes: Dictionary = {}
var _relations: Dictionary = {}
var _fun: Dictionary = {}
var _robbery: Dictionary = {}
var _stories: Dictionary = {}
var _politics: Dictionary = {}
var _justice: Dictionary = {}
var _battles: Dictionary = {}
var _patches: Dictionary = {}
var _talk_counts: Dictionary = {}
var _heard: Dictionary = {}
var _new_chat_asses: int = 0


func _ready() -> void:
	var banter: Dictionary = read_json(BANTER_PATH)
	var extras: Array[Dictionary] = []
	for path: String in EXTRA_PATHS:
		extras.append(read_json(path))
	_battles = extras[EXTRA_PATHS.find(BATTLES_PATH)]
	_backbone = read_json(BACKBONE_PATH)
	add_banter(_backbone, banter.get("backbone", {}))
	_robbery = read_json(ROBBERY_PATH)
	add_banter(_backbone, _robbery.get("backbone", {}))
	_add_extras(extras, "backbone", _backbone)
	_politics = read_json(POLITICS_PATH)
	_merge_politics()
	for problem: String in check_backbone():
		push_error("backbone.json: " + problem)
	_homes = read_json(HOMES_PATH)
	for problem: String in check_homes():
		push_error("homes.json: " + problem)
	_relations = read_json(RELATIONSHIPS_PATH)
	add_banter(_relations, banter.get("relationships", {}))
	for problem: String in check_relationships():
		push_error("relationships.json: " + problem)
	_fun = read_json(FUN_PATH)
	add_banter(_fun, banter.get("fun", {}))
	_add_extras(extras, "fun", _fun)
	for problem: String in check_fun():
		push_error("fun.json: " + problem)
	for problem: String in check_sway():
		push_error("talks.json: " + problem)
	_stories = read_json(STORIES_PATH)
	_add_extras(extras, "stories", _stories)
	_justice = read_json(JUSTICE_PATH)
	_merge_justice()
	for problem: String in check_stories():
		push_error("stories.json: " + problem)
	for problem: String in check_robbery():
		push_error("robbery.json: " + problem)
	for problem: String in check_politics():
		push_error("politics.json: " + problem)
	for problem: String in check_justice():
		push_error("justice.json: " + problem)
	for problem: String in check_battles():
		push_error("battles.json: " + problem)


## Adds one part ("backbone", "fun" or "stories") of each extra file.
func _add_extras(extras: Array[Dictionary], part: String, into: Dictionary) -> void:
	for extra: Dictionary in extras:
		add_banter(into, extra.get(part, {}))


## Reads one JSON object. Returns {} (and reports it) if it is broken.
func read_json(path: String) -> Dictionary:
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text) if not text.is_empty() else null
	if parsed is Dictionary:
		return parsed
	push_error("DataStore: could not read " + path)
	return {}


## Adds the joke bank (banter.json) to a loaded file: lists get longer
## (new and old take turns, new first), new people are added, a single line
## becomes a list. Nothing is replaced.
func add_banter(into: Dictionary, extra: Variant) -> void:
	if not extra is Dictionary:
		return
	for key: Variant in extra.keys():
		var more: Variant = extra[key]
		var have: Variant = into.get(key)
		if have == null:
			into[key] = more
		elif have is Dictionary and more is Dictionary:
			add_banter(have, more)
		elif have is Array and more is Array:
			into[key] = _take_turns(more, have)
		elif have is String and more is Array:
			into[key] = _take_turns(more, [have])


## One from a, one from b, until both run out.
func _take_turns(a: Array, b: Array) -> Array:
	var mixed: Array = []
	for index: int in maxi(a.size(), b.size()):
		if index < a.size():
			mixed.append(a[index])
		if index < b.size():
			mixed.append(b[index])
	return mixed


## Every line in backbone.json has a known speaker, a mood and clean text.
func check_backbone() -> PackedStringArray:
	var problems: PackedStringArray = []
	if _backbone.is_empty():
		problems.append("missing or broken")
	for key: String in _backbone.keys():
		_check_lines_in(_backbone[key], key, problems)
	return problems


## Every home quest step talks to someone or enters a place, and has lines.
func check_homes() -> PackedStringArray:
	var problems: PackedStringArray = []
	_check_lines_in(_homes, "homes", problems)
	for step: Variant in get_home_steps():
		var ok: bool = step is Dictionary and (step.has("talk") or step.has("enter"))
		if not ok or not step.get("lines") is Array or step["lines"].is_empty():
			problems.append("a step needs talk or enter, and lines")
		elif not _homes.get("quests", {}).has(str(step.get("quest", ""))):
			problems.append("unknown quest " + str(step.get("quest", "")))
	return problems


## Every story has a title and steps; a step talks or enters, and has lines.
## A beating names a map to wake up in.
func check_stories() -> PackedStringArray:
	var problems: PackedStringArray = []
	_check_lines_in(_stories, "stories", problems)
	for story_id: Variant in get_stories().keys():
		var steps: Variant = get_story(str(story_id)).get("steps", [])
		if not steps is Array or steps.is_empty():
			problems.append("%s: no steps" % story_id)
			continue
		for step: Variant in steps:
			var ok: bool = step is Dictionary and (step.has("talk") or step.has("enter"))
			if not ok or not step.get("lines") is Array or step["lines"].is_empty():
				problems.append("%s: a step needs talk or enter, and lines" % story_id)
			elif step.get("beaten") is Dictionary and not _section("places").has(str(step["beaten"].get("map", ""))):
				problems.append("%s: beaten in an unknown map" % story_id)
			elif step.get("night") is Dictionary and not _section("places").has(str(step["night"].get("map", ""))):
				problems.append("%s: night in an unknown map" % story_id)
			elif step.get("moved") is Dictionary and not _section("places").has(str(step["moved"].get("map", ""))):
				problems.append("%s: moved to an unknown map" % story_id)
	return problems


## politics.json brings its own people, walls and places (the Senate
## House). They join backbone.json's lists, so the rest of the game finds them.
func _merge_politics() -> void:
	for key: String in POLITICS_MERGED:
		var extra: Variant = _politics.get(key, {})
		if not extra is Dictionary:
			continue
		var section: Dictionary = _section(key)
		section.merge(extra)
		_backbone[key] = section


## Every line is clean; every rise and chain step talks or enters and has
## lines; every debate jab names a kind of answer that beats it.
func check_politics() -> PackedStringArray:
	var problems: PackedStringArray = []
	if _politics.is_empty():
		problems.append("missing or broken")
	_check_lines_in(_politics, "politics", problems)
	var steps: Array = (get_politics("rise") as Array).duplicate() if get_politics("rise") is Array else []
	for chain_id: Variant in get_politics_section("chains").keys():
		var chain_steps: Variant = get_politics_chain(str(chain_id)).get("steps", [])
		steps.append_array(chain_steps if chain_steps is Array else [])
	for step: Variant in steps:
		var ok: bool = step is Dictionary and (step.has("talk") or step.has("enter"))
		if not ok or not step.get("lines") is Array or step["lines"].is_empty():
			problems.append("a step needs talk or enter, and lines")
		elif step.has("debate") and get_debate(str(step["debate"])).is_empty():
			problems.append("unknown debate " + str(step["debate"]))
	for debate_id: Variant in get_politics_section("debates").keys():
		for jab: Variant in get_debate(str(debate_id)).get("jabs", []):
			if not jab is Dictionary or not str(jab.get("weak", "")) in DEBATE_KINDS or not str(jab.get("strong", "")) in DEBATE_KINDS:
				problems.append("debate %s: a jab needs weak and strong kinds" % debate_id)
	for key: String in ["prophecies", "speeches"]:
		for id: Variant in get_politics_section(key).keys():
			var choice: String = str(get_politics_section(key)[id].get("choice", "")) if get_politics_section(key)[id] is Dictionary else ""
			if choice.is_empty() or choice.length() > MAX_CHOICE_LETTERS:
				problems.append("%s %s: bad choice text" % [key, id])
	return problems


## Anything from politics.json by key ("rise", "milestones", ...), or null.
func get_politics(key: String) -> Variant:
	return _politics.get(key)


## A part of politics.json that is a dictionary ("ui", "soapbox", ...), or {}.
func get_politics_section(key: String) -> Dictionary:
	var value: Variant = _politics.get(key, {})
	return value if value is Dictionary else {}


func get_politics_chain(chain_id: String) -> Dictionary:
	var chain: Variant = get_politics_section("chains").get(chain_id, {})
	return chain if chain is Dictionary else {}


func get_prophecy(prophecy_id: String) -> Dictionary:
	var prophecy: Variant = get_politics_section("prophecies").get(prophecy_id, {})
	return prophecy if prophecy is Dictionary else {}


func get_debate(debate_id: String) -> Dictionary:
	var debate: Variant = get_politics_section("debates").get(debate_id, {})
	return debate if debate is Dictionary else {}


## Same line checks as backbone.json, plus every favour can be accepted.
func check_relationships() -> PackedStringArray:
	var problems: PackedStringArray = []
	if _relations.is_empty():
		problems.append("missing or broken")
	for key: String in _relations.keys():
		_check_lines_in(_relations[key], key, problems)
	var favours: Dictionary = _relation_section("favours")
	for giver: String in favours.keys():
		var favour: Dictionary = favours[giver] if favours[giver] is Dictionary else {}
		if not _section("speakers").has(str(favour.get("helper", ""))):
			problems.append("favour %s: unknown helper" % giver)
		if not ("\"favour_%s_go\"" % giver) in JSON.stringify(favour.get("offer", [])):
			problems.append("favour %s: no choice sets favour_%s_go" % [giver, giver])
	return problems


## Mini-games and street events: every line is clean, every offer is a game.
func check_fun() -> PackedStringArray:
	var problems: PackedStringArray = []
	if _fun.is_empty():
		problems.append("missing or broken")
	_check_lines_in(_fun, "fun", problems)
	for npc_id: Variant in get_fun("offers").keys():
		if not "\"game\"" in JSON.stringify(get_fun("offers")[npc_id]):
			problems.append("offer %s: no choice starts a game" % npc_id)
	return problems


## The robber, the fight and the sick ward: every line clean, every
## answer to the robber says what it does.
func check_robbery() -> PackedStringArray:
	var problems: PackedStringArray = []
	for key: String in ["robber", "fight", "hospital"]:
		if get_robbery(key).is_empty():
			problems.append("missing " + key)
	_check_lines_in(_robbery, "robbery", problems)
	for choice: Variant in get_robbery("robber").get("answers", {}).get("choices", []):
		if not str(choice.get("robber", "")) in ["pay", "fight", "run"]:
			problems.append("robber choice without pay, fight or run")
	return problems


## One part of robbery.json ("robber", "fight", "hospital").
func get_robbery(key: String) -> Dictionary:
	var value: Variant = _robbery.get(key, {})
	return value if value is Dictionary else {}


## A string from robbery.json: one at random if it is a list.
func robbery_text(key: String, entry: String) -> String:
	var value: Variant = get_robbery(key).get(entry, "")
	if value is Array:
		return str(value.pick_random()) if not value.is_empty() else ""
	return str(value)


## Lines to play from robbery.json, one set picked at random if it is a list of lists.
func robbery_lines(key: String, entry: String) -> Array:
	var lines: Variant = get_robbery(key).get(entry, [])
	if lines is Array and not lines.is_empty() and lines[0] is Array:
		return (lines.pick_random() as Array).duplicate()
	return (lines as Array).duplicate() if lines is Array else []


## Adds justice.json's people, places and walls to the backbone (never over
## one already there), and its stories to the side stories.
func _merge_justice() -> void:
	var extra: Variant = _justice.get("backbone_extra", {})
	if extra is Dictionary:
		for section: Variant in extra.keys():
			var into: Variant = _backbone.get(section, {})
			if into is Dictionary and extra[section] is Dictionary:
				for key: Variant in extra[section].keys():
					if not into.has(key):
						into[key] = extra[section][key]
				_backbone[section] = into
	var stories: Variant = _justice.get("stories", {})
	var all: Variant = _stories.get("stories", {})
	if stories is Dictionary and all is Dictionary:
		for story_id: Variant in stories.keys():
			if not all.has(story_id):
				all[story_id] = stories[story_id]
		_stories["stories"] = all


## Every quarrel ends in a choice that starts a brawl; every fighter is known.
func check_justice() -> PackedStringArray:
	var problems: PackedStringArray = []
	if _justice.is_empty():
		problems.append("missing or broken")
	_check_lines_in(_justice.get("quarrels", {}), "quarrels", problems)
	_check_lines_in(_justice.get("backbone_extra", {}), "backbone_extra", problems)
	for npc_id: Variant in get_justice("quarrels").keys():
		if not "\"brawl\"" in JSON.stringify(get_justice("quarrels")[npc_id]):
			problems.append("quarrel %s: no choice starts a brawl" % npc_id)
		if not get_justice("fighters").has(npc_id):
			problems.append("quarrel %s: not in fighters" % npc_id)
	if not get_justice("trial").get("rounds") is Array:
		problems.append("trial: no rounds")
	return problems


## One part of justice.json ("quarrels", "fighters", "brawl", "trial", "repeat").
func get_justice(key: String) -> Dictionary:
	var value: Variant = _justice.get(key, {})
	return value if value is Dictionary else {}


## One battle from battles.json "battles" ({} if there is none).
func get_battle(battle_id: String) -> Dictionary:
	var battle: Variant = get_battle_section("battles").get(battle_id, {})
	return battle if battle is Dictionary else {}


## One part of battles.json ("battles", "fighters", "items", "ui").
func get_battle_section(key: String) -> Dictionary:
	var value: Variant = _battles.get(key, {})
	return value if value is Dictionary else {}


func get_battle_ui() -> Dictionary:
	return get_battle_section("ui")


## A list in battles.json, e.g. "ambushes".
func get_battle_list(key: String) -> Array:
	var value: Variant = _battles.get(key, [])
	return value if value is Array else []


## Every battle has waves of known fighters; every ally is a known fighter.
func check_battles() -> PackedStringArray:
	var problems: PackedStringArray = []
	var fighters: Dictionary = get_battle_section("fighters")
	if _battles.is_empty() or not fighters.has("default"):
		problems.append("missing, broken, or no default fighter")
	for battle_id: Variant in get_battle_section("battles").keys():
		var battle: Dictionary = get_battle(str(battle_id))
		_check_lines_in({"won": battle.get("won", []), "lost": battle.get("lost", [])}, str(battle_id), problems)
		if not battle.get("waves") is Array or (battle["waves"] as Array).is_empty():
			problems.append("%s: no waves" % battle_id)
			continue
		for wave: Variant in battle["waves"]:
			for group: Variant in (wave.get("band", []) if wave is Dictionary else []):
				if not fighters.has(str(group.get("id", ""))):
					problems.append("%s: unknown fighter %s" % [battle_id, group.get("id", "")])
		for ally: Variant in battle.get("allies", []):
			var ally_id: String = str(ally.get("id", "")) if ally is Dictionary else str(ally)
			if not ally_id in ["followers", "friends"] and not fighters.has(ally_id):
				problems.append("%s: unknown ally %s" % [battle_id, ally_id])
	return problems


## One part of fun.json ("pots", "tali", "clap", "thief", "journal", "offers").
func get_fun(key: String) -> Dictionary:
	var value: Variant = _fun.get(key, {})
	return value if value is Dictionary else {}


## Every "Talk them round" talk: a known person, jabs with real kinds, an
## offer whose choice opens it.
func check_sway() -> PackedStringArray:
	var problems: PackedStringArray = []
	var talks: Dictionary = get_sway_talks()
	for talk_id: Variant in talks.keys():
		var talk: Dictionary = get_sway(str(talk_id))
		if not _section("speakers").has(str(talk.get("npc", ""))):
			problems.append("sway %s: unknown npc" % talk_id)
		if not _opens_sway(talk.get("offer", []), str(talk_id)):
			problems.append("sway %s: no offer choice opens it" % talk_id)
		var jabs: Variant = talk.get("jabs", [])
		if not jabs is Array or (jabs as Array).size() < int(talk.get("rounds", 4)):
			problems.append("sway %s: fewer jabs than rounds" % talk_id)
			continue
		for jab: Variant in jabs:
			if not jab is Dictionary or not str(jab.get("weak", "")) in SWAY_KINDS or not str(jab.get("strong", "")) in SWAY_KINDS:
				problems.append("sway %s: a jab without weak and strong kinds" % talk_id)
	return problems


## True if a choice somewhere in these lines has "sway": talk_id.
func _opens_sway(value: Variant, talk_id: String) -> bool:
	if value is Dictionary:
		if str(value.get("sway", "")) == talk_id:
			return true
		return _opens_sway(value.values(), talk_id)
	if value is Array:
		for part: Variant in value:
			if _opens_sway(part, talk_id):
				return true
	return false


func get_sway_talks() -> Dictionary:
	var talks: Variant = get_fun("sway").get("talks", {})
	return talks if talks is Dictionary else {}


## One talk ("crispus_lamps") or {}.
func get_sway(talk_id: String) -> Dictionary:
	var talk: Variant = get_sway_talks().get(talk_id, {})
	return talk if talk is Dictionary else {}


func get_sway_ui() -> Dictionary:
	var ui: Variant = get_fun("sway").get("ui", {})
	return ui if ui is Dictionary else {}


## A random string from a list in fun.json, e.g. ("pots", "warnings").
func pick_fun(key: String, list: String) -> String:
	var lines: Variant = get_fun(key).get(list, [])
	return str(lines.pick_random()) if lines is Array and not lines.is_empty() else ""


## Lines to play from fun.json, one picked at random if it is a list of lists.
func fun_lines(key: String, list: String) -> Array:
	var lines: Variant = get_fun(key).get(list, [])
	if lines is Array and not lines.is_empty() and lines[0] is Array:
		return lines.pick_random()
	return lines if lines is Array else []


## How many walls you can read, places you can visit and people you can meet.
func count_readables() -> int:
	return _section("readables").size()


func count_places() -> int:
	return _section("places").size()


func count_people() -> int:
	var people: int = 0
	for speaker: Variant in _section("speakers").keys():
		if not str(speaker) in NOT_PEOPLE:
			people += 1
	return people


func _check_lines_in(value: Variant, where: String, problems: PackedStringArray) -> void:
	if value is Dictionary and value.has("choices"):
		_check_choices(value["choices"], where, problems)
	elif value is Array:
		for part: Variant in value:
			_check_lines_in(part, where, problems)
	elif value is Dictionary and value.has("speaker"):
		var speaker: String = str(value.get("speaker", ""))
		if not _section("speakers").has(speaker):
			problems.append("%s: unknown speaker %s" % [where, speaker])
		if not str(value.get("mood", "")) in MOODS:
			problems.append("%s: bad mood on a %s line" % [where, speaker])
		var text: String = str(value.get("text", ""))
		if text.is_empty() or "[" in text or "]" in text:
			problems.append("%s: bad text on a %s line" % [where, speaker])
	elif value is Dictionary:
		for key: Variant in value.keys():
			_check_lines_in(value[key], "%s.%s" % [where, str(key)], problems)


## 1 to 4 answers, each short, clean and followed by lines.
func _check_choices(choices: Variant, where: String, problems: PackedStringArray) -> void:
	if not choices is Array or choices.is_empty() or choices.size() > MAX_CHOICES:
		problems.append("%s: choices must be a list of 1-%d" % [where, MAX_CHOICES])
		return
	for choice: Variant in choices:
		var text: String = str(choice.get("text", "")) if choice is Dictionary else ""
		if text.is_empty() or text.length() > MAX_CHOICE_LETTERS or "[" in text or "]" in text:
			problems.append("%s: bad choice text \"%s\"" % [where, text])
		elif choice.has("lines"):
			_check_lines_in(choice["lines"], where, problems)


## The checked patch for an item. A broken patch falls back to the pocket knife.
func get_item_patch(item_id: String) -> Dictionary:
	if _patches.has(item_id):
		return _patches[item_id]
	var patch: Dictionary = read_json(ITEMS_DIR + item_id + ".json")
	var problems: PackedStringArray = ItemPatchValidator.validate(patch)
	var item: Dictionary = patch.get("item", {}) if patch.get("item") is Dictionary else {}
	if str(item.get("id", "")) != item_id:
		problems.append("item.id must match the file name")
	if not problems.is_empty():
		push_error("Broken item %s, using %s: %s" % [item_id, FALLBACK_ITEM_ID, ", ".join(problems)])
		if item_id == FALLBACK_ITEM_ID:
			return {}
		return get_item_patch(FALLBACK_ITEM_ID)
	_patches[item_id] = patch
	return patch


## Typed items come later (LLM). For now the text must be a preset id.
func request_patch(item_text: String) -> Dictionary:
	return get_item_patch(item_text.strip_edges().to_lower().replace(" ", "_"))


## The patch of the item the player brought.
func current_patch() -> Dictionary:
	var item_id: String = GameState.item_id if not GameState.item_id.is_empty() else FALLBACK_ITEM_ID
	return get_item_patch(item_id)


## Lines from the current patch, e.g. ("quest_override", "target_scene").
func patch_lines(section: String, key: String) -> Array:
	var part: Variant = current_patch().get(section, {})
	var lines: Variant = part.get(key, []) if part is Dictionary else []
	return lines if lines is Array else []


## A fixed scene from backbone.json, e.g. "cut_03_open".
func get_scene_lines(key: String) -> Array:
	var lines: Variant = _backbone.get(key, [])
	return lines if lines is Array else []


## Lines for one talk with an NPC or a readable wall. First talk plays
## npc_default. Later talks play the first open chat not heard yet, then
## cycle through the open chats.
func get_npc_talk(npc_id: String) -> Array:
	if _section("readables").has(npc_id):
		return [_narrator(str(_section("readables")[npc_id]))]
	var count: int = int(_talk_counts.get(npc_id, 0))
	_talk_counts[npc_id] = count + 1
	if count == 0 and _section("npc_default").has(npc_id):
		return get_default_line(npc_id)
	var open: Array = _open_chat_indexes(npc_id)
	if open.is_empty():
		return get_default_line(npc_id)
	var heard: Array = _heard.get(npc_id, [])
	var pick: int = _first_unheard(npc_id, open, heard)
	if pick < 0:
		pick = int(open[count % open.size()])
	var chat: Variant = _section("npc_chat")[npc_id][pick]
	if not pick in heard:
		heard.append(pick)
		_new_chat_asses = int(chat.get("asses", 0)) if chat is Dictionary else 0
	_heard[npc_id] = heard
	return _play_chat(chat)


## A chat not heard yet, or -1. Chats unlocked by trust go first.
func _first_unheard(npc_id: String, open: Array, heard: Array) -> int:
	var first: int = -1
	for index: Variant in open:
		if index in heard:
			continue
		var chat: Variant = _section("npc_chat")[npc_id][int(index)]
		if chat is Dictionary and chat.has("trust"):
			return int(index)
		if first < 0:
			first = int(index)
	return first


## Asses handed over by the chat just served, the first time only. Then 0.
func take_chat_asses() -> int:
	var asses: int = _new_chat_asses
	_new_chat_asses = 0
	return asses


## True once this person has said their first line to you.
func has_talked(npc_id: String) -> bool:
	return int(_talk_counts.get(npc_id, 0)) > 0


## Forget who said what. Called when a new run starts.
func reset_talks() -> void:
	_talk_counts.clear()
	_heard.clear()


func get_default_line(npc_id: String) -> Array:
	return [_section("npc_default").get(npc_id, _narrator("..."))]


## Short interface text from backbone.json "ui", e.g. "purse".
func get_ui_text(key: String) -> String:
	return str(_section("ui").get(key, ""))


## The home quest steps, in order (see scripts/home_quest.gd).
func get_home_steps() -> Array:
	var steps: Variant = _homes.get("steps", [])
	return steps if steps is Array else []


func get_home_title(quest: String) -> String:
	var titles: Variant = _homes.get("quests", {})
	return str(titles.get(quest, "")) if titles is Dictionary else ""


## What a locked door says, by the map behind it.
func get_locked_lines(map_id: String) -> Array:
	var locked: Variant = _homes.get("locked", {})
	var lines: Variant = locked.get(map_id, []) if locked is Dictionary else []
	if not lines is Array or lines.is_empty():
		lines = get_politics_section("locked").get(map_id, [])
	return lines if lines is Array and not lines.is_empty() else [_narrator("Locked.")]


## All side stories, by id (see scripts/story_quests.gd).
func get_stories() -> Dictionary:
	var stories: Variant = _stories.get("stories", {})
	return stories if stories is Dictionary else {}


func get_story(story_id: String) -> Dictionary:
	var story: Variant = get_stories().get(story_id, {})
	return story if story is Dictionary else {}


## Loose story texts, e.g. "bruises": one line per beating so far.
func get_story_text(key: String) -> Array:
	var text: Variant = _stories.get(key, [])
	return text if text is Array else [str(text)]


## The name of a map, for the card shown when you arrive. "" if none.
func get_place_name(map_id: String) -> String:
	return str(_section("places").get(map_id, ""))


## True for walls you can read (graffiti), which are not people.
func is_readable(npc_id: String) -> bool:
	return _section("readables").has(npc_id)


## Something this person says to nobody in particular, or "".
func get_overheard(npc_id: String) -> String:
	var lines: Variant = _section("overheard").get(npc_id, [])
	return str(lines.pick_random()) if lines is Array and not lines.is_empty() else ""


func get_speaker_name(speaker: String) -> String:
	return str(_section("speakers").get(speaker, speaker.capitalize()))


## A passer-by's mutter: about your item half the time, else street talk.
func get_bark() -> String:
	if GameState.flags.has(GameState.SMELLY_FLAG) and randf() < 0.7:
		return pick_fun("pots", "smelly_barks")
	var flag_bark: String = _flag_bark()
	if not flag_bark.is_empty():
		return flag_bark
	var fame: String = QuestLog.politics.fame_bark()
	if not fame.is_empty() and randf() < FAME_BARK_CHANCE:
		return fame
	if GameState.flags.has(BUN_FAME_FLAG) and randf() < BUN_BARK_CHANCE:
		return pick_fun("bake", "street_barks")
	var street: Array = _backbone.get("street_barks", [])
	if not street.is_empty() and randf() < 0.5:
		return str(street.pick_random())
	var barks: Dictionary = _section("barks_by_tag")
	var bark: Variant = barks.get(_item_first_tag(), barks.get("default", ""))
	if bark is Array:
		return str(bark.pick_random()) if not bark.is_empty() else ""
	return str(bark)


## backbone "flag_barks": {"flag": [...]}. While a flag is set, passers-by
## say one of its lines half the time (soldiers' kit, for one).
func _flag_bark() -> String:
	var by_flag: Dictionary = _section("flag_barks")
	for flag: Variant in by_flag.keys():
		var lines: Variant = by_flag[flag]
		if GameState.flags.has(str(flag)) and lines is Array and not lines.is_empty() and randf() < 0.5:
			return str(lines.pick_random())
	return ""


## Lines people say once because of what you did (scripts/mission_rules.gd).
func get_echoes() -> Array:
	var echoes: Variant = _backbone.get("echoes", [])
	return echoes if echoes is Array else []


## Toasts and journal words for missions (missions.json "mission_ui").
func get_mission_ui() -> Dictionary:
	return _section("mission_ui")


## People stories place on maps for a while (scenes/npc/story_visitors.gd).
func get_visitors() -> Dictionary:
	return _section("visitors")


## Voice for a speaker not in the text box's own tables: "pitch", "color".
func get_voice(speaker: String) -> Dictionary:
	var voice: Variant = _section("voices").get(speaker, {})
	return voice if voice is Dictionary else {}


func has_voice(speaker: String) -> bool:
	return _section("voices").has(speaker)


## A chat is a list of lines, or {"lines": [...]} with optional gates:
## "needs" (a flag), "item" (an item id), "after_quest", "trust" (0-5),
## plus "sets" (a flag) and "asses" (a gift, first time only).
func _open_chat_indexes(npc_id: String) -> Array:
	var chats: Variant = _section("npc_chat").get(npc_id, [])
	var open: Array = []
	if not chats is Array:
		return open
	for index: int in (chats as Array).size():
		var chat: Variant = chats[index]
		if chat is Array or (chat is Dictionary and _chat_is_open(chat, npc_id)):
			open.append(index)
	return open


## Gates: "after_quest", "needs" (a flag), "item", "trust" (at least this).
func _chat_is_open(chat: Dictionary, npc_id: String) -> bool:
	if chat.get("after_quest", false) and not QuestLog.is_complete():
		return false
	if GameState.get_trust(npc_id) < int(chat.get("trust", 0)):
		return false
	var needs: String = str(chat.get("needs", ""))
	if not needs.is_empty() and not GameState.flags.has(needs):
		return false
	var item: String = str(chat.get("item", ""))
	return item.is_empty() or item == GameState.item_id


func _play_chat(chat: Variant) -> Array:
	if chat is Array:
		return chat
	var sets: String = str(chat.get("sets", ""))
	if not sets.is_empty():
		GameState.flags[sets] = true
	var lines: Variant = chat.get("lines", [])
	return lines if lines is Array else []


## The first open chat of a list (favour returns), or [] if none is open.
func first_open_chat(chats: Variant, npc_id: String) -> Array:
	if not chats is Array:
		return []
	for chat: Variant in chats:
		if chat is Array or (chat is Dictionary and _chat_is_open(chat, npc_id)):
			return _play_chat(chat)
	return []


## The answers the player may pick now: "needs" a flag, "cost" in asses.
func open_choices(choices: Array) -> Array:
	var open: Array = []
	for choice: Variant in choices:
		if not choice is Dictionary:
			continue
		var needs: String = str(choice.get("needs", ""))
		if not needs.is_empty() and not GameState.flags.has(needs):
			continue
		if int(choice.get("cost", 0)) > QuestLog.purse_asses:
			continue
		open.append(choice)
	return open


## A favour from relationships.json by the person who asks, or {}.
func get_favour(giver: String) -> Dictionary:
	var favour: Variant = _relation_section("favours").get(giver, {})
	return favour if favour is Dictionary else {}


func get_favour_givers() -> Array:
	return _relation_section("favours").keys()


## What someone says when they can't stand you (trust 0).
func get_cold_lines(npc_id: String) -> Array:
	var lines: Variant = _relation_section("cold").get(npc_id, [])
	return lines if lines is Array else []


## "Friend", "Wary"... for a trust of 0-5.
func get_trust_level_name(trust: int) -> String:
	var levels: Variant = _relations.get("levels", [])
	return str(levels[trust]) if levels is Array and trust >= 0 and trust < levels.size() else ""


## Short text from relationships.json "ui", e.g. "up".
func get_relation_text(key: String) -> String:
	return str(_relation_section("ui").get(key, ""))


## A friend's (or an enemy's) line for the ending, or {} if none.
func get_ending_line(npc_id: String, friend: bool) -> Dictionary:
	var line: Variant = _relation_section("ending_friend" if friend else "ending_grudge").get(npc_id, {})
	return line if line is Dictionary else {}


func _relation_section(key: String) -> Dictionary:
	var value: Variant = _relations.get(key, {})
	return value if value is Dictionary else {}


func _item_first_tag() -> String:
	var tags: Variant = current_patch().get("item", {}).get("tags", [])
	return "default" if not tags is Array or tags.is_empty() else str(tags[0])


func _section(key: String) -> Dictionary:
	var value: Variant = _backbone.get(key, {})
	return value if value is Dictionary else {}


func _narrator(text: String) -> Dictionary:
	return {"speaker": "narrator", "mood": "neutral", "text": text}
