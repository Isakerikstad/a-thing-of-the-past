# res://scenes/npc/robber.gd
class_name Robber
extends CharacterBody2D
## The man with the knife. Walks up to you shouting, and stands there while
## you talk. Afterwards he strolls off (you paid), runs off (you won, or got
## away) or stays, gloating (you lost). RobberSpawner tells him which.

signal arrived

const WALK_SPEED: float = 80.0
const STOP_PX: float = 18.0
const GIVE_UP_SECONDS: float = 2.5    # stuck behind a cart: talk from there
const STROLL_SPEED: float = 40.0
const FLEE_SPEED: float = 150.0
const LEAVE_SECONDS: float = 2.2
const FADE_SECONDS: float = 0.4

var _walking_up: bool = true
var _left: float = GIVE_UP_SECONDS
var _leave_velocity: Vector2 = Vector2.ZERO

@onready var _sprite: Sprite2D = $Sprite
@onready var _bubble: SpeechBubble = $Bubble
@onready var _motion: BodyMotion = $Motion


func _ready() -> void:
	_motion.speaker_id = "robber"


func _physics_process(delta: float) -> void:
	if _leave_velocity != Vector2.ZERO:
		velocity = _leave_velocity
		move_and_slide()
		return
	if not _walking_up:
		return
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var to_player: Vector2 = player.global_position - global_position
	_left -= delta
	if to_player.length() <= STOP_PX or _left <= 0.0:
		_walking_up = false
		_motion.face(to_player.x)
		arrived.emit()
		return
	velocity = to_player.normalized() * WALK_SPEED
	move_and_slide()


func shout(text: String) -> void:
	_bubble.say(text, 1.6)


## Leaves, away from the player: strolling if he got paid, running if not.
func leave(running: bool) -> void:
	_walking_up = false
	_bubble.hush()
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var away: Vector2 = Vector2.RIGHT
	if player != null and player.global_position.distance_to(global_position) > 1.0:
		away = (global_position - player.global_position).normalized()
	_leave_velocity = away * (FLEE_SPEED if running else STROLL_SPEED)
	if running:
		_motion.hop(6.0)
	var tween: Tween = create_tween()
	tween.tween_interval(LEAVE_SECONDS)
	tween.tween_property(self, "modulate:a", 0.0, FADE_SECONDS)
	tween.tween_callback(queue_free)


## Won the fight: a happy little hop over your body.
func gloat() -> void:
	_motion.hop(5.0)
