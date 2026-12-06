"""Walls layer: insulae facades, shopfronts and terracotta roofs."""
import math
import random

from pixels import *
from layout import *

SCHEMES = {
	"cream": (P1, P2, P0, R1),
	"white": (P2, P2, P1, R1),
	"ochre": (O1, O2, O0, R0),
	"terra": (T2, S2, T1, R0),
	"brick": (T1, T2, T0, R0),
}
SHUTTERS = (G1, U1, S0, U0, O0, R0)
CLOTHES = (P2, U1, R1, O1, G1, U2, S2, P1, T2)


# ---------------------------------------------------------------- walls

def wall_fill(c: Canvas, x: int, y: int, w: int, h: int, sch, rng) -> None:
	base, hi, sh, _ = sch
	if sch is SCHEMES["brick"]:
		bricks(c, x, y, w, h, rng)
		return
	c.rect(x, y, w, h, base)
	c.speckle(x, y, w, h, rng, 0.025, lambda a, b: c.set(a, b, sh))
	c.speckle(x, y, w, h, rng, 0.012, lambda a, b: c.set(a, b, hi))
	# weathered blotches
	for _ in range(w * h // 1800 + 1):
		bx = rng.uniform(x, x + w); by = rng.uniform(y, y + h)
		c.shade_ellipse(bx, by, rng.uniform(4, 12), rng.uniform(3, 8), 1, True)
	# cracks
	for _ in range(w * h // 4000 + 1):
		cx = rng.randrange(x + 2, x + w - 2); cy = rng.randrange(y, y + h)
		for _ in range(rng.randint(5, 14)):
			c.shade(cx, cy, 2)
			cx += rng.choice((-1, 0, 1)); cy += 1
	# patches of fallen plaster showing brick
	for _ in range(w * h // 6000):
		bx = rng.randrange(x + 4, x + w - 20); by = rng.randrange(y + 4, y + h - 14)
		brick_patch(c, bx, by, rng.randint(10, 18), rng.randint(7, 12), sch, rng)


def bricks(c: Canvas, x: int, y: int, w: int, h: int, rng) -> None:
	for yy in range(y, y + h):
		row = (yy - y) // 4
		for xx in range(x, x + w):
			off = 0 if row % 2 == 0 else 5
			if (yy - y) % 4 == 3 or (xx - x + off) % 10 == 9:
				c.set(xx, yy, P0)
			else:
				c.set(xx, yy, T1 if (xx // 10 + row) % 5 else T0)
	c.speckle(x, y, w, h, rng, 0.03, lambda a, b: c.set(a, b, T2))


def brick_patch(c: Canvas, x: int, y: int, w: int, h: int, sch, rng) -> None:
	pts = []
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			dx = (xx - x - w / 2) / (w / 2); dy = (yy - y - h / 2) / (h / 2)
			if dx * dx + dy * dy < 1 - rng.random() * 0.25:
				pts.append((xx, yy))
	inside = set(pts)
	for xx, yy in pts:
		row = (yy - y) // 3
		if (yy - y) % 3 == 2 or (xx + row * 3) % 7 == 6:
			c.set(xx, yy, T0)
		else:
			c.set(xx, yy, T1)
	for xx, yy in pts:
		if (xx - 1, yy) not in inside or (xx, yy - 1) not in inside:
			c.set(xx, yy, D2)
		elif (xx + 1, yy) not in inside or (xx, yy + 1) not in inside:
			c.set(xx, yy, sch[1])


def string_course(c: Canvas, x: int, w: int, y: int, sch) -> None:
	c.hline(x, y, w, P2)
	c.hline(x, y + 1, w, sch[0] if sch[0] != P2 else P1)
	c.hline(x, y + 2, w, sch[2])
	for xx in range(x, x + w, 2):
		c.shade(xx, y + 3)


def dado(c: Canvas, x: int, w: int, y0: int, y1: int, sch, rng) -> None:
	red = sch[3]
	c.rect(x, y0, w, y1 - y0, red)
	c.hline(x, y0, w, SHADE[red])
	c.hline(x, y0 + 1, w, LIGHT[red] if red == R0 else R1)
	c.speckle(x, y0 + 2, w, y1 - y0 - 2, rng, 0.04, lambda a, b: c.shade(a, b))
	# scuffs where people lean and carts once scraped
	for xx in range(x, x + w):
		if rng.random() < 0.3:
			c.shade(xx, y1 - 1)


def graffiti(c: Canvas, x: int, y: int, n: int, rng, col=None) -> None:
	col = col or rng.choice((D1, R0, OUT))
	for i in range(n):
		gx = x + i * 4
		shape = rng.randrange(6)
		if shape == 0:
			c.vline(gx, y, 4, col); c.hline(gx, y, 3, col)
		elif shape == 1:
			c.vline(gx, y, 4, col); c.vline(gx + 2, y, 4, col); c.set(gx + 1, y + 1, col)
		elif shape == 2:
			c.set(gx, y + 3, col); c.set(gx + 1, y + 2, col); c.set(gx + 1, y + 1, col)
			c.set(gx + 2, y, col)
		elif shape == 3:
			c.hline(gx, y, 3, col); c.hline(gx, y + 3, 3, col); c.vline(gx + 1, y, 4, col)
		elif shape == 4:
			c.vline(gx, y, 4, col); c.hline(gx, y + 3, 3, col)
		else:
			c.set(gx, y, col); c.set(gx + 1, y + 1, col); c.set(gx + 2, y + 2, col)
			c.set(gx, y + 3, col); c.set(gx + 2, y + 3, col)


def painted_notice(c: Canvas, x: int, y: int, w: int, h: int, rng) -> None:
	c.rect(x, y, w, h, P2)
	c.outline_rect(x, y, w, h, R1)
	c.outline_rect(x + 1, y + 1, w - 2, h - 2, P1)
	ly = y + 3
	while ly + 4 < y + h - 1:
		graffiti(c, x + 3, ly, (w - 6) // 4, rng, R1 if ly == y + 3 else R0)
		ly += 6


def charm(c: Canvas, x: int, y: int) -> None:
	"""A little bronze good-luck charm with bells, against plague."""
	c.vline(x + 2, y, 2, O0)
	c.rect(x, y + 2, 5, 2, O1); c.set(x, y + 2, O2)
	for bx in (x, x + 4):
		c.set(bx, y + 4, O0); c.set(bx, y + 5, O1)


# ---------------------------------------------------------------- windows

def window(c: Canvas, x: int, y: int, w: int, h: int, sch, rng,
		shutter=None, kind="open") -> None:
	# brick flat arch over the window
	c.rect(x - 2, y - 3, w + 4, 3, T1)
	for xx in range(x - 2, x + w + 2, 2):
		c.set(xx, y - 3, T2)
	c.hline(x - 2, y - 1, w + 4, T0)
	c.rect(x, y, w, h, D1)
	c.hline(x, y, w, OUT); c.hline(x, y + 1, w, OUT); c.vline(x, y, h, OUT)
	if rng.random() < 0.25:
		c.set(x + w - 3, y + h - 4, O1); c.set(x + w - 3, y + h - 5, O2)
	if kind == "grille":
		for xx in range(x + 2, x + w, 3):
			c.vline(xx, y, h, B0)
	sill_y = y + h
	c.hline(x - 2, sill_y, w + 4, P2)
	c.hline(x - 2, sill_y + 1, w + 4, P0)
	for xx in range(x - 1, x + w + 3):
		c.shade(xx, sill_y + 2)
		if xx % 2:
			c.shade(xx, sill_y + 3)
	if shutter is None:
		return
	sw = w // 2 + 1
	if kind == "closed":
		shutter_leaf(c, x, y, w // 2, h, shutter)
		shutter_leaf(c, x + w // 2, y, w - w // 2, h, shutter)
	elif kind != "grille":
		shutter_leaf(c, x - sw - 1, y, sw, h, shutter)
		shutter_leaf(c, x + w + 1, y, sw, h, shutter)
		for yy in range(y + 1, y + h + 1):
			c.shade(x + w + 1 + sw, yy)


def shutter_leaf(c: Canvas, x: int, y: int, w: int, h: int, col) -> None:
	c.rect(x, y, w, h, col)
	c.outline_rect(x, y, w, h, OUT)
	for xx in range(x + 2, x + w - 1, 2):
		c.vline(xx, y + 1, h - 2, SHADE[col])
	c.hline(x + 1, y + 1, w - 2, LIGHT[col])
	c.hline(x + 1, y + h // 2, w - 2, SHADE[col])


def sill_pot(c: Canvas, x: int, y: int, rng) -> None:
	c.rect(x, y - 3, 5, 3, T1); c.set(x, y - 3, T2); c.vline(x + 4, y - 3, 3, T0)
	flower = rng.random() < 0.5
	for i in range(9):
		px = x + rng.randrange(-1, 6); py = y - 4 - rng.randrange(0, 5)
		c.set(px, py, rng.choice((G1, G1, G2, G0)))
	if flower:
		c.set(x + 1, y - 7, R1); c.set(x + 3, y - 6, O2)


def balcony(c: Canvas, x: int, w: int, y: int, rng) -> None:
	"""Wooden balcony whose floor sits at y."""
	for xx in range(x, x + w):
		for i in range(3):
			if i < 2 or xx % 2:
				c.shade(xx, y + 3 + i)
	c.rect(x, y, w, 3, S0); c.hline(x, y, w, S1)
	c.hline(x, y + 2, w, D2)
	for xx in range(x + 2, x + w - 2, 6):
		c.rect(xx, y + 3, 2, 2, D2)
	c.rect(x, y - 11, w, 2, S1); c.hline(x, y - 10, w, S0)
	c.vline(x, y - 11, 11, D2); c.vline(x + w - 1, y - 11, 11, D2)
	for xx in range(x + 3, x + w - 2, 3):
		c.vline(xx, y - 9, 9, S0)
		c.set(xx, y - 9, S1)
	for xx in range(x + 4, x + w - 6, rng.randint(9, 14)):
		if rng.random() < 0.7:
			sill_pot(c, xx, y - 11, rng)


def laundry(c: Canvas, x1: int, x2: int, y: int, rng) -> None:
	mid = (x1 + x2) / 2; half = max(1.0, (x2 - x1) / 2)
	sag = (x2 - x1) / 14
	line = {}
	for xx in range(x1, x2 + 1):
		t = (xx - mid) / half
		yy = int(round(y + sag * (1 - t * t)))
		line[xx] = yy
		c.set(xx, yy, D2)
	xx = x1 + rng.randint(3, 6)
	while xx < x2 - 8:
		gw = rng.randint(5, 8); gh = rng.randint(6, 10)
		top = max(line[xx], line[xx + gw])
		col = rng.choice(CLOTHES)
		c.rect(xx - 1, top, gw + 2, gh + 1, OUT)
		c.rect(xx, top, gw, gh, col)
		c.vline(xx + gw - 1, top, gh, SHADE[col])
		c.hline(xx, top + gh - 1, gw, SHADE[col])
		c.set(xx, top, LIGHT[col]); c.set(xx + 1, top, LIGHT[col])
		if rng.random() < 0.4:  # tunic sleeves
			c.rect(xx - 2, top, 2, 3, col); c.rect(xx + gw, top, 2, 3, col)
		c.set(xx + 1, top - 1, S2); c.set(xx + gw - 2, top - 1, S2)
		xx += gw + rng.randint(2, 6)


# ---------------------------------------------------------------- roofs

def roof_band(c: Canvas, x: int, w: int, y0: int, y1: int, rng, bright=True) -> None:
	"""Terracotta roof slope facing the viewer, ridge at y0, eave at y1."""
	tegula, imbrex, dark = (T1, T2, T0) if bright else (T0, T1, D2)
	c.rect(x, y0, w, y1 - y0, tegula)
	for xx in range(x, x + w):
		col = (xx - x) % 6
		for yy in range(y0 + 3, y1):
			course = (yy - y0 - 3) % 5
			if col in (0, 1):
				c.set(xx, yy, imbrex if col == 0 else tegula)
				if course == 4:
					c.set(xx, yy, dark)
			elif col == 5:
				c.set(xx, yy, dark)
			elif course == 0:
				c.set(xx, yy, dark)
	# patches of newer (lighter) and older (darker) tiles
	for _ in range(w * (y1 - y0) // 1500):
		px = x + rng.randrange(0, max(1, w - 18)) // 6 * 6; py = rng.randrange(y0 + 3, max(y0 + 4, y1 - 8))
		pw = rng.randint(2, 4) * 6; ph = rng.randint(2, 4) * 5
		lighter = rng.random() < 0.5
		for yy in range(py, min(py + ph, y1 - 3)):
			for xx in range(px, min(px + pw, x + w)):
				col = c.get(xx, yy)
				if lighter and col == tegula:
					c.set(xx, yy, imbrex)
				elif not lighter and col == tegula and (xx + yy) % 2:
					c.set(xx, yy, dark)
	# broken or mossy tiles
	for _ in range(w * (y1 - y0) // 260):
		bx = rng.randrange(x, x + w); by = rng.randrange(y0 + 3, max(y0 + 4, y1 - 2))
		if rng.random() < 0.5:
			c.rect(bx, by, 2, 2, D2)
		else:
			c.set(bx, by, G1); c.set(bx + 1, by, G0)
	# ridge cap
	c.rect(x, y0, w, 3, dark)
	for xx in range(x, x + w, 4):
		c.set(xx, y0, imbrex); c.set(xx + 1, y0, imbrex); c.set(xx + 1, y0 + 1, tegula)
	# eave: antefixes, then a dark lip
	for xx in range(x, x + w, 6):
		c.set(xx + 1, y1 - 3, P1); c.rect(xx, y1 - 2, 3, 1, T2)
	c.hline(x, y1 - 1, w, OUT)


def back_roof(c: Canvas, x: int, w: int, y0: int, y1: int, rng) -> None:
	roof_band(c, x, w, y0, y1, rng, bright=False)


def eave_shadow(c: Canvas, x: int, w: int, y: int) -> None:
	for xx in range(x, x + w):
		c.shade(xx, y); c.shade(xx, y + 1)
		if xx % 2:
			c.shade(xx, y + 2)


# ---------------------------------------------------------------- shopfronts

GF_TOP = NORTH_BOTTOM - 48


def opening(c: Canvas, x: int, y: int, w: int, bottom: int) -> None:
	c.rect(x, y, w, bottom - y, D1)
	c.rect(x, y, w, 3, OUT); c.vline(x, y, bottom - y, OUT)
	c.rect(x - 2, y - 4, w + 4, 4, S0)
	c.hline(x - 2, y - 4, w + 4, S1); c.hline(x - 2, y - 1, w + 4, D2)
	c.rect(x - 1, bottom - 2, w + 2, 2, P1); c.hline(x - 1, bottom - 2, w + 2, P2)


def door(c: Canvas, x: int, y: int, w: int, bottom: int, rng, col=S0) -> None:
	c.rect(x - 2, y - 2, w + 4, bottom - y + 2, P2)
	c.vline(x + w + 1, y - 2, bottom - y + 2, P0)
	c.rect(x, y, w, bottom - y, col)
	c.outline_rect(x, y, w, bottom - y, OUT)
	for xx in range(x + 2, x + w - 1, 3):
		c.vline(xx, y + 1, bottom - y - 2, SHADE[col])
	for yy in (y + 5, bottom - 8):
		for xx in range(x + 1, x + w - 1, 2):
			c.set(xx, yy, O1)
	c.set(x + w - 4, (y + bottom) // 2, O2)


def shelves(c: Canvas, x: int, y: int, w: int, rows: int, item, rng) -> None:
	for r in range(rows):
		sy = y + r * 8
		c.hline(x, sy + 6, w, S0); c.hline(x, sy + 7, w, D2)
		xx = x + 1
		while xx < x + w - 4:
			item(c, xx, sy + 5, rng)
			xx += rng.randint(4, 6)


def lamp_item(c: Canvas, x: int, y: int, rng) -> None:
	col = rng.choice((T1, T2, O1, O0))
	c.rect(x, y - 1, 4, 2, col); c.set(x, y - 1, LIGHT[col]); c.set(x + 4, y, col)
	c.set(x + 3, y, SHADE[col])


def jug_item(c: Canvas, x: int, y: int, rng) -> None:
	col = rng.choice((T1, S1, T2, P1))
	c.rect(x, y - 4, 3, 5, col); c.set(x + 1, y - 5, col); c.set(x, y - 4, LIGHT[col])
	c.vline(x + 2, y - 4, 5, SHADE[col])


def loaf_item(c: Canvas, x: int, y: int, rng) -> None:
	c.rect(x, y - 2, 4, 3, S1); c.hline(x + 1, y - 3, 2, S2); c.set(x, y - 2, S2)
	c.set(x + 2, y - 2, D2); c.set(x + 1, y - 1, D2)


def amphora(c: Canvas, x: int, y: int, col=T1) -> None:
	"""Small amphora standing with its foot at (x, y)."""
	c.set(x + 2, y, SHADE[col])
	c.rect(x + 1, y - 3, 3, 3, col)
	c.rect(x, y - 9, 5, 6, col)
	c.rect(x + 1, y - 12, 3, 3, col); c.rect(x + 1, y - 13, 3, 1, SHADE[col])
	c.set(x, y - 11, SHADE[col]); c.set(x + 4, y - 11, SHADE[col])
	c.vline(x, y - 8, 4, LIGHT[col]); c.vline(x + 4, y - 9, 6, SHADE[col])


def shop_tavern(c: Canvas, x: int, w: int, rng) -> None:
	ob = NORTH_BOTTOM
	opening(c, x + 10, GF_TOP + 8, 92, ob)
	shelves(c, x + 14, GF_TOP + 13, 80, 2, jug_item, rng)
	# L-shaped counter with marble chips and wine jars sunk in the top
	cx0, cx1 = x + 12, x + 96
	c.rect(cx0, ob - 18, cx1 - cx0, 4, P2); c.hline(cx0, ob - 15, cx1 - cx0, P0)
	for hx in range(cx0 + 10, cx1 - 6, 18):
		c.rect(hx, ob - 18, 6, 2, OUT); c.hline(hx, ob - 16, 6, D1)
	c.rect(cx0, ob - 14, cx1 - cx0, 12, R1)
	for _ in range(36):
		mx = rng.randrange(cx0 + 1, cx1 - 3); my = rng.randrange(ob - 13, ob - 4)
		c.rect(mx, my, 2, rng.choice((1, 2)), rng.choice((P2, P1, G2, O2, U2, P0)))
	c.vline(cx1 - 1, ob - 14, 12, R0); c.hline(cx0, ob - 3, cx1 - cx0, R0)
	door(c, x + 112, GF_TOP + 10, 20, ob, rng, S0)
	opening(c, x + 142, GF_TOP + 8, 40, ob)
	for i in range(5):
		amphora(c, x + 146 + i * 7, ob - 3, rng.choice((T1, T2, S1)))
	# hanging sign: a painted wine jug on a board
	c.rect(x + 40, GF_TOP - 12, 2, 4, OUT); c.rect(x + 66, GF_TOP - 12, 2, 4, OUT)
	c.rect(x + 36, GF_TOP - 8, 36, 12, S0); c.outline_rect(x + 36, GF_TOP - 8, 36, 12, OUT)
	c.rect(x + 38, GF_TOP - 6, 32, 8, P2)
	jug_x = x + 50
	c.rect(jug_x, GF_TOP - 5, 6, 6, R1); c.rect(jug_x + 1, GF_TOP - 6, 4, 1, R1)
	c.vline(jug_x + 6, GF_TOP - 4, 3, R0)
	graffiti(c, x + 40, GF_TOP - 4, 2, rng, G0); graffiti(c, x + 60, GF_TOP - 4, 2, rng, G0)


def shop_lamps(c: Canvas, x: int, w: int, rng) -> None:
	ob = NORTH_BOTTOM
	opening(c, x + 8, GF_TOP + 10, 112, ob)
	shelves(c, x + 12, GF_TOP + 15, 104, 3, lamp_item, rng)
	door(c, x + 128, GF_TOP + 12, 20, ob, rng, U0)
	# lamps hanging from the lintel, lit
	for lx in range(x + 16, x + 118, 16):
		c.vline(lx + 2, GF_TOP + 6, 6, B0)
		c.rect(lx, GF_TOP + 12, 5, 2, O0); c.set(lx, GF_TOP + 12, O1)
		c.set(lx + 5, GF_TOP + 12, O2); c.set(lx + 5, GF_TOP + 11, O2)
	awning(c, x + 4, 120, GF_TOP - 6, R1, P2)
	# a big painted lamp sign on the pier
	c.rect(x + 124, GF_TOP - 4, 30, 10, P2); c.outline_rect(x + 124, GF_TOP - 4, 30, 10, R1)
	c.rect(x + 131, GF_TOP - 1, 12, 4, O1); c.rect(x + 143, GF_TOP, 3, 2, O1)
	c.set(x + 146, GF_TOP - 1, R1); c.set(x + 146, GF_TOP - 2, O2)


def awning(c: Canvas, x: int, w: int, y: int, col_a, col_b) -> None:
	for yy in range(y + 11, y + 15):
		for xx in range(x, x + w):
			if yy < y + 13 or xx % 2:
				c.shade(xx, yy)
	for xx in range(x, x + w):
		col = col_a if ((xx - x) // 6) % 2 == 0 else col_b
		c.vline(xx, y, 9, col)
		c.set(xx, y, LIGHT[col])
		depth = 10 if (xx - x) % 6 in (1, 2, 3, 4) else 9
		c.vline(xx, y + 9, depth - 9, SHADE[col])
		c.set(xx, y + depth, OUT)
	c.hline(x, y - 1, w, OUT)


def shop_bakery(c: Canvas, x: int, w: int, rng) -> None:
	ob = NORTH_BOTTOM
	opening(c, x + 10, GF_TOP + 8, 100, ob)
	ox, oy = x + 58, ob - 12
	c.ellipse(ox, oy - 4, 26, 20, D2)
	c.ellipse(ox - 3, oy - 8, 20, 14, T0)
	for _ in range(60):
		bx = ox + rng.uniform(-22, 22); by = oy - rng.uniform(0, 22)
		if c.get(int(bx), int(by)) in (T0, D2):
			c.set(int(bx), int(by), T1)
	c.rect(ox - 8, oy - 8, 16, 10, OUT)
	c.ellipse(ox, oy - 8, 8, 4, OUT)
	c.rect(ox - 6, oy - 4, 12, 5, R1)
	c.rect(ox - 4, oy - 3, 8, 3, O1); c.rect(ox - 2, oy - 2, 4, 2, O2)
	c.rect(x + 12, ob - 12, 96, 10, S0); c.hline(x + 12, ob - 12, 96, S1)
	c.hline(x + 12, ob - 3, 96, D2)
	for lx in range(x + 14, x + 104, 6):
		if abs(lx - ox) > 14:
			loaf_item(c, lx, ob - 13, rng)
	door(c, x + 120, GF_TOP + 10, 20, ob, rng, S0)
	opening(c, x + 150, GF_TOP + 8, 34, ob)
	for sx in range(x + 152, x + 182, 10):  # flour sacks
		c.ellipse(sx + 4, ob - 7, 5, 6, P0); c.ellipse(sx + 3, ob - 8, 4, 5, P1)
		c.set(sx + 2, ob - 11, P2)
	awning(c, x + 6, 108, GF_TOP - 6, O1, O2)


def shop_portico(c: Canvas, x: int, w: int, rng) -> None:
	"""Arcade of brick arches facing the square."""
	ob = NORTH_BOTTOM
	top = GF_TOP - 6
	c.rect(x, top, w, ob - top, P1)
	bay = 44
	for bx in range(x + 8, x + w - 20, bay):
		ax0, ax1 = bx + 10, bx + bay - 2
		cx = (ax0 + ax1) / 2; r = (ax1 - ax0) / 2
		for yy in range(top + 2, ob):
			for xx in range(ax0, ax1):
				dy = yy - (top + 2 + r)
				inside = dy >= 0 or (xx + 0.5 - cx) ** 2 + dy * dy <= r * r
				if inside:
					depth = yy - top
					c.set(xx, yy, OUT if depth < 14 else D1)
		# arch voussoirs
		for a in range(0, 181, 6):
			vx = int(cx + math.cos(math.radians(a)) * (r + 2))
			vy = int(top + 2 + r - math.sin(math.radians(a)) * (r + 2))
			c.rect(vx, vy, 2, 2, T1); c.set(vx, vy, T2)
		# shop doors at the back of the arcade, and a lamp
		c.rect(int(cx) - 6, ob - 22, 12, 20, D2); c.outline_rect(int(cx) - 6, ob - 22, 12, 20, OUT)
		c.set(int(cx) + 3, ob - 12, O1)
		c.vline(int(cx), top + 6, 8, B0)
		c.rect(int(cx) - 2, top + 14, 5, 2, O0); c.set(int(cx) + 3, top + 13, O2)
		c.rect(ax0, ob - 2, ax1 - ax0, 2, P1); c.hline(ax0, ob - 2, ax1 - ax0, P2)
		# pier shading: lit left, shaded right
		c.vline(bx, top + 2, ob - top - 2, P2)
		c.vline(ax0 - 1, top + 2, ob - top - 2, P0)
	c.hline(x, top, w, P2); c.hline(x, top + 1, w, P0)
	dado(c, x, w, ob - 10, ob, SCHEMES["cream"], rng)


def shop_fuller(c: Canvas, x: int, w: int, rng) -> None:
	ob = NORTH_BOTTOM
	opening(c, x + 8, GF_TOP + 8, 110, ob)
	for i, col in enumerate((U1, R1, P2, O1, U2, G1, P1)):  # cloth drying inside
		cx = x + 14 + i * 15
		c.rect(cx, GF_TOP + 12, 10, 16, col); c.vline(cx + 9, GF_TOP + 12, 16, SHADE[col])
		c.hline(cx, GF_TOP + 27, 10, SHADE[col]); c.hline(cx - 1, GF_TOP + 11, 12, S0)
	for vx in (x + 24, x + 62, x + 100):  # treading vats
		c.ellipse(vx, ob - 8, 13, 6, B1); c.ellipse(vx, ob - 9, 11, 4, U0)
		c.hline(vx - 5, ob - 11, 6, U2); c.hline(vx - 12, ob - 4, 24, B0)
	door(c, x + 132, GF_TOP + 10, 22, ob, rng, G0)
	# owl sign (the fullers' bird)
	ox, oy = x + 138, GF_TOP - 6
	c.rect(ox, oy, 10, 9, P2); c.outline_rect(ox, oy, 10, 9, D2)
	c.rect(ox + 2, oy + 2, 6, 6, S1); c.set(ox + 3, oy + 3, O2); c.set(ox + 6, oy + 3, O2)
	c.set(ox + 4, oy + 5, O1)


def shop_hermeros(c: Canvas, x: int, w: int, rng) -> None:
	ob = NORTH_BOTTOM
	cx = x + w // 2
	# side shops, rented out and shuttered
	for sx in (x + 8, x + w - 70):
		opening(c, sx, GF_TOP + 10, 62, ob)
		for px in range(sx + 1, sx + 61, 6):
			shutter_leaf(c, px, GF_TOP + 13, 6, ob - GF_TOP - 15, S0)
	# grand doorway with pilasters and a pediment
	c.rect(cx - 26, GF_TOP - 22, 52, ob - GF_TOP + 22, P2)
	for px in (cx - 24, cx + 16):
		c.rect(px, GF_TOP - 8, 8, ob - GF_TOP + 6, P1)
		c.vline(px, GF_TOP - 8, ob - GF_TOP + 6, P2); c.vline(px + 7, GF_TOP - 8, ob - GF_TOP + 6, P0)
		for fx in range(px + 2, px + 7, 2):
			c.vline(fx, GF_TOP - 4, ob - GF_TOP, P0)
		c.rect(px - 1, GF_TOP - 10, 10, 3, P2); c.hline(px - 1, GF_TOP - 8, 10, P0)
	for i in range(14):  # pediment
		c.hline(cx - 28 + i * 2, GF_TOP - 24 - i, 56 - i * 4, P2 if i else P0)
		c.set(cx - 28 + i * 2, GF_TOP - 24 - i, P1)
	c.rect(cx - 10, GF_TOP - 32, 20, 6, R1)
	c.hline(cx - 28, GF_TOP - 23, 56, P0); c.hline(cx - 28, GF_TOP - 22, 56, OUT)
	# double door, studded
	dx0 = cx - 15
	c.rect(dx0, GF_TOP - 4, 30, ob - GF_TOP + 1, S0)
	c.outline_rect(dx0, GF_TOP - 4, 30, ob - GF_TOP + 1, OUT)
	c.vline(cx, GF_TOP - 4, ob - GF_TOP, OUT)
	for yy in range(GF_TOP, ob - 4, 6):
		for xx in range(dx0 + 3, dx0 + 28, 4):
			c.set(xx, yy, O1)
	c.set(cx - 4, GF_TOP + 18, O2); c.set(cx + 3, GF_TOP + 18, O2)
	c.rect(cx - 32, ob - 4, 64, 2, P2); c.rect(cx - 34, ob - 2, 68, 2, P1)
	# brass name plaque (a squiggle only: real text goes in Godot)
	c.rect(cx + 28, GF_TOP + 6, 14, 8, O1); c.outline_rect(cx + 28, GF_TOP + 6, 14, 8, O0)
	graffiti(c, cx + 30, GF_TOP + 8, 3, rng, O0)
	charm(c, cx - 3, GF_TOP - 16)


def shop_shut(c: Canvas, x: int, w: int, rng, bottom: int = 0) -> None:
	bottom = bottom or NORTH_BOTTOM
	top = bottom - 40
	ow = min(w - 20, 100)
	ox = x + (w - ow) // 2
	opening(c, ox, top, ow, bottom)
	for yy in range(top + 2, bottom - 2, 5):
		c.rect(ox + 1, yy, ow - 2, 4, rng.choice((S0, S1, D2)))
		c.hline(ox + 1, yy + 3, ow - 2, OUT)
	for i in range(ow - 2):  # cross brace
		yy = top + 3 + int(i * (bottom - top - 8) / (ow - 2))
		c.rect(ox + 1 + i, yy, 2, 2, S1)
	charm(c, ox + ow // 2 - 2, top - 12)
	painted_notice(c, ox + 6, top + 6, 26, 16, rng)
	graffiti(c, ox + ow - 30, top + 22, 6, rng, P2)


def shop_stairs(c: Canvas, x: int, w: int, rng, bottom: int = 0) -> None:
	bottom = bottom or NORTH_BOTTOM
	dx = x + w // 2 - 10
	top = bottom - 40
	c.rect(dx - 3, top - 3, 26, bottom - top + 3, P2)
	c.rect(dx, top, 20, bottom - top, OUT)
	for i in range(8):
		sy = bottom - 3 - i * 4
		c.rect(dx + 1, sy, 19 - i * 2, 2, P0)
		c.hline(dx + 1, sy, 19 - i * 2, P1)
	graffiti(c, dx + 24, bottom - 22, 3, rng)


def shop_generic(c: Canvas, x: int, w: int, kind: str, rng, bottom: int) -> None:
	top = bottom - 38
	ow = w - 46
	opening(c, x + 8, top, ow, bottom)
	if kind == "barber":
		c.rect(x + 20, bottom - 12, 8, 2, S0); c.vline(x + 21, bottom - 10, 8, D2)
		c.vline(x + 26, bottom - 10, 8, D2)
		c.ellipse(x + 50, top + 14, 5, 5, O0); c.ellipse(x + 49, top + 13, 4, 4, O2)
	elif kind == "cobbler":
		for sx in range(x + 14, x + 6 + ow, 8):
			c.vline(sx + 2, top + 3, 4, B0)
			c.rect(sx, top + 7, 4, 7, S0); c.vline(sx + 1, top + 8, 5, S1)
		shelves(c, x + 12, bottom - 18, ow - 8, 1, jug_item, rng)
	elif kind == "dyer":
		for i, col in enumerate((R1, U1, O1, G1)):
			vx = x + 22 + i * 26
			c.ellipse(vx, bottom - 7, 10, 5, B1); c.ellipse(vx, bottom - 8, 8, 3, col)
			c.hline(vx - 3, bottom - 10, 3, LIGHT[col])
	elif kind == "garden":
		c.rect(x + 8, top - 4, ow + 4, bottom - top + 4, P1)
		c.rect(x + 8, top - 4, ow + 4, 2, P2)
		for _ in range(ow * 3):
			gx = rng.randrange(x + 8, x + 12 + ow); gy = int(bottom - rng.random() ** 2 * (bottom - top))
			c.set(gx, gy, rng.choice((G0, G1, G1, G2)))
		gx = x + 8 + ow // 2 - 12
		c.rect(gx, top + 2, 24, bottom - top - 2, G0)
		for bx in range(gx, gx + 24, 3):
			c.vline(bx, top + 2, bottom - top - 2, B0)
		c.outline_rect(gx - 1, top + 1, 26, bottom - top - 1, OUT)
		return
	door(c, x + w - 32, top + 4, 18, bottom, rng, rng.choice((S0, U0, G0)))


# ---------------------------------------------------------------- buildings

def set_street_foot(y: int) -> None:
	"""Where the next north_building stands (foot of its facade, in px).
	Other maps call this; Onion Street uses NORTH_BOTTOM from layout.py."""
	global NORTH_BOTTOM, GF_TOP
	NORTH_BOTTOM = y
	GF_TOP = y - 48


def north_building(c: Canvas, tx: int, tw: int, kind: str, scheme: str,
		roof_h: int, rng, roof_top: int = -1) -> None:
	x, w = tx * TS, tw * TS
	sch = SCHEMES[scheme]
	wall_top = roof_h
	wall_fill(c, x, wall_top, w, NORTH_BOTTOM - wall_top, sch, rng)
	dado(c, x, w, NORTH_BOTTOM - 20, NORTH_BOTTOM, sch, rng)
	string_course(c, x, w, GF_TOP - 2, sch)
	upper_top = wall_top + 8
	upper_h = GF_TOP - 2 - upper_top
	floors = max(1, upper_h // 38)
	fh = upper_h // floors
	shutter = rng.choice(SHUTTERS)
	bays = max(1, (w - 12) // 30)
	bay_w = w / bays
	for f in range(floors):
		fy = upper_top + f * fh
		if f > 0:
			string_course(c, x, w, fy - 2, sch)
		top_floor = f == 0
		wh = 10 if top_floor else 16
		ww = 8 if top_floor else 10
		wy = fy + (fh - wh) // 2 + (2 if top_floor else 0)
		for b in range(bays):
			wx = int(x + b * bay_w + bay_w / 2 - ww / 2)
			kind_w = rng.choice(("open", "open", "closed", "grille")) if not top_floor else "open"
			window(c, wx, wy, ww, wh, sch, rng, None if top_floor else shutter, kind_w)
			if not top_floor and rng.random() < 0.4:
				sill_pot(c, wx + 2, wy + wh, rng)
		if f == floors - 1 and floors > 1 and rng.random() < 0.7:
			bx = x + int(bay_w * 0.3)
			balcony(c, bx, min(w - 16, int(bay_w * 2.2)), fy + fh - 4, rng)
		elif not top_floor and bays > 1 and rng.random() < 0.8:
			b = rng.randrange(bays - 1)
			lx1 = int(x + b * bay_w + bay_w / 2 + ww / 2 + 6)
			lx2 = int(x + (b + 1) * bay_w + bay_w / 2 - ww / 2 - 6)
			if lx2 - lx1 > 12:
				laundry(c, lx1, lx2, wy + 2, rng)
	SHOPS[kind](c, x, w, rng)
	for _ in range(rng.randint(1, 3)):
		gx = rng.randrange(x + 4, x + w - 24)
		gy = rng.randrange(NORTH_BOTTOM - 18, NORTH_BOTTOM - 8)
		if c.get(gx, gy) in (sch[3], SHADE[sch[3]]):
			graffiti(c, gx, gy, rng.randint(3, 6), rng, P1)
	if rng.random() < 0.5 and kind not in ("portico",):
		px = rng.randrange(x + 8, x + w - 40)
		painted_notice(c, px, GF_TOP - 20, 30, 12, rng)
	roof_y0 = roof_top if roof_top >= 0 else max(0, wall_top - 26)
	roof_band(c, x - 1, w + 2, roof_y0, wall_top, rng)
	eave_shadow(c, x, w, wall_top)
	edges(c, x, w, wall_top, NORTH_BOTTOM)


def edges(c: Canvas, x: int, w: int, y0: int, y1: int) -> None:
	for yy in range(y0, y1):
		c.set(x, yy, OUT)
		c.light(x + 1, yy)
		c.shade(x + w - 1, yy); c.shade(x + w - 2, yy)


SHOPS = {
	"tavern": shop_tavern, "lamps": shop_lamps, "bakery": shop_bakery,
	"portico": shop_portico, "fuller": shop_fuller, "hermeros": shop_hermeros,
	"shut": shop_shut, "stairs": shop_stairs,
}


def south_building(c: Canvas, tx: int, tw: int, kind: str, scheme: str, rng) -> None:
	x, w = tx * TS, tw * TS
	sch = SCHEMES[scheme]
	top, bottom = SROOF_Y1, SBLOCK_Y1
	wall_fill(c, x, top, w, bottom - top, sch, rng)
	dado(c, x, w, bottom - 16, bottom, sch, rng)
	gf = bottom - 46
	string_course(c, x, w, gf, sch)
	bays = max(1, (w - 12) // 30); bay_w = w / bays
	shutter = rng.choice(SHUTTERS)
	for b in range(bays):
		wx = int(x + b * bay_w + bay_w / 2 - 5)
		window(c, wx, top + 12, 10, 14, sch, rng, shutter, rng.choice(("open", "closed")))
		if rng.random() < 0.35:
			sill_pot(c, wx + 2, top + 26, rng)
	if bays > 1 and rng.random() < 0.6:
		laundry(c, x + int(bay_w / 2) + 12, x + int(bay_w * 1.5) - 12, top + 14, rng)
	if kind == "shut":
		shop_shut(c, x, w, rng, bottom)
	elif kind == "stairs":
		shop_stairs(c, x, w, rng, bottom)
	else:
		shop_generic(c, x, w, kind, rng, bottom)
	south_roof(c, x, w, kind == "garden", rng)
	edges(c, x, w, top, bottom)


def south_roof(c: Canvas, x: int, w: int, courtyard: bool, rng) -> None:
	y0, ridge, y1 = SBLOCK_Y0, SBLOCK_Y0 + 36, SROOF_Y1
	# far slope: seen thin and lit from the north-west
	far_slope(c, x, w, y0, ridge)
	roof_band(c, x, w, ridge, y1, rng)
	for xx in range(x, x + w):
		c.shade(xx, ridge + 3); c.shade(xx, ridge + 4) if xx % 2 else None
	eave_shadow(c, x, w, y1)
	c.vline(x, y0, y1 - y0, OUT)
	if courtyard:
		peristyle(c, x + w // 2 - 56, ridge + 14, 112, 64, rng)
	elif rng.random() < 0.6:
		lw = rng.randint(24, 40)
		light_well(c, x + rng.randrange(10, max(11, w - lw - 10)), ridge + 18, lw, 26)


def far_slope(c: Canvas, x: int, w: int, y0: int, y1: int) -> None:
	"""Roof slope facing away from us: short, and lit by the evening sun."""
	c.rect(x, y0, w, y1 - y0, T2)
	for xx in range(x, x + w):
		for yy in range(y0, y1):
			if (yy - y0) % 4 == 3:
				c.set(xx, yy, T1)
			elif (xx - x) % 6 == 0:
				c.set(xx, yy, S2)
			elif (xx - x) % 6 == 5:
				c.set(xx, yy, T1)
	c.hline(x, y0, w, OUT); c.hline(x, y0 + 1, w, T1)


def light_well(c: Canvas, x: int, y: int, w: int, h: int) -> None:
	c.rect(x - 1, y - 1, w + 2, h + 2, OUT)
	c.rect(x, y, w, h, D1)
	c.rect(x, y, w, 6, P0); c.hline(x, y + 5, w, B2)
	for wx in range(x + 4, x + w - 4, 8):
		c.rect(wx, y + 8, 3, 5, OUT)
	c.rect(x + 2, y + h - 6, w - 4, 4, B1); c.hline(x + 2, y + h - 6, w - 4, B2)


def peristyle(c: Canvas, x: int, y: int, w: int, h: int, rng) -> None:
	"""A rich house's garden courtyard, seen from above."""
	c.rect(x - 1, y - 1, w + 2, h + 2, OUT)
	c.rect(x, y, w, h, P1)
	c.rect(x, y, w, 8, P0); c.hline(x, y + 7, w, B2)
	gx, gy, gw, gh = x + 10, y + 14, w - 20, h - 22
	c.rect(gx, gy, gw, gh, G1)
	for _ in range(gw * gh // 3):
		c.set(rng.randrange(gx, gx + gw), rng.randrange(gy, gy + gh), rng.choice((G0, G2, G1)))
	c.rect(gx + gw // 2 - 8, gy + gh // 2 - 4, 16, 8, P2)
	c.rect(gx + gw // 2 - 6, gy + gh // 2 - 3, 12, 6, U1)
	c.hline(gx + gw // 2 - 5, gy + gh // 2 - 2, 4, U2)
	for bx, by in ((gx + 10, gy + 8), (gx + gw - 14, gy + 10), (gx + 16, gy + gh - 6)):
		c.ellipse(bx + 1, by + 1, 6, 5, G0); c.ellipse(bx, by, 6, 5, G1)
		c.ellipse(bx - 1, by - 1, 3, 3, G2)
		c.set(bx - 2, by + 1, R1); c.set(bx + 2, by - 2, P2)
	for cx in range(x + 4, x + w - 2, 12):  # columns of the colonnade
		for cy in (y + 10, y + h - 6):
			c.rect(cx, cy, 3, 4, P2); c.set(cx + 2, cy + 3, P0)
	for cy in range(y + 10, y + h - 4, 12):
		for cx in (x + 3, x + w - 6):
			c.rect(cx, cy, 3, 4, P2); c.set(cx + 2, cy + 3, P0)


def bottom_roofs(c: Canvas, rng) -> None:
	x = 0
	while x < MAP_W:
		w = min(rng.randint(8, 16) * TS, MAP_W - x)
		ridge = BOTTOM_Y0 + rng.randint(14, 22)
		far_slope(c, x, w, BOTTOM_Y0, ridge)
		roof_band(c, x, w, ridge, MAP_H + 4, rng)
		c.vline(x, BOTTOM_Y0, MAP_H - BOTTOM_Y0, OUT)
		if rng.random() < 0.4:
			light_well(c, x + rng.randrange(10, max(11, w - 50)), ridge + 14, 36, 22)
		x += w
	# the passage south to the Argiletum
	c.rect(ARCH_X0, BOTTOM_Y0, ARCH_X1 - ARCH_X0, MAP_H - BOTTOM_Y0, CLEAR)
	c.vline(ARCH_X0 - 1, BOTTOM_Y0, MAP_H - BOTTOM_Y0, OUT)
	c.vline(ARCH_X1, BOTTOM_Y0, MAP_H - BOTTOM_Y0, OUT)


def paint_walls(c: Canvas, rng: random.Random) -> None:
	# distant roofs behind the street (shows where buildings are short)
	back_roof(c, 0, MAP_W, 0, 48, rng)
	for tx, tw, kind, scheme, roof_h in NORTH_BUILDINGS:
		north_building(c, tx, tw, kind, scheme, roof_h, rng)
	for tx, tw, kind, scheme in SOUTH_BUILDINGS:
		south_building(c, tx, tw, kind, scheme, rng)
	bottom_roofs(c, rng)
