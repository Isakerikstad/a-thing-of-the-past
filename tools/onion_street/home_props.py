"""Props for your garret, the Via Nomentana and Hermeros's vineyard. Same
rules as props.py: each returns (frames, feet, body, fps)."""
from PIL import Image

from pixels import *
import buildings as bd


def _img(w: int, h: int):
	im = Image.new("RGBA", (w, h), CLEAR)
	return im, Canvas(im)


def straw_bed(rng):
	"""A straw mattress on the floor, a blanket, and a dent the last man left."""
	im, c = _img(36, 18)
	c.rect(1, 6, 34, 10, O0); c.rect(2, 5, 32, 9, O1)
	for _ in range(60):
		c.set(rng.randrange(2, 34), rng.randrange(5, 14), rng.choice((O2, O0, O1)))
	c.rect(12, 4, 22, 10, U0); c.rect(12, 4, 22, 8, U1); c.hline(12, 4, 22, U2)
	for xx in range(14, 34, 4):
		c.vline(xx, 5, 7, U0)
	c.ellipse(6, 8, 4, 3, P1); c.hline(3, 7, 6, P2)  # the pillow, a sack of wool
	c.outline_alpha()
	return [im], (18, 16), (32, 6), 0


def chamber_pot(rng):
	im, c = _img(12, 12)
	c.ellipse(6, 7, 5, 4, T1); c.ellipse(6, 5, 5, 2, T0); c.ellipse(6, 5, 3, 1, D2)
	c.vline(9, 7, 3, T0); c.set(3, 7, T2)
	c.outline_alpha()
	return [im], (6, 11), (8, 4), 0


def water_jug(rng):
	im, c = _img(12, 18)
	c.ellipse(6, 11, 5, 6, T1); c.rect(4, 2, 4, 5, T1); c.hline(3, 2, 6, T2)
	c.vline(3, 9, 5, T2); c.vline(9, 9, 6, T0); c.set(9, 4, T0); c.set(10, 5, T0)
	c.outline_alpha()
	return [im], (6, 17), (8, 4), 0


def vine_row(rng):
	"""Vines on a cross of stakes, tied with willow, as Columella says."""
	im, c = _img(64, 34)
	for px in (3, 31, 59):
		c.rect(px, 4, 2, 28, S0); c.vline(px, 4, 28, S1)
	c.hline(2, 8, 60, S1); c.hline(2, 9, 60, D2)
	for x in range(2, 62, 2):
		top = 2 + int(3 * abs(((x * 7) % 13) - 6) / 6)
		for y in range(top, 18):
			if rng.random() < 0.75:
				c.set(x + rng.choice((0, 1)), y, rng.choice((G0, G1, G1, G2)))
	for _ in range(9):  # bunches, still hard and green in June
		gx, gy = rng.randrange(6, 58), rng.randrange(12, 20)
		c.ellipse(gx, gy, 2, 3, G2); c.set(gx, gy + 1, G1); c.set(gx - 1, gy - 1, O2)
	for px in (8, 22, 40, 52):
		c.vline(px, 16, 15, S0)  # the old twisted trunks
		c.set(px + 1, 22, S1)
	c.outline_alpha()
	return [im], (32, 31), (60, 4), 0


def tomb(rng):
	"""A family tomb by the road: a stone house for the dead, with a plaque."""
	im, c = _img(40, 50)
	c.rect(2, 40, 36, 8, B2); c.hline(2, 40, 36, P0)
	c.rect(5, 12, 30, 28, P1); c.vline(5, 12, 28, P2); c.vline(33, 12, 28, P0); c.vline(34, 12, 28, B2)
	for y in range(16, 40, 6):
		c.hline(6, y, 27, P0)
	c.rect(3, 8, 34, 5, P0); c.hline(3, 8, 34, P2)
	for i in range(8):  # pediment
		c.hline(6 + i * 2, 7 - i, 28 - i * 4, P1)
	c.rect(10, 18, 20, 12, P2); c.outline_rect(10, 18, 20, 12, B1)
	for ly in (21, 24, 27):
		bd.graffiti(c, 12, ly, 4, rng, D1)
	c.set(8, 38, G1); c.set(9, 37, G0); c.set(31, 38, G1)
	c.outline_alpha()
	return [im], (20, 47), (34, 8), 0


