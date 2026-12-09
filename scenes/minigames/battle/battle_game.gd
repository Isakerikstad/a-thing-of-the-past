# res://scenes/minigames/battle/battle_game.gd
class_name BattleGame
extends MinigamePanel
## A squad battle: you and your friends against a band, side-on, in real
## time. Which battle comes from BattleGame.next_battle (an id in
## data/dialogue/battles.json); Battles (scripts/battles.gd) says who is on
## your side and what happens after.
##
## Move: WASD / arrows. Hit: E (three in a row: the third knocks them down
## and breaks a shield). Roll: Shift (roll through a swing and they're open).
## Rally: Q (friends get up and go faster). Your thing: F (the pistol bangs,
## the phone flashes, the bun gets eaten...). Numbers: bible part 3, BATTLES.

enum Phase { INTRO, FIGHT, BREAK, OVER }

const INTRO_SECONDS: float = 1.8
const BREAK_SECONDS: float = 1.3
const OVER_WAIT: float = 1.2
const HELP_SECONDS: float = 7.0
const PLAYER_HP: int = 8
const PLAYER_SPEED: Vector2 = Vector2(120.0, 80.0)
const PLAYER_REACH: float = 30.0
const PLAYER_WINDUP: float = 0.05
const PLAYER_RECOVER: float = 0.12
const HEAVY_RECOVER: float = 0.3
const COMBO_WINDOW: float = 0.45
const BUFFER_SECONDS: float = 0.22
const ROLL_SECONDS: float = 0.32
const ROLL_SPEED: float = 230.0
const ROLL_COOLDOWN: float = 0.55
const HURT_GRACE: float = 0.6
const RALLY_COOLDOWN: float = 12.0
const RALLY_BUFF: float = 5.0
const RALLY_HP: int = 2
const RALLY_AFTER_OUT: float = 1.0
const DEPTH_HIT: float = 13.0
const KNOCK_LIGHT: float = 90.0
const KNOCK_HEAVY: float = 260.0
const KNOCK_OUT: float = 340.0
const KNOCK_THROW: float = 420.0
const LAUNCH_HEAVY: float = 140.0
const LAUNCH_OUT: float = 220.0
const LAUNCH_THROW: float = 160.0
const THROW_SECONDS: float = 0.45
const BOWL_PX: float = 16.0
const HITSTOP: float = 0.05
const HITSTOP_HEAVY: float = 0.1
const SLOWMO_SCALE: float = 0.3
const SLOWMO_SECONDS: float = 0.45
const STONE_SPEED: float = 230.0
const LEFT_EDGE: float = 18.0
const RIGHT_EDGE: float = 622.0
const POP_SECONDS: float = 0.7
## Your friends hit hard every third swing (it breaks shields).
const FRIEND_HEAVY_EVERY: int = 3
const PLAYER_TEXTURE: String = "res://assets/sprites/player_placeholder.png"

## The battle to play next (an id in battles.json). Battles sets it.
static var next_battle: String = ""

var battle_id: String = ""
var battle: Dictionary = {}
var fighters: Array[BattleFighter] = []
var player: BattleFighter = null
var shots: Array[Dictionary] = []
var item_charges: int = 0

var _phase: Phase = Phase.INTRO
var _phase_left: float = INTRO_SECONDS
var _wave: int = 0
var _waves: Array = []
var _won: bool = false
var _buffer: float = 0.0
var _since_strike: float = 99.0
var _roll_cool: float = 0.0
var _grace: float = 0.0
var _rally_cool: float = 0.0
var _freeze: float = 0.0
var _slowmo: float = 0.0
var _shake: float = 0.0
var _clock: float = 0.0
var _pops: Array[Dictionary] = []
var _banner: String = ""
var _banner_left: float = 0.0
var _kos: int = 0
var _stage: String = "street"
var _ui: Dictionary = {}
var _white: float = 0.0
var fx: BattleFx = BattleFx.new()


