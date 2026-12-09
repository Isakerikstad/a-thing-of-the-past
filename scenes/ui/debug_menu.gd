# res://scenes/ui/debug_menu.gd
class_name DebugMenu
extends MinigamePanel
## The testing menu (F1, or the key under Esc). Three columns, like a file
## browser: pick a section, then a map, path or story, then a spot or step.
## Items and tweaks apply at once. Everything else closes the menu and
## leaves the choice in "picked" for Main. Words: data/debug.json "ui".

enum Section { PLACE, PATH, STORY, ITEM, TWEAK, GAME }

const COLUMN_X: Array[float] = [22.0, 186.0, 392.0]
const COLUMN_W: Array[float] = [158.0, 200.0, 228.0]
const TOP: float = 58.0
const ROW_PX: float = 12.0
const ROWS: int = 22
const FONT_PX: int = 10

## What Main should do: {"kind": "warp"/"preset"/"story", ...}. Empty: nothing.
var picked: Dictionary = {}
var jump: DebugJump = null
## The section the cursor starts on (F2 opens at GAME).
var start_section: int = 0

var _ui: Dictionary = {}
var _column: int = 0
var _cursor: Array[int] = [0, 0, 0]
var _scroll: Array[int] = [0, 0, 0]
var _note: String = ""


func _ready() -> void:
	_ui = jump.ui()
	_cursor[0] = start_section
	if start_section != 0:
		_column = 1


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed:
		return
	get_viewport().set_input_as_handled()
	match key.keycode:
		KEY_F1, KEY_QUOTELEFT, KEY_ESCAPE:
			finished.emit([])
		KEY_UP, KEY_W:
			_move(-1)
		KEY_DOWN, KEY_S:
			_move(1)
		KEY_PAGEUP:
			_move(-ROWS)
		KEY_PAGEDOWN:
			_move(ROWS)
		KEY_LEFT, KEY_A:
			_column = maxi(_column - 1, 0)
		KEY_RIGHT, KEY_D, KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_pick()


func _move(amount: int) -> void:
	var count: int = _rows(_column).size()
	if count == 0:
		return
	_cursor[_column] = clampi(_cursor[_column] + amount, 0, count - 1)
	for deeper: int in range(_column + 1, 3):
		_cursor[deeper] = 0
		_scroll[deeper] = 0
	Sfx.play_ui(self, Sfx.TICK, -14.0, 1.2)


## Right/E: go one column deeper, or do the thing if this is the last one.
func _pick() -> void:
	if _rows(_column).is_empty():
		return
	if _column < 2 and not _rows(_column + 1).is_empty():
		_column += 1
		return
	var section: Section = _cursor[0] as Section
	var a: int = _cursor[1]
	var b: int = _cursor[2]
	match section:
		Section.PLACE:
			_pick_place(str(jump.maps()[a]), b)
		Section.PATH:
			picked = {"kind": "preset", "preset": jump.presets()[a]}
		Section.STORY:
			picked = {"kind": "story", "story": str(jump.stories()[a]), "step": b}
		Section.ITEM:
			GameState.item_id = str(jump.items()[a])
			_note = str(_ui.get("done", "%s")) % GameState.item_id
		Section.TWEAK:
			_tweak(jump_tweaks()[a])
		Section.GAME:
			picked = {"kind": "game", "game": jump.games()[a]}
	if not picked.is_empty():
		finished.emit([])


func _pick_place(map_id: String, row: int) -> void:
	var spots: Array = jump.spots(map_id)
	if row == 0:
		picked = {"kind": "warp", "map": map_id, "spot": "", "npc": ""}
	elif row <= spots.size():
		picked = {"kind": "warp", "map": map_id, "spot": str(spots[row - 1]), "npc": ""}
	else:
		picked = {"kind": "warp", "map": map_id, "spot": "", "npc": str(jump.people(map_id)[row - 1 - spots.size()])}


func _tweak(tweak: Dictionary) -> void:
	if tweak.has("asses"):
		QuestLog.add_asses(int(tweak["asses"]))
	if tweak.has("trust"):
		for map_id: Variant in jump.maps():
			for npc_id: Variant in jump.people(str(map_id)):
				GameState.trust[str(npc_id)] = int(tweak["trust"])
	if tweak.has("bullets"):
		GameState.stats.erase(Gun.SHOTS_STAT)
	QuestLog.changed.emit(QuestLog.state)
	_note = str(_ui.get("done", "%s")) % str(tweak.get("label", ""))


