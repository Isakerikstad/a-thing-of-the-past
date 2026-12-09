# res://scenes/minigames/battle/battle_items.gd
class_name BattleItems
extends RefCounted
## F in a squad battle: the thing you brought from the future does
## something silly and useful. Uses per battle in CHARGES (the pistol: as
## many bullets as you have left, at most three). Words: battles.json "items".

const CHARGES: Dictionary = {
	"gun": 3, "smartphone": 3, "pocket_knife": 4, "bible": 2, "ibuprofen": 3, "sourdough_starter": 5,
}
const FALLBACK_CHARGES: int = 2
const GUN_DAMAGE: int = 4
const KNIFE_DAMAGE: int = 3
const KNIFE_REACH: float = 38.0
const COWER_PX: float = 150.0
const FLASH_PX: float = 210.0
const FLASH_DEPTH: float = 46.0
const STUN_SECONDS: float = 1.6
const EAT_SECONDS: float = 2.6
const PREACH_PX: float = 180.0
const LISTEN_SECONDS: float = 1.4
const HEAL_YOU: int = 3
const HEAL_FRIENDS: int = 2
const HEAL_PX: float = 150.0
const SHOUT_PX: float = 100.0
const CONVERT_TINT: Color = Color(1.0, 0.95, 0.7)


static func charges() -> int:
	var n: int = int(CHARGES.get(GameState.item_id, FALLBACK_CHARGES))
	if GameState.item_id == Gun.ITEM_ID:
		n = mini(n, Gun.bullets_left())
	return n


static func name_of_item() -> String:
	return str(_text().get("name", ""))


static func _text() -> Dictionary:
	var items: Dictionary = DataStore.get_battle_section("items")
	var mine: Variant = items.get(GameState.item_id, items.get("default", {}))
	return mine if mine is Dictionary else {}


## F was pressed.
static func use(game: BattleGame) -> void:
	var you: BattleFighter = game.player
	if not you.is_free() and you.state != BattleFighter.State.RECOVER:
		return
	if game.item_charges <= 0:
		game.pop(you.pos + Vector2(0, -70), str(_text().get("empty", "")), BattleGame.CREAM_DIM)
		Sfx.play_ui(game, Sfx.TICK, -4.0, 0.6)
		return
	game.item_charges -= 1
	GameState.add_stat("battle_items_used")
	you.say(BattleGame.pick(_text().get("use", []), ""))
	match GameState.item_id:
		"gun":
			_bang(game, you)
		"smartphone":
			_flash(game, you)
		"pocket_knife":
			_stab(game, you)
		"bible":
			_preach(game, you)
		"ibuprofen":
			_pills(game, you)
		"sourdough_starter":
			game.throw_shot(you, "bun", 0)
		_:
			_shout(game, you)


## The nearest one in your line goes down hard. Everyone else ducks.
static func _bang(game: BattleGame, you: BattleFighter) -> void:
	Gun.fire(game)
	game.shake(10.0)
	var shot: BattleFighter = null
	for f: BattleFighter in _band(game):
		var dx: float = (f.pos.x - you.pos.x) * you.facing
		if dx > 0.0 and absf(f.pos.y - you.pos.y) <= BattleGame.DEPTH_HIT * 1.5 and (shot == null or dx < (shot.pos.x - you.pos.x) * you.facing):
			shot = f
	if shot != null:
		game.hit(you, shot, GUN_DAMAGE, true, true)
	for f: BattleFighter in _band(game):
		if f != shot and f.is_up() and f.pos.distance_to(you.pos) < COWER_PX:
			_stun(f, 1.0)


## A photo with the flash on. Everyone in front is blind for a moment.
static func _flash(game: BattleGame, you: BattleFighter) -> void:
	Sfx.play_ui(game, Sfx.CHIME, -2.0, 1.5)
	game.flash_screen()
	for f: BattleFighter in _band(game):
		var dx: float = (f.pos.x - you.pos.x) * you.facing
		if dx > -10.0 and dx < FLASH_PX and absf(f.pos.y - you.pos.y) < FLASH_DEPTH:
			_stun(f, STUN_SECONDS)