func _ready() -> void:
	battle_id = next_battle if not next_battle.is_empty() else Battles.TEST_BATTLE
	next_battle = ""
	battle = DataStore.get_battle(battle_id)
	_ui = DataStore.get_battle_ui()
	_stage = str(battle.get("place", "street"))
	_waves = battle.get("waves", []) if battle.get("waves", []) is Array else []
	_add_us()
	_spawn_wave(0)
	item_charges = BattleItems.charges()
	_banner = str(battle.get("title", ""))
	_banner_left = INTRO_SECONDS
	Sfx.play_ui(self, Sfx.WHISTLE, -6.0, 1.2)
	Battles.started(battle_id)


# ---------------------------------------------------------------- set-up


func _add_us() -> void:
	player = BattleFighter.new()
	player.is_player = true
	player.team = BattleFighter.Team.US
	player.id = "player"
	player.display_name = text("you")
	player.setup({"hp": PLAYER_HP, "reach": PLAYER_REACH, "weapon": "fist", "windup": PLAYER_WINDUP})
	player.texture = _player_texture()
	player.pos = Vector2(200.0, 268.0)
	fighters.append(player)
	var friends: Array[Dictionary] = Battles.roster(battle)
	for i: int in friends.size():
		var friend: BattleFighter = make_fighter(friends[i], BattleFighter.Team.US)
		friend.pos = Vector2(150.0 - float(i / 3) * 40.0, 228.0 + (i % 3) * 38.0)
		friend.say(friend.bark("start") if i < 2 else "")
		fighters.append(friend)


## A fighter from a roster entry {"id", "stats", "texture", "tint", "name"}.
func make_fighter(entry: Dictionary, team: BattleFighter.Team) -> BattleFighter:
	var f: BattleFighter = BattleFighter.new()
	f.team = team
	f.id = str(entry.get("id", ""))
	f.setup(entry.get("stats", {}))
	f.display_name = str(entry.get("name", ""))
	f.texture = entry.get("texture") as Texture2D
	f.tint = entry.get("tint", Color.WHITE)
	f.facing = 1.0 if team == BattleFighter.Team.US else -1.0
	return f


## The band walks in from the sides.
func _spawn_wave(index: int) -> void:
	_wave = index
	var band: Array[Dictionary] = Battles.wave(battle, index, _friend_count())
	for i: int in band.size():
		var f: BattleFighter = make_fighter(band[i], BattleFighter.Team.THEM)
		var from_left: bool = index > 0 and i % 3 == 2
		var depth: float = randf_range(BattleStage.FLOOR_TOP + 22.0, BattleStage.FLOOR_BOTTOM - 8.0)
		f.pos = Vector2(-30.0 - i * 12.0 if from_left else 670.0 + i * 12.0, depth)
		f.enter_to = Vector2(randf_range(60.0, 140.0) if from_left else randf_range(420.0, 590.0), depth)
		f.facing = 1.0 if from_left else -1.0
		f.set_state(BattleFighter.State.ENTER)
		f.think = randf_range(0.3, 1.0) + i * 0.15
		if i == 0 or f.is_boss:
			f.say(f.bark("start"))
		fighters.append(f)


func _friend_count() -> int:
	var count: int = 0
	for f: BattleFighter in fighters:
		if f.team == BattleFighter.Team.US and not f.is_player:
			count += 1
	return count


func _player_texture() -> Texture2D:
	var node: Node = get_tree().get_first_node_in_group("player")
	var sprite: Sprite2D = node.get_node_or_null("Sprite") as Sprite2D if node != null else null
	if sprite != null and sprite.texture != null:
		return sprite.texture
	return load(PLAYER_TEXTURE) as Texture2D


# ---------------------------------------------------------------- input


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	var pressed_q: bool = key != null and key.pressed and not key.echo and key.keycode == KEY_Q
	var pressed_f: bool = key != null and key.pressed and not key.echo and key.keycode == KEY_F
	if not (event.is_action_pressed("interact") or event.is_action_pressed("run") or pressed_q or pressed_f):
		return
	get_viewport().set_input_as_handled()
	if _phase == Phase.OVER:
		if _phase_left <= 0.0 and event.is_action_pressed("interact"):
			_finish()
		return
	if _phase == Phase.INTRO or not player.is_up():
		return
	if event.is_action_pressed("interact"):
		_buffer = BUFFER_SECONDS
	elif event.is_action_pressed("run"):
		_roll()
	elif pressed_q:
		_rally()
	elif pressed_f:
		BattleItems.use(self)


