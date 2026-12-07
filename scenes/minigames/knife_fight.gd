# res://scenes/minigames/knife_fight.gd
class_name KnifeFight
extends MinigamePanel
## The man with the knife. He winds up, and the box says where the blade is
## going: dodge the right way (arrow keys) before it lands. Dodge and he's
## open for a moment: hit him (E). Three hits and he runs. Three cuts and you
## wake up in the sick ward. He gets quicker every swing.
## Text: robbery.json "fight". Emits Events.knife_fight_ended, then finished.

## Set by RobberSpawner when you ran and fell over: you start one cut down.
const HURT_FLAG: String = "knife_fight_hurt"
const HEARTS: int = 3
const WINDUP_FIRST: float = 1.5
const WINDUP_LAST: float = 0.65
const WINDUP_STEP: float = 0.15
const OPEN_SECONDS: float = 0.9
const FEEDBACK_SECONDS: float = 1.1
const END_SECONDS: float = 1.8
const HINT_ROUNDS: int = 3            # the first swings say which key to press
const SHAKE_PX: float = 4.0
const ATTACKS: Array[String] = ["high", "low", "left", "right"]
## The dodge that beats each attack.
const DODGES: Dictionary = {"high": "move_down", "low": "move_up", "left": "move_right", "right": "move_left"}
const PLAYER_TEXTURE: Texture2D = preload("res://assets/sprites/player_placeholder.png")
const ROBBER_TEXTURE: Texture2D = preload("res://assets/sprites/npc/robber.png")
const SCALE: float = 4.0
const GROUND_Y: float = 236.0
const YOU_X: float = 230.0
const HIM_X: float = 410.0
const LUNGE_PX: float = 60.0

enum Phase { WINDUP, OPEN, FEEDBACK, OVER }

var _you: int = HEARTS
var _him: int = HEARTS
var _round: int = 0
var _phase: Phase = Phase.FEEDBACK
var _left: float = 0.6
var _windup: float = WINDUP_FIRST
var _attack: String = ""
var _dodge: String = ""
var _feedback: String = ""
var _feedback_color: Color = CREAM
var _shake: float = 0.0
var _flash_him: float = 0.0
var _won: bool = false
var _text: Dictionary = {}


func _ready() -> void:
	_text = DataStore.get_robbery("fight")
	_you = HEARTS - (1 if GameState.flags.has(HURT_FLAG) else 0)
	GameState.flags.erase(HURT_FLAG)
	_feedback = str(_text.get("title", ""))


func _unhandled_input(event: InputEvent) -> void:
	if _phase == Phase.WINDUP and _dodge.is_empty():
		for action: String in DODGES.values():
			if event.is_action_pressed(action):
				get_viewport().set_input_as_handled()
				_dodge = action
				return
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		if _phase == Phase.OPEN:
			_hit()


func _process(delta: float) -> void:
	super(delta)
	_shake = maxf(_shake - delta, 0.0)
	_flash_him = maxf(_flash_him - delta, 0.0)
	_left -= delta
	if _left > 0.0:
		return
	match _phase:
		Phase.WINDUP:
			_strike()
		Phase.OPEN:
			_show(DataStore.robbery_text("fight", "whiff"), CREAM_DIM)
		Phase.FEEDBACK:
			_next_round()
		Phase.OVER:
			_phase = Phase.FEEDBACK
			set_process(false)
			Events.knife_fight_ended.emit(_won)
			finished.emit([])


func _next_round() -> void:
	if _you <= 0 or _him <= 0:
		_end(_him <= 0)
		return
	_attack = ATTACKS.pick_random()
	_dodge = ""
	_windup = maxf(WINDUP_LAST, WINDUP_FIRST - _round * WINDUP_STEP)
	_left = _windup
	_phase = Phase.WINDUP
	_feedback = ""
	_round += 1


## The blade lands. Dodged the right way: he's open. Otherwise: a cut.
func _strike() -> void:
	Sfx.play_ui(self, Sfx.SLASH, -2.0, randf_range(0.9, 1.2))
	if _dodge == str(DODGES[_attack]):
		_feedback = DataStore.robbery_text("fight", "dodged")
		_feedback_color = GREEN
		_phase = Phase.OPEN
		_left = OPEN_SECONDS
		return
	_you -= 1
	_shake = 0.3
	_show(DataStore.robbery_text("fight", "cut"), RED)


func _hit() -> void:
	_him -= 1
	_flash_him = 0.25
	Sfx.play_ui(self, Sfx.PUNCH, 0.0, randf_range(0.85, 1.1))
	_show(DataStore.robbery_text("fight", "hit"), GOLD)


func _show(text: String, color: Color) -> void:
	_feedback = text
	_feedback_color = color
	_phase = Phase.FEEDBACK
	_left = FEEDBACK_SECONDS


