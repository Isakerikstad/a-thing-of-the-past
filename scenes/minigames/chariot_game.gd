# res://scenes/minigames/chariot_game.gd
class_name ChariotGame
extends HustlePanel
## Pompo's chariot race in the Circus: you drive the Reds against the Greens,
## Blues and Whites. Three laps. Up/Down changes lane, holding E whips the
## horses (faster, but they tire; worn out, they sulk and slow right down).
## Dung and broken wheels lie on the sand: hit one and you nearly stop. Run
## into the back of a chariot and you are stuck behind it. Pays by place.
## Text: hustles.json "fun" -> "chariot". Numbers: bible part 3 HUSTLES.

const LAPS: int = 3
const LAP_PX: float = 2000.0
const LANES: int = 4
const TRACK: Rect2 = Rect2(82.0, 92.0, 476.0, 152.0)
const LANE_PX: float = 38.0
const YOU_X: float = 190.0                  # your chariot's place on screen
const CHARIOT_PX: float = 46.0
const CRUISE: float = 165.0
const WHIP_SPEED: float = 245.0
const TIRED_SPEED: float = 95.0
const ACCEL: float = 140.0
const STAMINA_DRAIN: float = 0.38           # per second of whipping
const STAMINA_BACK: float = 0.22
const TIRED_SECONDS: float = 1.6
const LANE_SPEED: float = 150.0             # px/s sideways
const CRASH_KEEP: float = 0.4               # speed kept after dung
const COUNTDOWN: float = 3.0
const RIVAL_SPEEDS: Array[float] = [196.0, 188.0, 180.0]
const RUBBER: float = 0.06                  # rivals ease off when far ahead
const LANE_SWITCH: Vector2 = Vector2(1.5, 3.5)   # rivals swerve this often
const OBSTACLE_GAP: Vector2 = Vector2(190.0, 330.0)
const FIRST_PRIZE: int = 8
const SECOND_PRIZE: int = 2
const TEAM_COLORS: Array[Color] = [Color("#A32E2B"), Color("#6B7338"), Color("#3C7391"), Color("#F4E9D0")]
const SAND: Color = Color("#CFAE7E")
const DUNG: Color = Color("#5A3A2E")

var _racers: Array = []      # [{"dist", "speed", "y", "lane", "team", "done"}]; 0 is you
var _obstacles: Array = []   # [{"dist", "lane", "kind"}]
var _stamina: float = 1.0
var _tired: float = 0.0
var _count: float = COUNTDOWN
var _place: int = 4
var _finish_place: int = 0
var _say_text: String = ""
var _say_left: float = 0.0
var _say_color: Color = CREAM
var _dust: Array = []        # [{"pos", "life"}]


func play_started() -> void:
	for team: int in 4:
		var lane: int = [1, 0, 2, 3][team]
		_racers.append({"dist": 0.0, "speed": 0.0, "y": _lane_y(lane), "lane": lane, "team": team, "done": 0.0})
	var at: float = 420.0
	while at < LAPS * LAP_PX - 120.0:
		var lane: int = randi() % LANES
		_obstacles.append({"dist": at, "lane": lane, "kind": "dung" if randf() < 0.7 else "wheel"})
		if randf() < 0.25:
			_obstacles.append({"dist": at + 20.0, "lane": (lane + 2) % LANES, "kind": "dung"})
		at += randf_range(OBSTACLE_GAP.x, OBSTACLE_GAP.y)
	_place = _place_of(_you())


