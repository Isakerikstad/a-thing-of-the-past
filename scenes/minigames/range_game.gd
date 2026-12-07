# res://scenes/minigames/range_game.gd
class_name RangeGame
extends MinigamePanel
## The recruit's test on the drill ground: one bullet at a straw Gaul that
## Mus drags to and fro on a sledge. Steer the sight with the arrows. Your
## hand shakes more the longer you wait, and Crassipes won't wait long.
## E fires. Text in data/dialogue/military.json, "fun" -> "range".

const FIELD: Rect2 = Rect2(92.0, 84.0, 456.0, 170.0)
const HORIZON_Y: float = 150.0
const GAUL_FEET_Y: float = 226.0
const GAUL_SWING_PX: float = 150.0
const GAUL_SPEED: float = 0.9          # radians a second
const SIGHT_SPEED: float = 130.0       # px a second
const SIGHT_RADIUS: float = 9.0
const SHAKE_START_PX: float = 2.0
const SHAKE_GROWTH_PX: float = 2.4     # more wobble each second you wait
const HURRY_SECONDS: float = 7.0
const MAX_SECONDS: float = 10.0
const RESULT_SECONDS: float = 1.6
const HEAD: Vector2 = Vector2(0.0, -48.0)   # from the dummy's feet
const HEAD_RADIUS: float = 7.0
const BODY: Rect2 = Rect2(-10.0, -41.0, 20.0, 41.0)
const SKY: Color = Color("#8FBCC4")
const RAMPART: Color = Color("#3B4428")
const SAND: Color = Color("#CF9A3B")
const SAND_DARK: Color = Color("#9A6A24")
const STRAW: Color = Color("#EBC873")
const TROUSERS: Color = Color("#3C7391")
const TUNIC: Color = Color("#A32E2B")
const IRON: Color = Color("#868892")
const INK: Color = Color("#1E1419")
const SIGHT_COLOR: Color = Color("#6E1F24")
## Journal stat "range_score": what your one shot hit.
const SCORES: Dictionary = {"head": 2, "body": 1, "miss": 0}

var _time: float = 0.0
var _sight: Vector2 = Vector2(320.0, 170.0)
var _grade: String = ""
var _result_left: float = 0.0
var _straw: Array[Vector2] = []


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		if _grade.is_empty():
			_fire()


func _process(delta: float) -> void:
	super(delta)
	if not _grade.is_empty():
		_result_left -= delta
		if _result_left <= 0.0:
			_finish()
		return
	_time += delta
	var steer: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	_sight += steer * SIGHT_SPEED * delta
	_sight = _sight.clamp(FIELD.position, FIELD.end)
	if _time >= MAX_SECONDS:
		_fire()


func _gaul_feet() -> Vector2:
	return Vector2(320.0 + sin(_time * GAUL_SPEED) * GAUL_SWING_PX, GAUL_FEET_Y)


## Where the bullet really goes: the sight plus the shake in your hand.
func _aim() -> Vector2:
	var shake: float = SHAKE_START_PX + _time * SHAKE_GROWTH_PX
	return _sight + Vector2(sin(_time * 7.3), cos(_time * 5.9)) * shake


func _fire() -> void:
	var hit: Vector2 = _aim() - _gaul_feet()
	var fired: bool = Gun.fire(self)
	if fired and hit.distance_to(HEAD) <= HEAD_RADIUS:
		_grade = "head"
	elif fired and BODY.has_point(hit):
		_grade = "body"
	else:
		_grade = "miss"
	_result_left = RESULT_SECONDS
	if _grade != "miss":
		for i: int in 14:
			_straw.append(_gaul_feet() + hit + Vector2(randf_range(-14.0, 14.0), randf_range(-12.0, 8.0)))
	GameState.stats["range_score"] = int(SCORES.get(_grade, 0))


func _finish() -> void:
	var results: Dictionary = DataStore.get_fun("range").get("result_lines", {})
	var lines: Variant = results.get(_grade, [])
	finished.emit((lines as Array).duplicate() if lines is Array else [])
	set_process(false)


func _draw() -> void:
	draw_box()
	write_centred(320.0, 60.0, text_of("range", "title"), 13, GOLD)
	draw_rect(Rect2(FIELD.position, Vector2(FIELD.size.x, HORIZON_Y - FIELD.position.y)), SKY)
	draw_rect(Rect2(FIELD.position.x, HORIZON_Y - 10.0, FIELD.size.x, 10.0), RAMPART)
	draw_rect(Rect2(FIELD.position.x, HORIZON_Y, FIELD.size.x, FIELD.end.y - HORIZON_Y), SAND)
	for i: int in 9:
		draw_line(Vector2(FIELD.position.x, HORIZON_Y + 10.0 + i * 11.0), Vector2(FIELD.end.x, HORIZON_Y + 12.0 + i * 11.0), SAND_DARK)
	_draw_gaul(_gaul_feet())
	for bit: Vector2 in _straw:
		draw_rect(Rect2(bit, Vector2(2.0, 1.0)), STRAW)
	var hurry: bool = _time >= HURRY_SECONDS and _grade.is_empty()
	write(Vector2(92.0, 78.0), text_of("range", "hurry" if hurry else "centurion"), 11, RED if hurry else CREAM)
	if _grade.is_empty():
		_draw_sight(_aim())
	else:
		draw_rect(Rect2(FIELD.position.x, 112.0, FIELD.size.x, 36.0), BOX_COLOR)
		write_centred(320.0, 138.0, text_of("range", _grade), 18, GREEN if _grade != "miss" else RED)
	write(Vector2(92.0, 280.0), text_of("range", "help"), 10, CREAM_DIM)


## The straw Gaul on his post, and Mus hauling the sledge he stands on.
func _draw_gaul(feet: Vector2) -> void:
	var pulling: float = signf(cos(_time * GAUL_SPEED))
	var mus: Vector2 = feet + Vector2(46.0 * (pulling if pulling != 0.0 else 1.0), 0.0)
	draw_line(feet + Vector2(0.0, -4.0), mus + Vector2(0.0, -14.0), INK)
	draw_rect(Rect2(mus + Vector2(-6.0, -26.0), Vector2(12.0, 22.0)), TUNIC)
	draw_rect(Rect2(mus + Vector2(-5.0, -34.0), Vector2(10.0, 8.0)), IRON)
	draw_rect(Rect2(feet + Vector2(-16.0, -3.0), Vector2(32.0, 4.0)), SAND_DARK)
	draw_rect(Rect2(feet + Vector2(-9.0, -18.0), Vector2(7.0, 16.0)), TROUSERS)
	draw_rect(Rect2(feet + Vector2(2.0, -18.0), Vector2(7.0, 16.0)), TROUSERS)
	draw_rect(Rect2(feet + Vector2(-10.0, -41.0), Vector2(20.0, 24.0)), STRAW)
	draw_circle(feet + HEAD, HEAD_RADIUS, STRAW)
	draw_line(feet + HEAD + Vector2(-5.0, 3.0), feet + HEAD + Vector2(5.0, 3.0), INK, 2.0)
	draw_rect(Rect2(feet + HEAD + Vector2(-3.0, -2.0), Vector2(1.0, 1.0)), INK)
	draw_rect(Rect2(feet + HEAD + Vector2(2.0, -2.0), Vector2(1.0, 1.0)), INK)


func _draw_sight(at: Vector2) -> void:
	draw_arc(at, SIGHT_RADIUS, 0.0, TAU, 20, SIGHT_COLOR, 2.0)
	for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_line(at + direction * 3.0, at + direction * (SIGHT_RADIUS + 4.0), SIGHT_COLOR, 2.0)
