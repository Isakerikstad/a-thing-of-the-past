# res://scenes/npc/follower_train.gd
class_name FollowerTrain
extends Node
## Main keeps one. Once you have followers (the politics path), they walk
## behind you outdoors: first the dog, then one person for every few
## followers, up to MAX_PEOPLE. They follow your exact trail, so they never
## walk through walls you didn't. Now and then one of them speaks up.

const FOLLOWER_SCENE: PackedScene = preload("res://scenes/npc/follower.tscn")
const DOG_TEXTURE: Texture2D = preload("res://assets/sprites/props/dog.png")
const PEOPLE_TEXTURES: Array[Texture2D] = [
	preload("res://assets/sprites/npc/extra_a.png"), preload("res://assets/sprites/npc/extra_b.png"),
	preload("res://assets/sprites/npc/extra_c.png"), preload("res://assets/sprites/npc/extra_d.png"),
]
## Tints so the same four passers-by don't look like quadruplets.
const TINTS: Array[Color] = [Color.WHITE, Color(0.92, 0.88, 1.0), Color(1.0, 0.92, 0.85), Color(0.88, 1.0, 0.92)]
const OUTDOOR_MAPS: Array[String] = ["onion_street", "argiletum", "forum", "amphitheatre", "riverbank", "via_nomentana", "ludus"]
const FOLLOWERS_PER_PERSON: int = 6
const MAX_PEOPLE: int = 8
const TRAIL_STEP_PX: float = 4.0
const GAP_STEPS: int = 5              # trail points between two followers
const SIDE_JITTER_PX: float = 5.0
const BARK_GAP: Vector2 = Vector2(7.0, 14.0)
const TOO_FAR_PX: float = 160.0

var _map: Node2D = null
var _people: Array[Follower] = []
var _trail: Array[Vector2] = []
var _shown_count: int = -1
var _bark_left: float = 0.0


## A new map was loaded. Followers come along outdoors only.
func set_map(map: Node2D, outdoors: bool) -> void:
	_people.clear()
	_trail.clear()
	_shown_count = -1
	_map = map if outdoors else null
	_bark_left = randf_range(BARK_GAP.x, BARK_GAP.y)


## How many walk behind you for this many followers (the dog counts).
static func walkers_for(followers: int) -> int:
	if followers <= 0:
		return 0
	return 1 + mini(ceili((followers - 1) / float(FOLLOWERS_PER_PERSON)), MAX_PEOPLE)


func _process(delta: float) -> void:
	if _map == null or not is_instance_valid(_map):
		return
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var wanted: int = walkers_for(QuestLog.politics.followers)
	if wanted != _shown_count:
		_rebuild(wanted, player.position)
	_record(player.position)
	_place_followers()
	_bark_now_and_then(delta)


func _rebuild(count: int, at: Vector2) -> void:
	for person: Follower in _people:
		if is_instance_valid(person):
			person.queue_free()
	_people.clear()
	_shown_count = count
	for i: int in count:
		var person: Follower = FOLLOWER_SCENE.instantiate()
		_map.call("get_entities").add_child(person)
		var is_dog: bool = i == 0
		var texture: Texture2D = DOG_TEXTURE if is_dog else PEOPLE_TEXTURES[i % PEOPLE_TEXTURES.size()]
		person.set_look(texture, is_dog, TINTS[(i / PEOPLE_TEXTURES.size()) % TINTS.size()] if not is_dog else Color.WHITE)
		person.jump_to(at + Vector2(randf_range(-8.0, 8.0), 6.0 + i * 3.0))
		_people.append(person)


## Remembers where you walked, a point every few pixels.
func _record(at: Vector2) -> void:
	if _trail.is_empty() or _trail[0].distance_to(at) >= TRAIL_STEP_PX:
		_trail.push_front(at)
		var keep: int = (_people.size() + 1) * GAP_STEPS + 1
		if _trail.size() > keep:
			_trail.resize(keep)


func _place_followers() -> void:
	for i: int in _people.size():
		var person: Follower = _people[i]
		var index: int = (i + 1) * GAP_STEPS
		if index >= _trail.size() or not is_instance_valid(person):
			continue  # you haven't walked far enough yet: they wait
		var side: float = SIDE_JITTER_PX * (1.0 if i % 2 == 0 else -1.0) * float(i > 0)
		var point: Vector2 = _trail[index] + Vector2(side, 0.0)
		if person.position.distance_to(point) > TOO_FAR_PX:
			person.jump_to(point)
		person.target = point


func _bark_now_and_then(delta: float) -> void:
	if GameState.mode != GameState.Mode.EXPLORE or _people.size() < 2:
		return
	_bark_left -= delta
	if _bark_left > 0.0:
		return
	_bark_left = randf_range(BARK_GAP.x, BARK_GAP.y)
	var person: Follower = _people[randi_range(1, _people.size() - 1)]
	var key: String = "senator_barks" if QuestLog.politics.is_senator() and randf() < 0.5 else "follower_barks"
	var barks: Variant = DataStore.get_politics(key)
	if barks is Array and not barks.is_empty():
		person.say(str(barks.pick_random()))