func play_input(event: InputEvent) -> void:
	var you: Dictionary = _you()
	if event.is_action_pressed("move_up"):
		you["lane"] = maxi(int(you["lane"]) - 1, 0)
	elif event.is_action_pressed("move_down"):
		you["lane"] = mini(int(you["lane"]) + 1, LANES - 1)
	else:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	super(delta)
	if phase != Phase.PLAY:
		return
	_say_left = maxf(_say_left - delta, 0.0)
	_age_dust(delta)
	if _count > 0.0:
		var before: int = ceili(_count)
		_count -= delta
		if ceili(_count) != before:
			Sfx.play_ui(self, Sfx.WHISTLE if _count <= 0.0 else Sfx.TICK, -6.0)
		return
	_drive_you(delta)
	for i: int in range(1, _racers.size()):
		_drive_rival(_racers[i], delta)
	for racer: Dictionary in _racers:
		_move(racer, delta)
	_check_place()


func _you() -> Dictionary:
	return _racers[0] if not _racers.is_empty() else {}


func _drive_you(delta: float) -> void:
	var you: Dictionary = _you()
	var whip: bool = Input.is_action_pressed("interact") and _tired <= 0.0 and float(you["done"]) == 0.0
	var target: float = CRUISE
	if _tired > 0.0:
		_tired -= delta
		target = TIRED_SPEED
	elif whip:
		target = WHIP_SPEED
		_stamina -= STAMINA_DRAIN * delta
		if randf() < delta * 30.0:
			_dust.append({"pos": Vector2(YOU_X - CHARIOT_PX, float(you["y"]) + randf_range(-4.0, 8.0)), "life": 0.5})
		if _stamina <= 0.0:
			_stamina = 0.0
			_tired = TIRED_SECONDS
			_say(one_of("chariot", "tired"), RED)
			Sfx.play_ui(self, Sfx.FART, -4.0)
	else:
		_stamina = minf(_stamina + STAMINA_BACK * delta, 1.0)
	you["speed"] = move_toward(float(you["speed"]), target, ACCEL * delta)


## Rivals keep their pace (with a surge now and then), dodge dung ahead,
## and ease off when far in front of you, so the race stays close.
func _drive_rival(racer: Dictionary, delta: float) -> void:
	var team: int = int(racer["team"])
	var target: float = RIVAL_SPEEDS[team - 1] * (1.0 + 0.08 * sin(Time.get_ticks_msec() / 900.0 + team * 2.0))
	var ahead: float = float(racer["dist"]) - float(_you()["dist"])
	if ahead > 160.0:
		target *= 1.0 - RUBBER
	elif ahead < -220.0:
		target *= 1.0 + RUBBER
	racer["speed"] = move_toward(float(racer["speed"]), target, ACCEL * delta)
	var lane: int = int(racer["lane"])
	racer["switch"] = float(racer.get("switch", randf_range(1.0, 3.0))) - delta
	if _blocked(float(racer["dist"]), lane, 110.0) or float(racer["switch"]) <= 0.0:
		racer["switch"] = randf_range(LANE_SWITCH.x, LANE_SWITCH.y)
		var sides: Array[int] = [lane - 1, lane + 1]
		sides.shuffle()
		for other: int in sides:
			if other >= 0 and other < LANES and not _blocked(float(racer["dist"]), other, 110.0):
				racer["lane"] = other
				break


func _blocked(dist: float, lane: int, look: float) -> bool:
	for obstacle: Dictionary in _obstacles:
		var gap: float = float(obstacle["dist"]) - dist
		if int(obstacle["lane"]) == lane and gap > 0.0 and gap < look:
			return true
	return false


func _move(racer: Dictionary, delta: float) -> void:
	racer["y"] = move_toward(float(racer["y"]), _lane_y(int(racer["lane"])), LANE_SPEED * delta)
	_stuck_behind(racer)
	racer["dist"] = float(racer["dist"]) + float(racer["speed"]) * delta
	_hit_obstacles(racer)
	if float(racer["done"]) == 0.0 and float(racer["dist"]) >= LAPS * LAP_PX:
		racer["done"] = Time.get_ticks_msec()
		if is_same(racer, _you()):
			_finish()