# ---------------------------------------------------------------- the loop


func _process(delta: float) -> void:
	super(delta)
	_clock += delta
	_shake = maxf(_shake - delta * 30.0, 0.0)
	_banner_left -= delta
	_white -= delta
	_tick_pops(delta)
	fx.tick(delta)
	if _freeze > 0.0:
		_freeze -= delta
		return
	var d: float = delta
	if _slowmo > 0.0:
		_slowmo -= delta
		d *= SLOWMO_SCALE
	_phase_left -= d
	_run_phase()
	_control_player(d)
	for f: BattleFighter in fighters:
		_update_fighter(f, d)
	_move_shots(d)
	_check_end()


func _run_phase() -> void:
	match _phase:
		Phase.INTRO:
			if _phase_left <= 0.0:
				_phase = Phase.FIGHT
				_pop(player.pos + Vector2(0, -70), text("go"), GOLD)
		Phase.BREAK:
			if _phase_left <= 0.0:
				_phase = Phase.FIGHT
				_spawn_wave(_wave + 1)


func _update_fighter(f: BattleFighter, d: float) -> void:
	var ended: bool = f.tick(d)
	if f.landed:
		f.landed = false
		fx.dust(f.pos)
		Sfx.play_ui(self, Sfx.SPLAT, -14.0, 1.6)
	if f.thrown > 0.0:
		_bowl(f)
	if f.state == BattleFighter.State.ENTER:
		_walk_in(f, d)
		return
	if ended:
		_state_ended(f)
	if f.state == BattleFighter.State.ROLL:
		f.pos.x += f.facing * ROLL_SPEED * d
	if not f.is_player and _phase == Phase.FIGHT:
		BattleBrain.update(f, d, fighters, player)
	elif not f.is_player and f.state == BattleFighter.State.MOVE:
		f.set_state(BattleFighter.State.IDLE)
	f.pos.x = clampf(f.pos.x, LEFT_EDGE, RIGHT_EDGE) if f.state != BattleFighter.State.OUT or f.team == BattleFighter.Team.US else f.pos.x
	f.pos.y = clampf(f.pos.y, BattleStage.FLOOR_TOP + 16.0, BattleStage.FLOOR_BOTTOM)


func _walk_in(f: BattleFighter, d: float) -> void:
	var to_goal: Vector2 = f.enter_to - f.pos
	f.walk_phase += d * 12.0
	f.pos += to_goal.limit_length(f.speed * 1.3 * d)
	if to_goal.length() < 4.0:
		f.set_state(BattleFighter.State.IDLE)


## What comes after each timed state.
func _state_ended(f: BattleFighter) -> void:
	match f.state:
		BattleFighter.State.WINDUP:
			if f.team == BattleFighter.Team.US and not f.is_player:
				f.combo += 1
				f.heavy = f.combo % FRIEND_HEAVY_EVERY == 0
			f.set_state(BattleFighter.State.STRIKE, BattleFighter.STRIKE_SECONDS)
			_strike(f)
		BattleFighter.State.STRIKE:
			var rest: float = (HEAVY_RECOVER if f.heavy else PLAYER_RECOVER) if f.is_player else f.recover
			f.set_state(BattleFighter.State.RECOVER, rest)
			_since_strike = 0.0 if f.is_player else _since_strike
		BattleFighter.State.DOWN:
			f.set_state(BattleFighter.State.IDLE)
			f.think = 0.3
		BattleFighter.State.RECOVER:
			f.set_state(BattleFighter.State.IDLE)
			if not f.is_player:
				BattleBrain.after_swing(f)
		BattleFighter.State.HURT, BattleFighter.State.OPEN, BattleFighter.State.ROLL:
			f.eating = false
			f.set_state(BattleFighter.State.IDLE)


