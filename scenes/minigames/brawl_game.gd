# res://scenes/minigames/brawl_game.gd
class_name BrawlGame
extends MinigamePanel
## A fist fight. In the street it's with whoever you just insulted, and the
## watch arrives at the end however it goes. In the gladiator school
## (arena = true) it's a practice bout with Ferox, and nobody is arrested.
##
## They wait, wind up (a red "!"), then swing. Duck (S) while they swing and
## they stagger, open: punch them then for double. Punch (E) any time, but
## when they're ready they may block. Numbers: bible part 3, FIGHTS.

enum Step { READY, FIGHT, OVER }
enum Foe { IDLE, WINDUP, SWING, RECOVER, OPEN, DOWN }

const PLAYER_HP: int = 5
const READY_SECONDS: float = 1.2
const IDLE_SECONDS: Vector2 = Vector2(0.7, 1.5)
const SWING_SECONDS: float = 0.15
const RECOVER_SECONDS: float = 0.45
const OPEN_SECONDS: float = 0.9
const PUNCH_COOLDOWN: float = 0.35
const PUNCH_SECONDS: float = 0.12
const DUCK_SECONDS: float = 0.4
const DUCK_COOLDOWN: float = 0.25
const COUNTER_DAMAGE: int = 2
const OVER_WAIT: float = 1.0
const SHOUT_GAP: Vector2 = Vector2(1.6, 3.0)
const SHOUT_SECONDS: float = 1.8
const POP_SECONDS: float = 0.6
const SCALE: float = 4.0
const SPRITE_SIZE: Vector2 = Vector2(16.0, 24.0)
const YOU_FEET: Vector2 = Vector2(236.0, 236.0)
const FOE_FEET: Vector2 = Vector2(404.0, 236.0)
const SAND: Color = Color("#CF9A3B")
const STONE: Color = Color("#575A63")
const FLASH: Color = Color("#F4E9D0")
const ARENA_OPPONENT: String = "ferox"
const FALLBACK_TEXTURE: String = "res://assets/sprites/npc/extra_a.png"
const PLAYER_TEXTURE: String = "res://assets/sprites/player_placeholder.png"

## True for the practice bout at the gladiator school.
@export var arena: bool = false

var _step: Step = Step.READY
var _foe_state: Foe = Foe.IDLE
var _foe_id: String = ""
var _stats: Dictionary = {}
var _foe_hp: int = 4
var _foe_max: int = 4
var _you_hp: int = PLAYER_HP
var _timer: float = READY_SECONDS
var _foe_timer: float = 1.0
var _punch_left: float = 0.0
var _punch_cool: float = 0.0
var _duck_left: float = 0.0
var _duck_cool: float = 0.0
var _you_flash: float = 0.0
var _foe_flash: float = 0.0
var _pop_text: String = ""
var _pop_color: Color = CREAM
var _pop_left: float = 0.0
var _shout: String = ""
var _shout_left: float = 0.0
var _shout_wait: float = 1.0
var _won: bool = false
var _foe_texture: Texture2D
var _you_texture: Texture2D
var _crowd: Array[Color] = []


func _ready() -> void:
	_foe_id = ARENA_OPPONENT if arena else GameState.talking_to
	if _foe_id.is_empty():
		_foe_id = Justice.TEST_OPPONENT
	if not arena:
		Justice.opponent = _foe_id
	_stats = Justice.fighter(_foe_id)
	_foe_max = maxi(int(_stats.get("hp", 4)), 1)
	_foe_hp = _foe_max
	_foe_texture = _load_texture("res://assets/sprites/npc/%s.png" % _foe_id)
	_you_texture = _player_texture()
	for i: int in 26:
		_crowd.append([GREEN, RED, TEAL, GOLD, CREAM_DIM, Color("#B9573A")].pick_random())
	Sfx.play_ui(self, Sfx.WHISTLE if not arena else Sfx.CHEER, -8.0, 1.4)


