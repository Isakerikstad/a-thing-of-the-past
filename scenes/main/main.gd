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
## Squad battles (scripts/battles.gd): B in Rome starts one, Shift+B the next.
## M opens the map of Rome. F1 (or the key under Esc) opens the testing
## menu: go to any map, spot or person, or start any path or story step.
## The "Testing" fields in the Inspector start the game straight there (F5).
## 3D cinematics (scenes/cinematics) play on arrival in Rome and the first
## time you walk into the Forum. F3 plays them one after another, for testing.
## F2 opens the testing menu at "Play a mini-game" (any game or talk, now).
## Street hustlers (scripts/hustles.gd) play their games from the first talk:
## chariot race, walnut cups, fishing, the wine counter, hot food (buffs.gd)
## and Celer's timed parcel runs (courier.gd).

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
	"sway": preload("res://scenes/minigames/sway_game.tscn"),
	"lamps": preload("res://scenes/minigames/lamps_game.tscn"),
	"carts": preload("res://scenes/minigames/carts_game.tscn"),
	"graffiti": preload("res://scenes/minigames/graffiti_game.tscn"),
	"battle": preload("res://scenes/minigames/battle/battle_game.tscn"),
	"chariot": preload("res://scenes/minigames/chariot_game.tscn"),
	"shells": preload("res://scenes/minigames/shells_game.tscn"),
	"fishing": preload("res://scenes/minigames/fishing_game.tscn"),
	"pour": preload("res://scenes/minigames/pour_game.tscn"),
	"food": preload("res://scenes/minigames/food_stall.tscn"),
}
const CINEMATIC_SCENE: PackedScene = preload("res://scenes/cinematics/cinematic_player.tscn")
## Cinematics that play the first time you walk into a map (map id: cinematic id).
const FIRST_VISIT_CINEMATICS: Dictionary = {"forum": "enter_forum"}
## Every cinematic, in the order F3 plays them.
const CINEMATIC_IDS: Array[String] = ["arrive_rome", "enter_forum"]
const JOURNAL_SCENE: PackedScene = preload("res://scenes/minigames/journal.tscn")
const WORLD_MAP_SCENE: PackedScene = preload("res://scenes/ui/world_map.tscn")
const DEBUG_MENU_SCENE: PackedScene = preload("res://scenes/ui/debug_menu.tscn")
## Where you stand next to a person you jump to (below them, facing up).
const NEXT_TO_PX: Vector2 = Vector2(0.0, 20.0)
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

@export_group("Testing")
## Start straight in this map (an id like "forum"), skipping the title. Only
## when run from Godot. Leave every Testing field empty for the real game.
@export var test_map: String = ""
## A spot on that map, like "FromCuria" (F1 menu shows them). Empty: its start.
@export var test_spot: String = ""
## Start a path from data/debug.json "presets": 1 is the first. 0: none.
@export var test_preset: int = 0
## Start a story (an id like "army") at a step: 1 is its first step.
@export var test_story: String = ""
@export var test_story_step: int = 1
## The thing you brought ("gun", "smartphone", ...). Empty: the pocket knife.
@export var test_item: String = ""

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
var _battles: Battles = Battles.new()
var _buffs: Buffs = Buffs.new()
var _in_rome: bool = false
var _player: CharacterBody2D = null
var _jump: DebugJump = DebugJump.new(MAP_PATHS)
var _next_test_cinematic: int = 0


