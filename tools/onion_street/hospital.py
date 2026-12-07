"""The sick ward of the Temple of Aesculapius on the Tiber Island, where you
wake up if the man with the knife wins. Romans left their sick here (and
their sick slaves, who went free if they lived: a law of Claudius).
Twenty-two patients, one bucket. Plus the people in it and the robber.

Writes scenes/maps/hospital.tscn, assets/tilesets/hospital.*,
assets/sprites/npc/<people>.png and tools/onion_street/preview_hospital.png.
Run tools/onion_street/build.py (or just this module's build()).
"""
import random

from PIL import Image

from pixels import *
import buildings as bd
import forum_people as fp
from hospital_props import lying
import ground as gd
import interiors as it
import mapkit

TS = 16
SIZE = (30, 17)
WT, HT = SIZE
FACE_Y1 = it.FACE_Y1
BACK_ROW = 7 * TS + 4          # feet of the mats along the back wall
FRONT_ROW = 12 * TS            # feet of the mats in the front row


# ---------------------------------------------------------------- people

def robber() -> Image.Image:
	"""Hood, stubble, a scar and a knife longer than his patience."""
	im = fp.person(D1, S1, B0, B1, beard=D1, belt=S0, specks=((5, 5, R0), (5, 6, R0)))
	c = Canvas(im)
	c.rect(3, 0, 10, 2, B0); c.vline(2, 2, 3, B0); c.vline(13, 2, 3, B0)   # hood
	c.vline(12, 12, 4, S2)                                         # the arm
	c.rect(13, 14, 2, 3, S0)                                       # the grip
	c.hline(12, 13, 4, B1)                                         # the guard
	for y in range(5, 13):                                         # the blade
		c.set(14, y, P2); c.set(15, y, B2 if y > 5 else CLEAR); c.set(13, y, OUT)
	c.set(14, 4, OUT); c.set(15, 5, OUT)
	return im


def snake() -> Image.Image:
	"""A sacred snake of Aesculapius. Licks wounds. Mostly licks you."""
	im = Image.new("RGBA", (22, 24), CLEAR)
	c = Canvas(im)
	path = [(2, 20), (4, 19), (6, 19), (8, 20), (10, 21), (12, 21), (14, 20),
		(16, 19), (18, 18)]
	for x, y in path:
		c.rect(x, y, 2, 2, G1); c.set(x, y + 1, G2)
	c.rect(18, 16, 3, 3, G1); c.set(19, 16, OUT); c.set(21, 18, R1)
	c.outline_alpha()
	return im


PEOPLE = {
	"robber": robber,
	# the temple's doctor: Greek, cheerful, out of everything but cabbage
	"diocles": lambda: fp.person(B2, S1, P2, P2, beard=B2, belt=U1,
		specks=((6, 18, R1), (9, 14, R1), (7, 15, D2))),
	# a slave left here by his master: if he lives, he's free, so he's living hard
	"syrus": lambda: fp.person(OUT, S0, B2, P0, belt=S1),
	# a merchant who ate the oysters
	"pansa": lambda: lying(D2, S2, U1, U2, beard=D2),
	# an old woman who came for a cough in the reign of Hadrian and stayed
	"opimia": lambda: lying(P2, S1, R0, R1),
	# a gladiator with a stab wound, on the wrong ward
	"celadus": lambda: lying(OUT, S1, T0, T1, bandage=True),
	"sacred_snake": snake,
}


def build_people() -> None:
	for name, make in PEOPLE.items():
		im = make()
		colours = {p for _, p in im.getcolors(1 << 10)}
		bad = {p for p in colours if p[3] and p not in PALETTE}
		if bad:
			raise SystemExit(f"{name}: colours outside the palette: {bad}")
		im.save(f"{mapkit.ROOT}/assets/sprites/npc/{name}.png")


# ---------------------------------------------------------------- the ward

MID_ROW = 10 * TS + 8           # the gangway, where the walkers go
LOW_ROW = 14 * TS + 8           # mats by the front wall

PLACEMENTS = [
	("statue", 15 * TS, FACE_Y1 + 18),                 # Aesculapius and his snake stick
	("votive_table", 6 * TS, FACE_Y1 + 12),
	("latrine_bucket", 27 * TS, BACK_ROW + 2),
	("water_jug", 24 * TS, FACE_Y1 + 10),
	("brazier", 2 * TS, 10 * TS),
	("dog", 18 * TS, LOW_ROW + 6),                     # the temple dogs lick wounds too
	# the mats: twenty-two patients, give or take the ones at the bucket
	("sick_mat", 4 * TS, BACK_ROW), ("patient_a", 7 * TS, BACK_ROW),
	("patient_c", 18 * TS + 8, BACK_ROW), ("sick_mat", 21 * TS, BACK_ROW),
	("patient_d", 23 * TS + 8, BACK_ROW),
	("sick_mat", 7 * TS, FRONT_ROW), ("patient_b", 10 * TS, FRONT_ROW),
	("patient_a", 20 * TS, FRONT_ROW), ("sick_mat", 23 * TS, FRONT_ROW),
	("patient_c", 26 * TS, FRONT_ROW),
	("patient_d", 4 * TS, LOW_ROW), ("patient_b", 8 * TS, LOW_ROW),
	("patient_a", 11 * TS, LOW_ROW), ("patient_c", 21 * TS, LOW_ROW),
	("sick_mat", 24 * TS, LOW_ROW), ("patient_b", 27 * TS, LOW_ROW),
]

