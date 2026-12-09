# res://scenes/cinematics/cinematic_player.gd
class_name CinematicPlayer
extends Control
## Plays one 3D cinematic from data/cinematics/<id>.json. The 3D set is
## built from simple shapes (scripts/cine_kit.gd), filmed at a low
## resolution and snapped to the game's palette (shaders/cinematic_palette),
## so it looks like the pixel game, with depth and camera moves.
## Main adds it to the CutawayLayer, calls play(), and waits for finished.
## Lines show for 1.5 s + 0.05 s per letter. Hold Escape 1 s to skip.
## How to make a new one: developer-files/cinematics.txt.

signal finished

const CINEMATIC_DIR: String = "res://data/cinematics/"
const OPENING_PATH: String = "res://data/opening.json"
const PALETTE_SHADER: Shader = preload("res://shaders/cinematic_palette.gdshader")
const TITLE_FONT: Font = preload("res://assets/fonts/cinzel.ttf")
const LINE_FONT: Font = preload("res://assets/fonts/eb_garamond.ttf")
## The 3D is drawn this small, then blown up: every dot is 2x2 screen pixels.
const RENDER_SIZE: Vector2i = Vector2i(320, 180)
const BAR_PX: float = 34.0
const LINE_BASE_SECONDS: float = 1.5
const LINE_PER_LETTER: float = 0.05
const SKIP_HOLD_SECONDS: float = 1.0
const FADE_SECONDS: float = 0.6
const GOLD: Color = Color("#EBC873")
const CREAM: Color = Color("#F4E9D0")
const EASES: Dictionary = {"in": Tween.EASE_IN, "out": Tween.EASE_OUT, "in_out": Tween.EASE_IN_OUT}

var cinematic_id: String = ""

var _data: Dictionary = {}
var _viewport: SubViewport
var _camera: Camera3D
var _actors: Dictionary = {}
var _walking: Dictionary = {}
var _shake: float = 0.0
var _hold: float = 0.0
var _done: bool = false
var _time: float = 0.0
var _screen: TextureRect
var _caption: Label
var _speaker: Label
var _title: Label
var _skip_hint: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_data = DataStore.read_json(CINEMATIC_DIR + cinematic_id + ".json")
	_build_viewport()
	_build_set()
	_build_overlay()
	var shots: Array = _data.get("shots", [])
	_place_camera(shots[0].get("from", {}) if not shots.is_empty() and shots[0] is Dictionary else {})


## Main calls this once the transition has finished.
func play() -> void:
	var shots: Array = _data.get("shots", [])
	if shots.is_empty():
		push_error("CinematicPlayer: '" + cinematic_id + "' has no shots")
	for shot: Variant in shots:
		if shot is Dictionary and not await _play_shot(shot):
			return
	_finish()


func _process(delta: float) -> void:
	_time += delta
	_bob_walkers()
	if _shake > 0.0 and is_instance_valid(_camera):
		_camera.h_offset = randf_range(-1.0, 1.0) * _shake
		_camera.v_offset = randf_range(-1.0, 1.0) * _shake
	if _done:
		return
	if Input.is_action_pressed("pause"):
		_skip_hint.show()
		_hold += delta
		if _hold >= SKIP_HOLD_SECONDS:
			_finish()
	else:
		_hold = 0.0


# ------------------------------------------------------------ shots

## One camera move, with its lines, walkers and title. False if skipped.
func _play_shot(shot: Dictionary) -> bool:
	var seconds: float = maxf(float(shot.get("seconds", 3.0)), _lines_seconds(shot.get("lines", [])))
	_camera.fov = float(shot.get("fov", _camera.fov))
	_shake = float(shot.get("shake", 0.0))
	if _shake == 0.0:
		_camera.h_offset = 0.0
		_camera.v_offset = 0.0
	_move_camera(shot.get("from", {}), shot.get("to", shot.get("from", {})), seconds, str(shot.get("ease", "in_out")))
	for move: Variant in shot.get("moves", []):
		if move is Dictionary:
			_move_actor(move, seconds)
	_show_title(str(shot.get("title", "")))
	_show_lines(shot.get("lines", []))
	return await _wait(seconds)


