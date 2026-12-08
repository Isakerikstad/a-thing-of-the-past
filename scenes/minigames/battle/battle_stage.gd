# res://scenes/minigames/battle/battle_stage.gd
class_name BattleStage
extends RefCounted
## Paints where a squad battle happens, side-on: a wall at the back, the
## ground you fight on, and people watching. Places: "street", "forum",
## "camp", "road", "arena". All in the bible's Rome palette.

const FLOOR_TOP: float = 200.0
const FLOOR_BOTTOM: float = 334.0
const SKY: Color = Color("#8FBCC4")
const PLASTER: Color = Color("#D98656")
const PLASTER_DARK: Color = Color("#B9573A")
const SHADOW: Color = Color("#3A2430")
const STONE: Color = Color("#868892")
const STONE_DARK: Color = Color("#575A63")
const MARBLE: Color = Color("#F4E9D0")
const MARBLE_DARK: Color = Color("#DCC7A0")
const SAND: Color = Color("#CF9A3B")
const SAND_DARK: Color = Color("#9A6A24")
const GRASS: Color = Color("#6B7338")
const GRASS_DARK: Color = Color("#3B4428")
const DUST: Color = Color("#B89F7E")
const WOOD: Color = Color("#7A4A32")
const LEATHER: Color = Color("#A89F8C")
const RED: Color = Color("#A32E2B")
const HEADS: Array[Color] = [Color("#A86F48"), Color("#D9A173"), Color("#7A4A32")]
const CLOTHES: Array[Color] = [Color("#A3A557"), Color("#A32E2B"), Color("#3C7391"), Color("#EBC873"), Color("#DCC7A0"), Color("#B9573A")]


static func draw(canvas: CanvasItem, place: String, shake: Vector2) -> void:
	canvas.draw_set_transform(shake)
	match place:
		"forum":
			_forum(canvas)
		"camp":
			_camp(canvas)
		"road":
			_road(canvas)
		"arena":
			_arena(canvas)
		_:
			_street(canvas)
	canvas.draw_set_transform(Vector2.ZERO)


static func _street(canvas: CanvasItem) -> void:
	canvas.draw_rect(Rect2(0, 0, 640, FLOOR_TOP), PLASTER)
	for i: int in 6:
		var x: float = 20.0 + i * 108.0
		canvas.draw_rect(Rect2(x, 40, 22, 30), SHADOW)              # windows up top
		canvas.draw_rect(Rect2(x + 50, 40, 22, 30), SHADOW)
		canvas.draw_rect(Rect2(x - 4, 110, 84, 90), PLASTER_DARK)   # shop front
		canvas.draw_rect(Rect2(x + 6, 124, 64, 76), SHADOW)
		canvas.draw_rect(Rect2(x - 8, 104, 92, 8), CLOTHES[i % CLOTHES.size()])  # awning
	_heads_in_windows(canvas)
	_paving(canvas, STONE, STONE_DARK)


static func _heads_in_windows(canvas: CanvasItem) -> void:
	var t: float = Time.get_ticks_msec() / 1000.0
	for i: int in 6:
		if sin(t * 0.7 + i * 2.3) < 0.2:
			continue
		var x: float = 26.0 + i * 108.0 + (50.0 if i % 2 == 0 else 0.0)
		canvas.draw_rect(Rect2(x + 3, 52, 10, 10), HEADS[i % HEADS.size()])
		canvas.draw_rect(Rect2(x + 1, 62, 14, 8), CLOTHES[(i + 2) % CLOTHES.size()])


static func _paving(canvas: CanvasItem, light: Color, dark: Color) -> void:
	canvas.draw_rect(Rect2(0, FLOOR_TOP, 640, 160), light)
	for row: int in 9:
		var y: float = FLOOR_TOP + 4.0 + row * 17.0
		canvas.draw_line(Vector2(0, y), Vector2(640, y), dark, 1.0)
		for col: int in 17:
			var x: float = col * 40.0 + (20.0 if row % 2 == 0 else 0.0)
			canvas.draw_line(Vector2(x, y), Vector2(x, y + 17.0), dark, 1.0)