static func _stab(game: BattleGame, you: BattleFighter) -> void:
	Sfx.play_ui(game, Sfx.SLASH, -4.0)
	for f: BattleFighter in _band(game):
		var dx: float = (f.pos.x - you.pos.x) * you.facing
		if dx > -4.0 and dx < KNIFE_REACH and absf(f.pos.y - you.pos.y) <= BattleGame.DEPTH_HIT:
			game.hit(you, f, KNIFE_DAMAGE, false, true)
			return


## You read aloud. The nearest one (not a boss) changes sides. The rest listen.
static func _preach(game: BattleGame, you: BattleFighter) -> void:
	Sfx.play_ui(game, Sfx.CHIME, -4.0, 0.8)
	var turncoat: BattleFighter = null
	for f: BattleFighter in _band(game):
		if f.is_boss or f.pos.distance_to(you.pos) > PREACH_PX:
			continue
		if turncoat == null or f.pos.distance_to(you.pos) < turncoat.pos.distance_to(you.pos):
			turncoat = f
	for f: BattleFighter in _band(game):
		if f != turncoat and f.pos.distance_to(you.pos) < PREACH_PX:
			_stun(f, LISTEN_SECONDS)
	if turncoat != null:
		turncoat.team = BattleFighter.Team.US
		turncoat.has_token = false
		turncoat.target = null
		turncoat.tint = CONVERT_TINT
		turncoat.set_state(BattleFighter.State.CHEER, 0.8)
		turncoat.say(BattleGame.pick(_text().get("converted", []), ""))
		GameState.add_stat("battle_converts")


static func _pills(game: BattleGame, you: BattleFighter) -> void:
	Sfx.play_ui(game, Sfx.RATTLE, -4.0)
	you.hp = mini(you.hp + HEAL_YOU, you.max_hp)
	game.pop(you.pos + Vector2(0, -66), "+%d" % HEAL_YOU, BattleGame.GREEN)
	for f: BattleFighter in game.fighters:
		if f.team != BattleFighter.Team.US or f.is_player or f.pos.distance_to(you.pos) > HEAL_PX:
			continue
		if not f.is_up():
			f.set_state(BattleFighter.State.IDLE)
			f.out_time = 0.0
		f.hp = mini(maxi(f.hp, 0) + HEAL_FRIENDS, f.max_hp)
		game.pop(f.pos + Vector2(0, -60), "+%d" % HEAL_FRIENDS, BattleGame.GREEN)


static func _shout(game: BattleGame, you: BattleFighter) -> void:
	game.shake(4.0)
	for f: BattleFighter in _band(game):
		if f.pos.distance_to(you.pos) < SHOUT_PX:
			_stun(f, 1.0)


## A thrown bun or a slinger's stone reached someone.
static func shot_landed(game: BattleGame, shot: Dictionary, victim: BattleFighter) -> void:
	var owner: BattleFighter = shot["owner"]
	if str(shot["kind"]) == "bun":
		_stun(victim, EAT_SECONDS)
		victim.eating = true
		victim.say(BattleGame.pick(_text().get("eaten", []), ""))
		Sfx.play_ui(game, Sfx.POP, -6.0, 0.8)
		return
	if str(shot["kind"]) == "pot":
		game.fx.crumbs(victim.pos + Vector2(0, -40), Color("#9A6A24"))
		Sfx.play_ui(game, Sfx.SPLAT, -4.0, 1.3)
		game.hit(owner, victim, int(shot["damage"]), false, true)
		_stun(victim, 1.0)
		return
	game.hit(owner, victim, int(shot["damage"]), false)


static func _stun(f: BattleFighter, seconds: float) -> void:
	if not f.is_up():
		return
	f.has_token = false
	f.set_state(BattleFighter.State.OPEN, seconds)


static func _band(game: BattleGame) -> Array[BattleFighter]:
	var band: Array[BattleFighter] = []
	for f: BattleFighter in game.fighters:
		if f.team == BattleFighter.Team.THEM and f.is_up():
			band.append(f)
	return band
