# res://scenes/ui/title_screen.gd
extends Control
## Title card. Press interact to start.

signal start_pressed

const OPENING_PATH: String = "res://data/opening.json"
const BLINK_SPEED: float = 3.0

var _time: float = 0.0
var _started: bool = false

@onready var _press_start: Label = $PressStart


func _ready() -> void:
	var title: Dictionary = DataStore.read_json(OPENING_PATH).get("title", {})
	$Title.text = str(title.get("name", ""))
	$Subtitle.text = str(title.get("subtitle", ""))
	_press_start.text = str(title.get("press_start", ""))


func _process(delta: float) -> void:
	_time += delta
	_press_start.modulate.a = 0.55 + 0.45 * sin(_time * BLINK_SPEED)


func _unhandled_input(event: InputEvent) -> void:
	if not _started and event.is_action_pressed("interact"):
		_started = true
		get_viewport().set_input_as_handled()
		start_pressed.emit()
