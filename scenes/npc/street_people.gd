# res://scenes/npc/street_people.gd
extends Node2D
## Everyone on the street. Moves each person to their spot on the map,
## if the map has one. Otherwise they stay where this scene put them.

const SPOTS: Dictionary = {
	"Crispus": "CrispusSpot",
	"Asellina": "AsellinaSpot",
	"Scaurus": "ScaurusSpot",
	"Hermeros": "HermerosSpot",
	"Fannius": "FanniusSpot",
	"Lollia": "LolliaSpot",
	"Ursus": "UrsusSpot",
	"Fuller": "FullerSpot",
	"Doctor": "DoctorSpot",
	"Walker1": "ExtraPath1",
	"Walker2": "ExtraPath2",
	"Walker3": "ExtraPath3",
}


func _ready() -> void:
	var map: Node = _find_map()
	if map == null:
		return
	for person: Node2D in get_children():
		var spot: Vector2 = map.get_spot(str(SPOTS.get(person.name, "")))
		if spot == Vector2.ZERO:
			continue
		if person is Walker:
			(person as Walker).set_home(spot)
		else:
			person.position = spot


func _find_map() -> Node:
	var node: Node = get_parent()
	while node != null and not node.has_method("get_spot"):
		node = node.get_parent()
	return node
