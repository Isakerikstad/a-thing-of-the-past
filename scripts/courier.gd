# res://scripts/courier.gd
class_name Courier
extends RefCounted
## Celer's parcel runs. Take a parcel on Onion Street, get it to someone
## across Rome before the clock runs out. The guide arrow shows the way, a
## clock counts down at the top of the screen (only while you walk: talks
## and games stop it). On time: a tip that grows with the seconds left and
## your run of on-time parcels. Late: one as. Then Celer has another.
## QuestLog owns one (QuestLog.courier); Buffs ticks it. Text: hustles.json
## "fun" -> "courier".

signal changed

const BASE_PAY: int = 6
## One more as for every this many seconds left.
const SECONDS_PER_AS: float = 5.0
const STREAK_PAY: int = 2
const MAX_STREAK_PAY: int = 10
const LATE_PAY: int = 1

var target: String = ""
var what: String = ""
var left: float = 0.0
var late: bool = false
var streak: int = 0
var _last_target: String = ""


func reset() -> void:
	target = ""
	what = ""
	left = 0.0
	late = false
	streak = 0
	_last_target = ""


func is_running() -> bool:
	return not target.is_empty()


## A new parcel, for someone else than last time.
func start() -> void:
	var jobs: Array = text().get("jobs", []) as Array
	var open: Array = jobs.filter(func(job: Variant) -> bool: return job is Dictionary and str(job.get("npc", "")) != _last_target)
	if open.is_empty():
		return
	var job: Dictionary = open.pick_random()
	target = str(job.get("npc", ""))
	what = str(job.get("what", ""))
	left = float(job.get("seconds", 60))
	late = false
	Events.toast_requested.emit(str(text().get("start", "%s %s %d")) % [what, DataStore.get_speaker_name(target), ceili(left)], MinigamePanel.TEAL)
	changed.emit()


## Called every frame you can walk.
func tick(delta: float) -> void:
	if not is_running() or late:
		return
	left -= delta
	if left <= 0.0:
		late = true
		left = 0.0
		Sfx.play_ui(Engine.get_main_loop().root, Sfx.SPLAT, -8.0)
		Events.toast_requested.emit(str(text().get("late_toast", "")), MinigamePanel.RED)


## The person you carry it to takes it, and you are paid. [] for anyone else.
func lines_for(npc_id: String) -> Array:
	if not is_running() or npc_id != target:
		return []
	var lines: Array = [{"speaker": npc_id, "mood": "neutral", "text": str((text().get("deliver", ["..."]) as Array).pick_random())}]
	lines.append({"speaker": "narrator", "mood": "neutral", "text": _pay()})
	lines.append_array(text().get("pay_lines", []) as Array)
	_last_target = target
	target = ""
	changed.emit()
	return lines


func _pay() -> String:
	if late:
		streak = 0
		QuestLog.add_asses(LATE_PAY)
		return str(text().get("paid_late", ""))
	streak += 1
	GameState.add_stat("parcels_on_time")
	var tip: int = BASE_PAY + floori(left / SECONDS_PER_AS) + mini((streak - 1) * STREAK_PAY, MAX_STREAK_PAY)
	var paid: int = Hustles.pay_win(tip)
	if streak > 1:
		Events.toast_requested.emit(str(text().get("streak", "%d")) % streak, MinigamePanel.GOLD)
	return str(text().get("paid_on_time", "%d %d")) % [ceili(left), paid]


## The HUD's objective line, or "".
func objective() -> String:
	return str(text().get("objective", "%s")) % DataStore.get_speaker_name(target) if is_running() else ""


## Where the guide arrow points, or {}.
func guide_target() -> Dictionary:
	return {"talk": target, "text": objective()} if is_running() else {}


## The clock at the top of the screen, or "".
func clock_text() -> String:
	if not is_running():
		return ""
	var who: String = DataStore.get_speaker_name(target)
	if late:
		return str(text().get("hud_late", "%s")) % who
	return str(text().get("hud", "%s %d")) % [who, ceili(left)]


static func text() -> Dictionary:
	return DataStore.get_fun("courier")
