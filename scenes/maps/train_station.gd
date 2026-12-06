# res://scenes/maps/train_station.gd
extends Node2D
## The station, 30x14 tiles. Walk to the Stranger on the bench and press
## interact to start cut_01. Placeholder tiles until M7.

signal cutaway_requested(cutaway_id: String)

const TILE_SIZE: int = 16
const PROMPT_BOB_PX: float = 2.0
const PROMPT_BOB_SPEED: float = 4.0

var _player_near: bool = false
var _asked: bool = false
var _time: float = 0.0

@onready var _ground: TileMapLayer = $Ground
@onready var _walls: TileMapLayer = $Walls
@onready var _entities: Node2D = $Entities
@onready var _spawn_point: Marker2D = $SpawnPoint
@onready var _talk_zone: Area2D = $Entities/Stranger/TalkZone
@onready var _prompt: Label = $Entities/Stranger/Prompt
@onready var _prompt_top: float = _prompt.position.y


func _ready() -> void:
	_talk_zone.body_entered.connect(_on_body_entered)
	_talk_zone.body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	_time += delta
	_prompt.visible = _player_near and not _asked
	_prompt.position.y = _prompt_top + roundf(sin(_time * PROMPT_BOB_SPEED) * PROMPT_BOB_PX)


func _unhandled_input(event: InputEvent) -> void:
	if _player_near and not _asked and event.is_action_pressed("interact"):
		_asked = true
		get_viewport().set_input_as_handled()
		cutaway_requested.emit("cut_01")


func get_spawn_position() -> Vector2:
	return _spawn_point.position


func get_entities() -> Node2D:
	return _entities


func get_pixel_rect() -> Rect2i:
	var used: Rect2i = _ground.get_used_rect().merge(_walls.get_used_rect())
	return Rect2i(used.position * TILE_SIZE, used.size * TILE_SIZE)


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		_player_near = true


func _on_body_exited(body: Node2D) -> void:
	if body is Player:
		_player_near = false
