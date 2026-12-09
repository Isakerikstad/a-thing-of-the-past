# res://scenes/minigames/battle/battle_fighter.gd
class_name BattleFighter
extends RefCounted
## One person in a squad battle: you, a friend, or one of the band against
## you. Holds the numbers and the state; BattleGame moves it, BattleBrain
## thinks for it, and it draws itself (a sprite at 2x, leaning, lunging,
## falling over, with a fist, club, sword or shield drawn on).
##
## pos.x is across the screen, pos.y is how far down the street (the feet).

enum Team { US, THEM }
enum State { IDLE, MOVE, WINDUP, STRIKE, RECOVER, HURT, DOWN, OUT, ROLL, OPEN, CHEER, ENTER }

const SCALE: float = 2.0
const SPRITE: Vector2 = Vector2(16.0, 24.0)
const STRIKE_SECONDS: float = 0.1
const HURT_SECONDS: float = 0.28
const DOWN_SECONDS: float = 0.85
const OPEN_SECONDS: float = 0.9
const FLASH_SECONDS: float = 0.12
const SAY_SECONDS: float = 2.2
const KNOCK_FRICTION: float = 7.0
const SKIN: Color = Color("#D9A173")
const METAL: Color = Color("#868892")
const METAL_HI: Color = Color("#F4E9D0")
const WOOD: Color = Color("#7A4A32")
const SHIELD_RED: Color = Color("#A32E2B")
const SHIELD_RIM: Color = Color("#EBC873")
const OUTLINE: Color = Color("#1E1419")
const ROPE: Color = Color("#DCC7A0")
const NAME_US: Color = Color("#8FBCC4")
const NAME_THEM: Color = Color("#D98656")

var id: String = ""
var display_name: String = ""
var team: Team = Team.THEM
var is_player: bool = false
var is_boss: bool = false
var texture: Texture2D = null
var tint: Color = Color.WHITE
var size: float = 1.0
var pos: Vector2 = Vector2.ZERO
var vel: Vector2 = Vector2.ZERO
var facing: float = 1.0
var hp: int = 3
var max_hp: int = 3
var speed: float = 70.0
var damage: int = 1
var reach: float = 26.0
var windup: float = 0.6
var recover: float = 0.45
var shield: bool = false
var armor: bool = false
var ranged: bool = false
var weapon: String = "fist"
## What a ranged fighter throws: "stone" (slingers) or "pot" (Lollia).
var shot: String = "stone"
var barks: Dictionary = {}

var state: State = State.IDLE
var timer: float = 0.0
var target: BattleFighter = null
var has_token: bool = false
var think: float = 0.0
var combo: int = 0
var heavy: bool = false
var flash: float = 0.0
var buff: float = 0.0
var walk_phase: float = 0.0
var say_text: String = ""
var say_left: float = 0.0
var out_time: float = 0.0
var eating: bool = false
var enter_to: Vector2 = Vector2.ZERO
## Height off the ground (flying after a big hit) and how fast it changes.
var z: float = 0.0
var vz: float = 0.0
## Seconds left flying as a thrown body that knocks over whoever it hits.
var thrown: float = 0.0
## Set by tick when it lands from a flight (the game puffs dust).
var landed: bool = false


## Fills the numbers from a "fighters" entry of battles.json.
func setup(stats: Dictionary) -> void:
	max_hp = maxi(int(stats.get("hp", 3)), 1)
	hp = max_hp
	speed = float(stats.get("speed", 70.0))
	damage = int(stats.get("damage", 1))
	reach = float(stats.get("reach", 26.0))
	windup = float(stats.get("windup", 0.6))
	recover = float(stats.get("recover", 0.45))
	shield = bool(stats.get("shield", false))
	armor = bool(stats.get("armor", false))
	ranged = bool(stats.get("ranged", false))
	is_boss = bool(stats.get("boss", false))
	weapon = str(stats.get("weapon", "fist"))
	shot = str(stats.get("shot", "stone"))
	size = float(stats.get("size", 1.0))
	barks = stats.get("barks", {}) if stats.get("barks", {}) is Dictionary else {}


func is_up() -> bool:
	return state != State.OUT


## Can be hit right now (not out cold, not rolling, not lying down).
func is_hittable() -> bool:
	return not state in [State.OUT, State.ROLL, State.DOWN, State.ENTER]


## Free to start something new (walk, swing, roll).
func is_free() -> bool:
	return state in [State.IDLE, State.MOVE]


func set_state(new_state: State, seconds: float = 0.0) -> void:
	state = new_state
	timer = seconds


