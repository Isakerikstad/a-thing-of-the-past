# res://scenes/cutaways/cut_02_departure.gd
extends Control
## cut_02, MOVIE cutaway. The departure board flips back to AD 175, reads
## "ROMA. DELAYED.", and a train roars past. Hold Escape 1 s to skip.

signal finished(result: String)

const OPENING_PATH: String = "res://data/opening.json"
const SKIP_HOLD_SECONDS: float = 1.0
const FLIP_HALF_SECONDS: float = 0.06
const DATE_STEP_START: float = 0.35
const DATE_STEP_END: float = 0.12
const TRAIN_END_X: float = -480.0
const TRAIN_SECONDS: float = 0.9
const RUMBLE_SECONDS: float = 1.6
const RUMBLE_PX: float = 4.0
const ROW_STYLE: LabelSettings = preload("res://scenes/cutaways/board_row.tres")

var _board: Dictionary = {}
var _hold: float = 0.0
var _done: bool = false

@onready var _stage: CutawayStage = $Stage
@onready var _train: Sprite2D = $Stage/Train
@onready var _date: Label = $Board/Date
@onready var _rows: GridContainer = $Board/Rows
@onready var _headline: Label = $Board/Headline
@onready var _flash: ColorRect = $Flash
@onready var _skip_hint: Label = $SkipHint


func _ready() -> void:
	var opening: Dictionary = DataStore.read_json(OPENING_PATH)
	_board = opening.get("board", {})
	_skip_hint.text = str(opening.get("skip_hint", ""))
	$Board/Heading.text = str(_board.get("heading", ""))
	_date.text = str(_board.get("date_start", ""))
	_fill_rows(_board.get("rows_start", []))


## Main calls this once the transition has finished.
func start() -> void:
	_stage.drift_in(12.0, Vector2(0.0, -10.0))
	if not await _wait(1.8):
		return
	for year: Variant in _board.get("date_flips", []):
		_flip(_date, str(year))
		var progress: float = _date_progress(str(year))
		if not await _wait(lerpf(DATE_STEP_START, DATE_STEP_END, progress)):
			return
	if not await _flip_rows_to_rome():
		return
	if not await _train_passes():
		return
	if await _wait(1.2):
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


func _fill_rows(rows: Variant) -> void:
	for cell: Node in _rows.get_children():
		cell.queue_free()
	if not rows is Array:
		return
	for row: Variant in rows:
		if row is Array:
			for text: Variant in row:
				var cell: Label = Label.new()
				cell.label_settings = ROW_STYLE
				cell.text = str(text)
				_rows.add_child(cell)


func _date_progress(year: String) -> float:
	var flips: Array = _board.get("date_flips", [])
	return float(flips.find(year)) / maxf(1.0, float(flips.size() - 1))


func _flip_rows_to_rome() -> bool:
	var rows_end: Variant = _board.get("rows_end", [])
	if not await _wait(0.6):
		return false
	var cells: Array[Node] = _rows.get_children()
	var index: int = 0
	for row: Variant in rows_end:
		for text: Variant in row:
			if index < cells.size():
				_flip(cells[index] as Label, str(text))
			index += 1
			if not await _wait(0.08):
				return false
	_flip(_headline, str(_board.get("headline", "")))
	return await _wait(1.8)


func _train_passes() -> bool:
	var rumble: Tween = create_tween()
	rumble.tween_property(_stage, "shake", RUMBLE_PX, RUMBLE_SECONDS)
	if not await _wait(RUMBLE_SECONDS):
		return false
	var pass_by: Tween = create_tween()
	pass_by.tween_property(_train, "position:x", TRAIN_END_X, TRAIN_SECONDS)
	pass_by.parallel().tween_property(_flash, "color:a", 0.45, TRAIN_SECONDS * 0.5)
	pass_by.tween_property(_flash, "color:a", 0.0, 0.4)
	pass_by.parallel().tween_property(_stage, "shake", 0.0, 0.6)
	return await _wait(TRAIN_SECONDS + 0.4)


## Split-flap: the label folds shut, changes, and opens again.
func _flip(label: Label, text: String) -> void:
	label.pivot_offset = label.size / 2.0
	var tween: Tween = create_tween()
	tween.tween_property(label, "scale:y", 0.0, FLIP_HALF_SECONDS)
	tween.tween_callback(func() -> void: label.text = text)
	tween.tween_property(label, "scale:y", 1.0, FLIP_HALF_SECONDS)


## Waits, then says whether the scene is still running.
func _wait(seconds: float) -> bool:
	await create_tween().tween_interval(seconds).finished
	return not _done and is_inside_tree()


func _finish() -> void:
	if _done:
		return
	_done = true
	finished.emit("")
