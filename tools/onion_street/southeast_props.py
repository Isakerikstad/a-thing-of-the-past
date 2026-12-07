"""Props for the new places: the amphitheatre square, the baths, the
gladiator school and the river. Same rules as props.py: each returns
(frames, feet, body, fps)."""
from PIL import Image

from pixels import *


def _img(w: int, h: int):
	im = Image.new("RGBA", (w, h), CLEAR)
	return im, Canvas(im)


def meta_sudans(rng):
	"""The Meta Sudans: a tall brick cone that 'sweats' water into a round basin."""
	frames = []
	for f in range(3):
		im, c = _img(72, 96)
		c.ellipse(36, 80, 34, 12, B1); c.ellipse(36, 78, 34, 11, B2)
		c.ellipse(36, 78, 29, 8, U0); c.ellipse(36, 79, 27, 6, U1)
		for i in range(8):
			gx = 14 + (i * 13 + f * 5) % 44
			c.hline(gx, 76 + (i * 3 + f) % 6, 3, U2)
		c.rect(2, 82, 68, 8, B0); c.hline(2, 82, 68, B1)
		for y in range(8, 78):  # the cone, wider at the bottom
			half = 3 + (y - 8) * 11 // 70
			c.hline(36 - half, y, half * 2, T1)
			c.set(36 - half, y, T2); c.set(36 + half - 1, y, T0)
			if y % 6 == 0:
				c.hline(36 - half, y, half * 2, T0)
		c.ellipse(36, 7, 4, 3, O1); c.set(35, 5, O2)
		for i in range(14):  # water sweating down the cone
			sy = 10 + (i * 5 + f * 3) % 66
			half = 3 + (sy - 8) * 11 // 70
			c.set(36 - half + (i * 7) % (half * 2), sy, U2)
		c.outline_alpha()
		frames.append(im)
	return frames, (36, 90), (60, 14), 4


def colossus(rng):
	"""The Colossus: a bronze Sun god, ten times a man, on a tall base."""
	im, c = _img(60, 150)
	c.rect(8, 112, 44, 36, P1); c.hline(8, 112, 44, P2); c.vline(8, 112, 36, P2)
	c.vline(51, 112, 36, P0); c.rect(6, 108, 48, 5, P2); c.rect(6, 145, 48, 4, P0)
	for x in range(14, 46, 6):
		c.set(x, 128, R1); c.set(x + 1, 128, R1)
	# legs, body, an arm on a rudder, a crown of sun rays
	c.rect(20, 76, 7, 32, O0); c.rect(33, 76, 7, 32, O0)
	c.vline(20, 76, 32, O1); c.vline(33, 76, 32, O1)
	c.rect(18, 36, 24, 42, O1); c.vline(18, 36, 42, O2); c.vline(41, 36, 42, O0)
	c.rect(18, 60, 24, 4, O0)
	c.rect(42, 40, 5, 26, O0); c.rect(46, 64, 3, 44, S0)
	c.rect(12, 30, 6, 10, O1); c.rect(10, 18, 5, 14, O1)   # raised arm
	c.ellipse(30, 26, 7, 8, O1); c.set(27, 25, OUT); c.set(32, 25, OUT)
	for i, (dx, dy) in enumerate(((-12, -6), (-9, -12), (-4, -15), (2, -16), (8, -13), (11, -7))):
		c.vline(30 + dx, 14 + dy if dy > -14 else 10, 6, O2)
	c.outline_alpha()
	return [im], (30, 148), (44, 12), 0


def palus(rng):
	"""A training post, hacked to bits by recruits."""
	im, c = _img(12, 34)
	c.rect(3, 2, 6, 30, S1); c.vline(3, 2, 30, S2); c.vline(8, 2, 30, S0)
	for y in (8, 13, 19, 24):
		c.hline(4, y, 3, D2); c.set(7, y + 1, S0)
	c.rect(1, 30, 10, 3, S0)
	c.outline_alpha()
	return [im], (6, 33), (8, 4), 0


