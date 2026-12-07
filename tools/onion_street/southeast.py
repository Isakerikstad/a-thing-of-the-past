"""New places south-east of the Forum, for the side stories
(data/dialogue/stories.json):

  amphitheatre  the square in front of the amphitheatre: the Baths of Titus
                on the north-west, the amphitheatre's arcades on the
                north-east, the Colossus and the sweating Meta Sudans
                fountain. The Sacra Via comes in from the Forum (west) and
                goes on to the gladiator school (east).
  baths         inside the Baths of Titus: a hot pool, a cold pool, a furnace
  ludus         the gladiator school yard: cells, training posts, sand
  riverbank     the Tiber quay below the Forum: warehouses, barges, the round
                temple of Hercules and a heap of broken oil jars

The Forum's east edge leads here: the Sacra Via to the amphitheatre, the
lane behind the Basilica Julia down to the river.
"""
import math
import random

from PIL import Image

from pixels import *
import buildings as bd
import forum_art as fa
import forum_people as fp
import ground as gd
import homes
import mapkit

TS = 16
OPEN_SCRIPT = "res://scenes/maps/open_map.gd"


def build_map(spec: dict, paint_ground, paint_walls, seed: int) -> None:
	homes.build_map(spec, paint_ground, paint_walls, seed)


# ---------------------------------------------------------------- the amphitheatre square

AW, AH = 84, 40
NF = 16 * TS                         # foot of the north buildings
ROAD_Y0, ROAD_Y1 = NF + 8, NF + 56   # the Sacra Via
BATHS_X0, BATHS_X1 = 2 * TS, 26 * TS
BATHS_DOOR = (13 * TS, 15 * TS)
AMPH_X0 = 36 * TS
AMPH_GATE = (58 * TS, 61 * TS)
SLOPE_Y = 35 * TS                    # the Caelian hill starts here


