# res://scenes/npc/npc.gd
class_name Npc
extends StaticBody2D
## A person you can talk to. Shows a teal "E" while the player faces them.
## Gets on with their own life: breathes, fidgets, looks at you when you
## come close, says "!" the first time, and talks to themselves.

const LOOK_RANGE: float = 48.0
const NOTICE_RANGE: float = 56.0
const OVERHEAR_RANGE: float = 96.0
const OVERHEAR_SECONDS: float = 3.5
const OVERHEAR_GAP: Vector2 = Vector2(7.0, 13.0)
const STREET_OVERHEAR_GAP_MS: int = 2500  # one voice at a time
const FIDGET_GAP: Vector2 = Vector2(3.0, 8.0)
const PROMPT_BOB_PX: float = 2.0

static var _last_overheard_msec: int = -100000

@export var npc_id: String = ""
@export var texture: Texture2D

var _noticed: bool = false
var _overhear_left: float = 2.0
var _fidget_left: float = 0.0
var _prompt_rest_y: float = 0.0
var _is_person: bool = true

@onready var _sprite: Sprite2D = $Sprite
@onready var _prompt: Label = $Prompt
@onready var _motion: BodyMotion = $Motion
@onready var _bubble: SpeechBubble = $Bubble


func _ready() -> void:
	if texture != null:
		_sprite.texture = texture
	_prompt.hide()
	_prompt_rest_y = _prompt.position.y
	_fidget_left = randf_range(FIDGET_GAP.x, FIDGET_GAP.y)
	_is_person = not DataStore.is_readable(npc_id)
	if not _is_person:
		_motion.queue_free()
		set_process(false)
		return
	_motion.speaker_id = npc_id


func _process(delta: float) -> void:
	_prompt.position.y = _prompt_rest_y - absf(sin(Time.get_ticks_msec() / 200.0)) * PROMPT_BOB_PX
	if GameState.mode != GameState.Mode.EXPLORE:
		return
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var distance: float = INF if player == null else player.global_position.distance_to(global_position)
	if distance <= LOOK_RANGE:
		_motion.face(player.global_position.x - global_position.x)
	if not _noticed and distance <= NOTICE_RANGE:
		_notice()
	_update_overhear(delta, distance)
	_update_fidget(delta, distance)


func set_prompt_visible(on: bool) -> void:
	_prompt.visible = on


func interact() -> void:
	if _is_person:
		_bubble.hush()
		var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
		if player != null:
			_motion.face(player.global_position.x - global_position.x)
		_motion.hop(3.0)
		Events.talk_started.emit(self)
	Events.dialogue_requested.emit(QuestLog.lines_for(npc_id))


func _notice() -> void:
	_noticed = true
	_bubble.say("!", 1.0)
	_motion.hop(5.0)
	Sfx.play_at(self, Sfx.POP, -8.0, randf_range(0.9, 1.2))


## Talks to themselves while you are near enough to hear.
func _update_overhear(delta: float, distance: float) -> void:
	_overhear_left -= delta
	if _overhear_left > 0.0 or distance > OVERHEAR_RANGE or _bubble.is_talking():
		return
	if Time.get_ticks_msec() - _last_overheard_msec < STREET_OVERHEAR_GAP_MS:
		return
	_last_overheard_msec = Time.get_ticks_msec()
	_overhear_left = randf_range(OVERHEAR_GAP.x, OVERHEAR_GAP.y)
	var line: String = DataStore.get_overheard(npc_id)
	if not line.is_empty():
		_bubble.say(line, OVERHEAR_SECONDS)


## Looks about or shifts their weight when nobody is watching.
func _update_fidget(delta: float, distance: float) -> void:
	_fidget_left -= delta
	if _fidget_left > 0.0 or distance <= LOOK_RANGE:
		return
	_fidget_left = randf_range(FIDGET_GAP.x, FIDGET_GAP.y)
	if randf() < 0.6:
		_motion.face(1.0 if _sprite.flip_h else -1.0)
	else:
		_motion.hop(2.0)

