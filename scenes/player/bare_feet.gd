# res://scenes/player/bare_feet.gd
class_name BareFeet
extends Node2D
## Two little bare feet under the body. They take turns stepping while the
## body moves, rest side by side when it stops, and wiggle their toes when
## left alone for a while. Put it after the Sprite so the feet draw in front.

const STEP_RATE: float = 4.0        # steps a second at walking speed (same as BodyMotion)
const STRIDE_PX: float = 3.0        # how far a foot swings forward
const LIFT_PX: float = 1.5          # how high a foot lifts off the ground
const WIGGLE_EVERY: float = 3.0     # seconds between toe wiggles when standing
const WIGGLE_FOR: float = 0.6
const SKIN: Color = Color(0.85098, 0.631373, 0.45098)
const SHADE: Color = Color(0.690196, 0.462745, 0.321569)
const OUTLINE: Color = Color(0.117647, 0.0784314, 0.0980392)
const NAIL: Color = Color(0.803922, 0.188235, 0.290196)   # painted toenails, very daring for AD 175
const LEATHER: Color = Color(0.478431, 0.290196, 0.196078)   # army sandals (caligae), once you have kit
const SANDALS_FLAG: String = "army_kit"
const FOOT_X: Array[float] = [-6.0, 1.0]   # left and right foot, under the legs
const FOOT_W: float = 5.0

var _phase: float = 0.0
var _idle_time: float = 0.0
var _facing: Vector2 = Vector2.DOWN
var _last_position: Vector2
var _sandals: bool = false

@onready var _body: Node2D = get_parent() as Node2D


func _ready() -> void:
	_last_position = _body.global_position


func _process(delta: float) -> void:
	var moved: Vector2 = _body.global_position - _last_position
	_last_position = _body.global_position
	var speed: float = moved.length() / maxf(delta, 0.0001)
	if speed > 5.0 and speed < 1000.0:
		_facing = _main_axis(moved)
		_phase += delta * STEP_RATE * clampf(speed / 90.0, 0.5, 2.0)
		_idle_time = 0.0
	else:
		_phase = 0.0
		_idle_time += delta
	_sandals = GameState.flags.has(SANDALS_FLAG)
	queue_redraw()


func _draw() -> void:
	for i: int in 2:
		var swing: float = sin(_phase * PI + i * PI)
		var lift: float = maxf(0.0, cos(_phase * PI + i * PI)) * LIFT_PX if _phase > 0.0 else 0.0
		if _facing.x != 0.0:
			_draw_side_foot(i, swing, lift)
		elif _facing.y < 0.0:
			_draw_back_foot(i, swing, lift)
		else:
			_draw_front_foot(i, swing, lift)


## Facing the camera: five toes in a row, painted nails on every other one.
func _draw_front_foot(i: int, swing: float, lift: float) -> void:
	var x: float = FOOT_X[i]
	var y: float = roundf(swing * 0.7 - lift)
	_rect(x - 1.0, y, FOOT_W + 2.0, 4.0, OUTLINE)
	_rect(x, y, FOOT_W, 2.0, SKIN)
	var toe_lift: float = _toe_wiggle(i)
	for t: int in 5:
		# t 0 is the big toe (inner side), t 4 the little piggy.
		var toe_x: float = x + t if i == 1 else x + 4.0 - t
		var toe_y: float = y + 2.0 - (toe_lift if t % 2 == 1 else 0.0)
		_rect(toe_x, toe_y, 1.0, 1.0, NAIL if t % 2 == 0 else SKIN)
	if _sandals:
		_rect(x, y, FOOT_W, 1.0, LEATHER)
		_rect(x + 2.0, y, 1.0, 2.0, LEATHER)


## Walking away: only the heels show.
func _draw_back_foot(i: int, swing: float, lift: float) -> void:
	var x: float = FOOT_X[i]
	var y: float = roundf(-swing * 0.7 - lift)
	_rect(x - 1.0, y, FOOT_W + 2.0, 3.0, OUTLINE)
	_rect(x, y, FOOT_W, 2.0, SHADE)
	_rect(x + 1.0, y + 1.0, FOOT_W - 2.0, 1.0, SKIN)
	if _sandals:
		_rect(x, y, FOOT_W, 1.0, LEATHER)


## Side on: heel at the back, toes in front. The far foot (drawn first) is darker.
func _draw_side_foot(i: int, swing: float, lift: float) -> void:
	var dir: float = signf(_facing.x)
	var x: float = roundf(-1.0 + swing * STRIDE_PX)
	var y: float = roundf(-lift) - (1.0 if i == 0 else 0.0)
	var heel_x: float = x - 4.0 if dir > 0.0 else x - 2.0
	_rect(heel_x - 1.0, y, 8.0, 4.0, OUTLINE)
	_rect(heel_x, y, 6.0, 2.0, SHADE if i == 0 else SKIN)
	_rect(heel_x + (1.0 if dir > 0.0 else 0.0), y + 2.0, 5.0, 1.0, SHADE if i == 0 else SKIN)
	if _sandals:
		_rect(heel_x, y, 6.0, 1.0, LEATHER)
		_rect(heel_x + 2.0, y + 1.0, 1.0, 1.0, LEATHER)
	var toe_x: float = heel_x + 5.0 if dir > 0.0 else heel_x
	_rect(toe_x, y + 2.0 - _toe_wiggle(i), 1.0, 1.0, NAIL)


## 1 while the toes are curled up in an idle wiggle, else 0.
func _toe_wiggle(i: int) -> float:
	if fmod(_idle_time, WIGGLE_EVERY) < WIGGLE_EVERY - WIGGLE_FOR:
		return 0.0
	return 1.0 if (int(_idle_time * 10.0) + i) % 2 == 0 else 0.0


func _rect(x: float, y: float, w: float, h: float, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func _main_axis(moved: Vector2) -> Vector2:
	if absf(moved.x) > absf(moved.y):
		return Vector2(signf(moved.x), 0.0)
	return Vector2(0.0, signf(moved.y))
