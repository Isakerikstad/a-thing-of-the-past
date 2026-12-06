# res://scenes/maps/roman_street.gd
extends Node2D
## The Roman street, 60x20 tiles. West to east: tavern, stall, fountain,
## shrine, Hermeros's door. Placeholder tiles until M7.

const TILE_SIZE: int = 16

@onready var _ground: TileMapLayer = $Ground
@onready var _entities: Node2D = $Entities
@onready var _spawn_point: Marker2D = $SpawnPoint


func get_spawn_position() -> Vector2:
	return _spawn_point.position


func get_entities() -> Node2D:
	return _entities


func get_pixel_rect() -> Rect2i:
	var used: Rect2i = _ground.get_used_rect()
	return Rect2i(used.position * TILE_SIZE, used.size * TILE_SIZE)