def weapon_rack(rng):
	"""Wooden swords and wicker shields. Real ones are locked up."""
	im, c = _img(40, 30)
	c.rect(2, 6, 36, 3, S0); c.rect(2, 24, 36, 3, S0)
	c.vline(3, 4, 25, S1); c.vline(36, 4, 25, S1)
	for x in range(7, 22, 5):
		c.rect(x, 2, 2, 22, S2); c.hline(x - 1, 8, 4, S0)
	c.ellipse(29, 15, 6, 9, O0); c.ellipse(29, 15, 5, 8, O1); c.vline(29, 7, 17, S0)
	c.outline_alpha()
	return [im], (20, 29), (34, 5), 0


def boat(rng):
	"""A river barge, low and broad, loaded with jars of oil."""
	frames = []
	for f in range(2):
		im, c = _img(96, 40)
		b = f  # it rocks a little
		c.rect(4, 20 + b, 88, 12, S0); c.hline(4, 20 + b, 88, S1)
		c.rect(8, 32 + b, 80, 3, D2)
		for x in (4, 5, 6, 89, 90, 91):
			c.vline(x, 14 + b, 8, S0)
		for x in range(14, 80, 9):  # amphorae standing in the hold
			c.ellipse(x, 16 + b, 3, 5, T1); c.vline(x, 9 + b, 3, T0); c.set(x - 1, 14 + b, T2)
		c.rect(80, 2 + b, 2, 20, S1)  # towing mast
		c.hline(81, 3 + b, 12, P1)
		c.outline_alpha()
		frames.append(im)
	return frames, (48, 36), (), 2


def amphora_heap(rng):
	"""Broken oil jars, thrown on a heap. The heap is getting to be a hill."""
	im, c = _img(70, 36)
	c.ellipse(35, 26, 34, 10, T0)
	for _ in range(220):
		x, y = rng.randrange(4, 66), rng.randrange(8, 34)
		if ((x - 35) / 34) ** 2 + ((y - 30) / 22) ** 2 < 1:
			c.set(x, y, rng.choice((T0, T1, T1, T2, S1, D2)))
	c.outline_alpha()
	return [im], (35, 35), (60, 8), 0


def bath_bench(rng):
	"""A marble bench along the wall, warm from the furnace under the floor."""
	im, c = _img(48, 14)
	c.rect(1, 2, 46, 5, P2); c.rect(1, 7, 46, 5, P0); c.hline(1, 6, 46, P1)
	c.rect(3, 9, 4, 4, B2); c.rect(41, 9, 4, 4, B2)
	c.outline_alpha()
	return [im], (24, 13), (44, 4), 0


def oil_flasks(rng):
	"""A strigil, oil flasks and a towel: everything you need to scrape clean."""
	im, c = _img(24, 14)
	c.rect(1, 6, 22, 7, P1); c.hline(1, 6, 22, P2)
	c.ellipse(6, 4, 3, 3, U1); c.set(5, 3, U2); c.vline(6, 0, 2, U0)
	c.ellipse(12, 4, 2, 3, O1)
	for i in range(6):  # the curved bronze scraper
		c.set(15 + i, 3 + abs(i - 2) // 2, O0)
	c.outline_alpha()
	return [im], (12, 13), (20, 4), 0


def furnace(rng):
	"""The bath furnace mouth, roaring. A boy feeds it all day."""
	frames = []
	for f in range(3):
		im, c = _img(34, 30)
		c.rect(1, 4, 32, 25, B1); c.hline(1, 4, 32, B2)
		c.ellipse(17, 20, 10, 9, OUT); c.rect(7, 20, 21, 9, OUT)
		for i in range(10):
			fx = 10 + (i * 5 + f * 3) % 15
			c.vline(fx, 18 + (i + f) % 5, 5, (O2, O1, R1)[(i + f) % 3])
		c.outline_alpha()
		frames.append(im)
	return frames, (17, 29), (30, 6), 6


def mooring_post(rng):
	im, c = _img(10, 16)
	c.rect(2, 3, 6, 12, B1); c.vline(2, 3, 12, B2); c.ellipse(5, 3, 3, 2, B2)
	c.hline(1, 8, 8, S1)
	c.outline_alpha()
	return [im], (5, 15), (8, 4), 0


SOUTHEAST_PROPS = {
	"meta_sudans": meta_sudans, "colossus": colossus, "palus": palus,
	"weapon_rack": weapon_rack, "boat": boat, "amphora_heap": amphora_heap,
	"bath_bench": bath_bench, "oil_flasks": oil_flasks, "furnace": furnace,
	"mooring_post": mooring_post,
}