## Nose to tail in the same lane: you can't drive through him.
func _stuck_behind(racer: Dictionary) -> void:
	for other: Dictionary in _racers:
		if is_same(other, racer) or absf(float(other["y"]) - float(racer["y"])) > LANE_PX * 0.6:
			continue
		var gap: float = float(other["dist"]) - float(racer["dist"])
		if gap > 0.0 and gap < CHARIOT_PX and float(racer["speed"]) > float(other["speed"]):
			racer["speed"] = float(other["speed"]) - 10.0
			if is_same(racer, _you()) and _say_left <= 0.0:
				_say(one_of("chariot", "bump"), CREAM)
				Sfx.play_ui(self, Sfx.PUNCH, -10.0)


func _hit_obstacles(racer: Dictionary) -> void:
	for obstacle: Dictionary in _obstacles.duplicate():
		var gap: float = float(obstacle["dist"]) - float(racer["dist"])
		if gap > -6.0 or gap < -CHARIOT_PX * 0.5:
			continue
		if absf(_lane_y(int(obstacle["lane"])) - float(racer["y"])) > LANE_PX * 0.55:
			continue
		_obstacles.erase(obstacle)
		racer["speed"] = float(racer["speed"]) * CRASH_KEEP
		if is_same(racer, _you()):
			Events.shake_requested.emit(5.0)
			Sfx.play_ui(self, Sfx.SPLAT, -4.0)
			_say(one_of("chariot", "crash"), RED)


func _check_place() -> void:
	var place: int = _place_of(_you())
	if place < _place and _place <= 4 and float(_you()["done"]) == 0.0:
		_say(one_of("chariot", "pass"), GREEN)
		Sfx.play_ui(self, Sfx.CHEER, -10.0)
	_place = place


func _place_of(racer: Dictionary) -> int:
	var place: int = 1
	for other: Dictionary in _racers:
		if is_same(other, racer):
			continue
		var done: float = float(other["done"])
		var mine: float = float(racer["done"])
		if done > 0.0 and (mine == 0.0 or done < mine):
			place += 1
		elif done == 0.0 and mine == 0.0 and float(other["dist"]) > float(racer["dist"]):
			place += 1
	return place


func _finish() -> void:
	_finish_place = _place_of(_you())
	var won: int = 0
	match _finish_place:
		1:
			won = stake * 3 + FIRST_PRIZE
			GameState.add_stat("races_won")
		2:
			won = stake + SECOND_PRIZE
	var paid: int = Hustles.pay_win(won)
	Sfx.play_ui(self, Sfx.CHEER if _finish_place <= 2 else Sfx.SPLAT, -4.0)
	var places: Array = DataStore.get_fun("chariot").get("places", []) as Array
	var lines: Array = result_lines("chariot", str(_finish_place))
	lines.append({"speaker": "narrator", "mood": "neutral", "text": text_of("chariot", "paid") % [str(places[_finish_place - 1]), stake, paid]})
	end_game(lines)


func _say(text: String, color: Color) -> void:
	_say_text = text
	_say_color = color
	_say_left = 1.2


func _age_dust(delta: float) -> void:
	for puff: Dictionary in _dust.duplicate():
		puff["life"] = float(puff["life"]) - delta
		puff["pos"] = (puff["pos"] as Vector2) + Vector2(-90.0 * delta, -10.0 * delta)
		if float(puff["life"]) <= 0.0:
			_dust.erase(puff)


static func _lane_y(lane: int) -> float:
	return TRACK.position.y + 18.0 + lane * LANE_PX


func _draw() -> void:
	draw_box()
	if phase == Phase.STAKE:
		draw_stake_screen(text_of("chariot", "title"))
		return
	var you_dist: float = float(_you().get("dist", 0.0))
	_draw_track(you_dist)
	for obstacle: Dictionary in _obstacles:
		_draw_obstacle(obstacle, you_dist)
	for racer: Dictionary in _racers:
		_draw_chariot(racer, you_dist)
	for puff: Dictionary in _dust:
		draw_circle(puff["pos"], 2.0 + (0.5 - float(puff["life"])) * 6.0, Color(SAND.lightened(0.2), float(puff["life"])))
	_draw_top()
	_draw_bottom()


