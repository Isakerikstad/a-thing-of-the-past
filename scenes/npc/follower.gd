# res://scenes/npc/follower.gd
class_name Follower
extends Node2D
## One of your followers (the politics path). Walks to the point on your
## trail that FollowerTrain gives it, a bit behind you, never quite in
## step. Says what it thinks of you now and then.

const CATCH_UP_SPEED: float = 175.0
const EASE_PX: float = 10.0           # slows down this close to its point
const SAY_SECONDS: float = 3.5

var target: Vector2 = Vector2.ZERO

@onready var _sprite: Sprite2D = $Sprite
@onready var _motion: BodyMotion = $Motion
@onready var _bubble: SpeechBubble = $Bubble


## The dog uses one frame of the dog prop; people use a passer-by sprite.
func set_look(texture: Texture2D, is_dog: bool, tint: Color) -> void:
	_sprite.texture = texture
	_sprite.modulate = tint
	if is_dog:
		_sprite.offset = Vector2(0.0, -5.0)
		_motion.shadow_radius = 5.0


func _process(delta: float) -> void:
	if GameState.mode != GameState.Mode.EXPLORE or target == Vector2.ZERO:
		return
	var to_target: Vector2 = target - position
	var distance: float = to_target.length()
	if distance < 0.5:
		return
	var speed: float = CATCH_UP_SPEED * clampf(distance / EASE_PX, 0.15, 1.0)
	position += to_target.limit_length(minf(speed * delta, distance))


func jump_to(point: Vector2) -> void:
	position = point
	target = point


func say(text: String) -> void:
	if not text.is_empty() and not _bubble.is_talking():
		_bubble.say(text, SAY_SECONDS)
		_motion.hop(3.0)


func is_talking() -> bool:
	return _bubble.is_talking()
