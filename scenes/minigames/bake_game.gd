# res://scenes/minigames/bake_game.gd
class_name BakeGame
extends MinigamePanel
## A night shift at Modestus's oven. One bun at a time goes in and browns.
## Press E to pull it out: golden sells, raw or burnt doesn't. The buns
## brown faster as the oven gets hotter. Pay comes at the end, and every bun
## sold counts towards your fame (the bakery stories wait for it).
## Text: data/dialogue/bakery.json "fun" -> "bake".

const ROUNDS: int = 8
const SPEED_START: float = 0.3        # browning per second, first bun
const SPEED_STEP: float = 0.04        # hotter every bun
const SPEED_JITTER: float = 0.06
const GOLDEN: Vector2 = Vector2(0.58, 0.8)
const PERFECT: Vector2 = Vector2(0.65, 0.73)
const PERFECT_PAY: int = 3            # a loaf is 2 asses; a perfect bun, 3
const GOOD_PAY: int = 2
const FEEDBACK_SECONDS: float = 0.9
const GREAT_SOLD: int = 7
const FINE_SOLD: int = 4
## Buns sold in all, before Rome talks about you, and before word goes east.
const FAME_STEPS: Dictionary = {"buns_talk": 16, "buns_legend": 40}
const FAME_COLOR: Color = Color("#EBC873")
const OVEN_FLOOR_Y: float = 192.0
const DOME_RADIUS: float = 62.0
const MOUTH_RADIUS: float = 40.0
const ARCH_POINTS: int = 24
const BAR: Rect2 = Rect2(110.0, 214.0, 420.0, 8.0)
## Dough to burnt: where each colour sits on the way.
const BROWNING: Array = [
	[0.0, Color("#F4E9D0")], [0.4, Color("#EBC873")], [0.69, Color("#CF9A3B")],
	[0.86, Color("#8C3F2B")], [1.0, Color("#1E1419")],
]

var _round: int = 0
var _bake: float = 0.0
var _speed: float = SPEED_START
var _feedback: float = 0.0
var _feedback_text: String = ""
var _feedback_color: Color = CREAM
var _heckle: String = ""
var _sold: int = 0
var _earned: int = 0
var _done: Array[Color] = []


func _ready() -> void:
	_start_bun()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	if _feedback <= 0.0 and _round < ROUNDS:
		_pull()


func _process(delta: float) -> void:
	super(delta)
	if _round >= ROUNDS:
		return
	if _feedback > 0.0:
		_feedback -= delta
		if _feedback <= 0.0:
			_next_bun()
		return
	_bake += _speed * delta
	if _bake >= 1.0:
		_bake = 1.0
		_pull()


func _start_bun() -> void:
	_bake = 0.0
	_speed = SPEED_START + SPEED_STEP * _round + randf_range(-SPEED_JITTER, SPEED_JITTER)
	_heckle = DataStore.pick_fun("bake", "heckles")


## Out of the oven: perfect, good, raw or burnt.
func _pull() -> void:
	Sfx.play_ui(self, Sfx.TICK, -6.0, 0.7)
	var grade: String = _grade(_bake)
	if grade == "perfect" or grade == "good":
		_sold += 1
		_earned += PERFECT_PAY if grade == "perfect" else GOOD_PAY
		Sfx.play_ui(self, Sfx.COIN, -8.0, randf_range(0.95, 1.1))
	else:
		Events.shake_requested.emit(2.0)
	_done.append(bun_color(_bake))
	_feedback = FEEDBACK_SECONDS
	_feedback_text = DataStore.pick_fun("bake", grade)
	_feedback_color = GREEN if grade == "perfect" else (CREAM if grade == "good" else RED)


static func _grade(bake: float) -> String:
	if bake >= PERFECT.x and bake <= PERFECT.y:
		return "perfect"
	if bake >= GOLDEN.x and bake <= GOLDEN.y:
		return "good"
	return "raw" if bake < GOLDEN.x else "burnt"


func _next_bun() -> void:
	_round += 1
	_feedback_text = ""
	if _round >= ROUNDS:
		_pay()
	else:
		_start_bun()


func _pay() -> void:
	QuestLog.add_asses(_earned)
	GameState.add_stat("buns_sold", _sold)
	GameState.stats["bake_best"] = maxi(GameState.get_stat("bake_best"), _sold)
	var grade: String = "great" if _sold >= GREAT_SOLD else ("fine" if _sold >= FINE_SOLD else "awful")
	var results: Dictionary = DataStore.get_fun("bake").get("result_lines", {})
	var lines: Array = (results.get(grade, []) as Array).duplicate()
	lines.append({"speaker": "narrator", "mood": "neutral", "text": text_of("bake", "paid") % [_sold, _earned]})
	_check_fame()
	finished.emit(lines)


