# res://scenes/minigames/fishing_game.gd
class_name FishingGame
extends HustlePanel
## Old Silo's rod on the Tiber quay. 75 seconds of fishing: stop the swinging
## bar to cast (far out bites bigger fish), wait for the float to go right
## under (nibbles first: don't strike at those), strike with E, then reel:
## hold E to lift the net, let go to drop it, keep the fish inside it until
## the catch bar fills. Silo buys the basket, sandals and wigs included.
## Text: hustles.json "fun" -> "fishing".

enum Step { CAST, WAIT, BITE, REEL, NOTE }

const SECONDS: float = 75.0
const CAST_SWING: float = 1.6              # power bar sweeps per second
const WAIT_SECONDS: Vector2 = Vector2(1.4, 4.2)
const NIBBLE_CHANCE: float = 0.6
const BITE_WINDOW: float = 0.75
const NOTE_SECONDS: float = 1.2
const NET_SIZE: float = 0.26
const NET_LIFT: float = 2.6                # holding E: up per second per second
const NET_FALL: float = 1.9
const CATCH_GAIN: float = 0.34
const CATCH_LOSS: float = 0.24
const FISH_SPEED: float = 0.55             # times the catch's "fight"
const FAR_BONUS: float = 1.2               # good fish weight times this at full cast
const WATER: Rect2 = Rect2(82.0, 120.0, 380.0, 150.0)
const METER: Rect2 = Rect2(496.0, 96.0, 22.0, 170.0)

var _left: float = SECONDS
var _step: Step = Step.CAST
var _power: float = 0.0
var _cast: float = 0.5
var _wait: float = 0.0
var _nibble_at: float = -1.0
var _dip: float = 0.0
var _catch: Dictionary = {}
var _fish: float = 0.5
var _fish_goal: float = 0.5
var _net: float = 0.3
var _net_speed: float = 0.0
var _progress: float = 0.0
var _note: float = 0.0
var _note_text: String = ""
var _note_color: Color = CREAM
var _basket: Array = []
var _basket_asses: int = 0


func _init() -> void:
	super()
	has_stake = false


func play_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	match _step:
		Step.CAST:
			_cast = 0.15 + 0.85 * _power
			_step = Step.WAIT
			_wait = randf_range(WAIT_SECONDS.x, WAIT_SECONDS.y)
			_nibble_at = _wait * randf_range(0.3, 0.7) if randf() < NIBBLE_CHANCE else -1.0
			Sfx.play_ui(self, Sfx.FLAP, -8.0, 0.7)
		Step.WAIT:
			_tell(one_of("fishing", "early"), RED)
		Step.BITE:
			_start_reel()


func _process(delta: float) -> void:
	super(delta)
	if phase != Phase.PLAY:
		return
	_left -= delta
	_dip = maxf(_dip - delta * 3.0, 0.0)
	if _left <= 0.0:
		_end_session()
		return
	match _step:
		Step.CAST:
			_power = absf(sin(Time.get_ticks_msec() / 1000.0 * CAST_SWING * PI))
		Step.WAIT:
			_tick_wait(delta)
		Step.BITE:
			_wait -= delta
			_dip = 1.0
			if _wait <= 0.0:
				_tell(one_of("fishing", "late"), RED)
		Step.REEL:
			_tick_reel(delta)
		Step.NOTE:
			_note -= delta
			if _note <= 0.0:
				_step = Step.CAST


func _tick_wait(delta: float) -> void:
	var before: float = _wait
	_wait -= delta
	if _nibble_at > 0.0 and before > _nibble_at and _wait <= _nibble_at:
		_dip = 0.4
		Sfx.play_ui(self, Sfx.TICK, -12.0, 0.6)
	if _wait <= 0.0:
		_step = Step.BITE
		_wait = BITE_WINDOW
		_catch = _pick_catch()
		Sfx.play_ui(self, Sfx.SPLAT, -6.0, 1.4)


