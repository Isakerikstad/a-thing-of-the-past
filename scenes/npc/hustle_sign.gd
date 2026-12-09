# res://scenes/npc/hustle_sign.gd
class_name HustleSign
extends Node2D
## A spinning gold coin over a street hustler's head (scripts/hustles.gd), so
## you can spot from far off who has a game or a job going.

const HEIGHT: float = -44.0
const BOB_PX: float = 2.0
const GOLD: Color = Color("#EBC873")
const DARK: Color = Color("#9A6A24")


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var t: float = Time.get_ticks_msec() / 1000.0
	var at: Vector2 = Vector2(0.0, HEIGHT + sin(t * 3.0) * BOB_PX)
	var squash: float = absf(cos(t * 2.2))
	var width: float = maxf(4.0 * squash, 1.0)
	draw_rect(Rect2(at.x - width, at.y - 4.0, width * 2.0, 8.0), DARK)
	draw_rect(Rect2(at.x - width + 1.0, at.y - 3.0, maxf(width * 2.0 - 2.0, 1.0), 6.0), GOLD)
