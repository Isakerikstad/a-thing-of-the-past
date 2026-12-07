# res://scenes/cutaways/cut_01_stranger.gd
extends Control
## cut_01, TALK cutaway. The Stranger asks what you bring to Rome.
## Order: cut_01_open, item choice, stranger_reply, cut_01_close.

signal finished(result: String)
signal _item_chosen

const OPENING_PATH: String = "res://data/opening.json"
const BACKBONE_PATH: String = "res://data/dialogue/backbone.json"
const PORTRAITS: Dictionary = {
	"neutral": preload("res://assets/cutaways/portraits/stranger_neutral.png"),
	"amused": preload("res://assets/cutaways/portraits/stranger_amused.png"),
}
const DRIFT_SECONDS: float = 40.0
const DRIFT_PAN: Vector2 = Vector2(-16.0, -6.0)
const OPTION_FONT: FontFile = preload("res://assets/fonts/eb_garamond.ttf")
const OPTION_SIZE: int = 18
## More than this many items, and the list uses a smaller font to fit.
const ROOMY_ITEMS: int = 5
const OPTION_SIZE_SMALL: int = 15
const COLOR_PICKED: Color = Color("#EBC873")
const COLOR_OTHER: Color = Color("#868892")

var _items: Array[Dictionary] = []
var _choice: int = 0
var _choosing: bool = false

@onready var _stage: CutawayStage = $Stage
@onready var _stranger: Sprite2D = $Stage/Stranger
@onready var _sign: Label = $Stage/Train/Sign
@onready var _text_box: CutawayTextBox = $TextBox
@onready var _choice_panel: Panel = $ChoicePanel
@onready var _options: VBoxContainer = $ChoicePanel/Options
@onready var _description: Label = $ChoicePanel/Description


func _ready() -> void:
	var opening: Dictionary = DataStore.read_json(OPENING_PATH)
	_text_box.speaker_names = opening.get("speaker_names", {})
	_text_box.line_started.connect(_on_line_started)
	_sign.text = str(opening.get("train_sign", ""))
	var choice_text: Dictionary = opening.get("item_choice", {})
	$ChoicePanel/Heading.text = str(choice_text.get("heading", ""))
	$ChoicePanel/Hint.text = str(choice_text.get("hint", ""))
	for item_id: Variant in opening.get("item_ids", []):
		_items.append(DataStore.get_item_patch(str(item_id)))
	_build_options()


## Main calls this once the transition has finished.
func start() -> void:
	_stage.drift_in(DRIFT_SECONDS, DRIFT_PAN)
	var backbone: Dictionary = DataStore.read_json(BACKBONE_PATH)
	await _text_box.play_lines(_lines(backbone, "cut_01_open"))
	var patch: Dictionary = await _choose_item()
	await _text_box.play_lines(_lines(patch.get("reactions", {}), "stranger_reply"))
	await _text_box.play_lines(_lines(backbone, "cut_01_close"))
	var item: Dictionary = patch.get("item", {})
	finished.emit(str(item.get("id", DataStore.FALLBACK_ITEM_ID)))


func _lines(source: Dictionary, key: String) -> Array:
	var lines: Variant = source.get(key, [])
	if lines is Array:
		return lines
	push_error("Missing dialogue: %s" % key)
	return []


func _on_line_started(line: Dictionary) -> void:
	var mood: String = str(line.get("mood", "neutral"))
	if mood == "alarmed":
		_stage.punch_in()
	if str(line.get("speaker", "")) == "stranger" and PORTRAITS.has(mood):
		_stranger.texture = PORTRAITS[mood]


func _build_options() -> void:
	var font_size: int = OPTION_SIZE if _items.size() <= ROOMY_ITEMS else OPTION_SIZE_SMALL
	for i: int in _items.size():
		var item: Dictionary = _items[i].get("item", {})
		var row: Label = Label.new()
		row.text = "%d   %s" % [i + 1, str(item.get("display_name", "?"))]
		row.add_theme_font_override("font", OPTION_FONT)
		row.add_theme_font_size_override("font_size", font_size)
		_options.add_child(row)
	_make_room_for_options()


## More items than fit: push the description and the hint down, and make
## the panel taller to hold them.
func _make_room_for_options() -> void:
	var overflow: float = _options.get_combined_minimum_size().y - _options.size.y
	if overflow <= 0.0:
		return
	_description.position.y += overflow
	$ChoicePanel/Hint.position.y += overflow
	_choice_panel.size.y += overflow


func _choose_item() -> Dictionary:
	_choice_panel.show()
	_choosing = true
	_select(0)
	await _item_chosen
	_choosing = false
	_choice_panel.hide()
	return _items[_choice]


func _select(index: int) -> void:
	_choice = wrapi(index, 0, _items.size())
	for i: int in _options.get_child_count():
		var row: Label = _options.get_child(i) as Label
		row.add_theme_color_override("font_color", COLOR_PICKED if i == _choice else COLOR_OTHER)
	var item: Dictionary = _items[_choice].get("item", {})
	_description.text = str(item.get("description", ""))


func _unhandled_input(event: InputEvent) -> void:
	if not _choosing:
		return
	if event.is_action_pressed("move_up"):
		_select(_choice - 1)
	elif event.is_action_pressed("move_down"):
		_select(_choice + 1)
	elif event.is_action_pressed("interact"):
		_confirm()
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		var number: int = (event as InputEventKey).physical_keycode - KEY_1
		if number >= 0 and number < _items.size():
			_select(number)
			_confirm()


func _confirm() -> void:
	get_viewport().set_input_as_handled()
	_item_chosen.emit()
