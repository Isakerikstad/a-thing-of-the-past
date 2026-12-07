"""Prop sprites: fountain, shrine, trees, stalls, crates and small life.

Every prop is a function that returns (frames, feet, body, fps):
  frames  list of PIL images (all the same size)
  feet    (x, y) inside the image where the prop touches the ground
  body    (w, h) of the collision box centred on the feet, or None
  fps     animation speed, 0 for a still image
"""
import math
import random

from PIL import Image

from pixels import *
import buildings as bd


def _img(w: int, h: int):
	im = Image.new("RGBA", (w, h), CLEAR)
	return im, Canvas(im)


def fountain(rng):
	frames = []
	for f in range(3):
		im, c = _img(84, 64)
		# basin of four big basalt slabs: rim seen from above, front face below
		c.rect(4, 28, 76, 26, B1)
		c.rect(4, 28, 76, 4, B2); c.vline(4, 28, 26, B2); c.vline(5, 28, 26, B2)
		c.rect(10, 32, 64, 14, U0)
		c.rect(11, 34, 62, 12, U1)
		c.hline(10, 32, 64, OUT); c.vline(10, 32, 14, OUT)
		for i in range(10):
			gx = 13 + (i * 11 + f * 4) % 56; gy = 35 + (i * 5 + f * 2) % 10
			c.hline(gx, gy, 3 + i % 2, U2)
		c.rect(4, 46, 76, 10, B0)
		c.hline(4, 46, 76, B1); c.hline(4, 47, 76, B2)
		for jx in (23, 42, 61):
			c.vline(jx, 47, 9, OUT); c.vline(jx, 28, 4, B0)
		c.rect(6, 48, 3, 8, B1)
		for jx in range(8, 78, 9):  # worn chips on the front
			c.set(jx, 51 + jx % 3, B1)
		# carved pillar with a satyr's face, spouting water
		c.rect(34, 4, 16, 28, B1); c.vline(34, 4, 28, B2); c.vline(49, 4, 28, B0)
		c.rect(32, 1, 20, 4, B2); c.hline(32, 4, 20, B0)
		c.rect(37, 9, 10, 11, B2); c.vline(46, 9, 11, B1)
		c.set(38, 8, B2); c.set(45, 8, B2)
		c.set(39, 12, OUT); c.set(43, 12, OUT); c.hline(39, 11, 2, B1); c.hline(43, 11, 2, B1)
		c.hline(40, 15, 4, B0); c.rect(40, 17, 4, 2, OUT)
		for i in range(12):  # stream arcing into the basin
			sx = 41 + i // 4; sy = 19 + i
			c.set(sx, sy, U2 if (i + f) % 3 else P2)
			c.set(sx + 1, sy, U1)
		for i, r in enumerate((3, 6, 9)):
			rr = r + f * 2
			c.set(42 - rr, 32 + i % 2, U2); c.set(43 + rr, 32 + i % 2, U2)
			c.set(42 - rr + 1, 32 + i % 2, U2)
		c.hline(26, 56, 16, U1); c.hline(30, 57, 8, U1)
		c.outline_alpha()
		frames.append(im)
	return frames, (42, 57), (72, 14), 6


def shrine(rng):
	frames = []
	for f in range(2):
		im, c = _img(48, 66)
		# podium
		c.rect(4, 44, 40, 16, P1); c.hline(4, 44, 40, P2); c.vline(4, 44, 16, P2)
		c.vline(43, 44, 16, P0); c.rect(4, 54, 40, 6, R1); c.hline(4, 54, 40, R0)
		# painted back wall: red with two snakes and a little genius
		c.rect(9, 18, 30, 26, R1)
		for i in range(26):
			yy = 40 - i // 2
			c.set(12 + int(3 + 2 * math.sin(i / 2.0)), yy, G2)
			c.set(35 - int(3 + 2 * math.sin(i / 2.0)), yy, O2)
		c.rect(22, 24, 4, 3, S2); c.rect(21, 27, 6, 9, P2); c.vline(26, 27, 9, P0)
		c.set(23, 25, OUT)
		# columns and pediment
		for cx in (6, 38):
			c.rect(cx, 18, 4, 26, P2); c.vline(cx + 3, 18, 26, P0)
			c.rect(cx - 1, 16, 6, 2, P1)
		for i in range(10):
			c.hline(3 + i * 2, 14 - i, 42 - i * 4, T1 if i else T0)
			c.set(3 + i * 2, 14 - i, T2)
		c.hline(3, 15, 42, P2)
		# altar with offerings and a flame
		c.rect(17, 48, 14, 10, P2); c.vline(30, 48, 10, P0); c.hline(17, 48, 14, P1)
		c.rect(15, 46, 18, 2, P1)
		c.set(18, 45, O1); c.set(19, 45, G2); c.set(29, 45, R1)
		fl = [(23, 44, R1), (24, 44, O1), (24, 43, O2), (23 + f, 42, O2), (24 - f, 41, O1)]
		for fx, fy, col in fl:
			c.set(fx, fy, col)
		c.outline_alpha()
		frames.append(im)
	return frames, (24, 60), (40, 10), 3