func _start_reel() -> void:
	_step = Step.REEL
	_fish = 0.5
	_fish_goal = randf()
	_net = 0.35
	_net_speed = 0.0
	_progress = 0.3
	Sfx.play_ui(self, Sfx.POP, -6.0)


func _tick_reel(delta: float) -> void:
	var fight: float = float(_catch.get("fight", 0.5))
	if absf(_fish - _fish_goal) < 0.03 or randf() < delta * (0.8 + fight * 2.0):
		_fish_goal = randf()
	_fish = move_toward(_fish, _fish_goal, delta * FISH_SPEED * (0.4 + fight * 1.6))
	_net_speed += (NET_LIFT if Input.is_action_pressed("interact") else -NET_FALL) * delta
	_net = _net + _net_speed * delta
	if _net <= 0.0 or _net >= 1.0 - NET_SIZE:
		_net = clampf(_net, 0.0, 1.0 - NET_SIZE)
		_net_speed *= -0.3
	var inside: bool = _fish >= _net and _fish <= _net + NET_SIZE
	_progress += (CATCH_GAIN if inside else -CATCH_LOSS) * delta
	if _progress >= 1.0:
		_landed()
	elif _progress <= 0.0:
		_tell(one_of("fishing", "lost"), RED)


func _landed() -> void:
	var price: int = int(_catch.get("price", 1))
	_basket.append(str(_catch.get("name", "")))
	_basket_asses += price
	GameState.add_stat("fish_caught")
	Sfx.play_ui(self, Sfx.COIN, -4.0)
	_tell(text_of("fishing", "got") % [str(_catch.get("name", "")), price], GREEN)


## Weighted pick; a long cast makes the good fish likelier.
func _pick_catch() -> Dictionary:
	var catches: Array = DataStore.get_fun("fishing").get("catches", []) as Array
	var total: float = 0.0
	var weights: Array[float] = []
	for each: Variant in catches:
		var weight: float = float(each.get("weight", 1))
		if int(each.get("price", 0)) >= 5:
			weight *= 1.0 + FAR_BONUS * _cast
		weights.append(weight)
		total += weight
	var roll: float = randf() * total
	for i: int in catches.size():
		roll -= weights[i]
		if roll <= 0.0:
			return catches[i]
	return catches.back() if not catches.is_empty() else {}


func _tell(text: String, color: Color) -> void:
	_step = Step.NOTE
	_note = NOTE_SECONDS
	_note_text = text
	_note_color = color


func _end_session() -> void:
	_left = 0.0
	var paid: int = Hustles.pay_win(_basket_asses)
	var lines: Array = result_lines("fishing", "good" if _basket_asses >= 15 else "bad")
	lines.append({"speaker": "narrator", "mood": "neutral", "text": text_of("fishing", "paid") % paid})
	Sfx.play_ui(self, Sfx.CHEER if _basket_asses >= 15 else Sfx.SPLAT, -6.0)
	end_game(lines)


func _draw() -> void:
	draw_box()
	write_centred(320.0, 56.0, text_of("fishing", "title"), 14, GOLD)
	write(Vector2(90.0, 78.0), text_of("fishing", "time") % ceili(maxf(_left, 0.0)), 11, CREAM if _left > 10.0 else RED)
	write(Vector2(300.0, 78.0), text_of("fishing", "caught_total") % _basket_asses, 11, GOLD)
	_draw_river()
	if _step == Step.REEL:
		_draw_meter()
	var help: String = ""
	match _step:
		Step.CAST:
			help = text_of("fishing", "cast")
			_bar(Rect2(90.0, 98.0, 120.0, 8.0), _power, GOLD)
		Step.WAIT, Step.BITE:
			help = text_of("fishing", "wait")
		Step.REEL:
			help = text_of("fishing", "reel")
		Step.NOTE:
			help = _note_text
	if phase == Phase.OVER:
		draw_rect(WATER, Color(0.0, 0.0, 0.0, 0.55))
		write_centred(272.0, 186.0, text_of("fishing", "over") % [_basket.size(), _basket_asses], 15, GREEN if _basket_asses >= 15 else CREAM)
		help = text_of("fishing", "press")
	write_centred(300.0, 288.0, help, 11, _note_color if _step == Step.NOTE and phase == Phase.PLAY else TEAL)


