# res://scenes/player/player.gd
class_name Player
extends CharacterBody2D
## Four-direction overworld movement and interaction.

const WALK_SPEED: float = 90.0
const RUN_SPEED: float = 160.0
const INTERACT_REACH: float = 20.0

var _facing: Vector2 = Vector2.DOWN
var _target: Npc = null

@onready var _interact_ray: RayCast2D = $InteractRay


func _ready() -> void:
	add_to_group("player")


func _physics_process(_delta: float) -> void:
	if GameState.mode != GameState.Mode.EXPLORE:
		velocity = Vector2.ZERO
		_set_target(null)
		return
	var direction: Vector2 = _read_direction()
	if direction != Vector2.ZERO:
		_facing = direction
		_interact_ray.target_position = _facing * INTERACT_REACH
	var speed: float = RUN_SPEED * Buffs.run_factor() if Input.is_action_pressed("run") else WALK_SPEED
	velocity = direction * speed
	move_and_slide()
	_interact_ray.force_raycast_update()
	_set_target(_find_target())


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact") or _target == null:
		return
	if GameState.mode != GameState.Mode.EXPLORE:
		return
	get_viewport().set_input_as_handled()
	_target.interact()


func _read_direction() -> Vector2:
	var raw: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if raw == Vector2.ZERO:
		return Vector2.ZERO
	if absf(raw.x) > absf(raw.y):
		return Vector2(signf(raw.x), 0.0)
	return Vector2(0.0, signf(raw.y))


func _find_target() -> Npc:
	if not _interact_ray.is_colliding():
		return null
	var area: Area2D = _interact_ray.get_collider() as Area2D
	return area.get_parent() as Npc if area != null else null


func _set_target(npc: Npc) -> void:
	if npc == _target:
		return
	if is_instance_valid(_target):
		_target.set_prompt_visible(false)
	_target = npc
	if _target != null:
		_target.set_prompt_visible(true)
