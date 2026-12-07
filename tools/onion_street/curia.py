"""The politics path: the Senate House inside (the curia), its people, and
the sprites of the politicians you debate (Bibulus in the Forum, Crassipes
at the amphitheatre square).

The Senate House, AD 175: a tall plain hall. Senators sit on three broad
low steps along each long side; the presiding consul's chair stands on a
platform at the far end, under the golden Victory on her altar. The floor
is cut marble in red, green and white. The door leads back to the Forum.
"""
import os
import random

from PIL import Image

from pixels import *
import buildings as bd
import ground as gd
import forum_people as fp
import interiors as rooms
import mapkit

TS = 16
W_TILES, H_TILES = 28, 22
MW, MH = W_TILES * TS, H_TILES * TS
FACE_Y0, FACE_Y1 = TS, 5 * TS
TIER_TILES = 3                          # three broad steps on each side
DAIS = (11 * TS, 17 * TS, FACE_Y1, FACE_Y1 + 2 * TS)   # x0, x1, y0, y1
DOOR_X = rooms.door_x(W_TILES)


# ---------------------------------------------------------------- people

PEOPLE_SPRITES = {
	# a candidate for aedile, in the chalk-whitened toga, red-nosed
	"bibulus": lambda: fp.person(S0, S2, P2, P2, beard=S1, shawl=P1,
		specks=((7, 7, R1), (8, 7, R1), (6, 12, R1), (11, 19, T2))),
	# the latrine king: rich gold-brown tunic, a gold belt, a sponge stick
	"crassipes": lambda: fp.person(OUT, S1, O0, O1, beard=OUT, belt=O2,
		specks=((12, 12, S0), (12, 13, S0), (12, 14, S0), (12, 11, O2), (13, 11, O2))),
	# the oldest senator: white hair, white toga, the broad purple stripe
	"strabo": lambda: fp.person(P2, S1, P2, P1, beard=P2, shawl=P1,
		specks=tuple((7, y, R0) for y in range(11, 22)) + tuple((8, y, R0) for y in range(11, 22))),
	# the consul: toga with a purple border, a bored face
	"consul": lambda: fp.person(B1, S2, P2, P2, beard=B1, belt=R0,
		specks=tuple((x, 21, R0) for x in range(4, 12)) + ((6, 6, P1), (9, 6, P1))),
	# senators who are only furniture now
	"senator_a": lambda: fp.person(B2, S1, P2, P1, beard=B2, shawl=P1,
		specks=tuple((10, y, R0) for y in range(11, 22))),
	"senator_b": lambda: fp.person(OUT, S2, P2, P2, beard=D2, shawl=P1,
		specks=tuple((5, y, R0) for y in range(11, 22)) + ((9, 15, G1), (10, 16, R1), (9, 17, G1))),
	"senator_c": lambda: fp.person(P1, S0, P2, P1, beard=P1, shawl=P0,
		specks=tuple((6, y, R0) for y in range(11, 22))),
}


def build_people() -> None:
	for name, make in PEOPLE_SPRITES.items():
		im = make()
		mapkit.check_palette(im, name)
		im.save(os.path.join(mapkit.ROOT, f"assets/sprites/npc/{name}.png"))


# ---------------------------------------------------------------- the hall

