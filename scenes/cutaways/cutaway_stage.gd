# res://scenes/cutaways/cutaway_stage.gd
class_name CutawayStage
extends Node2D
## Moves the painted layers. Pan and zoom hit each layer by its parallax.

const VIEW_CENTER: Vector2 = Vector2(320.0, 180.0)
const PAN_MAX: Vector2 = Vector2(24.0, 12.0)
const ZOOM_DRIFT: float = 1.08
const ZOOM_PUNCH: float = 1.18
const PUNCH_TIME: float = 0.12

var pan: Vector2 = Vector2.ZERO
var zoom: float = 1.0
var shake: float = 0.0
var _camera_tween: Tween


func _process(_delta: float) -> void:
	var jolt: Vector2 = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	for child: Node in get_children():
		var layer: CutawayLayer = child as CutawayLayer
		if layer:
			_place(layer, jolt)


func _place(layer: CutawayLayer, jolt: Vector2) -> void:
	var grow: float = 1.0 + (zoom - 1.0) * layer.parallax
	var from_center: Vector2 = layer.base_position - VIEW_CENTER
	layer.position = VIEW_CENTER + from_center * grow + (pan + jolt) * layer.parallax
	layer.scale = layer.base_scale * grow


## Slow drift in over the length of the scene.
func drift_in(seconds: float, toward: Vector2) -> void:
	_camera_tween = _new_tween()
	_camera_tween.tween_property(self, "zoom", ZOOM_DRIFT, seconds)
	_camera_tween.parallel().tween_property(self, "pan", toward.clamp(-PAN_MAX, PAN_MAX), seconds)


## Fast punch in for "alarmed" lines.
func punch_in() -> void:
	_camera_tween = _new_tween()
	_camera_tween.tween_property(self, "zoom", ZOOM_PUNCH, PUNCH_TIME)


func _new_tween() -> Tween:
	if _camera_tween:
		_camera_tween.kill()
	var tween: Tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	return tween
