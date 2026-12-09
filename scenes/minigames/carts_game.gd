# res://scenes/minigames/carts_game.gd
class_name CartsGame
extends MinigamePanel
## Night run for Asellina. Carts may only drive in Rome at night (Caesar's
## law), so after dark the street is a racetrack. Hop across five lanes of
## carts, oxen and litters to the wine cart, grab an amphora, hop back to
## the tavern door. A cart hits you: back to the door, and the amphora
## smashes if you had one. Arrows hop. 45 seconds. Each trip is faster.
## Text: talks.json "fun" -> "carts".

const SECONDS: float = 45.0
const COLS: int = 19
const LANES: int = 5
const CELL: float = 24.0
const ORIGIN: Vector2 = Vector2(92.0, 84.0)   # top-left of the top pavement
const START_COL: int = 9
const PAY: int = 5
## Lane speeds in px/s (first trip), and how much faster each delivery.
const LANE_SPEEDS: Array[float] = [46.0, 70.0, 38.0, 88.0, 56.0]
const SPEED_STEP: float = 0.12
const HIT_SHRINK: float = 5.0
const HURT_SECONDS: float = 0.8
const FEEDBACK_SECONDS: float = 1.0
const GREAT_TRIPS: int = 5
const FINE_TRIPS: int = 3
## Vehicle kinds: length in cells and colour.
const KINDS: Dictionary = {
	"cart": [2, Color("#8C5A3C")], "ox": [3, Color("#A89F8C")], "litter": [3, Color("#A32E2B")],
}
const LANE_KINDS: Array = [["cart", "cart", "cart"], ["litter", "cart"], ["ox", "ox"], ["cart", "cart", "cart", "cart"], ["litter", "ox", "cart"]]

var _left: float = SECONDS
var _col: int = START_COL
var _row: int = LANES + 1
var _carrying: bool = false
var _trips: int = 0
var _smashed: int = 0
var _hurt: float = 0.0
var _vehicles: Array = []     # [{"lane", "x", "len", "kind"}]
var _feedback: float = 0.0
var _feedback_text: String = ""
var _feedback_color: Color = CREAM
var _over: bool = false


func _ready() -> void:
	for lane: int in LANES:
		var kinds: Array = LANE_KINDS[lane]
		var gap: float = COLS * CELL / kinds.size()
		for i: int in kinds.size():
			var kind: String = str(kinds[i])
			_vehicles.append({"lane": lane, "x": i * gap + randf_range(0.0, gap * 0.4), "len": int(KINDS[kind][0]), "kind": kind})


func _unhandled_input(event: InputEvent) -> void:
	if _over:
		if event.is_action_pressed("interact"):
			get_viewport().set_input_as_handled()
			_pay()
		return
	var step: Vector2i = Vector2i.ZERO
	if event.is_action_pressed("move_up"):
		step = Vector2i(0, -1)
	elif event.is_action_pressed("move_down"):
		step = Vector2i(0, 1)
	elif event.is_action_pressed("move_left"):
		step = Vector2i(-1, 0)
	elif event.is_action_pressed("move_right"):
		step = Vector2i(1, 0)
	if step == Vector2i.ZERO:
		return
	get_viewport().set_input_as_handled()
	if _hurt > 0.0:
		return
	_col = clampi(_col + step.x, 0, COLS - 1)
	_row = clampi(_row + step.y, 0, LANES + 1)
	Sfx.play_ui(self, Sfx.STEPS[randi() % Sfx.STEPS.size()], -10.0)
	_check_ends()


func _process(delta: float) -> void:
	super(delta)
	if _over:
		return
	_left -= delta
	_hurt = maxf(_hurt - delta, 0.0)
	_feedback = maxf(_feedback - delta, 0.0)
	_drive(delta)
	if _hurt <= 0.0 and _is_hit():
		_get_hit()
	if _left <= 0.0:
		_over = true
		Sfx.play_ui(self, Sfx.CHEER if _trips >= FINE_TRIPS else Sfx.SPLAT, -6.0)


