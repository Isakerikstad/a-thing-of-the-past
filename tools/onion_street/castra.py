"""The army camp on the Field of Mars (castra), for the gun's military path
(data/dialogue/military.json). The Tiber quay's east end leads here.

  north   the headquarters (principia) with the eagle in front, a rampart of
          turf and stakes either side
  west    the gate from the quay, the quartermaster's store, the hospital tent
  south   rows of leather tents, a hand mill, the latrine
  east    the drill ground with straw Gauls, and the General's vines
"""
import math

from pixels import *
import buildings as bd
import forum_people as fp
import ground as gd
import homes
import mapkit

TS = 16
CW, CH = 56, 34
CNF = 7 * TS                       # foot of the north buildings and rampart
ROAD_Y0, ROAD_Y1 = 15 * TS, 19 * TS  # the camp's main street, from the gate
HQ_X0, HQ_X1 = 18 * TS, 38 * TS
DRILL = (42 * TS, 26 * TS, 11 * TS, 5 * TS)   # centre x, y, radius x, y


def castra_collides(tx: int, ty: int) -> bool:
	if ty < CNF // TS or tx == CW - 1 or ty == CH - 1:
		return True
	return tx == 0 and not (ROAD_Y0 // TS <= ty < ROAD_Y1 // TS)


def paint_castra_ground(c: Canvas, rng) -> None:
	mw, mh = CW * TS, CH * TS
	gd.dirt(c, 0, 0, mw, mh, rng)
	gd.slabs(c, 0, ROAD_Y0, mw - TS, ROAD_Y1, rng, 10, 18, 34, P0)
	cx, cy, rx, ry = DRILL
	c.ellipse(cx, cy, rx, ry, O1)   # the drill ground: sand, raked, marched flat
	c.speckle(cx - rx, cy - ry, rx * 2, ry * 2, rng, 0.05,
		lambda a, b: c.set(a, b, O2) if c.get(a, b) == O1 else None)
	for i in range(0, 360, 2):
		a = math.radians(i)
		c.set(int(cx + rx * math.cos(a)), int(cy + ry * math.sin(a)), P1)
	for _ in range(16):  # footprints in rows, nobody out of step
		fx, fy = rng.randrange(cx - rx + 20, cx + rx - 20), rng.randrange(cy - ry + 8, cy + ry - 8)
		for k in range(4):
			c.set(fx + k * 5, fy + (k % 2) * 2, O0)
	gd.ambient_strip(c, 0, mw, CNF, 3)
	gd.puddle(c, 12 * TS, 21 * TS, 7, 2)


def _rampart(c: Canvas, x0: int, x1: int, rng) -> None:
	"""Turf bank with a fence of sharpened stakes on top."""
	c.rect(x0, 3 * TS, x1 - x0, CNF - 3 * TS, G0)
	c.speckle(x0, 3 * TS, x1 - x0, CNF - 3 * TS, rng, 0.15, lambda a, b: c.set(a, b, G1))
	c.hline(x0, CNF - 1, x1 - x0, OUT)
	for x in range(x0, x1, 4):  # the stakes
		c.rect(x, TS, 3, 2 * TS, S1); c.vline(x, TS, 2 * TS, S2); c.set(x + 1, TS - 1, S1)
		c.set(x + 2, TS + 6, S0)
	c.hline(x0, 2 * TS, x1 - x0, S0)


def paint_castra_walls(c: Canvas, rng) -> None:
	mw, mh = CW * TS, CH * TS
	_rampart(c, 0, HQ_X0, rng)
	_rampart(c, HQ_X1, mw, rng)
	sch = bd.SCHEMES["cream"]   # the headquarters: plaster, a red band, a big door
	bd.roof_band(c, HQ_X0, HQ_X1 - HQ_X0, 0, 2 * TS, rng)
	bd.wall_fill(c, HQ_X0, 2 * TS, HQ_X1 - HQ_X0, CNF - 2 * TS, sch, rng)
	c.rect(HQ_X0, 3 * TS, HQ_X1 - HQ_X0, 4, R1)
	bd.door(c, (HQ_X0 + HQ_X1) // 2 - 14, CNF - 44, 28, CNF, rng, S0)
	for x in (HQ_X0 + 2 * TS, HQ_X1 - 3 * TS):
		bd.window(c, x, 4 * TS, 10, 10, sch, rng, None, "grille")
	bd.painted_notice(c, HQ_X0 + 5 * TS, CNF - 36, 36, 18, rng)
	bd.eave_shadow(c, HQ_X0, HQ_X1 - HQ_X0, 2 * TS)
	bd.graffiti(c, HQ_X1 - 7 * TS, CNF - 20, 4, rng)
	for x in range(0, mw, 20 * TS):  # the south fence, in pieces
		homes.low_wall(c, x, mh - TS, min(20 * TS, mw - x), TS, rng)
	for x, y, w, h in ((mw - TS, CNF, TS, mh - CNF - TS),
			(0, CNF, TS, ROAD_Y0 - CNF), (0, ROAD_Y1, TS, mh - ROAD_Y1 - TS)):
		c.rect(x, y, w, h, G0)                       # side banks, seen from above
		c.speckle(x, y, w, h, rng, 0.2, lambda a, b: c.set(a, b, G1))
		c.rect(x + 5, y, w - 10, h, S1)
		c.outline_rect(x, y, w, h, OUT)


CASTRA_PLACEMENTS = [
	("aquila", 28 * TS, 9 * TS + 8), ("shield_stack", 23 * TS, 9 * TS),
	("shield_stack", 33 * TS, 9 * TS),
	("crates", 12 * TS, 9 * TS + 4), ("sacks", 14 * TS, 9 * TS + 6), ("amphora_stack", 10 * TS, 9 * TS),
	("hospital_tent", 7 * TS, 13 * TS + 8),
	("army_tent", 4 * TS, 23 * TS), ("army_tent", 8 * TS, 23 * TS), ("army_tent", 12 * TS, 23 * TS),
	("army_tent", 16 * TS, 23 * TS), ("army_tent", 4 * TS, 29 * TS), ("army_tent", 8 * TS, 29 * TS),
	("army_tent", 12 * TS, 29 * TS), ("army_tent", 16 * TS, 29 * TS),
	("quern", 21 * TS, 22 * TS), ("brazier", 22 * TS, 25 * TS + 8),
	("latrine", 26 * TS, 32 * TS + 4),
	("straw_gaul", 38 * TS, 24 * TS), ("straw_gaul", 44 * TS, 23 * TS),
	("straw_gaul", 47 * TS, 28 * TS), ("palus", 36 * TS, 28 * TS), ("palus", 50 * TS, 25 * TS),
	("weapon_rack", 32 * TS, 21 * TS),
	("general_vines", 47 * TS, 11 * TS), ("general_vines", 47 * TS, 13 * TS + 12),
	("water_jug", 40 * TS, 10 * TS), ("dog", 18 * TS, 27 * TS),
	("hay_cart", 36 * TS, 12 * TS), ("crate_pile", 16 * TS, 10 * TS + 4), ("sacks", 23 * TS, 22 * TS),
	("dung_heap", 31 * TS, 32 * TS), ("army_tent", 22 * TS, 13 * TS), ("army_tent", 34 * TS, 30 * TS + 8),
]

CASTRA = {
	"name": "castra", "node": "Castra", "script": "res://scenes/maps/open_map.gd",
	"size": (CW, CH), "collides": castra_collides, "placements": CASTRA_PLACEMENTS,
	"spots": {
		"FromRiver": (24, (ROAD_Y0 + ROAD_Y1) // 2),
		"WakeUp": (7 * TS, 15 * TS + 4),
	},
	"spawn": (24, (ROAD_Y0 + ROAD_Y1) // 2),
	"exits": [("ToRiver", (0, ROAD_Y0, 12, ROAD_Y1 - ROAD_Y0), "riverbank", "FromCastra", (-1, 0))],
	"people": [
		("Crassipes", "npc", "crassipes", "crassipes", 40 * TS, 21 * TS),
		("Mus", "npc", "mus", "mus", 45 * TS, 26 * TS),
		("Avarus", "npc", "avarus", "avarus", 13 * TS, 11 * TS),
		("Glyco", "npc", "glyco", "glyco", 10 * TS, 14 * TS),
		("Durus", "npc", "durus", "durus", 50 * TS, 15 * TS),
		("Eagle", "npc", "castra_eagle", "readable_spot", 28 * TS, 10 * TS + 4),
		("Roster", "npc", "castra_roster", "readable_spot", HQ_X0 + 6 * TS + 2, CNF + 4),
		("Latrine", "npc", "castra_latrine", "readable_spot", 26 * TS, 31 * TS + 8),
		("Tent", "npc", "castra_tent", "readable_spot", 12 * TS, 24 * TS),
		("Quern", "npc", "castra_quern", "readable_spot", 21 * TS, 22 * TS + 4),
		("Gaul", "npc", "castra_gaul", "readable_spot", 38 * TS, 24 * TS + 6),
		("Vines", "npc", "castra_vines", "readable_spot", 44 * TS, 11 * TS + 4),
		("Soldier1", "walker", "", "legionary", 30 * TS, 17 * TS),
		("Soldier2", "walker", "", "legionary", 20 * TS, 26 * TS),
		("Soldier3", "walker", "", "legionary", 44 * TS, 30 * TS),
	],
	"preview": "tools/onion_street/preview_castra.png",
}


# ---------------------------------------------------------------- people

PEOPLE = {
	# the drill centurion: transverse red crest, vine stick, voice like a door
	"crassipes": lambda: fp.person(B2, S1, R1, T1, beard=D2, belt=O1,
		specks=tuple((x, 0, R1) for x in range(3, 13)) + tuple((14, y, S0) for y in range(9, 21))),
	# a legionary called Mouse, because he isn't
	"mus": lambda: fp.person(B1, S0, R1, T1, beard=OUT, belt=O1, specks=((2, 12, R0), (13, 12, R0))),
	# the quartermaster: a wax tablet and a grudge
	"avarus": lambda: fp.person(S0, S2, B2, P0, belt=O0, specks=((11, 14, O1), (11, 15, O1), (10, 14, O0))),
	# the camp doctor: linen, herbs on his belt, a smell of vinegar
	"glyco": lambda: fp.person(B2, S1, P1, P2, beard=B2, belt=G1, specks=((5, 16, G2), (8, 16, G2))),
	# the General: grey, white tunic, red cloak, secateurs
	"durus": lambda: fp.person(B2, S1, P2, P1, beard=P1, belt=O2, shawl=R1),
	# the recruiting sergeant who stands in the Forum
	"sextus": lambda: fp.person(B1, S2, R1, T1, beard=S0, belt=O1, specks=((7, 0, R1), (8, 0, R1))),
	# the Syrian wine merchant in the tavern, back to the wall
	"barsemis": lambda: fp.person(OUT, S1, U1, U2, beard=OUT, belt=O2, shawl=U0),
	# soldiers walking about the camp
	"legionary": lambda: fp.person(B1, S1, R1, T1, beard=D2, belt=O1),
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
	homes.build_map(CASTRA, paint_castra_ground, paint_castra_walls, 1760)
