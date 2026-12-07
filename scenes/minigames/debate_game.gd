# res://scenes/minigames/debate_game.gd
class_name DebateGame
extends MinigamePanel
## A public debate (the politics path). Your opponent throws a jab; a voice
## in the crowd hints what would beat it. You answer with one of three
## kinds of line: FUTURE (something you know from the future), FILTH (an
## insult) or FLATTERY (tell the crowd how great it is). The right kind
## swings the crowd your way, the wrong kind swings it back. After the
## last round the crowd decides. Text: politics.json "debates", "debate_ui".

const LETTERS_PER_SECOND: float = 55.0
const FEEDBACK_SECONDS: float = 1.4
const GOOD_SWING: int = 2
const BAD_SWING: int = -2
## With this many followers the crowd half-believes any FUTURE line.
const FUTURE_BELIEVED_FROM: int = 40
const MAX_METER: int = 8
const HEADS: int = 28
const BAR: Rect2 = Rect2(92.0, 262.0, 456.0, 6.0)
const KIND_COLORS: Dictionary = {"future": TEAL, "filth": RED, "flattery": GOLD}

enum Phase { JAB, CHOOSE, FEEDBACK, RESULT }

var _debate: Dictionary = {}
var _ui: Dictionary = {}
var _jabs: Array = []
var _round: int = 0
var _phase: Phase = Phase.JAB
var _shown: float = 0.0
var _options: Array = []      # [{"kind", "text"}]
var _pick: int = 0
var _meter: int = 0
var _feedback_left: float = 0.0
var _feedback_text: String = ""
var _feedback_color: Color = CREAM
var _said: String = ""
var _used: Dictionary = {}


func _ready() -> void:
	_debate = DataStore.get_debate(QuestLog.politics.current_debate)
	_ui = DataStore.get_politics_section("debate_ui")
	var all: Variant = _debate.get("jabs", [])
	_jabs = (all as Array).duplicate() if all is Array else []
	_jabs.shuffle()
	_jabs = _jabs.slice(0, mini(int(_debate.get("rounds", 5)), _jabs.size()))
	if _jabs.is_empty():
		finished.emit.call_deferred(QuestLog.politics.on_debate_finished(false))
		return
	_start_round()


func _unhandled_input(event: InputEvent) -> void:
	if _jabs.is_empty():
		return
	var step: int = -1 if event.is_action_pressed("move_up") else (1 if event.is_action_pressed("move_down") else 0)
	if _phase == Phase.CHOOSE and step != 0:
		get_viewport().set_input_as_handled()
		_pick = wrapi(_pick + step, 0, _options.size())
		Sfx.play_ui(self, Sfx.TICK, -14.0, 1.3)
		return
	if not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	match _phase:
		Phase.JAB:
			_shown = _jab_text().length()
		Phase.CHOOSE:
			_answer(_options[_pick])
		Phase.RESULT:
			_finish()


func _process(delta: float) -> void:
	super(delta)
	match _phase:
		Phase.JAB:
			_shown += LETTERS_PER_SECOND * delta
			if _shown >= _jab_text().length():
				_phase = Phase.CHOOSE
		Phase.FEEDBACK:
			_feedback_left -= delta
			if _feedback_left <= 0.0:
				_next_round()


func _start_round() -> void:
	_phase = Phase.JAB
	_shown = 0.0
	_pick = 0
	_said = ""
	_feedback_text = ""
	_options = []
	for kind: String in DataStore.DEBATE_KINDS:
		_options.append({"kind": kind, "text": _pick_retort(kind)})
	_options.shuffle()


## A line of this kind not used yet in this debate (theirs first, then ours).
func _pick_retort(kind: String) -> String:
	var pool: Array = []
	for source: Variant in [_debate.get("retorts", {}), _ui.get("retorts", {})]:
		var lines: Variant = source.get(kind, []) if source is Dictionary else []
		if lines is Array:
			pool.append_array(lines)
	pool.shuffle()
	for line: Variant in pool:
		if not _used.has(str(line)):
			_used[str(line)] = true
			return str(line)
	return str(pool[0]) if not pool.is_empty() else "..."


## How much this kind of answer swings the crowd against this jab.
func swing_for(kind: String, jab: Dictionary, followers: int) -> int:
	if kind == str(jab.get("weak", "")):
		return GOOD_SWING
	if kind == str(jab.get("strong", "")):
		return BAD_SWING
	return 1 if kind == "future" and followers >= FUTURE_BELIEVED_FROM else 0


func _answer(option: Dictionary) -> void:
	var swing: int = swing_for(str(option.get("kind", "")), _jabs[_round], QuestLog.politics.followers)
	_meter = clampi(_meter + swing, -MAX_METER, MAX_METER)
	_said = str(option.get("text", ""))
	var mood: String = "good" if swing > 0 else ("bad" if swing < 0 else "meh")
	var texts: Variant = _ui.get(mood, [])
	_feedback_text = str(texts.pick_random()) if texts is Array and not texts.is_empty() else ""
	_feedback_color = GREEN if swing > 0 else (RED if swing < 0 else CREAM_DIM)
	_phase = Phase.FEEDBACK
	_feedback_left = FEEDBACK_SECONDS
	if swing > 0:
		Sfx.play_ui(self, Sfx.CHEER, -6.0)
	elif swing < 0:
		Sfx.play_ui(self, Sfx.SPLAT, -6.0)
		Events.shake_requested.emit(3.0)
	else:
		Sfx.play_ui(self, Sfx.POP, -10.0, 0.8)


