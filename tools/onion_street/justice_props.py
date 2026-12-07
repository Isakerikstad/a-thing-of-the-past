"""Props for the cell and the court (court.py). Same rules as props.py:
each returns (frames, feet, body, fps)."""
from PIL import Image

from pixels import *


def _img(w: int, h: int):
	im = Image.new("RGBA", (w, h), CLEAR)
	return im, Canvas(im)


def curule_chair(rng):
	"""The folding ivory chair only a magistrate may sit on. Crossed legs."""
	im, c = _img(24, 22)
	c.rect(3, 6, 18, 4, R1); c.hline(3, 6, 18, T1); c.rect(2, 9, 20, 2, O1)   # cushion
	for i in range(11):  # the crossed legs, curved like an X
		c.set(4 + i, 11 + i * 10 // 11, P2); c.set(5 + i, 11 + i * 10 // 11, P1)
		c.set(19 - i, 11 + i * 10 // 11, P1); c.set(18 - i, 11 + i * 10 // 11, P0)
	c.hline(2, 20, 6, P0); c.hline(16, 20, 6, P0)
	c.outline_alpha()
	return [im], (12, 21), (20, 4), 0


def water_clock(rng):
	"""A clepsydra: a bronze jar that drips into a bowl. Lawyers speak
	until the water runs out. It drips."""
	frames = []
	for f in range(2):
		im, c = _img(18, 34)
		c.rect(7, 14, 4, 18, S0); c.vline(7, 14, 18, S1)          # stand
		c.rect(3, 30, 12, 3, S0)
		c.ellipse(9, 7, 7, 6, O0); c.ellipse(8, 6, 6, 5, O1); c.set(6, 4, O2)  # upper jar
		c.hline(3, 2, 12, O0)
		c.ellipse(9, 22, 6, 3, O0); c.hline(4, 21, 10, U1)         # lower bowl
		c.set(9, 13 + f * 3, U2); c.set(9, 16 - f * 2, U1)          # the drip
		c.outline_alpha()
		frames.append(im)
	return frames, (9, 33), (12, 4), 2


def voting_urn(rng):
	"""The urn the jurors drop their wax tablets in: A frees, C condemns."""
	im, c = _img(18, 20)
	c.ellipse(9, 13, 8, 7, T1); c.ellipse(8, 12, 6, 5, T2)
	c.rect(4, 3, 10, 4, T0); c.hline(4, 3, 10, T1); c.rect(6, 1, 6, 2, OUT)
	c.hline(5, 14, 8, O1)
	c.set(7, 10, P2); c.set(10, 10, R1)   # a tablet sticking out
	c.outline_alpha()
	return [im], (9, 19), (14, 4), 0


def court_curtain(rng):
	"""A curtain on a rail. Four courts share the hall; curtains split them.
	Everyone hears everything anyway."""
	im, c = _img(70, 58)
	c.rect(2, 0, 3, 56, S0); c.rect(65, 0, 3, 56, S0); c.hline(0, 2, 70, S0)
	for x in range(5, 65):
		fold = (x // 5) % 2
		col = (R1, R0)[fold] if (x // 15) % 2 == 0 else (O1, O0)[fold]
		c.vline(x, 4, 48 + (x % 3), col)
	for x in range(5, 65, 5):
		c.set(x, 4, OUT)
	c.rect(0, 54, 8, 3, S0); c.rect(62, 54, 8, 3, S0)
	c.outline_alpha()
	return [im], (35, 57), (68, 4), 0


def straw_heap(rng):
	"""Old straw to sleep on. It moves sometimes."""
	im, c = _img(36, 12)
	c.ellipse(18, 7, 17, 5, O0)
	for _ in range(90):
		x, y = rng.randrange(2, 34), rng.randrange(2, 11)
		if ((x - 18) / 17) ** 2 + ((y - 7) / 5) ** 2 < 1:
			c.hline(x, y, rng.randint(2, 4), rng.choice((O1, O2, O0, S1)))
	return [im], (18, 11), (), 0


def slop_bucket(rng):
	"""The cell's toilet. Emptied on the Kalends, whether it needs it or not."""
	im, c = _img(14, 14)
	c.rect(2, 3, 10, 10, S0); c.vline(2, 3, 10, S1); c.hline(2, 7, 10, D2)
	c.ellipse(7, 3, 5, 2, D2); c.hline(4, 3, 6, G0); c.set(6, 2, G1)
	c.outline_alpha()
	return [im], (7, 13), (10, 4), 0


def jailer_table(rng):
	"""A stool, a lamp, a loaf and the keys. The jailer's whole office."""
	im, c = _img(30, 20)
	c.rect(2, 6, 26, 5, S1); c.hline(2, 6, 26, S2); c.rect(2, 11, 26, 2, S0)
	c.rect(4, 13, 3, 6, S0); c.rect(23, 13, 3, 6, S0)
	c.ellipse(8, 4, 3, 2, T1); c.set(10, 2, O2)        # lamp
	c.ellipse(19, 4, 4, 2, O0); c.hline(17, 3, 4, O1)  # loaf
	c.ellipse(25, 8, 2, 2, B2)                          # keys
	c.outline_alpha()
	return [im], (15, 19), (26, 4), 0


JUSTICE_PROPS = {
	"curule_chair": curule_chair, "water_clock": water_clock, "voting_urn": voting_urn,
	"court_curtain": court_curtain, "straw_heap": straw_heap, "slop_bucket": slop_bucket,
	"jailer_table": jailer_table,
}
