"""Painted backgrounds for cut_03, cut_04 (three places) and cut_05.

Every place is a back layer (RGB, 2304x1296) and a front layer (RGBA,
same size) that slides faster. Text is added in Godot, never painted.
"""
import random

from PIL import Image, ImageDraw

from brush import paint, vgradient, glow, shade

W, H = 2304, 1296
CLAY = (176, 104, 62)
CLAY_DARK = (128, 72, 44)
PLASTER = (220, 200, 160)
RED = (150, 46, 42)
OCHRE = (196, 146, 64)
WOOD = (104, 70, 44)
WOOD_DARK = (70, 46, 32)
STONE = (88, 90, 98)


def _e(d, cx, cy, rx, ry, fill):
	d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=fill)


def _lamp(d, x, y, s, rng):
	"""A clay oil lamp seen from the side: body, nozzle, a little handle."""
	tone = rng.randint(-14, 14)
	body = tuple(max(0, min(255, c + tone)) for c in CLAY)
	_e(d, x, y, 46 * s, 22 * s, body)
	d.polygon([(x + 36 * s, y - 12 * s), (x + 74 * s, y - 8 * s), (x + 70 * s, y + 8 * s), (x + 36 * s, y + 12 * s)], fill=body)
	_e(d, x, y - 14 * s, 26 * s, 8 * s, CLAY_DARK)
	_e(d, x + 70 * s, y, 7 * s, 6 * s, (50, 34, 28))
	d.line([(x - 46 * s, y - 6 * s), (x - 64 * s, y - 20 * s)], fill=body, width=int(10 * s))


def _shelves(d, x0, x1, rows, rng, lamps=True):
	for y in rows:
		d.rectangle([x0, y, x1, y + 34], fill=WOOD)
		d.rectangle([x0, y + 34, x1, y + 48], fill=WOOD_DARK)
		if lamps:
			x = x0 + 70
			while x < x1 - 60:
				_lamp(d, x, y - 26, rng.uniform(0.9, 1.1), rng)
				x += rng.randint(120, 150)


def _wall(size, base, band=None, band_top=0.72):
	img = vgradient(size, tuple(c + 10 for c in base), tuple(c - 30 for c in base))
	if band:
		d = ImageDraw.Draw(img)
		d.rectangle([0, int(size[1] * band_top), size[0], size[1]], fill=band)
	return img


# ---------------- cut_03: Crispus's lamp stall ----------------

def stall():
	rng = random.Random(3)
	back = _wall((W, H), (186, 150, 100), band=RED, band_top=0.78)
	d = ImageDraw.Draw(back)
	# the doorway to the bright street on the left
	d.rectangle([0, 120, 360, H], fill=(236, 216, 170))
	d.rectangle([360, 120, 400, H], fill=WOOD_DARK)
	_shelves(d, 460, W - 80, [300, 560, 820], rng)
	# the winged charm with bells over the door: shape only, no detail needed
	d.line([(600, 0), (600, 130)], fill=(60, 50, 40), width=6)
	_e(d, 600, 160, 40, 24, (160, 120, 50))
	d.polygon([(560, 150), (470, 110), (500, 170)], fill=(170, 130, 60))
	d.polygon([(640, 150), (730, 110), (700, 170)], fill=(170, 130, 60))
	for bx in (520, 600, 680):
		_e(d, bx, 214, 14, 16, (190, 160, 70))
	glow(back, (180, 600), 900, (255, 236, 190), 0.45)
	shade(back, amount=0.3)
	front = Image.new("RGBA", (W, H), (0, 0, 0, 0))
	f = ImageDraw.Draw(front)
	# the heap of lamps you landed in: low in the middle, piled up at the sides
	for _ in range(110):
		x = rng.randint(-40, W + 40)
		edge = abs(x - W / 2) / (W / 2)
		y = rng.randint(int(1300 - 160 - 520 * edge ** 2), 1320)
		_lamp(f, x, y, rng.uniform(1.6, 2.4), rng)
	for _ in range(14):  # broken bits
		x, y = rng.randint(0, W), rng.randint(1150, 1290)
		f.polygon([(x, y), (x + rng.randint(30, 70), y - rng.randint(10, 40)), (x + rng.randint(20, 60), y + 20)], fill=CLAY_DARK)
	return paint(back, 301), paint(front, 302, brushes=(18, 9), detail=0.4)


