# res://scenes/minigames/sway_game.gd
class_name SwayGame
extends MinigamePanel
## "Talk them round": the debate game, face to face. They say something,
## a little hint shows what gets to them, and you answer with one of four
## kinds of line: FUTURE, FILTH, FLATTERY, or BRIBE (costs a few asses, a
## small sure push, unless they hate bribes). The right kind wins them over,
## the wrong kind loses them. Hit the right kind twice in a row for a bonus.
## Dither and they get bored. Their face shows how it's going.
## Text: data/dialogue/talks.json "fun" -> "sway" (talks, ui).

const LETTERS_PER_SECOND: float = 55.0
const PATIENCE_SECONDS: float = 8.0
const FEEDBACK_SECONDS: float = 1.3
const GOOD_SWING: int = 2
const BAD_SWING: int = -2
const BRIBE_SWING: int = 1
const BORED_SWING: int = -1
## Two right answers in a row: one more.
const COMBO_BONUS: int = 1
const BRIBE_COST: int = 4
const MAX_METER: int = 6
const DEFAULT_ROUNDS: int = 4
const DEFAULT_WIN: int = 3
## How far trust moves the start: trust 2 starts at 0, trust 4 at +2.
const START_MIN: int = -1
const START_MAX: int = 2
const KINDS: Array[String] = ["future", "filth", "flattery", "bribe"]
const KIND_COLORS: Dictionary = {"future": TEAL, "filth": RED, "flattery": GOLD, "bribe": GREEN}
const FACE_AT: Vector2 = Vector2(128.0, 116.0)
const FACE_RADIUS: float = 24.0
const TEXT_X: float = 180.0
const TEXT_W: float = 368.0
const BAR: Rect2 = Rect2(92.0, 274.0, 456.0, 6.0)
const PATIENCE_BAR: Rect2 = Rect2(180.0, 82.0, 368.0, 3.0)

enum Phase { LINE, CHOOSE, FEEDBACK, RESULT }

var _talk: Dictionary = {}
var _ui: Dictionary = {}
var _npc: String = ""
var _jabs: Array = []
var _round: int = 0
var _phase: Phase = Phase.LINE
var _shown: float = 0.0
var _patience: float = 0.0
var _options: Array = []      # [{"kind", "text"}]
var _pick: int = 0
var _meter: int = 0
var _combo: int = 0
var _feedback_left: float = 0.0
var _feedback_text: String = ""
var _reaction: String = ""
var _feedback_color: Color = CREAM
var _said: String = ""
var _used: Dictionary = {}
var _wobble: float = 0.0


func _ready() -> void:
	_talk = DataStore.get_sway(QuestLog.talks.current)
	_ui = DataStore.get_sway_ui()
	_npc = str(_talk.get("npc", ""))
	var all: Variant = _talk.get("jabs", [])
	_jabs = (all as Array).duplicate() if all is Array else []
	_jabs.shuffle()
	_jabs = _jabs.slice(0, mini(int(_talk.get("rounds", DEFAULT_ROUNDS)), _jabs.size()))
	if _jabs.is_empty():
		finished.emit.call_deferred(QuestLog.talks.on_finished(false))
		return
	_meter = clampi(GameState.get_trust(_npc) - GameState.TRUST_START, START_MIN, START_MAX)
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
		Phase.LINE:
			_shown = _jab_text().length()
		Phase.CHOOSE:
			_answer(_options[_pick])
		Phase.FEEDBACK:
			_feedback_left = minf(_feedback_left, 0.2)
		Phase.RESULT:
			_finish()


func _process(delta: float) -> void:
	super(delta)
	_wobble = maxf(_wobble - delta * 3.0, 0.0)
	match _phase:
		Phase.LINE:
			_shown += LETTERS_PER_SECOND * delta
			if _shown >= _jab_text().length():
				_phase = Phase.CHOOSE
				_patience = PATIENCE_SECONDS
		Phase.CHOOSE:
			_patience -= delta
			if _patience <= 0.0:
				_bored()
		Phase.FEEDBACK:
			_feedback_left -= delta
			if _feedback_left <= 0.0:
				_next_round()


func _start_round() -> void:
	_phase = Phase.LINE
	_shown = 0.0
	_pick = 0
	_said = ""
	_feedback_text = ""
	_reaction = ""
	_options = []
	for kind: String in KINDS:
		if kind == "bribe" and QuestLog.purse_asses < BRIBE_COST:
			continue
		_options.append({"kind": kind, "text": _pick_retort(kind)})
	var words: Array = _options.filter(func(o: Dictionary) -> bool: return o["kind"] != "bribe")
	words.shuffle()
	_options = words + _options.filter(func(o: Dictionary) -> bool: return o["kind"] == "bribe")


## A line of this kind not used yet in this talk (theirs first, then ours).
func _pick_retort(kind: String) -> String:
	for source: Variant in [_talk.get("retorts", {}), _ui.get("retorts", {})]:
		var lines: Variant = source.get(kind, []) if source is Dictionary else []
		if not lines is Array:
			continue
		var pool: Array = (lines as Array).duplicate()
		pool.shuffle()
		for line: Variant in pool:
			if not _used.has(str(line)):
				_used[str(line)] = true
				return str(line)
	return "..."


