# res://scenes/minigames/pour_game.gd
class_name PourGame
extends HustlePanel
## Vappa's rush at Asellina's counter. Three stools, drinkers who each want
## their wine mixed their own way (Romans water it, Gauls drink it neat).
## Left/Right picks a customer, Up/Down the jug (wine or water), hold E to
## pour, Shift slides the cup over. The gold line is how full, the red tick
## how much of it wine. Too much and it's in his lap. Wait too long and he
## leaves. 70 seconds; tips are yours. Text: hustles.json "fun" -> "pour".

const SECONDS: float = 70.0
const SEAT_X: Array[float] = [200.0, 320.0, 440.0]
const CUP: Vector2 = Vector2(28.0, 44.0)
const CUP_TOP: float = 168.0
const POUR_RATE: float = 0.55               # cups per second
const SPILL_AT: float = 1.08
const PERFECT_ERROR: float = 0.07
const OK_ERROR: float = 0.15
const PERFECT_TIP: int = 4
const OK_TIP: int = 2
const PATIENCE: float = 17.0
const ARRIVE_GAP: Vector2 = Vector2(0.8, 2.6)
const WINE: Color = Color("#A32E2B")
const WATER: Color = Color("#8FBCC4")
const SKINS: Array[Color] = [Color("#D9A173"), Color("#A86F48"), Color("#7A4A32")]

var _left: float = SECONDS
var _seats: Array = [{}, {}, {}]   # {} empty, else {"order", "who", "wine", "water", "wait", "skin"}
var _arrive: Array[float] = [0.3, 1.2, 2.0]
var _seat: int = 1
var _jug: int = 0                  # 0 wine, 1 water
var _tips: int = 0
var _served: int = 0
var _say_text: String = ""
var _say_left: float = 0.0
var _say_color: Color = CREAM


func _init() -> void:
	super()
	has_stake = false


func play_input(event: InputEvent) -> void:
	if event.is_action_pressed("move_left"):
		_seat = maxi(_seat - 1, 0)
	elif event.is_action_pressed("move_right"):
		_seat = mini(_seat + 1, 2)
	elif event.is_action_pressed("move_up") or event.is_action_pressed("move_down"):
		_jug = 1 - _jug
	elif event.is_action_pressed("run"):
		_serve(_seat)
	else:
		return
	get_viewport().set_input_as_handled()
	Sfx.play_ui(self, Sfx.TICK, -12.0)


func _process(delta: float) -> void:
	super(delta)
	if phase != Phase.PLAY:
		return
	_left -= delta
	_say_left = maxf(_say_left - delta, 0.0)
	if _left <= 0.0:
		_close()
		return
	for i: int in 3:
		_tick_seat(i, delta)
	if Input.is_action_pressed("interact"):
		_pour(delta)


func _tick_seat(i: int, delta: float) -> void:
	var seat: Dictionary = _seats[i]
	if seat.is_empty():
		_arrive[i] -= delta
		if _arrive[i] <= 0.0:
			_seats[i] = _new_customer()
		return
	seat["wait"] = float(seat["wait"]) - delta
	if float(seat["wait"]) <= 0.0:
		_say(one_of("pour", "walked"), RED)
		_empty(i)


func _new_customer() -> Dictionary:
	var orders: Array = DataStore.get_fun("pour").get("orders", []) as Array
	var who: Array = DataStore.get_fun("pour").get("who", ["Someone"]) as Array
	var faster: float = 0.75 + 0.25 * (_left / SECONDS)
	return {"order": orders.pick_random(), "who": str(who.pick_random()), "wine": 0.0, "water": 0.0,
		"wait": PATIENCE * faster, "skin": SKINS.pick_random()}


func _pour(delta: float) -> void:
	var seat: Dictionary = _seats[_seat]
	if seat.is_empty():
		return
	var key: String = "wine" if _jug == 0 else "water"
	seat[key] = float(seat[key]) + POUR_RATE * delta
	if float(seat["wine"]) + float(seat["water"]) > SPILL_AT:
		Events.shake_requested.emit(3.0)
		Sfx.play_ui(self, Sfx.SPLAT, -4.0)
		_say(one_of("pour", "spill"), RED)
		_empty(_seat)


func _serve(i: int) -> void:
	var seat: Dictionary = _seats[i]
	if seat.is_empty():
		return
	var order: Dictionary = seat["order"]
	var want_wine: float = float(order.get("wine", 0.5)) * float(order.get("total", 1.0))
	var want_water: float = float(order.get("total", 1.0)) - want_wine
	var error: float = maxf(absf(float(seat["wine"]) - want_wine), absf(float(seat["water"]) - want_water))
	if error <= OK_ERROR:
		var tip: int = PERFECT_TIP if error <= PERFECT_ERROR else OK_TIP
		_tips += tip
		_served += 1
		GameState.add_stat("drinks_poured")
		Sfx.play_ui(self, Sfx.COIN, -4.0)
		_say(one_of("pour", "perfect" if tip == PERFECT_TIP else "ok") % tip, GREEN if tip == PERFECT_TIP else CREAM)
	else:
		Sfx.play_ui(self, Sfx.FART, -6.0)
		_say(one_of("pour", "wrong"), RED)
	_empty(i)


func _empty(i: int) -> void:
	_seats[i] = {}
	_arrive[i] = randf_range(ARRIVE_GAP.x, ARRIVE_GAP.y)


