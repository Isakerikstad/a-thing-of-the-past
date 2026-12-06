# res://scenes/ui/speech_bubble.gd
class_name SpeechBubble
extends Node2D
## A small speech bubble over someone's head. Pops in, types the line,
## waits, then shrinks away.

const LINE_LETTERS: int = 24
const HEAD_HEIGHT: float = 30.0
const LETTERS_PER_SECOND: float = 40.0

var _tween: Tween

@onready var _panel: PanelContainer = $Panel
@onready var _label: Label = $Panel/Label


func _ready() -> void:
	hide()
	Events.dialogue_requested.connect(_on_dialogue_requested)


func is_talking() -> bool:
	return visible


## Shows text for this many seconds (typing time included).
func say(text: String, seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	_label.text = _wrap(text)
	_panel.size = Vector2.ZERO
	var size: Vector2 = _panel.get_combined_minimum_size()
	_panel.size = size
	_panel.position = Vector2(-size.x / 2.0, -size.y)
	position.y = -HEAD_HEIGHT
	scale = Vector2(0.2, 0.2)
	_label.visible_ratio = 0.0
	show()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_label, "visible_ratio", 1.0, text.length() / LETTERS_PER_SECOND)
	_tween.tween_interval(maxf(seconds - text.length() / LETTERS_PER_SECOND, 0.5))
	_tween.tween_property(self, "scale", Vector2(0.0, 0.0), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_tween.tween_callback(hide)


func _on_dialogue_requested(_lines: Array) -> void:
	hush()


func hush() -> void:
	if _tween != null:
		_tween.kill()
	hide()


## Breaks the text into short lines at spaces.
func _wrap(text: String) -> String:
	var lines: PackedStringArray = []
	var current: String = ""
	for word: String in text.split(" "):
		if not current.is_empty() and current.length() + 1 + word.length() > LINE_LETTERS:
			lines.append(current)
			current = word
		else:
			current = word if current.is_empty() else current + " " + word
	lines.append(current)
	return "\n".join(lines)
