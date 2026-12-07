"""The Forum Romanum, end of June, AD 175. A big map (128x76 tiles) you can
walk all round.

North side, facing the square, west to east: the Tabularium high on the
Capitol, the Temple of Saturn (the treasury), the Senate House, the gate
from the Argiletum, the Basilica Aemilia with its money-changers, the
Temple of Antoninus and Faustina, then shops along the Sacra Via.
In the square: the Rostra, the black stone, the Golden Milestone, a
gilded rider, statues, the Lacus Curtius with its fig, olive and vine.
South and east, free-standing (props, so you can walk round them): the
Basilica Julia, the Temple of Castor and Pollux, Juturna's spring, the
Temple of the Deified Julius and the round Temple of Vesta.
"""
import random

from PIL import Image

from pixels import *
import buildings as bd
import ground as gd
import forum_art as fa
import mapkit

TS = 16
W_TILES, H_TILES = 128, 76
MAP_W, MAP_H = W_TILES * TS, H_TILES * TS

NF = 22 * TS                       # foot of the north facades
CLIFF_X1 = 6 * TS                  # the Capitol's rock, west edge
GATE_X0, GATE_X1 = 32 * TS, 40 * TS   # from the Argiletum (sidewalks included)
ROAD_X0, ROAD_X1 = 33 * TS, 39 * TS
SACRA_Y0, SACRA_Y1 = NF + 8, NF + 56  # the Sacra Via, along the north side
LANE_Y0, LANE_Y1 = 67 * TS, 72 * TS   # the lane behind the Basilica Julia
ROOFS_Y0 = 72 * TS
TUSCUS_X0, TUSCUS_X1 = 62 * TS, 66 * TS
EAST_X0 = 92 * TS                  # temple precincts east of the square

# North facades: (x0, x1) in px
SATURN = (6 * TS, 20 * TS)
CURIA = (20 * TS, 32 * TS)
AEMILIA = (40 * TS, 80 * TS)
GAP = (80 * TS, 84 * TS)
ANTONINUS = (84 * TS, 100 * TS)
SHOPS = [(100, 9, "bakery", "ochre"), (109, 10, "scribes", "cream"), (119, 9, "books", "terra")]

BJ_FEET = (544, 64 * TS)           # Basilica Julia
CASTOR_FEET = (75 * TS, 64 * TS)
DJ_FEET = (100 * TS, 45 * TS)      # Temple of the Deified Julius
VESTA_FEET = (104 * TS, 62 * TS)
ROSTRA_FEET = (288, 30 * TS)
CURIA_DOOR = (25 * TS, 27 * TS)    # the bronze doors (x0, x1), open once you're enrolled
SOAPBOX = (560, 500)
LAPIS = (424, 424, 64, 32)         # the black stone: x, y, w, h
CURTIUS = (944, 664)               # centre of the Lacus Curtius

