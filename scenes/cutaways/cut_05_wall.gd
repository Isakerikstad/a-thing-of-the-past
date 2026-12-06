# res://scenes/cutaways/cut_05_wall.gd
extends Control
## cut_05, MOVIE cutaway. A wall at dusk. Crispus has signed you up for the
## Games and painted your billing on the wall. Seen from behind. Lines move
## on by themselves. Hold Escape 1 s to skip.

signal finished(result: String)

const SKIP_HOLD_SECONDS: float = 1.0
const PAINT_SECONDS: float = 2.4
const DRIFT_SECONDS: float = 30.0
const DRIFT_PAN: Vector2 = Vector2(0.0, -12.0)

var _lines: Array = []
var _billing: String = ""
var _ending: Array = []
var _hold: float = 0.0
var _done: bool = false

@onready var _stage: CutawayStage = $Stage
@onready var _billing_label: Label = $Stage/Wall/Billing
@onready var _text_box: CutawayTextBox = $TextBox
@onready var _skip_hint: Label = $SkipHint


## Main calls this before adding the cutaway. data: lines, billing, ending.
func setup(data: Dictionary) -> void:
	_lines = data.get("lines", [])
	_billing = str(data.get("billing", ""))
	_ending = data.get("ending", [])


func _ready() -> void:
	_text_box.speaker_names = DataStore.get_speaker_names()
	_billing_label.text = _billing
	_billing_label.visible_ratio = 0.0
	_skip_hint.text = str(DataStore.read_json("res://data/opening.json").get("skip_hint", ""))
	_skip_hint.hide()


## Main calls this once the transition has finished.
func start() -> void:
	_stage.drift_in(DRIFT_SECONDS, DRIFT_PAN)
	await _text_box.play_lines(_lines, true)
	if _done:
		return
	var paint: Tween = create_tween()
	paint.tween_property(_billing_label, "visible_ratio", 1.0, PAINT_SECONDS)
	await paint.finished
	_stage.punch_in()
	await get_tree().create_timer(1.2).timeout
	if _done:
		return
	await _text_box.play_lines(_ending, true)
	await get_tree().create_timer(1.0).timeout
	_finish()


func _process(delta: float) -> void:
	if _done:
		return
	if Input.is_action_pressed("pause"):
		_skip_hint.show()
		_hold += delta
		if _hold >= SKIP_HOLD_SECONDS:
			_finish()
	else:
		_hold = 0.0


func _finish() -> void:
	if _done:
		return
	_done = true
	finished.emit("")
