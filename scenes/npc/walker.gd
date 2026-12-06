# res://scenes/npc/walker.gd
class_name Walker
extends Node2D
## A passer-by. Strolls left and right, stops now and then to look about,
## and mutters when the player is near (stopping to stare while they do).

const WALK_SPEED: float = 30.0
const MUTTER_RANGE: float = 32.0
const MUTTER_SECONDS: float = 3.0
const MUTTER_COOLDOWN: float = 10.0
const PAUSE_CHANCE: float = 0.25      # each second of walking
const PAUSE_SECONDS: Vector2 = Vector2(1.0, 3.0)

@export var texture: Texture2D
@export var patrol_distance: float = 80.0

var _home_x: float = 0.0
var _direction: float = 1.0
var _pause_left: float = 0.0
var _mutter_left: float = 0.0
var _cooldown_left: float = 0.0

@onready var _sprite: Sprite2D = $Sprite
@onready var _motion: BodyMotion = $Motion
@onready var _bubble: SpeechBubble = $Bubble


func _ready() -> void:
	if texture != null:
		_sprite.texture = texture
	set_home(position)


func set_home(home: Vector2) -> void:
	position = home
	_home_x = home.x


func _process(delta: float) -> void:
	if GameState.mode != GameState.Mode.EXPLORE:
		return
	_update_mutter(delta)
	if _mutter_left > 0.0:
		return
	if _pause_left > 0.0:
		_pause_left -= delta
		return
	_walk(delta)


func _walk(delta: float) -> void:
	position.x += _direction * WALK_SPEED * delta
	if absf(position.x - _home_x) >= patrol_distance:
		position.x = _home_x + signf(position.x - _home_x) * patrol_distance
		_direction = -_direction
	if randf() < PAUSE_CHANCE * delta:
		_pause_left = randf_range(PAUSE_SECONDS.x, PAUSE_SECONDS.y)
		_motion.face(-_direction)


func _update_mutter(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	if _mutter_left > 0.0:
		_mutter_left -= delta
		return
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if _cooldown_left > 0.0 or player == null:
		return
	if player.global_position.distance_to(global_position) <= MUTTER_RANGE:
		_motion.face(player.global_position.x - global_position.x)
		_bubble.say(DataStore.get_bark(), MUTTER_SECONDS)
		_mutter_left = MUTTER_SECONDS
		_cooldown_left = MUTTER_COOLDOWN