func _say(text: String, color: Color) -> void:
	_say_text = text
	_say_color = color
	_say_left = 1.3


func _close() -> void:
	_left = 0.0
	var paid: int = Hustles.pay_win(_tips)
	var lines: Array = result_lines("pour", "good" if _served >= 8 else "bad")
	lines.append({"speaker": "narrator", "mood": "neutral", "text": text_of("pour", "paid") % [_served, paid]})
	Sfx.play_ui(self, Sfx.CHEER if _served >= 8 else Sfx.SPLAT, -6.0)
	end_game(lines)


func _draw() -> void:
	draw_box()
	write_centred(320.0, 56.0, text_of("pour", "title"), 14, GOLD)
	write(Vector2(90.0, 76.0), text_of("pour", "time") % ceili(maxf(_left, 0.0)), 11, CREAM if _left > 10.0 else RED)
	write(Vector2(470.0, 76.0), text_of("pour", "tips") % _tips, 11, GOLD)
	draw_rect(Rect2(90.0, CUP_TOP + CUP.y, 460.0, 14.0), Color("#5A3A28"))
	for i: int in 3:
		_draw_seat(i)
	_draw_jugs()
	if phase == Phase.OVER:
		draw_rect(Rect2(82.0, 88.0, 476.0, 180.0), Color(0.0, 0.0, 0.0, 0.6))
		write_centred(320.0, 170.0, text_of("pour", "over") % [_served, _tips], 15, GREEN if _served >= 8 else CREAM)
		write_centred(320.0, 196.0, text_of("pour", "press"), 11, CREAM_DIM)
	elif _say_left > 0.0:
		write_centred(320.0, 92.0, _say_text, 13, _say_color)
	write(Vector2(250.0, 280.0), text_of("pour", "help"), 9, TEAL, 300.0)


## The drinker, what he wants, his cup with the lines, his patience.
func _draw_seat(i: int) -> void:
	var x: float = SEAT_X[i]
	var seat: Dictionary = _seats[i]
	if i == _seat:
		draw_rect(Rect2(x - 52.0, 100.0, 104.0, 140.0), Color(GOLD, 0.12))
	if seat.is_empty():
		return
	draw_circle(Vector2(x, 128.0), 10.0, seat["skin"])
	draw_rect(Rect2(x - 14.0, 138.0, 28.0, 26.0), Color("#575A63"))
	write_centred(x, 112.0, str(seat["who"]), 9, CREAM_DIM)
	var order: Dictionary = seat["order"]
	write(Vector2(x - 50.0, 248.0), str(order.get("say", "")), 9, CREAM, 100.0)
	var cup: Rect2 = Rect2(x - CUP.x / 2.0, CUP_TOP, CUP.x, CUP.y)
	draw_rect(cup, Color(0.0, 0.0, 0.0, 0.5))
	var wine_h: float = float(seat["wine"]) * CUP.y
	var water_h: float = float(seat["water"]) * CUP.y
	draw_rect(Rect2(cup.position.x, cup.end.y - wine_h, CUP.x, wine_h), WINE)
	draw_rect(Rect2(cup.position.x, cup.end.y - wine_h - water_h, CUP.x, water_h), Color(WATER, 0.8))
	draw_rect(cup, CREAM_DIM, false, 1.0)
	var total_y: float = cup.end.y - float(order.get("total", 1.0)) * CUP.y
	draw_line(Vector2(cup.position.x - 4.0, total_y), Vector2(cup.end.x + 4.0, total_y), GOLD, 1.0)
	var wine_y: float = cup.end.y - float(order.get("wine", 0.5)) * float(order.get("total", 1.0)) * CUP.y
	draw_line(Vector2(cup.position.x - 8.0, wine_y), Vector2(cup.end.x, wine_y), Color("#F08080"), 1.0)
	draw_rect(Rect2(cup.position.x - 10.0, wine_y - 2.0, 4.0, 4.0), Color("#F08080"))
	var patience: float = clampf(float(seat["wait"]) / PATIENCE, 0.0, 1.0)
	draw_rect(Rect2(x - 20.0, 236.0, 40.0 * patience, 3.0), GREEN if patience > 0.35 else RED)


## The jugs at the bottom (the chosen one lit), and a stream while you pour.
func _draw_jugs() -> void:
	var names: Array = DataStore.get_fun("pour").get("jugs", ["Wine", "Water"]) as Array
	for j: int in 2:
		var at: Vector2 = Vector2(110.0 + j * 70.0, 284.0)
		if j == _jug:
			draw_rect(Rect2(at + Vector2(-14.0, -14.0), Vector2(64.0, 20.0)), Color(GOLD, 0.25))
		draw_rect(Rect2(at + Vector2(-10.0, -11.0), Vector2(10.0, 14.0)), WINE if j == 0 else WATER)
		write(at + Vector2(4.0, 0.0), str(names[j]), 10, CREAM if j == _jug else CREAM_DIM)
	if phase == Phase.PLAY and Input.is_action_pressed("interact") and not _seats[_seat].is_empty():
		var x: float = SEAT_X[_seat] + 4.0
		draw_line(Vector2(x, CUP_TOP - 22.0), Vector2(x, CUP_TOP + CUP.y - 2.0), WINE if _jug == 0 else WATER, 3.0)
		draw_rect(Rect2(x - 2.0, CUP_TOP - 34.0, 16.0, 12.0), WINE if _jug == 0 else WATER)