PLACEMENTS = [
	# the monuments
	("basilica_julia", *BJ_FEET), ("castor_temple", *CASTOR_FEET),
	("divus_julius", *DJ_FEET), ("vesta_temple", *VESTA_FEET),
	("rostra", *ROSTRA_FEET), ("golden_milestone", 436, 500),
	("rider_statue", 816, 560),
	# the Lacus Curtius with its fig, olive and vine, and Marsyas
	("fig_tree", 1032, 640), ("olive_tree", 1080, 660), ("vine", 1128, 650),
	("statue", 1168, 690),
	# honorary statues of the great and the paying, all painted
	("statue", 700, 444), ("statue", 840, 444), ("statue", 1000, 444),
	("statue", 1160, 444), ("statue", 1320, 444), ("statue", 600, 760),
	("statue", 1380, 780), ("statue", 180, 760),
	# money-changers at the Basilica Aemilia, the clapper's stools by the Rostra
	("money_table", 720, NF + 22), ("money_table", 880, NF + 22),
	("money_table", 1104, NF + 22), ("stools", 244, 512),
	# Juturna's spring, where Castor and Pollux watered their horses
	("fountain", 1392, 1000), ("shrine", 1484, 980),
	# trees round the temples
	("cypress", 1560, 1000), ("cypress", 1770, 1000),
	("umbrella_pine", 1880, 640), ("umbrella_pine", 1440, 600),
	("umbrella_pine", 1960, 1080), ("potted_bay", 344, NF + 14),
	("potted_bay", 492, NF + 14), ("potted_bay", 1372, NF + 14),
	("potted_bay", 1572, NF + 14),
	# a signpost where the Sacra Via and the lane leave the Forum
	("notice_pillar", 1990, SACRA_Y1 + 20),
	# small life
	("pigeons", 700, 620), ("pigeons", 1220, 600), ("pigeons", 1850, 760),
	("pigeons", 320, 1110), ("pigeons", 1000, 400), ("dog", 1720, 1110),
	("cat", 1100, 1040), ("cat", 1660, NF + 20), ("crates", 1940, NF + 14),
	("amphora_stack", 1830, NF + 12), ("scroll_stall", 1730, NF + 22),
	# the Vicus Tuscus brings its shops to the corner of the square
	("sacks", 1000, 830), ("amphora_stack", 1070, 836), ("scroll_stall", 560, 820),
	("bench", 1300, 560), ("bench", 470, 640), ("crates", 1060, 1090),
	# the fish crate anyone may shout from (the politics path)
	("crates", SOAPBOX[0], SOAPBOX[1]),
]

