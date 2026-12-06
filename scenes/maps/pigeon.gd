# res://scenes/maps/pigeon.gd
class_name Pigeon
extends Sprite2D
## One pigeon. Pecks about, coos, and bursts into the air when you come
## close (sooner if you run). Comes back later to the same spot.

enum Flight { GROUND, FLYING, AWAY, LANDING }

const SHEET: Texture2D = preload("res://assets/sprites/props/pigeon_sheet.png")
const SCARE_RANGE: float = 36.0
const RUN_SCARE_RANGE: float = 72.0
const RUN_SPEED: float = 120.0
const FLY_SECONDS: float = 2.5
const AWAY_SECONDS: Vector2 = Vector2(12.0, 22.0)
const LAND_SECONDS: float = 1.6
const FLAP_FPS: float = 12.0
const COO_RANGE: float = 120.0
const COO_CHANCE: float = 0.02        # each second

var _state: Flight = Flight.GROUND
var _home: Vector2
var _velocity: Vector2
var _timer: float = 0.0
var _anim: float = 0.0


func _ready() -> void:
	texture = SHEET
	hframes = 4
	offset = Vector2(0.0, -4.0)
	_home = position
	_timer = randf_range(0.5, 2.0)


func _process(delta: float) -> void:
	match _state:
		Flight.GROUND:
			_on_ground(delta)
		Flight.FLYING:
			_fly(delta)
		Flight.AWAY:
			_timer -= delta
			if _timer <= 0.0:
				_start_landing()
		Flight.LANDING:
			_flap(delta)


func _on_ground(delta: float) -> void:
	var player: CharacterBody2D = get_tree().get_first_node_in_group("player") as CharacterBody2D
	if player != null:
		var distance: float = player.global_position.distance_to(global_position)
		var range_px: float = RUN_SCARE_RANGE if player.velocity.length() > RUN_SPEED else SCARE_RANGE
		if distance <= range_px:
			_take_off(player.global_position)
			return
		if distance <= COO_RANGE and randf() < COO_CHANCE * delta:
			Sfx.play_at(self, Sfx.COO, -12.0, randf_range(0.9, 1.1))
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = randf_range(0.3, 1.6)
	frame = 1 if frame == 0 and randf() < 0.6 else 0
	if randf() < 0.25:
		flip_h = not flip_h
		position.x += -2.0 if flip_h else 2.0


func _take_off(from: Vector2) -> void:
	_state = Flight.FLYING
	_timer = FLY_SECONDS
	var away: float = signf(global_position.x - from.x)
	away = away if away != 0.0 else 1.0
	_velocity = Vector2(away * randf_range(50.0, 80.0), randf_range(-90.0, -60.0))
	flip_h = away < 0.0
	z_index = 5
	Sfx.play_at(self, Sfx.FLAP, -6.0, randf_range(0.85, 1.15))


func _fly(delta: float) -> void:
	_flap(delta)
	position += _velocity * delta
	_velocity.y -= 20.0 * delta
	_timer -= delta
	if _timer <= 0.0:
		_state = Flight.AWAY
		_timer = randf_range(AWAY_SECONDS.x, AWAY_SECONDS.y)
		hide()


func _start_landing() -> void:
	_state = Flight.LANDING
	show()
	var start: Vector2 = _home + Vector2(randf_range(-60.0, 60.0), -90.0)
	position = start
	flip_h = _home.x < start.x
	var tween: Tween = create_tween()
	tween.tween_property(self, "position", _home, LAND_SECONDS).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(_land)


func _land() -> void:
	_state = Flight.GROUND
	z_index = 0
	frame = 0


func _flap(delta: float) -> void:
	_anim += delta * FLAP_FPS
	frame = 2 + int(_anim) % 2
