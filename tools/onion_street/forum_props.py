"""The Forum's big monuments and small things, as props (y-sorted sprites
with a collision box), so you can walk all the way round them.
Same rules as props.py: each returns (frames, feet, body, fps).
"""
import math

from PIL import Image

from pixels import *
import buildings as bd
import forum_art as fa


def _img(w: int, h: int):
	im = Image.new("RGBA", (w, h), CLEAR)
	return im, Canvas(im)


# ---------------------------------------------------------------- temples

def _ram(c: Canvas, x: int, y: int) -> None:
	"""A bronze ship's ram, seen nose on: a blade with three fins."""
	c.rect(x + 4, y, 4, 13, O0); c.vline(x + 4, y, 13, O1)
	for i, fy in enumerate((y + 2, y + 6, y + 10)):
		half = 6 - i
		c.hline(x + 6 - half, fy, half * 2, O1); c.hline(x + 6 - half, fy + 1, half * 2, D2)
		c.set(x + 6 - half, fy, O2)
	c.set(x + 5, y + 13, O0)




def temple(rng, w: int, h: int, cols: int, col_w: int, stone, capital: str,
		podium_h: int, ped_h: int, frieze, stair_frac: float = 0.7):
	"""A temple front facing us. Returns (image, canvas, podium top y)."""
	im, c = _img(w, h)
	ptop = fa.temple_front(c, 0, w, h - 1, rng, cols, col_w, stone, capital,
		podium_h, ped_h + 30, ped_h, frieze, stair_frac)
	return im, c, ptop


def castor(rng):
	"""Temple of Castor and Pollux: tall podium, eight columns, very grand."""
	im, c, ptop = temple(rng, 208, 238, 8, 10, fa.MARBLE, "corinthian", 70, 34, R1, 0.42)
	# the speakers' platform in the middle of the podium, with railings
	for x in (54, 150):
		c.vline(x, ptop + 4, 20, B0)
	fa.inscription(c, 70, ptop + 12, 20, rng, R1)
	c.outline_alpha()
	return [im], (104, 237), (200, 186), 0


def divus_julius(rng):
	"""Temple of the Deified Julius, with bronze ship rams on its platform
	and the round altar where Caesar was burned, in a niche in front."""
	im, c, ptop = temple(rng, 200, 196, 6, 12, fa.MARBLE, "ionic", 56, 32, U1, 0.0)
	# side stairs: the front is the platform for speakers
	fa.steps(c, 8, 26, ptop + 4, 195); fa.steps(c, 166, 26, ptop + 4, 195)
	for i in range(6):  # rams: bronze beaks of captured ships
		rx = 42 + i * 21
		if 84 <= rx <= 110:
			continue
		ry = ptop + 18 + (i % 2) * 14
		_ram(c, rx, ry - 3)
	# the niche with the altar
	fa.arch(c, 86, ptop + 10, 28, 195, D1)
	c.rect(91, 180, 18, 14, P1); c.hline(91, 180, 18, P2); c.ellipse(100, 180, 9, 3, P2)
	c.rect(96, 177, 8, 3, R1)  # someone's offering
	c.outline_alpha()
	return [im], (100, 195), (192, 150), 0


