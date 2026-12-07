"""Drawing helpers for the Forum: columns, steps, cornices, pediments.

Marble is never bare white: AD 175 marble is painted and gilded, so the
helpers mix plaster tones with red, ochre and blue paint.
"""
from pixels import *
import buildings as bd

# Column stones: (light, mid, dark)
MARBLE = (P2, P1, P0)
GRANITE = (B2, B1, B0)            # Temple of Saturn: grey granite
CIPOLLINO = (G2, G1, G0)          # Antoninus and Faustina: green-veined marble
GILT = (O2, O1, O0)


def column(c: Canvas, x: int, top: int, bottom: int, w: int, stone=MARBLE,
		capital: str = "corinthian") -> None:
	"""A column seen from the front, light from the left. x is its left edge."""
	light, mid, dark = stone
	# base: two rings, a little wider than the shaft
	c.rect(x - 2, bottom - 3, w + 4, 3, P1); c.hline(x - 2, bottom - 3, w + 4, P2)
	c.hline(x - 2, bottom - 1, w + 4, P0)
	c.rect(x - 1, bottom - 5, w + 2, 2, P2)
	# shaft with flutes
	for yy in range(top + 5, bottom - 5):
		for i in range(w):
			if i == 0:
				col = light
			elif i >= w - 2:
				col = dark
			elif i % 2 == 0 and w > 5:
				col = SHADE[mid] if stone is not CIPOLLINO else G0 if (yy // 7 + i) % 3 == 0 else mid
			else:
				col = mid
			c.set(x + i, yy, col)
	if stone is CIPOLLINO:  # wavy green veins
		for yy in range(top + 6, bottom - 6, 5):
			c.set(x + 1 + (yy // 5) % max(1, w - 2), yy, P1)
	c.vline(x - 1, top + 5, bottom - top - 10, OUT)
	c.vline(x + w, top + 5, bottom - top - 10, OUT)
	if capital == "ionic":
		c.rect(x - 3, top + 2, w + 6, 3, P2); c.hline(x - 3, top + 4, w + 6, P0)
		for vx in (x - 3, x + w + 1):
			c.rect(vx, top + 2, 2, 3, P1); c.set(vx, top + 3, OUT)
		c.rect(x - 2, top, w + 4, 2, P1)
	else:
		# corinthian: leafy, painted green and gilded at the tips
		c.rect(x - 2, top + 1, w + 4, 4, P1)
		for i in range(0, w + 4, 2):
			c.set(x - 2 + i, top + 3, G2); c.set(x - 2 + i, top + 4, G1)
			c.set(x - 2 + i + 1, top + 1, O2)
		c.rect(x - 3, top, w + 6, 1, P2)
	c.outline_rect(x - 3, top - 1, w + 6, 1, OUT)


def colonnade(c: Canvas, x0: int, x1: int, n: int, top: int, bottom: int, w: int,
		stone=MARBLE, capital: str = "corinthian") -> list:
	"""n columns spread evenly from x0 to x1. Returns their left edges."""
	xs = []
	if n == 1:
		xs = [(x0 + x1 - w) // 2]
	else:
		step = (x1 - x0 - w) / (n - 1)
		xs = [int(x0 + i * step) for i in range(n)]
	for x in xs:
		column(c, x, top, bottom, w, stone, capital)
	return xs


def steps(c: Canvas, x: int, w: int, top: int, bottom: int, rise: int = 4) -> None:
	"""A flight of steps facing us: lit treads, shaded risers."""
	y = top
	while y < bottom:
		c.hline(x, y, w, P2)
		c.rect(x, y + 1, w, rise - 1, P1)
		c.hline(x, y + rise - 1, w, P0)
		for xx in range(x, x + w, 3):
			c.shade(xx, y + rise - 1)
		y += rise
	c.vline(x, top, bottom - top, OUT); c.vline(x + w - 1, top, bottom - top, OUT)


def ashlar(c: Canvas, x: int, y: int, w: int, h: int, base, rng, block_w: int = 20,
		block_h: int = 8) -> None:
	"""Squared stone blocks in courses."""
	c.rect(x, y, w, h, base)
	for row, yy in enumerate(range(y, y + h, block_h)):
		c.hline(x, yy, w, SHADE[base])
		c.hline(x, yy + 1, w, LIGHT[base])
		off = 0 if row % 2 == 0 else block_w // 2
		for xx in range(x + off, x + w, block_w):
			c.vline(xx, yy, min(block_h, y + h - yy), SHADE[base])
	c.speckle(x, y, w, h, rng, 0.02, lambda a, b: c.shade(a, b))


def podium(c: Canvas, x: int, w: int, top: int, bottom: int, rng,
		stair_x0: int = -1, stair_x1: int = -1) -> None:
	"""A temple's raised base, with a flight of steps up the front."""
	ashlar(c, x, top, w, bottom - top, P1, rng, 24, 10)
	c.rect(x - 2, top, w + 4, 4, P2); c.hline(x - 2, top + 3, w + 4, P0)
	c.rect(x - 2, bottom - 4, w + 4, 4, P0); c.hline(x - 2, bottom - 4, w + 4, P1)
	c.outline_rect(x - 3, top - 1, w + 6, bottom - top + 1, OUT)
	if stair_x0 >= 0:
		steps(c, stair_x0, stair_x1 - stair_x0, top + 2, bottom)


def entablature(c: Canvas, x: int, w: int, y: int, frieze=R1, rng=None) -> int:
	"""Architrave, painted frieze and a cornice with dentils. Returns its top."""
	c.rect(x, y - 6, w, 6, P1); c.hline(x, y - 4, w, P0); c.hline(x, y - 1, w, P0)
	c.rect(x, y - 15, w, 9, frieze)
	c.hline(x, y - 15, w, SHADE[frieze]); c.hline(x, y - 7, w, SHADE[frieze])
	for xx in range(x + 4, x + w - 4, 10):  # garlands and rosettes, painted
		c.set(xx, y - 11, O2); c.set(xx + 1, y - 12, O2); c.set(xx - 1, y - 12, O2)
		for k in range(1, 4):
			c.set(xx + 1 + k, y - 11 + (1 if k == 2 else 0), G2)
	c.rect(x - 3, y - 21, w + 6, 6, P2)
	for xx in range(x - 2, x + w + 2, 3):
		c.set(xx, y - 17, OUT); c.set(xx, y - 16, P0)
	c.hline(x - 3, y - 21, w + 6, P1)
	c.outline_rect(x - 4, y - 22, w + 8, 1, OUT)
	return y - 22


def pediment(c: Canvas, x: int, w: int, base: int, h: int, rng, fill=P1) -> None:
	"""A triangular gable with painted figures and gilt statues on top."""
	cx = x + w / 2
	for yy in range(base - h, base):
		half = (yy - (base - h)) / h * (w / 2)
		x0, x1 = int(cx - half), int(cx + half)
		c.hline(x0, yy, x1 - x0, fill)
		c.set(x0, yy, OUT); c.set(x0 + 1, yy, P2); c.set(x0 + 2, yy, P2)
		c.set(x1 - 1, yy, OUT); c.set(x1 - 2, yy, P0); c.set(x1 - 3, yy, P0)
	c.hline(x, base - 1, w, P0)
	# tympanum: blue ground with painted figures
	inner = h - 8
	for yy in range(base - inner, base - 3):
		half = (yy - (base - inner)) / inner * (w / 2 - 12)
		c.hline(int(cx - half), yy, int(2 * half), U0)
	for i in range(-3, 4):
		fx = int(cx + i * (w / 2 - 20) / 4)
		fy = base - 4 - max(3, int(inner * 0.65 - abs(i) * inner * 0.18))
		if fy >= base - 4:
			continue
		col = (R1, O1, P2, S2, P2, O1, R1)[i + 3]
		c.rect(fx - 1, fy, 3, base - 4 - fy, col)
		c.set(fx, fy - 1, S2)
	# gilt statues: one on top, two at the corners
	for sx, sy in ((int(cx) - 2, base - h - 9), (x + 1, base - 9), (x + w - 6, base - 9)):
		c.rect(sx, sy + 2, 5, 6, O1); c.vline(sx, sy + 2, 6, O2); c.rect(sx + 1, sy, 3, 2, O2)
		c.vline(sx + 4, sy + 2, 6, O0)
		c.outline_rect(sx - 1, sy - 1, 7, 10, OUT)


def dark_porch(c: Canvas, x: int, w: int, top: int, bottom: int, rng,
		door_w: int = 30) -> None:
	"""The shady wall behind a row of columns, with a big bronze door."""
	c.rect(x, top, w, bottom - top, D1)
	for yy in range(top, bottom, 10):
		c.hline(x, yy, w, D2 if (yy // 10) % 2 else D1)
	c.rect(x, top, w, 4, OUT)
	dx = x + (w - door_w) // 2; dh = min(bottom - top - 12, door_w * 2)
	c.rect(dx - 3, bottom - dh - 3, door_w + 6, dh + 3, P1)
	c.rect(dx, bottom - dh, door_w, dh, O0)
	c.vline(dx + door_w // 2, bottom - dh, dh, D2)
	for py in range(bottom - dh + 4, bottom - 2, 8):
		for px in (dx + 3, dx + door_w // 2 + 3):
			c.rect(px, py, door_w // 2 - 6, 5, O1); c.hline(px, py, door_w // 2 - 6, O2)
	c.outline_rect(dx - 4, bottom - dh - 4, door_w + 8, dh + 4, OUT)


def arch(c: Canvas, x: int, top: int, w: int, bottom: int, inner=D1) -> None:
	"""A round-headed opening with a stone ring."""
	r = w / 2; cx = x + r
	for yy in range(top, bottom):
		for xx in range(x, x + w):
			dy = top + r - yy
			if dy <= 0 or (xx + 0.5 - cx) ** 2 + dy * dy <= r * r:
				c.set(xx, yy, inner)
	for xx in range(x - 2, x + w + 2):  # ring of voussoirs
		for yy in range(top - 2, int(top + r) + 1):
			dy = top + r - yy
			d = ((xx + 0.5 - cx) ** 2 + dy * dy) ** 0.5
			if r <= d < r + 2:
				c.set(xx, yy, P2 if xx < cx else P0)
	c.set(int(cx), top - 2, P2); c.set(int(cx), top - 3, O2)


def inscription(c: Canvas, x: int, y: int, w: int, rng, col=R1) -> None:
	"""A row of carved letters, painted red, as they did."""
	bd.graffiti(c, x, y, max(1, w // 4), rng, col)


def roof_seen_above(c: Canvas, x: int, w: int, y0: int, y1: int, rng, bright=True) -> None:
	"""A tiled roof behind a facade: thin far slope, then the near slope."""
	ridge = y0 + max(4, (y1 - y0) // 4)
	bd.far_slope(c, x, w, y0, ridge)
	bd.roof_band(c, x, w, ridge, y1, rng, bright)


def temple_front(c: Canvas, x: int, w: int, foot: int, rng, cols: int, col_w: int,
		stone, capital: str, podium_h: int, col_top: int, ped_h: int, frieze,
		stair_frac: float = 0.7) -> int:
	"""A temple seen from the front, standing on foot. Returns the podium top."""
	ptop = foot - podium_h
	sw = int((w - 16) * stair_frac)
	if sw > 0:
		podium(c, x + 8, w - 16, ptop, foot, rng, x + (w - sw) // 2, x + (w + sw) // 2)
	else:
		podium(c, x + 8, w - 16, ptop, foot, rng)
	dark_porch(c, x + 14, w - 28, col_top, ptop, rng, max(24, w // 7))
	colonnade(c, x + 14, x + w - 14, cols, col_top, ptop, col_w, stone, capital)
	ent_top = entablature(c, x + 10, w - 20, col_top, frieze, rng)
	pediment(c, x + 6, w - 12, ent_top, ped_h, rng)
	return ptop
