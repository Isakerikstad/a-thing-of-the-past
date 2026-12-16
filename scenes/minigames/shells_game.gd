# res://scenes/minigames/shells_game.gd
class_name ShellsGame
extends HustlePanel
## Lucrio's walnut and three cups in the Forum. Watch the walnut, the cups
## swap (more and faster every round), pick a cup. Find it and the pot
## doubles: go again or take the money. From the second round Lucrio may
## palm the walnut: a gold glint at his sleeve. Then every cup is empty, and
## only grabbing his sleeve (Shift) wins, at double. Grab an honest sleeve
## and you lose the pot. Text: hustles.json "fun" -> "shells".

enum Step { SHOW, SHUFFLE, PICK, REVEAL, RIDE }

const SLOT_X: Array[float] = [220.0, 320.0, 420.0]
const CUP_Y: float = 176.0
const SHOW_SECONDS: float = 1.4
const REVEAL_SECONDS: float = 1.4
const FIRST_SWAPS: int = 5
const MORE_SWAPS: int = 2           # each round
const FIRST_SWAP_SECONDS: float = 0.42
const SWAP_FASTER: float = 0.06
const FASTEST_SWAP: float = 0.15
const CHEAT_CHANCE: Array[float] = [0.0, 0.35, 0.55, 0.7]
const GLINT_SECONDS: float = 0.3
const CUP_COLOR: Color = Color("#B9573A")
const NUT_COLOR: Color = Color("#7A4A32")

var _step: Step = Step.SHOW
var _round: int = 1
var _pot: int = 1
var _slot_of: Array[int] = [0, 1, 2]    # cup -> slot
var _nut_cup: int = 0
var _cheated: bool = false
var _swaps_left: int = 0
var _swap: Vector2i = Vector2i(0, 1)    # the two cups swapping now
var _swap_t: float = 0.0
var _swap_seconds: float = FIRST_SWAP_SECONDS
var _glint_at: int = -1                  # the swap that palms it
var _glint: float = 0.0
var _left: float = SHOW_SECONDS
var _pick: int = 1
var _lifted: int = -1
var _say_text: String = ""
var _say_color: Color = CREAM


func play_started() -> void:
	_pot = maxi(stake, 1)
	_start_round()


func _start_round() -> void:
	_step = Step.SHOW
	_left = SHOW_SECONDS
	_lifted = _cup_at(randi() % 3)
	_nut_cup = _lifted
	_cheated = randf() < CHEAT_CHANCE[mini(_round - 1, CHEAT_CHANCE.size() - 1)]
	_swaps_left = FIRST_SWAPS + MORE_SWAPS * (_round - 1)
	_glint_at = randi_range(1, _swaps_left - 1) if _cheated else -1
	_swap_seconds = maxf(FIRST_SWAP_SECONDS - SWAP_FASTER * (_round - 1), FASTEST_SWAP)
	_say_text = text_of("shells", "help")
	_say_color = CREAM_DIM


func play_input(event: InputEvent) -> void:
	if _step == Step.PICK:
		_pick_input(event)
	elif _step == Step.RIDE:
		if event.is_action_pressed("interact"):
			get_viewport().set_input_as_handled()
			_round += 1
			_start_round()
		elif event.is_action_pressed("move_down"):
			get_viewport().set_input_as_handled()
			_take_money()


func _pick_input(event: InputEvent) -> void:
	if event.is_action_pressed("move_left"):
		_pick = maxi(_pick - 1, 0)
	elif event.is_action_pressed("move_right"):
		_pick = mini(_pick + 1, 2)
	elif event.is_action_pressed("interact"):
		_lift(_cup_at(_pick))
	elif event.is_action_pressed("run"):
		_grab_sleeve()
	else:
		return
	get_viewport().set_input_as_handled()
	Sfx.play_ui(self, Sfx.TICK, -10.0)


func _process(delta: float) -> void:
	super(delta)
	if phase != Phase.PLAY:
		return
	_glint = maxf(_glint - delta, 0.0)
	match _step:
		Step.SHOW:
			_left -= delta
			if _left <= 0.0:
				_lifted = -1
				_step = Step.SHUFFLE
				_next_swap()
		Step.SHUFFLE:
			_swap_t += delta / _swap_seconds
			if _swap_t >= 1.0:
				_end_swap()
		Step.REVEAL:
			_left -= delta
			if _left <= 0.0:
				_after_reveal()


func _next_swap() -> void:
	var a: int = randi() % 3
	var b: int = (a + 1 + randi() % 2) % 3
	_swap = Vector2i(a, b)
	_swap_t = 0.0
	Sfx.play_ui(self, Sfx.STEPS[randi() % Sfx.STEPS.size()], -12.0, 1.6)


func _end_swap() -> void:
	var slot_a: int = _slot_of[_swap.x]
	_slot_of[_swap.x] = _slot_of[_swap.y]
	_slot_of[_swap.y] = slot_a
	_swaps_left -= 1
	if _swaps_left == _glint_at:
		_glint = GLINT_SECONDS
		_nut_cup = -1
	if _swaps_left > 0:
		_next_swap()
	else:
		_step = Step.PICK
		_say_text = text_of("shells", "pick")
		_say_color = TEAL


func _cup_at(slot: int) -> int:
	return _slot_of.find(slot)


func _lift(cup: int) -> void:
	_lifted = cup
	_step = Step.REVEAL
	_left = REVEAL_SECONDS
	if cup == _nut_cup:
		_pot *= 2
		_say(one_of("shells", "win"), GREEN)
		Sfx.play_ui(self, Sfx.COIN, -4.0)
	elif _cheated:
		_say(text_of("shells", "palmed"), RED)
		Sfx.play_ui(self, Sfx.SPLAT, -6.0)
	else:
		_say(one_of("shells", "lose"), RED)
		Sfx.play_ui(self, Sfx.SPLAT, -6.0)


