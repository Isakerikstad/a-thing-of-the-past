"""More props for the Argiletum and the rooms. Same rules as props.py:
each returns (frames, feet, body, fps)."""
from PIL import Image

from pixels import *
import buildings as bd


def _img(w: int, h: int):
	im = Image.new("RGBA", (w, h), CLEAR)
	return im, Canvas(im)


def _poster(c: Canvas, x: int, y: int, w: int, h: int, rng) -> None:
	c.rect(x, y, w, h, rng.choice((P2, P2, O2, P1)))
	c.hline(x, y + h - 1, w, P0)
	for ly in range(y + 2, y + h - 2, 3):
		bd.graffiti(c, x + 1, ly, max(1, (w - 2) // 4), rng, rng.choice((R0, D1)))


def notice_pillar(rng):
	"""A shop pillar covered in book adverts, as in the Argiletum."""
	im, c = _img(20, 48)
	c.rect(2, 40, 16, 6, P0); c.hline(2, 40, 16, P2); c.hline(2, 45, 16, B2)
	c.rect(4, 6, 12, 34, P1); c.vline(4, 6, 34, P2); c.vline(5, 6, 34, P2)
	c.vline(14, 6, 34, P0); c.vline(15, 6, 34, B2)
	c.rect(2, 2, 16, 5, P1); c.hline(2, 2, 16, P2); c.hline(2, 6, 16, P0)
	_poster(c, 5, 10, 8, 9, rng)
	_poster(c, 7, 22, 8, 8, rng)
	_poster(c, 4, 31, 7, 7, rng)
	c.outline_alpha()
	return [im], (10, 45), (12, 4), 0


def _scroll(c: Canvas, x: int, y: int, rng) -> None:
	col = rng.choice((P2, P1, O2, P2))
	c.rect(x, y, 6, 3, col); c.hline(x, y, 6, LIGHT[col])
	c.vline(x, y, 3, S0); c.vline(x + 6, y, 3, rng.choice((R1, O0, S0)))


def scroll_stall(rng):
	im, c = _img(56, 34)
	c.rect(2, 16, 52, 4, S1); c.hline(2, 16, 52, S2); c.rect(2, 20, 52, 8, S0)
	for lx in range(6, 52, 8):
		c.vline(lx, 20, 8, D2)
	c.rect(4, 28, 3, 4, D2); c.rect(48, 28, 3, 4, D2)
	for i in range(14):
		_scroll(c, 4 + (i % 7) * 7, 12 - (i // 7) * 3 + (i % 2), rng)
	# a round book box (capsa) at the end of the table
	c.rect(42, 6, 10, 10, S0); c.ellipse(47, 6, 5, 2, S1); c.vline(51, 6, 10, D2)
	c.hline(42, 10, 10, O0)
	for sx in (43, 46, 49):
		c.rect(sx, 3, 2, 3, P2)
	c.outline_alpha()
	return [im], (28, 31), (52, 6), 0


def chalk_board(rng):
	im, c = _img(22, 30)
	c.vline(4, 4, 25, S0); c.vline(17, 4, 25, S0); c.vline(10, 18, 11, D2)
	c.rect(2, 2, 18, 15, S1); c.rect(3, 3, 16, 13, B0)
	for ly in (5, 8, 11):
		bd.graffiti(c, 4, ly, 3, rng, P2)
	c.outline_alpha()
	return [im], (11, 28), (16, 4), 0


def teacher_chair(rng):
	im, c = _img(16, 22)
	c.rect(3, 2, 10, 12, S0); c.rect(4, 3, 8, 10, S1); c.hline(4, 3, 8, S2)
	c.rect(1, 12, 14, 4, S0); c.hline(1, 12, 14, S2)
	c.rect(2, 16, 2, 4, D2); c.rect(12, 16, 2, 4, D2)
	c.rect(4, 12, 8, 2, R1)  # cushion
	c.outline_alpha()
	return [im], (8, 20), (12, 4), 0


def tavern_counter(rng):
	"""A counter with wine jars sunk in the top, faced with marble chips."""
	im, c = _img(100, 34)
	c.rect(2, 6, 96, 12, P2); c.hline(2, 6, 96, P2); c.hline(2, 17, 96, P0)
	for hx in range(10, 92, 20):
		c.ellipse(hx + 4, 11, 6, 3, OUT); c.ellipse(hx + 4, 12, 5, 2, D1)
		c.hline(hx, 9, 7, P1)
	c.rect(2, 18, 96, 12, R1)
	for _ in range(60):
		mx = rng.randrange(3, 96); my = rng.randrange(19, 29)
		c.rect(mx, my, 2, rng.choice((1, 2)), rng.choice((P2, P1, G2, O2, U2, P0)))
	c.hline(2, 29, 96, R0); c.vline(97, 18, 12, R0)
	for jx in (16, 60, 80):  # cups waiting
		c.rect(jx, 3, 3, 3, S1); c.set(jx, 3, S2)
	bd.jug_item(c, 38, 6, rng)
	c.outline_alpha()
	return [im], (50, 31), (96, 12), 0


def table_stools(rng):
	im, c = _img(40, 26)
	for sx, sy in ((2, 14), (32, 14), (17, 20)):
		c.rect(sx, sy, 6, 3, S1); c.hline(sx, sy, 6, S2); c.vline(sx + 1, sy + 3, 2, D2)
		c.vline(sx + 4, sy + 3, 2, D2)
	c.rect(8, 6, 24, 9, S0); c.rect(8, 6, 24, 6, S1); c.hline(8, 6, 24, S2)
	c.rect(10, 15, 2, 4, D2); c.rect(28, 15, 2, 4, D2)
	c.rect(12, 4, 3, 3, T1); c.set(12, 4, T2)
	c.rect(24, 4, 3, 3, B2); c.set(24, 4, P2)
	c.rect(18, 7, 4, 2, O1)  # a spilled puddle of wine on the board, or bread
	c.outline_alpha()
	return [im], (20, 22), (26, 6), 0


def brazier(rng):
	frames = []
	for f in range(2):
		im, c = _img(16, 18)
		c.vline(3, 9, 8, B0); c.vline(12, 9, 8, B0); c.vline(8, 11, 6, B0)
		c.ellipse(8, 9, 7, 3, O0); c.hline(2, 8, 12, O1)
		for i in range(10):
			cx = 3 + (i * 5 + f * 3) % 10; cy = 7 + (i + f) % 2
			c.set(cx, cy, (R1, O2, O1, T2)[(i + f) % 4])
		c.set(6 + f * 3, 5, O2); c.set(7 + f, 4, O1)
		c.outline_alpha()
		frames.append(im)
	return frames, (8, 17), (12, 4), 4


def crate_pile(rng):
	"""Crates of unsold gladiator lamps, each with a painted lamp."""
	im, c = _img(48, 42)
	spots = ((1, 24), (16, 24), (31, 24), (8, 9), (23, 9), (15, 0))
	for x, y in spots:
		c.rect(x, y, 15, 15, S1); c.outline_rect(x, y, 15, 15, D2)
		c.hline(x + 1, y + 1, 13, S2); c.vline(x + 13, y + 1, 13, S0)
		c.hline(x + 1, y + 7, 13, S0)
		c.rect(x + 4, y + 9, 5, 2, R0); c.set(x + 9, y + 10, R0); c.set(x + 3, y + 9, R0)
	c.outline_alpha()
	return [im], (24, 40), (46, 12), 0


def fish_plate(rng):
	im, c = _img(18, 16)
	c.rect(3, 8, 12, 3, S1); c.hline(3, 8, 12, S2); c.vline(4, 11, 4, D2); c.vline(13, 11, 4, D2)
	c.ellipse(9, 7, 7, 2, P2); c.hline(3, 8, 12, P1)
	c.rect(5, 5, 8, 2, B2); c.set(5, 5, P2); c.set(4, 4, B1); c.set(4, 6, B1)
	c.set(11, 5, OUT); c.hline(6, 6, 5, U2)
	c.outline_alpha()
	return [im], (9, 15), (12, 4), 0


def shop_counter(rng):
	im, c = _img(70, 28)
	c.rect(2, 8, 66, 4, S1); c.hline(2, 8, 66, S2); c.rect(2, 12, 66, 12, S0)
	for lx in range(6, 66, 9):
		c.vline(lx, 12, 12, D2)
	for i in range(9):
		bd.lamp_item(c, 5 + i * 5, 7, rng)
	c.rect(52, 4, 10, 5, O0); c.rect(53, 5, 8, 3, O1)  # wax tablet
	c.hline(54, 6, 5, D2)
	c.outline_alpha()
	return [im], (35, 25), (66, 8), 0


CITY_PROPS = {
	"notice_pillar": notice_pillar, "scroll_stall": scroll_stall,
	"chalk_board": chalk_board, "teacher_chair": teacher_chair,
	"tavern_counter": tavern_counter, "table_stools": table_stools,
	"brazier": brazier, "crate_pile": crate_pile, "fish_plate": fish_plate,
	"shop_counter": shop_counter,
}