static func _forum(canvas: CanvasItem) -> void:
	canvas.draw_rect(Rect2(0, 0, 640, FLOOR_TOP), SKY)
	canvas.draw_rect(Rect2(40, 30, 560, 26), MARBLE_DARK)            # temple roof
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(40, 30), Vector2(320, 0), Vector2(600, 30)]), MARBLE)
	for i: int in 10:
		var x: float = 56.0 + i * 56.0
		canvas.draw_rect(Rect2(x, 56, 16, 120), MARBLE)
		canvas.draw_rect(Rect2(x + 11, 56, 5, 120), MARBLE_DARK)
	for step: int in 3:
		canvas.draw_rect(Rect2(20 - step * 10, 176 + step * 8, 600 + step * 20, 8), MARBLE_DARK if step % 2 == 0 else MARBLE)
	_crowd(canvas, 160.0, 26)
	_paving(canvas, MARBLE_DARK, STONE)


static func _camp(canvas: CanvasItem) -> void:
	canvas.draw_rect(Rect2(0, 0, 640, FLOOR_TOP), SKY)
	canvas.draw_rect(Rect2(0, 120, 640, 80), GRASS)
	for i: int in 33:
		var x: float = i * 20.0
		canvas.draw_rect(Rect2(x, 96, 14, 80), WOOD)                 # palisade
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(x, 96), Vector2(x + 7, 86), Vector2(x + 14, 96)]), WOOD)
	for i: int in 5:
		var x: float = 30.0 + i * 128.0
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(x, 196), Vector2(x + 40, 140), Vector2(x + 80, 196)]), LEATHER)
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(x + 32, 196), Vector2(x + 40, 170), Vector2(x + 48, 196)]), SHADOW)
	canvas.draw_rect(Rect2(0, FLOOR_TOP, 640, 160), DUST)
	_specks(canvas, SAND_DARK, 7)


static func _road(canvas: CanvasItem) -> void:
	canvas.draw_rect(Rect2(0, 0, 640, FLOOR_TOP), SKY)
	canvas.draw_rect(Rect2(0, 130, 640, 70), GRASS)
	for i: int in 4:
		var x: float = 40.0 + i * 170.0
		canvas.draw_rect(Rect2(x, 100, 60, 90), MARBLE_DARK)          # tombs by the road
		canvas.draw_rect(Rect2(x - 6, 94, 72, 10), MARBLE)
		canvas.draw_rect(Rect2(x + 110, 60, 8, 130), WOOD)            # umbrella pines
		canvas.draw_circle(Vector2(x + 114, 56), 30.0, GRASS_DARK)
	canvas.draw_rect(Rect2(0, FLOOR_TOP, 640, 160), GRASS)
	canvas.draw_rect(Rect2(0, FLOOR_TOP + 20, 640, 100), STONE)
	_specks(canvas, STONE_DARK, 11)


static func _arena(canvas: CanvasItem) -> void:
	canvas.draw_rect(Rect2(0, 0, 640, FLOOR_TOP), SHADOW)
	for row: int in 4:
		_crowd(canvas, 40.0 + row * 34.0, 30 - row)
	canvas.draw_rect(Rect2(0, 170, 640, 30), MARBLE_DARK)             # the podium wall
	canvas.draw_rect(Rect2(0, 166, 640, 4), RED)
	canvas.draw_rect(Rect2(0, FLOOR_TOP, 640, 160), SAND)
	_specks(canvas, SAND_DARK, 5)


## Heads and shoulders, bobbing.
static func _crowd(canvas: CanvasItem, y: float, count: int) -> void:
	var t: float = Time.get_ticks_msec() / 1000.0
	var gap: float = 640.0 / float(count)
	for i: int in count:
		var x: float = i * gap + fmod(y, gap)
		var bob: float = absf(sin(t * 5.0 + i * 1.7 + y)) * 2.0
		canvas.draw_rect(Rect2(x, y - bob, 14, 10), CLOTHES[(i + int(y)) % CLOTHES.size()])
		canvas.draw_rect(Rect2(x + 3, y - 8 - bob, 8, 8), HEADS[i % HEADS.size()])


## Little marks on the ground, the same every frame.
static func _specks(canvas: CanvasItem, colour: Color, seed_value: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	for i: int in 70:
		var at: Vector2 = Vector2(rng.randf_range(0, 640), rng.randf_range(FLOOR_TOP + 2, 358))
		canvas.draw_rect(Rect2(at, Vector2(3, 2)), colour)
