# res://scenes/maps/falling_pot.gd
class_name FallingPot
extends Node2D
## A chamber pot emptied from a window (Romans really did this; Juvenal
## moans about it). Someone shouts, a shadow grows, the pot drops and
## splats. Stand on the shadow and you wear it. Sits between the walls and
## the people, so the shadow and puddle lie on the ground.

const WARN_SECONDS: float = 1.4
const FALL_SECONDS: float = 0.3
const PUDDLE_SECONDS: float = 6.0
const DROP_HEIGHT: float = 110.0
const HIT_RADIUS: float = 11.0
const DODGE_RADIUS: float = 48.0
const SHADOW_SIZE: Vector2 = Vector2(16.0, 7.0)
const SHOUT_HEIGHT: float = 52.0
const RING_COLOR: Color = Color("#D98656")
const SHOUT_SIZE: int = 9
const POT_COLOR: Color = Color("#B9573A")
const POT_DARK: Color = Color("#6E2F22")
const MUCK_COLOR: Color = Color("#6B5A2E")
const SHOUT_COLOR: Color = Color("#F4E9D0")
const SHOUT_OUTLINE: Color = Color("#1E1419")

## The player wore it (true) or got away (false).
signal landed(hit: bool)

var _age: float = 0.0
var _shout: String = ""
var _done: bool = false
var _air: Node2D = Node2D.new()


func _ready() -> void:
	_shout = DataStore.pick_fun("pots", "warnings")
	_air.z_index = 10
	_air.draw.connect(_draw_air)
	add_child(_air)
	Sfx.play_at(self, Sfx.WHISTLE, -10.0, 0.8)


func _process(delta: float) -> void:
	if GameState.mode == GameState.Mode.EXPLORE or _done:
		_age += delta
	if not _done and _age >= WARN_SECONDS + FALL_SECONDS:
		_land()
	if _age >= WARN_SECONDS + FALL_SECONDS + PUDDLE_SECONDS:
		queue_free()
	queue_redraw()
	_air.queue_redraw()


func _land() -> void:
	_done = true
	Sfx.play_at(self, Sfx.SPLAT, -2.0, randf_range(0.9, 1.1))
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var distance: float = INF if player == null else player.global_position.distance_to(global_position)
	if distance <= HIT_RADIUS:
		landed.emit(true)
	elif distance <= DODGE_RADIUS:
		landed.emit(false)


## Shadow (growing), then a puddle that fades.
func _draw() -> void:
	if not _done:
		var grow: float = clampf(_age / (WARN_SECONDS + FALL_SECONDS), 0.4, 1.0)
		_draw_ellipse(Vector2.ZERO, SHADOW_SIZE * grow, Color(0.0, 0.0, 0.0, 0.25 + 0.3 * grow))
		if int(_age * 8.0) % 2 == 0:
			_draw_ring(SHADOW_SIZE + Vector2(3.0, 2.0), RING_COLOR)
		return
	var fade: float = 1.0 - clampf((_age - WARN_SECONDS - FALL_SECONDS) / PUDDLE_SECONDS, 0.0, 1.0)
	_draw_ellipse(Vector2.ZERO, Vector2(18.0, 7.0), Color(MUCK_COLOR, 0.8 * fade))
	_draw_ellipse(Vector2(-9.0, 3.0), Vector2(4.0, 2.0), Color(MUCK_COLOR, 0.8 * fade))
	_draw_ellipse(Vector2(11.0, -2.0), Vector2(3.0, 1.5), Color(MUCK_COLOR, 0.8 * fade))
	if _age < WARN_SECONDS + FALL_SECONDS + 0.4:
		_draw_ellipse(Vector2(0.0, -4.0), Vector2(7.0, 3.0), POT_DARK)


## The shout up at the window, then the pot coming down.
func _draw_air() -> void:
	if _done:
		return
	var font: Font = ThemeDB.fallback_font
	var shout_pos: Vector2 = Vector2(-font.get_string_size(_shout, HORIZONTAL_ALIGNMENT_LEFT, -1, SHOUT_SIZE).x / 2.0, -SHOUT_HEIGHT)
	_air.draw_string_outline(font, shout_pos, _shout, HORIZONTAL_ALIGNMENT_LEFT, -1, SHOUT_SIZE, 3, SHOUT_OUTLINE)
	_air.draw_string(font, shout_pos, _shout, HORIZONTAL_ALIGNMENT_LEFT, -1, SHOUT_SIZE, SHOUT_COLOR)
	if _age < WARN_SECONDS:
		return
	var fall: float = clampf((_age - WARN_SECONDS) / FALL_SECONDS, 0.0, 1.0)
	var y: float = lerpf(-DROP_HEIGHT, -4.0, fall * fall)
	_air.draw_rect(Rect2(-4.0, y - 6.0, 8.0, 7.0), POT_COLOR)
	_air.draw_rect(Rect2(-5.0, y - 7.0, 10.0, 2.0), POT_DARK)
	_air.draw_rect(Rect2(-3.0, y - 10.0, 6.0, 3.0), MUCK_COLOR)


func _draw_ring(radius: Vector2, color: Color) -> void:
	var points: PackedVector2Array = []
	for i: int in 17:
		var angle: float = TAU * i / 16.0
		points.append(Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_polyline(points, color, 1.0)


func _draw_ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points: PackedVector2Array = []
	for i: int in 16:
		var angle: float = TAU * i / 16.0
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, color)
