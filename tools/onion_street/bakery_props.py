"""Props for Modestus's bakery on Onion Street. Same rules as props.py:
each returns (frames, feet, body, fps).

Roman bakeries ground their own flour: a donkey walked round and round a
basalt mill shaped like an hourglass on a cone (Pompeii has dozens).
"""
from PIL import Image

from pixels import *
import buildings as bd


def _img(w: int, h: int):
	im = Image.new("RGBA", (w, h), CLEAR)
	return im, Canvas(im)


def mill(rng):
	"""Basalt hourglass mill on its cone, a wooden bar through the waist."""
	im, c = _img(30, 38)
	c.rect(7, 28, 16, 8, B0); c.hline(7, 28, 16, B1)          # the round base
	c.ellipse(15, 28, 10, 3, B1); c.ellipse(15, 27, 8, 2, P1)  # flour spilt on it
	for i in range(12):                                         # lower cone of the hourglass
		half = 3 + i // 2
		c.hline(15 - half, 16 + i, half * 2, B1)
		c.set(15 - half, 16 + i, B2)
	for i in range(12):                                         # upper cone (the hopper)
		half = 9 - i // 2
		c.hline(15 - half, 4 + i, half * 2, B1)
		c.set(15 - half, 4 + i, B2); c.set(14 + half, 4 + i, B0)
	c.ellipse(15, 4, 9, 2, B0); c.ellipse(15, 4, 6, 1, P2)    # grain in the top
	c.rect(0, 14, 30, 3, S0); c.hline(0, 14, 30, S1)           # the bar the donkey pushes
	c.rect(13, 13, 4, 5, S1)
	c.outline_alpha()
	return [im], (15, 35), (18, 6), 0


def donkey(rng):
	"""A grey mill donkey, blindfolded so it doesn't get dizzy. Flicks an ear."""
	frames = []
	for f in range(2):
		im, c = _img(26, 20)
		c.ellipse(11, 10, 8, 4, B2); c.ellipse(11, 9, 7, 3, P0)  # body, pale belly line
		c.hline(5, 7, 12, B1)
		for lx in (5, 8, 14, 17):                               # legs
			c.vline(lx, 13, 6, B1); c.set(lx, 18, OUT)
		c.rect(18, 4, 4, 6, B2); c.rect(20, 7, 5, 4, B2)        # neck and head
		c.set(24, 9, OUT); c.hline(20, 7, 4, D1)                # nose; the blindfold
		c.vline(19, 1 if f else 2, 4, B1); c.vline(21, 1, 4, B1)  # ears
		c.vline(3, 8, 5, B1); c.set(2, 13, OUT)                 # tail
		c.outline_alpha()
		frames.append(im)
	return frames, (12, 19), (18, 5), 1


def kneading_table(rng):
	"""A long table with a heap of dough and a round loaf scored in eight."""
	im, c = _img(44, 22)
	c.rect(2, 6, 40, 7, S1); c.hline(2, 6, 40, S2); c.hline(2, 12, 40, S0)
	for lx in (4, 37):
		c.rect(lx, 13, 3, 7, S0)
	c.ellipse(13, 6, 8, 3, P2); c.ellipse(12, 5, 6, 2, P2); c.set(10, 4, P1)  # dough
	c.ellipse(30, 6, 5, 3, O1); c.ellipse(30, 5, 4, 2, O2)  # a finished loaf
	c.vline(30, 3, 5, O0); c.hline(26, 5, 9, O0)
	c.speckle(3, 7, 38, 4, rng, 0.08, lambda a, b: c.set(a, b, P2))  # flour
	c.outline_alpha()
	return [im], (22, 20), (38, 6), 0


def bread_rack(rng):
	"""Wooden shelves full of round loaves, the day's stock."""
	im, c = _img(34, 34)
	for x in (1, 30):
		c.rect(x, 2, 3, 30, S0); c.vline(x, 2, 30, S1)
	for r in range(4):
		y = 8 + r * 7
		c.hline(1, y, 32, S0); c.hline(1, y + 1, 32, D2)
		for lx in range(5, 28, 5):
			c.ellipse(lx + 1, y - 2, 2.5, 2, O1 if (lx + r) % 3 else O0)
			c.set(lx, y - 3, O2)
	c.outline_alpha()
	return [im], (17, 32), (30, 5), 0


def flour_bin(rng):
	"""A wooden bin of flour with a scoop stuck in it."""
	im, c = _img(20, 18)
	c.rect(2, 5, 16, 11, S1); c.vline(2, 5, 11, S2); c.vline(17, 5, 11, S0)
	c.rect(3, 4, 14, 3, P2); c.set(6, 3, P2); c.set(12, 3, P1)
	c.vline(13, 0, 5, S0); c.set(14, 0, S0)
	for yy in (9, 13):
		c.hline(3, yy, 14, S0)
	c.outline_alpha()
	return [im], (10, 16), (16, 5), 0


BAKERY_PROPS = {
	"mill": mill, "donkey": donkey, "kneading_table": kneading_table,
	"bread_rack": bread_rack, "flour_bin": flour_bin,
}
