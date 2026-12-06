# res://scenes/maps/street_life.gd
extends Node2D
## Everything that makes the street feel lived in, without changing the
## map: street sound, the fountain's splash and sound, incense at the
## shrine, real pigeons, dust in the sun, and swallows' shadows overhead.
## The map adds this scene; it finds the props by their pictures.

const PIGEONS_PROP: String = "res://assets/sprites/props/pigeons.png"
const FOUNTAIN_PROP: String = "res://assets/sprites/props/fountain.png"
const SHRINE_PROP: String = "res://assets/sprites/props/shrine.png"
const FLOCK_OFFSETS: Array[Vector2] = [Vector2(-6, 0), Vector2(1, -2), Vector2(6, 1)]
const STREET_VOLUME_DB: float = -16.0
const FOUNTAIN_VOLUME_DB: float = -8.0
const SWALLOW_GAP: Vector2 = Vector2(10.0, 25.0)
const SWALLOW_SPEED: float = 260.0
const WATER_COLOR: Color = Color(0.560784, 0.737255, 0.768627, 0.9)
const SMOKE_COLOR: Color = Color(0.862745, 0.780392, 0.627451, 0.35)
const MOTE_COLOR: Color = Color(0.921569, 0.784314, 0.45098, 0.35)

var _swallow_left: float = 6.0
var _loops: Array[AudioStreamPlayer2D] = []

@onready var _street_sound: AudioStreamPlayer = $StreetSound
@onready var _motes: CPUParticles2D = $Motes
@onready var _swallow: Node2D = $Swallow
@onready var _light: CanvasLayer = $Light


func _ready() -> void:
	_street_sound.stream = Sfx.make_loop(Sfx.STREET_LOOP)
	_street_sound.volume_db = STREET_VOLUME_DB
	_street_sound.play()
	_swallow.hide()
	_decorate_props.call_deferred()


## Loops must stop before the street is freed, or they outlive it.
func _exit_tree() -> void:
	_street_sound.stop()
	for sound: AudioStreamPlayer2D in _loops:
		if is_instance_valid(sound):
			sound.stop()


## Called by the map once it knows its size: dust over the whole street.
func set_area(rect: Rect2i) -> void:
	_motes.position = Vector2(rect.get_center())
	_motes.emission_rect_extents = Vector2(rect.size) / 2.0
	_motes.color = MOTE_COLOR


func _process(delta: float) -> void:
	_light.visible = is_visible_in_tree()
	if GameState.mode != GameState.Mode.EXPLORE:
		return
	_swallow_left -= delta
	if _swallow_left <= 0.0:
		_swallow_left = randf_range(SWALLOW_GAP.x, SWALLOW_GAP.y)
		_fly_swallow()


func _decorate_props() -> void:
	for child: Node in get_parent().get_children():
		var picture: Node2D = child as Sprite2D
		if picture == null:
			picture = child.get_node_or_null("Sprite") as AnimatedSprite2D
		if picture == null:
			continue
		match _picture_path(picture):
			PIGEONS_PROP:
				_replace_with_flock(picture as Sprite2D)
			FOUNTAIN_PROP:
				_add_fountain_life(picture)
			SHRINE_PROP:
				_add_smoke(picture)


## The image file behind a Sprite2D or an AnimatedSprite2D's first frame.
func _picture_path(picture: Node2D) -> String:
	var texture: Texture2D = _first_texture(picture)
	var atlas: AtlasTexture = texture as AtlasTexture
	if atlas != null and atlas.atlas != null:
		return atlas.atlas.resource_path
	return texture.resource_path if texture != null else ""


func _first_texture(picture: Node2D) -> Texture2D:
	if picture is Sprite2D:
		return (picture as Sprite2D).texture
	var frames: SpriteFrames = (picture as AnimatedSprite2D).sprite_frames
	if frames == null or frames.get_frame_count(&"default") == 0:
		return null
	return frames.get_frame_texture(&"default", 0)


## Top-left corner and size of the picture, around the prop's feet.
func _picture_rect(picture: Node2D) -> Rect2:
	var size: Vector2 = _first_texture(picture).get_size()
	var offset: Vector2 = picture.get("offset")
	if picture.get("centered"):
		offset -= size / 2.0
	return Rect2(offset, size)


func _replace_with_flock(prop: Sprite2D) -> void:
	prop.hide()
	for spot: Vector2 in FLOCK_OFFSETS:
		var pigeon: Pigeon = Pigeon.new()
		pigeon.position = prop.position + spot
		prop.get_parent().add_child.call_deferred(pigeon)


func _add_fountain_life(picture: Node2D) -> void:
	var rect: Rect2 = _picture_rect(picture)
	var splash: CPUParticles2D = _make_particles(24, 0.7, WATER_COLOR)
	splash.position = rect.position + Vector2(rect.size.x / 2.0, rect.size.y * 0.35)
	splash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	splash.emission_rect_extents = Vector2(rect.size.x * 0.25, 2.0)
	splash.initial_velocity_min = 10.0
	splash.initial_velocity_max = 25.0
	splash.gravity = Vector2(0.0, 60.0)
	picture.add_child(splash)
	var sound: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
	sound.stream = Sfx.make_loop(Sfx.FOUNTAIN_LOOP)
	sound.volume_db = FOUNTAIN_VOLUME_DB
	sound.max_distance = Sfx.HEARING_PX
	sound.position = rect.get_center()
	picture.add_child(sound)
	sound.play()
	_loops.append(sound)


func _add_smoke(picture: Node2D) -> void:
	var rect: Rect2 = _picture_rect(picture)
	var smoke: CPUParticles2D = _make_particles(10, 3.0, SMOKE_COLOR)
	smoke.position = rect.position + Vector2(rect.size.x / 2.0, rect.size.y * 0.45)
	smoke.initial_velocity_min = 4.0
	smoke.initial_velocity_max = 8.0
	smoke.gravity = Vector2(3.0, -6.0)
	smoke.scale_amount_min = 1.0
	smoke.scale_amount_max = 3.0
	picture.add_child(smoke)


func _make_particles(amount: int, lifetime: float, color: Color) -> CPUParticles2D:
	var particles: CPUParticles2D = CPUParticles2D.new()
	particles.amount = amount
	particles.lifetime = lifetime
	particles.direction = Vector2(0.0, -1.0)
	particles.spread = 25.0
	particles.color = color
	particles.z_index = 1
	return particles


## A swallow's shadow darts across the street near the player.
func _fly_swallow() -> void:
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var from_left: bool = randf() < 0.5
	var side: float = -1.0 if from_left else 1.0
	var start: Vector2 = player.global_position + Vector2(side * 380.0, randf_range(-120.0, 60.0))
	var end: Vector2 = start + Vector2(-side * 760.0, randf_range(-60.0, 60.0))
	_swallow.global_position = start
	_swallow.scale.x = -side
	_swallow.show()
	var tween: Tween = create_tween()
	tween.tween_property(_swallow, "global_position", end, start.distance_to(end) / SWALLOW_SPEED)
	tween.tween_callback(_swallow.hide)