## Crowd above (it scrolls slower), sand with lane lines, lap posts.
func _draw_track(you_dist: float) -> void:
	var stand: Rect2 = Rect2(TRACK.position.x, TRACK.position.y - 22.0, TRACK.size.x, 20.0)
	draw_rect(stand, Color("#3A2430"))
	for i: int in 40:
		var x: float = stand.position.x + fposmod(i * 23.0 - you_dist * 0.3, stand.size.x)
		var bob: float = sin(Time.get_ticks_msec() / 120.0 + i) * (2.0 if _say_left > 0.0 else 0.5)
		draw_circle(Vector2(x, stand.position.y + 8.0 + bob + (i % 3) * 3.0), 3.0, TEAM_COLORS[i % 4].darkened(0.3))
	draw_rect(TRACK, SAND)
	for i: int in 60:  # pebbles and ruts rush past: you feel the speed
		var px: float = TRACK.position.x + fposmod(i * 53.0 - you_dist, TRACK.size.x)
		var py: float = TRACK.position.y + 4.0 + fposmod(i * 29.0, TRACK.size.y - 8.0)
		draw_rect(Rect2(px, py, 2.0 + (i % 3) * 2.0, 1.0), SAND.darkened(0.12 + (i % 2) * 0.08))
	for lane: int in range(1, LANES):
		var y: float = TRACK.position.y + lane * LANE_PX
		for x: int in range(0, int(TRACK.size.x), 30):
			var sx: float = TRACK.position.x + fposmod(x - you_dist, TRACK.size.x)
			draw_line(Vector2(sx, y), Vector2(minf(sx + 12.0, TRACK.end.x), y), Color(1.0, 1.0, 1.0, 0.18), 1.0)
	for lap: int in range(1, LAPS + 1):
		var sx: float = YOU_X + lap * LAP_PX - you_dist
		if sx > TRACK.position.x and sx < TRACK.end.x:
			draw_rect(Rect2(sx - 2.0, TRACK.position.y, 4.0, TRACK.size.y), GOLD if lap < LAPS else CREAM)


func _draw_obstacle(obstacle: Dictionary, you_dist: float) -> void:
	var at: Vector2 = Vector2(YOU_X + float(obstacle["dist"]) - you_dist, _lane_y(int(obstacle["lane"])) + 6.0)
	if at.x < TRACK.position.x or at.x > TRACK.end.x:
		return
	if str(obstacle["kind"]) == "dung":
		draw_circle(at, 6.0, DUNG)
		draw_circle(at + Vector2(-2.0, -4.0), 3.5, DUNG.lightened(0.15))
	else:
		draw_arc(at, 7.0, 0.0, TAU, 12, Color("#5A3A28"), 2.0)
		draw_line(at + Vector2(-7.0, 0.0), at + Vector2(7.0, 0.0), Color("#5A3A28"), 2.0)


