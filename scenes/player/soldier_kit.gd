# res://scenes/player/soldier_kit.gd
class_name SoldierKit
extends Node2D
## The army helmet, worn once the quartermaster has signed you up (flag
## army_kit). A child of the player's Sprite, so it bobs and hops with the
## head. The army sandals are drawn by BareFeet.

const KIT_FLAG: String = "army_kit"
const OUTLINE: Color = Color("#1E1419")
const IRON: Color = Color("#868892")
const IRON_LIGHT: Color = Color("#DCC7A0")
const IRON_DARK: Color = Color("#575A63")
const BRASS: Color = Color("#CF9A3B")

var _worn: bool = false


func _process(_delta: float) -> void:
	var worn: bool = GameState.flags.has(KIT_FLAG)
	if worn != _worn:
		_worn = worn
		queue_redraw()


## Over the hair (sprite rows 0-3): an iron bowl, a brass brow band,
## cheek guards and a little knob on top.
func _draw() -> void:
	if not _worn:
		return
	draw_rect(Rect2(-6.0, -26.0, 12.0, 1.0), OUTLINE)
	draw_rect(Rect2(-7.0, -25.0, 14.0, 5.0), OUTLINE)
	draw_rect(Rect2(-6.0, -25.0, 12.0, 4.0), IRON)
	draw_rect(Rect2(-5.0, -25.0, 4.0, 1.0), IRON_LIGHT)
	draw_rect(Rect2(3.0, -24.0, 3.0, 3.0), IRON_DARK)
	draw_rect(Rect2(-7.0, -21.0, 14.0, 1.0), BRASS)
	draw_rect(Rect2(-1.0, -27.0, 2.0, 1.0), BRASS)
	for side: float in [-7.0, 5.0]:
		draw_rect(Rect2(side, -20.0, 2.0, 5.0), OUTLINE)
		draw_rect(Rect2(side + (1.0 if side < 0.0 else 0.0), -20.0, 1.0, 4.0), BRASS)
