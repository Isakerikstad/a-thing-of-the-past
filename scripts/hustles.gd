# res://scripts/hustles.gd
class_name Hustles
extends RefCounted
## Street hustlers: people round Rome with a quick game or job you can play
## any time, from the first talk, with no story needed. Talk to one: a line,
## then "play" or "leave". Celer runs parcels instead (scripts/courier.gd).
## Text: data/dialogue/hustles.json "fun" -> "hustles".

## Every win pays this much more while a lucky cake works (scripts/buffs.gd).
const LUCKY_BONUS: float = 0.5


static func is_hustler(npc_id: String) -> bool:
	return DataStore.get_fun("hustles").has(npc_id)


## What a hustler says now: hello and a choice. [] for anyone else.
static func lines_for(npc_id: String) -> Array:
	var hustle: Variant = DataStore.get_fun("hustles").get(npc_id)
	if not hustle is Dictionary:
		return []
	if bool(hustle.get("courier", false)) and QuestLog.courier.is_running():
		return DataStore.get_fun("courier").get("busy", [])
	var hello: Array = hustle.get("hello", []) as Array
	var play: Dictionary = {"text": str(hustle.get("play", "")), "lines": []}
	if bool(hustle.get("courier", false)):
		play["courier"] = true
	else:
		play["game"] = str(hustle.get("game", ""))
		play["lines"] = [_line(npc_id, str(hustle.get("go", "")))]
	var leave: Dictionary = {"text": str(hustle.get("leave", "")), "lines": [_line(npc_id, str(hustle.get("bye", "")))]}
	return [_line(npc_id, str(hello.pick_random()) if not hello.is_empty() else "..."), {"choices": [play, leave]}]


## Money won in a hustle game, plus the lucky cake's half again. Returns the
## total paid (the stake already came out of the purse).
static func pay_win(amount: int) -> int:
	if amount <= 0:
		return 0
	var paid: int = amount
	if GameState.has_buff("lucky"):
		var bonus: int = ceili(amount * LUCKY_BONUS)
		paid += bonus
		GameState.end_buff("lucky")
		Events.toast_requested.emit(str(DataStore.get_fun("buffs").get("used_lucky", "+%d")) % bonus, MinigamePanel.GOLD)
	QuestLog.add_asses(paid)
	return paid


static func _line(speaker: String, text: String) -> Dictionary:
	return {"speaker": speaker, "mood": "neutral", "text": text}
