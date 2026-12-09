# res://scenes/minigames/graffiti_game.gd
class_name GraffitiGame
extends MinigamePanel
## Scratch Fannius's rude verse on Hermeros's wall. Press the arrows shown,
## in order, to scratch the letters. The watchman (vigiles carry buckets:
## they're the fire brigade too) walks up and down. When he stops and
## clears his throat, freeze: press anything while he looks and he's seen
## you. Three times seen and he chases you off. A wrong arrow smudges a
## letter. Text: talks.json "fun" -> "graffiti".

const ARROWS_PER_LINE: int = 7
const STRIKES: int = 3
## Seconds he walks away (less as the verse grows), warns, then looks.
const AWAY_RANGE: Vector2 = Vector2(1.6, 3.4)
const AWAY_SHRINK: float = 0.06
const WARN_SECONDS: float = 0.55
const LOOK_RANGE: Vector2 = Vector2(1.0, 1.8)
const FEEDBACK_SECONDS: float = 0.9
const PAY: int = 15
const CLEAN_BONUS: int = 6
const WALL: Rect2 = Rect2(92.0, 92.0, 300.0, 120.0)
const WATCH_X: Vector2 = Vector2(430.0, 540.0)
const ACTIONS: Array[String] = ["move_up", "move_down", "move_left", "move_right"]
const ARROW_GLYPHS: Array[String] = ["^", "v", "<", ">"]

enum Watch { AWAY, WARN, LOOK }

var _verse: Array = []
var _keys: Array[int] = []    # one arrow (0-3) per step, both lines
var _done: int = 0
var _watch: Watch = Watch.AWAY
var _watch_left: float = 2.0
var _watch_x: float = 480.0
var _watch_dir: float = 1.0
var _strikes: int = 0
var _feedback: float = 0.0
var _feedback_text: String = ""
var _feedback_color: Color = CREAM
var _over: bool = false
var _won: bool = false
var _smudge: float = 0.0


func _ready() -> void:
	var verses: Variant = DataStore.get_fun("graffiti").get("verses", [])
	if not verses is Array or verses.is_empty():
		finished.emit.call_deferred([])
		return
	var index: int = GameState.get_stat("graffiti_done") % (verses as Array).size()
	_verse = verses[index] if verses[index] is Array else []
	for i: int in ARROWS_PER_LINE * maxi(_verse.size(), 1):
		_keys.append(randi() % ACTIONS.size())
	_watch_left = randf_range(AWAY_RANGE.x, AWAY_RANGE.y)


func _unhandled_input(event: InputEvent) -> void:
	if _verse.is_empty():
		return
	if _over:
		if event.is_action_pressed("interact"):
			get_viewport().set_input_as_handled()
			_finish()
		return
	for i: int in ACTIONS.size():
		if event.is_action_pressed(ACTIONS[i]):
			get_viewport().set_input_as_handled()
			_press(i)
			return


func _press(arrow: int) -> void:
	if _watch == Watch.LOOK:
		_seen()
		return
	if arrow != _keys[_done]:
		_smudge = 1.0
		_done = maxi(_done - 1, _line_start())
		Sfx.play_ui(self, Sfx.POP, -8.0, 0.6)
		return
	_done += 1
	Sfx.play_ui(self, Sfx.TICK, -6.0, randf_range(0.6, 0.8))
	if _done >= _keys.size():
		_end(true)


func _line_start() -> int:
	return _done - _done % ARROWS_PER_LINE


## He saw you: whistle, and the line you were on is rubbed out.
func _seen() -> void:
	_strikes += 1
	_done = _line_start()
	Sfx.play_ui(self, Sfx.WHISTLE, -4.0)
	Events.shake_requested.emit(3.0)
	_say(DataStore.pick_fun("graffiti", "seen"), RED)
	_watch = Watch.AWAY
	_watch_left = randf_range(AWAY_RANGE.x, AWAY_RANGE.y)
	if _strikes >= STRIKES:
		_end(false)


func _process(delta: float) -> void:
	super(delta)
	_smudge = maxf(_smudge - delta * 3.0, 0.0)
	_feedback = maxf(_feedback - delta, 0.0)
	if _over or _verse.is_empty():
		return
	_watch_left -= delta
	if _watch == Watch.AWAY:
		_watch_x += _watch_dir * 30.0 * delta
		if _watch_x > WATCH_X.y or _watch_x < WATCH_X.x:
			_watch_dir = -_watch_dir
	if _watch_left > 0.0:
		return
	match _watch:
		Watch.AWAY:
			_watch = Watch.WARN
			_watch_left = WARN_SECONDS
			_say(DataStore.pick_fun("graffiti", "cough"), GOLD)
			Sfx.play_ui(self, Sfx.POP, -6.0, 0.5)
		Watch.WARN:
			_watch = Watch.LOOK
			_watch_left = randf_range(LOOK_RANGE.x, LOOK_RANGE.y)
		Watch.LOOK:
			_watch = Watch.AWAY
			var away: float = maxf(AWAY_RANGE.x - AWAY_SHRINK * _done, 0.8)
			_watch_left = randf_range(away, AWAY_RANGE.y - AWAY_SHRINK * _done)


func _say(text: String, color: Color) -> void:
	_feedback = FEEDBACK_SECONDS
	_feedback_text = text
	_feedback_color = color