func _move_camera(from: Dictionary, to: Dictionary, seconds: float, ease_name: String) -> void:
	var from_pos: Vector3 = CineKit.vec3(from.get("pos", [0, 2, 10]))
	var from_look: Vector3 = CineKit.vec3(from.get("look", [0, 2, 0]))
	var to_pos: Vector3 = CineKit.vec3(to.get("pos", from.get("pos", [0, 2, 10])))
	var to_look: Vector3 = CineKit.vec3(to.get("look", from.get("look", [0, 2, 0])))
	var aim: Callable = func(t: float) -> void:
		_aim(from_pos.lerp(to_pos, t), from_look.lerp(to_look, t))
	aim.call(0.0)
	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_SINE if ease_name != "linear" else Tween.TRANS_LINEAR)
	tween.set_ease(EASES.get(ease_name, Tween.EASE_IN_OUT))
	tween.tween_method(aim, 0.0, 1.0, seconds)


func _place_camera(spot: Dictionary) -> void:
	_aim(CineKit.vec3(spot.get("pos", [0, 2, 10])), CineKit.vec3(spot.get("look", [0, 2, 0])))


func _aim(pos: Vector3, look: Vector3) -> void:
	_camera.position = pos
	if not pos.is_equal_approx(look):
		_camera.look_at(look, Vector3.UP)


## {"actor": "you", "to": [x, y, z], "seconds": 3, "turn": 180}. Walks there.
func _move_actor(move: Dictionary, shot_seconds: float) -> void:
	var actor: Node3D = _actors.get(str(move.get("actor", "")), null)
	if actor == null:
		push_error("CinematicPlayer: no actor '" + str(move.get("actor", "")) + "'")
		return
	var seconds: float = float(move.get("seconds", shot_seconds))
	var target: Vector3 = CineKit.vec3(move.get("to", [0, 0, 0]))
	if move.has("turn"):
		actor.rotation_degrees.y = float(move["turn"])
	var tween: Tween = create_tween()
	tween.tween_interval(float(move.get("delay", 0.0)))
	tween.tween_callback(func() -> void: _walking[actor] = true)
	tween.tween_property(actor, "position", target, seconds)
	tween.tween_callback(func() -> void: _walking.erase(actor))


## Walking actors hop a little, like the sprites in the street.
func _bob_walkers() -> void:
	for actor: Variant in _actors.values():
		var holder: Node3D = actor as Node3D
		var hop: float = absf(sin(_time * 9.0)) * 0.08 if _walking.has(holder) else 0.0
		(holder.get_child(0) as Node3D).position.y = hop


# ------------------------------------------------------------ text

func _lines_seconds(lines: Variant) -> float:
	var total: float = 0.0
	if lines is Array:
		for line: Variant in lines:
			total += _line_seconds(str((line as Dictionary).get("text", "")) if line is Dictionary else "")
	return total


func _line_seconds(text: String) -> float:
	return LINE_BASE_SECONDS + LINE_PER_LETTER * float(text.length())


func _show_lines(lines: Variant) -> void:
	if not lines is Array:
		return
	for line: Variant in lines:
		if not line is Dictionary or _done:
			continue
		var text: String = str(line.get("text", ""))
		var speaker: String = str(line.get("speaker", "narrator"))
		_speaker.text = "" if speaker == "narrator" else DataStore.get_speaker_name(speaker)
		_caption.text = text
		if not await _wait(_line_seconds(text)):
			return
	_caption.text = ""
	_speaker.text = ""


func _show_title(text: String) -> void:
	if text.is_empty():
		return
	_title.text = text
	var tween: Tween = create_tween()
	tween.tween_property(_title, "modulate:a", 1.0, FADE_SECONDS)
	tween.tween_interval(1.6)
	tween.tween_property(_title, "modulate:a", 0.0, FADE_SECONDS)


# ------------------------------------------------------------ building