func _ready() -> void:
	QuestLog.reset()
	_hud.start_guide(MAP_PATHS)
	Events.map_exit_entered.connect(_on_map_exit_entered)
	Events.minigame_requested.connect(_on_minigame_requested)
	Events.map_entered.connect(_on_map_entered)
	add_child(_pots)
	add_child(_thieves)
	add_child(_robbers)
	add_child(_visitors)
	add_child(_gun)
	add_child(_followers)
	add_child(_justice)
	add_child(_battles)
	add_child(_buffs)
	_title = TITLE_SCENE.instantiate()
	_title_layer.add_child(_title)
	_title.start_pressed.connect(_on_start_pressed)
	if OS.is_debug_build():
		_start_testing.call_deferred()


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
	if key.keycode in [KEY_F1, KEY_QUOTELEFT] and OS.is_debug_build():
		get_viewport().set_input_as_handled()
		_open_debug_menu()
		return
	if key.keycode == KEY_F3 and OS.is_debug_build():
		get_viewport().set_input_as_handled()
		_play_test_cinematic()
		return
	if key.keycode == KEY_F2 and OS.is_debug_build():
		get_viewport().set_input_as_handled()
		_open_debug_menu(DebugMenu.Section.GAME)
		return
	if _in_rome and key.keycode == KEY_M:
		get_viewport().set_input_as_handled()
		_open_panel(WORLD_MAP_SCENE)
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
	if _in_rome and key.keycode == KEY_B:
		get_viewport().set_input_as_handled()
		_battles.test_battle(key.shift_pressed)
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
	_player = player
	_clamp_camera(player.get_node("Camera"), map.get_pixel_rect())
	_in_rome = map_scene != STATION_MAP
	GameState.map_id = map_id if _in_rome else ""
	_hud.set_active(_in_rome)
	_buffs.in_rome = _in_rome
	_pots.set_map(map, _in_rome and map_id in POT_MAPS)
	_thieves.set_map(map, _in_rome and map_id in THIEF_MAPS)
	_robbers.set_map(map, _in_rome, map_id in ROBBER_MAPS)
	_visitors.set_map(map, map_id)
	_followers.set_map(map, _in_rome and map_id in FollowerTrain.OUTDOOR_MAPS)


## A door or district edge: fade to black, load the new map, fade back in.
func _on_map_exit_entered(map_id: String, spot_name: String) -> void:
	if GameState.mode != GameState.Mode.EXPLORE or not MAP_PATHS.has(map_id):
		return
	await _fade_to_map(map_id, spot_name)


## Fades to black, loads the map (at a spot, or next to a person), fades in.
func _fade_to_map(map_id: String, spot_name: String, npc_id: String = "") -> void:
	GameState.mode = GameState.Mode.TRANSITION
	_fade_rect.show()
	var tween: Tween = create_tween()
	tween.tween_property(_fade_rect, "color:a", 1.0, FADE_SECONDS)
	await tween.finished
	if is_instance_valid(_title):
		_title.queue_free()
	_load_map(load(str(MAP_PATHS[map_id])) as PackedScene, spot_name, map_id)
	if not npc_id.is_empty():
		_stand_next_to(npc_id)
	await get_tree().process_frame
	tween = create_tween()
	tween.tween_property(_fade_rect, "color:a", 0.0, FADE_SECONDS)
	await tween.finished
	_fade_rect.hide()
	GameState.mode = GameState.Mode.EXPLORE
	_place_card.show_place(DataStore.get_place_name(map_id))
	Events.map_entered.emit(map_id)


## A choice asked for a mini-game. It opens over the street.
## "battle:<id>" is a squad battle (scripts/battles.gd).
func _on_minigame_requested(game_id: String) -> void:
	if game_id.begins_with("battle:"):
		BattleGame.next_battle = game_id.trim_prefix("battle:")
		game_id = "battle"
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
	var arrival: CinematicPlayer = await _open_cinematic("arrive_rome", cut_02)
	await arrival.finished
	var to_rome: Callable = func() -> void:
		arrival.queue_free()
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


## Transitions into a 3D cinematic (closing the previous cutaway), plays it.
func _open_cinematic(cinematic_id: String, previous: Node) -> CinematicPlayer:
	var cinematic: CinematicPlayer = CINEMATIC_SCENE.instantiate()
	cinematic.cinematic_id = cinematic_id
	var swap: Callable = func() -> void:
		if previous:
			previous.queue_free()
		_set_world_active(false)
		_cutaway_layer.add_child(cinematic)
	await _transition(swap, GameState.Mode.CUTAWAY)
	cinematic.play()
	return cinematic


## Plays a cinematic over the map you are on, then brings you back.
func _play_cinematic_here(cinematic_id: String) -> void:
	if GameState.mode != GameState.Mode.EXPLORE:
		return
	var cinematic: CinematicPlayer = await _open_cinematic(cinematic_id, null)
	await cinematic.finished
	var back: Callable = func() -> void:
		cinematic.queue_free()
		_set_world_active(true)
	await _transition(back, GameState.Mode.EXPLORE)


