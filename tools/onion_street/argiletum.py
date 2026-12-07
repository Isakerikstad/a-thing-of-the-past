"""The Argiletum: the booksellers' street that runs south from the Subura to
the Forum. A tall map (44x84 tiles): you walk down it, not across.

Main street down the middle. Blocks of flats either side, each with its
shopfronts facing south onto a cross alley. The last alley is a piazza
under the Forum's great wall; its gate is open and leads into the Forum.
"""
import random

from PIL import Image

from pixels import *
import buildings as bd
import ground as gd
import mapkit

TS = 16
W_TILES, H_TILES = 44, 84
MAP_W, MAP_H = W_TILES * TS, H_TILES * TS

ST_X0, ST_X1 = 16 * TS, 28 * TS          # main street, sidewalks included
ROAD_X0, ROAD_X1 = ST_X0 + 32, ST_X1 - 32
FACADE_H = 144
# Blocks of flats: (roof top y, facade foot y). Alleys run below each.
ROWS = [(0, 20 * TS), (25 * TS, 45 * TS), (51 * TS, 71 * TS)]
WALL_Y0 = 77 * TS                         # the Forum wall starts here
GATE_X0, GATE_X1 = ROAD_X0 + 8, ROAD_X1 - 8

# Shopfronts per row: (first tile, width, kind, scheme). West block, east block.
FACADES = [
	[(0, 7, "shut", "cream"), (7, 9, "books", "ochre"),
	 (28, 9, "scribes", "white"), (37, 7, "stairs", "terra")],
	[(0, 9, "cobbler", "terra"), (9, 7, "books", "cream"),
	 (28, 7, "books", "white"), (35, 9, "shut", "ochre")],
	[(0, 8, "stairs", "brick"), (8, 8, "scribes", "ochre"),
	 (28, 8, "cobbler", "cream"), (36, 8, "books", "terra")],
]

