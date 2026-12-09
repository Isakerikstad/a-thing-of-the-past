# res://scenes/ui/dialogue_box.gd
extends PanelContainer
## World text box. Types each line at 45 letters/s, with a short breath at
## commas and full stops and a voice blip per letter (each person has their
## own pitch). Interact finishes the line, then moves to the next.
## A {"choices": [...]} entry shows up to four answers: up and down pick,
## interact chooses. The chosen answer's lines play next. A choice with
## "tone" (act, ask, truth, rude) gets a small tag in front, so you can see
## when you are pretending. With four answers the name row hides to fit.
## Beside the name,
## five pips show how much that person trusts you.

const LETTERS_PER_SECOND: float = 45.0
const STOP_PAUSE: float = 0.22        # after . ! ?
const COMMA_PAUSE: float = 0.09
const BLIP_EVERY: int = 2             # letters per blip
const ALARM_SHAKE_PX: float = 3.0
const OPEN_SECONDS: float = 0.15
const CHOICE_FONT_SIZE: int = 14
## More answers than this and the name row makes room.
const CHOICES_WITH_NAME: int = 3
const PIP_SIZE: Vector2 = Vector2(5.0, 5.0)
const GOLD: Color = Color("#EBC873")
const CREAM_DIM: Color = Color("#A89F8C")
const PIP_EMPTY: Color = Color("#3D2A2E")
## Speakers without trust pips.
const NO_PIPS: Array[String] = ["player", "narrator", "stranger", "robber", "crowd", "herald"]
## Voice pitch per speaker. Others use 1.0.
const VOICE_PITCH: Dictionary = {
	"player": 1.0, "crispus": 0.8, "asellina": 1.15, "scaurus": 0.9,
	"hermeros": 0.7, "stranger": 0.85, "fannius": 1.05, "lollia": 1.3, "tertius": 0.75,
	"ursus": 0.6, "fuller": 0.95, "doctor": 1.1, "narrator": 0.0,
	"gallus": 0.95, "felix": 0.75, "myrtale": 1.2, "tertulla": 1.1,
	"lucilla": 1.2, "vettius": 0.7, "ferox": 0.55, "vibia": 1.1, "galla": 1.0,
	"nauta": 0.8, "amazonia": 1.05, "pugnax": 0.65, "dexter": 1.15,
	"robber": 0.7, "diocles": 1.05, "syrus": 1.2, "pansa": 0.6, "opimia": 1.35, "celadus": 0.75,
	"bibulus": 0.85, "lentulus": 0.9, "strabo": 0.6, "consul": 0.8, "herald": 1.25, "crowd": 1.0,
	"praetor": 0.75, "sabinus": 0.9, "custos": 0.6, "gavius": 1.1, "rufio": 1.2, "vigiles": 0.85,
	"modestus": 0.68, "huvishka": 0.78, "nanaivandak": 0.92, "galen": 1.08,
}
## Name colours from the palette, so each voice looks different.
const NAME_COLOR: Dictionary = {
	"player": Color("#8FBCC4"), "crispus": Color("#EBC873"), "asellina": Color("#D98656"),
	"scaurus": Color("#DCC7A0"), "hermeros": Color("#A32E2B"), "fannius": Color("#A3A557"),
	"lollia": Color("#D9A173"), "ursus": Color("#B9573A"), "fuller": Color("#F4E9D0"),
	"doctor": Color("#868892"), "gallus": Color("#CF9A3B"), "felix": Color("#8FBCC4"),
	"myrtale": Color("#B89F7E"), "tertulla": Color("#A32E2B"), "tertius": Color("#6B7338"),
	"lucilla": Color("#8FBCC4"), "vettius": Color("#F4E9D0"), "ferox": Color("#868892"),
	"vibia": Color("#D98656"), "galla": Color("#868892"), "nauta": Color("#A86F48"),
	"amazonia": Color("#A32E2B"), "pugnax": Color("#B89F7E"), "dexter": Color("#A3A557"),
	"robber": Color("#868892"), "diocles": Color("#DCC7A0"), "syrus": Color("#8FBCC4"),
	"pansa": Color("#3C7391"), "opimia": Color("#A32E2B"), "celadus": Color("#D98656"),
	"bibulus": Color("#D98656"), "lentulus": Color("#CF9A3B"), "strabo": Color("#DCC7A0"),
	"consul": Color("#A32E2B"), "herald": Color("#8FBCC4"), "crowd": Color("#B89F7E"),
	"praetor": Color("#F4E9D0"), "sabinus": Color("#EBC873"), "custos": Color("#868892"),
	"gavius": Color("#DCC7A0"), "rufio": Color("#3C7391"),
	"modestus": Color("#F4E9D0"), "huvishka": Color("#3C7391"), "nanaivandak": Color("#B9573A"),
	"galen": Color("#868892"),
}

var _lines: Array = []
var _index: int = 0
var _shown: float = 0.0
var _pause_left: float = 0.0
var _speaker: String = ""
var _rest_position: Vector2
var _previous_mode: GameState.Mode = GameState.Mode.EXPLORE
var _choices: Array = []
var _choice_index: int = 0

@onready var _name_label: Label = $Margin/Rows/NameRow/NameLabel
@onready var _trust_pips: HBoxContainer = $Margin/Rows/NameRow/TrustPips
@onready var _trust_level: Label = $Margin/Rows/NameRow/TrustLevel
@onready var _text_label: Label = $Margin/Rows/TextLabel
@onready var _choice_list: VBoxContainer = $Margin/Rows/Choices
@onready var _arrow: Polygon2D = $Arrow


