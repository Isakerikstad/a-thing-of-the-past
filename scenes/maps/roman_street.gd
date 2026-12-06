extends CityMap
## Onion Street, 100x48 tiles. North side, west to east: Asellina's tavern,
## Crispus's lamp shop, bakery, the arcade on the square, fuller, Hermeros's
## door. The crossroads square has the fountain and the shrine. A back lane
## runs behind the south houses. An arch south of the square leads to the
## Argiletum. Painted by tools/onion_street/build.py.

const STREET_PEOPLE_PATH: String = "res://scenes/npc/street_people.tscn"


func _ready() -> void:
	if ResourceLoader.exists(STREET_PEOPLE_PATH):
		var people_scene: PackedScene = load(STREET_PEOPLE_PATH)
		_entities.add_child(people_scene.instantiate())