# ---------------------------------------------------------------- you


func _control_player(d: float) -> void:
	_buffer -= d
	_since_strike += d
	_roll_cool -= d
	_grace -= d
	_rally_cool -= d
	if not player.is_up() or _phase == Phase.OVER:
		return
	var can_act: bool = player.is_free() or (player.state == BattleFighter.State.RECOVER and not player.heavy and player.timer < 0.06)
	if _buffer > 0.0 and can_act and _phase != Phase.INTRO:
		_buffer = 0.0
		_start_punch()
		return
	if not player.is_free():
		return
	var move: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if move.length() < 0.1:
		player.set_state(BattleFighter.State.IDLE)
		return
	player.pos += move * PLAYER_SPEED * d
	player.walk_phase += d * 14.0
	if absf(move.x) > 0.1:
		player.facing = signf(move.x)
	player.set_state(BattleFighter.State.MOVE)


func _start_punch() -> void:
	player.combo = player.combo + 1 if _since_strike < COMBO_WINDOW and player.combo < 3 else 1
	player.heavy = player.combo == 3
	player.damage = 2 if player.heavy else 1
	player.set_state(BattleFighter.State.WINDUP, PLAYER_WINDUP)
	var move: float = Input.get_axis("move_left", "move_right")
	if absf(move) > 0.1:
		player.facing = signf(move)
	if player.heavy:
		player.combo = 0


func _roll() -> void:
	if _roll_cool > 0.0 or not (player.is_free() or player.state == BattleFighter.State.RECOVER):
		return
	var move: float = Input.get_axis("move_left", "move_right")
	if absf(move) > 0.1:
		player.facing = signf(move)
	player.set_state(BattleFighter.State.ROLL, ROLL_SECONDS)
	fx.dust(player.pos, 5)
	_roll_cool = ROLL_SECONDS + ROLL_COOLDOWN
	Sfx.play_ui(self, Sfx.FLAP, -8.0, 1.3)


## Q: friends who are down get up, and everyone goes faster for a while.
func _rally() -> void:
	if _rally_cool > 0.0:
		return
	_rally_cool = RALLY_COOLDOWN
	player.say(pick(battle.get("rally", []), pick(_ui.get("rally", []), "")))
	Sfx.play_ui(self, Sfx.CHEER, -6.0, 1.2)
	for f: BattleFighter in fighters:
		if f.team != BattleFighter.Team.US or f.is_player:
			continue
		if not f.is_up() and f.out_time >= RALLY_AFTER_OUT:
			f.hp = mini(RALLY_HP, f.max_hp)
			f.set_state(BattleFighter.State.IDLE)
			f.out_time = 0.0
			f.say(f.bark("rally"))
		f.buff = RALLY_BUFF


# ---------------------------------------------------------------- hitting


## A swing lands (or a stone flies). Your swings hit everyone in reach.
func _strike(f: BattleFighter) -> void:
	if f.ranged:
		throw_shot(f, f.shot)
		return
	Sfx.play_ui(self, Sfx.FLAP, -14.0, randf_range(1.4, 1.8))
	var landed: bool = false
	for victim: BattleFighter in fighters:
		if victim.team == f.team or not _in_reach(f, victim):
			continue
		if victim.is_player and victim.state == BattleFighter.State.ROLL:
			_dodged(f)
			return
		if not victim.is_hittable():
			continue
		hit(f, victim, f.damage, f.heavy)
		landed = true
		if not f.is_player:
			return
	if f.is_player and not landed:
		player.combo = 0 if player.combo >= 2 else player.combo


func _in_reach(f: BattleFighter, victim: BattleFighter) -> bool:
	var dx: float = (victim.pos.x - f.pos.x) * f.facing
	return absf(victim.pos.y - f.pos.y) <= DEPTH_HIT and dx >= -6.0 and dx <= f.reach + 6.0


