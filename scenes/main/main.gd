# res://scenes/main/main.gd
extends Node
## Never unloaded. Runs the opening (title, station, cut_01, cut_02), then
## loads the Roman street and starts the quest. Maps and the player go into
## WorldHolder. Doors and district edges fade to black and swap the map
## (one map at a time, so big Rome stays light). Number keys 1-6 (outside cutaways) jump straight to Rome with that
## item, for testing. Key 9 skips to the garret quest, key 0 to the vineyard.
## In Rome, J or Tab opens the journal. Mini-games (knucklebones, clapping)
## open over the street when a choice asks for one. Pots fall in streets
## with flats, and pickpockets work the crowded places. Once an hour a man
## with a knife robs you in the street (key 7 brings him now, Shift+7 wakes
## you in the sick ward he sends you to). Your followers (the politics path)
## walk behind you outdoors. Key 8 skips to the politics path (Shift+8:
## ready for Bibulus, Ctrl+8: the Senate is open). Brawls end in the cell
## and the court (scripts/justice.gd). The minus key in Rome starts a brawl.

const STATION_MAP: PackedScene = preload("res://scenes/maps/train_station.tscn")
const STREET_MAP: PackedScene = preload("res://scenes/maps/roman_street.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const TITLE_SCENE: PackedScene = preload("res://scenes/ui/title_screen.tscn")
const CUTAWAYS: Dictionary = {
	"cut_01": preload("res://scenes/cutaways/cut_01_stranger.tscn"),
	"cut_02": preload("res://scenes/cutaways/cut_02_departure.tscn"),
}
## Every map of Rome you can walk into, by id. Loaded when you enter.
const MAP_PATHS: Dictionary = {
	"onion_street": "res://scenes/maps/roman_street.tscn",
	"argiletum": "res://scenes/maps/argiletum.tscn",
	"tavern": "res://scenes/maps/tavern.tscn",
	"lamp_shop": "res://scenes/maps/lamp_shop.tscn",
	"forum": "res://scenes/maps/forum.tscn",
	"garret": "res://scenes/maps/garret.tscn",
	"via_nomentana": "res://scenes/maps/via_nomentana.tscn",
	"villa": "res://scenes/maps/villa.tscn",
	"amphitheatre": "res://scenes/maps/amphitheatre.tscn",
	"baths": "res://scenes/maps/baths.tscn",
	"ludus": "res://scenes/maps/ludus.tscn",
	"riverbank": "res://scenes/maps/riverbank.tscn",
	"hospital": "res://scenes/maps/hospital.tscn",
	"castra": "res://scenes/maps/castra.tscn",
	"curia": "res://scenes/maps/curia.tscn",
	"carcer": "res://scenes/maps/carcer.tscn",
	"basilica": "res://scenes/maps/basilica.tscn",
	"bakery": "res://scenes/maps/bakery.tscn",
}
## Mini-games a dialogue choice can start ("game" in the choice).
const MINIGAMES: Dictionary = {
	"tali": preload("res://scenes/minigames/tali_game.tscn"),
	"clap": preload("res://scenes/minigames/clap_game.tscn"),
	"knife_fight": preload("res://scenes/minigames/knife_fight.tscn"),
	"range": preload("res://scenes/minigames/range_game.tscn"),
	"debate": preload("res://scenes/minigames/debate_game.tscn"),
	"brawl": preload("res://scenes/minigames/brawl_game.tscn"),
	"arena": preload("res://scenes/minigames/arena_game.tscn"),
	"trial": preload("res://scenes/minigames/trial_game.tscn"),
	"bake": preload("res://scenes/minigames/bake_game.tscn"),
}
const JOURNAL_SCENE: PackedScene = preload("res://scenes/minigames/journal.tscn")
## Maps with windows above (chamber pots) and crowds (pickpockets).
const POT_MAPS: Array[String] = ["onion_street", "argiletum"]
const THIEF_MAPS: Array[String] = ["argiletum", "forum", "amphitheatre", "riverbank"]
## Out in the street, where the man with the knife works.
const ROBBER_MAPS: Array[String] = ["onion_street", "argiletum", "forum", "via_nomentana", "amphitheatre", "riverbank"]
## Testing keys: skip the rent quest and start a home quest.
const HOME_QUEST_KEYS: Dictionary = {KEY_9: "house", KEY_0: "villa"}
const OPENING_PATH: String = "res://data/opening.json"
const ARRIVAL_DELAY: float = 2.0
const TRANSITION_SECONDS: float = 0.8
const MAX_BLOCK_PX: float = 48.0
const FADE_SECONDS: float = 0.3

@onready var _world_holder: Node2D = $WorldHolder
@onready var _cutaway_layer: CanvasLayer = $CutawayLayer
@onready var _title_layer: CanvasLayer = $TitleLayer
@onready var _pixelate: ColorRect = $TransitionLayer/PixelateRect
@onready var _hud: Control = $HudLayer/Hud
@onready var _place_card: Label = $HudLayer/PlaceCard
@onready var _fade_rect: ColorRect = $TransitionLayer/FadeRect
@onready var _minigame_layer: CanvasLayer = $MinigameLayer

var _title: Control = null
var _pots: PotDropper = PotDropper.new()
var _thieves: ThiefSpawner = ThiefSpawner.new()
var _robbers: RobberSpawner = RobberSpawner.new()
var _visitors: StoryVisitors = StoryVisitors.new()
var _gun: Gun = Gun.new()
var _followers: FollowerTrain = FollowerTrain.new()
var _justice: Justice = Justice.new()
var _in_rome: bool = false


func _ready() -> void:
	QuestLog.reset()
	Events.map_exit_entered.connect(_on_map_exit_entered)
	Events.minigame_requested.connect(_on_minigame_requested)
	add_child(_pots)
	add_child(_thieves)
	add_child(_robbers)
	add_child(_visitors)
	add_child(_gun)
	add_child(_followers)
	add_child(_justice)
	_title = TITLE_SCENE.instantiate()
	_title_layer.add_child(_title)
	_title.start_pressed.connect(_on_start_pressed)


func _on_start_pressed() -> void:
	var to_station: Callable = func() -> void:
		_title.queue_free()
		_load_map(STATION_MAP)
	await _transition(to_station, GameState.Mode.EXPLORE)


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if GameState.mode != GameState.Mode.EXPLORE:
		return
	if _in_rome and key.keycode in [KEY_J, KEY_TAB]:
		get_viewport().set_input_as_handled()
		_open_panel(JOURNAL_SCENE)
		return
	if _in_rome and key.keycode == KEY_7:
		get_viewport().set_input_as_handled()
		if key.shift_pressed:
			_robbers.wake_in_hospital()
		else:
			_robbers.start()
		return
	if key.keycode == KEY_8:
		get_viewport().set_input_as_handled()
		_jump_to_politics(3 if key.ctrl_pressed else (2 if key.shift_pressed else 1))
		return
	if _in_rome and key.keycode == KEY_MINUS:
		get_viewport().set_input_as_handled()
		_justice.test_fight()
		return
	if HOME_QUEST_KEYS.has(key.keycode):
		get_viewport().set_input_as_handled()
		_jump_to_home_quest(str(HOME_QUEST_KEYS[key.keycode]))
		return
	var item_ids: Array = DataStore.read_json(OPENING_PATH).get("item_ids", [])
	var index: int = key.keycode - KEY_1
	if index >= 0 and index < item_ids.size():
		get_viewport().set_input_as_handled()
		_jump_to_rome(str(item_ids[index]))


## Testing shortcut: skip the opening and start the quest with this item.
func _jump_to_rome(item_id: String) -> void:
	GameState.item_id = item_id
	QuestLog.reset()
	var to_rome: Callable = func() -> void:
		if is_instance_valid(_title):
			_title.queue_free()
		_load_map(STREET_MAP)
	await _transition(to_rome, GameState.Mode.EXPLORE)
	_arrive_on_street()
	_start_quest()


## Testing shortcut: rent quest done, start a home quest on Onion Street.
func _jump_to_home_quest(quest: String) -> void:
	if GameState.item_id.is_empty():
		GameState.item_id = DataStore.FALLBACK_ITEM_ID
	QuestLog.reset()
	QuestLog.skip_to_home_quest(quest)
	var to_rome: Callable = func() -> void:
		if is_instance_valid(_title):
			_title.queue_free()
		_load_map(STREET_MAP)
	await _transition(to_rome, GameState.Mode.EXPLORE)
	_arrive_on_street()


## Testing shortcut: rent quest done, the politics path at this stage, in
## the Forum (the Senate House door is on the north side).
func _jump_to_politics(stage: int) -> void:
	if GameState.item_id.is_empty():
		GameState.item_id = DataStore.FALLBACK_ITEM_ID
	QuestLog.reset()
	QuestLog.skip_to_politics(stage)
	var to_forum: Callable = func() -> void:
		if is_instance_valid(_title):
			_title.queue_free()
		_load_map(load(str(MAP_PATHS["forum"])) as PackedScene, "FromArgiletum", "forum")
	await _transition(to_forum, GameState.Mode.EXPLORE)
	_place_card.show_place(DataStore.get_place_name("forum"))


func _arrive_on_street() -> void:
	_place_card.show_place(DataStore.get_place_name("onion_street"))
	JournalBook.note("places", "onion_street")


## cut_03 plays 2 s after reaching Rome (in a text box until M5).
func _start_quest() -> void:
	await get_tree().create_timer(ARRIVAL_DELAY).timeout
	while GameState.mode != GameState.Mode.EXPLORE:
		await get_tree().process_frame
	Events.dialogue_requested.emit(QuestLog.arrival_lines())


## Puts the player at spot_name if the map has it, else at its SpawnPoint.
func _load_map(map_scene: PackedScene, spot_name: String = "", map_id: String = "onion_street") -> void:
	for old: Node in _world_holder.get_children():
		old.queue_free()
	var map: Node2D = map_scene.instantiate()
	_world_holder.add_child(map)
	if map.has_signal("cutaway_requested"):
		map.cutaway_requested.connect(_on_cutaway_requested)
	var player: CharacterBody2D = PLAYER_SCENE.instantiate()
	var spot: Vector2 = map.get_spot(spot_name) if map.has_method("get_spot") else Vector2.ZERO
	player.position = spot if spot != Vector2.ZERO else map.get_spawn_position()
	map.get_entities().add_child(player)
	_clamp_camera(player.get_node("Camera"), map.get_pixel_rect())
	_in_rome = map_scene != STATION_MAP
	_hud.set_active(_in_rome)
	_pots.set_map(map, _in_rome and map_id in POT_MAPS)
	_thieves.set_map(map, _in_rome and map_id in THIEF_MAPS)
	_robbers.set_map(map, _in_rome, map_id in ROBBER_MAPS)
	_visitors.set_map(map, map_id)
	_followers.set_map(map, _in_rome and map_id in FollowerTrain.OUTDOOR_MAPS)


## A door or district edge: fade to black, load the new map, fade back in.
func _on_map_exit_entered(map_id: String, spot_name: String) -> void:
	if GameState.mode != GameState.Mode.EXPLORE or not MAP_PATHS.has(map_id):
		return
	GameState.mode = GameState.Mode.TRANSITION
	_fade_rect.show()
	var tween: Tween = create_tween()
	tween.tween_property(_fade_rect, "color:a", 1.0, FADE_SECONDS)
	await tween.finished
	_load_map(load(str(MAP_PATHS[map_id])) as PackedScene, spot_name, map_id)
	await get_tree().process_frame
	tween = create_tween()
	tween.tween_property(_fade_rect, "color:a", 0.0, FADE_SECONDS)
	await tween.finished
	_fade_rect.hide()
	GameState.mode = GameState.Mode.EXPLORE
	_place_card.show_place(DataStore.get_place_name(map_id))
	Events.map_entered.emit(map_id)


## A choice asked for a mini-game. It opens over the street.
func _on_minigame_requested(game_id: String) -> void:
	if MINIGAMES.has(game_id):
		_open_panel(MINIGAMES[game_id])


## Opens a mini-game or the journal; the street waits. Plays its lines after.
func _open_panel(scene: PackedScene) -> void:
	if GameState.mode != GameState.Mode.EXPLORE:
		return
	GameState.mode = GameState.Mode.CUTAWAY
	var panel: MinigamePanel = scene.instantiate()
	_minigame_layer.add_child(panel)
	var lines_after: Array = await panel.finished
	panel.queue_free()
	GameState.mode = GameState.Mode.EXPLORE
	if not lines_after.is_empty():
		Events.dialogue_requested.emit(lines_after)


func _clamp_camera(camera: Camera2D, rect: Rect2i) -> void:
	camera.limit_left = rect.position.x
	camera.limit_top = rect.position.y
	camera.limit_right = rect.end.x
	camera.limit_bottom = rect.end.y
	camera.reset_smoothing()


func _on_cutaway_requested(cutaway_id: String) -> void:
	if cutaway_id == "cut_01":
		_play_opening()


## cut_01 (pick an item), cut_02 (time travel), then Rome.
func _play_opening() -> void:
	var cut_01: Control = await _open_cutaway("cut_01", null)
	GameState.item_id = await cut_01.finished
	var cut_02: Control = await _open_cutaway("cut_02", cut_01)
	await cut_02.finished
	var to_rome: Callable = func() -> void:
		cut_02.queue_free()
		_load_map(STREET_MAP)
		_set_world_active(true)
	await _transition(to_rome, GameState.Mode.EXPLORE)
	_arrive_on_street()
	_start_quest()


## Transitions into a cutaway (closing the previous one), starts it, returns it.
func _open_cutaway(cutaway_id: String, previous: Node) -> Control:
	var cutaway: Control = CUTAWAYS[cutaway_id].instantiate()
	var swap: Callable = func() -> void:
		if previous:
			previous.queue_free()
		_set_world_active(false)
		_cutaway_layer.add_child(cutaway)
	await _transition(swap, GameState.Mode.CUTAWAY)
	cutaway.start()
	return cutaway


func _set_world_active(active: bool) -> void:
	_world_holder.visible = active
	_world_holder.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED


## Blocks grow and darken, swap() runs, blocks shrink back. 0.8 s.
func _transition(swap: Callable, mode_after: GameState.Mode) -> void:
	GameState.mode = GameState.Mode.TRANSITION
	_pixelate.show()
	var tween: Tween = create_tween()
	tween.tween_method(_set_pixelate, 0.0, 1.0, TRANSITION_SECONDS / 2.0)
	await tween.finished
	swap.call()
	tween = create_tween()
	tween.tween_method(_set_pixelate, 1.0, 0.0, TRANSITION_SECONDS / 2.0)
	await tween.finished
	_pixelate.hide()
	GameState.mode = mode_after


func _set_pixelate(amount: float) -> void:
	var material: ShaderMaterial = _pixelate.material as ShaderMaterial
	material.set_shader_parameter("block_px", lerpf(1.0, MAX_BLOCK_PX, amount))
	material.set_shader_parameter("darkness", amount)
