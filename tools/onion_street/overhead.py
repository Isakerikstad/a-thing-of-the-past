"""Overhead layer: things the player walks under (vine pergola, washing lines)."""
import random

from pixels import *
from layout import *
from buildings import CLOTHES, roof_band


def pergola(c: Canvas, x: int, y: int, w: int, h: int, rng) -> None:
	for bx in (x + 4, x + w - 8):
		c.rect(bx, y, 4, h, S0); c.vline(bx, y, h, S1); c.vline(bx + 3, y, h, D2)
	for by in range(y + 6, y + h, 12):
		c.rect(x, by, w, 2, S0); c.hline(x, by, w, S1)
	# vines: clumps of leaves, leaving gaps so the player stays visible
	for _ in range(w * h // 55):
		cx = rng.randrange(x, x + w); cy = rng.randrange(y, y + h)
		r = rng.uniform(2.5, 5)
		c.ellipse(cx + 1, cy + 1, r, r * 0.8, G0)
		c.ellipse(cx, cy, r - 0.5, r * 0.7, G1)
		c.set(int(cx - 1), int(cy - 1), G2)
	for _ in range(w * h // 500):  # bunches of grapes
		gx = rng.randrange(x + 4, x + w - 4); gy = rng.randrange(y + 4, y + h - 6)
		for i, row in enumerate((3, 2, 1)):
			for j in range(row):
				c.set(gx + j + i // 2, gy + i, D1 if (i + j) % 2 else R0)


def lane_line(c: Canvas, x1: int, x2: int, rng) -> None:
	"""A washing line strung across the back lane, north to south."""
	y1, y2 = LANE_Y0 - 26, LANE_Y1 + 6
	n = y2 - y1
	pts = []
	for i in range(n + 1):
		t = i / n
		sag = 6 * (1 - (2 * t - 1) ** 2)
		pts.append((int(x1 + (x2 - x1) * t + sag), y1 + i))
	for px, py in pts:
		c.set(px, py, OUT); c.set(px + 1, py, P1)
	i = rng.randint(6, 12)
	while i < n - 10:
		px, py = pts[i]
		gw = rng.randint(10, 14); gh = rng.randint(7, 10)
		col = rng.choice(CLOTHES)
		gx = px - gw // 2
		c.rect(gx - 1, py - 1, gw + 2, gh + 2, OUT)
		c.rect(gx, py, gw, gh, col)
		c.hline(gx, py, gw, LIGHT[col]); c.vline(gx + gw - 1, py, gh, SHADE[col])
		c.hline(gx, py + gh - 1, gw, SHADE[col])
		for k in range(2, gh - 1, 2):  # folds
			c.set(gx + 2 + (k % 4), py + k, SHADE[col])
		i += gh + rng.randint(4, 9)


def paint_overhead(c: Canvas, rng: random.Random) -> None:
	pergola(c, *PERGOLA, rng)
	# the houses bridge the passage south: you walk under them
	roof_band(c, ARCH_X0 - 1, ARCH_X1 - ARCH_X0 + 2, BOTTOM_Y0 + 14, BOTTOM_Y0 + 40, rng)
	for xx in range(ARCH_X0, ARCH_X1):
		c.set(xx, BOTTOM_Y0 + 40, OUT)
	for x1, x2 in LANE_LINES:
		lane_line(c, x1, x2, rng)