## How much this kind of answer moves them, given what they just said.
static func swing_for(kind: String, jab: Dictionary) -> int:
	if kind == str(jab.get("weak", "")):
		return GOOD_SWING
	if kind == str(jab.get("strong", "")):
		return BAD_SWING
	return BRIBE_SWING if kind == "bribe" else 0


func _answer(option: Dictionary) -> void:
	var kind: String = str(option.get("kind", ""))
	var swing: int = swing_for(kind, _jabs[_round])
	if kind == "bribe":
		QuestLog.add_asses(-BRIBE_COST)
		Sfx.play_ui(self, Sfx.COIN, -6.0)
	_combo = _combo + 1 if swing == GOOD_SWING else 0
	var combo: bool = _combo >= 2
	if combo:
		swing += COMBO_BONUS
	_said = str(option.get("text", ""))
	_react(swing, "combo" if combo else "")


## The meter moves, they react, the screen tells you how it went.
func _react(swing: int, special: String) -> void:
	_meter = clampi(_meter + swing, -MAX_METER, MAX_METER)
	var mood: String = special if not special.is_empty() else ("good" if swing > 0 else ("bad" if swing < 0 else "meh"))
	_feedback_text = _pick_from(_ui.get(mood, []))
	_reaction = _pick_from(_talk.get("yes" if swing > 0 else ("no" if swing < 0 else "meh"), []))
	_feedback_color = GREEN if swing > 0 else (RED if swing < 0 else CREAM_DIM)
	_phase = Phase.FEEDBACK
	_feedback_left = FEEDBACK_SECONDS
	if swing > 0:
		Sfx.play_ui(self, Sfx.CHEER if swing > GOOD_SWING else Sfx.CHIME, -8.0)
	elif swing < 0:
		Sfx.play_ui(self, Sfx.SPLAT, -6.0)
		_wobble = 1.0
		Events.shake_requested.emit(2.0)
	else:
		Sfx.play_ui(self, Sfx.POP, -10.0, 0.8)


## Too slow: they lose interest.
func _bored() -> void:
	_combo = 0
	_said = str(_ui.get("silence", "..."))
	_react(BORED_SWING, "bored")


func _pick_from(list: Variant) -> String:
	return str(list.pick_random()) if list is Array and not list.is_empty() else ""


func _next_round() -> void:
	_round += 1
	if _round >= _jabs.size() or absi(_meter) >= MAX_METER:
		_phase = Phase.RESULT
		Sfx.play_ui(self, Sfx.CHEER if _won() else Sfx.SPLAT, -4.0)
		return
	_start_round()


func _won() -> bool:
	return _meter >= int(_talk.get("win_meter", DEFAULT_WIN))


func _finish() -> void:
	set_process_unhandled_input(false)
	finished.emit(QuestLog.talks.on_finished(_won()))


func _jab_text() -> String:
	return str(_jabs[_round].get("text", "")) if _round < _jabs.size() else ""


func _draw() -> void:
	draw_box()
	if _jabs.is_empty():
		return
	var who: String = DataStore.get_speaker_name(_npc)
	write_centred(320.0, 54.0, str(_ui.get("title", "%s")) % who, 14, GOLD)
	write_centred(320.0, 68.0, str(_talk.get("title", "")), 10, CREAM_DIM)
	_draw_face()
	if _phase == Phase.RESULT:
		_draw_result()
	else:
		_draw_round()
	_draw_meter()
	write(Vector2(92.0, 290.0), str(_ui.get("help", "")), 10, CREAM_DIM)
	write(Vector2(470.0, 290.0), DataStore.get_ui_text("purse") % QuestLog.purse_asses, 10, GOLD)


func _draw_round() -> void:
	var round_text: String = "%d / %d" % [_round + 1, _jabs.size()]
	write(Vector2(TEXT_X, 78.0), round_text, 10, CREAM_DIM)
	if _phase == Phase.CHOOSE:
		var left: float = clampf(_patience / PATIENCE_SECONDS, 0.0, 1.0)
		draw_rect(PATIENCE_BAR, Color(CREAM_DIM, 0.25))
		draw_rect(Rect2(PATIENCE_BAR.position, Vector2(PATIENCE_BAR.size.x * left, PATIENCE_BAR.size.y)), GOLD if left > 0.3 else RED)
	write(Vector2(TEXT_X, 102.0), _jab_text().substr(0, int(_shown)), 13, CREAM, TEXT_W)
	if _phase == Phase.CHOOSE:
		write(Vector2(TEXT_X, 152.0), str(_jabs[_round].get("hint", "")), 11, CREAM_DIM, TEXT_W)
		_draw_options()
	elif _phase == Phase.FEEDBACK:
		write(Vector2(TEXT_X, 148.0), str(_ui.get("you", "")), 12, TEAL)
		write(Vector2(TEXT_X + 36.0, 148.0), _said, 12, CREAM, TEXT_W - 36.0)
		write(Vector2(92.0, 214.0), _reaction, 14, _feedback_color.lerp(CREAM, 0.5), 456.0)
		write_centred(320.0, 258.0, _feedback_text, 15, _feedback_color)
	if _combo >= 2 and _phase == Phase.CHOOSE:
		write(Vector2(470.0, 78.0), str(_ui.get("on_a_roll", "")), 10, GREEN)


