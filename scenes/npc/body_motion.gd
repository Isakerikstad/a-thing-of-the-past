# res://scenes/npc/body_motion.gd
class_name BodyMotion
extends Node2D
## Makes a one-frame sprite feel alive: a shadow at the feet, a bob and a
## waddle while walking, slow breathing when still, and hops on demand.
## Put it as the first child (so the shadow draws under the Sprite).

signal stepped

const STEP_RATE: float = 4.0          # steps a second at walking speed
const BOB_PX: float = 1.5
const WADDLE_RAD: float = 0.05
const BREATH_RATE: float = 1.6        # radians a second
const BREATH_SCALE: float = 0.025
const SHADOW_COLOR: Color = Color(0.117647, 0.0784314, 0.0980392, 0.35)
const RUN_DUST_SPEED: float = 120.0
const DUST_COLOR: Color = Color(0.721569, 0.623529, 0.494118, 0.8)

@export var shadow_radius: float = 6.0
@export var step_sounds: bool = false
@export var run_dust: bool = false
## Reacts when this speaker's line starts in the text box ("" = never).
@export var speaker_id: String = ""

var speed: float = 0.0
var _phase: float = 0.0
var _breath: float = 0.0
var _last_position: Vector2
var _hopping: bool = false
var _dust: CPUParticles2D = null

@onready var _sprite: Sprite2D = get_parent().get_node("Sprite") as Sprite2D
@onready var _body: Node2D = get_parent() as Node2D


func _ready() -> void:
	_breath = randf() * TAU
	_last_position = _body.global_position
	if run_dust:
		_dust = _make_dust()
		add_child(_dust)
	Events.line_started.connect(_on_line_started)


func _process(delta: float) -> void:
	var moved: Vector2 = _body.global_position - _last_position
	_last_position = _body.global_position
	speed = moved.length() / maxf(delta, 0.0001)
	if absf(moved.x) > 0.05:
		_sprite.flip_h = moved.x < 0.0
	if _hopping:
		return
	if speed > 5.0:
		_walk(delta)
	else:
		_idle(delta)
	if _dust != null:
		_dust.emitting = speed > RUN_DUST_SPEED


func _draw() -> void:
	var points: PackedVector2Array = []
	for i: int in 12:
		var angle: float = TAU * i / 12.0
		points.append(Vector2(cos(angle) * shadow_radius, sin(angle) * shadow_radius * 0.4))
	draw_colored_polygon(points, SHADOW_COLOR)


## Looks left or right without moving.
func face(direction_x: float) -> void:
	if absf(direction_x) > 0.5:
		_sprite.flip_h = direction_x < 0.0


## A little jump with stretch and squash. Bigger height = bigger surprise.
func hop(height: float = 4.0) -> void:
	if _hopping:
		return
	_hopping = true
	_sprite.rotation = 0.0
	var tween: Tween = create_tween()
	tween.tween_property(_sprite, "scale", Vector2(0.85, 1.15), 0.06)
	tween.parallel().tween_property(_sprite, "position:y", -height, 0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(_sprite, "position:y", 0.0, 0.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(_sprite, "scale", Vector2(1.0, 1.0), 0.1)
	tween.tween_property(_sprite, "scale", Vector2(1.15, 0.85), 0.05)
	tween.tween_property(_sprite, "scale", Vector2.ONE, 0.08)
	await tween.finished
	_hopping = false


## Shakes sideways, for a fright.
func jolt() -> void:
	var tween: Tween = create_tween()
	for offset: float in [2.0, -2.0, 1.0, 0.0]:
		tween.tween_property(_sprite, "position:x", offset, 0.04)


func _on_line_started(speaker: String, mood: String) -> void:
	if speaker.is_empty() or speaker != speaker_id:
		return
	match mood:
		"alarmed":
			jolt()
			hop(6.0)
		"amused":
			hop(4.0)
		_:
			hop(1.5)


func _walk(delta: float) -> void:
	var before: float = sin(_phase * PI)
	_phase += delta * STEP_RATE * clampf(speed / 90.0, 0.5, 2.0)
	var wave: float = sin(_phase * PI)
	if signf(before) != signf(wave):
		_on_step()
	_sprite.position.y = -absf(wave) * BOB_PX
	_sprite.rotation = wave * WADDLE_RAD
	_sprite.scale = Vector2.ONE


func _idle(delta: float) -> void:
	_phase = 0.0
	_breath += delta * BREATH_RATE
	_sprite.position.y = move_toward(_sprite.position.y, 0.0, delta * 20.0)
	_sprite.rotation = move_toward(_sprite.rotation, 0.0, delta * 2.0)
	_sprite.scale = Vector2(1.0, 1.0 + sin(_breath) * BREATH_SCALE)


func _on_step() -> void:
	stepped.emit()
	if step_sounds:
		Sfx.play_ui(self, Sfx.STEPS.pick_random(), -14.0, randf_range(0.9, 1.1))


func _make_dust() -> CPUParticles2D:
	var dust: CPUParticles2D = CPUParticles2D.new()
	dust.emitting = false
	dust.amount = 6
	dust.lifetime = 0.4
	dust.explosiveness = 0.6
	dust.direction = Vector2(0.0, -1.0)
	dust.spread = 70.0
	dust.initial_velocity_min = 8.0
	dust.initial_velocity_max = 18.0
	dust.gravity = Vector2(0.0, 20.0)
	dust.scale_amount_min = 1.0
	dust.scale_amount_max = 2.0
	dust.color = DUST_COLOR
	dust.show_behind_parent = true
	return dust
