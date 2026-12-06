# res://scenes/cutaways/talk_cutaway.gd
class_name TalkCutaway
extends Control
## TALK cutaway in Rome: cut_03 (Crispus's stall) and cut_04 (the target).
## You look at the NPC; their portrait changes with the mood of each line.
## cut_04 first waits for you to press "<Use> <item>".

signal finished(result: String)
signal _action_pressed

const PORTRAIT_PATH: String = "res://assets/cutaways/portraits/%s_%s.png"
const PLACES: Dictionary = {
	"crispus": ["res://assets/cutaways/rome/stall_back.jpg", "res://assets/cutaways/rome/stall_front.png"],
	"asellina": ["res://assets/cutaways/rome/tavern_back.jpg", "res://assets/cutaways/rome/tavern_front.png"],
	"scaurus": ["res://assets/cutaways/rome/shrine_back.jpg", "res://assets/cutaways/rome/shrine_front.png"],
	"hermeros": ["res://assets/cutaways/rome/door_back.jpg", "res://assets/cutaways/rome/door_front.png"],
}
const DRIFT_SECONDS: float = 30.0
const DRIFT_PAN: Vector2 = Vector2(-14.0, -6.0)

var _npc_id: String = "crispus"
var _lines: Array = []
var _action: String = ""
var _portraits: Dictionary = {}

@onready var _stage: CutawayStage = $Stage
@onready var _back: Sprite2D = $Stage/Back
@onready var _npc: Sprite2D = $Stage/Npc
@onready var _front: Sprite2D = $Stage/Front
@onready var _text_box: CutawayTextBox = $TextBox
@onready var _action_panel: Panel = $ActionPanel
@onready var _action_label: Label = $ActionPanel/Action
@onready var _hint_label: Label = $ActionPanel/Hint


## Main calls this before adding the cutaway. data: npc_id, lines, action.
func setup(data: Dictionary) -> void:
	_npc_id = str(data.get("npc_id", "crispus"))
	_lines = data.get("lines", [])
	_action = str(data.get("action", ""))


func _ready() -> void:
	var place: Array = PLACES.get(_npc_id, PLACES["crispus"])
	_back.texture = load(place[0])
	_front.texture = load(place[1])
	for mood: String in ["neutral", "amused", "alarmed"]:
		var path: String = PORTRAIT_PATH % [_npc_id, mood]
		if ResourceLoader.exists(path):
			_portraits[mood] = load(path)
	_npc.texture = _portraits.get("neutral")
	_text_box.speaker_names = DataStore.get_speaker_names()
	_text_box.line_started.connect(_on_line_started)
	_action_panel.hide()


## Main calls this once the transition has finished.
func start() -> void:
	_stage.drift_in(DRIFT_SECONDS, DRIFT_PAN)
	if not _action.is_empty():
		_action_label.text = _action
		_hint_label.text = DataStore.get_ui_text("action_hint")
		_action_panel.show()
		await _action_pressed
		_action_panel.hide()
	await _text_box.play_lines(_lines)
	finished.emit("")


func _on_line_started(line: Dictionary) -> void:
	var mood: String = str(line.get("mood", "neutral"))
	if mood == "alarmed":
		_stage.punch_in()
	if str(line.get("speaker", "")) == _npc_id and _portraits.has(mood):
		_npc.texture = _portraits[mood]


func _unhandled_input(event: InputEvent) -> void:
	if _action_panel.visible and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_action_pressed.emit()