def vesta(rng):
	"""The round Temple of Vesta. Its fire never goes out."""
	w, h = 156, 188
	im, c = _img(w, h)
	cx, rx = w / 2, 58
	foot = h - 1
	# steps and round podium
	for i, yy in enumerate(range(foot - 6, foot - 22, -4)):  # round steps
		erx = rx + 14 - i * 3
		c.ellipse(cx, yy + 1, erx, 8, B2)
		c.ellipse(cx, yy, erx, 8, P0)
		c.ellipse(cx - 2, yy - 1, erx - 3, 7, P1)
		c.ellipse(cx - 5, yy - 2, erx - 12, 5, P2)
	c.ellipse(cx, 160, rx + 4, 10, P0)
	for xx in range(int(cx - rx - 4), int(cx + rx + 4)):  # round podium, lit on the left
		t = (xx - (cx - rx - 4)) / (2 * rx + 8)
		col = P2 if t < 0.2 else P1 if t < 0.6 else P0 if t < 0.85 else B2
		c.vline(xx, 120, 40, col)
		for yy in range(128, 160, 10):
			c.set(xx, yy, SHADE[col])
	c.ellipse(cx, 120, rx + 4, 10, P1)
	c.ellipse(cx - 2, 119, rx, 8, P2)
	# round cella wall, darker in its shade, lit on the left
	for xx in range(int(cx - rx + 8), int(cx + rx - 8)):
		t = (xx - (cx - rx + 8)) / (2 * rx - 16)
		col = P2 if t < 0.25 else P1 if t < 0.6 else P0 if t < 0.85 else B2
		c.vline(xx, 64, 56, col)
	c.rect(int(cx - 12), 78, 24, 42, O0); c.vline(int(cx), 78, 42, D2)  # bronze door
	c.rect(int(cx - 10), 80, 9, 18, O1); c.rect(int(cx + 2), 80, 9, 18, O1)
	# a ring of twenty columns: we see the front ten
	for i in range(10):
		a = math.pi * (i + 0.5) / 10
		x = cx - math.cos(a) * rx
		cw = max(4, int(8 * math.sin(a)) + 2)
		fa.column(c, int(x - cw / 2), 62, 122, cw, fa.MARBLE, "corinthian")
	# entablature ring
	c.rect(int(cx - rx - 2), 50, int(2 * rx + 4), 12, P1)
	c.rect(int(cx - rx - 2), 54, int(2 * rx + 4), 5, U1)
	for xx in range(int(cx - rx), int(cx + rx), 7):
		c.set(xx, 56, O2)
	c.hline(int(cx - rx - 3), 50, int(2 * rx + 6), P2); c.hline(int(cx - rx - 3), 61, int(2 * rx + 6), P0)
	# conical bronze-tiled roof with the smoke hole
	for yy in range(12, 52):
		t = (yy - 12) / 40
		half = 8 + t * (rx + 2)
		for xx in range(int(cx - half), int(cx + half)):
			u = (xx - (cx - half)) / (2 * half)
			col = O1 if u < 0.3 else O0 if u < 0.75 else D2
			if (yy - 12) % 5 == 4:
				col = SHADE[col]
			elif int(u * 18) % 2 == 0 and (yy % 5) == 0:
				col = LIGHT[col]
			c.set(xx, yy, col)
	c.rect(int(cx - 8), 8, 16, 5, O0); c.ellipse(cx, 8, 8, 3, OUT)
	c.rect(int(cx - 2), 2, 4, 6, O2)  # little gilt figure on top
	c.outline_alpha()
	return [im], (int(cx), foot), (128, 130), 0


