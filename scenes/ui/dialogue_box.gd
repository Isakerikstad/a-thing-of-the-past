# res://scenes/ui/dialogue_box.gd
extends PanelContainer
## World text box. Types each line at 45 letters/s, with a short breath at
## commas and full stops and a voice blip per letter (each person has their
## own pitch). Interact finishes the line, then moves to the next.

const LETTERS_PER_SECOND: float = 45.0
const STOP_PAUSE: float = 0.22        # after . ! ?
const COMMA_PAUSE: float = 0.09
const BLIP_EVERY: int = 2             # letters per blip
const ALARM_SHAKE_PX: float = 3.0
const OPEN_SECONDS: float = 0.15
## Voice pitch per speaker. Others use 1.0.
const VOICE_PITCH: Dictionary = {
	"player": 1.0, "crispus": 0.8, "asellina": 1.15, "scaurus": 0.9,
	"hermeros": 0.7, "stranger": 0.85, "fannius": 1.05, "lollia": 1.3, "tertius": 0.75,
	"ursus": 0.6, "fuller": 0.95, "doctor": 1.1, "narrator": 0.0,
	"gallus": 0.95, "felix": 0.75, "myrtale": 1.2, "tertulla": 1.1,
}
## Name colours from the palette, so each voice looks different.
const NAME_COLOR: Dictionary = {
	"player": Color("#8FBCC4"), "crispus": Color("#EBC873"), "asellina": Color("#D98656"),
	"scaurus": Color("#DCC7A0"), "hermeros": Color("#A32E2B"), "fannius": Color("#A3A557"),
	"lollia": Color("#D9A173"), "ursus": Color("#B9573A"), "fuller": Color("#F4E9D0"),
	"doctor": Color("#868892"), "gallus": Color("#CF9A3B"), "felix": Color("#8FBCC4"),
	"myrtale": Color("#B89F7E"), "tertulla": Color("#A32E2B"),
	"doctor": Color("#868892"), "tertius": Color("#6B7338"),
}

var _lines: Array = []
var _index: int = 0
var _shown: float = 0.0
var _pause_left: float = 0.0
var _speaker: String = ""
var _rest_position: Vector2
var _previous_mode: GameState.Mode = GameState.Mode.EXPLORE

@onready var _name_label: Label = $Margin/Rows/NameLabel
@onready var _text_label: Label = $Margin/Rows/TextLabel
@onready var _arrow: Polygon2D = $Arrow


func _ready() -> void:
	hide()
	_rest_position = position
	pivot_offset = size / 2.0
	Events.dialogue_requested.connect(_on_dialogue_requested)


func _process(delta: float) -> void:
	if not visible:
		return
	_arrow.visible = _is_line_done()
	_arrow.position.y = size.y - 10.0 + absf(sin(Time.get_ticks_msec() / 180.0)) * 3.0
	if _is_line_done():
		return
	if _pause_left > 0.0:
		_pause_left -= delta
		return
	var before: int = int(_shown)
	_shown += LETTERS_PER_SECOND * delta
	var now: int = mini(int(_shown), _text_label.get_total_character_count())
	_text_label.visible_characters = now
	if now > before:
		_on_letters_shown(before, now)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	if _is_line_done():
		Sfx.play_ui(self, Sfx.TICK, -10.0)
		_show_line(_index + 1)
	else:
		_text_label.visible_characters = -1


func _on_dialogue_requested(lines: Array) -> void:
	if GameState.mode != GameState.Mode.EXPLORE or lines.is_empty():
		return
	_previous_mode = GameState.mode
	GameState.mode = GameState.Mode.DIALOGUE
	_lines = lines
	_pop_in()
	_show_line(0)


func _show_line(index: int) -> void:
	if index >= _lines.size():
		_close()
		return
	_index = index
	var line: Dictionary = _lines[index]
	_speaker = str(line.get("speaker", ""))
	var mood: String = str(line.get("mood", "neutral"))
	_name_label.text = DataStore.get_speaker_name(_speaker)
	_name_label.add_theme_color_override("font_color", NAME_COLOR.get(_speaker, Color("#EBC873")))
	_text_label.text = str(line.get("text", ""))
	_shown = 0.0
	_pause_left = 0.0
	_text_label.visible_characters = 0
	Events.line_started.emit(_speaker, mood)
	if mood == "alarmed":
		_shake()


## Voice blips and little breaths at punctuation.
func _on_letters_shown(before: int, now: int) -> void:
	var text: String = _text_label.text
	var last: String = text[now - 1]
	if last in [".", "!", "?"] and now < text.length():
		_pause_left = STOP_PAUSE
	elif last == ",":
		_pause_left = COMMA_PAUSE
	var pitch: float = float(VOICE_PITCH.get(_speaker, 1.0))
	if pitch > 0.0 and last != " " and now / BLIP_EVERY != before / BLIP_EVERY:
		Sfx.play_ui(self, Sfx.TALK_BLIP, -12.0, pitch * randf_range(0.94, 1.06))


func _is_line_done() -> bool:
	var count: int = _text_label.visible_characters
	return count < 0 or count >= _text_label.get_total_character_count()


func _pop_in() -> void:
	show()
	Sfx.play_ui(self, Sfx.BOX_OPEN, -6.0)
	position = _rest_position + Vector2(0.0, 12.0)
	modulate.a = 0.0
	var tween: Tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position", _rest_position, OPEN_SECONDS)
	tween.parallel().tween_property(self, "modulate:a", 1.0, OPEN_SECONDS)


func _shake() -> void:
	Events.shake_requested.emit(ALARM_SHAKE_PX)
	var tween: Tween = create_tween()
	for x: float in [4.0, -4.0, 2.0, -2.0, 0.0]:
		tween.tween_property(self, "position:x", _rest_position.x + x, 0.04)


func _close() -> void:
	hide()
	position = _rest_position
	_lines = []
	GameState.mode = _previous_mode
	Events.dialogue_finished.emit()
