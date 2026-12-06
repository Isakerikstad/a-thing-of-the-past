# res://scenes/main/main.gd
extends Node
## Never unloaded. Loads the map and the player into WorldHolder.

const START_MAP: PackedScene = preload("res://scenes/maps/roman_street.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")

@onready var _world_holder: Node2D = $WorldHolder


func _ready() -> void:
	_load_map(START_MAP)


func _load_map(map_scene: PackedScene) -> void:
	for old: Node in _world_holder.get_children():
		old.queue_free()
	var map: Node2D = map_scene.instantiate()
	_world_holder.add_child(map)
	var player: CharacterBody2D = PLAYER_SCENE.instantiate()
	player.position = map.get_spawn_position()
	map.get_entities().add_child(player)
	_clamp_camera(player.get_node("Camera"), map.get_pixel_rect())


func _clamp_camera(camera: Camera2D, rect: Rect2i) -> void:
	camera.limit_left = rect.position.x
	camera.limit_top = rect.position.y
	camera.limit_right = rect.end.x
	camera.limit_bottom = rect.end.y
	camera.reset_smoothing()
