# res://scripts/battles.gd
class_name Battles
extends Node
## Main keeps one. Squad battles (scenes/minigames/battle/): who fights on
## your side, who comes at you, and what happens after. Text and numbers in
## data/dialogue/battles.json.
##
## A story step or a choice starts one with "game": "battle:<id>". Some
## battles jump you in the street instead ("ambushes"): walk outdoors with
## enough followers and the Blues come for you.
##
## After a battle: flag battle_<id>_won (or _lost), its "reward" if you won.
## If you lost a story battle, that story steps back one, so talking to the
## same person again gives you a rematch (its "retry_lines" play then).
## People who trust you 4 or more join some fights ("friends").
## Beat the knife robber and his family ambushes you later.
## Testing: B in Rome starts the test battle, Shift+B the next one in the list.

const TEST_BATTLE: String = "porters"
const ROBBER_BEATEN: String = "robber_beaten"
const SPRITE_DIRS: Array[String] = ["res://assets/sprites/battle/%s.png", "res://assets/sprites/npc/%s.png", "res://assets/sprites/props/%s.png"]
const FALLBACK_TEXTURE: String = "res://assets/sprites/npc/extra_a.png"
const FOLLOWER_TEXTURES: Array[String] = ["extra_a", "extra_b", "extra_c", "extra_d"]
const FOLLOWER_TINTS: Array[Color] = [Color.WHITE, Color(0.92, 0.88, 1.0), Color(1.0, 0.92, 0.85), Color(0.88, 1.0, 0.92)]
## The most of your followers who join a fight (plus the dog).
const MAX_FOLLOWERS: int = 4
const FOLLOWERS_PER_FIGHTER: int = 5
const AMBUSH_DELAY: float = 1.2
## People who trust you this much fight for you ("friends" in allies).
const FRIEND_TRUST: int = 4
const MAX_FRIENDS: int = 2
const EXTRA_PER_FRIENDS: int = 2

var _pending: String = ""
var _test_index: int = -1
## Ambush id -> doors walked through since it could happen. It waits
## "doors_first" doors, so they've been following you a while.
var _doors: Dictionary = {}


func _ready() -> void:
	Events.map_entered.connect(_on_map_entered)
	Events.knife_fight_ended.connect(_on_knife_fight_ended)
	Events.dialogue_finished.connect(_on_dialogue_finished)


# ---------------------------------------------------------------- who fights


