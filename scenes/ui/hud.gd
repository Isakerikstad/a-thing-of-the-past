# res://scenes/ui/hud.gd
extends Control
## Quest objective (top left) and purse (top right). Shown only in Rome.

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