## Sets the fame flags once enough buns are sold, with a toast each.
static func _check_fame() -> void:
	for flag: String in FAME_STEPS.keys():
		if GameState.get_stat("buns_sold") >= int(FAME_STEPS[flag]) and not GameState.flags.has(flag):
			GameState.flags[flag] = true
			Events.toast_requested.emit(text_of("bake", flag), FAME_COLOR)


## The colour of a bun after this much baking (0 dough, 1 charcoal).
static func bun_color(bake: float) -> Color:
	for i: int in range(1, BROWNING.size()):
		if bake <= float(BROWNING[i][0]):
			var from: Array = BROWNING[i - 1]
			var weight: float = (bake - float(from[0])) / (float(BROWNING[i][0]) - float(from[0]))
			return (from[1] as Color).lerp(BROWNING[i][1] as Color, weight)
	return BROWNING[BROWNING.size() - 1][1]


func _draw() -> void:
	draw_box()
	write_centred(320.0, 56.0, text_of("bake", "title"), 13, GOLD)
	write_centred(320.0, 74.0, "%d / %d" % [mini(_round + 1, ROUNDS), ROUNDS], 10, CREAM_DIM)
	write_centred(320.0, 104.0, _heckle, 11, RED)
	_draw_oven()
	_draw_bar()
	write_centred(320.0, 244.0, _feedback_text, 15, _feedback_color)
	for i: int in _done.size():
		_draw_bun(Vector2(100.0 + i * 16.0, 262.0), 6.0, _done[i])
	write(Vector2(92.0, 284.0), text_of("bake", "help"), 10, CREAM_DIM)
	write(Vector2(470.0, 284.0), DataStore.get_ui_text("purse") % _earned, 12, GOLD)


## The oven: a brick dome, a dark mouth, a flickering fire, the bun inside.
func _draw_oven() -> void:
	var hearth: Vector2 = Vector2(320.0, OVEN_FLOOR_Y)
	_draw_arch(hearth, DOME_RADIUS, Color("#8C3F2B"))
	_draw_arch(hearth, DOME_RADIUS - 4.0, Color("#B9573A"))
	_draw_arch(hearth, MOUTH_RADIUS, Color("#1E1419"))
	var flicker: float = sin(Time.get_ticks_msec() / 90.0) * 3.0
	for i: int in 5:
		var x: float = hearth.x - 30.0 + i * 13.0
		var height: float = 8.0 + fmod(i * 5.0 + flicker * (i % 2 * 2 - 1) + 6.0, 9.0)
		draw_rect(Rect2(x, hearth.y - height, 5.0, height), Color("#CF9A3B") if i % 2 else Color("#A32E2B"))
	draw_rect(Rect2(hearth.x - DOME_RADIUS - 6.0, hearth.y, (DOME_RADIUS + 6.0) * 2.0, 5.0), Color("#868892"))
	if _round < ROUNDS:
		_draw_bun(hearth + Vector2(0.0, -9.0), 15.0, bun_color(_bake))


## A half circle standing on its flat side at base.
func _draw_arch(base: Vector2, radius: float, color: Color) -> void:
	var points: PackedVector2Array = []
	for i: int in ARCH_POINTS + 1:
		var angle: float = PI + PI * i / ARCH_POINTS
		points.append(base + Vector2(cos(angle), sin(angle)) * radius)
	draw_colored_polygon(points, color)


func _draw_bun(at: Vector2, radius: float, color: Color) -> void:
	draw_set_transform(at, 0.0, Vector2(1.0, 0.62))
	draw_circle(Vector2.ZERO, radius + 1.0, Color("#5A3A2E"))
	draw_circle(Vector2.ZERO, radius, color)
	draw_circle(Vector2(-radius * 0.3, -radius * 0.35), radius * 0.35, color.lightened(0.15))
	draw_set_transform(Vector2.ZERO)


## Dough to burnt, with the golden part and the perfect part marked.
func _draw_bar() -> void:
	draw_rect(BAR, Color(CREAM_DIM, 0.25))
	draw_rect(Rect2(BAR.position.x + BAR.size.x * GOLDEN.x, BAR.position.y, BAR.size.x * (GOLDEN.y - GOLDEN.x), BAR.size.y), Color(GOLD, 0.45))
	draw_rect(Rect2(BAR.position.x + BAR.size.x * PERFECT.x, BAR.position.y, BAR.size.x * (PERFECT.y - PERFECT.x), BAR.size.y), GOLD)
	var marker: float = BAR.position.x + BAR.size.x * _bake
	draw_rect(Rect2(marker - 1.0, BAR.position.y - 4.0, 3.0, BAR.size.y + 8.0), CREAM)
	write(BAR.position + Vector2(0.0, -6.0), text_of("bake", "raw_end"), 9, CREAM_DIM)
	write(BAR.position + Vector2(BAR.size.x - 30.0, -6.0), text_of("bake", "burnt_end"), 9, CREAM_DIM)