func _unhandled_input(event: InputEvent) -> void:
	if not (event.is_action_pressed("interact") or event.is_action_pressed("move_down")):
		return
	get_viewport().set_input_as_handled()
	if _step == Step.OVER:
		if _timer <= 0.0 and event.is_action_pressed("interact"):
			_finish()
		return
	if _step != Step.FIGHT:
		return
	if event.is_action_pressed("interact"):
		_punch()
	else:
		_duck()


func _process(delta: float) -> void:
	super(delta)
	_timer -= delta
	_punch_left -= delta
	_punch_cool -= delta
	_duck_left -= delta
	_duck_cool -= delta
	_you_flash -= delta
	_foe_flash -= delta
	_pop_left -= delta
	_update_shouts(delta)
	if _step == Step.READY and _timer <= 0.0:
		_step = Step.FIGHT
		_pop(text_of_brawl("go"), GOLD)
		_set_foe(Foe.IDLE)
	elif _step == Step.FIGHT:
		_update_foe(delta)


# ---------------------------------------------------------------- you


func _punch() -> void:
	if _punch_cool > 0.0 or _duck_left > 0.0:
		return
	_punch_cool = PUNCH_COOLDOWN
	_punch_left = PUNCH_SECONDS
	match _foe_state:
		Foe.OPEN:
			_hurt_foe(COUNTER_DAMAGE, text_of_brawl("counter"))
		Foe.IDLE:
			if randf() < float(_stats.get("block", 0.3)):
				_pop(text_of_brawl("blocked"), CREAM_DIM)
				Sfx.play_ui(self, Sfx.TICK, -6.0, 0.6)
			else:
				_hurt_foe(1, text_of_brawl("hit"))
		_:
			_hurt_foe(1, text_of_brawl("hit"))


func _duck() -> void:
	if _duck_cool > 0.0:
		return
	_duck_left = DUCK_SECONDS
	_duck_cool = DUCK_SECONDS + DUCK_COOLDOWN
	Sfx.play_ui(self, Sfx.FLAP, -10.0, 1.4)


func _hurt_foe(damage: int, said: String) -> void:
	_foe_hp = maxi(_foe_hp - damage, 0)
	_foe_flash = 0.15
	_pop(said, GREEN)
	Events.shake_requested.emit(2.0 + damage)
	Sfx.play_ui(self, Sfx.SPLAT, -6.0, randf_range(1.2, 1.5))
	if _foe_hp <= 0:
		_end(true)


# ---------------------------------------------------------------- them


func _update_foe(delta: float) -> void:
	_foe_timer -= delta
	if _foe_timer > 0.0:
		return
	match _foe_state:
		Foe.IDLE:
			_set_foe(Foe.WINDUP)
			Sfx.play_ui(self, Sfx.POP, -10.0, 0.7)
		Foe.WINDUP:
			_set_foe(Foe.SWING)
		Foe.SWING:
			_land_swing()
		Foe.RECOVER, Foe.OPEN:
			_set_foe(Foe.IDLE)


func _set_foe(state: Foe) -> void:
	_foe_state = state
	match state:
		Foe.IDLE:
			_foe_timer = randf_range(IDLE_SECONDS.x, IDLE_SECONDS.y)
		Foe.WINDUP:
			_foe_timer = float(_stats.get("windup", 0.6))
		Foe.SWING:
			_foe_timer = SWING_SECONDS
		Foe.RECOVER:
			_foe_timer = RECOVER_SECONDS
		Foe.OPEN:
			_foe_timer = OPEN_SECONDS


## The swing lands at its end, unless you are ducking.
func _land_swing() -> void:
	if _duck_left > 0.0:
		_pop(text_of_brawl("ducked"), GOLD)
		_set_foe(Foe.OPEN)
		Sfx.play_ui(self, Sfx.FLAP, -8.0, 0.8)
		return
	_you_hp = maxi(_you_hp - int(_stats.get("hits", 1)), 0)
	_you_flash = 0.2
	_pop(text_of_brawl("ouch"), RED)
	Events.shake_requested.emit(6.0)
	Sfx.play_ui(self, Sfx.SPLAT, -2.0, randf_range(0.7, 0.9))
	if _you_hp <= 0:
		_end(false)
	else:
		_set_foe(Foe.RECOVER)