## You rolled through their swing: they stumble, time slows, hit them now.
func _dodged(f: BattleFighter) -> void:
	f.set_state(BattleFighter.State.OPEN, BattleFighter.OPEN_SECONDS)
	_slowmo = SLOWMO_SECONDS
	_pop(player.pos + Vector2(0, -64), text("dodged"), GOLD)
	Sfx.play_ui(self, Sfx.FLAP, -4.0, 0.7)
	GameState.add_stat("battle_dodges")


## The one place damage happens: shields, armour, counters, knock-outs.
func hit(by: BattleFighter, victim: BattleFighter, amount: int, heavy: bool, ignore_shield: bool = false) -> void:
	if victim.is_player and _grace > 0.0:
		return
	var from_front: bool = victim.facing * (by.pos.x - victim.pos.x) > 0.0
	var guarded: bool = victim.shield and from_front and not victim.state in [BattleFighter.State.OPEN, BattleFighter.State.HURT]
	if guarded and not heavy and not ignore_shield:
		_blocked(by, victim)
		return
	if guarded and heavy:
		_pop(victim.pos + Vector2(0, -60), text("guard_break"), GOLD)
	var was_open: bool = victim.state == BattleFighter.State.OPEN
	if was_open:
		amount *= 2
		_pop(victim.pos + Vector2(0, -72), text("counter"), GREEN)
	victim.hp = maxi(victim.hp - amount, 0)
	victim.flash = BattleFighter.FLASH_SECONDS
	victim.has_token = false
	var push: float = signf(victim.pos.x - by.pos.x) if victim.pos.x != by.pos.x else by.facing
	_hit_feel(victim, amount, heavy)
	if by.is_player:
		fx.you_hit()
	elif victim.is_player:
		fx.you_got_hit()
	if victim.hp <= 0:
		_knock_out(victim, push)
	elif heavy and was_open and by.is_player and not victim.is_boss:
		_throw_body(victim, push)
	elif heavy or not (victim.armor or _committed(victim)):
		victim.vel = Vector2(push * (KNOCK_HEAVY if heavy else KNOCK_LIGHT), 0.0)
		victim.set_state(BattleFighter.State.DOWN if heavy else BattleFighter.State.HURT, BattleFighter.DOWN_SECONDS if heavy else BattleFighter.HURT_SECONDS)
		if heavy:
			victim.launch(LAUNCH_HEAVY)
	if victim.is_player:
		_grace = HURT_GRACE


## The band don't stop a swing they've started for a light hit: watch the "!".
func _committed(victim: BattleFighter) -> bool:
	return victim.team == BattleFighter.Team.THEM and victim.state == BattleFighter.State.WINDUP


func _blocked(by: BattleFighter, victim: BattleFighter) -> void:
	_pop(victim.pos + Vector2(0, -60), text("blocked"), CREAM_DIM)
	by.vel = Vector2(signf(by.pos.x - victim.pos.x) * KNOCK_LIGHT, 0.0)
	Sfx.play_ui(self, Sfx.TICK, -4.0, 0.5)
	_freeze = HITSTOP * 0.5


## A stunned one, hit hard: he flies along the ground and bowls over his mates.
func _throw_body(victim: BattleFighter, push: float) -> void:
	victim.set_state(BattleFighter.State.DOWN, BattleFighter.DOWN_SECONDS + THROW_SECONDS)
	victim.vel = Vector2(push * KNOCK_THROW, 0.0)
	victim.launch(LAUNCH_THROW)
	victim.thrown = THROW_SECONDS
	_pop(victim.pos + Vector2(0, -80), text("thrown"), GOLD)
	GameState.add_stat("battle_throws")


## A thrown body knocks down anyone of its own side in its path.
func _bowl(body: BattleFighter) -> void:
	for other: BattleFighter in fighters:
		if other == body or other.team != body.team or not other.is_hittable():
			continue
		if absf(other.pos.x - body.pos.x) < BOWL_PX and absf(other.pos.y - body.pos.y) < DEPTH_HIT:
			hit(player, other, 1, true, true)
			other.vel = Vector2(signf(body.vel.x) * KNOCK_HEAVY, 0.0)


