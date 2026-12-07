"""Ground layer: basalt road, travertine sidewalks, square slabs, dirt lane."""
import math
import random

from pixels import *
from layout import *


def polygonal_paving(c: Canvas, x0: int, y0: int, x1: int, y1: int,
		rng: random.Random, step: int = 9) -> None:
	"""Roman basalt road: irregular polygon stones with dark joints."""
	seeds = {}
	for gy in range(y0 // step - 1, y1 // step + 2):
		for gx in range(x0 // step - 1, x1 // step + 2):
			sx = gx * step + rng.uniform(1.5, step - 1.5)
			sy = gy * step + rng.uniform(1.5, step - 1.5)
			roll = rng.random()
			base = B0 if roll < 0.08 else B1
			seeds[(gx, gy)] = (sx, sy, base, rng.random())
	w, h = x1 - x0, y1 - y0
	cell = [[None] * w for _ in range(h)]
	gap = [[False] * w for _ in range(h)]
	for yy in range(h):
		for xx in range(w):
			px, py = x0 + xx + 0.5, y0 + yy + 0.5
			gx, gy = int(px // step), int(py // step)
			best = (1e9, None); second = 1e9
			for dy in (-1, 0, 1):
				for dx in (-1, 0, 1):
					s = seeds.get((gx + dx, gy + dy))
					if s is None:
						continue
					d = math.hypot(px - s[0], py - s[1])
					if d < best[0]:
						second = best[0]
						best = (d, s)
					elif d < second:
						second = d
			cell[yy][xx] = best[1]
			gap[yy][xx] = (second - best[0]) < 1.1
	for yy in range(h):
		for xx in range(w):
			s = cell[yy][xx]
			base = s[2]
			if gap[yy][xx]:
				col = OUT if base == B0 else B0
			else:
				col = base
				up = gap[yy - 1][xx] if yy > 0 else False
				left = gap[yy][xx - 1] if xx > 0 else False
				down = gap[yy + 1][xx] if yy < h - 1 else False
				right = gap[yy][xx + 1] if xx < w - 1 else False
				if up or left:
					col = LIGHT[base]
				elif (down or right) and s[3] < 0.6:
					col = SHADE[base]
				elif s[3] > 0.82 and (xx * 7 + yy * 3) % 11 == 0:
					col = LIGHT[base]
			c.set(x0 + xx, y0 + yy, col)


def slabs(c: Canvas, x0: int, y0: int, x1: int, y1: int, rng: random.Random,
		row_h: int, wmin: int, wmax: int, base=P1) -> None:
	"""Rectangular stone slabs in running bond."""
	hi, joint = LIGHT[base], SHADE[base]
	y = y0
	while y < y1:
		hh = min(row_h, y1 - y)
		x = x0 - rng.randrange(wmin)
		while x < x1:
			ww = rng.randint(wmin, wmax)
			tint = base if rng.random() > 0.08 else SHADE[base]
			for yy in range(y, y + hh):
				for xx in range(max(x, x0), min(x + ww, x1)):
					col = tint
					if yy == y + hh - 1 or xx == x + ww - 1:
						col = joint if tint == base else SHADE[joint]
					elif yy == y or xx == x:
						col = hi if tint == base else base
					c.set(xx, yy, col)
			# wear and chips
			for _ in range(ww * hh // 40):
				sx = rng.randrange(max(x, x0), max(max(x, x0) + 1, min(x + ww - 1, x1)))
				sy = rng.randrange(y + 1, max(y + 2, y + hh - 1))
				c.set(sx, sy, joint if rng.random() < 0.7 else hi)
			x += ww
		y += hh


def brick_field(c: Canvas, x0: int, y0: int, x1: int, y1: int, rng) -> None:
	"""Basket-weave brick paving framed by a travertine kerb."""
	c.rect(x0 - 3, y0 - 3, x1 - x0 + 6, y1 - y0 + 6, P2)
	c.hline(x0 - 3, y1 + 2, x1 - x0 + 6, P0); c.vline(x1 + 2, y0 - 3, y1 - y0 + 6, P0)
	tints = {}
	for yy in range(y0, y1):
		for xx in range(x0, x1):
			u, v = xx - x0, yy - y0
			bx, by = u // 8, v // 8
			if (bx + by) % 2 == 0:
				key = (bx, by, (v % 8) // 4); lu, lv, lw, lh = u % 8, v % 4, 8, 4
			else:
				key = (bx, by, (u % 8) // 4, 1); lu, lv, lw, lh = u % 4, v % 8, 4, 8
			if key not in tints:
				r = rng.random()
				tints[key] = T2 if r < 0.12 else (T0 if r < 0.2 else T1)
			base = tints[key]
			if lu == lw - 1 or lv == lh - 1:
				col = D2 if base == T0 else T0
			elif lu == 0 or lv == 0:
				col = LIGHT[base]
			else:
				col = base
			c.set(xx, yy, col)
	ambient_strip(c, x0, x1, y0, 1)


def ambient_strip(c: Canvas, x0: int, x1: int, y: int, rows: int) -> None:
	"""Soft shadow along the foot of a wall."""
	for i in range(rows):
		for xx in range(x0, x1):
			if i == 0 or (i == 1 and xx % 2 == 0) or (i == 2 and xx % 4 == 0):
				c.shade(xx, y + i)


def dirt(c: Canvas, x0: int, y0: int, x1: int, y1: int, rng: random.Random) -> None:
	c.rect(x0, y0, x1 - x0, y1 - y0, S0)
	c.speckle(x0, y0, x1 - x0, y1 - y0, rng, 0.10, lambda x, y: c.set(x, y, S1))
	c.speckle(x0, y0, x1 - x0, y1 - y0, rng, 0.10, lambda x, y: c.set(x, y, D2))
	# embedded cobbles
	for _ in range((x1 - x0) * (y1 - y0) // 220):
		cx = rng.uniform(x0, x1); cy = rng.uniform(y0 + 2, y1 - 2)
		rx = rng.uniform(1.6, 3.4); ry = rx * rng.uniform(0.6, 0.9)
		c.ellipse(cx + 0.6, cy + 0.8, rx, ry, D2)
		col = rng.choice((B1, P0, P0, S1))
		c.ellipse(cx, cy, rx, ry, col)
		c.set(int(cx - rx / 2), int(cy - ry / 2), LIGHT[col])


def puddle(c: Canvas, cx: float, cy: float, rx: float, ry: float) -> None:
	c.ellipse(cx, cy + 1, rx + 1, ry, D2)
	c.ellipse(cx, cy, rx, ry, U0)
	c.ellipse(cx + rx * 0.15, cy + ry * 0.2, rx * 0.7, ry * 0.55, U1)
	c.hline(int(cx - rx * 0.4), int(cy - ry * 0.2), max(2, int(rx * 0.5)), U2)
	c.set(int(cx + rx * 0.3), int(cy + ry * 0.3), U2)


def tuft(c: Canvas, x: int, y: int, rng: random.Random) -> None:
	c.set(x, y, G0); c.set(x - 1, y, G0); c.set(x + 1, y, G0)
	c.set(x, y - 1, G1); c.set(x - 1, y - 1, G1)
	c.set(x + 1, y - 2, G2 if rng.random() < 0.5 else G1)
	if rng.random() < 0.5:
		c.set(x - 2, y - 1, G1); c.set(x - 1, y - 2, G2)


def stepping_stones(c: Canvas, cx: int) -> None:
	for i, cy in enumerate((ROAD_Y0 + 17, ROAD_Y0 + 47, ROAD_Y0 + 77)):
		c.ellipse(cx + 1.5, cy + 2, 8, 6, OUT)
		c.ellipse(cx + 1, cy + 1.5, 8, 6, B0)
		c.ellipse(cx, cy, 8, 6, P0)
		c.ellipse(cx - 0.5, cy - 1, 7, 4.5, P1)
		c.hline(cx - 4, cy - 4, 5, P2)
		c.set(cx - 5, cy - 3, P2)


def drain(c: Canvas, x: int, y: int) -> None:
	c.rect(x, y, 8, 4, OUT)
	for i in range(0, 8, 2):
		c.vline(x + i, y, 4, B1)
	c.hline(x, y - 1, 8, B2)


def paint_ground(c: Canvas, rng: random.Random) -> None:
	# Road, full width.
	polygonal_paving(c, 0, ROAD_Y0, MAP_W, ROAD_Y1, rng)
	# North sidewalk.
	slabs(c, 0, NWALK_Y0, MAP_W, NWALK_Y1 - 4, rng, 7, 10, 22)
	c.hline(0, NWALK_Y1 - 4, MAP_W, P2)
	c.rect(0, NWALK_Y1 - 3, MAP_W, 2, P0)
	c.hline(0, NWALK_Y1 - 1, MAP_W, B2)
	for x in range(MAP_W):
		if x % 2 == 0:
			c.shade(x, ROAD_Y0)
	ambient_strip(c, 0, MAP_W, NWALK_Y0, 3)
	# South sidewalk (outside the square).
	for x0, x1 in ((0, SQ_X0), (SQ_X1, MAP_W)):
		slabs(c, x0, SWALK_Y0 + 2, x1, SWALK_Y1, rng, 8, 10, 22)
		c.hline(x0, SWALK_Y0, x1 - x0, B0)
		c.hline(x0, SWALK_Y0 + 1, x1 - x0, P2)
		ambient_strip(c, x0, x1, SWALK_Y1 - 1, 1)
	# Square: big travertine slabs with a basalt border.
	slabs(c, SQ_X0, SWALK_Y0, SQ_X1, LANE_Y1, rng, 12, 20, 36)
	for x in range(SQ_X0, SQ_X1):
		c.set(x, SWALK_Y0, B0); c.set(x, SWALK_Y0 + 1, P2)
	# Passage under the houses to the Argiletum, darker as it goes.
	slabs(c, ARCH_X0, LANE_Y1, ARCH_X1, MAP_H, rng, 12, 14, 26)
	for i in range(4):
		c.shade_rect(ARCH_X0, LANE_Y1 + 8 + i * 14, ARCH_X1 - ARCH_X0, 14, 1, i < 2)
	for y in range(LANE_Y1, MAP_H):
		c.shade(ARCH_X0, y, 2); c.shade(ARCH_X0 + 1, y); c.shade(ARCH_X1 - 1, y)
	for (x, w) in ((SQ_X0, 6), (SQ_X1 - 6, 6)):
		polygonal_paving(c, x, SWALK_Y0 + 2, x + w, LANE_Y0, rng, 6)
	# A ring of dark stones around the fountain.
	fx, fy = FOUNTAIN_POS
	brick_field(c, *FIELD, rng)
	c.shade_ellipse(fx, fy - 4, 36, 14, 1, True)
	for _ in range(40):
		x = rng.randrange(SQ_X0 + 8, SQ_X1 - 8); y = rng.randrange(SWALK_Y1, LANE_Y0)
		if (abs(x - fx) > 60 or abs(y - fy) > 40) and not (FIELD[0] - 4 < x < FIELD[2] + 4 and FIELD[1] - 4 < y < FIELD[3] + 4):
			tuft(c, x, y, rng)
	# Back lane: beaten earth and cobbles.
	for x0, x1 in ((0, SQ_X0), (SQ_X1, MAP_W)):
		dirt(c, x0, LANE_Y0, x1, LANE_Y1, rng)
		ambient_strip(c, x0, x1, LANE_Y0, 3)
		for _ in range((x1 - x0) // 40):
			tuft(c, rng.randrange(x0 + 4, x1 - 4), LANE_Y0 + rng.randrange(3, 7), rng)
			tuft(c, rng.randrange(x0 + 4, x1 - 4), LANE_Y1 - rng.randrange(1, 4), rng)
	for px, py, rx in ((120, 650, 9), (470, 668, 7), (1210, 640, 10), (1460, 672, 8)):
		puddle(c, px, py, rx, rx * 0.45)
	# Puddle by the fountain.
	puddle(c, fx + 30, fy + 10, 10, 4)
	# Stepping stones and drains.
	for sx in STEPPING_X:
		stepping_stones(c, sx)
	for dx in range(56, MAP_W, 192):
		if not (SQ_X0 - 16 < dx < SQ_X1 + 8):
			drain(c, dx, ROAD_Y0 + 2)