def amph_collides(tx: int, ty: int) -> bool:
	if ty < NF // TS:
		return not (BATHS_DOOR[0] // TS <= tx < BATHS_DOOR[1] // TS and ty == NF // TS - 1)
	return ty >= SLOPE_Y // TS + 2


def paint_amph_ground(c: Canvas, rng) -> None:
	mw, mh = AW * TS, AH * TS
	gd.slabs(c, 0, 0, mw, mh, rng, 12, 20, 40)
	gd.polygonal_paving(c, 0, ROAD_Y0, mw, ROAD_Y1, rng)
	for xx in range(mw):
		c.set(xx, ROAD_Y0, B0); c.set(xx, ROAD_Y1 - 1, B0)
	homes.grass(c, 0, SLOPE_Y, mw, mh, rng)
	gd.dirt(c, 0, SLOPE_Y - 6, mw, SLOPE_Y + 4, rng)
	gd.ambient_strip(c, 0, mw, NF, 3)
	gd.puddle(c, 22 * TS, 30 * TS, 9, 3)
	for i in range(24):
		bd.graffiti(c, 44 * TS + i * 10, 31 * TS, 2, rng, O0)


def paint_baths_front(c: Canvas, rng) -> None:
	x0, x1 = BATHS_X0, BATHS_X1
	fa.roof_seen_above(c, x0, x1 - x0, 0, 3 * TS, rng)
	bd.wall_fill(c, x0, 3 * TS, x1 - x0, NF - 3 * TS, bd.SCHEMES["brick"], rng)
	for x in range(x0 + 2 * TS, x1 - TS, 3 * TS):  # high bath windows, glazed
		c.rect(x, 4 * TS, 20, 22, U0); c.rect(x + 2, 4 * TS + 2, 16, 18, U1)
		c.hline(x + 2, 4 * TS + 10, 16, U0); c.vline(x + 10, 4 * TS + 2, 18, U0)
		c.outline_rect(x - 1, 4 * TS - 1, 22, 24, OUT)
	fa.dark_porch(c, x0 + TS, x1 - x0 - 2 * TS, 7 * TS + 8, NF - 10, rng, 2 * TS)
	fa.colonnade(c, x0 + TS, x1 - TS, 8, 7 * TS + 8, NF - 10, 7, fa.MARBLE, "ionic")
	fa.entablature(c, x0 + 8, x1 - x0 - 16, 7 * TS + 8, R1, rng)
	fa.steps(c, x0 + 4, x1 - x0 - 8, NF - 10, NF)
	# the door into the baths: a dark gap you walk through
	c.rect(BATHS_DOOR[0], NF - 3 * TS, BATHS_DOOR[1] - BATHS_DOOR[0], 3 * TS, OUT)
	c.rect(BATHS_DOOR[0] + 2, NF - 3 * TS + 2, BATHS_DOOR[1] - BATHS_DOOR[0] - 4, 3 * TS - 2, D1)
	fa.inscription(c, x0 + 4 * TS, 6 * TS + 4, 16 * TS, rng)
	bd.painted_notice(c, BATHS_DOOR[1] + 10, NF - 40, 26, 16, rng)


def paint_amphitheatre(c: Canvas, rng) -> None:
	"""Three storeys of arches and a solid attic, curving away at both ends."""
	x0, x1 = AMPH_X0, AW * TS
	stone = (P2, P1, P0)
	for x in range(x0, x1):
		curve = int(10 * (1 - math.cos((x - x0) / (x1 - x0) * math.pi)) / 2)  # the oval
		c.rect(x, curve, 1, NF - curve, P1)
	fa.ashlar(c, x0, 0, x1 - x0, NF, P1, rng, 24, 10)
	storeys = [(NF - 66, NF - 4), (NF - 138, NF - 80), (NF - 206, NF - 152)]
	for top, bottom in storeys:
		for i, ax in enumerate(range(x0 + 8, x1 - 24, 30)):
			fa.arch(c, ax, top, 20, bottom, D1 if top < NF - 70 else OUT)
			if top < NF - 70 and i % 2:
				c.rect(ax + 7, bottom - 22, 6, 18, P2); c.ellipse(ax + 10, bottom - 25, 3, 3, P2)  # statues
				c.set(ax + 9, bottom - 18, R1)
			c.rect(ax + 23, top - 2, 4, bottom - top, P2)          # half-columns
			c.vline(ax + 26, top - 2, bottom - top, P0)
		c.rect(x0, bottom, x1 - x0, 6, P2); c.hline(x0, bottom + 5, x1 - x0, P0)
	c.rect(x0, 0, x1 - x0, NF - 210, P1)                         # the attic
	for x in range(x0 + 16, x1, 48):
		c.rect(x, 6, 12, 8, D1)                                     # its little windows
		c.rect(x + 20, 2, 3, 12, S0)                                # awning masts
	# darker at both ends, where it curves away from you
	for x in range(x0, x1):
		t = (x - x0) / (x1 - x0)
		if t < 0.12 or t > 0.9:
			for y in range(0, NF):
				if (x + y) % (2 if t < 0.06 or t > 0.96 else 3) == 0:
					c.shade(x, y)
	# the numbered gate, shut till the Games
	gx0, gx1 = AMPH_GATE
	c.rect(gx0, NF - 60, gx1 - gx0, 58, S0)
	for xx in range(gx0 + 2, gx1, 4):
		c.vline(xx, NF - 58, 56, D2)
	c.rect(gx0 + 18, NF - 72, 12, 8, P2); bd.graffiti(c, gx0 + 20, NF - 70, 2, rng, R1)


def paint_amph_walls(c: Canvas, rng) -> None:
	paint_baths_front(c, rng)
	# between them: the brick precinct wall of the Temple of Venus and Rome
	bd.roof_band(c, BATHS_X1, AMPH_X0 - BATHS_X1, 2 * TS, 6 * TS, rng)
	bd.wall_fill(c, BATHS_X1, 6 * TS, AMPH_X0 - BATHS_X1, NF - 6 * TS, bd.SCHEMES["cream"], rng)
	bd.dado(c, BATHS_X1, AMPH_X0 - BATHS_X1, NF - 16, NF, bd.SCHEMES["cream"], rng)
	c.rect(0, 0, BATHS_X0, NF, P1); fa.ashlar(c, 0, 0, BATHS_X0, NF, P1, rng)
	paint_amphitheatre(c, rng)
	bd.eave_shadow(c, 0, AW * TS, NF)
	# the Caelian hill: a bank of grass along the bottom
	for x in range(0, AW * TS):
		for y in range(SLOPE_Y + 2 * TS, AH * TS):
			c.set(x, y, G1 if (x * 3 + y) % 7 else G0)
	c.hline(0, SLOPE_Y + 2 * TS, AW * TS, G2)


AMPH_PLACEMENTS = [
	("meta_sudans", 30 * TS, 27 * TS), ("colossus", 31 * TS, NF + 2),
	("umbrella_pine", 6 * TS, SLOPE_Y + 2 * TS), ("umbrella_pine", 40 * TS, SLOPE_Y + 2 * TS),
	("cypress", 18 * TS, SLOPE_Y + 30), ("umbrella_pine", 64 * TS, SLOPE_Y + 2 * TS),
	("cypress", 74 * TS, SLOPE_Y + 30), ("cypress", 52 * TS, SLOPE_Y + 30),
	("fish_stall", 46 * TS, 28 * TS), ("bench", 24 * TS, 31 * TS), ("bench", 36 * TS, 31 * TS),
	("potted_bay", BATHS_DOOR[0] - 14, NF + 10), ("potted_bay", BATHS_DOOR[1] + 14, NF + 10),
	("pigeons", 34 * TS, 23 * TS), ("pigeons", 60 * TS, 30 * TS), ("dog", 12 * TS, 30 * TS),
	("crates", 50 * TS, NF + 14), ("amphora_stack", 70 * TS, NF + 12),
	("notice_pillar", 54 * TS, 26 * TS),
]

AMPHITHEATRE = {
	"name": "amphitheatre", "node": "Amphitheatre", "script": OPEN_SCRIPT,
	"size": (AW, AH), "collides": amph_collides, "placements": AMPH_PLACEMENTS,
	"spots": {
		"FromForum": (24, (ROAD_Y0 + ROAD_Y1) // 2),
		"FromBaths": ((BATHS_DOOR[0] + BATHS_DOOR[1]) // 2, NF + 20),
		"FromLudus": (AW * TS - 24, (ROAD_Y0 + ROAD_Y1) // 2),
		"WakeUp": (31 * TS, 32 * TS),
	},
	"spawn": (24, (ROAD_Y0 + ROAD_Y1) // 2),
	"exits": [
		("ToForum", (0, ROAD_Y0, 12, ROAD_Y1 - ROAD_Y0), "forum", "FromAmphitheatre", (-1, 0)),
		("ToBaths", (BATHS_DOOR[0], NF - 14, BATHS_DOOR[1] - BATHS_DOOR[0], 14), "baths", "FromStreet", (0, -1)),
		("ToLudus", (AW * TS - 12, ROAD_Y0, 12, ROAD_Y1 - ROAD_Y0), "ludus", "FromAmphitheatre", (1, 0)),
	],
	"people": [
		("Dexter", "npc", "dexter", "dexter", 52 * TS, NF + 24),
		("Lentulus", "npc", "lentulus", "lentulus", 42 * TS, 31 * TS),
		("Gate", "npc", "amph_gate", "readable_spot", (AMPH_GATE[0] + AMPH_GATE[1]) // 2, NF + 6),
		("Colossus", "npc", "amph_colossus", "readable_spot", 31 * TS, NF + 10),
		("MetaSudans", "npc", "amph_meta_sudans", "readable_spot", 30 * TS, 27 * TS + 8),
		("GamesNotice", "npc", "amph_notice", "readable_spot", 54 * TS, 26 * TS + 6),
		("BathsSign", "npc", "amph_baths_sign", "readable_spot", BATHS_DOOR[1] + 23, NF + 6),
		("Walker1", "walker", "", "extra_a", 10 * TS, 26 * TS),
		("Walker2", "walker", "", "extra_b", 40 * TS, 22 * TS),
		("Walker3", "walker", "", "extra_c", 66 * TS, 27 * TS),
		("Walker4", "walker", "", "extra_d", 20 * TS, 33 * TS),
		("Walker5", "walker", "", "extra_a", 76 * TS, 32 * TS),
	],
	"preview": "tools/onion_street/preview_amphitheatre.png",
}


# ---------------------------------------------------------------- the baths

BW, BH = 30, 18
FACE_Y0, FACE_Y1 = TS, 5 * TS
DOOR_X = (BW // 2 - 1) * TS
HOT = (2 * TS, 7 * TS, 11 * TS, 12 * TS)     # x0, y0, x1, y1
COLD = (19 * TS, 7 * TS, 28 * TS, 12 * TS)


def _in(rect, tx: int, ty: int) -> bool:
	return rect[0] // TS <= tx < rect[2] // TS and rect[1] // TS <= ty < rect[3] // TS


def baths_collides(tx: int, ty: int) -> bool:
	if ty < FACE_Y1 // TS or tx == 0 or tx == BW - 1 or _in(HOT, tx, ty) or _in(COLD, tx, ty):
		return True
	return ty == BH - 1 and not (DOOR_X // TS <= tx < DOOR_X // TS + 2)


def pool(w: Canvas, rect, hot: bool, rng) -> None:
	x0, y0, x1, y1 = rect
	w.rect(x0, y0, x1 - x0, y1 - y0, P2)
	w.rect(x0 + 4, y0 + 4, x1 - x0 - 8, y1 - y0 - 8, U0 if hot else U1)
	w.rect(x0 + 5, y0 + 8, x1 - x0 - 10, y1 - y0 - 13, U1 if hot else U2)
	w.hline(x0 + 4, y0 + 4, x1 - x0 - 8, OUT)
	for _ in range((x1 - x0) // 4):
		w.hline(rng.randrange(x0 + 8, x1 - 12), rng.randrange(y0 + 10, y1 - 8), 4, P2 if hot else U2)
	w.hline(x0, y1 - 1, x1 - x0, P0)
	if hot:  # steam
		for _ in range(30):
			sx, sy = rng.randrange(x0 + 6, x1 - 6), rng.randrange(y0 - 10, y1 - 12)
			w.set(sx, sy, P2); w.set(sx + 1, sy - 1, P2)


def paint_baths(g: Canvas, w: Canvas, rng) -> None:
	mw, mh = BW * TS, BH * TS
	gd.slabs(g, 0, 0, mw, mh, rng, 16, 16, 32, P2)
	for x, y, ww, hh in ((0, 0, mw, TS), (0, 0, TS, mh), (mw - TS, 0, TS, mh),
			(0, mh - TS, DOOR_X, TS), (DOOR_X + 2 * TS, mh - TS, mw - DOOR_X - 2 * TS, TS)):
		w.rect(x, y, ww, hh, D1)
		w.speckle(x, y, ww, hh, rng, 0.08, lambda a, b: w.set(a, b, D2))
	w.hline(TS - 1, TS - 1, mw - 2 * TS + 2, OUT)
	# the back wall: marble below, sea-blue paint above, with fish
	w.rect(TS, FACE_Y0, mw - 2 * TS, FACE_Y1 - FACE_Y0, U1)
	w.rect(TS, FACE_Y1 - 24, mw - 2 * TS, 24, P1); w.hline(TS, FACE_Y1 - 24, mw - 2 * TS, P2)
	for x in range(2 * TS, mw - 2 * TS, 40):
		w.ellipse(x + 10, FACE_Y0 + 20 + (x // 40) % 3 * 6, 6, 3, O1)        # a fish
		w.set(x + 4, FACE_Y0 + 20 + (x // 40) % 3 * 6, O1); w.set(x + 13, FACE_Y0 + 19 + (x // 40) % 3 * 6, OUT)
		w.vline(x + 30, FACE_Y0 + 8, 30, U2)                                 # waves
	for x in (6 * TS, 23 * TS):                                              # niches with statues
		fa.arch(w, x, FACE_Y0 + 6, 18, FACE_Y1 - 26, D1)
		w.rect(x + 6, FACE_Y0 + 20, 6, 18, P2); w.ellipse(x + 9, FACE_Y0 + 17, 3, 3, P2)
	pool(w, HOT, True, rng)
	pool(w, COLD, False, rng)
	g.rect(DOOR_X, mh - TS, 2 * TS, TS, P2)
	gd.ambient_strip(g, TS, mw - TS, FACE_Y1, 3)


BATHS_PLACEMENTS = [
	("furnace", 4 * TS, FACE_Y1 + 14), ("bath_bench", 4 * TS, 15 * TS), ("bath_bench", 9 * TS, 15 * TS),
	("bath_bench", 21 * TS, 15 * TS), ("bath_bench", 26 * TS, 15 * TS), ("oil_flasks", 16 * TS, FACE_Y1 + 8),
	("potted_bay", 13 * TS, FACE_Y1 + 6), ("potted_bay", 18 * TS, FACE_Y1 + 6), ("water_jug", 28 * TS, 14 * TS),
]

BATHS = {
	"name": "baths", "node": "Baths", "script": "res://scenes/maps/city_map.gd",
	"size": (BW, BH), "collides": baths_collides, "placements": BATHS_PLACEMENTS,
	"spots": {"FromStreet": (DOOR_X + TS, BH * TS - 34), "WakeUp": (24 * TS, 13 * TS + 8)},
	"spawn": (DOOR_X + TS, BH * TS - 34),
	"exits": [("ToStreet", (DOOR_X, BH * TS - 12, 2 * TS, 12), "amphitheatre", "FromBaths", (0, 1))],
	"people": [
		("Lucilla", "npc", "lucilla", "lucilla", 23 * TS, 13 * TS + 10),
		("Vettius", "npc", "vettius", "vettius", 6 * TS, 13 * TS + 10),
		("HotPool", "npc", "baths_hot", "readable_spot", 7 * TS, 12 * TS + 4),
		("ColdPool", "npc", "baths_cold", "readable_spot", 26 * TS, 12 * TS + 4),
		("Furnace", "npc", "baths_furnace", "readable_spot", 4 * TS, FACE_Y1 + 18),
		("Scrapers", "npc", "baths_strigil", "readable_spot", 16 * TS, FACE_Y1 + 12),
		("Bather1", "walker", "", "extra_b", 15 * TS, 14 * TS),
	],
	"preview": "tools/onion_street/preview_baths.png",
}


# ---------------------------------------------------------------- the gladiator school

LW, LH = 40, 24
LNF = 7 * TS
LGATE = (11 * TS, 15 * TS)        # rows of the west gate, in px


def ludus_collides(tx: int, ty: int) -> bool:
	if ty < LNF // TS or tx == LW - 1 or ty == LH - 1:
		return True
	return tx == 0 and not (LGATE[0] // TS <= ty < LGATE[1] // TS)


def paint_ludus_ground(c: Canvas, rng) -> None:
	mw, mh = LW * TS, LH * TS
	gd.dirt(c, 0, 0, mw, mh, rng)
	# the practice ring: raked sand inside a painted line
	c.ellipse(22 * TS, 15 * TS, 12 * TS, 6 * TS, O1)
	c.speckle(10 * TS, 9 * TS, 24 * TS, 12 * TS, rng, 0.05,
		lambda a, b: c.set(a, b, O2) if c.get(a, b) == O1 else None)
	for i in range(360):
		a = math.radians(i)
		c.set(int(22 * TS + 12 * TS * math.cos(a)), int(15 * TS + 6 * TS * math.sin(a)), P2)
	gd.ambient_strip(c, 0, mw, LNF, 3)
	for _ in range(12):  # blood? No. Wine. Officially.
		c.set(rng.randrange(14 * TS, 30 * TS), rng.randrange(11 * TS, 19 * TS), R0)


def paint_ludus_walls(c: Canvas, rng) -> None:
	mw, mh = LW * TS, LH * TS
	sch = bd.SCHEMES["ochre"]
	bd.roof_band(c, 0, mw, 0, 2 * TS, rng)
	bd.wall_fill(c, 0, 2 * TS, mw, LNF - 2 * TS, sch, rng)
	bd.balcony(c, TS, mw - 2 * TS, 4 * TS - 4, rng)
	for x in range(2 * TS, mw - 2 * TS, 2 * TS):   # the cells
		bd.door(c, x, LNF - 30, 14, LNF, rng, S0 if (x // TS) % 4 else R0)
		bd.window(c, x + 2, 2 * TS + 8, 8, 8, sch, rng, None, "grille")
	bd.eave_shadow(c, 0, mw, 2 * TS)
	for x in range(0, mw, 20 * TS):  # in pieces: one long wall paints badly
		homes.low_wall(c, x, mh - TS, min(20 * TS, mw - x), TS, rng)
	for x, y, w, h in ((mw - TS, LNF, TS, mh - LNF - TS),
			(0, LNF, TS, LGATE[0] - LNF), (0, LGATE[1], TS, mh - LGATE[1] - TS)):
		c.rect(x, y, w, h, P1)                       # side walls, seen from above
		c.speckle(x, y, w, h, rng, 0.1, lambda a, b: c.set(a, b, P0))
		c.rect(x + 3, y, w - 6, h, T1)
		c.outline_rect(x, y, w, h, OUT)
	bd.painted_notice(c, 18 * TS, LNF - 40, 40, 16, rng)


LUDUS_PLACEMENTS = [
	("palus", 6 * TS, 10 * TS), ("palus", 9 * TS, 10 * TS), ("palus", 6 * TS, 13 * TS),
	("palus", 9 * TS, 13 * TS), ("palus", 36 * TS, 11 * TS), ("palus", 36 * TS, 15 * TS),
	("weapon_rack", 30 * TS, LNF + 12), ("weapon_rack", 12 * TS, LNF + 12),
	("water_jug", 3 * TS, LNF + 10), ("sacks", 37 * TS, 20 * TS), ("bench", 4 * TS, 20 * TS),
	("dog", 33 * TS, 21 * TS), ("brazier", 26 * TS, LNF + 12),
]

LUDUS = {
	"name": "ludus", "node": "Ludus", "script": "res://scenes/maps/city_map.gd",
	"size": (LW, LH), "collides": ludus_collides, "placements": LUDUS_PLACEMENTS,
	"spots": {"FromAmphitheatre": (24, (LGATE[0] + LGATE[1]) // 2), "WakeUp": (22 * TS, 15 * TS)},
	"spawn": (24, (LGATE[0] + LGATE[1]) // 2),
	"exits": [("ToAmphitheatre", (0, LGATE[0], 12, LGATE[1] - LGATE[0]), "amphitheatre", "FromLudus", (-1, 0))],
	"people": [
		("Pugnax", "npc", "pugnax", "pugnax", 19 * TS, LNF + 20),
		("Amazonia", "npc", "amazonia", "amazonia", 27 * TS, 16 * TS),
		("Ferox", "npc", "ferox", "ferox", 7 * TS + 8, 16 * TS),
		("Rules", "npc", "ludus_rules", "readable_spot", 19 * TS + 4, LNF + 4),
		("Cell", "npc", "ludus_cell", "readable_spot", 34 * TS + 7, LNF + 4),
		("Rack", "npc", "ludus_rack", "readable_spot", 30 * TS, LNF + 18),
		("Recruit1", "walker", "", "extra_c", 16 * TS, 18 * TS),
		("Recruit2", "walker", "", "extra_a", 28 * TS, 12 * TS),
	],
	"preview": "tools/onion_street/preview_ludus.png",
}


# ---------------------------------------------------------------- the river

RW, RH = 72, 30
RNF = 9 * TS
QUAY_Y = 21 * TS                  # edge of the quay; the Tiber below
WEST_LANE = (11 * TS, 16 * TS)    # rows where the lane from the Forum comes in
EAST_LANE_Y = RNF + 3 * TS + 8    # the way upriver to the army camp (castra.py)


def river_collides(tx: int, ty: int) -> bool:
	if ty < RNF // TS or ty >= QUAY_Y // TS:
		return True
	return False


def paint_river_ground(c: Canvas, rng) -> None:
	mw, mh = RW * TS, RH * TS
	gd.slabs(c, 0, RNF, mw, QUAY_Y, rng, 10, 18, 34, P0)
	gd.polygonal_paving(c, 0, WEST_LANE[0], 20 * TS, WEST_LANE[1], rng)
	gd.ambient_strip(c, 0, mw, RNF, 3)
	gd.puddle(c, 40 * TS, 18 * TS, 10, 3)
	gd.puddle(c, 58 * TS, 14 * TS, 6, 2)


def paint_river_walls(c: Canvas, rng) -> None:
	mw, mh = RW * TS, RH * TS
	# warehouses: plain brick, big doors, small high windows (thieves love windows)
	for x0, x1, scheme in ((0, 22 * TS, "brick"), (22 * TS, 46 * TS, "ochre"), (46 * TS, mw, "brick")):
		bd.roof_band(c, x0, x1 - x0, 0, 2 * TS, rng)
		bd.wall_fill(c, x0, 2 * TS, x1 - x0, RNF - 2 * TS, bd.SCHEMES[scheme], rng)
		for x in range(x0 + 2 * TS, x1 - TS, 5 * TS):
			bd.door(c, x, RNF - 40, 28, RNF, rng, S0)
			bd.window(c, x + 2 * TS + 4, 3 * TS, 8, 8, bd.SCHEMES[scheme], rng, None, "grille")
		bd.eave_shadow(c, x0, x1 - x0, 2 * TS)
		bd.graffiti(c, x0 + TS, RNF - 52, 5, rng)
	# the quay wall and the Tiber: brown-green, quick, full of everything
	c.rect(0, QUAY_Y, mw, 10, P1); c.hline(0, QUAY_Y, mw, P2); c.hline(0, QUAY_Y + 9, mw, B1)
	for x in range(0, mw, 24):
		c.vline(x, QUAY_Y + 1, 8, P0)
	for y in range(QUAY_Y + 10, mh):
		for x in range(mw):
			c.set(x, y, G0)
	for _ in range(420):  # ripples running downstream
		x, y = rng.randrange(mw - 6), rng.randrange(QUAY_Y + 12, mh)
		c.hline(x, y, rng.randint(3, 9), rng.choice((G1, G1, U0, G2)))
	# the Pons Aemilius crossing the river at the east end
	for ax in range(56 * TS, mw, 5 * TS):
		c.rect(ax, QUAY_Y + 10, 5 * TS, mh - QUAY_Y - 10, P1)
		fa.arch(c, ax + 12, mh - 3 * TS, 4 * TS - 24, mh, G0)
	c.rect(56 * TS, QUAY_Y + 6, mw - 56 * TS, 8, P2)


RIVER_PLACEMENTS = [
	("vesta_temple", 64 * TS, 19 * TS),           # Hercules the Victor: round, like Vesta's
	("amphora_heap", 34 * TS, 18 * TS), ("amphora_stack", 30 * TS, RNF + 12),
	("amphora_stack", 52 * TS, RNF + 12), ("sacks", 26 * TS, RNF + 10), ("crates", 44 * TS, RNF + 14),
	("crate_pile", 48 * TS, 19 * TS), ("fish_stall", 12 * TS, 19 * TS),
	("mooring_post", 24 * TS, QUAY_Y - 2), ("mooring_post", 42 * TS, QUAY_Y - 2),
	("boat", 28 * TS, QUAY_Y + 50), ("boat", 46 * TS, QUAY_Y + 64),
	("pigeons", 38 * TS, 13 * TS), ("cat", 60 * TS, RNF + 12), ("dog", 20 * TS, 18 * TS),
	("camp_sign", 69 * TS, RNF + 14),             # upriver to the army camp (castra.py)
]

RIVERBANK = {
	"name": "riverbank", "node": "Riverbank", "script": OPEN_SCRIPT,
	"size": (RW, RH), "collides": river_collides, "placements": RIVER_PLACEMENTS,
	"spots": {"FromForum": (24, (WEST_LANE[0] + WEST_LANE[1]) // 2), "WakeUp": (40 * TS, 19 * TS + 8),
		"FromIsland": (59 * TS, QUAY_Y - 36), "FromCastra": (RW * TS - 24, EAST_LANE_Y)},
	"spawn": (24, (WEST_LANE[0] + WEST_LANE[1]) // 2),
	"exits": [("ToForum", (0, WEST_LANE[0], 12, WEST_LANE[1] - WEST_LANE[0]), "forum", "FromRiver", (-1, 0)),
		# down the steps onto the bridge, to the sick ward on the Tiber Island
		("ToIsland", (57 * TS, QUAY_Y - 10, 4 * TS, 10), "hospital", "FromBridge", (0, 1)),
		("ToCastra", (RW * TS - 12, RNF + TS, 12, 5 * TS), "castra", "FromRiver", (1, 0))],
	"people": [
		("IslandSign", "npc", "river_island_sign", "readable_spot", 55 * TS + 8, QUAY_Y - 8),
		("CampSign", "npc", "river_castra_sign", "readable_spot", 69 * TS, RNF + 16),
		("Vibia", "npc", "vibia", "vibia", 44 * TS, 19 * TS),
		("Galla", "npc", "galla", "galla", 12 * TS, 20 * TS),
		("Nauta", "npc", "nauta", "nauta", 26 * TS, QUAY_Y - 6),
		("Hercules", "npc", "river_hercules", "readable_spot", 64 * TS, 19 * TS + 8),
		("Heap", "npc", "river_heap", "readable_spot", 34 * TS, 18 * TS + 8),
		("Water", "npc", "river_water", "readable_spot", 52 * TS, QUAY_Y - 4),
		("Porter1", "walker", "", "extra_d", 30 * TS, 15 * TS),
		("Porter2", "walker", "", "extra_b", 56 * TS, 13 * TS),
		("Porter3", "walker", "", "extra_c", 18 * TS, 13 * TS),
	],
	"preview": "tools/onion_street/preview_riverbank.png",
}


# ---------------------------------------------------------------- people

PEOPLE = {
	# a rich widow at the baths whose clothes keep getting stolen
	"lucilla": lambda: fp.person(O0, S2, U2, P2, bun=True, long_tunic=True, shawl=O1),
	# an old senator in a towel, looking for his ring
	"vettius": lambda: fp.person(P2, S1, P2, P2, beard=P1, belt=R1),
	# a huge recruit who wears other people's clothes
	"ferox": lambda: fp.person(OUT, S0, U2, P2, beard=OUT, belt=S0),
	# the boss of the barges, who doesn't need rescuing
	"vibia": lambda: fp.person(R0, S1, T1, T2, bun=True, long_tunic=True, belt=O1),
	# a fishwife with a voice that carries across the river
	"galla": lambda: fp.person(B2, S2, B1, B2, bun=True, long_tunic=True, shawl=P0),
	# a bargeman, wet to the knee, all day
	"nauta": lambda: fp.person(D2, S0, S1, S2, beard=D2, belt=D2),
	# a gladiatrix: short tunic, bronze arm-guard, no patience
	"amazonia": lambda: fp.person(OUT, S1, R1, T2, bun=True, belt=O1,
		specks=((3, 12, O1), (3, 13, O1), (3, 14, O1))),
	# the trainer who owns the school: scarred, loud, in debt
	"pugnax": lambda: fp.person(B1, S1, B1, B2, beard=B0, belt=R0, specks=((5, 5, R0),)),
	# a ticket tout for Games that haven't been announced
	"dexter": lambda: fp.person(S0, S2, G1, G2, belt=O1),
}


def build_people() -> None:
	for name, make in PEOPLE.items():
		im = make()
		colours = {p for _, p in im.getcolors(1 << 10)}
		bad = {p for p in colours if p[3] and p not in PALETTE}
		if bad:
			raise SystemExit(f"{name}: colours outside the palette: {bad}")
		im.save(f"{mapkit.ROOT}/assets/sprites/npc/{name}.png")


def build() -> None:
	mapkit.make_props()
	build_people()
	build_map(AMPHITHEATRE, paint_amph_ground, paint_amph_walls, 1756)
	build_map(BATHS, paint_baths, None, 1757)
	build_map(LUDUS, paint_ludus_ground, paint_ludus_walls, 1758)
	build_map(RIVERBANK, paint_river_ground, paint_river_walls, 1759)
