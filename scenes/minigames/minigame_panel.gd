# res://scenes/minigames/minigame_panel.gd
class_name MinigamePanel
extends Control
## Shared look for the mini-games and the journal: a dark box with a gold
## border over a dimmed street, and helpers to write text into it.
## A game emits finished with the lines to play after it (may be empty).

signal finished(lines_after: Array)

const BOX: Rect2 = Rect2(70.0, 34.0, 500.0, 262.0)
const DIM: Color = Color(0.0, 0.0, 0.0, 0.45)
const BOX_COLOR: Color = Color(0.117647, 0.0784314, 0.0980392, 0.96)
const GOLD: Color = Color("#EBC873")
const BORDER: Color = Color("#CF9A3B")
const CREAM: Color = Color("#F4E9D0")
const CREAM_DIM: Color = Color("#A89F8C")
const TEAL: Color = Color("#8FBCC4")
const RED: Color = Color("#D98656")
const GREEN: Color = Color("#A3A557")

var _font: Font = ThemeDB.fallback_font


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func draw_box(box: Rect2 = BOX) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), DIM)
	draw_rect(box, BOX_COLOR)
	draw_rect(box, BORDER, false, 2.0)


## Left-aligned text with its baseline at pos. Wraps if width > 0.
func write(pos: Vector2, text: String, font_size: int, color: Color, width: float = -1.0) -> void:
	if width > 0.0:
		draw_multiline_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, width, font_size, -1, color)
	else:
		draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## Text centred on x, baseline at y.
func write_centred(x: float, y: float, text: String, font_size: int, color: Color) -> void:
	var width: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(_font, Vector2(x - width / 2.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


static func text_of(section: String, key: String) -> String:
	return str(DataStore.get_fun(section).get(key, ""))