func _hit_feel(victim: BattleFighter, amount: int, heavy: bool) -> void:
	fx.sparks(victim.pos + Vector2(0.0, -26.0 - victim.z), heavy)
	_freeze = HITSTOP_HEAVY if heavy or victim.hp <= 0 else HITSTOP
	_shake = 3.0 + amount * 2.0 + (4.0 if victim.is_player else 0.0)
	Sfx.play_ui(self, Sfx.PUNCH, -3.0 if heavy else -6.0, randf_range(0.8, 1.2) * (0.8 if heavy else 1.0))
	_pop(victim.pos + Vector2(randf_range(-8, 8), -50), str(amount), RED if victim.team == BattleFighter.Team.US else CREAM)


func _knock_out(victim: BattleFighter, push: float) -> void:
	victim.set_state(BattleFighter.State.OUT)
	victim.out_time = 0.0
	victim.vel = Vector2(push * KNOCK_OUT, 0.0)
	victim.launch(LAUNCH_OUT)
	victim.say(victim.bark("down"))
	Sfx.play_ui(self, Sfx.SPLAT, -4.0, randf_range(0.8, 1.0))
	if victim.team == BattleFighter.Team.THEM:
		_kos += 1
		if victim.is_boss or _band_left() == 0:
			_slowmo = SLOWMO_SECONDS * 1.5
		var cheer: BattleFighter = _random_friend()
		if cheer != null and randf() < 0.45:
			cheer.say(cheer.bark("ko"))
	elif victim.is_player:
		_slowmo = SLOWMO_SECONDS * 2.0


# ---------------------------------------------------------------- stones and buns


## A stone (slingers) or anything else that flies along the ground.
func throw_shot(f: BattleFighter, kind: String, power: int = -1) -> void:
	shots.append({"pos": f.pos + Vector2(f.facing * 10.0, 0.0), "dir": f.facing, "team": f.team,
		"kind": kind, "damage": f.damage if power < 0 else power, "owner": f, "left": 3.0})
	Sfx.play_ui(self, Sfx.FLAP, -10.0, 2.0)


func _move_shots(d: float) -> void:
	for shot: Dictionary in shots.duplicate():
		shot["pos"] += Vector2(float(shot["dir"]) * STONE_SPEED * d, 0.0)
		shot["left"] = float(shot["left"]) - d
		var victim: BattleFighter = _shot_victim(shot)
		if victim != null:
			shots.erase(shot)
			BattleItems.shot_landed(self, shot, victim)
		elif float(shot["left"]) <= 0.0 or (shot["pos"] as Vector2).x < -20.0 or (shot["pos"] as Vector2).x > 660.0:
			shots.erase(shot)


func _shot_victim(shot: Dictionary) -> BattleFighter:
	var at: Vector2 = shot["pos"]
	for f: BattleFighter in fighters:
		if f.team == shot["team"] or not f.is_hittable() or absf(f.pos.y - at.y) > DEPTH_HIT:
			continue
		if absf(f.pos.x - at.x) < 10.0:
			return f
	return null


# ---------------------------------------------------------------- the end


func _check_end() -> void:
	if _phase == Phase.OVER:
		return
	if not player.is_up():
		_end(false)
	elif _phase == Phase.FIGHT and _band_left() == 0:
		if _wave + 1 < _waves.size():
			_phase = Phase.BREAK
			_phase_left = BREAK_SECONDS
			_banner = pick(_waves[_wave + 1].get("shout", []) if _waves[_wave + 1] is Dictionary else [], text("more"))
			_banner_left = BREAK_SECONDS + 0.6
		else:
			_end(true)


func _band_left() -> int:
	var count: int = 0
	for f: BattleFighter in fighters:
		if f.team == BattleFighter.Team.THEM and f.is_up():
			count += 1
	return count