func _end(won: bool) -> void:
	_over = true
	_won = won
	Sfx.play_ui(self, Sfx.CHEER if won else Sfx.WHISTLE, -4.0)


func _finish() -> void:
	set_process_unhandled_input(false)
	var earned: int = (PAY + (CLEAN_BONUS if _strikes == 0 else 0)) if _won else 0
	QuestLog.add_asses(earned)
	if _won:
		GameState.add_stat("graffiti_done")
		GameState.flags["graffiti_done"] = true
	var results: Dictionary = DataStore.get_fun("graffiti").get("result_lines", {})
	var lines: Array = (results.get("won" if _won else "caught", []) as Array).duplicate()
	if _won:
		lines.append({"speaker": "narrator", "mood": "neutral", "text": text_of("graffiti", "paid") % earned})
	finished.emit(lines)


func _draw() -> void:
	draw_box()
	if _verse.is_empty():
		return
	write_centred(320.0, 58.0, text_of("graffiti", "title"), 14, GOLD)
	_draw_wall()
	_draw_watchman()
	_draw_keys()
	write(Vector2(430.0, 80.0), text_of("graffiti", "strikes") % [_strikes, STRIKES], 10, RED if _strikes > 0 else CREAM_DIM)
	if _over:
		var key: String = "won" if _won else "caught_title"
		write_centred(320.0, 250.0, text_of("graffiti", key), 16, GREEN if _won else RED)
		write_centred(320.0, 270.0, text_of("graffiti", "press"), 10, CREAM_DIM)
	elif _feedback > 0.0:
		write_centred(320.0, 262.0, _feedback_text, 13, _feedback_color)
	write(Vector2(92.0, 290.0), text_of("graffiti", "help"), 10, CREAM_DIM)


## Hermeros's plaster, and the verse appearing letter by letter.
func _draw_wall() -> void:
	draw_rect(WALL, Color("#DCC7A0"))
	draw_rect(WALL, Color("#B89F7E"), false, 2.0)
	for crack: int in 3:
		var x: float = WALL.position.x + 40.0 + crack * 90.0
		draw_line(Vector2(x, WALL.position.y), Vector2(x + 12.0, WALL.position.y + 30.0), Color("#B89F7E"), 1.0)
	var shake: float = sin(Time.get_ticks_msec() / 20.0) * 2.0 * _smudge
	for line_index: int in _verse.size():
		var text: String = str(_verse[line_index])
		var line_done: int = clampi(_done - line_index * ARROWS_PER_LINE, 0, ARROWS_PER_LINE)
		var letters: int = ceili(text.length() * float(line_done) / ARROWS_PER_LINE)
		var pos: Vector2 = WALL.position + Vector2(10.0 + shake, 34.0 + line_index * 30.0)
		write(pos, text.substr(0, letters), 13, Color("#3D2A2E"), WALL.size.x - 20.0)


## The watchman with his bucket. Back turned, then a cough, then he looks.
func _draw_watchman() -> void:
	var feet: Vector2 = Vector2(_watch_x, 200.0)
	var looking: bool = _watch == Watch.LOOK
	draw_rect(Rect2(feet + Vector2(-7.0, -34.0), Vector2(14.0, 22.0)), Color("#3C7391"))
	draw_rect(Rect2(feet + Vector2(-5.0, -12.0), Vector2(4.0, 12.0)), Color("#3D2A2E"))
	draw_rect(Rect2(feet + Vector2(1.0, -12.0), Vector2(4.0, 12.0)), Color("#3D2A2E"))
	draw_circle(feet + Vector2(0.0, -40.0), 7.0, Color("#D9A173"))
	if looking:
		draw_circle(feet + Vector2(-3.0, -41.0), 1.5, Color("#1E1419"))
		draw_circle(feet + Vector2(3.0, -41.0), 1.5, Color("#1E1419"))
		write_centred(feet.x, feet.y - 54.0, "!", 16, RED)
	else:
		draw_arc(feet + Vector2(0.0, -40.0), 7.0, PI, TAU, 8, Color("#3D2A2E"), 4.0)
	if _watch == Watch.WARN:
		write_centred(feet.x, feet.y - 54.0, "?", 14, GOLD)
	var side: float = -10.0 if looking else 10.0
	draw_rect(Rect2(feet + Vector2(side - 4.0, -22.0), Vector2(8.0, 9.0)), Color("#868892"))


## The next arrows to press, the current one big.
func _draw_keys() -> void:
	var y: float = 232.0
	write(Vector2(92.0, y), text_of("graffiti", "next"), 10, CREAM_DIM)
	for i: int in 6:
		var step: int = _done + i
		if step >= _keys.size():
			break
		var size: int = 20 if i == 0 else 13
		var colour: Color = (RED if _watch == Watch.LOOK else GOLD) if i == 0 else CREAM_DIM
		write(Vector2(170.0 + i * 28.0, y + (4.0 if i == 0 else 0.0)), ARROW_GLYPHS[_keys[step]], size, colour)
	var bar: Rect2 = Rect2(92.0, 240.0, 300.0, 4.0)
	draw_rect(bar, Color(CREAM_DIM, 0.3))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * _done / maxf(_keys.size(), 1.0), bar.size.y)), GREEN)