## Timers, knock-back sliding, speech. Returns true when the state's time ran out.
func tick(delta: float) -> bool:
	flash -= delta
	buff -= delta
	say_left -= delta
	if state == State.OUT:
		out_time += delta
	pos += vel * delta
	var friction: float = KNOCK_FRICTION * (0.15 if z > 0.0 else 1.0)
	vel = vel.lerp(Vector2.ZERO, clampf(friction * delta, 0.0, 1.0))
	thrown -= delta
	_fly(delta)
	if timer <= 0.0:
		return false
	timer -= delta
	return timer <= 0.0


const GRAVITY: float = 900.0


## Up and down after a big hit; lands with a bump.
func _fly(delta: float) -> void:
	if z <= 0.0 and vz <= 0.0:
		return
	vz -= GRAVITY * delta
	z += vz * delta
	if z <= 0.0:
		z = 0.0
		vz = -vz * 0.35 if vz < -120.0 else 0.0
		landed = true


## Throws it up in the air (a knock-out, a heavy hit).
func launch(up: float) -> void:
	vz = up
	z = maxf(z, 0.1)


## Speed after a rally (friends go faster for a while).
func move_speed() -> float:
	return speed * (1.35 if buff > 0.0 else 1.0)


func windup_time() -> float:
	return windup * (0.6 if buff > 0.0 else 1.0)


func say(text: String) -> void:
	if text.is_empty():
		return
	say_text = text
	say_left = SAY_SECONDS


## A random bark of this kind ("start", "ko", "down", "rally"), or "".
func bark(kind: String) -> String:
	var list: Variant = barks.get(kind, [])
	return str(list.pick_random()) if list is Array and not list.is_empty() else ""


# ---------------------------------------------------------------- drawing


func draw(canvas: CanvasItem, font: Font, shake: Vector2) -> void:
	_draw_shadow(canvas, pos + shake)
	var feet: Vector2 = pos + shake + Vector2(0.0, -z)
	if texture == null:
		return
	var scale: Vector2 = Vector2(SCALE * size * facing, SCALE * size)
	var rot: float = 0.0
	var lift: Vector2 = _pose_offset()
	match state:
		State.WINDUP:
			scale.y *= 1.04
		State.ROLL:
			rot = TAU * (1.0 - clampf(timer / 0.32, 0.0, 1.0)) * facing
			lift.y -= 10.0
		State.DOWN, State.OUT:
			rot = -PI / 2.0 * facing
			lift = Vector2(-6.0 * facing, -4.0)
		State.HURT:
			rot = -0.25 * facing
	var colour: Color = tint
	if flash > 0.0:
		colour = Color(3.0, 3.0, 3.0)
	if state == State.OUT and team == Team.THEM:
		colour.a = clampf(1.4 - out_time * 0.5, 0.35, 1.0)
	canvas.draw_set_transform(feet + lift, rot, scale)
	canvas.draw_texture(texture, Vector2(-texture.get_width() / 2.0, -texture.get_height()), colour)
	if state != State.ROLL:
		_draw_weapon(canvas)
	canvas.draw_set_transform(Vector2.ZERO)
	_draw_marks(canvas, font, feet)


func _draw_shadow(canvas: CanvasItem, feet: Vector2) -> void:
	canvas.draw_set_transform(feet, 0.0, Vector2(1.0, 0.35))
	canvas.draw_circle(Vector2.ZERO, 11.0 * size, Color(0.0, 0.0, 0.0, 0.3))
	canvas.draw_set_transform(Vector2.ZERO)


## Leans back to wind up, lunges to strike, bobs when walking.
func _pose_offset() -> Vector2:
	match state:
		State.WINDUP:
			return Vector2(-5.0 * facing, 0.0)
		State.STRIKE:
			return Vector2(9.0 * facing, 0.0)
		State.HURT:
			return Vector2(-4.0 * facing, 0.0)
		State.OPEN:
			return Vector2(sin(Time.get_ticks_msec() / 45.0) * 2.0, 0.0)
		State.MOVE, State.ENTER:
			return Vector2(0.0, -absf(sin(walk_phase)) * 3.0)
		State.CHEER:
			return Vector2(0.0, -absf(sin(Time.get_ticks_msec() / 120.0)) * 8.0)
	return Vector2(0.0, -absf(sin(Time.get_ticks_msec() / 260.0 + pos.x)) * 1.0)