## Your side: named friends from "allies", and "followers" (the dog first).
static func roster(battle: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var allies: Variant = battle.get("allies", [])
	for ally: Variant in (allies if allies is Array else []):
		var ally_id: String = str(ally.get("id", "")) if ally is Dictionary else str(ally)
		var needs: String = str(ally.get("needs", "")) if ally is Dictionary else ""
		if not needs.is_empty() and not GameState.flags.has(needs):
			continue
		if ally_id == "followers":
			out.append_array(followers())
		elif ally_id == "friends":
			out.append_array(friends(allies))
		else:
			out.append(entry(ally_id))
	return out


## Up to MAX_FRIENDS people from "friend_pool" who trust you FRIEND_TRUST
## or more (and aren't on the battle's list already), most trusting first.
static func friends(listed: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var pool: Array = DataStore.get_battle_list("friend_pool").duplicate()
	pool.sort_custom(func(a: Variant, b: Variant) -> bool: return GameState.get_trust(str(a)) > GameState.get_trust(str(b)))
	for npc_id: Variant in pool:
		if out.size() >= MAX_FRIENDS:
			break
		if GameState.get_trust(str(npc_id)) >= FRIEND_TRUST and not (listed is Array and npc_id in listed):
			out.append(entry(str(npc_id)))
	return out


## Your followers (the politics path): the dog, then one per few followers.
static func followers() -> Array[Dictionary]:
	var count: int = QuestLog.politics.followers
	var out: Array[Dictionary] = []
	if count <= 0:
		return out
	out.append(entry("dog"))
	var people: int = mini(ceili((count - 1) / float(FOLLOWERS_PER_FIGHTER)), MAX_FOLLOWERS)
	for i: int in people:
		var person: Dictionary = entry("follower")
		person["texture"] = _texture(FOLLOWER_TEXTURES[i % FOLLOWER_TEXTURES.size()])
		person["tint"] = FOLLOWER_TINTS[i % FOLLOWER_TINTS.size()]
		out.append(person)
	return out


## One wave of the band: {"band": [{"id", "count"}], "shout": [...]}. More
## friends on your side than the battle's own "allies" list (your followers)
## bring one more of the band's first kind for every EXTRA_PER_FRIENDS of them.
static func wave(battle: Dictionary, index: int, friends: int = 0) -> Array[Dictionary]:
	var waves: Variant = battle.get("waves", [])
	var out: Array[Dictionary] = []
	if not waves is Array or index >= (waves as Array).size() or not waves[index] is Dictionary:
		return out
	var band: Variant = waves[index].get("band", [])
	for group: Variant in (band if band is Array else []):
		if group is Dictionary:
			for i: int in maxi(int(group.get("count", 1)), 1):
				out.append(entry(str(group.get("id", ""))))
	var named: int = (battle.get("allies", []) as Array).size() if battle.get("allies") is Array else 0
	var extra: int = maxi(friends - named, 0) / EXTRA_PER_FRIENDS
	for i: int in extra:
		if not band.is_empty() and band[0] is Dictionary:
			out.append(entry(str(band[0].get("id", ""))))
	return out


## A fighter's numbers ("like" another, on top of "default"), look and name.
static func entry(fighter_id: String) -> Dictionary:
	var all: Dictionary = DataStore.get_battle_section("fighters")
	var stats: Dictionary = (all.get("default", {}) as Dictionary).duplicate()
	var own: Dictionary = all.get(fighter_id, {}) if all.get(fighter_id, {}) is Dictionary else {}
	var like: String = str(own.get("like", ""))
	if not like.is_empty() and all.get(like) is Dictionary:
		stats.merge(all[like], true)
	stats.merge(own, true)
	var look: String = str(stats.get("look", fighter_id))
	var shown: String = str(stats.get("name", ""))
	if shown.is_empty():
		shown = DataStore.get_speaker_name(fighter_id)
	var tint: Color = Color.from_string(str(stats.get("tint", "")), Color.WHITE)
	return {"id": fighter_id, "stats": stats, "texture": _texture(look), "tint": tint, "name": shown}


static func _texture(look: String) -> Texture2D:
	for pattern: String in SPRITE_DIRS:
		var path: String = pattern % look
		if ResourceLoader.exists(path):
			return load(path) as Texture2D
	return load(FALLBACK_TEXTURE) as Texture2D


# ---------------------------------------------------------------- after


static func started(battle_id: String) -> void:
	GameState.add_stat("battles_fought")
	GameState.flags.erase("battle_%s_lost" % battle_id)


## Flags, rewards and the lines to play after a battle.
static func outcome(battle_id: String, won: bool, kos: int) -> Array:
	var battle: Dictionary = DataStore.get_battle(battle_id)
	GameState.add_stat("battle_kos", kos)
	GameState.add_stat("battles_won" if won else "battles_lost")
	GameState.flags["battle_%s_%s" % [battle_id, "won" if won else "lost"]] = true
	var story: String = str(battle.get("story", ""))
	if won:
		_reward(battle.get("reward", {}))
		GameState.flags.erase("retry_" + story)
	elif not story.is_empty() and not QuestLog.stories.is_done(story):
		QuestLog.stories.rewind(story)
		GameState.flags["retry_" + story] = true
	if not won and battle.get("beaten") is Dictionary:
		QuestLog.stories.beat_after_talk(battle["beaten"])
	var lines: Variant = battle.get("won" if won else "lost", [])
	var out: Array = (lines as Array).duplicate() if lines is Array else []
	if out.is_empty():
		out.append({"speaker": "narrator", "mood": "neutral", "text": BattleGame.pick(DataStore.get_battle_ui().get("won" if won else "lost"), "")})
	return out


static func _reward(reward: Variant) -> void:
	if not reward is Dictionary:
		return
	QuestLog.add_asses(int(reward.get("asses", 0)))
	if int(reward.get("followers", 0)) != 0:
		QuestLog.politics.add_followers(int(reward["followers"]))
	if not str(reward.get("sets", "")).is_empty():
		GameState.flags[str(reward["sets"])] = true
	var trust: Variant = reward.get("trust", {})
	if trust is Dictionary:
		for npc_id: Variant in trust.keys():
			GameState.change_trust(str(npc_id), int(trust[npc_id]))


# ---------------------------------------------------------------- ambushes


## Walking outdoors: an ambush whose time has come jumps you (once each).
func _on_map_entered(map_id: String) -> void:
	for ambush: Variant in DataStore.get_battle_list("ambushes"):
		if not ambush is Dictionary or not _ambush_ready(ambush, map_id):
			continue
		var battle_id: String = str(ambush.get("battle", ""))
		_doors[battle_id] = int(_doors.get(battle_id, 0)) + 1
		if int(_doors[battle_id]) > int(ambush.get("doors_first", 0)):
			GameState.flags["ambush_" + battle_id] = true
			_spring(ambush)
			return


func _ambush_ready(ambush: Dictionary, map_id: String) -> bool:
	var battle_id: String = str(ambush.get("battle", ""))
	if GameState.flags.has("ambush_" + battle_id) or not map_id in (ambush.get("maps", []) as Array):
		return false
	if QuestLog.politics.followers < int(ambush.get("followers_min", 0)):
		return false
	var needs: String = str(ambush.get("needs", ""))
	return needs.is_empty() or GameState.flags.has(needs)


func _spring(ambush: Dictionary) -> void:
	await get_tree().create_timer(AMBUSH_DELAY).timeout
	while GameState.mode != GameState.Mode.EXPLORE:
		await get_tree().process_frame
	_pending = str(ambush.get("battle", ""))
	var lines: Variant = ambush.get("lines", [])
	if lines is Array and not lines.is_empty():
		Events.dialogue_requested.emit(lines)
	else:
		_on_dialogue_finished()


func _on_dialogue_finished() -> void:
	if _pending.is_empty():
		return
	var battle_id: String = _pending
	_pending = ""
	Events.minigame_requested.emit.call_deferred("battle:" + battle_id)


## Beat the man with the knife and his family comes looking for you.
func _on_knife_fight_ended(won: bool) -> void:
	if won:
		GameState.flags[ROBBER_BEATEN] = true


# ---------------------------------------------------------------- testing


## B: the test battle (again). Shift+B: the next battle in battles.json.
func test_battle(next: bool) -> void:
	if GameState.mode != GameState.Mode.EXPLORE:
		return
	var ids: Array = DataStore.get_battle_section("battles").keys()
	if ids.is_empty():
		return
	if next or _test_index < 0:
		_test_index = (_test_index + 1) % ids.size() if next else maxi(ids.find(TEST_BATTLE), 0)
	Events.toast_requested.emit(str(ids[_test_index]), Color("#EBC873"))
	Events.minigame_requested.emit("battle:" + str(ids[_test_index]))