A1, A2, A3 = ROWS[0][1], ROWS[1][1], ROWS[2][1]   # tops of the three alleys
PLACEMENTS = [
	# main street: book stalls and advert pillars along the sidewalks
	("notice_pillar", ST_X0 + 10, 7 * TS), ("notice_pillar", ST_X1 - 10, 12 * TS),
	("scroll_stall", ST_X0 + 30, 15 * TS), ("crates", ST_X1 - 12, 17 * TS),
	("notice_pillar", ST_X0 + 10, 32 * TS), ("scroll_stall", ST_X1 - 30, 36 * TS),
	("amphora_stack", ST_X0 + 16, 41 * TS), ("notice_pillar", ST_X1 - 10, 60 * TS),
	("scroll_stall", ST_X0 + 30, 64 * TS), ("sacks", ST_X1 - 12, 67 * TS),
	("pigeons", ROAD_X0 + 40, 30 * TS), ("dog", ROAD_X1 - 30, 55 * TS),
	# alley 1
	("scroll_stall", 8 * TS, A1 + 34), ("bench", 3 * TS, A1 + 28),
	("crates", 10, A1 + 40), ("cat", 34 * TS, A1 + 30),
	("scroll_stall", 32 * TS, A1 + 36), ("crates", MAP_W - 10, A1 + 40),
	# alley 2: a school in the street, under the sky
	("teacher_chair", 6 * TS, A2 + 30), ("chalk_board", 8 * TS + 8, A2 + 28),
	("bench", 5 * TS, A2 + 62), ("bench", 8 * TS, A2 + 62),
	("potted_bay", 13 * TS, A2 + 20), ("amphora_stack", 38 * TS, A2 + 30),
	("notice_pillar", 33 * TS, A2 + 24), ("crates", MAP_W - 10, A2 + 60),
	("sacks", 11, A2 + 60),
	# piazza under the Forum wall
	("cypress", GATE_X0 - 40, WALL_Y0 + 2), ("cypress", GATE_X1 + 40, WALL_Y0 + 2),
	("notice_pillar", 6 * TS, WALL_Y0 - 4), ("notice_pillar", 38 * TS, WALL_Y0 - 4),
	("scroll_stall", 10 * TS, A3 + 50), ("bench", 34 * TS, A3 + 56),
	("pigeons", 25 * TS, A3 + 70), ("cat", 3 * TS, A3 + 40),
]
GATE_WALK_X0, GATE_WALK_X1 = 19 * TS, 25 * TS   # whole tiles inside the gate
SPOTS = {"FromOnionStreet": ((ROAD_X0 + ROAD_X1) // 2, 40),
	"FromForum": ((ROAD_X0 + ROAD_X1) // 2, WALL_Y0 - 20)}
SPAWN = SPOTS["FromOnionStreet"]
EXITS = [("ToOnionStreet", (ROAD_X0, 0, ROAD_X1 - ROAD_X0, 12),
	"onion_street", "FromArgiletum", (0, -1)),
	("ToForum", (GATE_WALK_X0, MAP_H - 16, GATE_WALK_X1 - GATE_WALK_X0, 16),
	"forum", "FromArgiletum", (0, 1))]
# People: (node, "npc" or "walker", readable or npc id, texture, x, y)
PEOPLE = [
	("Pillar1", "npc", "argiletum_pillar_1", "readable_spot", ST_X0 + 10, 7 * TS + 10),
	("Pillar2", "npc", "argiletum_pillar_2", "readable_spot", ST_X1 - 10, 60 * TS + 10),
	("School", "npc", "argiletum_school", "readable_spot", 8 * TS + 8, A2 + 40),
	("ForumGate", "npc", "argiletum_forum_gate", "readable_spot", GATE_X0 - 26, WALL_Y0 + 6),
	("Walker1", "walker", "", "extra_a", 22 * TS, 22 * TS),
	("Walker2", "walker", "", "extra_c", 8 * TS, A1 + 60),
	("Walker3", "walker", "", "extra_d", 30 * TS, A2 + 56),
	("Walker4", "walker", "", "extra_b", 20 * TS, A3 + 40),
]


def collides(tx: int, ty: int) -> bool:
	if ty >= WALL_Y0 // TS:
		return not (GATE_WALK_X0 // TS <= tx < GATE_WALK_X1 // TS)
	if ST_X0 // TS <= tx < ST_X1 // TS:
		return False
	return any(top // TS <= ty < foot // TS for top, foot in ROWS)


# ---------------------------------------------------------------- shopfronts

def _scroll_shelves(c: Canvas, x: int, y: int, w: int, rows: int, rng) -> None:
	"""Pigeonholes full of scrolls, the way bookshops kept them."""
	for r in range(rows):
		sy = y + r * 9
		c.rect(x, sy, w, 9, S0); c.hline(x, sy + 8, w, D2)
		for hx in range(x + 1, x + w - 6, 7):
			c.rect(hx, sy + 1, 6, 7, D1)
			for k in range(rng.randint(1, 3)):
				col = rng.choice((P2, P1, O2))
				c.rect(hx + 1, sy + 6 - k * 2, 4, 2, col); c.set(hx + 1, sy + 6 - k * 2, S0)


def shop_books(c: Canvas, x: int, w: int, rng) -> None:
	ob = bd.NORTH_BOTTOM; top = bd.GF_TOP
	ow = w - 46
	bd.opening(c, x + 8, top + 8, ow, ob)
	_scroll_shelves(c, x + 11, top + 12, ow - 6, 3, rng)
	c.rect(x + 12, ob - 10, ow - 8, 8, S1); c.hline(x + 12, ob - 10, ow - 8, S2)
	bd.door(c, x + w - 32, top + 10, 18, ob, rng, rng.choice((S0, U0, G0)))
	bd.awning(c, x + 6, ow + 4, top - 6, rng.choice((U1, G1, R1)), P2)
	# notices pinned on the door posts: lists of new books
	for px in (x + 2, x + w - 12):
		bd.painted_notice(c, px, top + 12, 10, 14, rng)


def shop_scribes(c: Canvas, x: int, w: int, rng) -> None:
	ob = bd.NORTH_BOTTOM; top = bd.GF_TOP
	ow = w - 46
	bd.opening(c, x + 8, top + 8, ow, ob)
	for dx in range(x + 14, x + ow - 8, 26):  # copy desks, each with a lamp
		c.rect(dx, ob - 16, 18, 3, S1); c.hline(dx, ob - 16, 18, S2)
		c.vline(dx + 2, ob - 13, 11, D2); c.vline(dx + 15, ob - 13, 11, D2)
		c.rect(dx + 4, ob - 19, 8, 3, P2); c.set(dx + 4, ob - 19, S0)
		bd.lamp_item(c, dx + 13, ob - 17, rng)
	bd.shelves(c, x + 12, top + 12, ow - 8, 1, bd.jug_item, rng)
	bd.door(c, x + w - 32, top + 10, 18, ob, rng, rng.choice((S0, U0)))


def shop_cobbler(c: Canvas, x: int, w: int, rng) -> None:
	bd.shop_generic(c, x, w, "cobbler", rng, bd.NORTH_BOTTOM)


bd.SHOPS.update({"books": shop_books, "scribes": shop_scribes, "cobbler": shop_cobbler})


# ---------------------------------------------------------------- painting

def paint_ground(c: Canvas, rng) -> None:
	# alleys and piazza first, then the main street over them
	for i, (top, foot) in enumerate(ROWS):
		y1 = ROWS[i + 1][0] if i + 1 < len(ROWS) else WALL_Y0
		gd.slabs(c, 0, foot, MAP_W, foot + 28, rng, 7, 10, 22)
		c.hline(0, foot + 28, MAP_W, P0); c.hline(0, foot + 29, MAP_W, B2)
		if i == 2:
			gd.slabs(c, 0, foot + 30, MAP_W, y1, rng, 12, 20, 36)
		else:
			gd.dirt(c, 0, foot + 30, MAP_W, y1, rng)
			for _ in range(10):
				gd.tuft(c, rng.randrange(4, MAP_W - 4), rng.randrange(foot + 34, y1 - 2), rng)
		gd.ambient_strip(c, 0, MAP_W, foot, 3)
	gd.polygonal_paving(c, ROAD_X0, 0, ROAD_X1, WALL_Y0, rng)
	for x0, x1 in ((ST_X0, ROAD_X0), (ROAD_X1, ST_X1)):
		gd.slabs(c, x0, 0, x1, WALL_Y0, rng, 9, 8, 14)
	for y in range(WALL_Y0):
		c.set(ROAD_X0, y, B0); c.set(ROAD_X1 - 1, y, B0)
		if y % 2 == 0:
			c.shade(ROAD_X0 + 1, y)
	gd.puddle(c, ROAD_X0 + 30, 40 * TS, 9, 4)
	gd.puddle(c, 20 * TS, A3 + 40, 10, 4)
	for y in range(48, WALL_Y0 - 40, 200):
		gd.drain(c, ROAD_X0 + 4, y)


def paint_block_roofs(c: Canvas, top: int, rng) -> None:
	for x, w in ((0, ST_X0), (ST_X1, MAP_W - ST_X1)):
		bd.far_slope(c, x, w, top, top + 28)


def roof_details(c: Canvas, row: int, top: int, rng) -> None:
	"""Party walls between houses, light wells, and one rich courtyard."""
	for tx, tw, kind, scheme in FACADES[row]:
		c.vline(tx * TS, top, 28, OUT)
		c.vline(tx * TS, top + 28, 3, OUT)
	for i, (x, w) in enumerate(((0, ST_X0), (ST_X1, MAP_W - ST_X1))):
		if (row + i) % 2 == 0:
			bd.peristyle(c, x + w // 2 - 56, top + 44, 112, 64, rng)
		else:
			for lx in (x + 24, x + w - 72):
				bd.light_well(c, lx + rng.randrange(0, 16), top + 50, rng.randint(28, 40), 26)


def _in_gate(x: int, y: int) -> bool:
	"""True inside the gate's opening (under the arch)."""
	r = (GATE_X1 - GATE_X0) // 2; cx, top = (GATE_X0 + GATE_X1) // 2, WALL_Y0 + 20
	dy = top + r - y
	return GATE_X0 <= x < GATE_X1 and y >= top and (dy <= 0 or (x + 0.5 - cx) ** 2 + dy * dy <= r * r)


def paint_forum_wall(c: Canvas, rng) -> None:
	"""The Forum's huge stone fire wall, with its gate open. Through it you
	see the Forum's sunny paving."""
	h = MAP_H - WALL_Y0
	c.rect(0, WALL_Y0, MAP_W, h, B1)
	for y in range(WALL_Y0, MAP_H, 10):  # big squared blocks, rough faced
		off = 0 if (y // 10) % 2 else 18
		c.hline(0, y, MAP_W, B0)
		for x in range(off, MAP_W, 36):
			c.vline(x, y, 10, B0)
			c.hline(x + 1, y + 1, 34, B2)
	c.speckle(0, WALL_Y0, MAP_W, h, rng, 0.05, lambda a, b: c.shade(a, b))
	c.rect(0, WALL_Y0, MAP_W, 4, P1); c.hline(0, WALL_Y0, MAP_W, P2)
	gw = GATE_X1 - GATE_X0; r = gw // 2
	cx, top = (GATE_X0 + GATE_X1) // 2, WALL_Y0 + 20
	for y in range(top, MAP_H):  # shade under the vault, sunlit paving beyond
		for x in range(GATE_X0, GATE_X1):
			if _in_gate(x, y):
				far = y - top
				col = OUT if far < r * 0.6 else D1 if far < r else P0 if (x + y) % 7 else B2
				if far >= r + 12:
					col = P1 if (x // 12 + y // 6) % 5 else P0
				c.set(x, y, col)
	for lx, sgn in ((GATE_X0, 1), (GATE_X1 - 1, -1)):  # bronze doors swung open
		for i in range(10):
			c.vline(lx + sgn * i, top + r - 8 + i // 2, MAP_H - top - r + 8, O0 if i % 3 else O1)
	bd.painted_notice(c, GATE_X0 - 40, top + 14, 28, 18, rng)
	bd.charm(c, cx - 2, top - 10)


def paint_walls(c: Canvas, rng) -> None:
	for i, (top, foot) in enumerate(ROWS):
		paint_block_roofs(c, top, rng)
		bd.set_street_foot(foot)
		for tx, tw, kind, scheme in FACADES[i]:
			bd.north_building(c, tx, tw, kind, scheme, foot - FACADE_H, rng, top + 28)
		roof_details(c, i, top, rng)
		c.vline(ST_X0 - 1, top, foot - top, OUT)
		c.vline(ST_X1, top, foot - top, OUT)
	paint_forum_wall(c, rng)


def paint_overhead(c: Canvas, rng) -> None:
	for y in (11 * TS, 38 * TS, 62 * TS):  # washing strung across the street
		bd.laundry(c, ST_X0 - 6, ST_X1 + 6, y, rng)


def lift_gate_arch(w: Image.Image, o: Image.Image) -> None:
	"""The wall over the gate goes in Overhead, so you walk under the arch."""
	for y in range(WALL_Y0, MAP_H):
		for x in range(GATE_WALK_X0, GATE_WALK_X1):
			if not _in_gate(x, y):
				o.putpixel((x, y), w.getpixel((x, y)))
				w.putpixel((x, y), CLEAR)


SPEC = {
	"name": "argiletum", "node": "Argiletum",
	"script": "res://scenes/maps/city_map.gd",
	"size": (W_TILES, H_TILES), "collides": collides,
	"placements": PLACEMENTS, "spots": SPOTS, "spawn": SPAWN,
	"exits": EXITS, "people": PEOPLE,
	"preview": "tools/onion_street/preview_argiletum.png",
}


def build() -> None:
	mapkit.make_props()
	g = Image.new("RGBA", (MAP_W, MAP_H), CLEAR)
	w = Image.new("RGBA", (MAP_W, MAP_H), CLEAR)
	o = Image.new("RGBA", (MAP_W, MAP_H), CLEAR)
	gc = Canvas(g)
	paint_ground(gc, random.Random(176))
	paint_walls(Canvas(w), random.Random(1976))
	paint_overhead(Canvas(o), random.Random(76))
	lift_gate_arch(w, o)
	mapkit.prop_shadows(gc, PLACEMENTS)
	mapkit.build(SPEC, g, w, o)