func _draw_options() -> void:
	var kinds: Dictionary = _ui.get("kinds", {}) if _ui.get("kinds") is Dictionary else {}
	for i: int in _options.size():
		var option: Dictionary = _options[i]
		var y: float = 196.0 + i * 17.0
		var chosen: bool = i == _pick
		var kind: String = str(option.get("kind", ""))
		var label: String = str(kinds.get(kind, kind))
		if kind == "bribe":
			label = label % BRIBE_COST
		if chosen:
			draw_rect(Rect2(88.0, y - 12.0, 464.0, 15.0), Color(KIND_COLORS.get(kind, CREAM), 0.12))
		write(Vector2(92.0, y), ">" if chosen else " ", 13, GOLD)
		write(Vector2(104.0, y), label, 10, KIND_COLORS.get(kind, CREAM) if chosen else CREAM_DIM)
		write(Vector2(TEXT_X, y), str(option.get("text", "")), 11, CREAM if chosen else CREAM_DIM)


func _draw_result() -> void:
	var won: bool = _won()
	write(Vector2(TEXT_X, 130.0), str(_ui.get("won" if won else "lost", "")) % DataStore.get_speaker_name(_npc), 18, GREEN if won else RED)
	write(Vector2(TEXT_X, 160.0), str(_ui.get("press", "")), 11, CREAM_DIM)


## A face that warms up or sours with the meter: brows, mouth, blush.
func _draw_face() -> void:
	var mood: float = float(_meter) / float(MAX_METER)
	var t: float = Time.get_ticks_msec() / 1000.0
	var at: Vector2 = FACE_AT + Vector2(sin(t * 40.0) * 3.0 * _wobble, 0.0)
	at.y -= absf(sin(t * 6.0)) * 2.0 if mood > 0.3 else 0.0
	var skin: Color = Color(str(_talk.get("skin", "#D9A173")))
	var hair: Color = Color(str(_talk.get("hair", "#3D2A2E")))
	draw_circle(at + Vector2(0.0, FACE_RADIUS + 10.0), 15.0, Color(str(_talk.get("cloth", "#A89F8C"))))
	draw_circle(at, FACE_RADIUS, skin)
	draw_arc(at, FACE_RADIUS - 3.0, PI * 1.05, PI * 1.95, 16, hair, 7.0)
	if mood < -0.3:
		draw_circle(at, FACE_RADIUS, Color(RED, 0.25 * -mood))
	elif mood > 0.3:
		for side: float in [-1.0, 1.0]:
			draw_circle(at + Vector2(side * 14.0, 7.0), 4.0, Color(RED, 0.35 * mood))
	for side: float in [-1.0, 1.0]:
		var eye: Vector2 = at + Vector2(side * 8.0, -3.0)
		draw_circle(eye, 3.0, Color("#1E1419"))
		var tilt: float = -mood * 4.0 * side
		draw_line(eye + Vector2(-side * 6.0, -7.0 + tilt), eye + Vector2(side * 5.0, -7.0 - tilt), Color("#1E1419"), 2.0)
	var mouth: PackedVector2Array = []
	for i: int in 9:
		var x: float = -10.0 + i * 2.5
		mouth.append(at + Vector2(x, 11.0 + mood * (1.0 - pow(x / 10.0, 2.0)) * 6.0))
	draw_polyline(mouth, Color("#1E1419"), 2.0)
	write_centred(at.x, at.y + FACE_RADIUS + 40.0, DataStore.get_speaker_name(_npc), 11, CREAM)


## The bar under it all: red left, green right, a gold mark where you win.
func _draw_meter() -> void:
	var share: float = (float(_meter) + MAX_METER) / (2.0 * MAX_METER)
	draw_rect(BAR, Color(CREAM_DIM, 0.3))
	var middle: float = BAR.position.x + BAR.size.x / 2.0
	var marker: float = BAR.position.x + BAR.size.x * share
	draw_rect(Rect2(minf(middle, marker), BAR.position.y, absf(marker - middle), BAR.size.y), GREEN if _meter >= 0 else RED)
	draw_rect(Rect2(middle - 1.0, BAR.position.y - 2.0, 2.0, BAR.size.y + 4.0), CREAM)
	var win: float = float(_talk.get("win_meter", DEFAULT_WIN))
	var goal: float = BAR.position.x + BAR.size.x * (win + MAX_METER) / (2.0 * MAX_METER)
	draw_rect(Rect2(goal - 1.0, BAR.position.y - 4.0, 2.0, BAR.size.y + 8.0), GOLD)
	draw_circle(Vector2(marker, BAR.position.y + BAR.size.y / 2.0), 4.0, CREAM)
