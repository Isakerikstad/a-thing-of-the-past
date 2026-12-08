# res://scenes/minigames/journal.gd
class_name Journal
extends MinigamePanel
## Your journal (J or Tab): what to do now, who you know and how they feel
## about you, what you have found in Rome, your feats and your rank.

const PEOPLE_PER_COLUMN: int = 6
const LINE_PX: float = 14.0
## The last feat row's baseline stays above this.
const FEATS_BOTTOM: float = 330.0


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	var close_key: bool = key != null and key.pressed and not key.echo and key.keycode in [KEY_J, KEY_TAB]
	if close_key or event.is_action_pressed("pause") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		Sfx.play_ui(self, Sfx.TICK, -8.0, 0.8)
		finished.emit([])


func _draw() -> void:
	draw_box(Rect2(30.0, 20.0, 580.0, 318.0))
	var text: Dictionary = DataStore.get_fun("journal")
	write(Vector2(48.0, 46.0), str(text.get("title", "")), 16, GOLD)
	write(Vector2(48.0, 64.0), str(text.get("rank", "%s")) % JournalBook.rank_name(), 11, TEAL)
	var objective: String = QuestLog.objective()
	write(Vector2(48.0, 90.0), str(text.get("doing", "")), 12, GOLD)
	write(Vector2(48.0, 106.0), objective if not objective.is_empty() else str(text.get("nothing", "")), 11, CREAM, 260.0)
	_draw_people(Vector2(330.0, 90.0), text)
	_draw_found(Vector2(48.0, 216.0), text)
	_draw_feats(Vector2(330.0, 216.0), text)
	write(Vector2(48.0, 328.0), str(text.get("help", "")), 10, CREAM_DIM)


func _draw_people(at: Vector2, text: Dictionary) -> void:
	write(at, str(text.get("people", "")), 12, GOLD)
	var met: Array = (GameState.seen.get("people", {}) as Dictionary).keys()
	if met.is_empty():
		write(at + Vector2(0.0, 16.0), str(text.get("nobody", "")), 11, CREAM_DIM)
		return
	for i: int in mini(met.size(), PEOPLE_PER_COLUMN * 2):
		var npc_id: String = str(met[i])
		var column: float = 0.0 if i < PEOPLE_PER_COLUMN else 136.0
		var row: float = 16.0 + (i % PEOPLE_PER_COLUMN) * LINE_PX
		var trust: int = GameState.get_trust(npc_id)
		write(at + Vector2(column, row), DataStore.get_speaker_name(npc_id), 11, CREAM)
		for pip: int in GameState.TRUST_MAX:
			var colour: Color = GOLD if pip < trust else Color(CREAM_DIM, 0.3)
			draw_rect(Rect2(at + Vector2(column + 82.0 + pip * 7.0, row - 7.0), Vector2(5.0, 5.0)), colour)


func _draw_found(at: Vector2, text: Dictionary) -> void:
	write(at, str(text.get("found", "")), 12, GOLD)
	var kinds: Array[String] = ["read", "places", "people"]
	for i: int in kinds.size():
		write(at + Vector2(0.0, 16.0 + i * LINE_PX), JournalBook.count_line(kinds[i]), 11, CREAM)


func _draw_feats(at: Vector2, text: Dictionary) -> void:
	write(at, str(text.get("feats", "")), 12, GOLD)
	var lines: Array[String] = [
		str(text.get("pots", "")) % [GameState.get_stat("pots_dodged"), GameState.get_stat("pots_hit")],
		str(text.get("tali", "")) % [GameState.get_stat("tali_won"), GameState.get_stat("tali_lost")],
		str(text.get("clap", "")) % GameState.get_stat("clap_best"),
		str(text.get("thieves", "")) % [GameState.get_stat("thieves_caught"), GameState.get_stat("thieves_met")],
		str(text.get("nights", "")) % GameState.get_stat("nights"),
		DataStore.robbery_text("robber", "stats") % [GameState.get_stat("robbers_beaten"), GameState.get_stat("robbers_lost")],
		DataStore.robbery_text("hospital", "stats") % GameState.get_stat("hospital_nights"),
		str(DataStore.get_justice("brawl").get("journal", "%d %d %d")) % [
			GameState.get_stat("brawls_won"), GameState.get_stat("brawls_lost"), GameState.get_stat("arrests")],
	]
	if GameState.item_id == Gun.ITEM_ID:
		lines.append(str(text.get("bullets", "%d / %d")) % [Gun.bullets_left(), Gun.MAGAZINE])
	if QuestLog.politics.is_started():
		lines.append(QuestLog.politics.journal_line())
	var talked_round: int = GameState.get_stat("sway_won") + GameState.get_stat("sway_lost")
	if talked_round + GameState.get_stat("lamps_sold") + GameState.get_stat("carts_best") + GameState.get_stat("graffiti_done") > 0:
		lines.append(str(text.get("talks", "%d %d %d %d %d")) % [GameState.get_stat("sway_won"), talked_round,
			GameState.get_stat("lamps_sold"), GameState.get_stat("carts_best"), GameState.get_stat("graffiti_done")])
	if GameState.get_stat("buns_sold") > 0:
		lines.append(str(text.get("buns", "%d")) % GameState.get_stat("buns_sold"))
	# Many feats: squeeze the rows so they stay inside the book.
	var row_px: float = minf(LINE_PX, (FEATS_BOTTOM - at.y - 16.0) / maxf(lines.size() - 1, 1.0))
	for i: int in lines.size():
		write(at + Vector2(0.0, 16.0 + i * row_px), lines[i], 10 if row_px < LINE_PX else 11, CREAM)