func _end(won: bool) -> void:
	if fx.best_chain > GameState.get_stat("battle_best_chain"):
		GameState.stats["battle_best_chain"] = fx.best_chain
	_phase = Phase.OVER
	_phase_left = OVER_WAIT
	_won = won
	shots.clear()
	for f: BattleFighter in fighters:
		if f.team == BattleFighter.Team.US and f.is_up() and won:
			f.set_state(BattleFighter.State.CHEER)
	Sfx.play_ui(self, Sfx.CHEER if won else Sfx.SPLAT, -4.0)


func _finish() -> void:
	Sfx.play_ui(self, Sfx.TICK, -8.0)
	finished.emit(Battles.outcome(battle_id, _won, _kos))


# ---------------------------------------------------------------- helpers


func text(key: String) -> String:
	var value: Variant = _ui.get(key, "")
	return str(value.pick_random()) if value is Array and not value.is_empty() else str(value)


static func pick(list: Variant, fallback: String) -> String:
	return str(list.pick_random()) if list is Array and not list.is_empty() else fallback


func _random_friend() -> BattleFighter:
	var friends: Array[BattleFighter] = []
	for f: BattleFighter in fighters:
		if f.team == BattleFighter.Team.US and f.is_up() and not f.is_player:
			friends.append(f)
	return friends.pick_random() if not friends.is_empty() else null


func _pop(at: Vector2, words: String, colour: Color) -> void:
	if not words.is_empty():
		_pops.append({"pos": at, "text": words, "color": colour, "left": POP_SECONDS})


## Public: items and the like float words too.
func pop(at: Vector2, words: String, colour: Color) -> void:
	_pop(at, words, colour)


## The phone's flash: the whole screen goes white for a blink.
func flash_screen() -> void:
	_white = 0.35


func white() -> float:
	return clampf(_white / 0.35, 0.0, 1.0)


func shake(strength: float) -> void:
	_shake = maxf(_shake, strength)


func _tick_pops(delta: float) -> void:
	for p: Dictionary in _pops.duplicate():
		p["left"] = float(p["left"]) - delta
		p["pos"] += Vector2(0.0, -28.0 * delta)
		if float(p["left"]) <= 0.0:
			_pops.erase(p)


# ---------------------------------------------------------------- drawing


func _draw() -> void:
	var jolt: Vector2 = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake)) * 0.5
	BattleStage.draw(self, _stage, jolt)
	var order: Array[BattleFighter] = fighters.duplicate()
	order.sort_custom(func(a: BattleFighter, b: BattleFighter) -> bool: return a.pos.y < b.pos.y)
	for f: BattleFighter in order:
		f.draw(self, _font, jolt)
	_draw_shots(jolt)
	fx.draw(self, jolt)
	for p: Dictionary in _pops:
		write_centred((p["pos"] as Vector2).x, (p["pos"] as Vector2).y, str(p["text"]), 14, p["color"])
	BattleHud.draw(self)
	fx.draw_chain(self)


func _draw_shots(jolt: Vector2) -> void:
	for shot: Dictionary in shots:
		var at: Vector2 = (shot["pos"] as Vector2) + jolt + Vector2(0.0, -22.0)
		match str(shot["kind"]):
			"pot":
				draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), Color("#9A6A24"))
				draw_rect(Rect2(at - Vector2(2, 4), Vector2(4, 1)), Color("#5A3A2E"))
			"bun":
				draw_circle(at, 4.0, Color("#EBC873"))
				draw_circle(at + Vector2(-1, -1), 2.0, Color("#F4E9D0"))
			_:
				draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Color("#575A63"))


# ---------------------------------------------------------------- for the HUD


func phase() -> Phase:
	return _phase


func phase_left() -> float:
	return _phase_left


func won() -> bool:
	return _won


func wave_index() -> int:
	return _wave


func wave_count() -> int:
	return maxi(_waves.size(), 1)


func band_left() -> int:
	return _band_left()


func rally_ready() -> float:
	return clampf(1.0 - _rally_cool / RALLY_COOLDOWN, 0.0, 1.0)


func banner() -> String:
	return _banner if _banner_left > 0.0 else ""


func show_help() -> bool:
	return _clock < HELP_SECONDS + INTRO_SECONDS


func font() -> Font:
	return _font
