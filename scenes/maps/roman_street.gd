# res://scenes/maps/roman_street.gd
extends Node2D
## Onion Street, 100x48 tiles. North side, west to east: Asellina's tavern,
## Crispus's lamp shop, bakery, the arcade on the square, fuller, Hermeros's
## door. The crossroads square has the fountain and the shrine. A back lane
## runs behind the south houses. Painted by tools/onion_street/build.py.

const TILE_SIZE: int = 16
const STREET_PEOPLE_PATH: String = "res://scenes/npc/street_people.tscn"
const STREET_LIFE_PATH: String = "res://scenes/maps/street_life.tscn"

@onready var _ground: TileMapLayer = $Ground
@onready var _walls: TileMapLayer = $Walls
@onready var _entities: Node2D = $Entities
@onready var _spawn_point: Marker2D = $SpawnPoint
@onready var _spots: Node2D = $Spots


func _ready() -> void:
	if ResourceLoader.exists(STREET_PEOPLE_PATH):
		var people_scene: PackedScene = load(STREET_PEOPLE_PATH)
		_entities.add_child(people_scene.instantiate())
	if ResourceLoader.exists(STREET_LIFE_PATH):
		var life_scene: PackedScene = load(STREET_LIFE_PATH)
		var life: Node2D = life_scene.instantiate()
		_entities.add_child(life)
		life.set_area(get_pixel_rect())


func get_spawn_position() -> Vector2:
	return _spawn_point.position


func get_entities() -> Node2D:
	return _entities


## Feet position of a named spot (CrispusSpot, ExtraPath1, ...), or ZERO.
func get_spot(spot_name: String) -> Vector2:
	var spot: Marker2D = _spots.get_node_or_null(spot_name) as Marker2D
	if spot == null:
		return Vector2.ZERO
	return spot.position


func get_pixel_rect() -> Rect2i:
	var used: Rect2i = _ground.get_used_rect().merge(_walls.get_used_rect())
	return Rect2i(used.position * TILE_SIZE, used.size * TILE_SIZE)