def basilica_julia(rng):
	"""The Basilica Julia: two storeys of arches where the courts sit.
	Crowds inside, lawyers shouting, and gaming boards on its steps."""
	w, h = 880, 206
	im, c = _img(w, h)
	fa.roof_seen_above(c, 0, w, 0, 44, rng)
	# attic with the dedication, painted red
	c.rect(0, 44, w, 14, P1); c.hline(0, 44, w, P2); c.hline(0, 57, w, P0)
	for x in range(60, w - 60, 200):
		fa.inscription(c, x, 49, 80, rng, R1)
	bays = 18
	bw = w / bays
	for b in range(bays):  # upper storey: arcade with balustrades
		x = int(b * bw)
		c.rect(x, 58, int(bw) + 1, 58, P1)
		c.vline(x, 58, 58, P2)
		fa.arch(c, x + 10, 64, int(bw) - 20, 112, D1)
		c.rect(x + 10, 102, int(bw) - 20, 10, P0)
		for bx in range(x + 12, x + int(bw) - 10, 4):
			c.vline(bx, 103, 8, P2)
		fa.column(c, x + 2, 62, 114, 5, fa.MARBLE, "ionic")
	c.rect(0, 114, w, 8, P2); c.hline(0, 121, w, P0)
	for xx in range(0, w, 3):
		c.set(xx, 117, OUT)
	for b in range(bays):  # ground storey: arches open into the hall
		x = int(b * bw)
		c.rect(x, 122, int(bw) + 1, 70, P1)
		c.vline(x, 122, 70, P2)
		fa.arch(c, x + 9, 130, int(bw) - 18, 192, D1)
		# people inside: heads and shoulders of the crowd
		for k in range(rng.randint(1, 3)):
			px = x + 14 + rng.randrange(0, int(bw) - 28)
			col = rng.choice((P2, P2, U1, R1, O1, G1, S2))
			c.rect(px, 178, 6, 14, col); c.rect(px + 1, 172, 4, 5, rng.choice((S1, S2, S0)))
			c.hline(px + 1, 171, 4, rng.choice((OUT, D2, B1, P1)))
		fa.column(c, x + 2, 126, 192, 6, fa.MARBLE, "ionic")
	# steps up from the Forum
	fa.steps(c, 0, w, 192, 206, 4)
	c.outline_alpha()
	return [im], (w // 2, h - 1), (w - 4, 168), 0


def rostra(rng):
	"""The speakers' platform, its front bristling with bronze ship rams."""
	w, h = 248, 92
	im, c = _img(w, h)
	# platform top, seen from above
	c.rect(4, 22, w - 8, 18, P1)
	for xx in range(4, w - 4, 12):
		c.vline(xx, 22, 18, P0)
	c.hline(4, 22, w - 8, P2)
	# front wall of squared stone, with two rows of rams
	fa.ashlar(c, 4, 40, w - 8, 48, P1, rng, 22, 9)
	for row, ry in enumerate((48, 66)):
		for i in range(9):
			rx = 14 + i * 26 + row * 12
			if rx + 18 > w - 6:
				continue
			_ram(c, rx + 4, ry - 3)
	c.rect(2, 86, w - 4, 6, P0); c.hline(2, 86, w - 4, P1)
	# bronze railing along the front edge
	c.hline(4, 18, w - 8, O0); c.hline(4, 19, w - 8, O1)
	for xx in range(6, w - 6, 8):
		c.vline(xx, 19, 4, O0)
	# columns with statues on top, at both ends
	for x in (10, w - 22):
		fa.column(c, x, 0, 30, 8, fa.MARBLE, "corinthian")
	c.outline_alpha()
	return [im], (w // 2, h - 1), (w - 8, 52), 0


# ---------------------------------------------------------------- statues and trees

def rider(rng):
	"""A gilded general on a horse, on a tall base."""
	im, c = _img(70, 92)
	c.rect(10, 52, 50, 36, P1); c.vline(10, 52, 36, P2); c.vline(59, 52, 36, P0)
	c.rect(8, 50, 54, 4, P2); c.rect(8, 86, 54, 5, P0)
	c.rect(16, 60, 38, 12, R1); fa.inscription(c, 18, 64, 34, rng, O2)
	# horse: body, raised foreleg, head up
	c.rect(18, 30, 32, 12, O1); c.hline(18, 30, 32, O2); c.hline(18, 41, 32, O0)
	for lx, ly in ((20, 42), (26, 42), (44, 42)):
		c.rect(lx, ly, 3, 8, O0)
	c.rect(48, 34, 4, 3, O0); c.rect(51, 30, 3, 5, O0)  # raised leg
	c.rect(46, 18, 7, 14, O1); c.rect(50, 14, 9, 7, O1); c.set(56, 16, OUT)
	c.vline(46, 18, 12, O2); c.rect(14, 32, 4, 10, O0)
	# rider in a cloak, arm out
	c.rect(30, 16, 9, 15, O1); c.vline(30, 16, 15, O2); c.rect(31, 9, 6, 7, O2)
	c.rect(38, 18, 10, 3, O1); c.rect(24, 20, 6, 10, R1)
	c.outline_alpha()
	return [im], (35, 90), (46, 14), 0


def milestone(rng):
	"""The Golden Milestone: every road's distance starts here."""
	im, c = _img(18, 50)
	c.rect(1, 40, 16, 9, P1); c.hline(1, 40, 16, P2); c.hline(1, 48, 16, P0)
	c.rect(4, 6, 10, 34, O1); c.vline(4, 6, 34, O2); c.vline(5, 6, 34, O2)
	c.vline(12, 6, 34, O0); c.vline(13, 6, 34, D2)
	for yy in range(10, 38, 6):
		c.hline(6, yy, 5, O0)
	c.rect(2, 2, 14, 5, O2); c.hline(2, 6, 14, O0)
	c.outline_alpha()
	return [im], (9, 48), (12, 6), 0


def _leafy(c: Canvas, clumps, dark, mid, light, rng, fruit=None) -> None:
	for cx, cy, rx, ry in clumps:
		c.ellipse(cx + 1, cy + 2, rx, ry, dark)
	for cx, cy, rx, ry in clumps:
		c.ellipse(cx, cy, rx - 1, ry - 1, mid)
	for cx, cy, rx, ry in clumps:
		c.ellipse(cx - rx * 0.3, cy - ry * 0.35, rx * 0.5, ry * 0.4, light)
	w, h = c.w, c.h
	for _ in range(w * h // 6):
		x = rng.randrange(w); y = rng.randrange(h)
		if c.get(x, y) in (mid, light):
			c.set(x, y, rng.choice((dark, mid, light)))
	if fruit:
		for _ in range(10):
			x = rng.randrange(w); y = rng.randrange(h)
			if c.get(x, y) == mid:
				c.set(x, y, fruit)


def _trunk(c: Canvas, x: int, y0: int, y1: int, w: int = 4, col=S0) -> None:
	for yy in range(y0, y1):
		lean = int(2 * math.sin((yy - y0) / 9))
		c.rect(x + lean, yy, w, 1, col); c.set(x + lean, yy, S1); c.set(x + lean + w - 1, yy, D2)


def fig_tree(rng):
	im, c = _img(56, 58)
	_trunk(c, 26, 26, 57, 5)
	_leafy(c, [(28, 22, 22, 14), (14, 26, 12, 9), (42, 26, 12, 9), (28, 12, 14, 9)],
		G0, G1, G2, rng, U0)
	c.outline_alpha()
	return [im], (28, 56), (8, 5), 0


def olive_tree(rng):
	im, c = _img(50, 56)
	for x, a in ((22, 0), (26, 1)):
		_trunk(c, x, 24, 55, 3, B1 if a else S0)
	_leafy(c, [(25, 20, 20, 12), (12, 24, 10, 8), (38, 22, 10, 8), (25, 10, 12, 7)],
		G0, B2, G2, rng, OUT)
	c.outline_alpha()
	return [im], (25, 54), (8, 5), 0


def vine(rng):
	"""A vine on a little frame, with bunches of black grapes."""
	im, c = _img(40, 44)
	for x in (4, 34):
		c.rect(x, 10, 3, 33, S0); c.vline(x, 10, 33, S1)
	c.rect(2, 8, 36, 3, S1); c.hline(2, 8, 36, S2)
	_trunk(c, 19, 12, 43, 3)
	_leafy(c, [(20, 9, 18, 7), (8, 14, 6, 5), (32, 14, 6, 5)], G0, G1, G2, rng)
	for gx, gy in ((10, 18), (26, 17), (17, 15)):
		c.rect(gx, gy, 4, 4, U0); c.set(gx + 1, gy + 4, U0); c.set(gx, gy, U1); c.set(gx + 2, gy + 1, R0)
	c.outline_alpha()
	return [im], (20, 42), (34, 5), 0


# ---------------------------------------------------------------- small things

def money_table(rng):
	"""A money-changer's table: coin stacks, a balance and a strongbox."""
	im, c = _img(44, 30)
	c.rect(2, 10, 40, 4, S1); c.hline(2, 10, 40, S2); c.rect(2, 14, 40, 9, S0)
	c.rect(4, 23, 3, 5, D2); c.rect(37, 23, 3, 5, D2)
	for i, sx in enumerate((6, 11, 16, 30)):
		hgt = 2 + (i * 3) % 5
		c.rect(sx, 10 - hgt, 4, hgt, O1); c.vline(sx, 10 - hgt, hgt, O2)
		if i == 2:
			c.rect(sx, 10 - hgt, 4, hgt, B2); c.vline(sx, 10 - hgt, hgt, P2)
	c.vline(24, 1, 9, O0); c.hline(20, 2, 9, O0)  # balance
	c.set(20, 5, O1); c.set(21, 5, O1); c.set(27, 4, O1); c.set(28, 4, O1)
	c.rect(34, 4, 8, 6, D2); c.hline(34, 4, 8, O0)  # strongbox
	c.outline_alpha()
	return [im], (22, 28), (40, 6), 0


def rope_posts(rng):
	"""Two posts and a sagging red rope across the road."""
	im, c = _img(16, 76)
	for y in (2, 64):
		c.rect(5, y, 5, 10, O0); c.vline(5, y, 10, O1); c.rect(4, y - 2, 7, 3, O1)
	for yy in range(8, 66):
		sag = int(4 * math.sin((yy - 8) / 58 * math.pi))
		c.set(9 + sag, yy, R1); c.set(10 + sag, yy, R0)
	c.outline_alpha()
	return [im], (8, 74), (8, 72), 0


def seated_crowd(rng):
	"""Folding stools and a cushion: where a lawyer's fans sit."""
	im, c = _img(38, 16)
	for sx in (2, 14, 26):
		c.rect(sx, 6, 10, 3, R1 if sx == 14 else S1); c.hline(sx, 6, 10, LIGHT[R1 if sx == 14 else S1])
		c.set(sx + 1, 9, D2); c.set(sx + 8, 9, D2); c.set(sx + 2, 10, D2); c.set(sx + 7, 10, D2)
		c.set(sx + 3, 11, D2); c.set(sx + 6, 11, D2)
	c.outline_alpha()
	return [im], (19, 13), (34, 4), 0


FORUM_PROPS = {
	"castor_temple": castor, "divus_julius": divus_julius, "vesta_temple": vesta,
	"basilica_julia": basilica_julia, "rostra": rostra, "rider_statue": rider,
	"golden_milestone": milestone, "fig_tree": fig_tree, "olive_tree": olive_tree,
	"vine": vine, "money_table": money_table, "rope_posts": rope_posts,
	"stools": seated_crowd,
}
