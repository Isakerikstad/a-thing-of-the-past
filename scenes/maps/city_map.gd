class_name CityMap
extends Node2D
## A painted map of Rome: a street, a district or a room. Painted by
## tools/onion_street/build.py. Main asks it where to put the player.

const TILE_SIZE: int = 16

@onready var _ground: TileMapLayer = $Ground
@onready var _walls: TileMapLayer = $Walls
@onready var _entities: Node2D = $Entities
@onready var _spawn_point: Marker2D = $SpawnPoint
@onready var _spots: Node2D = $Spots


func get_spawn_position() -> Vector2:
	return _spawn_point.position


func get_entities() -> Node2D:
	return _entities


## Feet position of a named spot (CrispusSpot, FromTavern, ...), or ZERO.
func get_spot(spot_name: String) -> Vector2:
	var spot: Marker2D = _spots.get_node_or_null(spot_name) as Marker2D
	if spot == null:
		return Vector2.ZERO
	return spot.position


func get_pixel_rect() -> Rect2i:
	var used: Rect2i = _ground.get_used_rect().merge(_walls.get_used_rect())
	return Rect2i(used.position * TILE_SIZE, used.size * TILE_SIZE)
