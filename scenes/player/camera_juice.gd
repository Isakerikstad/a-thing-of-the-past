# res://scenes/player/camera_juice.gd
extends Camera2D
## Follows the player softly. Leans in towards whoever you talk to and
## shakes when something jolts the screen.

const TALK_ZOOM: float = 2.5
const NORMAL_ZOOM: float = 2.0
const TALK_LEAN: float = 0.5          # how far towards the speaker
const EASE_SECONDS: float = 0.35
const SHAKE_DECAY: float = 18.0       # pixels a second

var _lean: Vector2 = Vector2.ZERO
var _shake: float = 0.0
var _tween: Tween


func _ready() -> void:
	Events.talk_started.connect(_on_talk_started)
	Events.dialogue_finished.connect(_on_dialogue_finished)
	Events.shake_requested.connect(_on_shake_requested)


func _process(delta: float) -> void:
	_shake = maxf(_shake - SHAKE_DECAY * delta, 0.0)
	var jitter: Vector2 = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake
	offset = _lean + jitter.round()


func _on_talk_started(person: Node2D) -> void:
	var player: Node2D = get_parent() as Node2D
	_ease_to((person.global_position - player.global_position) * TALK_LEAN + Vector2(0.0, 16.0), TALK_ZOOM)


func _on_dialogue_finished() -> void:
	_ease_to(Vector2.ZERO, NORMAL_ZOOM)


func _on_shake_requested(strength: float) -> void:
	_shake = maxf(_shake, strength)


func _ease_to(lean: Vector2, zoom_level: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "_lean", lean, EASE_SECONDS)
	_tween.parallel().tween_property(self, "zoom", Vector2(zoom_level, zoom_level), EASE_SECONDS)
