# res://scenes/minigames/battle/battle_hud.gd
class_name BattleHud
extends RefCounted
## What a squad battle shows on top: your pips, your thing (F), the rally
## (Q), the wave, the title, the keys, and how it ended.

const PIP: Vector2 = Vector2(7.0, 6.0)
const PANEL: Color = Color(0.117647, 0.0784314, 0.0980392, 0.85)


static func draw(game: BattleGame) -> void:
	if game.white() > 0.0:
		game.draw_rect(Rect2(0, 0, 640, 360), Color(1, 1, 1, game.white()))
	_corner(game)
	_wave_line(game)
	var banner: String = game.banner()
	if not banner.is_empty():
		_boxed_centred(game, 320.0, 112.0, banner, 20, BattleGame.GOLD)
	if game.phase() == BattleGame.Phase.INTRO:
		_names(game)
	if game.show_help() and game.phase() != BattleGame.Phase.OVER:
		_boxed_centred(game, 320.0, 352.0, game.text("help"), 10, BattleGame.CREAM)
	if game.phase() == BattleGame.Phase.OVER:
		_the_end(game)


## Top left: you, your thing, the rally.
static func _corner(game: BattleGame) -> void:
	game.draw_rect(Rect2(6, 6, 176, 52), PANEL)
	game.draw_rect(Rect2(6, 6, 176, 52), BattleGame.BORDER, false, 1.0)
	var you: BattleFighter = game.player
	game.write(Vector2(12, 20), game.text("you"), 11, BattleGame.TEAL)
	for i: int in you.max_hp:
		var colour: Color = BattleGame.TEAL if i < you.hp else Color(BattleGame.CREAM_DIM, 0.3)
		game.draw_rect(Rect2(Vector2(52 + i * (PIP.x + 2), 12), PIP), colour)
	var item: String = "F  %s  x%d" % [BattleItems.name_of_item(), game.item_charges]
	game.write(Vector2(12, 36), item, 10, BattleGame.GOLD if game.item_charges > 0 else BattleGame.CREAM_DIM)
	var ready: float = game.rally_ready()
	game.write(Vector2(12, 51), game.text("rally_key"), 10, BattleGame.GREEN if ready >= 1.0 else BattleGame.CREAM_DIM)
	game.draw_rect(Rect2(80, 45, 90, 5), Color(BattleGame.CREAM_DIM, 0.3))
	game.draw_rect(Rect2(80, 45, 90 * ready, 5), BattleGame.GREEN)


static func _wave_line(game: BattleGame) -> void:
	var line: String = game.text("wave") % [game.wave_index() + 1, game.wave_count(), game.band_left()]
	game.draw_rect(Rect2(458, 6, 176, 18), PANEL)
	game.write(Vector2(466, 19), line, 10, BattleGame.RED)


## Under your friends' feet while they line up.
static func _names(game: BattleGame) -> void:
	for f: BattleFighter in game.fighters:
		if f.team == BattleFighter.Team.US and not f.display_name.is_empty():
			game.write_centred(f.pos.x, f.pos.y + 12.0, f.display_name, 9, BattleGame.TEAL)


static func _the_end(game: BattleGame) -> void:
	var said: String = game.text("won" if game.won() else "lost")
	game.draw_rect(Rect2(170, 128, 300, 64), PANEL)
	game.draw_rect(Rect2(170, 128, 300, 64), BattleGame.BORDER, false, 2.0)
	game.write_centred(320.0, 158.0, said, 18, BattleGame.GREEN if game.won() else BattleGame.RED)
	if game.phase_left() <= 0.0:
		game.write_centred(320.0, 180.0, game.text("press"), 11, BattleGame.GOLD)


static func _boxed_centred(game: BattleGame, x: float, y: float, words: String, font_size: int, colour: Color) -> void:
	var width: float = game.font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	game.draw_rect(Rect2(x - width / 2.0 - 6.0, y - font_size - 2.0, width + 12.0, font_size + 8.0), PANEL)
	game.write_centred(x, y, words, font_size, colour)