## Lanes go left and right in turn, faster with every trip.
func _drive(delta: float) -> void:
	var width: float = COLS * CELL
	for vehicle: Dictionary in _vehicles:
		var lane: int = int(vehicle["lane"])
		var dir: float = 1.0 if lane % 2 == 0 else -1.0
		var speed: float = LANE_SPEEDS[lane] * (1.0 + SPEED_STEP * _trips)
		vehicle["x"] = fposmod(float(vehicle["x"]) + dir * speed * delta, width + 3.0 * CELL)


## The vehicle's rect on screen (it wraps in from off the edge).
func _vehicle_rect(vehicle: Dictionary) -> Rect2:
	var x: float = ORIGIN.x + float(vehicle["x"]) - 3.0 * CELL
	var y: float = ORIGIN.y + (int(vehicle["lane"]) + 1) * CELL
	return Rect2(x, y + 3.0, int(vehicle["len"]) * CELL, CELL - 6.0)


func _player_rect() -> Rect2:
	return Rect2(ORIGIN + Vector2(_col, _row) * CELL, Vector2(CELL, CELL)).grow(-HIT_SHRINK)


func _is_hit() -> bool:
	if _row < 1 or _row > LANES:
		return false
	for vehicle: Dictionary in _vehicles:
		if int(vehicle["lane"]) == _row - 1 and _vehicle_rect(vehicle).intersects(_player_rect()):
			return true
	return false


func _get_hit() -> void:
	_hurt = HURT_SECONDS
	Events.shake_requested.emit(4.0)
	Sfx.play_ui(self, Sfx.PUNCH, -4.0)
	if _carrying:
		_carrying = false
		_smashed += 1
		Sfx.play_ui(self, Sfx.SPLAT, -4.0)
		_say(DataStore.pick_fun("carts", "smash"), RED)
	else:
		_say(DataStore.pick_fun("carts", "hit"), RED)
	_col = START_COL
	_row = LANES + 1


## Top pavement: grab an amphora. Bottom: hand it in at the door.
func _check_ends() -> void:
	if _row == 0 and not _carrying:
		_carrying = true
		Sfx.play_ui(self, Sfx.POP, -6.0)
		_say(DataStore.pick_fun("carts", "grab"), TEAL)
	elif _row == LANES + 1 and _carrying:
		_carrying = false
		_trips += 1
		Sfx.play_ui(self, Sfx.COIN, -4.0)
		_say(DataStore.pick_fun("carts", "deliver"), GREEN)


func _say(text: String, color: Color) -> void:
	_feedback = FEEDBACK_SECONDS
	_feedback_text = text
	_feedback_color = color


func _pay() -> void:
	set_process_unhandled_input(false)
	var earned: int = _trips * PAY
	QuestLog.add_asses(earned)
	GameState.stats["carts_best"] = maxi(GameState.get_stat("carts_best"), _trips)
	var grade: String = "great" if _trips >= GREAT_TRIPS else ("fine" if _trips >= FINE_TRIPS else "awful")
	var results: Dictionary = DataStore.get_fun("carts").get("result_lines", {})
	var lines: Array = (results.get(grade, []) as Array).duplicate()
	lines.append({"speaker": "narrator", "mood": "neutral", "text": text_of("carts", "paid") % [_trips, _smashed, earned]})
	finished.emit(lines)


func _draw() -> void:
	draw_box()
	write_centred(320.0, 54.0, text_of("carts", "title"), 14, GOLD)
	write(Vector2(92.0, 74.0), text_of("carts", "time") % ceili(maxf(_left, 0.0)), 10, CREAM if _left > 10.0 else RED)
	write(Vector2(400.0, 74.0), text_of("carts", "score") % [_trips, _smashed], 10, CREAM)
	_draw_street()
	for vehicle: Dictionary in _vehicles:
		_draw_vehicle(vehicle)
	_draw_player()
	if _over:
		draw_rect(Rect2(ORIGIN, Vector2(COLS * CELL, (LANES + 2) * CELL)), Color(0.0, 0.0, 0.0, 0.6))
		write_centred(320.0, 160.0, text_of("carts", "over") % _trips, 18, GREEN if _trips >= FINE_TRIPS else RED)
		write_centred(320.0, 186.0, text_of("carts", "press"), 11, CREAM_DIM)
	elif _feedback > 0.0:
		write_centred(320.0, 272.0, _feedback_text, 13, _feedback_color)
	write(Vector2(92.0, 290.0), text_of("carts", "help"), 10, CREAM_DIM)


