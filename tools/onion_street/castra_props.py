"""Props for the army camp on the Field of Mars (castra.py). Same rules as
props.py: each returns (frames, feet, body, fps)."""
from PIL import Image

from pixels import *


def _img(w: int, h: int):
	im = Image.new("RGBA", (w, h), CLEAR)
	return im, Canvas(im)


def army_tent(rng):
	"""A leather tent for eight men: goatskin panels, a ridge pole, guy ropes."""
	im, c = _img(44, 30)
	for y in range(4, 27):  # the roof, seen from the front: a wide triangle
		half = 4 + (y - 4) * 17 // 22
		c.hline(22 - half, y, half * 2, S1)
		c.set(22 - half, y, S2); c.set(22 + half - 1, y, S0)
	for y in range(6, 27, 5):  # stitched panels
		half = 4 + (y - 4) * 17 // 22
		c.hline(22 - half + 1, y, half * 2 - 2, S0)
	c.vline(22, 4, 23, S0)
	c.rect(18, 15, 8, 12, D1)  # the flap, open: someone's feet inside
	c.set(20, 25, S2); c.set(23, 25, S2)
	c.vline(22, 1, 4, B2); c.set(22, 0, O1)
	c.hline(0, 26, 4, P0); c.hline(40, 26, 4, P0)  # pegs and ropes
	c.set(4, 25, P0); c.set(39, 25, P0)
	c.outline_alpha()
	return [im], (22, 28), (40, 8), 0


def hospital_tent(rng):
	"""The camp hospital: a long linen tent. Better than the Subura. Not by much."""
	im, c = _img(64, 36)
	c.rect(4, 12, 56, 22, P1); c.hline(4, 12, 56, P2)
	for x in range(8, 60, 8):
		c.vline(x, 13, 21, P0)
	for y in range(2, 13):  # the roof
		inset = (12 - y)
		c.hline(4 + inset, y, 56 - inset * 2, P2 if y < 6 else P1)
	c.vline(32, 1, 12, B1)
	c.rect(26, 20, 12, 14, D1)
	c.rect(40, 16, 4, 6, G1); c.set(41, 15, G2)  # herbs hung up to dry
	c.rect(16, 18, 6, 3, R0)  # a stain nobody talks about
	c.outline_alpha()
	return [im], (32, 34), (56, 8), 0


def aquila(rng):
	"""The legion's eagle on its pole, with a red banner. Lose it and you're
	in the history books, in the wrong chapter."""
	frames = []
	for f in range(2):
		im, c = _img(24, 58)
		c.vline(11, 10, 46, S0); c.vline(12, 10, 46, S1)
		c.rect(8, 54, 8, 3, B1)
		c.rect(6, 6, 12, 4, O1); c.hline(6, 6, 12, O2)  # wings spread
		c.rect(2, 3 + f, 5, 3, O1); c.rect(17, 3 + f, 5, 3, O1)
		c.rect(10, 1, 4, 5, O2); c.set(13, 2, OUT); c.set(14, 3, O0)
		c.rect(5, 20, 14, 12, R1); c.hline(5, 20, 14, T1)  # the banner
		c.hline(5, 31, 14, O1)
		for x in range(6, 18, 3):
			c.set(x, 32 + (x + f) % 2, O1)
		c.outline_alpha()
		frames.append(im)
	return frames, (12, 57), (8, 4), 2


def straw_gaul(rng):
	"""A practice dummy: a straw man in blue trousers, with a painted moustache."""
	im, c = _img(16, 34)
	c.vline(7, 18, 15, S0); c.vline(8, 18, 15, S1)
	c.rect(4, 2, 8, 8, O2); c.rect(5, 1, 6, 1, O1)  # straw head
	c.set(6, 5, OUT); c.set(9, 5, OUT); c.hline(5, 7, 6, D2)  # the moustache
	c.rect(3, 10, 10, 9, O1); c.vline(3, 10, 9, O2)
	c.rect(4, 19, 3, 8, U1); c.rect(9, 19, 3, 8, U1)  # barbarian trousers
	for _ in range(6):
		c.set(rng.randrange(3, 13), rng.randrange(10, 19), O0)
	c.set(1, 12, O2); c.set(14, 13, O2)  # straw sticking out
	c.outline_alpha()
	return [im], (8, 33), (6, 4), 0


