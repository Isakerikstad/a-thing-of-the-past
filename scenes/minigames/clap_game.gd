# res://scenes/minigames/clap_game.gd
class_name ClapGame
extends MinigamePanel
## Paid clapping in the Basilica Julia. Lawyers really hired clappers
## (Pliny the Younger moans about it: three denarii a speech). Read each
## line of the speech and clap (E) on the big ones, never on the sad ones.
## Pay comes at the end.

const ROUNDS: int = 8
const LETTERS_PER_SECOND: float = 55.0
const WINDOW_SECONDS: float = 1.3
const FEEDBACK_SECONDS: float = 0.8
const GOOD_PAY: int = 6               # 8 good claps = 48 asses = 3 denarii
const BAD_FINE: int = 4
const GREAT_PAY: int = 36
const FINE_PAY: int = 12
const BAR: Rect2 = Rect2(92.0, 214.0, 456.0, 6.0)

var _speech: Array = []
var _round: int = 0
var _shown: float = 0.0
var _window: float = 0.0
var _feedback: float = 0.0
var _feedback_text: String = ""
var _feedback_color: Color = CREAM
var _earned: int = 0
var _answered: bool = false


func _ready() -> void:
	var all: Variant = DataStore.get_fun("clap").get("speech", [])
	_speech = (all as Array).duplicate() if all is Array else []
	_speech.shuffle()
	_speech = _speech.slice(0, mini(ROUNDS, _speech.size()))
	if _speech.is_empty():
		finished.emit.call_deferred([])


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	if _feedback <= 0.0 and not _answered:
		_answer(true)


func _process(delta: float) -> void:
	super(delta)
	if _speech.is_empty() or _round >= _speech.size():
		return
	if _feedback > 0.0:
		_feedback -= delta
		if _feedback <= 0.0:
			_next_round()
		return
	_shown += LETTERS_PER_SECOND * delta
	if _shown >= _line_text().length():
		_window += delta
		if _window >= WINDOW_SECONDS:
			_answer(false)


func _line_text() -> String:
	return str(_speech[_round].get("text", "")) if _round < _speech.size() else ""


## Clapped (true) or stayed quiet (false). Shows how it went.
func _answer(clapped: bool) -> void:
	_answered = true
	var wanted: bool = bool(_speech[_round].get("clap", false))
	_shown = _line_text().length()
	if clapped:
		Sfx.play_ui(self, Sfx.CLAP, -4.0, randf_range(0.9, 1.1))
	if clapped and wanted:
		_earned += GOOD_PAY
		_show_feedback(DataStore.pick_fun("clap", "good"), GREEN)
		Sfx.play_ui(self, Sfx.CHEER, -8.0)
	elif clapped:
		_earned = maxi(_earned - BAD_FINE, 0)
		_show_feedback(text_of("clap", "bad"), RED)
		Events.shake_requested.emit(3.0)
	elif wanted:
		_show_feedback(text_of("clap", "missed"), RED)
	else:
		_show_feedback(text_of("clap", "quiet"), CREAM_DIM)


func _show_feedback(text: String, color: Color) -> void:
	_feedback = FEEDBACK_SECONDS
	_feedback_text = text
	_feedback_color = color


func _next_round() -> void:
	_round += 1
	_shown = 0.0
	_window = 0.0
	_answered = false
	_feedback_text = ""
	if _round >= _speech.size():
		_pay()


func _pay() -> void:
	QuestLog.add_asses(_earned)
	GameState.stats["clap_best"] = maxi(GameState.get_stat("clap_best"), _earned)
	var grade: String = "great" if _earned >= GREAT_PAY else ("fine" if _earned >= FINE_PAY else "awful")
	var results: Dictionary = DataStore.get_fun("clap").get("result_lines", {})
	var lines: Array = (results.get(grade, []) as Array).duplicate()
	lines.append({"speaker": "narrator", "mood": "neutral", "text": text_of("clap", "paid") % _earned})
	finished.emit(lines)


func _draw() -> void:
	draw_box()
	write_centred(320.0, 60.0, text_of("clap", "title"), 13, GOLD)
	write_centred(320.0, 80.0, "%d / %d" % [mini(_round + 1, _speech.size()), _speech.size()], 10, CREAM_DIM)
	write(Vector2(92.0, 112.0), text_of("clap", "lawyer"), 13, RED)
	var line: String = _line_text()
	write(Vector2(92.0, 136.0), line.substr(0, int(_shown)), 15, CREAM, 456.0)
	if _shown >= line.length() and _feedback <= 0.0:
		var left: float = 1.0 - clampf(_window / WINDOW_SECONDS, 0.0, 1.0)
		draw_rect(BAR, Color(CREAM_DIM, 0.3))
		draw_rect(Rect2(BAR.position, Vector2(BAR.size.x * left, BAR.size.y)), GOLD)
	write_centred(320.0, 248.0, _feedback_text, 16, _feedback_color)
	write(Vector2(92.0, 284.0), text_of("clap", "help"), 10, CREAM_DIM)
	var earned: String = DataStore.get_ui_text("purse") % _earned
	write(Vector2(470.0, 284.0), earned, 12, GOLD)
