# res://scenes/ui/hud.gd
extends Control
## Quest objective (top left) and purse (top right). Shown only in Rome.
## The guide (scenes/ui/guide.gd) draws the arrow to your goal and names.
## A new objective slides in with a lyre chime; money makes the purse jump.
## When someone's trust changes, a line ("Fannius likes you more") floats up.
## At the bottom: Celer's parcel clock and the street food working on you.

const SLIDE_PX: float = 24.0
const SLIDE_SECONDS: float = 0.3
const TOAST_RISE_PX: float = 10.0
const TOAST_HOLD_SECONDS: float = 1.8
const TRUST_UP_COLOR: Color = Color("#EBC873")
const TRUST_DOWN_COLOR: Color = Color("#D98656")
const CLOCK_COLOR: Color = Color("#8FBCC4")

var _shown_objective: String = ""
var _shown_purse: int = 0

@onready var _objective: PanelContainer = $Objective
@onready var _objective_label: Label = $Objective/Label
@onready var _purse: PanelContainer = $Purse
@onready var _purse_label: Label = $Purse/Label
@onready var _toast: Label = $TrustToast
@onready var _guide: Guide = $Guide
@onready var _clock: PanelContainer = $Clock
@onready var _clock_label: Label = $Clock/Label

var _toast_tween: Tween = null
var _toast_rest_y: float = 0.0
var _toast_queue: Array = []
var _draining: bool = false


func _ready() -> void:
	QuestLog.changed.connect(_on_quest_changed)
	Events.trust_changed.connect(_on_trust_changed)
	Events.toast_requested.connect(_on_toast_requested)
	_toast_rest_y = _toast.position.y
	hide()


func _process(_delta: float) -> void:
	if not visible:
		return
	var parts: PackedStringArray = []
	for part: String in [QuestLog.courier.clock_text(), Buffs.hud_text()]:
		if not part.is_empty():
			parts.append(part)
	_clock.visible = not parts.is_empty() and GameState.mode == GameState.Mode.EXPLORE
	_clock_label.text = "   ".join(parts)
	var urgent: bool = QuestLog.courier.is_running() and (QuestLog.courier.late or QuestLog.courier.left < 10.0)
	_clock_label.add_theme_color_override("font_color", TRUST_DOWN_COLOR if urgent else CLOCK_COLOR)


## Main calls this once: the guide arrow learns the maps in the background.
func start_guide(map_paths: Dictionary) -> void:
	_guide.start(map_paths)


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
	if visible and QuestLog.purse_asses != _shown_purse:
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


func _on_trust_changed(npc_id: String, _trust: int, amount: int) -> void:
	var key: String = "up" if amount > 0 else "down"
	var text: String = DataStore.get_relation_text(key) % DataStore.get_speaker_name(npc_id)
	Sfx.play_ui(self, Sfx.CHIME if amount > 0 else Sfx.POP, -10.0, 1.4 if amount > 0 else 0.7)
	_show_toast(text, TRUST_UP_COLOR if amount > 0 else TRUST_DOWN_COLOR)


## Journal finds, dodged pots, thieves. One at a time, in order.
func _on_toast_requested(text: String, color: Color) -> void:
	if not visible or text.is_empty():
		return
	_toast_queue.append([text, color])
	if _draining:
		return
	_draining = true
	while not _toast_queue.is_empty():
		if _toast_tween != null and _toast_tween.is_running():
			await get_tree().process_frame
			continue
		var next: Array = _toast_queue.pop_front()
		Sfx.play_ui(self, Sfx.TICK, -8.0, 1.6)
		_show_toast(str(next[0]), next[1] as Color)
	_draining = false


func _show_toast(text: String, color: Color) -> void:
	_toast.text = text
	_toast.add_theme_color_override("font_color", color)
	if _toast_tween != null:
		_toast_tween.kill()
	_toast.position.y = _toast_rest_y + TOAST_RISE_PX
	_toast.modulate.a = 0.0
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, "position:y", _toast_rest_y, 0.25)
	_toast_tween.parallel().tween_property(_toast, "modulate:a", 1.0, 0.25)
	_toast_tween.tween_interval(TOAST_HOLD_SECONDS)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)