func _grab_sleeve() -> void:
	_step = Step.REVEAL
	_left = REVEAL_SECONDS
	Events.shake_requested.emit(3.0)
	Sfx.play_ui(self, Sfx.PUNCH, -6.0)
	if _cheated:
		_pot *= 2
		_say(one_of("shells", "caught"), GREEN)
	else:
		_say(one_of("shells", "wrong_grab"), RED)


func _after_reveal() -> void:
	if _say_color != GREEN:
		GameState.add_stat("walnuts_lost")
		_finish("lost", 0)
	elif _cheated:
		GameState.add_stat("walnuts_won")
		_finish("caught", _pot)
	else:
		_step = Step.RIDE
		_say_text = text_of("shells", "ride")
		_say_color = TEAL


func _take_money() -> void:
	GameState.add_stat("walnuts_won")
	_finish("won", _pot)


func _finish(result: String, pot: int) -> void:
	var paid: int = Hustles.pay_win(pot if stake > 0 else floori(pot / 2.0))
	var lines: Array = result_lines("shells", result)
	lines.append({"speaker": "narrator", "mood": "neutral", "text": text_of("shells", "paid") % [paid, stake]})
	_say_text = text_of("shells", "press")
	_say_color = CREAM_DIM
	end_game(lines)


func _say(text: String, color: Color) -> void:
	_say_text = text
	_say_color = color


func _draw() -> void:
	draw_box()
	if phase == Phase.STAKE:
		draw_stake_screen(text_of("shells", "title"))
		return
	write_centred(320.0, 58.0, text_of("shells", "title"), 14, GOLD)
	write(Vector2(90.0, 80.0), text_of("shells", "round") % _round, 11, CREAM)
	write(Vector2(430.0, 80.0), text_of("shells", "pot") % (_pot if stake > 0 else floori(_pot / 2.0)), 11, GOLD)
	draw_rect(Rect2(150.0, 196.0, 340.0, 12.0), Color("#5A3A28"))
	_draw_hands()
	for cup: int in 3:
		_draw_cup(cup)
	if _step == Step.PICK:
		var x: float = SLOT_X[_pick]
		draw_colored_polygon(PackedVector2Array([Vector2(x - 6.0, 222.0), Vector2(x + 6.0, 222.0), Vector2(x, 214.0)]), GOLD)
	write_centred(320.0, 256.0, _say_text, 12, _say_color)


func _cup_pos(cup: int) -> Vector2:
	var x: float = SLOT_X[_slot_of[cup]]
	if _step == Step.SHUFFLE and (cup == _swap.x or cup == _swap.y):
		var other: int = _swap.y if cup == _swap.x else _swap.x
		var t: float = smoothstep(0.0, 1.0, _swap_t)
		x = lerpf(SLOT_X[_slot_of[cup]], SLOT_X[_slot_of[other]], t)
		var y_arc: float = sin(t * PI) * 22.0 * (1.0 if cup == _swap.x else -1.0)
		return Vector2(x, CUP_Y - y_arc)
	return Vector2(x, CUP_Y)


func _draw_cup(cup: int) -> void:
	var at: Vector2 = _cup_pos(cup)
	var lift: float = 26.0 if cup == _lifted else 0.0
	if cup == _lifted and cup == _nut_cup:
		draw_circle(at + Vector2(0.0, 14.0), 7.0, NUT_COLOR)
		draw_line(at + Vector2(0.0, 8.0), at + Vector2(0.0, 20.0), NUT_COLOR.darkened(0.4), 1.0)
	var top: float = at.y - 18.0 - lift
	var cup_shape: PackedVector2Array = [Vector2(at.x - 10.0, top), Vector2(at.x + 10.0, top),
		Vector2(at.x + 18.0, at.y + 20.0 - lift), Vector2(at.x - 18.0, at.y + 20.0 - lift)]
	draw_colored_polygon(cup_shape, CUP_COLOR)
	draw_line(Vector2(at.x - 12.0, at.y - 6.0 - lift), Vector2(at.x + 12.0, at.y - 6.0 - lift), CUP_COLOR.lightened(0.25), 2.0)


## Lucrio's hands over the table; a glint when he palms the walnut.
func _draw_hands() -> void:
	var t: float = Time.get_ticks_msec() / 1000.0
	var moving: float = 1.0 if _step == Step.SHUFFLE else 0.2
	for side: float in [-1.0, 1.0]:
		var at: Vector2 = Vector2(320.0 + side * (130.0 + sin(t * 9.0 + side) * 8.0 * moving), 214.0)
		draw_rect(Rect2(at - Vector2(12.0, 0.0), Vector2(24.0, 10.0)), Color("#D9A173"))
		draw_rect(Rect2(at + Vector2(side * 12.0 - (6.0 if side < 0.0 else 0.0), -3.0), Vector2(6.0, 16.0)), Color("#3C7391"))
	if _glint > 0.0:
		var sleeve: Vector2 = Vector2(320.0 + 142.0 + sin(t * 9.0 + 1.0) * 8.0, 210.0)
		draw_circle(sleeve, 3.0 + _glint * 6.0, Color(GOLD, _glint / GLINT_SECONDS))
		draw_line(sleeve - Vector2(8.0, 0.0), sleeve + Vector2(8.0, 0.0), Color(CREAM, _glint / GLINT_SECONDS), 1.0)
