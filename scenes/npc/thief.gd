# res://scenes/npc/thief.gd
class_name Thief
extends CharacterBody2D
## A pickpocket. Bumps into you, takes some of your purse and runs. Catch
## him (run with Shift) before he gets away and you get it back, plus a
## little extra. He shouts rude things over his shoulder.

signal finished(caught: bool, stolen: int)

const RUN_SPEED: float = 118.0        # walking can't catch him, running can
const ESCAPE_SECONDS: float = 11.0
const CATCH_PX: float = 14.0
const TURN_GAP: Vector2 = Vector2(0.6, 1.4)
const TAUNT_GAP: float = 2.5
const STUCK_SPEED: float = 20.0

var stolen: int = 0
var _left: float = ESCAPE_SECONDS
var _turn_left: float = 0.0
var _taunt_left: float = 0.8
var _direction: Vector2 = Vector2.RIGHT
var _over: bool = false

@onready var _sprite: Sprite2D = $Sprite
@onready var _bubble: SpeechBubble = $Bubble
@onready var _motion: BodyMotion = $Motion


func _physics_process(delta: float) -> void:
	if _over or GameState.mode != GameState.Mode.EXPLORE:
		velocity = Vector2.ZERO
		return
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	if player.global_position.distance_to(global_position) <= CATCH_PX and _left < ESCAPE_SECONDS - 0.3:
		_end(true)
		return
	_left -= delta
	if _left <= 0.0:
		_end(false)
		return
	_steer(player, delta)
	velocity = _direction * RUN_SPEED
	move_and_slide()
	_sprite.flip_h = velocity.x < 0.0
	_update_taunt(delta)


## Mostly away from you, with a zig now and then. Turns when he hits a wall.
func _steer(player: Node2D, delta: float) -> void:
	_turn_left -= delta
	var away: Vector2 = (global_position - player.global_position).normalized()
	var stuck: bool = get_real_velocity().length() < STUCK_SPEED and _turn_left < TURN_GAP.x / 2.0
	if _turn_left > 0.0 and not stuck:
		return
	_turn_left = randf_range(TURN_GAP.x, TURN_GAP.y)
	var options: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]
	options.shuffle()
	var best: Vector2 = options[0]
	for option: Vector2 in options:
		if option == _direction and stuck:
			continue
		if not test_move(global_transform, option * 12.0) and option.dot(away) > best.dot(away):
			best = option
	_direction = best


func _update_taunt(delta: float) -> void:
	_taunt_left -= delta
	if _taunt_left > 0.0:
		return
	_taunt_left = TAUNT_GAP
	_bubble.say(DataStore.pick_fun("thief", "taunts"), 1.6)


func _end(caught: bool) -> void:
	_over = true
	_bubble.hush()
	finished.emit(caught, stolen)
	var tween: Tween = create_tween()
	if caught:
		_motion.hop(6.0)
		tween.tween_interval(0.4)
	tween.tween_property(self, "modulate:a", 0.0, 0.4)
	tween.tween_callback(queue_free)