# ---------------- cut_04: Asellina's tavern ----------------

def tavern():
	rng = random.Random(4)
	back = _wall((W, H), (200, 170, 130), band=RED, band_top=0.62)
	d = ImageDraw.Draw(back)
	d.rectangle([0, 0, W, 90], fill=WOOD_DARK)
	for x in range(80, W, 260):
		d.rectangle([x, 0, x + 40, 110], fill=WOOD)
	_shelves(d, 200, W - 200, [360], rng, lamps=False)
	x = 260
	while x < W - 240:  # amphorae on the shelf
		_e(d, x, 280, 40, 70, (166, 96, 60))
		d.rectangle([x - 12, 190, x + 12, 220], fill=(150, 86, 54))
		x += rng.randint(110, 140)
	for x in range(300, W - 300, 340):  # hanging sausages
		for k in range(4):
			_e(d, x + k * 26, 170 + (k % 2) * 30, 12, 46, (120, 50, 40))
	glow(back, (W // 2, 300), 1100, (255, 210, 140), 0.35)
	shade(back, amount=0.3)
	front = Image.new("RGBA", (W, H), (0, 0, 0, 0))
	f = ImageDraw.Draw(front)
	# the marble counter with round jars set into it
	f.rectangle([0, 1000, W, H], fill=(214, 206, 192))
	f.rectangle([0, 980, W, 1010], fill=(236, 230, 220))
	for x in range(220, W, 420):
		_e(f, x, 1010, 110, 30, (60, 40, 36))
	# veins in the marble
	for _ in range(30):
		x, y = rng.randint(0, W), rng.randint(1040, H)
		f.line([(x, y), (x + rng.randint(60, 200), y + rng.randint(-30, 30))], fill=(176, 170, 160), width=4)
	# Uncle's old wine jar with the stuck cork, front left
	_e(f, 380, 860, 150, 190, (150, 96, 60))
	f.rectangle([330, 640, 430, 700], fill=(140, 88, 56))
	_e(f, 380, 640, 62, 18, (110, 70, 44))
	_e(f, 380, 646, 34, 12, (196, 160, 110))
	return paint(back, 401), paint(front, 402, brushes=(18, 9), detail=0.4)


# ---------------- cut_04: Scaurus's crossroads shrine ----------------

def shrine():
	rng = random.Random(5)
	back = vgradient((W, H), (150, 186, 206), (226, 214, 190))
	d = ImageDraw.Draw(back)
	d.rectangle([0, 200, W, H], fill=PLASTER)
	d.rectangle([0, 200, W, 240], fill=(180, 160, 124))
	for x in range(120, W, 420):  # windows above
		d.rectangle([x, 300, x + 140, 470], fill=(70, 56, 50))
	d.rectangle([0, 900, W, H], fill=RED)
	# the painted shrine: red panel, two snakes, an altar in front
	d.rectangle([760, 380, 1540, 1000], fill=(150, 40, 36))
	d.polygon([(720, 380), (1150, 230), (1580, 380)], fill=(220, 210, 190))
	for side in (-1, 1):
		pts = [(1150 + side * (120 + k * 14), 920 - k * 60 + (k % 2) * 40 * side) for k in range(9)]
		d.line(pts, fill=(200, 170, 70), width=26, joint="curve")
	_e(d, 1150, 560, 60, 80, (236, 226, 200))  # the painted genius in the middle
	d.rectangle([1100, 620, 1200, 820], fill=(236, 226, 200))
	# cypresses
	for cx in (500, 1800):
		d.polygon([(cx, 140), (cx - 110, 1000), (cx + 110, 1000)], fill=(60, 80, 48))
		d.rectangle([cx - 14, 1000, cx + 14, 1080], fill=WOOD_DARK)
	glow(back, (500, 100), 1200, (255, 240, 200), 0.3)
	shade(back, amount=0.25)
	front = Image.new("RGBA", (W, H), (0, 0, 0, 0))
	f = ImageDraw.Draw(front)
	f.rectangle([640, 1040, 1660, H], fill=(196, 186, 166))  # the altar stone
	f.rectangle([600, 1010, 1700, 1060], fill=(216, 206, 186))
	# the complaints pot, right
	_e(f, 1980, 1120, 170, 160, (150, 90, 56))
	_e(f, 1980, 975, 110, 30, (90, 56, 40))
	for _ in range(6):  # complaints sticking out
		x = 1910 + rng.randint(0, 130)
		f.rectangle([x, 900 + rng.randint(0, 40), x + 30, 990], fill=(230, 220, 190))
	return paint(back, 501), paint(front, 502, brushes=(18, 9), detail=0.4)


# ---------------- cut_04: Hermeros's door ----------------

def door():
	back = _wall((W, H), (226, 216, 196), band=RED, band_top=0.8)
	d = ImageDraw.Draw(back)
	# the big studded double door
	d.rectangle([760, 140, 1540, H], fill=(70, 40, 30))
	d.rectangle([780, 160, 1140, H], fill=(96, 58, 38))
	d.rectangle([1160, 160, 1520, H], fill=(96, 58, 38))
	for x in range(810, 1520, 60):
		for y in range(200, H, 90):
			if not 1130 < x < 1170:
				_e(d, x, y, 9, 9, (196, 160, 80))
	_e(d, 1100, 700, 30, 30, (210, 170, 80))  # knockers
	_e(d, 1200, 700, 30, 30, (210, 170, 80))
	d.polygon([(700, 140), (1150, 20), (1600, 140)], fill=(206, 196, 176))
	# a gilded plaque (Hermeros had it made) and painted columns
	d.rectangle([1000, 50, 1300, 120], fill=(206, 170, 70))
	for x in (560, 1660):
		d.rectangle([x, 120, x + 90, H], fill=(236, 230, 214))
	glow(back, (400, 200), 1300, (255, 240, 210), 0.35)
	shade(back, amount=0.3)
	front = Image.new("RGBA", (W, H), (0, 0, 0, 0))
	f = ImageDraw.Draw(front)
	f.rectangle([0, 1150, W, H], fill=(176, 170, 160))  # the step
	f.rectangle([0, 1140, W, 1170], fill=(206, 200, 190))
	for cx in (260, 2040):  # potted bay trees
		f.polygon([(cx - 120, 1290), (cx - 150, 1050), (cx + 150, 1050), (cx + 120, 1290)], fill=(170, 96, 60))
		for k in range(9):
			_e(f, cx + (k % 3 - 1) * 90, 870 + (k // 3) * 70, 110, 80, (64, 92, 52) if k % 2 else (84, 116, 64))
	return paint(back, 601), paint(front, 602, brushes=(18, 9), detail=0.4)


# ---------------- cut_05: the wall at dusk ----------------

def wall_dusk():
	rng = random.Random(7)
	sky = vgradient((W, H), (60, 50, 96), (232, 140, 90))
	d = ImageDraw.Draw(sky)
	for _ in range(40):
		x, y = rng.randint(0, W), rng.randint(0, 400)
		_e(d, x, y, 3, 3, (240, 230, 210))
	far = Image.new("RGBA", (W, H), (0, 0, 0, 0))
	f = ImageDraw.Draw(far)
	x = -100
	while x < W + 100:  # rooftops in silhouette
		w = rng.randint(220, 420)
		top = rng.randint(380, 560)
		f.rectangle([x, top, x + w, H], fill=(70, 46, 56))
		f.polygon([(x - 20, top), (x + w // 2, top - 70), (x + w + 20, top)], fill=(90, 50, 48))
		for wx in range(x + 40, x + w - 40, 90):
			if rng.random() < 0.35:
				f.rectangle([wx, top + 80, wx + 30, top + 130], fill=(240, 180, 90))
		x += w
	wall = Image.new("RGBA", (W, H), (0, 0, 0, 0))
	m = ImageDraw.Draw(wall)
	m.rectangle([140, 560, 2160, H], fill=(214, 184, 150))
	m.rectangle([140, 1080, 2160, H], fill=(150, 56, 46))
	# the painted advert frame where Godot writes the billing
	m.rectangle([420, 640, 1880, 980], fill=(234, 216, 180))
	m.rectangle([420, 640, 1880, 662], fill=(150, 40, 36))
	m.rectangle([420, 958, 1880, 980], fill=(150, 40, 36))
	# older adverts and scrawl, half painted over
	m.rectangle([180, 620, 380, 760], fill=(200, 172, 138))
	m.rectangle([1930, 700, 2120, 900], fill=(200, 170, 136))
	for _ in range(16):
		x, y = rng.randint(200, 2100), rng.randint(1000, 1070)
		m.line([(x, y), (x + rng.randint(20, 60), y + rng.randint(-14, 14))], fill=(90, 60, 54), width=5)
	glow(wall, (2120, 560), 900, (255, 170, 80), 0.35)
	front = Image.new("RGBA", (W, H), (0, 0, 0, 0))
	fr = ImageDraw.Draw(front)
	fr.polygon([(0, 1180), (W, 1220), (W, H), (0, H)], fill=(52, 50, 58))  # the street
	# a torch in an iron bracket on the wall, right
	fr.line([(2200, 760), (2120, 640)], fill=(40, 30, 34), width=22)
	fr.rectangle([2190, 700, 2230, 800], fill=(40, 30, 34))
	fr.polygon([(2090, 640), (2150, 640), (2135, 590), (2105, 590)], fill=(60, 40, 30))
	_e(fr, 2120, 540, 46, 70, (250, 170, 70))
	_e(fr, 2120, 556, 24, 40, (255, 230, 150))
	return (paint(sky, 701, brushes=(36, 18), detail=0.3), paint(far, 702, brushes=(22, 11), detail=0.4),
		paint(wall, 703, brushes=(22, 11), detail=0.4), paint(front, 704, brushes=(16, 8), detail=0.4))


def crispus_back():
	"""Crispus from behind, brush in hand, admiring his work. 300x700."""
	img = Image.new("RGBA", (300, 700), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)
	d.polygon([(40, 690), (60, 260), (240, 260), (260, 690)], fill=(150, 104, 44))
	_e(d, 150, 250, 100, 40, (150, 104, 44))
	_e(d, 150, 160, 86, 96, (196, 140, 100))  # bald head from behind
	_e(d, 120, 120, 30, 18, (226, 180, 140))
	d.rectangle([66, 150, 90, 200], fill=(92, 58, 40))
	d.rectangle([210, 150, 234, 200], fill=(92, 58, 40))
	d.line([(250, 360), (292, 200)], fill=(110, 80, 50), width=14)  # the brush
	_e(d, 292, 196, 12, 18, (150, 40, 36))
	d.rectangle([60, 650, 240, 700], fill=(60, 44, 36))
	shade(img, amount=0.45)
	return paint(img, 705, brushes=(12, 6), detail=0.45)


def build(out_dir: str) -> None:
	for name, fn in (("stall", stall), ("tavern", tavern), ("shrine", shrine), ("door", door)):
		back, front = fn()
		back.save(f"{out_dir}/{name}_back.jpg", quality=90)
		front.save(f"{out_dir}/{name}_front.png", optimize=True)
		print("place", name)
	sky, far, wall, front = wall_dusk()
	sky.save(f"{out_dir}/dusk_sky.jpg", quality=90)
	far.save(f"{out_dir}/dusk_roofs.png", optimize=True)
	wall.save(f"{out_dir}/dusk_wall.png", optimize=True)
	front.save(f"{out_dir}/dusk_front.png", optimize=True)
	crispus_back().save(f"{out_dir}/crispus_back.png", optimize=True)
	print("dusk")
