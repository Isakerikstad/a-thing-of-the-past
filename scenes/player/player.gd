# res://scenes/player/player.gd
class_name Player
extends CharacterBody2D
## Four-direction overworld movement and interaction.

const WALK_SPEED: float = 60.0
const RUN_SPEED: float = 120.0
const INTERACT_REACH: float = 20.0

var _facing: Vector2 = Vector2.DOWN

@onready var _interact_ray: RayCast2D = $InteractRay


func _physics_process(_delta: float) -> void:
	var direction: Vector2 = _read_direction()
	if direction != Vector2.ZERO:
		_facing = direction
		_interact_ray.target_position = _facing * INTERACT_REACH
	var speed: float = RUN_SPEED if Input.is_action_pressed("run") else WALK_SPEED
	velocity = direction * speed
	move_and_slide()


func _read_direction() -> Vector2:
	var raw: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if raw == Vector2.ZERO:
		return Vector2.ZERO
	if absf(raw.x) > absf(raw.y):
		return Vector2(signf(raw.x), 0.0)
	return Vector2(0.0, signf(raw.y))
