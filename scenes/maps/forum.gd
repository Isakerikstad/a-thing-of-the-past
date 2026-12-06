extends CityMap
## The Forum, AD 175: a big square of temples, courts and statues, walkable
## all round. You come in from the Argiletum. Painted by
## tools/onion_street/forum.py (run tools/onion_street/build.py).

const STREET_LIFE_PATH: String = "res://scenes/maps/street_life.tscn"


func _ready() -> void:
	if ResourceLoader.exists(STREET_LIFE_PATH):
		var life_scene: PackedScene = load(STREET_LIFE_PATH)
		var life: Node2D = life_scene.instantiate()
		_entities.add_child(life)
		life.set_area(get_pixel_rect())