## The first time you walk into some maps, a cinematic shows the place.
func _on_map_entered(map_id: String) -> void:
	if not FIRST_VISIT_CINEMATICS.has(map_id):
		return
	var flag: String = "cine_" + str(FIRST_VISIT_CINEMATICS[map_id])
	if GameState.flags.has(flag):
		return
	GameState.flags[flag] = true
	await _play_cinematic_here(str(FIRST_VISIT_CINEMATICS[map_id]))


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


# ------------------------------------------------------------ testing

## The testing menu (F1). Waits for a pick, then goes there.
func _open_debug_menu(section: int = 0) -> void:
	GameState.mode = GameState.Mode.CUTAWAY
	var menu: DebugMenu = DEBUG_MENU_SCENE.instantiate()
	menu.jump = _jump
	menu.start_section = section
	_minigame_layer.add_child(menu)
	await menu.finished
	var picked: Dictionary = menu.picked
	menu.queue_free()
	GameState.mode = GameState.Mode.EXPLORE
	match str(picked.get("kind", "")):
		"warp":
			_debug_go({"map": picked["map"], "spot": picked["spot"], "npc": picked["npc"]})
		"preset":
			_debug_go(_jump.apply_preset(picked["preset"]))
		"story":
			_debug_go(_jump.apply_story(str(picked["story"]), int(picked["step"])))
		"game":
			_debug_play(picked["game"])


## Testing: plays a mini-game or a "Talk them round" now (in Rome).
func _debug_play(game: Dictionary) -> void:
	if not _in_rome:
		await _debug_go({})
	QuestLog.add_asses(int(game.get("asses", 0)))
	QuestLog.talks.current = str(game.get("sway", ""))
	_on_minigame_requested(str(game.get("game", "")))


## The Inspector's Testing fields: skip the title and start there.
func _start_testing() -> void:
	if not test_item.is_empty():
		GameState.item_id = test_item
	var target: Dictionary = {}
	if test_preset > 0 and test_preset <= _jump.presets().size():
		target = _jump.apply_preset(_jump.presets()[test_preset - 1])
	elif not test_story.is_empty():
		target = _jump.apply_story(test_story, maxi(test_story_step - 1, 0))
	if not test_map.is_empty():
		target["map"] = test_map
		target["spot"] = test_spot
		target["npc"] = ""
	if target.is_empty():
		return
	push_warning("Main: Testing fields are set in the Inspector, so the title is skipped.")
	_debug_go(target)


## Goes to {"map", "spot", "npc"} (Onion Street if no map), then does "then".
## First-visit cinematics stay off here (F3 plays them).
func _debug_go(target: Dictionary) -> void:
	for cinematic_id: Variant in FIRST_VISIT_CINEMATICS.values():
		GameState.flags["cine_" + str(cinematic_id)] = true
	if GameState.item_id.is_empty():
		GameState.item_id = DataStore.FALLBACK_ITEM_ID
	var map_id: String = str(target.get("map", ""))
	if not MAP_PATHS.has(map_id):
		map_id = "onion_street"
	await _fade_to_map(map_id, str(target.get("spot", "")), str(target.get("npc", "")))
	match str(target.get("then", "")):
		"robber":
			_robbers.start()
		"hospital":
			_robbers.wake_in_hospital()
		"brawl":
			_justice.test_fight()
		_:
			if str(target.get("then", "")).begins_with("battle:"):
				Events.minigame_requested.emit(str(target["then"]))
	if target.get("arrival", false):
		_start_quest()


## F3: plays the next cinematic over wherever you are (or the title).
func _play_test_cinematic() -> void:
	var cinematic_id: String = CINEMATIC_IDS[_next_test_cinematic % CINEMATIC_IDS.size()]
	_next_test_cinematic += 1
	_title_layer.hide()
	await _play_cinematic_here(cinematic_id)
	_title_layer.show()


## Puts the player just below this person, if they are on the map.
func _stand_next_to(npc_id: String) -> void:
	var person: Node2D = _find_npc(_world_holder.get_child(-1), npc_id)
	if not is_instance_valid(_player) or person == null:
		return
	_player.global_position = person.global_position + NEXT_TO_PX
	(_player.get_node("Camera") as Camera2D).reset_smoothing()


func _find_npc(node: Node, npc_id: String) -> Node2D:
	if node is Npc and (node as Npc).npc_id == npc_id:
		return node as Node2D
	for child: Node in node.get_children():
		var found: Node2D = _find_npc(child, npc_id)
		if found != null:
			return found
	return null
