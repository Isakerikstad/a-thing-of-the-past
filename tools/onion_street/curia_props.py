"""Props for the Senate House (curia.py). Same rules as props.py: each
returns (frames, feet, body, fps).
"""
from PIL import Image

from pixels import *
import forum_art as fa


def _img(w: int, h: int):
	im = Image.new("RGBA", (w, h), CLEAR)
	return im, Canvas(im)


def victory(rng):
	"""Victory on her globe, gilded, wings up, over a small altar where
	senators burn incense before every meeting."""
	im, c = _img(40, 84)
	# the altar: a marble block with a red garland and a smoking top
	c.rect(8, 58, 24, 24, P1); c.vline(8, 58, 24, P2); c.vline(31, 58, 24, P0)
	c.rect(6, 56, 28, 3, P2); c.rect(6, 80, 28, 3, P0)
	for x in range(10, 30, 4):
		c.set(x, 66, R1); c.set(x + 1, 67, R1); c.set(x + 2, 66, R1)
	c.rect(14, 53, 12, 3, O0); c.hline(14, 53, 12, O1)
	for i, (sx, sy) in enumerate(((19, 50), (20, 47), (18, 44))):
		c.set(sx, sy, B2); c.set(sx + 1, sy - 1, P1)
	# the globe and the goddess
	c.ellipse(20, 40, 6, 5, O0); c.ellipse(19, 39, 5, 4, O1); c.set(18, 37, O2)
	c.rect(16, 16, 8, 20, O1); c.vline(16, 16, 20, O2); c.vline(23, 16, 20, O0)
	for yy in range(22, 36, 3):
		c.set(18 + (yy % 4), yy, O0)
	c.ellipse(20, 12, 3, 4, O1); c.set(19, 11, O2)
	c.rect(22, 4, 2, 13, O1); c.rect(21, 2, 4, 3, O2)      # arm up, holding a wreath
	c.set(20, 1, G1); c.set(24, 1, G1)
	for i in range(10):                                    # wings
		c.hline(4 + i // 2, 10 + i, 10 - i // 2, O1 if i % 3 else O2)
		c.hline(26, 10 + i, 10 - i // 2, O1 if i % 3 else O2)
	c.outline_alpha()
	return [im], (20, 82), (26, 10), 0


def curule_chair(rng):
	"""The consul's folding ivory chair, legs crossed in an X, on a red cushion."""
	im, c = _img(22, 20)
	c.rect(2, 4, 18, 4, R1); c.hline(2, 4, 18, LIGHT[R1]); c.hline(2, 7, 18, R0)
	for i in range(10):
		c.set(3 + i, 8 + i, P2); c.set(4 + i, 8 + i, P1)
		c.set(18 - i, 8 + i, P2); c.set(17 - i, 8 + i, P1)
	c.outline_alpha()
	return [im], (11, 18), (16, 4), 0


def bronze_doors_inside(rng):
	"""A tall bronze door leaf, seen from inside: dark, studded, heavy."""
	im, c = _img(14, 44)
	c.rect(1, 0, 12, 44, O0); c.vline(1, 0, 44, O1); c.vline(12, 0, 44, D2)
	for y in range(4, 42, 6):
		for x in (4, 9):
			c.set(x, y, O2)
	c.rect(9, 22, 3, 3, O2)
	c.outline_alpha()
	return [im], (7, 43), (12, 4), 0


CURIA_PROPS = {
	"victory": victory, "curule_chair": curule_chair,
	"bronze_leaf": bronze_doors_inside,
}