def general_vines(rng):
	"""The General's vines on a frame, with a ladder he goes up when worried."""
	im, c = _img(70, 40)
	for x in (3, 34, 65):
		c.rect(x, 6, 3, 32, S0); c.vline(x, 6, 32, S1)
	c.hline(2, 6, 67, S0); c.hline(2, 16, 67, S1)
	for x in range(4, 66, 2):  # leaves on the wires
		y = 4 + (x * 7) % 5
		c.rect(x, y, 2, 2, G1 if x % 3 else G2)
		if x % 5 == 0:
			c.rect(x, 14 + (x % 3), 2, 3, G0)
	for x in (14, 27, 49):  # small sour grapes
		c.rect(x, 9, 3, 3, U0); c.set(x, 9, U1)
	c.vline(56, 8, 30, S1); c.vline(61, 8, 30, S1)  # the ladder
	for y in range(10, 38, 5):
		c.hline(56, y, 6, S0)
	c.outline_alpha()
	return [im], (35, 38), (68, 4), 0


def latrine(rng):
	"""The latrine: a stone bench with holes, side by side, no walls. A
	sponge on a stick soaks in the channel in front. Everyone shares it."""
	im, c = _img(56, 22)
	c.rect(1, 4, 54, 10, P1); c.hline(1, 4, 54, P2)
	c.rect(1, 14, 54, 4, P0)
	for x in range(5, 52, 10):
		c.ellipse(x + 2, 8, 3, 2, OUT)
	c.rect(1, 18, 54, 3, U0); c.hline(1, 18, 54, U1)  # the channel
	c.vline(40, 9, 10, S1); c.rect(39, 18, 3, 2, O1)  # the sponge stick
	c.outline_alpha()
	return [im], (28, 20), (52, 6), 0


def quern(rng):
	"""A hand mill. Each tent grinds its own grain. Each tent argues about it."""
	im, c = _img(20, 16)
	c.ellipse(10, 10, 9, 5, B1); c.ellipse(10, 9, 9, 4, B2)
	c.ellipse(10, 6, 6, 3, B1); c.ellipse(10, 5, 6, 3, B2)
	c.vline(14, 0, 6, S1); c.set(14, 0, S2)
	c.speckle(2, 11, 16, 3, rng, 0.2, lambda a, b: c.set(a, b, P2))
	c.outline_alpha()
	return [im], (10, 15), (18, 4), 0


def shield_stack(rng):
	"""Curved red shields with gold thunderbolts, leaning on a rack."""
	im, c = _img(34, 26)
	c.hline(0, 6, 34, S0)
	for i, x in enumerate((1, 12, 23)):
		c.rect(x, 4, 10, 20, R1); c.vline(x, 4, 20, T1); c.vline(x + 9, 4, 20, R0)
		c.ellipse(x + 5, 13, 2, 2, B2)
		for k in range(4):  # the thunderbolt
			c.set(x + 3 + k % 2, 7 + k, O2); c.set(x + 6 - k % 2, 16 + k, O2)
	c.outline_alpha()
	return [im], (17, 25), (32, 4), 0


def camp_sign(rng):
	"""A signpost by the quay: an arrow upriver to the Field of Mars."""
	im, c = _img(28, 30)
	c.rect(12, 6, 3, 23, S0); c.vline(12, 6, 23, S1)
	c.rect(2, 4, 20, 7, P1); c.hline(2, 4, 20, P2)
	c.set(22, 7, P1); c.vline(23, 6, 3, P1); c.set(24, 7, P1)
	c.hline(5, 7, 13, R1)
	c.outline_alpha()
	return [im], (13, 29), (4, 4), 0


CASTRA_PROPS = {
	"army_tent": army_tent, "hospital_tent": hospital_tent, "aquila": aquila,
	"straw_gaul": straw_gaul, "general_vines": general_vines, "latrine": latrine,
	"quern": quern, "shield_stack": shield_stack, "camp_sign": camp_sign,
}