func _next_round() -> void:
	_round += 1
	if _round >= _jabs.size():
		_phase = Phase.RESULT
		Sfx.play_ui(self, Sfx.CHEER if _won() else Sfx.SPLAT, -4.0)
		return
	_start_round()


func _won() -> bool:
	return _meter >= int(_debate.get("win_meter", 4))


func _finish() -> void:
	set_process_unhandled_input(false)
	finished.emit(QuestLog.politics.on_debate_finished(_won()))


func _jab_text() -> String:
	return str(_jabs[_round].get("text", "")) if _round < _jabs.size() else ""


func _draw() -> void:
	draw_box()
	if _jabs.is_empty():
		return
	var opponent: String = DataStore.get_speaker_name(str(_debate.get("opponent", "")))
	write_centred(320.0, 58.0, str(_ui.get("title", "%s")) % opponent, 14, GOLD)
	var round_text: String = str(_ui.get("round", "%d / %d")) % [mini(_round + 1, _jabs.size()), _jabs.size()]
	write_centred(320.0, 74.0, round_text, 10, CREAM_DIM)
	if _phase == Phase.RESULT:
		_draw_result()
	else:
		write(Vector2(92.0, 98.0), opponent, 12, RED)
		var jab: String = _jab_text()
		write(Vector2(92.0, 116.0), jab.substr(0, int(_shown)), 13, CREAM, 456.0)
		if _phase == Phase.CHOOSE:
			_draw_options()
		elif _phase == Phase.FEEDBACK:
			write(Vector2(92.0, 186.0), str(_ui.get("you", "")), 12, TEAL)
			write(Vector2(92.0, 204.0), _said, 13, CREAM, 456.0)
			write_centred(320.0, 240.0, _feedback_text, 15, _feedback_color)
	_draw_crowd()
	write(Vector2(92.0, 288.0), str(_ui.get("help", "")), 10, CREAM_DIM)


func _draw_options() -> void:
	write(Vector2(92.0, 162.0), str(_jabs[_round].get("hint", "")), 11, CREAM_DIM, 456.0)
	var kinds: Dictionary = _ui.get("kinds", {}) if _ui.get("kinds") is Dictionary else {}
	for i: int in _options.size():
		var option: Dictionary = _options[i]
		var y: float = 196.0 + i * 18.0
		var chosen: bool = i == _pick
		var kind: String = str(option.get("kind", ""))
		write(Vector2(92.0, y), ">" if chosen else " ", 13, GOLD)
		write(Vector2(104.0, y), str(kinds.get(kind, kind)), 10, KIND_COLORS.get(kind, CREAM) if chosen else CREAM_DIM)
		write(Vector2(176.0, y), str(option.get("text", "")), 12, CREAM if chosen else CREAM_DIM)


func _draw_result() -> void:
	var won: bool = _won()
	write_centred(320.0, 150.0, str(_ui.get("won" if won else "lost", "")), 20, GREEN if won else RED)


## A row of heads over a bar: the more the crowd is yours, the more heads
## turn teal, and they bounce while they're happy.
func _draw_crowd() -> void:
	var share: float = (float(_meter) + MAX_METER) / (2.0 * MAX_METER)
	var yours: int = roundi(share * HEADS)
	var t: float = Time.get_ticks_msec() / 1000.0
	for i: int in HEADS:
		var x: float = BAR.position.x + 8.0 + i * (BAR.size.x - 16.0) / float(HEADS - 1)
		var happy: bool = i < yours
		var bob: float = absf(sin(t * 7.0 + i * 1.3)) * 3.0 if happy and _meter > 0 else 0.0
		draw_circle(Vector2(x, BAR.position.y - 10.0 - bob), 3.5, TEAL if happy else RED)
	draw_rect(BAR, Color(CREAM_DIM, 0.3))
	var middle: float = BAR.position.x + BAR.size.x / 2.0
	var marker: float = BAR.position.x + BAR.size.x * share
	draw_rect(Rect2(minf(middle, marker), BAR.position.y, absf(marker - middle), BAR.size.y), GREEN if _meter >= 0 else RED)
	draw_rect(Rect2(middle - 1.0, BAR.position.y - 2.0, 2.0, BAR.size.y + 4.0), CREAM)
	var goal: float = BAR.position.x + BAR.size.x * (float(_debate.get("win_meter", 4)) + MAX_METER) / (2.0 * MAX_METER)
	draw_rect(Rect2(goal - 1.0, BAR.position.y - 3.0, 2.0, BAR.size.y + 6.0), GOLD)
