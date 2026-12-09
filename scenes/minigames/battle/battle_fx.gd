# res://scenes/minigames/battle/battle_fx.gd
class_name BattleFx
extends RefCounted
## The bits that make a squad battle feel like hitting: sparks where a
## punch lands, dust where someone falls, and the count of hits in a row
## ("5 HITS!") while you keep them coming.

const GRAVITY: float = 520.0
const SPARK_COLOURS: Array[Color] = [Color("#F4E9D0"), Color("#EBC873"), Color("#CF9A3B")]
const DUST_COLOURS: Array[Color] = [Color("#B89F7E"), Color("#DCC7A0"), Color("#A89F8C")]
const SPARKS: int = 6
const DUST: int = 9
## Hits in a row this close together count as one chain.
const CHAIN_SECONDS: float = 1.3
const CHAIN_SHOWN_FROM: int = 3

var _bits: Array[Dictionary] = []
var chain: int = 0
var best_chain: int = 0
var _chain_left: float = 0.0


func sparks(at: Vector2, heavy: bool) -> void:
	for i: int in SPARKS * (2 if heavy else 1):
		var dir: Vector2 = Vector2.from_angle(randf_range(-PI, 0.0))
		_bits.append({"pos": at, "vel": dir * randf_range(60.0, 160.0), "left": randf_range(0.15, 0.3),
			"color": SPARK_COLOURS.pick_random(), "size": 2.0, "fall": false})


## A puff at someone's feet (a fall, a roll, a landing).
func dust(at: Vector2, amount: int = DUST) -> void:
	for i: int in amount:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		_bits.append({"pos": at + Vector2(randf_range(-6, 6), 0), "vel": Vector2(side * randf_range(20.0, 70.0), randf_range(-40.0, -10.0)),
			"left": randf_range(0.3, 0.6), "color": DUST_COLOURS.pick_random(), "size": 3.0, "fall": false})


## Bits of a smashed pot or a bun, falling.
func crumbs(at: Vector2, colour: Color) -> void:
	for i: int in 8:
		_bits.append({"pos": at, "vel": Vector2(randf_range(-80, 80), randf_range(-140, -40)), "left": 0.6,
			"color": colour, "size": 2.0, "fall": true})


## You landed a hit. Keeps the chain going.
func you_hit() -> void:
	chain += 1
	best_chain = maxi(best_chain, chain)
	_chain_left = CHAIN_SECONDS


func you_got_hit() -> void:
	chain = 0


func tick(delta: float) -> void:
	_chain_left -= delta
	if _chain_left <= 0.0:
		chain = 0
	for bit: Dictionary in _bits.duplicate():
		bit["left"] = float(bit["left"]) - delta
		if bit["fall"]:
			bit["vel"] += Vector2(0.0, GRAVITY * delta)
		bit["pos"] += (bit["vel"] as Vector2) * delta
		if float(bit["left"]) <= 0.0:
			_bits.erase(bit)


func draw(canvas: CanvasItem, jolt: Vector2) -> void:
	for bit: Dictionary in _bits:
		var size: float = float(bit["size"])
		canvas.draw_rect(Rect2((bit["pos"] as Vector2) + jolt, Vector2(size, size)), bit["color"])


## The chain counter, bigger the longer it gets.
func draw_chain(game: BattleGame) -> void:
	if chain < CHAIN_SHOWN_FROM:
		return
	var font_size: int = mini(16 + chain, 30)
	var words: String = game.text("chain") % chain
	var wobble: float = sin(Time.get_ticks_msec() / 60.0) * 2.0
	game.write_centred(560.0, 60.0 + wobble, words, font_size, MinigamePanel.GOLD)