func jump_tweaks() -> Array:
	return jump.tweaks()


## Cuts a row short with ".." so it stays in its column.
func _fit(text: String, width: float) -> String:
	var cut: String = text
	while cut.length() > 3 and _font.get_string_size(cut, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_PX).x > width:
		cut = cut.left(cut.length() - 3) + ".."
	return cut


## The rows shown in a column, given what is picked to its left.
func _rows(column: int) -> Array[String]:
	var rows: Array[String] = []
	if column == 0:
		for section: Variant in _ui.get("sections", []):
			rows.append(str(section))
		return rows
	var section: Section = _cursor[0] as Section
	if column == 1:
		return _second_rows(section)
	if section == Section.PLACE:
		return _place_rows(str(jump.maps()[_cursor[1]]))
	if section == Section.STORY:
		return jump.story_steps(str(jump.stories()[_cursor[1]]))
	return rows


func _second_rows(section: Section) -> Array[String]:
	var rows: Array[String] = []
	match section:
		Section.PLACE:
			for map_id: Variant in jump.maps():
				rows.append(_place_name(str(map_id)))
		Section.PATH:
			for preset: Variant in jump.presets():
				rows.append(str((preset as Dictionary).get("label", "")))
		Section.STORY:
			for story_id: Variant in jump.stories():
				rows.append("%s  (%s)" % [DataStore.get_story(str(story_id)).get("title", ""), story_id])
		Section.ITEM:
			for item_id: Variant in jump.items():
				rows.append(("> " if str(item_id) == GameState.item_id else "  ") + str(item_id))
		Section.TWEAK:
			for tweak: Variant in jump_tweaks():
				rows.append(str((tweak as Dictionary).get("label", "")))
		Section.GAME:
			for game: Variant in jump.games():
				rows.append(str((game as Dictionary).get("label", "")))
	return rows


func _place_rows(map_id: String) -> Array[String]:
	var rows: Array[String] = [str(_ui.get("start_here", ""))]
	for spot: Variant in jump.spots(map_id):
		rows.append(str(_ui.get("at_spot", "%s")) % spot)
	for npc_id: Variant in jump.people(map_id):
		rows.append(str(_ui.get("next_to", "%s")) % DataStore.get_speaker_name(str(npc_id)))
	return rows


func _place_name(map_id: String) -> String:
	var name: String = DataStore.get_place_name(map_id)
	return "%s  (%s)" % [name if not name.is_empty() else map_id, map_id]


func _draw() -> void:
	draw_box(Rect2(12.0, 10.0, 616.0, 340.0))
	write(Vector2(22.0, 30.0), str(_ui.get("title", "")), 14, GOLD)
	var item_now: String = GameState.item_id if not GameState.item_id.is_empty() else "-"
	write(Vector2(186.0, 30.0), str(_ui.get("item_now", "%s")) % item_now, 10, TEAL)
	write(Vector2(392.0, 30.0), _note, 10, GREEN)
	for column: int in 3:
		_draw_column(column)
	write(Vector2(22.0, 340.0), str(_ui.get("help", "")), 9, CREAM_DIM)


func _draw_column(column: int) -> void:
	var rows: Array[String] = _rows(column)
	if column > _column + 1 or rows.is_empty():
		return
	var cursor: int = _cursor[column]
	_scroll[column] = clampi(_scroll[column], cursor - ROWS + 1, cursor)
	var x: float = COLUMN_X[column]
	for i: int in range(_scroll[column], mini(rows.size(), _scroll[column] + ROWS)):
		var y: float = TOP + (i - _scroll[column]) * ROW_PX
		var chosen: bool = i == cursor
		if chosen:
			var tint: Color = Color(GOLD, 0.25) if column == _column else Color(CREAM_DIM, 0.15)
			draw_rect(Rect2(x - 3.0, y - 9.0, COLUMN_W[column], ROW_PX), tint)
		var colour: Color = (GOLD if column == _column else CREAM) if chosen else CREAM_DIM
		write(Vector2(x, y), _fit(rows[i], COLUMN_W[column] - 6.0), FONT_PX, colour)
	if _scroll[column] > 0:
		write(Vector2(x + COLUMN_W[column] - 14.0, TOP - 12.0), "^", FONT_PX, TEAL)
	if _scroll[column] + ROWS < rows.size():
		write(Vector2(x + COLUMN_W[column] - 14.0, TOP + ROWS * ROW_PX - 4.0), "v", FONT_PX, TEAL)
