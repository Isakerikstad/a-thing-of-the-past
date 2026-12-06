# res://scenes/ui/dialogue_box.gd
extends PanelContainer
## World text box. Types each line at 45 letters/s. Interact finishes the
## line, then moves to the next.

const LETTERS_PER_SECOND: float = 45.0

var _lines: Array = []
var _index: int = 0
var _shown: float = 0.0
var _previous_mode: GameState.Mode = GameState.Mode.EXPLORE

@onready var _name_label: Label = $Margin/Rows/NameLabel
@onready var _text_label: Label = $Margin/Rows/TextLabel


func _ready() -> void:
	hide()
	Events.dialogue_requested.connect(_on_dialogue_requested)


func _process(delta: float) -> void:
	if not visible or _is_line_done():
		return
	_shown += LETTERS_PER_SECOND * delta
	_text_label.visible_characters = int(_shown)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	if _is_line_done():
		_show_line(_index + 1)
	else:
		_text_label.visible_characters = -1


func _on_dialogue_requested(lines: Array) -> void:
	if GameState.mode != GameState.Mode.EXPLORE or lines.is_empty():
		return
	_previous_mode = GameState.mode
	GameState.mode = GameState.Mode.DIALOGUE
	_lines = lines
	show()
	_show_line(0)


func _show_line(index: int) -> void:
	if index >= _lines.size():
		_close()
		return
	_index = index
	var line: Dictionary = _lines[index]
	_name_label.text = DataStore.get_speaker_name(str(line.get("speaker", "")))
	_text_label.text = str(line.get("text", ""))
	_shown = 0.0
	_text_label.visible_characters = 0


func _is_line_done() -> bool:
	var count: int = _text_label.visible_characters
	return count < 0 or count >= _text_label.get_total_character_count()


func _close() -> void:
	hide()
	_lines = []
	GameState.mode = _previous_mode
	Events.dialogue_finished.emit()