SPOTS = {
	"FromArgiletum": ((ROAD_X0 + ROAD_X1) // 2, 48),
	"FromAmphitheatre": (MAP_W - 24, (SACRA_Y0 + SACRA_Y1) // 2),
	"FromRiver": (MAP_W - 24, (LANE_Y0 + LANE_Y1) // 2),
	"FromCuria": ((CURIA_DOOR[0] + CURIA_DOOR[1]) // 2, NF + 20),
	"FromBasilica": (BJ_FEET[0], BJ_FEET[1] + 28),
}
SPAWN = SPOTS["FromArgiletum"]
EXITS = [
	("ToArgiletum", (ROAD_X0, 0, ROAD_X1 - ROAD_X0, 12), "argiletum", "FromForum", (0, -1)),
	# the Sacra Via goes on east to the amphitheatre; the lane goes down to the river
	("ToAmphitheatre", (MAP_W - 12, SACRA_Y0, 12, SACRA_Y1 - SACRA_Y0), "amphitheatre", "FromForum", (1, 0)),
	("ToRiver", (MAP_W - 12, LANE_Y0, 12, LANE_Y1 - LANE_Y0), "riverbank", "FromForum", (1, 0)),
	# the Senate House: locked until the Emperor's letter (politics.json)
	("ToCuria", (CURIA_DOOR[0], NF - 14, CURIA_DOOR[1] - CURIA_DOOR[0], 14), "curia", "FromForum", (0, -1),
		"politics_curia_open"),
	# the middle arch of the Basilica Julia: the courts
	("ToBasilica", (BJ_FEET[0] - 24, BJ_FEET[1] - 4, 48, 16), "basilica", "FromForum", (0, -1)),
]
# People: (node, "npc" or "walker", readable or npc id, texture, x, y)
PEOPLE = [
	("Gallus", "npc", "gallus", "gallus", 330, 506),
	("Felix", "npc", "felix", "felix", 914, NF + 18),
	("Myrtale", "npc", "myrtale", "myrtale", 1024, 452),
	("Tertulla", "npc", "tertulla", "tertulla", 408, BJ_FEET[1] + 26),
	("CuriaDoor", "npc", "forum_curia", "readable_spot", CURIA_DOOR[0] - 20, NF + 6),
	("Bibulus", "npc", "bibulus", "bibulus", 190, 500),
	("Soapbox", "npc", "forum_soapbox", "readable_spot", SOAPBOX[0], SOAPBOX[1] + 8),
	("SaturnSteps", "npc", "forum_saturn", "readable_spot", (SATURN[0] + SATURN[1]) // 2, NF + 6),
	("AntoninusSteps", "npc", "forum_antoninus", "readable_spot", (ANTONINUS[0] + ANTONINUS[1]) // 2, NF + 6),
	("LapisNiger", "npc", "forum_lapis_niger", "readable_spot", LAPIS[0] + 32, LAPIS[1] + 20),
	("Milestone", "npc", "forum_milestone", "readable_spot", 436, 510),
	("Rider", "npc", "forum_rider", "readable_spot", 816, 572),
	("Curtius", "npc", "forum_curtius", "readable_spot", CURTIUS[0], CURTIUS[1] + 8),
	("GameBoard", "npc", "forum_game_board", "readable_spot", 216, BJ_FEET[1] + 22),
	("CaesarAltar", "npc", "forum_caesar_altar", "readable_spot", DJ_FEET[0], DJ_FEET[1] + 8),
	("Vesta", "npc", "forum_vesta", "readable_spot", VESTA_FEET[0], VESTA_FEET[1] + 10),
	("Signpost", "npc", "forum_signpost", "readable_spot", 1990, SACRA_Y1 + 26),
	("Juturna", "npc", "forum_juturna", "readable_spot", 1392, 1012),
	("Walker1", "walker", "", "extra_a", 620, 600),
	("Walker2", "walker", "", "extra_b", 1120, 520),
	("Walker3", "walker", "", "extra_c", 1300, 740),
	("Walker4", "walker", "", "extra_d", 700, 1110),
	("Walker5", "walker", "", "extra_a", 1520, 1110),
	("Walker6", "walker", "", "extra_c", 1800, 440),
	("Walker7", "walker", "", "extra_b", 1820, 860),
	("Walker8", "walker", "", "extra_d", 440, 760),
	("Walker9", "walker", "", "extra_a", 1240, SACRA_Y0 + 30),
	("Walker10", "walker", "", "extra_c", 160, 620),
]


def collides(tx: int, ty: int) -> bool:
	if tx < CLIFF_X1 // TS or ty >= ROOFS_Y0 // TS:
		return True
	if ty < NF // TS:
		if ty == NF // TS - 1 and CURIA_DOOR[0] // TS <= tx < CURIA_DOOR[1] // TS:
			return False
		if GATE_X0 // TS <= tx < GATE_X1 // TS:
			return ty < 3 and tx in (GATE_X0 // TS, GATE_X1 // TS - 1)
		return True
	return False


# ---------------------------------------------------------------- ground

def paint_ground(c: Canvas, rng) -> None:
	gd.slabs(c, 0, 0, MAP_W, MAP_H, rng, 12, 20, 38)            # travertine square
	gd.slabs(c, EAST_X0, SACRA_Y1, MAP_W, LANE_Y0, rng, 16, 24, 44)
	for yy in range(SACRA_Y1, LANE_Y0):  # kerb of the temple precincts
		c.set(EAST_X0, yy, P2); c.set(EAST_X0 + 1, yy, P0)
	# the square's paving: lines of darker stone and a bronze inscription
	for gx in range(CLIFF_X1 + 96, EAST_X0, 192):
		for yy in range(SACRA_Y1 + 8, 50 * TS):
			c.set(gx, yy, P0); c.set(gx + 1, yy, P2)
	for gy in range(SACRA_Y1 + 96, 50 * TS, 160):
		for xx in range(CLIFF_X1, EAST_X0):
			c.set(xx, gy, P0); c.set(xx, gy + 1, P2)
	for i in range(30):
		bd.graffiti(c, 760 + i * 12, 724, 2, rng, O0)
	# the Sacra Via, the Argiletum coming in, the lanes in the south
	gd.polygonal_paving(c, GATE_X0, SACRA_Y0, MAP_W, SACRA_Y1, rng)
	gd.polygonal_paving(c, ROAD_X0, 0, ROAD_X1, SACRA_Y0, rng)
	gd.polygonal_paving(c, 0, LANE_Y0, MAP_W, LANE_Y1, rng)
	gd.polygonal_paving(c, TUSCUS_X0, 50 * TS, TUSCUS_X1, LANE_Y0, rng)
	for x0, x1 in ((GATE_X0, ROAD_X0), (ROAD_X1, GATE_X1)):
		gd.slabs(c, x0, 0, x1, SACRA_Y0, rng, 9, 8, 14)
	for xx in range(GATE_X0, MAP_W):
		c.set(xx, SACRA_Y0, B0); c.set(xx, SACRA_Y1 - 1, B0)
	gd.ambient_strip(c, CLIFF_X1, MAP_W, NF, 3)
	paint_lapis_niger(c, rng)
	paint_lacus_curtius(c, rng)
	paint_julia_steps(c, rng)
	# the gate's dark mouth, under its arch (the arch is in Overhead)
	c.rect(ROAD_X0, 0, ROAD_X1 - ROAD_X0, 10, OUT)
	for yy in range(10, 40):
		for xx in range(ROAD_X0, ROAD_X1):
			if (xx + yy) % max(1, (yy - 8) // 6) == 0 or yy < 18:
				c.shade(xx, yy)
	for _ in range(30):
		gd.tuft(c, rng.randrange(CLIFF_X1, MAP_W), rng.randrange(NF + 60, ROOFS_Y0 - 4), rng)
	gd.puddle(c, 1210, LANE_Y0 + 40, 10, 4)
	gd.puddle(c, 1460, 700, 8, 3)
	for x in range(80, MAP_W, 240):
		gd.drain(c, x, LANE_Y1 - 8)


def paint_lapis_niger(c: Canvas, rng) -> None:
	x, y, w, h = LAPIS
	c.rect(x - 3, y - 3, w + 6, h + 6, P2)
	gd.slabs(c, x, y, x + w, y + h, rng, 8, 8, 14, B0)
	for xx in range(x - 3, x + w + 3, 4):  # a low fence round it
		c.rect(xx, y - 4, 2, 2, P0); c.set(xx, y + h + 3, P0)


def paint_lacus_curtius(c: Canvas, rng) -> None:
	cx, cy = CURTIUS
	c.rect(cx - 40, cy - 22, 80, 44, P2)
	c.rect(cx - 36, cy - 18, 72, 36, P0)
	gd.slabs(c, cx - 34, cy - 16, cx + 34, cy + 16, rng, 7, 8, 12, B1)
	c.ellipse(cx, cy - 4, 9, 5, P1); c.ellipse(cx, cy - 5, 7, 3, P2)  # a little altar
	gd.puddle(c, cx + 18, cy + 6, 7, 3)
	for i in range(6):  # coins thrown in for luck
		c.set(cx - 20 + i * 7, cy + 8 - (i % 3) * 5, O2)
	c.hline(cx - 40, cy + 22, 80, B2)


def paint_julia_steps(c: Canvas, rng) -> None:
	x0, x1 = BJ_FEET[0] - 440, BJ_FEET[0] + 440
	fa.steps(c, x0, x1 - x0, BJ_FEET[1], LANE_Y0, 4)
	for bx in (200, 300, 380, 470, 610, 760, 880):  # game boards scratched in
		by = BJ_FEET[1] + 6 + (bx // 10) % 3 * 8
		if bx % 3:
			c.outline_rect(bx, by, 12, 7, P0); c.vline(bx + 4, by, 7, P0); c.vline(bx + 8, by, 7, P0)
		else:
			c.ellipse(bx + 5, by + 3, 5, 3, P0); c.ellipse(bx + 5, by + 3, 4, 2, P1)
			c.vline(bx + 5, by, 7, P0); c.hline(bx, by + 3, 11, P0)


# ---------------------------------------------------------------- walls

def city_roofs(c: Canvas, x0: int, x1: int, y0: int, y1: int, rng) -> None:
	"""Roofs of the city behind, in rows."""
	y = y0
	while y < y1:
		rh = rng.randint(40, 56)
		x = x0
		while x < x1:
			w = min(rng.randint(5, 12) * TS, x1 - x)
			off = rng.randint(0, 10)
			ridge = y + off + rng.randint(8, 14)
			bd.far_slope(c, x, w, y + off, ridge)
			bd.roof_band(c, x, w, ridge, min(y1, y + rh + off), rng, rng.random() < 0.6)
			c.vline(x, y + off, rh, OUT)
			x += w
		y += rh - 6


def paint_tabularium(c: Canvas, rng) -> None:
	"""The record office on the Capitol: a cliff of stone with an arcade."""
	x0, x1 = 0, SATURN[1]
	fa.ashlar(c, x0, 0, x1, 150, P0, rng, 24, 10)
	for i, x in enumerate(range(x0 + 6, x1 - 30, 40)):
		fa.arch(c, x, 30, 26, 74, D1)
		c.rect(x - 7, 26, 5, 52, P1); c.vline(x - 7, 26, 52, P2)
	c.rect(x0, 20, x1, 6, P1); c.hline(x0, 20, x1, P2); c.hline(x0, 25, x1, B2)
	c.rect(x0, 78, x1, 6, P1); c.hline(x0, 78, x1, P2); c.hline(x0, 83, x1, B2)
	bd.roof_band(c, x0, x1, 0, 20, rng)


def paint_cliff(c: Canvas, rng) -> None:
	"""The Capitol's slope: grey tufa rock, grass and bushes."""
	x1 = CLIFF_X1
	c.rect(0, 150, x1, ROOFS_Y0 - 150, G1)
	c.speckle(0, 150, x1, ROOFS_Y0 - 150, rng, 0.25, lambda a, b: c.set(a, b, rng.choice((G0, G2, G1))))
	for _ in range(60):  # rock outcrops, lit from the upper left
		bx = rng.randrange(-4, x1); by = rng.randrange(156, ROOFS_Y0)
		rx, ry = rng.uniform(6, 16), rng.uniform(4, 9)
		c.ellipse(bx + 1, by + 2, rx, ry, B0)
		c.ellipse(bx, by, rx, ry, B1)
		c.ellipse(bx - rx * 0.3, by - ry * 0.35, rx * 0.5, ry * 0.4, B2)
		c.set(int(bx - rx * 0.5), int(by - ry * 0.5), P0)
	for _ in range(30):  # bushes and wild figs growing out of the rock
		bx = rng.randrange(4, x1 - 4); by = rng.randrange(160, ROOFS_Y0 - 10)
		c.ellipse(bx + 1, by + 2, 9, 6, G0); c.ellipse(bx, by, 8, 5, G1)
		c.ellipse(bx - 2, by - 2, 4, 2, G2)
		if rng.random() < 0.3:
			c.set(bx + 2, by, R1)
	c.rect(0, 150, x1, 4, OUT)
	for yy in range(150, ROOFS_Y0):  # retaining wall at its foot
		c.set(x1 - 1, yy, OUT)
	fa.ashlar(c, x1 - 8, 150, 7, ROOFS_Y0 - 150, P0, rng, 7, 8)


def paint_curia(c: Canvas, rng) -> None:
	"""The Senate House: tall, plain and important, with bronze doors."""
	x0, x1 = CURIA; w = x1 - x0
	top = 120
	fa.ashlar(c, x0, top, w, NF - top, P1, rng, 32, 14)
	for xx in (x0, x1 - 10):
		c.rect(xx, top, 10, NF - top, P0); c.vline(xx, top, NF - top, P2)
	fa.pediment(c, x0 - 4, w + 8, top, 52, rng, P1)
	c.rect(x0 - 4, top, w + 8, 6, P2); c.hline(x0 - 4, top + 5, w + 8, P0)
	for i in range(3):  # three tall windows
		wx = x0 + 34 + i * 52
		fa.arch(c, wx, 148, 20, 210, D1)
		for gx in range(wx + 3, wx + 18, 5):
			c.vline(gx, 160, 50, B0)
	c.rect(x0, 226, w, 6, P2); c.hline(x0, 231, w, B2)  # cornice on brackets
	for xx in range(x0 + 4, x1 - 4, 12):
		c.rect(xx, 232, 4, 4, P0)
	# the bronze doors and their steps
	dx = x0 + w // 2 - 24
	c.rect(dx - 6, 250, 60, NF - 250 - 14, P2)
	c.rect(dx, 256, 48, NF - 256 - 14, O0)
	c.vline(dx + 24, 256, NF - 270, D2)
	for py in range(260, NF - 18, 12):
		for px in (dx + 4, dx + 28):
			c.rect(px, py, 16, 8, O1); c.hline(px, py, 16, O2)
	c.outline_rect(dx - 7, 249, 62, NF - 249 - 14, OUT)
	fa.steps(c, dx - 26, 100, NF - 14, NF, 3)
	bd.painted_notice(c, dx + 56, 272, 18, 22, rng)
	bd.edges(c, x0, w, top, NF)


def paint_aemilia(c: Canvas, rng) -> None:
	"""The Basilica Aemilia: a two-storey marble hall. Its ground floor is
	shops, mostly money-changers, behind a portico."""
	x0, x1 = AEMILIA; w = x1 - x0
	fa.roof_seen_above(c, x0, w, 64, 112, rng)
	c.rect(x0, 112, w, 22, P1); c.hline(x0, 112, w, P2); c.hline(x0, 133, w, P0)
	for x in range(x0 + 30, x1 - 80, 150):
		fa.inscription(c, x, 120, 90, rng, R1)
	bays = 16; bw = w / bays
	for b in range(bays):  # upper storey
		x = int(x0 + b * bw)
		c.rect(x, 134, int(bw) + 1, 92, P1); c.vline(x, 134, 92, P2)
		fa.arch(c, x + 8, 144, int(bw) - 16, 216, D1)
		if b % 3 == 1:  # a painted shield hung in the arch
			c.ellipse(x + bw / 2, 172, 8, 8, O0); c.ellipse(x + bw / 2 - 1, 171, 6, 6, O1)
			c.set(int(x + bw / 2) - 2, 168, O2)
		c.rect(x + 8, 204, int(bw) - 16, 12, P0)
		for bx in range(x + 10, x + int(bw) - 8, 4):
			c.vline(bx, 205, 10, P2)
		fa.column(c, x + 2, 140, 226, 6, fa.MARBLE, "corinthian")
	c.rect(x0, 226, w, 10, P2); c.hline(x0, 235, w, P0)
	for xx in range(x0, x1, 3):
		c.set(xx, 229, OUT)
	for b in range(bays):  # shops behind the portico
		x = int(x0 + b * bw)
		c.rect(x, 236, int(bw) + 1, NF - 236, P1)
		sx, sw = x + 8, int(bw) - 16
		c.rect(sx, 250, sw, NF - 250, D1)
		c.rect(sx, 250, sw, 4, OUT)
		c.rect(sx + 2, NF - 16, sw - 4, 10, S0); c.hline(sx + 2, NF - 16, sw - 4, S1)
		for k in range(3):  # coins, scales and ledgers on the counters
			c.rect(sx + 4 + k * 8, NF - 19, 3, 3, (O1, O2, P2)[k])
		bd.shelves(c, sx + 2, 256, sw - 4, 2, bd.jug_item, rng)
	fa.colonnade(c, x0 + 2, x1 - 10, bays + 1, 240, NF, 8, fa.MARBLE, "ionic")
	c.rect(x0, 236, w, 4, P2)
	bd.edges(c, x0, w, 64, NF)


def paint_gap(c: Canvas, rng) -> None:
	"""A brick wall between two grand buildings, with adverts."""
	x0, x1 = GAP
	bd.bricks(c, x0, 140, x1 - x0, NF - 140, rng)
	bd.roof_band(c, x0, x1 - x0, 110, 140, rng)
	bd.painted_notice(c, x0 + 10, 230, 30, 26, rng)
	bd.graffiti(c, x0 + 6, 300, 8, rng, P2)
	bd.edges(c, x0, x1 - x0, 110, NF)


def paint_shops(c: Canvas, rng) -> None:
	bd.set_street_foot(NF)
	for tx, tw, kind, scheme in SHOPS:
		bd.north_building(c, tx, tw, kind, scheme, NF - 144, rng, NF - 172)


def paint_walls(c: Canvas, rng) -> None:
	city_roofs(c, CLIFF_X1, MAP_W, 0, NF - 100, rng)
	paint_tabularium(c, rng)
	paint_cliff(c, rng)
	fa.temple_front(c, SATURN[0], SATURN[1] - SATURN[0], NF, rng, 6, 10, fa.GRANITE,
		"ionic", 100, 130, 40, P1, 0.5)
	paint_curia(c, rng)
	paint_aemilia(c, rng)
	paint_gap(c, rng)
	fa.temple_front(c, ANTONINUS[0], ANTONINUS[1] - ANTONINUS[0], NF, rng, 6, 12,
		fa.CIPOLLINO, "corinthian", 60, 120, 44, O1, 0.86)
	paint_shops(c, rng)
	# the way in from the Argiletum stays open to the sky
	c.rect(GATE_X0, 0, GATE_X1 - GATE_X0, NF, CLEAR)
	for x in (GATE_X0, GATE_X1):
		c.vline(x - 1 if x == GATE_X0 else x, 48, NF - 48, OUT)
	# gate pilasters either side of the way in from the Argiletum
	for x in (GATE_X0, ROAD_X1):
		fa.ashlar(c, x, 0, TS, 48, B1, rng, 16, 8)
		c.vline(x, 0, 48, OUT); c.vline(x + TS - 1, 0, 48, OUT)
	# the city's roofs behind the Basilica Julia
	city_roofs(c, CLIFF_X1, MAP_W, ROOFS_Y0, MAP_H + 40, rng)
	for xx in range(0, MAP_W):
		c.set(xx, ROOFS_Y0, OUT)


def paint_overhead(c: Canvas, rng) -> None:
	"""The arch over the way in from the Argiletum: you walk under it."""
	x0, x1 = GATE_X0, GATE_X1
	fa.ashlar(c, x0, 0, x1 - x0, 40, B1, rng, 16, 8)
	r = (ROAD_X1 - ROAD_X0) / 2; cx = (ROAD_X0 + ROAD_X1) / 2
	for yy in range(0, 40):
		for xx in range(ROAD_X0, ROAD_X1):
			dy = 6 + r - yy
			if dy <= 0 or (xx + 0.5 - cx) ** 2 + dy * dy <= r * r:
				c.set(xx, yy, CLEAR)
	for yy in range(0, 40):
		for xx in range(ROAD_X0 - 3, ROAD_X1 + 3):
			dy = 6 + r - yy
			d = ((xx + 0.5 - cx) ** 2 + max(dy, 0) ** 2) ** 0.5
			if r <= d < r + 3 and c.get(xx, yy)[3]:
				c.set(xx, yy, P1 if xx < cx else P0)
	c.hline(x0, 39, x1 - x0, OUT)


SPEC = {
	"name": "forum", "node": "Forum",
	"script": "res://scenes/maps/forum.gd",
	"size": (W_TILES, H_TILES), "collides": collides,
	"placements": PLACEMENTS, "spots": SPOTS, "spawn": SPAWN,
	"exits": EXITS, "people": PEOPLE,
	"preview": "tools/onion_street/preview_forum.png",
}


def build() -> None:
	mapkit.make_props()
	g = Image.new("RGBA", (MAP_W, MAP_H), CLEAR)
	w = Image.new("RGBA", (MAP_W, MAP_H), CLEAR)
	o = Image.new("RGBA", (MAP_W, MAP_H), CLEAR)
	gc = Canvas(g)
	paint_ground(gc, random.Random(177))
	paint_walls(Canvas(w), random.Random(1977))
	paint_overhead(Canvas(o), random.Random(77))
	mapkit.prop_shadows(gc, PLACEMENTS)
	mapkit.build(SPEC, g, w, o)