# ---------------------------------------------------------------- the end


func _end(won: bool) -> void:
	_step = Step.OVER
	_won = won
	_timer = OVER_WAIT
	_foe_state = Foe.DOWN if won else Foe.IDLE
	GameState.add_stat(("arena_" if arena else "brawls_") + ("won" if won else "lost"))
	Sfx.play_ui(self, Sfx.CHEER, -4.0)


## The street: what happened, then the watch. The school: Ferox is sorry.
func _finish() -> void:
	var brawl: Dictionary = DataStore.get_justice("brawl")
	var key: String = ("arena_" if arena else "") + ("won" if _won else "lost")
	var lines: Array = _list(brawl.get(key, []))
	var brag: String = str(_stats.get("sulk" if _won else "brag", ""))
	if not arena and not brag.is_empty():
		lines.append({"speaker": _foe_id, "mood": "neutral" if _won else "amused", "text": brag})
	if not arena:
		lines.append_array(_list(brawl.get("arrest", [])))
		GameState.flags[Justice.ARREST_PENDING] = true
	Sfx.play_ui(self, Sfx.TICK, -8.0)
	finished.emit(Justice.fill(lines, _foe_id))


func _list(value: Variant) -> Array:
	return (value as Array).duplicate() if value is Array else []


# ---------------------------------------------------------------- odds and ends


func _update_shouts(delta: float) -> void:
	_shout_left -= delta
	_shout_wait -= delta
	if _shout_wait > 0.0 or _step == Step.OVER:
		return
	_shout_wait = randf_range(SHOUT_GAP.x, SHOUT_GAP.y)
	_shout_left = SHOUT_SECONDS
	var shouts: Variant = DataStore.get_justice("brawl").get("arena_shouts" if arena else "shouts", [])
	_shout = str(shouts.pick_random()) if shouts is Array and not shouts.is_empty() else ""


func _pop(text: String, color: Color) -> void:
	_pop_text = text
	_pop_color = color
	_pop_left = POP_SECONDS


static func text_of_brawl(key: String) -> String:
	return str(DataStore.get_justice("brawl").get(key, ""))


func _load_texture(path: String) -> Texture2D:
	var chosen: String = path if ResourceLoader.exists(path) else FALLBACK_TEXTURE
	return load(chosen) as Texture2D


## The player's own sprite, so the fighter looks like you.
func _player_texture() -> Texture2D:
	var player: Node = get_tree().get_first_node_in_group("player")
	var sprite: Sprite2D = player.get_node_or_null("Sprite") as Sprite2D if player != null else null
	if sprite != null and sprite.texture != null:
		return sprite.texture
	return load(PLAYER_TEXTURE) as Texture2D


# ---------------------------------------------------------------- drawing


func _draw() -> void:
	draw_box()
	var floor_rect: Rect2 = Rect2(BOX.position.x + 2.0, 180.0, BOX.size.x - 4.0, BOX.end.y - 182.0)
	draw_rect(floor_rect, SAND if arena else STONE)
	_draw_crowd()
	write_centred(320.0, 54.0, text_of_brawl("arena_title" if arena else "title"), 16, GOLD)
	_draw_bars()
	_draw_fighter(_you_texture, YOU_FEET, false)
	_draw_fighter(_foe_texture, FOE_FEET, true)
	if _shout_left > 0.0:
		write_centred(320.0, 96.0, "\"%s\"" % _shout, 11, CREAM)
	if _pop_left > 0.0 and _step != Step.OVER:
		write_centred(320.0, 150.0 - (POP_SECONDS - _pop_left) * 20.0, _pop_text, 18, _pop_color)
	_draw_footer()