PEOPLE_NODES = [
	("Diocles", "npc", "diocles", "diocles", 13 * TS, MID_ROW - 6),
	("Syrus", "npc", "syrus", "syrus", 25 * TS + 4, BACK_ROW + 20),
	("Pansa", "npc", "pansa", "pansa", 10 * TS + 8, BACK_ROW),
	("Opimia", "npc", "opimia", "opimia", 16 * TS + 8, FRONT_ROW),
	("Celadus", "npc", "celadus", "celadus", 3 * TS + 8, FRONT_ROW),
	("Snake", "npc", "hospital_snake", "sacred_snake", 6 * TS, FRONT_ROW + 10),
	("Votives", "npc", "hospital_votives", "readable_spot", 6 * TS, FACE_Y1 + 18),
	("God", "npc", "hospital_god", "readable_spot", 15 * TS, FACE_Y1 + 24),
	("Bucket", "npc", "hospital_bucket", "readable_spot", 27 * TS, BACK_ROW + 8),
	("Prices", "npc", "hospital_prices", "readable_spot", 19 * TS, FACE_Y1 + 6),
	("Wall", "npc", "hospital_graffiti", "graffiti", 9 * TS, FACE_Y1 + 6),
	("Water", "npc", "hospital_water", "readable_spot", 24 * TS, FACE_Y1 + 16),
	("Orderly", "walker", "", "extra_a", 8 * TS, MID_ROW),
	("Hurrying", "walker", "", "extra_d", 21 * TS, MID_ROW + 4),
]

DOOR_X = it.door_x(WT)
SPEC = {
	"name": "hospital", "node": "Hospital", "script": "res://scenes/maps/hospital.gd",
	"size": SIZE, "collides": it.make_collides(WT, HT),
	"placements": PLACEMENTS,
	"spots": {"Bed": (21 * TS, BACK_ROW + 10), "FromBridge": (DOOR_X + TS, HT * TS - 34)},
	"spawn": (DOOR_X + TS, HT * TS - 34),
	"exits": [("ToRiver", (DOOR_X, HT * TS - 12, it.DOOR_W, 12), "riverbank", "FromIsland", (0, 1))],
	"people": PEOPLE_NODES, "preview": "tools/onion_street/preview_hospital.png",
}


def puddle(c: Canvas, x: int, y: int, rx: int, ry: int, rng) -> None:
	"""Something brown on the floor. Nobody owns it."""
	c.ellipse(x, y, rx, ry, S0)
	c.ellipse(x - 1, y, rx - 2, max(ry - 1, 1), D2)
	c.set(x - rx // 2, y - 1, S1)
	for _ in range(rx):
		c.set(x + rng.randint(-rx - 3, rx + 3), y + rng.randint(-ry - 2, ry + 2), S0)


def paint(g: Canvas, w: Canvas, rng) -> None:
	gd.slabs(g, TS, FACE_Y1, WT * TS - TS, HT * TS - TS, rng, 10, 14, 26, P0)
	for _ in range(9):
		puddle(g, rng.randrange(3 * TS, (WT - 3) * TS), rng.randrange(FACE_Y1 + 20, (HT - 2) * TS),
			rng.randint(3, 7), rng.randint(1, 3), rng)
	puddle(g, 27 * TS - 6, BACK_ROW + 12, 12, 4, rng)  # the trail to the bucket
	puddle(g, 25 * TS, BACK_ROW + 18, 6, 2, rng)
	it.paint_shell(w, g, WT, HT, bd.SCHEMES["white"], rng)
	# a painted snake-and-staff over the god, and the price board
	it.fresco(w, 13 * TS + 8, it.FACE_Y0 + 4, 48, 30)
	bd.painted_notice(w, 18 * TS, it.FACE_Y0 + 14, 34, 28, rng)
	bd.graffiti(w, 8 * TS, FACE_Y1 - 24, 7, rng, D1)
	bd.shelves(w, 2 * TS, it.FACE_Y0 + 8, 6 * TS, 3, bd.jug_item, rng)  # cures: all cabbage
	# damp climbing up the wall, and a crack
	for x in range(TS, WT * TS - TS):
		for y in range(FACE_Y1 - 10 - (x * 7 % 11), FACE_Y1 - 14):
			if (x + y) % 3 == 0:
				w.shade(x, y)
	for i in range(30):
		w.set(22 * TS + i // 2 + (i % 3), it.FACE_Y0 + 6 + i, D1)


def build() -> None:
	mapkit.make_props()
	build_people()
	it.build_room(SPEC, paint, 1760)