def milestone(rng):
	im, c = _img(14, 30)
	c.rect(2, 26, 10, 3, B2)
	c.rect(3, 4, 8, 23, P1); c.ellipse(7, 5, 4, 3, P1); c.vline(10, 4, 23, P0)
	c.hline(4, 10, 4, D1); c.vline(5, 12, 4, D1); c.vline(7, 12, 4, D1)
	c.outline_alpha()
	return [im], (7, 28), (8, 4), 0


def wine_press(rng):
	"""A lever press: a long beam, a stone weight, and a basin underneath."""
	im, c = _img(80, 44)
	c.rect(10, 30, 46, 10, B2); c.rect(12, 30, 42, 4, R0); c.hline(10, 30, 46, P0)
	c.rect(4, 6, 6, 34, S0); c.vline(4, 6, 34, S1)
	c.rect(56, 22, 6, 18, S0)
	for x in range(6, 76):  # the beam, sloping down to the weight
		y = 10 + (x - 6) * 14 // 70
		c.rect(x, y, 1, 4, S1); c.set(x, y, S2); c.set(x, y + 3, D2)
	c.ellipse(72, 34, 7, 7, B1); c.ellipse(71, 32, 4, 3, B2); c.vline(72, 24, 4, D2)
	c.rect(22, 24, 22, 6, S0); c.hline(22, 24, 22, S1)  # the pressing board
	c.outline_alpha()
	return [im], (40, 42), (70, 8), 0


def dolium(rng):
	"""A huge wine jar buried to its shoulders, lid on."""
	im, c = _img(28, 16)
	c.ellipse(14, 9, 13, 6, T0); c.ellipse(14, 8, 12, 5, T1); c.ellipse(13, 7, 8, 3, T2)
	c.ellipse(14, 8, 7, 3, P0); c.ellipse(14, 7, 6, 2, P1); c.set(14, 7, D2)
	c.outline_alpha()
	return [im], (14, 14), (22, 6), 0


def hay_cart(rng):
	im, c = _img(48, 32)
	c.ellipse(24, 12, 22, 10, O1)
	for _ in range(120):
		c.set(rng.randrange(4, 44), rng.randrange(3, 20), rng.choice((O0, O2, O1)))
	c.rect(4, 18, 40, 5, S0); c.hline(4, 18, 40, S1)
	for wx in (12, 36):
		c.ellipse(wx, 25, 6, 6, D2); c.ellipse(wx, 25, 4, 4, S0); c.set(wx, 25, D2)
	c.outline_alpha()
	return [im], (24, 30), (40, 6), 0


def lararium(rng):
	"""A little painted house-shrine for the farm's gods."""
	im, c = _img(22, 36)
	c.rect(3, 12, 16, 24, P1); c.vline(17, 12, 24, P0)
	c.rect(5, 14, 12, 12, R1); c.rect(7, 18, 2, 6, O2); c.rect(13, 18, 2, 6, O2)
	c.ellipse(11, 22, 3, 2, G1)  # the painted snake, which means luck
	for i in range(5):
		c.hline(2 + i * 2, 11 - i, 18 - i * 4, T1)
	c.rect(4, 26, 14, 2, P2); c.set(8, 25, O1); c.set(13, 25, P2)
	c.outline_alpha()
	return [im], (11, 35), (14, 4), 0


HOME_PROPS = {
	"straw_bed": straw_bed, "chamber_pot": chamber_pot, "water_jug": water_jug,
	"vine_row": vine_row, "tomb": tomb, "milestone": milestone,
	"wine_press": wine_press, "dolium": dolium, "hay_cart": hay_cart,
	"lararium": lararium,
}