## The arm and what's in the hand, in sprite pixels (x forward, feet at 0).
func _draw_weapon(canvas: CanvasItem) -> void:
	var hand: Vector2 = Vector2(5.0, -11.0)
	if state == State.WINDUP:
		hand = Vector2(-2.0, -19.0)
	elif state == State.STRIKE:
		hand = Vector2(11.0, -14.0)
	if weapon != "bite":
		canvas.draw_rect(Rect2(hand - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), SKIN)
	match weapon:
		"club":
			canvas.draw_rect(Rect2(hand.x - 0.5, hand.y - 7.0, 2.0, 7.0), WOOD)
		"knife":
			canvas.draw_rect(Rect2(hand.x + 1.0, hand.y - 0.5, 4.0, 1.0), METAL_HI)
		"sword":
			canvas.draw_rect(Rect2(hand.x + 1.0, hand.y - 0.5, 8.0, 1.0), METAL)
			canvas.draw_rect(Rect2(hand.x + 1.0, hand.y - 1.5, 1.0, 3.0), SHIELD_RIM)
		"spear":
			canvas.draw_rect(Rect2(hand.x - 8.0, hand.y - 0.5, 20.0, 1.0), WOOD)
			canvas.draw_rect(Rect2(hand.x + 12.0, hand.y - 1.0, 3.0, 2.0), METAL)
		"stick":
			canvas.draw_rect(Rect2(hand.x - 1.0, hand.y - 0.5, 10.0, 1.0), WOOD)
		"sling":
			canvas.draw_rect(Rect2(hand.x, hand.y, 1.0, 5.0), ROPE)
		"pot":
			canvas.draw_rect(Rect2(hand.x - 2.0, hand.y - 4.0, 4.0, 4.0), Color("#9A6A24"))
		"net":
			canvas.draw_arc(hand + Vector2(4.0, 0.0), 4.0, 0.0, TAU, 8, ROPE, 1.0)
		"broom":
			canvas.draw_rect(Rect2(hand.x - 0.5, hand.y - 10.0, 1.0, 14.0), WOOD)
			canvas.draw_rect(Rect2(hand.x - 2.0, hand.y + 3.0, 4.0, 3.0), Color("#CF9A3B"))
	if shield:
		_draw_shield(canvas)


func _draw_shield(canvas: CanvasItem) -> void:
	var front: float = 4.0 if state == State.STRIKE else 6.0
	if state == State.OPEN:
		front = 0.0
	canvas.draw_rect(Rect2(front, -19.0, 5.0, 11.0), SHIELD_RIM)
	canvas.draw_rect(Rect2(front + 0.5, -18.5, 4.0, 10.0), SHIELD_RED)
	canvas.draw_rect(Rect2(front + 2.0, -14.0, 1.0, 1.0), SHIELD_RIM)


## "!" when winding up, stars when out, pips over the head, speech.
func _draw_marks(canvas: CanvasItem, font: Font, feet: Vector2) -> void:
	var tall: float = float(texture.get_height()) if texture != null else SPRITE.y
	var head: Vector2 = feet + Vector2(0.0, -tall * SCALE * size - 6.0)
	if state == State.WINDUP and team == Team.THEM:
		_centred(canvas, font, head + Vector2(0.0, -2.0), "!", 18, Color("#D98656"))
	elif state == State.OPEN:
		_centred(canvas, font, head, "@" if eating else "?", 13, Color("#EBC873"))
	elif state == State.OUT:
		var spin: float = Time.get_ticks_msec() / 200.0
		for i: int in 3:
			var star: Vector2 = feet + Vector2(cos(spin + i * 2.1) * 10.0, -16.0 + sin(spin + i * 2.1) * 3.0)
			canvas.draw_rect(Rect2(star, Vector2(2.0, 2.0)), Color("#EBC873"))
	if not is_player and state != State.OUT and hp < max_hp:
		_draw_pips(canvas, head + Vector2(0.0, 4.0))
	if say_left > 0.0:
		_centred(canvas, font, head + Vector2(0.0, -12.0), say_text, 9, Color("#F4E9D0"), true)


func _draw_pips(canvas: CanvasItem, at: Vector2) -> void:
	var width: float = minf(max_hp * 3.0, 36.0)
	var left: Vector2 = at - Vector2(width / 2.0, 0.0)
	canvas.draw_rect(Rect2(left - Vector2(1.0, 1.0), Vector2(width + 2.0, 4.0)), OUTLINE)
	var full: float = width * float(hp) / float(max_hp)
	canvas.draw_rect(Rect2(left, Vector2(full, 2.0)), NAME_US if team == Team.US else NAME_THEM)


func _centred(canvas: CanvasItem, font: Font, at: Vector2, text: String, font_size: int, colour: Color, boxed: bool = false) -> void:
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var left: Vector2 = Vector2(clampf(at.x - width / 2.0, 4.0, 636.0 - width), at.y)
	if boxed:
		canvas.draw_rect(Rect2(left + Vector2(-3.0, -font_size), Vector2(width + 6.0, font_size + 4.0)), Color(0.12, 0.08, 0.1, 0.85))
	canvas.draw_string(font, left, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)