func _draw_footer() -> void:
	match _step:
		Step.READY:
			write_centred(320.0, 150.0, text_of_brawl("ready"), 18, GOLD)
			write_centred(320.0, 284.0, text_of_brawl("help"), 11, CREAM_DIM)
		Step.FIGHT:
			write_centred(320.0, 284.0, text_of_brawl("help"), 11, CREAM_DIM)
		Step.OVER:
			var who: String = DataStore.get_speaker_name(_foe_id)
			var said: String = text_of_brawl("you_won") % who if _won else text_of_brawl("you_lost")
			write_centred(320.0, 140.0, said, 14, GREEN if _won else RED)
			if _timer <= 0.0:
				write_centred(320.0, 284.0, text_of_brawl("press"), 11, GOLD)


## Your pips on the left, theirs on the right.
func _draw_bars() -> void:
	write(Vector2(92.0, 76.0), text_of_brawl("you"), 12, TEAL)
	write(Vector2(470.0, 76.0), DataStore.get_speaker_name(_foe_id), 12, RED)
	for i: int in PLAYER_HP:
		draw_rect(Rect2(92.0 + i * 10.0, 82.0, 8.0, 6.0), TEAL if i < _you_hp else Color(CREAM_DIM, 0.3))
	for i: int in _foe_max:
		draw_rect(Rect2(470.0 + i * 10.0, 82.0, 8.0, 6.0), RED if i < _foe_hp else Color(CREAM_DIM, 0.3))


## Heads and shoulders round the ring, bobbing, louder when someone's hit.
func _draw_crowd() -> void:
	var t: float = Time.get_ticks_msec() / 1000.0
	var excited: float = 3.0 if _pop_left > 0.0 else 1.0
	for i: int in _crowd.size():
		var x: float = BOX.position.x + 12.0 + i * 18.6
		var y: float = 178.0 - absf(sin(t * 6.0 + i * 1.7)) * excited
		draw_rect(Rect2(x, y - 6.0, 10.0, 8.0), _crowd[i])
		draw_rect(Rect2(x + 2.0, y - 12.0, 6.0, 6.0), Color("#A86F48"))


func _draw_fighter(texture: Texture2D, feet: Vector2, is_foe: bool) -> void:
	if texture == null:
		return
	var offset: Vector2 = Vector2.ZERO
	var squash: float = 1.0
	var face: float = -1.0 if is_foe else 1.0
	var tint: Color = Color.WHITE
	if is_foe:
		offset = _foe_offset()
		if _foe_state == Foe.DOWN:
			squash = 0.45
		if _foe_flash > 0.0:
			tint = FLASH
	else:
		offset.x = 30.0 if _punch_left > 0.0 else 0.0
		if _duck_left > 0.0:
			squash = 0.65
		if _step == Step.OVER and not _won:
			squash = 0.45
		if _you_flash > 0.0:
			tint = Color(1.0, 0.4, 0.4)
	var size: Vector2 = SPRITE_SIZE * SCALE
	draw_set_transform(feet + offset, 0.0, Vector2(face, squash))
	var frame: Rect2 = Rect2(Vector2.ZERO, SPRITE_SIZE.min(texture.get_size()))
	draw_texture_rect_region(texture, Rect2(Vector2(-size.x / 2.0, -size.y), size), frame, tint)
	draw_set_transform(Vector2.ZERO)
	if is_foe and _foe_state == Foe.WINDUP:
		write_centred(feet.x, feet.y - size.y - 6.0, "!", 22, RED)


## Leans back to wind up, lunges to swing, wobbles when open.
func _foe_offset() -> Vector2:
	match _foe_state:
		Foe.WINDUP:
			return Vector2(14.0, 0.0)
		Foe.SWING:
			return Vector2(-48.0, 0.0)
		Foe.OPEN:
			return Vector2(sin(Time.get_ticks_msec() / 40.0) * 4.0, 0.0)
	return Vector2(0.0, absf(sin(Time.get_ticks_msec() / 160.0)) * -2.0)