## Two horses in front, the car behind, the driver in team colours.
func _draw_chariot(racer: Dictionary, you_dist: float) -> void:
	var x: float = YOU_X + float(racer["dist"]) - you_dist
	if x - 38.0 < TRACK.position.x or x > TRACK.end.x:
		return
	var y: float = float(racer["y"])
	var team: Color = TEAM_COLORS[int(racer["team"])]
	var gallop: float = sin(Time.get_ticks_msec() / 60.0 + float(racer["team"])) * 2.0
	for h: int in 2:
		var hx: float = x - 18.0 + h * 2.0
		var hy: float = y - 6.0 + h * 7.0
		draw_rect(Rect2(hx, hy + gallop * 0.5, 16.0, 6.0), Color("#7A4A32").darkened(h * 0.2))
		draw_rect(Rect2(hx + 14.0, hy - 3.0 + gallop * 0.5, 5.0, 5.0), Color("#7A4A32").darkened(h * 0.2))
		draw_line(Vector2(hx + 3.0, hy + 6.0), Vector2(hx + 2.0 + gallop, hy + 11.0), Color("#3A2430"), 1.0)
		draw_line(Vector2(hx + 12.0, hy + 6.0), Vector2(hx + 13.0 - gallop, hy + 11.0), Color("#3A2430"), 1.0)
	draw_rect(Rect2(x - 36.0, y - 6.0, 14.0, 13.0), team)
	draw_circle(Vector2(x - 30.0, y + 8.0), 5.0, Color("#3A2430"))
	draw_circle(Vector2(x - 29.0, y - 10.0), 3.5, Color("#D9A173"))
	if is_same(racer, _you()):
		draw_colored_polygon(PackedVector2Array([Vector2(x - 30.0, y - 22.0), Vector2(x - 26.0, y - 22.0), Vector2(x - 28.0, y - 17.0)]), GOLD)


func _draw_top() -> void:
	var you: Dictionary = _you()
	var lap: int = mini(int(float(you["dist"]) / LAP_PX) + 1, LAPS)
	write(Vector2(90.0, 56.0), text_of("chariot", "title"), 12, GOLD)
	write(Vector2(400.0, 56.0), text_of("chariot", "lap") % [lap, LAPS], 11, CREAM)
	var places: Array = DataStore.get_fun("chariot").get("places", []) as Array
	write(Vector2(486.0, 56.0), text_of("chariot", "place_now") % str(places[clampi(_place, 1, 4) - 1]), 11, GREEN if _place <= 2 else RED)
	if _count > 0.0:
		var counts: Array = DataStore.get_fun("chariot").get("countdown", ["3", "2", "1", "GO!"]) as Array
		write_centred(320.0, 176.0, str(counts[clampi(3 - ceili(_count), 0, 3)]), 28, GOLD)
	elif phase == Phase.OVER:
		draw_rect(TRACK, Color(0.0, 0.0, 0.0, 0.55))
		write_centred(320.0, 160.0, text_of("chariot", "over") % str(places[_finish_place - 1]), 22, GREEN if _finish_place <= 2 else RED)
		write_centred(320.0, 188.0, text_of("chariot", "press"), 11, CREAM_DIM)
	elif _say_left > 0.0:
		write_centred(320.0, TRACK.position.y + 14.0, _say_text, 13, _say_color)


## Speed and horses bars, the race so far as dots on a line, the keys.
func _draw_bottom() -> void:
	var y: float = TRACK.end.y + 10.0
	write(Vector2(90.0, y + 8.0), text_of("chariot", "speed"), 10, CREAM_DIM)
	_bar(Rect2(136.0, y, 90.0, 8.0), float(_you()["speed"]) / WHIP_SPEED, GOLD)
	write(Vector2(240.0, y + 8.0), text_of("chariot", "horses"), 10, CREAM_DIM)
	_bar(Rect2(290.0, y, 90.0, 8.0), _stamina, RED if _tired > 0.0 else GREEN)
	var line: Rect2 = Rect2(394.0, y + 3.0, 156.0, 2.0)
	draw_rect(line, CREAM_DIM)
	for racer: Dictionary in _racers:
		var at: float = clampf(float(racer["dist"]) / (LAPS * LAP_PX), 0.0, 1.0)
		draw_circle(Vector2(line.position.x + at * line.size.x, line.position.y + 1.0), 3.0, TEAM_COLORS[int(racer["team"])])
	write(Vector2(90.0, 286.0), text_of("chariot", "help"), 10, TEAL)


func _bar(rect: Rect2, amount: float, color: Color) -> void:
	draw_rect(rect, Color(0.0, 0.0, 0.0, 0.5))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(amount, 0.0, 1.0), rect.size.y)), color)
	draw_rect(rect, CREAM_DIM, false, 1.0)