## Night: dark cobbles, two pavements, the wine cart above, the door below.
func _draw_street() -> void:
	var width: float = COLS * CELL
	draw_rect(Rect2(ORIGIN, Vector2(width, (LANES + 2) * CELL)), Color("#1B1E2E"))
	for row: int in [0, LANES + 1]:
		draw_rect(Rect2(ORIGIN + Vector2(0.0, row * CELL), Vector2(width, CELL)), Color("#3A3446"))
	for lane: int in range(1, LANES):
		var y: float = ORIGIN.y + (lane + 1) * CELL
		for x: int in range(0, int(width), 24):
			draw_line(Vector2(ORIGIN.x + x, y), Vector2(ORIGIN.x + x + 10.0, y), Color(CREAM_DIM, 0.15), 1.0)
	var t: float = Time.get_ticks_msec() / 1000.0
	for x: float in [ORIGIN.x + 40.0, ORIGIN.x + width - 40.0]:
		draw_circle(Vector2(x, ORIGIN.y + 6.0), 4.0 + sin(t * 11.0 + x), Color(GOLD, 0.8))
	var cart: Vector2 = ORIGIN + Vector2(START_COL * CELL - 12.0, 2.0)
	draw_rect(Rect2(cart, Vector2(48.0, 14.0)), Color("#8C5A3C"))
	for i: int in 4:
		draw_circle(cart + Vector2(8.0 + i * 11.0, 2.0), 4.0, Color("#B9573A"))
	var door: Vector2 = ORIGIN + Vector2(START_COL * CELL, (LANES + 1) * CELL + 4.0)
	draw_rect(Rect2(door, Vector2(CELL, CELL - 4.0)), Color("#5A3A28"))
	draw_circle(door + Vector2(CELL / 2.0, 8.0), 3.0, Color(GOLD, 0.7))


func _draw_vehicle(vehicle: Dictionary) -> void:
	var rect: Rect2 = _vehicle_rect(vehicle)
	var box: Rect2 = Rect2(ORIGIN, Vector2(COLS * CELL, (LANES + 2) * CELL))
	if not rect.intersects(box):
		return
	rect = rect.intersection(box)
	var kind: String = str(vehicle["kind"])
	draw_rect(rect, KINDS[kind][1])
	match kind:
		"cart":
			for x: float in [rect.position.x + 6.0, rect.end.x - 6.0]:
				draw_circle(Vector2(x, rect.end.y), 4.0, Color("#1E1419"))
		"ox":
			var front: float = rect.end.x if int(vehicle["lane"]) % 2 == 0 else rect.position.x
			draw_circle(Vector2(front, rect.get_center().y), 6.0, Color("#DCC7A0"))
			draw_rect(Rect2(rect.position + Vector2(4.0, 3.0), Vector2(rect.size.x - 8.0, 3.0)), Color("#868892"))
		"litter":
			draw_line(Vector2(rect.position.x - 2.0, rect.get_center().y), Vector2(rect.end.x + 2.0, rect.get_center().y), Color("#CF9A3B"), 2.0)


func _draw_player() -> void:
	if _hurt > 0.0 and int(_hurt * 12.0) % 2 == 0:
		return
	var at: Vector2 = ORIGIN + Vector2(_col + 0.5, _row + 0.5) * CELL
	draw_circle(at + Vector2(0.0, -5.0), 4.0, Color("#D9A173"))
	draw_rect(Rect2(at + Vector2(-4.0, -1.0), Vector2(8.0, 9.0)), TEAL)
	if _carrying:
		draw_colored_polygon(PackedVector2Array([at + Vector2(4.0, -12.0), at + Vector2(10.0, -12.0), at + Vector2(12.0, -2.0), at + Vector2(7.0, 4.0), at + Vector2(2.0, -2.0)]), Color("#B9573A"))
