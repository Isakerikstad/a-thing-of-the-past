# res://scenes/minigames/lamps_game.gd
class_name LampsGame
extends MinigamePanel
## Selling Crispus's gladiator lamps (the gladiator has two left feet).
## A customer walks up. The price needle swings along the bar: press E to
## name your price. Green is what they'd pay, red is too much and they walk
## off. The closer to the edge, the more you get. The needle speeds up with
## every customer. Crispus keeps half. Text: talks.json "fun" -> "lamps".

const CUSTOMERS: int = 6
const PRICE_TOP: int = 20
## Bar sweeps per second (end to end), first customer and each one after.
const SWEEP_START: float = 0.55
const SWEEP_STEP: float = 0.12
## Within this many asses of their limit: a perfect sale, +2.
const PERFECT_GAP: int = 1
const PERFECT_BONUS: int = 2
const FEEDBACK_SECONDS: float = 1.2
const GREAT_SOLD: int = 5
const FINE_SOLD: int = 3
const BAR: Rect2 = Rect2(110.0, 206.0, 420.0, 14.0)
const LAMP_AT: Vector2 = Vector2(320.0, 132.0)

var _people: Array = []
var _round: int = 0
var _needle: float = 0.0      # 0-1 along the bar
var _dir: float = 1.0
var _limit: int = 0
var _feedback: float = 0.0
var _feedback_text: String = ""
var _feedback_color: Color = CREAM
var _reply: String = ""
var _sold: int = 0
var _earned: int = 0
var _asked: int = -1


func _ready() -> void:
	var all: Variant = DataStore.get_fun("lamps").get("customers", [])
	_people = (all as Array).duplicate() if all is Array else []
	_people.shuffle()
	_people = _people.slice(0, mini(CUSTOMERS, _people.size()))
	if _people.is_empty():
		finished.emit.call_deferred([])
		return
	_next_customer(false)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	if _people.is_empty():
		return
	if _round >= _people.size():
		_pay()
	elif _feedback <= 0.0:
		_ask()


func _process(delta: float) -> void:
	super(delta)
	if _round >= _people.size():
		return
	if _feedback > 0.0:
		_feedback -= delta
		if _feedback <= 0.0:
			_next_customer(true)
		return
	_needle += _dir * (SWEEP_START + SWEEP_STEP * _round) * delta
	if _needle >= 1.0 or _needle <= 0.0:
		_needle = clampf(_needle, 0.0, 1.0)
		_dir = -_dir


func _next_customer(advance: bool) -> void:
	if advance:
		_round += 1
	_asked = -1
	_reply = ""
	_feedback_text = ""
	_needle = 0.0
	_dir = 1.0
	if _round < _people.size():
		_limit = clampi(int(_people[_round].get("max", 10)), 2, PRICE_TOP - 1)
	else:
		Sfx.play_ui(self, Sfx.CHEER if _sold >= FINE_SOLD else Sfx.SPLAT, -6.0)


## You name the price where the needle is.
func _ask() -> void:
	_asked = roundi(_needle * PRICE_TOP)
	var who: Dictionary = _people[_round]
	_feedback = FEEDBACK_SECONDS
	if _asked > _limit:
		_reply = str(who.get("walk", DataStore.pick_fun("lamps", "walk")))
		_feedback_text = DataStore.pick_fun("lamps", "too_much")
		_feedback_color = RED
		Sfx.play_ui(self, Sfx.SPLAT, -8.0)
		Events.shake_requested.emit(2.0)
		return
	var price: int = _asked + (PERFECT_BONUS if _limit - _asked <= PERFECT_GAP else 0)
	_sold += 1
	_earned += ceili(price / 2.0)
	GameState.add_stat("lamps_sold")
	_reply = str(who.get("buy", DataStore.pick_fun("lamps", "buy")))
	var perfect: bool = _limit - _asked <= PERFECT_GAP
	_feedback_text = (DataStore.pick_fun("lamps", "perfect") if perfect else DataStore.pick_fun("lamps", "sold")) % price
	_feedback_color = GOLD if perfect else GREEN
	Sfx.play_ui(self, Sfx.COIN, -4.0, 1.2 if perfect else 1.0)


func _pay() -> void:
	set_process_unhandled_input(false)
	QuestLog.add_asses(_earned)
	GameState.stats["lamps_best"] = maxi(GameState.get_stat("lamps_best"), _earned)
	var grade: String = "great" if _sold >= GREAT_SOLD else ("fine" if _sold >= FINE_SOLD else "awful")
	var results: Dictionary = DataStore.get_fun("lamps").get("result_lines", {})
	var lines: Array = (results.get(grade, []) as Array).duplicate()
	lines.append({"speaker": "narrator", "mood": "neutral", "text": text_of("lamps", "paid") % [_sold, _earned]})
	finished.emit(lines)