func _ready() -> void:
	hide()
	_rest_position = position
	pivot_offset = size / 2.0
	Events.dialogue_requested.connect(_on_dialogue_requested)
	for i: int in GameState.TRUST_MAX:
		var pip: ColorRect = ColorRect.new()
		pip.custom_minimum_size = PIP_SIZE
		_trust_pips.add_child(pip)


func _process(delta: float) -> void:
	if not visible:
		return
	_arrow.visible = _is_line_done() and _choices.is_empty()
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
	if visible and not _choices.is_empty():
		_choice_input(event)
		return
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
	if line.has("choices"):
		_show_choices(line)
		return
	_set_choosing(false)
	_speaker = str(line.get("speaker", ""))
	var mood: String = str(line.get("mood", "neutral"))
	_name_label.text = DataStore.get_speaker_name(_speaker)
	_name_label.add_theme_color_override("font_color", _name_color(_speaker))
	_show_trust(_speaker)
	_text_label.text = str(line.get("text", ""))
	_shown = 0.0
	_pause_left = 0.0
	_text_label.visible_characters = 0
	Events.line_started.emit(_speaker, mood)
	Events.line_shown.emit(line)
	if mood == "alarmed":
		_shake()


## The name colour from NAME_COLOR, else from the data ("voices"), else gold.
func _name_color(speaker: String) -> Color:
	if NAME_COLOR.has(speaker):
		return NAME_COLOR[speaker]
	return Color(str(DataStore.get_voice(speaker).get("color", GOLD.to_html())))


## Voice blips and little breaths at punctuation.
func _on_letters_shown(before: int, now: int) -> void:
	var text: String = _text_label.text
	var last: String = text[now - 1]
	if last in [".", "!", "?"] and now < text.length():
		_pause_left = STOP_PAUSE
	elif last == ",":
		_pause_left = COMMA_PAUSE
	var pitch: float = float(VOICE_PITCH.get(_speaker, DataStore.get_voice(_speaker).get("pitch", 1.0)))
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
	_set_choosing(false)
	GameState.mode = _previous_mode
	Events.dialogue_finished.emit()


## Shows the answers the player may pick now. None open: skip ahead.
func _show_choices(line: Dictionary) -> void:
	var all: Variant = line.get("choices", [])
	_choices = DataStore.open_choices(all if all is Array else [])
	if _choices.is_empty():
		_show_line(_index + 1)
		return
	_set_choosing(true)
	_choice_index = 0
	for child: Node in _choice_list.get_children():
		child.queue_free()
	for choice: Dictionary in _choices:
		var label: Label = Label.new()
		label.add_theme_font_size_override("font_size", CHOICE_FONT_SIZE)
		_choice_list.add_child(label)
	_draw_choices()


func _choice_input(event: InputEvent) -> void:
	var step: int = 0
	if event.is_action_pressed("move_up"):
		step = -1
	elif event.is_action_pressed("move_down"):
		step = 1
	elif event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_pick_choice()
		return
	if step != 0:
		get_viewport().set_input_as_handled()
		_choice_index = wrapi(_choice_index + step, 0, _choices.size())
		Sfx.play_ui(self, Sfx.TICK, -14.0, 1.3)
		_draw_choices()


func _draw_choices() -> void:
	for i: int in _choice_list.get_child_count():
		var label: Label = _choice_list.get_child(i) as Label
		if label == null or i >= _choices.size():
			continue
		var chosen: bool = i == _choice_index
		label.text = ("> " if chosen else "  ") + _tone_tag(_choices[i]) + str(_choices[i].get("text", ""))
		label.add_theme_color_override("font_color", GOLD if chosen else CREAM_DIM)


## "Pretend: " for a choice with "tone": "act" (words in missions.json).
func _tone_tag(choice: Dictionary) -> String:
	var tone: String = str(choice.get("tone", ""))
	if tone.is_empty():
		return ""
	var tag: String = str(DataStore.get_mission_ui().get("tone_" + tone, ""))
	return "" if tag.is_empty() else tag + " "


## Plays the chosen answer's lines next and tells QuestLog what changed.
func _pick_choice() -> void:
	var choice: Dictionary = _choices[_choice_index]
	_set_choosing(false)
	Sfx.play_ui(self, Sfx.TICK, -8.0)
	var follow: Variant = choice.get("lines", [])
	var rest: Array = _lines.slice(_index + 1)
	_lines = _lines.slice(0, _index + 1)
	if follow is Array:
		_lines.append_array(follow)
	_lines.append_array(rest)
	Events.choice_made.emit(choice)
	_show_line(_index + 1)


func _set_choosing(on: bool) -> void:
	if not on:
		_choices = []
	_choice_list.visible = on
	_text_label.visible = not on
	$Margin/Rows/NameRow.visible = not on or _choices.size() <= CHOICES_WITH_NAME
	if on:
		_name_label.text = DataStore.get_speaker_name("player")
		_name_label.add_theme_color_override("font_color", NAME_COLOR.get("player", GOLD))
		_trust_pips.hide()
		_trust_level.hide()


## Five pips: filled up to the speaker's trust. Hidden for non-people.
func _show_trust(speaker: String) -> void:
	_trust_pips.visible = not speaker in NO_PIPS and (NAME_COLOR.has(speaker) or DataStore.has_voice(speaker))
	_trust_level.visible = _trust_pips.visible
	if not _trust_pips.visible:
		return
	var trust: int = GameState.get_trust(speaker)
	for i: int in _trust_pips.get_child_count():
		var pip: ColorRect = _trust_pips.get_child(i) as ColorRect
		pip.color = GOLD if i < trust else PIP_EMPTY
	_trust_level.text = DataStore.get_trust_level_name(trust)
