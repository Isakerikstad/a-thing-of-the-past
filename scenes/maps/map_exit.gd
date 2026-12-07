extends Area2D
## A door or a district edge. When the player stands in it and walks the
## right way, Main fades to black and loads target_map, with the player at
## target_spot. The direction check stops you falling in by brushing past.
## With needs_flag set, the door stays locked (and says so) until that
## story flag is in GameState.flags.

@export var size: Vector2 = Vector2(16, 16)
@export var target_map: String = ""
@export var target_spot: String = ""
## Which way you must walk to go through, e.g. (0, -1) for a door you face.
@export var direction: Vector2 = Vector2.ZERO
@export var needs_flag: String = ""

var _player_inside: bool = false
var _used: bool = false
var _told_locked: bool = false

@onready var _shape: CollisionShape2D = $Shape


func _ready() -> void:
	add_to_group("map_exits")
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _physics_process(_delta: float) -> void:
	if not _player_inside or _used or GameState.mode != GameState.Mode.EXPLORE:
		return
	var walking: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if direction != Vector2.ZERO and walking.dot(direction) <= 0.5:
		return
	if not needs_flag.is_empty() and not GameState.flags.has(needs_flag):
		if not _told_locked:
			_told_locked = true
			Events.dialogue_requested.emit(DataStore.get_locked_lines(target_map))
		return
	_used = true
	Events.map_exit_entered.emit(target_map, target_spot)


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		_player_inside = true


func _on_body_exited(body: Node2D) -> void:
	if body is Player:
		_player_inside = false
		_told_locked = false
