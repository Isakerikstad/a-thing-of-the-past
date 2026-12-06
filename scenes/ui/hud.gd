# res://scenes/ui/hud.gd
extends Control
## Quest objective (top left) and purse (top right). Shown only in Rome.
## A new objective slides in with a lyre chime; money makes the purse jump.

const SLIDE_PX: float = 24.0
const SLIDE_SECONDS: float = 0.3

var _shown_objective: String = ""
var _shown_purse: int = 0

@onready var _objective: PanelContainer = $Objective
@onready var _objective_label: Label = $Objective/Label
@onready var _purse: PanelContainer = $Purse
@onready var _purse_label: Label = $Purse/Label


func _ready() -> void:
	QuestLog.changed.connect(_on_quest_changed)
	hide()


## Main calls this when Rome is loaded or left.
func set_active(on: bool) -> void:
	visible = on
	_refresh()


func _on_quest_changed(_state: QuestLog.State) -> void:
	_refresh()


func _refresh() -> void:
	var objective: String = QuestLog.objective()
	_objective.visible = not objective.is_empty()
	_objective_label.text = objective
	_purse_label.text = DataStore.get_ui_text("purse") % QuestLog.purse_asses
	if visible and objective != _shown_objective and not objective.is_empty():
		_announce_objective()
	if visible and QuestLog.purse_asses > _shown_purse:
		_jingle_purse()
	_shown_objective = objective
	_shown_purse = QuestLog.purse_asses


func _announce_objective() -> void:
	Sfx.play_ui(self, Sfx.CHIME, -8.0)
	var rest_x: float = 8.0
	_objective.position.x = rest_x - SLIDE_PX
	_objective.modulate = Color(2.0, 2.0, 2.0, 0.0)
	var tween: Tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_objective, "position:x", rest_x, SLIDE_SECONDS)
	tween.parallel().tween_property(_objective, "modulate", Color.WHITE, SLIDE_SECONDS * 2.0)


func _jingle_purse() -> void:
	Sfx.play_ui(self, Sfx.COIN, -6.0)
	_purse.pivot_offset = _purse.size / 2.0
	var tween: Tween = create_tween()
	tween.tween_property(_purse, "scale", Vector2(1.3, 1.3), 0.08)
	tween.tween_property(_purse, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
