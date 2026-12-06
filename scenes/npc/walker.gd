# res://scenes/npc/walker.gd
class_name Walker
extends Node2D
## A passer-by. Strolls left and right, and mutters when the player is near.

const WALK_SPEED: float = 30.0
const MUTTER_RANGE: float = 32.0
const MUTTER_SECONDS: float = 3.0
const MUTTER_COOLDOWN: float = 10.0

@export var texture: Texture2D
@export var patrol_distance: float = 80.0

var _home_x: float = 0.0
var _direction: float = 1.0
var _mutter_left: float = 0.0
var _cooldown_left: float = 0.0

@onready var _sprite: Sprite2D = $Sprite
@onready var _bark: Label = $Bark


func _ready() -> void:
	if texture != null:
		_sprite.texture = texture
	_bark.hide()
	set_home(position)


func set_home(home: Vector2) -> void:
	position = home
	_home_x = home.x


func _process(delta: float) -> void:
	if GameState.mode != GameState.Mode.EXPLORE:
		return
	_walk(delta)
	_update_mutter(delta)


func _walk(delta: float) -> void:
	position.x += _direction * WALK_SPEED * delta
	if absf(position.x - _home_x) >= patrol_distance:
		position.x = _home_x + signf(position.x - _home_x) * patrol_distance
		_direction = -_direction
	_sprite.flip_h = _direction < 0.0


func _update_mutter(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	if _mutter_left > 0.0:
		_mutter_left -= delta
		_bark.visible = _mutter_left > 0.0
		return
	if _cooldown_left == 0.0 and _player_is_near():
		_bark.text = DataStore.get_bark()
		_bark.show()
		_mutter_left = MUTTER_SECONDS
		_cooldown_left = MUTTER_COOLDOWN


func _player_is_near() -> bool:
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	return player != null and player.global_position.distance_to(global_position) <= MUTTER_RANGE