def collides(tx: int, ty: int) -> bool:
	if ty < FACE_Y1 // TS or tx == 0 or tx == W_TILES - 1:
		return True
	if ty == H_TILES - 1:
		return not (DOOR_X // TS <= tx < DOOR_X // TS + 2)
	if ty < H_TILES - 3 and (tx <= TIER_TILES or tx >= W_TILES - 1 - TIER_TILES):
		return True
	return DAIS[0] // TS <= tx < DAIS[1] // TS and ty < DAIS[3] // TS


def opus_sectile(c: Canvas, x0: int, y0: int, x1: int, y1: int) -> None:
	"""Cut marble: squares with a small roundel of red porphyry or green
	serpentine, between squares with a yellow lozenge."""
	cell = 32
	for gy, y in enumerate(range(y0, y1, cell)):
		for gx, x in enumerate(range(x0, x1, cell)):
			c.rect(x, y, cell, cell, P1)
			c.outline_rect(x, y, cell, cell, P0)
			mx, my = x + cell / 2, y + cell / 2
			if (gx + gy) % 2 == 0:
				c.outline_rect(x + 4, y + 4, cell - 8, cell - 8, P0)
				c.ellipse(mx, my, 6, 6, P2)
				c.ellipse(mx, my, 4, 4, R0 if gx % 2 else G1)
			else:
				for i in range(6):
					c.hline(int(mx) - i, int(my) - 6 + i, 2 * i, O2)
					c.hline(int(mx) - i, int(my) + 5 - i, 2 * i, O2)


def tiers(c: Canvas, x0: int, x1: int, y0: int, y1: int, left: bool) -> None:
	"""Three broad low marble steps along a wall, seen from above."""
	steps = TIER_TILES
	width = (x1 - x0) // steps
	for i in range(steps):
		sx = x0 + (i * width if left else (steps - 1 - i) * width)
		shade = (P0, P1, P2)[i]
		c.rect(sx, y0, width, y1 - y0, shade)
		edge = sx + width - 1 if left else sx
		c.vline(edge, y0, y1 - y0, LIGHT[shade] if shade != P2 else P1)
		for yy in range(y0 + 6, y1, 18):
			c.hline(sx + 2, yy, width - 4, P0 if shade != P0 else B2)
		for n, yy in enumerate(range(y0 + 12, y1 - 8, 26)):   # cushions brought from home
			col = (R1, U1, G1, O1)[(n + i) % 4]
			c.rect(sx + 3, yy, width - 6, 6, col); c.hline(sx + 3, yy, width - 6, LIGHT[col])
	c.hline(x0, y1, x1 - x0, B2)
	c.hline(x0, y1 + 1, x1 - x0, B1)


def paint(g: Canvas, w: Canvas, rng) -> None:
	opus_sectile(g, TS, FACE_Y1, MW - TS, MH - TS)
	rooms.paint_shell(w, g, W_TILES, H_TILES, bd.SCHEMES["white"], rng)
	# marble panels on the back wall and a gilded inscription
	for x in range(2 * TS, MW - 2 * TS, 48):
		w.rect(x, FACE_Y0 + 10, 36, 40, P1)
		w.outline_rect(x, FACE_Y0 + 10, 36, 40, P0)
		w.rect(x + 4, FACE_Y0 + 14, 28, 32, G1 if (x // 48) % 2 else R0)
	w.rect(DAIS[0] - 8, FACE_Y0 + 2, DAIS[1] - DAIS[0] + 16, 6, O1)
	for x in range(DAIS[0] - 4, DAIS[1] + 4, 4):
		w.set(x, FACE_Y0 + 4, O0); w.set(x + 1, FACE_Y0 + 5, O0)
	# the senators' steps along both long walls
	tiers(g, TS, (TIER_TILES + 1) * TS, FACE_Y1, MH - 3 * TS, True)
	tiers(g, MW - (TIER_TILES + 1) * TS, MW - TS, FACE_Y1, MH - 3 * TS, False)
	# the consul's platform
	x0, x1, y0, y1 = DAIS
	g.rect(x0, y0, x1 - x0, y1 - y0, P2)
	g.outline_rect(x0, y0, x1 - x0, y1 - y0, P0)
	g.rect(x0, y1 - 4, x1 - x0, 4, P0); g.hline(x0, y1 - 4, x1 - x0, P1)
	gd.ambient_strip(g, TS, MW - TS, FACE_Y1, 3)


PLACEMENTS = [
	("victory", MW // 2, FACE_Y1 + 10),
	("curule_chair", MW // 2 - 40, FACE_Y1 + 26), ("curule_chair", MW // 2 + 40, FACE_Y1 + 26),
	("bronze_leaf", DOOR_X - 10, MH - TS), ("bronze_leaf", DOOR_X + 2 * TS + 10, MH - TS),
]

SPOT = (DOOR_X + TS, MH - 34)
SPEC = {
	"name": "curia", "node": "Curia", "script": "res://scenes/maps/city_map.gd",
	"size": (W_TILES, H_TILES), "collides": collides, "placements": PLACEMENTS,
	"spots": {"FromForum": SPOT}, "spawn": SPOT,
	"exits": [("ToForum", (DOOR_X, MH - 12, 2 * TS, 12), "forum", "FromCuria", (0, 1))],
	"people": [
		("Strabo", "npc", "strabo", "strabo", (TIER_TILES + 1) * TS - 6, 12 * TS),
		("Consul", "npc", "consul", "consul", MW // 2 + 40, FACE_Y1 + 2 * TS + 8),
		("Victory", "npc", "curia_victory", "readable_spot", MW // 2, FACE_Y1 + 2 * TS + 14),
		("Sleeper", "npc", "curia_sleeper", "senator_a", MW - (TIER_TILES + 1) * TS + 6, 9 * TS + 4),
		("Figs", "npc", "curia_figs", "senator_b", MW - (TIER_TILES + 1) * TS + 6, 15 * TS + 4),
		("Whisper", "npc", "curia_whisper", "senator_c", (TIER_TILES + 1) * TS - 6, 7 * TS + 4),
		("Benches", "npc", "curia_benches", "readable_spot", (TIER_TILES + 1) * TS - 4, 16 * TS),
		("Doors", "npc", "curia_doors", "readable_spot", DOOR_X - 24, MH - 26),
	],
	"preview": "tools/onion_street/preview_curia.png",
}


def build() -> None:
	mapkit.make_props()
	g = Image.new("RGBA", (MW, MH), CLEAR)
	w = Image.new("RGBA", (MW, MH), CLEAR)
	o = Image.new("RGBA", (MW, MH), CLEAR)
	gc = Canvas(g)
	paint(gc, Canvas(w), random.Random(1755))
	mapkit.prop_shadows(gc, PLACEMENTS)
	mapkit.build(SPEC, g, w, o)