## Water with ripples, the quay, you with the rod, the line and the float.
func _draw_river() -> void:
	draw_rect(Rect2(WATER.position.x, WATER.position.y - 22.0, WATER.size.x, 22.0), Color("#8FBCC4"))
	draw_rect(Rect2(WATER.position.x, WATER.position.y - 8.0, WATER.size.x, 8.0), Color("#6B7338"))
	for i: int in 9:  # the far bank: Trastevere roofs
		draw_rect(Rect2(WATER.position.x + 10.0 + i * 42.0, WATER.position.y - 16.0 - (i % 3) * 3.0, 26.0, 9.0 + (i % 3) * 3.0), Color("#B9573A"))
	draw_rect(WATER, Color("#2C4A4F"))
	var t: float = Time.get_ticks_msec() / 1000.0
	for i: int in 14:
		var x: float = WATER.position.x + fposmod(i * 41.0 + t * 12.0, WATER.size.x - 16.0)
		var y: float = WATER.position.y + 10.0 + (i * 37) % int(WATER.size.y - 20.0)
		draw_line(Vector2(x, y), Vector2(x + 10.0, y), Color(TEAL, 0.25), 1.0)
	draw_rect(Rect2(WATER.position.x, WATER.end.y - 16.0, 70.0, 16.0), Color("#B89F7E"))
	var you: Vector2 = Vector2(WATER.position.x + 34.0, WATER.end.y - 16.0)
	draw_rect(Rect2(you + Vector2(-4.0, -14.0), Vector2(8.0, 14.0)), TEAL)
	draw_circle(you + Vector2(0.0, -18.0), 4.0, Color("#D9A173"))
	var tip: Vector2 = you + Vector2(28.0, -40.0)
	draw_line(you + Vector2(2.0, -10.0), tip, Color("#7A4A32"), 2.0)
	if _step in [Step.CAST, Step.NOTE] or phase == Phase.OVER:
		return
	var float_at: Vector2 = Vector2(WATER.position.x + 90.0 + _cast * (WATER.size.x - 120.0), WATER.position.y + 60.0 + sin(t * 2.0) * 2.0)
	float_at.y += _dip * 6.0
	draw_line(tip, float_at, Color(CREAM, 0.6), 1.0)
	if _dip < 0.9:
		draw_circle(float_at, 3.0, RED)
	else:
		draw_arc(float_at, 6.0 + sin(t * 20.0) * 2.0, 0.0, TAU, 12, CREAM, 1.0)


func _draw_meter() -> void:
	draw_rect(METER, Color(0.0, 0.0, 0.0, 0.6))
	var net_top: float = METER.end.y - (_net + NET_SIZE) * METER.size.y
	draw_rect(Rect2(METER.position.x + 2.0, net_top, METER.size.x - 4.0, NET_SIZE * METER.size.y), Color(GREEN, 0.7))
	var fish_y: float = METER.end.y - _fish * METER.size.y
	draw_rect(Rect2(METER.position.x + 4.0, fish_y - 3.0, METER.size.x - 8.0, 6.0), GOLD)
	draw_rect(METER, CREAM_DIM, false, 1.0)
	var progress: Rect2 = Rect2(METER.end.x + 6.0, METER.position.y, 6.0, METER.size.y)
	draw_rect(progress, Color(0.0, 0.0, 0.0, 0.6))
	var filled: float = clampf(_progress, 0.0, 1.0) * progress.size.y
	draw_rect(Rect2(progress.position.x, progress.end.y - filled, 6.0, filled), TEAL)


func _bar(rect: Rect2, amount: float, color: Color) -> void:
	draw_rect(rect, Color(0.0, 0.0, 0.0, 0.5))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(amount, 0.0, 1.0), rect.size.y)), color)
	draw_rect(rect, CREAM_DIM, false, 1.0)
