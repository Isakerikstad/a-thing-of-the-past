# res://scenes/cutaways/cutaway_text_box.gd
class_name CutawayTextBox
extends Panel
## Text box for cutaways. 45 letters a second. Press interact to finish
## the line, press again for the next one.

signal line_started(line: Dictionary)
signal _advance_pressed

const LETTERS_PER_SECOND: float = 45.0

var speaker_names: Dictionary = {}
var _typing: bool = false
var _tween: Tween

@onready var _name_label: Label = $NameLabel
@onready var _text_label: Label = $TextLabel


func _ready() -> void:
	hide()


## Shows each line in turn and returns when the last one is dismissed.
func play_lines(lines: Array) -> void:
	show()
	for line: Variant in lines:
		if line is Dictionary:
			await _show_line(line)
	hide()


func _show_line(line: Dictionary) -> void:
	line_started.emit(line)
	var speaker: String = str(line.get("speaker", ""))
	_name_label.text = str(speaker_names.get(speaker, speaker.capitalize()))
	_text_label.text = str(line.get("text", ""))
	_text_label.visible_characters = 0
	var letters: int = _text_label.text.length()
	_typing = true
	_tween = create_tween()
	_tween.tween_property(_text_label, "visible_characters", letters, letters / LETTERS_PER_SECOND)
	_tween.finished.connect(_finish_typing)
	await _advance_pressed


func _finish_typing() -> void:
	if _tween:
		_tween.kill()
	_text_label.visible_characters = -1
	_typing = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	if _typing:
		_finish_typing()
	else:
		_advance_pressed.emit()
