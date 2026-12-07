# res://scripts/gun.gd
class_name Gun
extends Node
## The pistol (data/items/gun.json): six bullets, and nobody makes more for
## fifteen hundred years. A text box line whose text starts with "BANG"
## fires it, if you brought it. Main keeps one of these.
## Text in military.json "fun" -> "gun".

const ITEM_ID: String = "gun"
const MAGAZINE: int = 6
const SHOTS_STAT: String = "shots_fired"
const BANG_WORD: String = "BANG"
const SHAKE_PX: float = 10.0
const TOAST_COLOR: Color = Color("#D98656")


func _ready() -> void:
	Events.line_shown.connect(_on_line_shown)


func _on_line_shown(line: Dictionary) -> void:
	if GameState.item_id == ITEM_ID and str(line.get("text", "")).begins_with(BANG_WORD):
		fire(self)


static func bullets_left() -> int:
	return maxi(MAGAZINE - GameState.get_stat(SHOTS_STAT), 0)


## One shot: a bang, a jolt, one bullet fewer. With none left: a click.
static func fire(owner: Node) -> bool:
	var text: Dictionary = DataStore.get_fun("gun")
	if bullets_left() <= 0:
		Sfx.play_ui(owner, Sfx.TICK, 0.0, 0.6)
		Events.toast_requested.emit(str(text.get("empty", "")), TOAST_COLOR)
		return false
	GameState.add_stat(SHOTS_STAT)
	Sfx.play_ui(owner, Sfx.BANG, 0.0, randf_range(0.95, 1.05))
	Events.shake_requested.emit(SHAKE_PX)
	Events.toast_requested.emit(str(text.get("left", "%d / %d")) % [bullets_left(), MAGAZINE], TOAST_COLOR)
	return true