func _build_viewport() -> void:
	_viewport = SubViewport.new()
	_viewport.size = RENDER_SIZE
	_viewport.own_world_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)
	_camera = Camera3D.new()
	_camera.fov = 50.0
	_camera.far = 600.0
	_viewport.add_child(_camera)
	_camera.make_current()
	_screen = TextureRect.new()
	_screen.texture = _viewport.get_texture()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_screen.stretch_mode = TextureRect.STRETCH_SCALE
	_screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = PALETTE_SHADER
	mat.set_shader_parameter("render_size", Vector2(RENDER_SIZE))
	_screen.material = mat
	add_child(_screen)


## Sky, sun, the set pieces and the actors from the data file.
func _build_set() -> void:
	var look: Dictionary = _data.get("light", {})
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = CineKit.color(look, "sky", "sky")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = CineKit.color(look, "shade", "plaster")
	env.ambient_light_energy = float(look.get("shade_strength", 0.8))
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = CineKit.color(look, "haze", "plaster")
	env.fog_depth_begin = float(look.get("haze_from", 60.0))
	env.fog_depth_end = float(look.get("haze_to", 260.0))
	env.fog_sky_affect = 0.25
	var world_env: WorldEnvironment = WorldEnvironment.new()
	world_env.environment = env
	_viewport.add_child(world_env)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	var sun_dir: Array = look.get("sun", [-40, -35])
	sun.rotation_degrees = Vector3(float(sun_dir[0]), float(sun_dir[1]), 0.0)
	sun.light_color = CineKit.color(look, "sun_color", "marble")
	sun.light_energy = float(look.get("sun_strength", 1.2))
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 160.0
	_viewport.add_child(sun)
	var set_root: Node3D = Node3D.new()
	_viewport.add_child(set_root)
	for spec: Variant in _data.get("set", []):
		if spec is Dictionary:
			set_root.add_child(CineKit.build(spec))
	var actors: Dictionary = _data.get("actors", {})
	for actor_id: String in actors.keys():
		var spec: Dictionary = actors[actor_id]
		var body: Node3D = CineKit.build(spec)
		var holder: Node3D = Node3D.new()
		holder.transform = body.transform
		body.transform = Transform3D.IDENTITY
		holder.add_child(body)
		set_root.add_child(holder)
		_actors[actor_id] = holder


## Black bars top and bottom, the caption, the title and the skip hint.
func _build_overlay() -> void:
	for top: bool in [true, false]:
		var bar: ColorRect = ColorRect.new()
		bar.color = Color("#1E1419")
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		bar.custom_minimum_size = Vector2(0.0, BAR_PX)
		bar.offset_top = 0.0 if top else -BAR_PX
		bar.offset_bottom = BAR_PX if top else 0.0
		add_child(bar)
	_speaker = _label(LINE_FONT, 14, GOLD, Rect2(40.0, 360.0 - BAR_PX - 2.0, 560.0, 16.0))
	_caption = _label(LINE_FONT, 16, CREAM, Rect2(40.0, 360.0 - BAR_PX + 9.0, 560.0, 22.0))
	_title = _label(TITLE_FONT, 32, GOLD, Rect2(0.0, 150.0, 640.0, 48.0))
	_title.modulate.a = 0.0
	_title.add_theme_constant_override("outline_size", 6)
	_title.add_theme_color_override("font_outline_color", Color("#1E1419"))
	_skip_hint = _label(LINE_FONT, 14, CREAM, Rect2(440.0, 6.0, 190.0, 20.0))
	_skip_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip_hint.text = str(DataStore.read_json(OPENING_PATH).get("skip_hint", ""))
	_skip_hint.hide()


func _label(font: Font, font_size: int, tint: Color, box: Rect2) -> Label:
	var label: Label = Label.new()
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = box.position
	label.size = box.size
	label.clip_text = true
	add_child(label)
	return label


# ------------------------------------------------------------ timing

## Waits, unless the cinematic is skipped meanwhile. False if skipped.
func _wait(seconds: float) -> bool:
	var left: float = seconds
	while left > 0.0:
		if _done or not is_inside_tree():
			return false
		await get_tree().process_frame
		left -= get_process_delta_time()
	return not _done


func _finish() -> void:
	if _done:
		return
	_done = true
	finished.emit()
