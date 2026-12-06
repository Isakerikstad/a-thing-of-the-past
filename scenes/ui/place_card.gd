extends Label
## The name of the place, shown for a moment when you arrive.

const FADE_IN_SECONDS: float = 0.4
const HOLD_SECONDS: float = 1.6
const FADE_OUT_SECONDS: float = 0.6

var _tween: Tween = null


func _ready() -> void:
	modulate.a = 0.0


func show_place(place_name: String) -> void:
	if place_name.is_empty():
		return
	text = place_name
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, FADE_IN_SECONDS)
	_tween.tween_interval(HOLD_SECONDS)
	_tween.tween_property(self, "modulate:a", 0.0, FADE_OUT_SECONDS)
