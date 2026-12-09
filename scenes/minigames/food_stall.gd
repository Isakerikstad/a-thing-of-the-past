# res://scenes/minigames/food_stall.gd
class_name FoodStall
extends HustlePanel
## Porcia's hot food on Onion Street. Each dish works on you for a while
## (scripts/buffs.gd): dormouse legs run faster, garum bread keeps thieves
## off, the lucky cake pays your next hustle win half again. Up/Down picks,
## E buys and eats, Left walks off. Text: hustles.json "fun" -> "food".

var _pick: int = 0
var _note: String = ""


func _init() -> void:
	super()
	has_stake = false


func play_input(event: InputEvent) -> void:
	var menu: Array = _menu()
	if event.is_action_pressed("move_up"):
		_pick = posmod(_pick - 1, menu.size())
	elif event.is_action_pressed("move_down"):
		_pick = posmod(_pick + 1, menu.size())
	elif event.is_action_pressed("interact"):
		_buy(menu[_pick])
	elif event.is_action_pressed("move_left"):
		_leave(DataStore.get_fun("food").get("bye", []) as Array)
	else:
		return
	get_viewport().set_input_as_handled()
	Sfx.play_ui(self, Sfx.TICK, -10.0)


func _buy(dish: Dictionary) -> void:
	var id: String = str(dish.get("id", ""))
	var cost: int = int(dish.get("cost", 0))
	if QuestLog.purse_asses < cost:
		_note = text_of("food", "broke")
		return
	QuestLog.add_asses(-cost)
	GameState.start_buff(id, float(dish.get("seconds", 0)))
	GameState.add_stat("food_eaten")
	Sfx.play_ui(self, Sfx.POP, -4.0)
	var buffs: Dictionary = DataStore.get_fun("buffs")
	var toast: String = str(buffs.get("start_lucky", "")) if id == "lucky" else str(buffs.get("start", "%s %d")) % [Buffs.name_of(id), int(dish.get("seconds", 0))]
	Events.toast_requested.emit(toast, GREEN)
	_leave([{"speaker": "narrator", "mood": "neutral", "text": str(dish.get("eat", ""))}])


func _leave(lines: Array) -> void:
	end_game(lines)
	set_process_unhandled_input(false)
	finished.emit(lines)


func _menu() -> Array:
	return DataStore.get_fun("food").get("menu", []) as Array


func _draw() -> void:
	draw_box()
	write_centred(320.0, 60.0, text_of("food", "title"), 15, GOLD)
	var menu: Array = _menu()
	for i: int in menu.size():
		var dish: Dictionary = menu[i]
		var y: float = 100.0 + i * 52.0
		if i == _pick:
			draw_rect(Rect2(96.0, y - 16.0, 448.0, 46.0), Color(GOLD, 0.14))
		var id: String = str(dish.get("id", ""))
		var name_text: String = str(dish.get("name", ""))
		if GameState.has_buff(id):
			name_text += "  " + text_of("food", "active")
		write(Vector2(108.0, y), name_text, 13, CREAM if i == _pick else CREAM_DIM)
		write(Vector2(450.0, y), text_of("food", "cost") % int(dish.get("cost", 0)), 12, GOLD)
		write(Vector2(108.0, y + 18.0), str(dish.get("does", "")), 10, TEAL)
	write(Vector2(108.0, 262.0), DataStore.get_ui_text("purse") % QuestLog.purse_asses, 11, GOLD)
	if not _note.is_empty():
		write(Vector2(300.0, 262.0), _note, 11, RED)
	write_centred(320.0, 286.0, text_of("food", "help"), 11, CREAM_DIM)