func _end(won: bool) -> void:
	_won = won
	_phase = Phase.OVER
	_left = END_SECONDS
	_feedback = str(_text.get("won" if won else "lost", ""))
	_feedback_color = GREEN if won else RED
	if won:
		Sfx.play_ui(self, Sfx.CHEER, -6.0)


func _draw() -> void:
	var jolt: Vector2 = Vector2(randf_range(-SHAKE_PX, SHAKE_PX), randf_range(-SHAKE_PX, SHAKE_PX)) if _shake > 0.0 else Vector2.ZERO
	draw_set_transform(jolt)
	draw_box()
	write_centred(BOX.get_center().x, BOX.position.y + 22.0, str(_text.get("title", "")), 16, GOLD)
	_draw_hearts(Vector2(BOX.position.x + 20.0, BOX.position.y + 44.0), str(_text.get("you", "")), _you)
	_draw_hearts(Vector2(BOX.end.x - 120.0, BOX.position.y + 44.0), str(_text.get("him", "")), _him)
	_draw_fighters()
	_draw_tell()
	if not _feedback.is_empty():
		write(Vector2(BOX.position.x + 24.0, GROUND_Y + 22.0), _feedback, 12, _feedback_color, BOX.size.x - 48.0)
	write_centred(BOX.get_center().x, BOX.end.y - 8.0, str(_text.get("help", "")), 9, CREAM_DIM)


func _draw_hearts(at: Vector2, label: String, hearts: int) -> void:
	write(at, label, 11, CREAM)
	for i: int in HEARTS:
		var heart: Rect2 = Rect2(at + Vector2(36.0 + i * 16.0, -9.0), Vector2(10.0, 10.0))
		draw_rect(heart, RED if i < hearts else Color(CREAM_DIM, 0.35))


## You on the left, him on the right. He leans in as he winds up; you duck,
## jump or step aside as you dodge.
func _draw_fighters() -> void:
	var size: Vector2 = Vector2(16.0, 24.0) * SCALE
	var you: Vector2 = Vector2(YOU_X - size.x / 2.0, GROUND_Y - size.y)
	var you_size: Vector2 = size
	match _dodge:
		"move_down":
			you_size.y *= 0.6
			you.y = GROUND_Y - you_size.y
		"move_up":
			you.y -= 34.0
		"move_left":
			you.x -= 44.0
		"move_right":
			you.x += 44.0
	if _you <= 0 and _phase == Phase.OVER:
		you_size = Vector2(size.y, size.x * 0.5)
		you = Vector2(YOU_X - you_size.x / 2.0, GROUND_Y - you_size.y)
	draw_line(Vector2(BOX.position.x + 20.0, GROUND_Y), Vector2(BOX.end.x - 20.0, GROUND_Y), CREAM_DIM, 1.0)
	draw_texture_rect(PLAYER_TEXTURE, Rect2(you, you_size), false)
	var lean: float = 0.0
	if _phase == Phase.WINDUP:
		lean = (1.0 - _left / _windup) * LUNGE_PX
	var him: Vector2 = Vector2(HIM_X - lean + size.x / 2.0, GROUND_Y - size.y)
	if _him <= 0 and _phase == Phase.OVER:
		him.x += 80.0
	var tint: Color = Color(3.0, 3.0, 3.0) if _flash_him > 0.0 else Color.WHITE
	draw_texture_rect(ROBBER_TEXTURE, Rect2(him, Vector2(-size.x, size.y)), false, tint)


## Where the blade is going: a red streak that grows, and the words.
func _draw_tell() -> void:
	if _phase != Phase.WINDUP:
		return
	var grow: float = 1.0 - _left / _windup
	var attack: Dictionary = _text.get("attacks", {}).get(_attack, {})
	write_centred(BOX.get_center().x, BOX.position.y + 74.0, str(attack.get("tell", "")), 14, CREAM)
	if _round <= HINT_ROUNDS:
		write_centred(BOX.get_center().x, BOX.position.y + 92.0, str(attack.get("hint", "")), 12, GOLD)
	var top: float = GROUND_Y - 24.0 * SCALE
	var streak: Rect2
	match _attack:
		"high":
			streak = Rect2(YOU_X - 40.0, top + 14.0, 80.0 * grow, 6.0)
		"low":
			streak = Rect2(YOU_X - 40.0, GROUND_Y - 18.0, 80.0 * grow, 6.0)
		"left":
			streak = Rect2(YOU_X - 34.0, top + 40.0, 6.0, 40.0 * grow)
		_:
			streak = Rect2(YOU_X + 28.0, top + 40.0, 6.0, 40.0 * grow)
	draw_rect(streak, Color(RED, 0.4 + 0.6 * grow))