def umbrella_pine(rng):
	im, c = _img(88, 100)
	# trunk, leaning
	for yy in range(40, 99):
		t = (99 - yy) / 59
		cx = 44 + int(6 * math.sin(t * 2.2))
		w = 6 if yy > 80 else 4
		c.rect(cx - w // 2, yy, w, 1, S0)
		c.set(cx - w // 2, yy, S1); c.set(cx + w // 2 - 1, yy, D2)
	c.rect(36, 52, 10, 2, S0); c.rect(48, 46, 12, 2, S0)
	# flat, clumpy canopy
	clumps = [(44, 30, 34, 14), (22, 34, 16, 10), (66, 34, 16, 10), (34, 22, 18, 10),
		(56, 22, 18, 10), (44, 18, 14, 8)]
	for cx, cy, rx, ry in clumps:
		c.ellipse(cx + 1, cy + 3, rx, ry, G0)
	for cx, cy, rx, ry in clumps:
		c.ellipse(cx, cy, rx - 1, ry - 1, G1)
	for cx, cy, rx, ry in clumps:
		c.ellipse(cx - rx * 0.25, cy - ry * 0.35, rx * 0.55, ry * 0.4, G2)
	for _ in range(220):
		x = rng.randrange(8, 80); y = rng.randrange(8, 46)
		if c.get(x, y) in (G1, G2):
			c.set(x, y, rng.choice((G0, G1, G2, G1)))
	for _ in range(5):
		x = rng.randrange(20, 70); y = rng.randrange(28, 42)
		if c.get(x, y) == G0:
			c.set(x, y, S0)
	c.outline_alpha()
	return [im], (44, 98), (10, 6), 0


def cypress(rng):
	im, c = _img(18, 52)
	for yy in range(2, 46):
		t = (yy - 2) / 44
		half = 1 + int(7 * math.sin(min(1.0, t * 1.15) * math.pi * 0.62))
		c.hline(9 - half, yy, half * 2, G0)
		c.hline(9 - half, yy, max(1, half - 1), G1)
		if yy % 3 == 0:
			c.set(9 - half + 1, yy, G2)
	c.rect(8, 46, 3, 5, S0)
	c.outline_alpha()
	return [im], (9, 51), (6, 4), 0


def statue(rng):
	im, c = _img(26, 62)
	# pedestal with a painted band
	c.rect(3, 36, 20, 24, P1); c.vline(3, 36, 24, P2); c.vline(22, 36, 24, P0)
	c.rect(1, 34, 24, 3, P2); c.hline(1, 36, 24, P0); c.rect(1, 58, 24, 3, P0)
	c.rect(5, 42, 16, 8, R1); bd.graffiti(c, 6, 44, 4, rng, O2)
	# a pompous local benefactor in a painted toga, one arm raised
	c.rect(9, 6, 7, 6, S1); c.vline(9, 6, 6, S2); c.hline(9, 5, 7, D2)
	c.set(11, 8, OUT); c.set(14, 8, OUT)
	c.rect(7, 12, 11, 22, P2); c.vline(17, 12, 22, P1)
	for yy in range(14, 33, 3):
		c.set(8 + (yy % 4), yy, P1)
	c.vline(7, 12, 22, R1)
	c.rect(17, 4, 2, 9, S1); c.rect(17, 2, 3, 3, S2)
	c.rect(8, 33, 4, 2, S0); c.rect(13, 33, 4, 2, S0)
	# a pigeon on his head
	c.rect(10, 2, 5, 3, B2); c.set(14, 1, B2); c.set(15, 1, O1); c.set(10, 3, B1)
	c.outline_alpha()
	return [im], (13, 60), (20, 8), 0


def market_stall(rng, goods: str):
	im, c = _img(60, 50)
	col_a, col_b = (R1, P2) if goods == "onions" else (U1, P2)
	# poles
	for px in (4, 54):
		c.rect(px, 8, 2, 38, S0); c.set(px, 8, S1)
	# table
	c.rect(2, 30, 56, 4, S1); c.hline(2, 30, 56, S2); c.rect(2, 34, 56, 10, S0)
	for lx in range(6, 56, 8):
		c.vline(lx, 34, 10, D2)
	c.rect(4, 44, 3, 4, D2); c.rect(52, 44, 3, 4, D2)
	# goods on the table
	for i in range(40):
		gx = 5 + (i * 13) % 50; gy = 26 + (i * 7) % 5
		if goods == "onions":
			col = rng.choice((O1, O1, S1, R1, P2))
			c.rect(gx, gy, 3, 3, col); c.set(gx, gy, LIGHT[col]); c.set(gx + 1, gy - 1, G1)
		else:
			col = rng.choice((B2, U2, B2, P1))
			c.rect(gx, gy + 1, 5, 2, col); c.set(gx + 5, gy + 1, SHADE[col]); c.set(gx, gy + 1, OUT)
	if goods == "onions":  # braids of garlic hanging from the pole
		for yy in range(14, 28, 3):
			c.rect(7, yy, 3, 3, P2); c.set(9, yy + 2, P0)
	else:
		c.rect(40, 36, 12, 8, O0); c.hline(40, 36, 12, O1)
	# striped awning
	for xx in range(0, 60):
		col = col_a if (xx // 5) % 2 == 0 else col_b
		c.vline(xx, 4, 8, col); c.set(xx, 4, LIGHT[col])
		c.set(xx, 12 if xx % 5 in (1, 2, 3) else 11, SHADE[col])
	c.outline_alpha()
	return [im], (30, 47), (56, 8), 0


def lamp_stall(rng):
	im, c = _img(72, 44)
	c.rect(2, 22, 68, 4, S1); c.hline(2, 22, 68, S2); c.rect(2, 26, 68, 12, S0)
	for lx in range(6, 68, 9):
		c.vline(lx, 26, 12, D2)
	c.rect(4, 38, 3, 4, D2); c.rect(64, 38, 3, 4, D2)
	# rows of clay lamps; two hundred of them would not fit
	for row in range(3):
		for i in range(11):
			lx = 5 + i * 6 + (row % 2) * 2; ly = 21 - row * 3
			bd.lamp_item(c, lx, ly, rng)
	# a sign on a pole with a painted lamp, and a crate of unsold stock
	c.rect(66, 2, 2, 20, S0)
	c.rect(54, 2, 16, 10, P2); c.outline_rect(54, 2, 16, 10, R1)
	c.rect(57, 5, 8, 3, O1); c.set(65, 6, O1); c.set(66, 5, R1)
	c.rect(8, 30, 14, 8, O0); c.hline(8, 30, 14, O1)
	for i in range(3):
		bd.lamp_item(c, 10 + i * 4, 30, rng)
	c.outline_alpha()
	return [im], (36, 41), (68, 8), 0


def crates(rng):
	im, c = _img(20, 24)
	for (x, y) in ((1, 10), (9, 12), (4, 1)):
		c.rect(x, y, 10, 10, S1); c.outline_rect(x, y, 10, 10, D2)
		c.hline(x + 1, y + 1, 8, S2); c.vline(x + 9, y + 1, 8, S0)
		for i in range(8):
			c.set(x + 1 + i, y + 1 + i, S0)
	c.outline_alpha()
	return [im], (10, 22), (18, 6), 0


def amphora_stack(rng):
	im, c = _img(30, 22)
	for i, x in enumerate((2, 8, 14, 20)):
		bd.amphora(c, x, 20, (T1, T2, S1, T1)[i])
	for x in (5, 11, 17):
		bd.amphora(c, x, 12, (T2, T1, S1)[x % 3])
	c.outline_alpha()
	return [im], (15, 20), (26, 6), 0


def sacks(rng):
	im, c = _img(22, 14)
	for x in (2, 10):
		c.ellipse(x + 5, 8, 5, 5, P0); c.ellipse(x + 4, 7, 4, 4, P1)
		c.set(x + 2, 4, P2); c.hline(x + 3, 3, 3, S0)
	c.outline_alpha()
	return [im], (11, 12), (20, 6), 0


def bench(rng):
	im, c = _img(34, 14)
	c.rect(1, 2, 32, 5, P1); c.hline(1, 2, 32, P2); c.hline(1, 6, 32, P0)
	for lx in (3, 27):
		c.rect(lx, 7, 4, 5, P0); c.vline(lx, 7, 5, P1)
	c.outline_alpha()
	return [im], (17, 12), (30, 4), 0


def potted_bay(rng):
	im, c = _img(16, 28)
	c.rect(3, 18, 10, 8, T1); c.hline(2, 18, 12, T2); c.vline(12, 18, 8, T0)
	c.ellipse(8, 10, 7, 8, G0); c.ellipse(7, 9, 6, 7, G1); c.ellipse(6, 7, 3, 3, G2)
	c.outline_alpha()
	return [im], (8, 26), (10, 4), 0


def cat(rng):
	im, c = _img(12, 9)
	c.rect(2, 3, 7, 4, O0); c.rect(7, 1, 4, 4, O0)
	c.set(7, 0, O0); c.set(10, 0, O0); c.set(8, 2, OUT); c.set(10, 2, OUT)
	c.hline(2, 3, 5, O1); c.vline(1, 2, 3, O0); c.set(0, 2, O0)
	c.outline_alpha()
	return [im], (6, 8), None, 0


def pigeons(rng):
	im, c = _img(18, 8)
	for x, y in ((1, 3), (8, 1), (12, 4)):
		c.rect(x, y + 1, 4, 2, B2); c.rect(x + 3, y, 2, 2, B1)
		c.set(x + 5, y + 1, O1); c.set(x, y + 1, B1)
	c.outline_alpha()
	return [im], (9, 7), None, 0


def dog(rng):
	im, c = _img(20, 10)
	c.ellipse(9, 6, 7, 3, S1); c.ellipse(9, 5, 6, 2, S2)
	c.rect(14, 3, 5, 4, S1); c.set(18, 5, OUT); c.set(15, 2, S0); c.set(16, 4, OUT)
	c.hline(2, 7, 3, S0)
	c.outline_alpha()
	return [im], (10, 9), None, 0


def dung_heap(rng):
	im, c = _img(18, 14)
	c.ellipse(9, 9, 8, 4, D2); c.ellipse(8, 8, 6, 3, S0); c.set(6, 6, S1)
	c.set(9, 6, G1); c.set(12, 7, G0)
	for fx, fy in ((4, 2), (11, 1), (14, 3)):
		c.set(fx, fy, OUT)
	c.outline_alpha()
	return [im], (9, 12), (14, 4), 0


def pergola_post(rng):
	im, c = _img(6, 40)
	c.rect(1, 0, 4, 38, S0); c.vline(1, 0, 38, S1); c.vline(4, 0, 38, D2)
	for yy in range(4, 36, 5):
		c.set(2, yy, G1); c.set(3, yy + 1, G0)
	c.outline_alpha()
	return [im], (3, 38), (4, 4), 0


PROPS = {
	"fountain": fountain, "shrine": shrine, "umbrella_pine": umbrella_pine,
	"cypress": cypress, "statue": statue,
	"onion_stall": lambda r: market_stall(r, "onions"),
	"fish_stall": lambda r: market_stall(r, "fish"),
	"lamp_stall": lamp_stall, "crates": crates, "amphora_stack": amphora_stack,
	"sacks": sacks, "bench": bench, "potted_bay": potted_bay, "cat": cat,
	"pigeons": pigeons, "dog": dog, "dung_heap": dung_heap,
	"pergola_post": pergola_post,
}

from city_props import CITY_PROPS
PROPS.update(CITY_PROPS)
from forum_props import FORUM_PROPS
PROPS.update(FORUM_PROPS)
from home_props import HOME_PROPS
PROPS.update(HOME_PROPS)
from southeast_props import SOUTHEAST_PROPS
PROPS.update(SOUTHEAST_PROPS)
from hospital_props import HOSPITAL_PROPS
PROPS.update(HOSPITAL_PROPS)
from castra_props import CASTRA_PROPS
PROPS.update(CASTRA_PROPS)
from curia_props import CURIA_PROPS
PROPS.update(CURIA_PROPS)
from justice_props import JUSTICE_PROPS
PROPS.update(JUSTICE_PROPS)
from bakery_props import BAKERY_PROPS
PROPS.update(BAKERY_PROPS)


def ground_shadow(c: Canvas, name: str, x: int, y: int, w: int) -> None:
	"""Shadow on the ground, falling down-right (light from the upper left)."""
	if name == "umbrella_pine":
		c.shade_ellipse(x + 10, y - 2, 34, 9, 1, True)
		c.shade_ellipse(x + 4, y, 5, 2, 1)
	elif name in ("cat", "pigeons", "dolium", "boat"):
		return
	else:
		c.shade_ellipse(x + 3, y, w / 2 + 2, 3, 1, True)
