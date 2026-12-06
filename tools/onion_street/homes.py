"""Places you can win in the home quests (data/dialogue/homes.json):

  garret         your room at the top of the stairs next to Crispus's shop
  via_nomentana  the road out of the east end of Onion Street, lined with
                 tombs, with Hermeros's vineyard behind a wall
  villa          the farmyard of the vineyard: press, buried wine jars, and
                 Tertius, the farm manager who drinks the stock
"""
import random

from PIL import Image

from pixels import *
import buildings as bd
import ground as gd
import interiors as rooms
import mapkit

TS = 16


def grass(c: Canvas, x0: int, y0: int, x1: int, y1: int, rng) -> None:
	c.rect(x0, y0, x1 - x0, y1 - y0, G1)
	c.speckle(x0, y0, x1 - x0, y1 - y0, rng, 0.12, lambda a, b: c.set(a, b, G0))
	c.speckle(x0, y0, x1 - x0, y1 - y0, rng, 0.06, lambda a, b: c.set(a, b, G2))
	c.speckle(x0, y0, x1 - x0, y1 - y0, rng, 0.004, lambda a, b: c.set(a, b, O2))
	for _ in range((x1 - x0) * (y1 - y0) // 400):
		gd.tuft(c, rng.randrange(x0 + 2, x1 - 2), rng.randrange(y0 + 3, y1), rng)


def low_wall(c: Canvas, x: int, y: int, w: int, h: int, rng) -> None:
	"""A farm wall: plaster over rubble, capped with tiles."""
	bd.wall_fill(c, x, y + 6, w, h - 6, bd.SCHEMES["cream"], rng)
	c.rect(x, y, w, 6, T1)
	for xx in range(x, x + w, 4):
		c.vline(xx, y, 6, T0); c.set(xx + 1, y, T2)
	c.hline(x, y + 6, w, OUT)
	c.hline(x, y + h - 1, w, P0)
	for xx in range(x, x + w):
		if xx % 3:
			c.shade(xx, y + 7)


# ---------------------------------------------------------------- the garret

GARRET_SIZE = (14, 10)


def garret_collides(tx: int, ty: int) -> bool:
	return rooms.make_collides(*GARRET_SIZE)(tx, ty)


def paint_garret(g: Canvas, w: Canvas, rng) -> None:
	wt, ht = GARRET_SIZE
	mw = wt * TS
	# floor boards, the ceiling of the people below
	g.rect(TS, rooms.FACE_Y1, mw - 2 * TS, ht * TS - TS - rooms.FACE_Y1, S1)
	for y in range(rooms.FACE_Y1, ht * TS - TS, 6):
		g.hline(TS, y, mw - 2 * TS, S0)
		for x in range(TS + rng.randrange(0, 30), mw - TS, rng.randint(24, 40)):
			g.vline(x, y, 6, D2)
	g.speckle(TS, rooms.FACE_Y1, mw - 2 * TS, ht * TS - TS - rooms.FACE_Y1, rng, 0.03,
		lambda a, b: g.set(a, b, S2))
	rooms.paint_shell(w, g, wt, ht, bd.SCHEMES["ochre"], rng)
	# the roof slopes down into the room: rafters across the top of the wall
	for x in range(TS, mw - TS, 22):
		w.rect(x, rooms.FACE_Y0, 4, 22, S0); w.vline(x, rooms.FACE_Y0, 22, S1)
	w.rect(TS, rooms.FACE_Y0, mw - 2 * TS, 4, D2); w.hline(TS, rooms.FACE_Y0 + 4, mw - 2 * TS, S0)
	# one small window: sky, and other people's roofs
	wx, wy = 9 * TS, rooms.FACE_Y0 + 26
	w.rect(wx, wy, 22, 16, U2); w.rect(wx, wy + 10, 22, 6, T1)
	for xx in range(wx, wx + 22, 4):
		w.vline(xx, wy + 10, 6, T0)
	w.rect(wx + 14, wy + 4, 2, 6, P1); w.set(wx + 14, wy + 3, B2)  # someone's chimney smoke
	w.outline_rect(wx - 1, wy - 1, 24, 18, OUT)
	w.hline(wx - 2, wy + 17, 26, P2)
	# a nail, a cloak peg, and what the last tenant wrote
	w.set(4 * TS, rooms.FACE_Y0 + 30, OUT); w.rect(4 * TS - 1, rooms.FACE_Y0 + 31, 3, 8, U0)
	bd.graffiti(w, 6 * TS, rooms.FACE_Y0 + 34, 6, rng, D1)
	bd.charm(w, rooms.door_x(wt) + 14, ht * TS - TS - 6)


GARRET = {
	"name": "garret", "node": "Garret", "script": "res://scenes/maps/city_map.gd",
	"size": GARRET_SIZE, "collides": garret_collides,
	"placements": [
		("straw_bed", 3 * TS + 6, 7 * TS), ("chamber_pot", 2 * TS + 4, 8 * TS + 10),
		("water_jug", 12 * TS, 6 * TS), ("crates", 12 * TS, 8 * TS + 8),
	],
	"spots": {"FromStreet": (rooms.door_x(14) + rooms.DOOR_W // 2, 10 * TS - 34)},
	"spawn": (rooms.door_x(14) + rooms.DOOR_W // 2, 10 * TS - 34),
	"exits": [("ToStreet", (rooms.door_x(14), 10 * TS - 12, rooms.DOOR_W, 12),
		"onion_street", "FromGarret", (0, 1))],
	"people": [
		("Window", "npc", "garret_window", "readable_spot", 9 * TS + 11, rooms.FACE_Y1 + 6),
		("Bed", "npc", "garret_bed", "readable_spot", 3 * TS + 6, 7 * TS + 6),
		("OldTenant", "npc", "garret_wall", "graffiti", 6 * TS + 10, rooms.FACE_Y1 + 6),
	],
	"preview": "tools/onion_street/preview_garret.png",
}


# ---------------------------------------------------------------- the road

ROAD_W, ROAD_H = 64, 28
ROAD_Y0, ROAD_Y1 = 12 * TS, 17 * TS        # paving, curbs included
CITY_WALL_X1 = 2 * TS                      # the old city wall on the west edge
VILLA_X0 = 42 * TS                         # Hermeros's estate wall, north side
VILLA_WALL_Y0, VILLA_WALL_Y1 = 7 * TS, 10 * TS
GATE_X0, GATE_X1 = 51 * TS, 54 * TS


def road_collides(tx: int, ty: int) -> bool:
	if tx < CITY_WALL_X1 // TS:
		return not (ROAD_Y0 // TS <= ty < ROAD_Y1 // TS)
	if VILLA_X0 // TS <= tx and ty < VILLA_WALL_Y1 // TS:
		return not (GATE_X0 // TS <= tx < GATE_X1 // TS and ty >= VILLA_WALL_Y0 // TS)
	return False


def paint_road_ground(c: Canvas, rng) -> None:
	mw, mh = ROAD_W * TS, ROAD_H * TS
	grass(c, 0, 0, mw, mh, rng)
	gd.dirt(c, 0, ROAD_Y0 - 10, mw, ROAD_Y0, rng)      # beaten verges
	gd.dirt(c, 0, ROAD_Y1, mw, ROAD_Y1 + 10, rng)
	gd.polygonal_paving(c, 0, ROAD_Y0 + 4, mw, ROAD_Y1 - 4, rng)
	for y in (ROAD_Y0, ROAD_Y1 - 4):                   # kerbstones
		gd.slabs(c, 0, y, mw, y + 4, rng, 4, 10, 18, P0)
	gd.dirt(c, GATE_X0, VILLA_WALL_Y1, GATE_X1, ROAD_Y0, rng)  # track to the gate
	gd.dirt(c, GATE_X0 + 4, VILLA_WALL_Y0, GATE_X1 - 4, VILLA_WALL_Y1, rng)
	# the vineyard south of the road: hoed earth between the rows
	for y in range(19 * TS, 27 * TS, 2 * TS):
		gd.dirt(c, 20 * TS, y - 6, 60 * TS, y + 6, rng)
	gd.puddle(c, 30 * TS, ROAD_Y1 + 22, 8, 3)


def paint_road_walls(c: Canvas, rng) -> None:
	mh = ROAD_H * TS
	# the old Servian wall: big squared blocks of grey tufa, a gate for the road
	for y0, y1 in ((0, ROAD_Y0), (ROAD_Y1, mh)):
		c.rect(0, y0, CITY_WALL_X1, y1 - y0, B1)
		for y in range(y0, y1, 8):
			c.hline(0, y, CITY_WALL_X1, B0)
			for x in range((y // 8 % 2) * 8, CITY_WALL_X1, 16):
				c.vline(x, y, 8, B0); c.hline(x + 1, y + 1, 14, B2)
		c.vline(CITY_WALL_X1 - 1, y0, y1 - y0, OUT)
	c.rect(0, ROAD_Y0 - 6, CITY_WALL_X1 + 2, 6, P0); c.hline(0, ROAD_Y0 - 6, CITY_WALL_X1 + 2, P2)
	# Hermeros's estate: villa roofs and trees over a long farm wall
	vw = ROAD_W * TS - VILLA_X0
	bd.roof_band(c, VILLA_X0 + 2 * TS, 7 * TS, 2 * TS, 5 * TS, rng)
	bd.roof_band(c, GATE_X1 + 2 * TS, 6 * TS, 3 * TS, 6 * TS, rng)
	bd.wall_fill(c, VILLA_X0 + 2 * TS, 5 * TS, 7 * TS, 2 * TS, bd.SCHEMES["cream"], rng)
	bd.wall_fill(c, GATE_X1 + 2 * TS, 6 * TS, 6 * TS, TS, bd.SCHEMES["white"], rng)
	for x in (VILLA_X0 + 3 * TS, VILLA_X0 + 6 * TS, GATE_X1 + 4 * TS):
		bd.window(c, x, 5 * TS + 6, 8, 10, bd.SCHEMES["cream"], rng)
	low_wall(c, VILLA_X0, VILLA_WALL_Y0, GATE_X0 - VILLA_X0, VILLA_WALL_Y1 - VILLA_WALL_Y0, rng)
	low_wall(c, GATE_X1, VILLA_WALL_Y0, ROAD_W * TS - GATE_X1, VILLA_WALL_Y1 - VILLA_WALL_Y0, rng)
	# gate posts and an open wooden gate
	for px in (GATE_X0 - 6, GATE_X1):
		c.rect(px, VILLA_WALL_Y0 - 10, 6, VILLA_WALL_Y1 - VILLA_WALL_Y0 + 10, P1)
		c.vline(px + 5, VILLA_WALL_Y0 - 10, VILLA_WALL_Y1 - VILLA_WALL_Y0 + 10, P0)
		c.rect(px - 1, VILLA_WALL_Y0 - 12, 8, 3, P2)
	c.rect(GATE_X0, VILLA_WALL_Y0 + 2, 8, VILLA_WALL_Y1 - VILLA_WALL_Y0 - 2, S0)
	for yy in range(VILLA_WALL_Y0 + 4, VILLA_WALL_Y1, 6):
		c.hline(GATE_X0, yy, 8, D2)
	bd.painted_notice(c, GATE_X0 - 34, VILLA_WALL_Y0 + 14, 24, 12, rng)
	bd.charm(c, GATE_X0 - 5, VILLA_WALL_Y0 - 18)


ROAD_PLACEMENTS = [
	# tombs line the road out of every Roman gate
	("tomb", 8 * TS, ROAD_Y0 - 12), ("cypress", 11 * TS, ROAD_Y0 - 14),
	("tomb", 17 * TS, ROAD_Y0 - 14), ("tomb", 27 * TS, ROAD_Y0 - 12),
	("cypress", 24 * TS, ROAD_Y0 - 14), ("umbrella_pine", 35 * TS, ROAD_Y0 - 16),
	("tomb", 12 * TS, ROAD_Y1 + 40), ("cypress", 6 * TS, ROAD_Y1 + 30),
	("milestone", 38 * TS, ROAD_Y0 - 6),
	("umbrella_pine", 40 * TS, 9 * TS), ("cypress", VILLA_X0 - 8, VILLA_WALL_Y1 - 2),
	# the vineyard
	("vine_row", 24 * TS, 19 * TS + 4), ("vine_row", 30 * TS, 19 * TS + 4),
	("vine_row", 36 * TS, 19 * TS + 4), ("vine_row", 42 * TS, 19 * TS + 4),
	("vine_row", 48 * TS, 19 * TS + 4), ("vine_row", 54 * TS, 19 * TS + 4),
	("vine_row", 27 * TS, 21 * TS + 4), ("vine_row", 33 * TS, 21 * TS + 4),
	("vine_row", 39 * TS, 21 * TS + 4), ("vine_row", 45 * TS, 21 * TS + 4),
	("vine_row", 51 * TS, 21 * TS + 4), ("vine_row", 57 * TS, 21 * TS + 4),
	("vine_row", 24 * TS, 23 * TS + 4), ("vine_row", 30 * TS, 23 * TS + 4),
	("vine_row", 36 * TS, 23 * TS + 4), ("vine_row", 42 * TS, 23 * TS + 4),
	("vine_row", 48 * TS, 23 * TS + 4), ("vine_row", 54 * TS, 23 * TS + 4),
	("vine_row", 27 * TS, 25 * TS + 4), ("vine_row", 33 * TS, 25 * TS + 4),
	("vine_row", 39 * TS, 25 * TS + 4), ("vine_row", 45 * TS, 25 * TS + 4),
	("hay_cart", 61 * TS, ROAD_Y1 + 26), ("sacks", 15 * TS, ROAD_Y1 + 16),
	("dog", 50 * TS, ROAD_Y1 + 20), ("pigeons", 20 * TS, ROAD_Y1 + 8),
	("potted_bay", GATE_X0 - 16, VILLA_WALL_Y1 + 10), ("potted_bay", GATE_X1 + 16, VILLA_WALL_Y1 + 10),
]

VIA_NOMENTANA = {
	"name": "via_nomentana", "node": "ViaNomentana", "script": "res://scenes/maps/city_map.gd",
	"size": (ROAD_W, ROAD_H), "collides": road_collides,
	"placements": ROAD_PLACEMENTS,
	"spots": {
		"FromCity": (CITY_WALL_X1 + 24, (ROAD_Y0 + ROAD_Y1) // 2),
		"FromVilla": ((GATE_X0 + GATE_X1) // 2, VILLA_WALL_Y1 + 16),
	},
	"spawn": (CITY_WALL_X1 + 24, (ROAD_Y0 + ROAD_Y1) // 2),
	"exits": [
		("ToCity", (0, ROAD_Y0, 12, ROAD_Y1 - ROAD_Y0), "onion_street", "FromNomentana", (-1, 0)),
		("ToVilla", (GATE_X0, VILLA_WALL_Y0 + 8, GATE_X1 - GATE_X0, 16), "villa", "FromRoad",
			(0, -1), "villa_letter"),
	],
	"people": [
		("Tomb1", "npc", "road_tomb_1", "readable_spot", 8 * TS, ROAD_Y0 - 4),
		("Tomb2", "npc", "road_tomb_2", "readable_spot", 17 * TS, ROAD_Y0 - 6),
		("Tomb3", "npc", "road_tomb_3", "readable_spot", 12 * TS, ROAD_Y1 + 48),
		("Milestone", "npc", "road_milestone", "readable_spot", 38 * TS, ROAD_Y0 + 2),
		("GateSign", "npc", "road_villa_sign", "readable_spot", GATE_X0 - 22, VILLA_WALL_Y1 + 6),
		("Walker1", "walker", "", "extra_b", 20 * TS, ROAD_Y0 + 30),
		("Walker2", "walker", "", "extra_d", 44 * TS, ROAD_Y0 + 50),
	],
	"preview": "tools/onion_street/preview_via_nomentana.png",
}


# ---------------------------------------------------------------- the villa yard

YARD_W, YARD_H = 32, 22
HOUSE_FOOT = 9 * TS           # foot of the farmhouse front
YARD_GATE_X0, YARD_GATE_X1 = 14 * TS, 18 * TS


def yard_collides(tx: int, ty: int) -> bool:
	if ty < HOUSE_FOOT // TS or tx == 0 or tx == YARD_W - 1:
		return True
	return ty == YARD_H - 1 and not (YARD_GATE_X0 // TS <= tx < YARD_GATE_X1 // TS)


def paint_yard_ground(c: Canvas, rng) -> None:
	mw, mh = YARD_W * TS, YARD_H * TS
	gd.dirt(c, 0, 0, mw, mh, rng)
	gd.slabs(c, TS, HOUSE_FOOT, mw - TS, HOUSE_FOOT + 20, rng, 10, 12, 24, P0)  # path along the house
	# the wine yard: jars buried in rows under the open sky, the way they did it
	gd.slabs(c, 19 * TS, 12 * TS, 30 * TS, 20 * TS, rng, 8, 10, 20, P1)
	grass(c, TS, 16 * TS, 9 * TS, mh - TS, rng)
	gd.ambient_strip(c, TS, mw - TS, HOUSE_FOOT, 3)
	gd.puddle(c, 7 * TS, 13 * TS, 10, 4)


def paint_yard_walls(c: Canvas, rng) -> None:
	mw, mh = YARD_W * TS, YARD_H * TS
	sch = bd.SCHEMES["cream"]
	bd.roof_band(c, 0, mw, 0, 3 * TS, rng)
	bd.wall_fill(c, 0, 3 * TS, mw, HOUSE_FOOT - 3 * TS, sch, rng)
	bd.dado(c, 0, mw, HOUSE_FOOT - 16, HOUSE_FOOT, sch, rng)
	bd.eave_shadow(c, 0, mw, 3 * TS)
	for x in (3 * TS, 8 * TS, 21 * TS, 26 * TS):
		bd.window(c, x, 4 * TS, 10, 14, sch, rng, G1, "closed")
	bd.door(c, 15 * TS, HOUSE_FOOT - 40, 28, HOUSE_FOOT, rng, S0)
	bd.charm(c, 15 * TS + 12, HOUSE_FOOT - 52)
	# the press room: an open shed on the west end
	c.rect(TS, 5 * TS, 10 * TS, HOUSE_FOOT - 5 * TS - 16, D1)
	for x in (TS, 6 * TS, 11 * TS - 4):
		c.rect(x, 5 * TS, 4, HOUSE_FOOT - 5 * TS, P1); c.vline(x + 3, 5 * TS, HOUSE_FOOT - 5 * TS, P0)
	bd.painted_notice(c, 24 * TS, HOUSE_FOOT - 34, 30, 14, rng)
	# yard walls: west, east and south, with the gate to the road in the south
	for x, y, w, h in ((0, HOUSE_FOOT, TS, mh - HOUSE_FOOT), (mw - TS, HOUSE_FOOT, TS, mh - HOUSE_FOOT),
			(0, mh - TS, YARD_GATE_X0, TS), (YARD_GATE_X1, mh - TS, mw - YARD_GATE_X1, TS)):
		low_wall(c, x, y, w, h, rng)
	for px in (YARD_GATE_X0 - 4, YARD_GATE_X1):
		c.rect(px, mh - TS - 10, 4, TS + 10, P1); c.vline(px + 3, mh - TS - 10, TS + 10, P0)


YARD_PLACEMENTS = [
	("wine_press", 5 * TS, 11 * TS + 8), ("lararium", 13 * TS, HOUSE_FOOT + 2),
	("dolium", 21 * TS, 13 * TS), ("dolium", 24 * TS, 13 * TS), ("dolium", 27 * TS, 13 * TS),
	("dolium", 21 * TS, 15 * TS + 8), ("dolium", 24 * TS, 15 * TS + 8), ("dolium", 27 * TS, 15 * TS + 8),
	("dolium", 21 * TS, 18 * TS), ("dolium", 24 * TS, 18 * TS), ("dolium", 27 * TS, 18 * TS),
	("amphora_stack", 10 * TS, 12 * TS), ("hay_cart", 4 * TS, 18 * TS),
	("water_jug", 17 * TS + 8, 11 * TS), ("cat", 19 * TS, HOUSE_FOOT + 10),
	("dog", 8 * TS, 19 * TS), ("potted_bay", 12 * TS, HOUSE_FOOT + 4),
	("potted_bay", 19 * TS + 8, HOUSE_FOOT + 4), ("sacks", 2 * TS + 4, 13 * TS),
]

VILLA = {
	"name": "villa", "node": "Villa", "script": "res://scenes/maps/city_map.gd",
	"size": (YARD_W, YARD_H), "collides": yard_collides,
	"placements": YARD_PLACEMENTS,
	"spots": {"FromRoad": ((YARD_GATE_X0 + YARD_GATE_X1) // 2, YARD_H * TS - 34)},
	"spawn": ((YARD_GATE_X0 + YARD_GATE_X1) // 2, YARD_H * TS - 34),
	"exits": [("ToRoad", (YARD_GATE_X0, YARD_H * TS - 12, YARD_GATE_X1 - YARD_GATE_X0, 12),
		"via_nomentana", "FromVilla", (0, 1))],
	"people": [
		("Tertius", "npc", "tertius", "tertius", 9 * TS, 14 * TS),
		("Jar", "npc", "villa_dolium", "readable_spot", 27 * TS, 18 * TS + 4),
		("Press", "npc", "villa_press", "readable_spot", 5 * TS, 11 * TS + 12),
		("Shrine", "npc", "villa_lararium", "readable_spot", 13 * TS, HOUSE_FOOT + 8),
		("HouseNotice", "npc", "villa_notice", "readable_spot", 25 * TS, HOUSE_FOOT + 6),
	],
	"preview": "tools/onion_street/preview_villa.png",
}


def build_map(spec: dict, paint_ground, paint_walls, seed: int) -> None:
	wt, ht = spec["size"]
	g = Image.new("RGBA", (wt * TS, ht * TS), CLEAR)
	w = Image.new("RGBA", (wt * TS, ht * TS), CLEAR)
	o = Image.new("RGBA", (wt * TS, ht * TS), CLEAR)
	gc = Canvas(g)
	rng = random.Random(seed)
	if paint_walls is None:
		paint_ground(gc, Canvas(w), rng)
	else:
		paint_ground(gc, rng)
		paint_walls(Canvas(w), rng)
	mapkit.prop_shadows(gc, spec["placements"])
	mapkit.build(spec, g, w, o)


def make_tertius() -> None:
	"""Tertius, the farm manager: a grey-bearded walker in a vine-green tunic,
	with a red nose and a cup he never puts down."""
	src = Image.open(f"{mapkit.ROOT}/assets/sprites/npc/extra_c.png").convert("RGBA")
	swap = {(87, 90, 99, 255): G1, (53, 54, 62, 255): S0}
	px = src.load()
	for y in range(src.height):
		for x in range(src.width):
			px[x, y] = swap.get(px[x, y], px[x, y])
	for x in (7, 8):
		px[x, 7] = R1
	for y in range(13, 17):
		px[13, y] = OUT
		px[14, y] = T1 if y > 13 else OUT
	px[15, 14] = OUT; px[15, 15] = OUT
	src.save(f"{mapkit.ROOT}/assets/sprites/npc/tertius.png")


def build() -> None:
	mapkit.make_props()
	make_tertius()
	build_map(GARRET, paint_garret, None, 1753)
	build_map(VIA_NOMENTANA, paint_road_ground, paint_road_walls, 1754)
	build_map(VILLA, paint_yard_ground, paint_yard_walls, 1755)
