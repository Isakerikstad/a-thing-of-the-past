# res://scenes/minigames/battle/battle_brain.gd
class_name BattleBrain
extends RefCounted
## Thinks for everyone in a squad battle except you.
##
## The band: only MAX_TOKENS of them may go for you at once (they take a
## "token"). The rest circle at a distance or pick on your friends, so a
## crowd never all swings at you together. Slingers keep their distance.
## Your friends: they go for whoever is about to hit you, else the nearest.
## Everyone walks to the side of their target, lines up, then winds up.

const MAX_TOKENS: int = 2
const ORBIT_PX: float = 74.0
const LINE_UP_PX: float = 7.0
const RANGED_MIN: float = 120.0
const RANGED_MAX: float = 210.0
const RETHINK: Vector2 = Vector2(0.35, 0.8)
const SWING_DELAY: Vector2 = Vector2(0.15, 0.55)
const PROTECT_PX: float = 220.0
const PERSONAL_PX: float = 16.0
const PUSH: float = 40.0
const ARRIVED_PX: float = 3.0


## One frame of thinking and walking for f.
static func update(f: BattleFighter, delta: float, all: Array[BattleFighter], player: BattleFighter) -> void:
	f.think -= delta
	if not f.is_free():
		return
	if f.target == null or not f.target.is_up() or f.think <= -1.0:
		_pick_target(f, all, player)
	if f.target == null:
		f.set_state(BattleFighter.State.IDLE)
		return
	var goal: Vector2 = _goal(f)
	_walk(f, goal, delta)
	_keep_apart(f, all, delta)
	f.facing = 1.0 if f.target.pos.x >= f.pos.x else -1.0
	if f.think <= 0.0 and _in_range(f) and _may_swing(f, player):
		f.set_state(BattleFighter.State.WINDUP, f.windup_time())


static func _pick_target(f: BattleFighter, all: Array[BattleFighter], player: BattleFighter) -> void:
	f.think = randf_range(RETHINK.x, RETHINK.y)
	if f.team == BattleFighter.Team.US:
		f.target = _threat_to(player, all)
		if f.target == null:
			f.target = _nearest(f, all, BattleFighter.Team.THEM)
		return
	if f.has_token or not player.is_up():
		f.target = player if player.is_up() else _nearest(f, all, BattleFighter.Team.US)
		return
	if tokens_taken(all) < MAX_TOKENS and not f.ranged:
		f.has_token = true
		f.target = player
		return
	var friend: BattleFighter = _nearest(f, all, BattleFighter.Team.US, true)
	f.target = friend if friend != null and randf() < 0.6 else player


## The enemy winding up on you, or the nearest one going for you.
static func _threat_to(player: BattleFighter, all: Array[BattleFighter]) -> BattleFighter:
	var best: BattleFighter = null
	var best_d: float = PROTECT_PX
	for other: BattleFighter in all:
		if other.team != BattleFighter.Team.THEM or not other.is_up() or other.target != player:
			continue
		var d: float = other.pos.distance_to(player.pos) - (80.0 if other.state == BattleFighter.State.WINDUP else 0.0)
		if d < best_d:
			best_d = d
			best = other
	return best


static func _nearest(f: BattleFighter, all: Array[BattleFighter], team: BattleFighter.Team, not_player: bool = false) -> BattleFighter:
	var best: BattleFighter = null
	var best_d: float = INF
	for other: BattleFighter in all:
		if other == f or other.team != team or not other.is_up() or (not_player and other.is_player):
			continue
		var d: float = other.pos.distance_squared_to(f.pos)
		if d < best_d:
			best_d = d
			best = other
	return best


static func tokens_taken(all: Array[BattleFighter]) -> int:
	var count: int = 0
	for other: BattleFighter in all:
		if other.has_token and other.is_up():
			count += 1
	return count


## Where f wants to stand: beside its target, or further off.
static func _goal(f: BattleFighter) -> Vector2:
	var side: float = 1.0 if f.pos.x >= f.target.pos.x else -1.0
	var gap: float = f.reach * 0.75
	if f.ranged:
		gap = clampf(absf(f.pos.x - f.target.pos.x), RANGED_MIN, RANGED_MAX)
	elif f.team == BattleFighter.Team.THEM and f.target.is_player and not f.has_token:
		gap = ORBIT_PX
	return f.target.pos + Vector2(side * gap, 0.0)


static func _walk(f: BattleFighter, goal: Vector2, delta: float) -> void:
	var to_goal: Vector2 = goal - f.pos
	if to_goal.length() <= ARRIVED_PX:
		f.set_state(BattleFighter.State.IDLE)
		return
	var step: Vector2 = to_goal.normalized() * f.move_speed() * delta
	step.y *= 0.75
	f.pos += step.limit_length(to_goal.length())
	f.walk_phase += delta * 12.0
	f.set_state(BattleFighter.State.MOVE)


## People on the same side don't stand inside each other.
static func _keep_apart(f: BattleFighter, all: Array[BattleFighter], delta: float) -> void:
	for other: BattleFighter in all:
		if other == f or other.team != f.team or not other.is_up():
			continue
		var away: Vector2 = f.pos - other.pos
		if away.length() < PERSONAL_PX and away.length() > 0.01:
			f.pos += away.normalized() * PUSH * delta


static func _in_range(f: BattleFighter) -> bool:
	var dx: float = absf(f.target.pos.x - f.pos.x)
	var dy: float = absf(f.target.pos.y - f.pos.y)
	if f.ranged:
		return dy <= LINE_UP_PX * 2.0 and dx >= RANGED_MIN * 0.6
	return dy <= LINE_UP_PX and dx <= f.reach


## The band may only swing at you while holding a token.
static func _may_swing(f: BattleFighter, player: BattleFighter) -> bool:
	if f.team == BattleFighter.Team.US or f.ranged:
		return true
	return f.target != player or f.has_token


## After a swing: wait a moment before the next.
static func after_swing(f: BattleFighter) -> void:
	f.think = randf_range(SWING_DELAY.x, SWING_DELAY.y)
	if f.has_token and randf() < 0.5:
		f.has_token = false
		f.think = -1.0
