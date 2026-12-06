# res://scenes/cutaways/cutaway_layer.gd
class_name CutawayLayer
extends Sprite2D
## One painted layer. Parallax: Sky 0.1, Far 0.3, Mid 0.6, Actor 1.0, Front 1.5.

@export var parallax: float = 1.0

var base_position: Vector2
var base_scale: Vector2


func _ready() -> void:
	base_position = position
	base_scale = scale