func _draw() -> void:
	draw_box()
	if _people.is_empty():
		return
	write_centred(320.0, 58.0, text_of("lamps", "title"), 14, GOLD)
	if _round >= _people.size():
		_draw_end()
		return
	write_centred(320.0, 74.0, "%d / %d" % [_round + 1, _people.size()], 10, CREAM_DIM)
	var who: Dictionary = _people[_round]
	write(Vector2(92.0, 98.0), str(who.get("who", "")), 12, TEAL)
	write(Vector2(92.0, 114.0), str(who.get("says", "")), 12, CREAM, 300.0)
	_draw_lamp()
	_draw_bar()
	if _feedback > 0.0:
		write(Vector2(92.0, 246.0), _reply, 12, CREAM_DIM, 456.0)
		write_centred(320.0, 274.0, _feedback_text, 15, _feedback_color)
	write(Vector2(92.0, 290.0), text_of("lamps", "help"), 10, CREAM_DIM)
	write(Vector2(470.0, 290.0), DataStore.get_ui_text("purse") % _earned, 10, GOLD)


## The lamp: a clay oil lamp with a little gladiator and his two left feet.
func _draw_lamp() -> void:
	var at: Vector2 = LAMP_AT + Vector2(150.0, 0.0)
	var clay: Color = Color("#B9573A")
	draw_circle(at, 26.0, clay)
	draw_rect(Rect2(at + Vector2(20.0, -7.0), Vector2(22.0, 14.0)), clay)
	draw_circle(at + Vector2(42.0, 0.0), 7.0, clay)
	draw_circle(at + Vector2(42.0, 0.0), 3.0, Color("#1E1419"))
	draw_circle(at, 18.0, Color("#8C3F2B"))
	var t: float = Time.get_ticks_msec() / 1000.0
	draw_circle(at + Vector2(46.0, -10.0 - sin(t * 9.0) * 2.0), 3.0 + sin(t * 13.0), GOLD)
	var ink: Color = Color("#EBC873")
	draw_circle(at + Vector2(0.0, -11.0), 3.0, ink)
	draw_line(at + Vector2(0.0, -8.0), at + Vector2(0.0, 3.0), ink, 2.0)
	draw_line(at + Vector2(0.0, -5.0), at + Vector2(8.0, -10.0), ink, 2.0)
	for x: float in [-5.0, 2.0]:
		draw_line(at + Vector2(0.0, 3.0), at + Vector2(x, 11.0), ink, 2.0)
		draw_line(at + Vector2(x, 11.0), at + Vector2(x - 4.0, 11.0), ink, 2.0)


## Green up to their limit, red past it, ticks every 5 asses, the needle.
func _draw_bar() -> void:
	var edge: float = BAR.size.x * float(_limit) / PRICE_TOP
	draw_rect(Rect2(BAR.position, Vector2(edge, BAR.size.y)), Color(GREEN, 0.7))
	draw_rect(Rect2(BAR.position + Vector2(edge, 0.0), Vector2(BAR.size.x - edge, BAR.size.y)), Color(RED, 0.7))
	var perfect: float = BAR.size.x * float(PERFECT_GAP) / PRICE_TOP
	draw_rect(Rect2(BAR.position + Vector2(edge - perfect, 0.0), Vector2(perfect, BAR.size.y)), GOLD)
	for asses: int in range(0, PRICE_TOP + 1, 5):
		var x: float = BAR.position.x + BAR.size.x * asses / PRICE_TOP
		write_centred(x, BAR.end.y + 12.0, str(asses), 9, CREAM_DIM)
	var at: float = _needle if _asked < 0 else float(_asked) / PRICE_TOP
	var nx: float = BAR.position.x + BAR.size.x * at
	draw_colored_polygon(PackedVector2Array([Vector2(nx, BAR.position.y - 2.0), Vector2(nx - 6.0, BAR.position.y - 12.0), Vector2(nx + 6.0, BAR.position.y - 12.0)]), CREAM)
	draw_rect(Rect2(nx - 1.0, BAR.position.y - 2.0, 2.0, BAR.size.y + 4.0), CREAM)
	write_centred(nx, BAR.position.y - 16.0, str(roundi(at * PRICE_TOP)), 11, CREAM)


func _draw_end() -> void:
	write_centred(320.0, 140.0, text_of("lamps", "sold_count") % _sold, 18, GREEN if _sold >= FINE_SOLD else RED)
	write_centred(320.0, 170.0, DataStore.get_ui_text("purse") % _earned, 14, GOLD)
	write_centred(320.0, 210.0, text_of("lamps", "press"), 11, CREAM_DIM)
