"""Where a brawl ends: the cell by the Forum (the Carcer) and the court in
the Basilica Julia, plus the people who work there.

  carcer     a dark cell: straw, a bucket, a grate high up, a jailer
  basilica   the great hall of the Basilica Julia: the praetor's dais, the
             jurors on stools, curtains between the four courts, a water
             clock, and a door back out to the Forum
  sprites    praetor, sabinus (the games-giver), custos (the jailer),
             bibulus (a goose thief), rufio (a lawyer)
"""
import random

from PIL import Image

from pixels import *
import buildings as bd
import forum_art as fa
import forum_people as fp
import ground as gd
import interiors as it
import mapkit

TS = 16
FACE_Y0, FACE_Y1 = it.FACE_Y0, it.FACE_Y1
DOOR_W = it.DOOR_W
STONE = (B1, B2, B0, R0)          # a wall scheme: base, highlight, shade, band


def door_exit(name: str, size: tuple, target: str, spot: str, flag: str = "") -> tuple:
	"""The door gap in the front wall, as a mapkit exit."""
	w_tiles, h_tiles = size
	dx = it.door_x(w_tiles)
	exit_ = (name, (dx, h_tiles * TS - 12, DOOR_W, 12), target, spot, (0, 1))
	return exit_ + (flag,) if flag else exit_


def door_spot(size: tuple) -> tuple:
	w_tiles, h_tiles = size
	return (it.door_x(w_tiles) + DOOR_W // 2, h_tiles * TS - 34)


# ---------------------------------------------------------------- the cell

CARCER_SIZE = (16, 11)
CARCER = {
	"name": "carcer", "node": "Carcer", "script": "res://scenes/maps/city_map.gd",
	"size": CARCER_SIZE, "collides": it.make_collides(*CARCER_SIZE),
	"placements": [
		("straw_heap", 3 * TS + 4, 7 * TS), ("straw_heap", 12 * TS, 6 * TS + 8),
		("straw_heap", 11 * TS, 9 * TS), ("slop_bucket", 14 * TS, 8 * TS + 8),
		("jailer_table", 4 * TS, 9 * TS + 8),
	],
	"spots": {"Cell": (8 * TS, 7 * TS), "FromForum": door_spot(CARCER_SIZE)},
	"spawn": (8 * TS, 7 * TS),
	# locked for good: you leave this cell through the court
	"exits": [door_exit("ToForum", CARCER_SIZE, "forum", "FromBasilica", "carcer_door_open")],
	"people": [
		("Custos", "npc", "custos", "custos", 6 * TS, 9 * TS + 4),
		("Bibulus", "npc", "bibulus", "bibulus", 12 * TS + 4, 6 * TS + 4),
		("Tally", "npc", "carcer_tally", "graffiti", 10 * TS, FACE_Y1 + 4),
		("Bucket", "npc", "carcer_bucket", "readable_spot", 14 * TS, 8 * TS + 14),
	],
	"preview": "tools/onion_street/preview_carcer.png",
}


def paint_carcer(g: Canvas, w: Canvas, rng) -> None:
	wt, ht = CARCER_SIZE
	gd.dirt(g, TS, FACE_Y1, wt * TS - TS, ht * TS - TS, rng)
	it.paint_shell(w, g, wt, ht, STONE, rng)
	fa.ashlar(w, TS, FACE_Y0, wt * TS - 2 * TS, FACE_Y1 - FACE_Y0, B1, rng, 18, 9)
	# a grate high up: the only daylight, falling in a patch on the floor
	gx = 7 * TS
	w.rect(gx, FACE_Y0 + 6, 24, 12, OUT)
	for x in range(gx + 3, gx + 24, 5):
		w.vline(x, FACE_Y0 + 6, 12, B2)
	for yy in range(FACE_Y1 + 10, FACE_Y1 + 40):
		for xx in range(gx - 4, gx + 30):
			if (xx + yy) % 2 == 0 and abs(xx - gx - 12) < 10 + (yy - FACE_Y1 - 10) // 3:
				g.light(xx, yy)
	# chains on the wall, and the tally marks of the last tenant
	for cx in (3 * TS, 13 * TS):
		for i in range(6):
			w.set(cx + (i % 2), FACE_Y0 + 20 + i * 3, B2); w.set(cx, FACE_Y0 + 21 + i * 3, B0)
		w.ellipse(cx, FACE_Y0 + 40, 3, 2, B2)
	for i in range(14):
		w.vline(9 * TS + 4 + i * 2 + i // 5 * 2, FACE_Y1 - 26, 6, P0)


# ---------------------------------------------------------------- the court

BASILICA_SIZE = (34, 21)
DAIS = (12 * TS, FACE_Y1, 22 * TS, FACE_Y1 + 3 * TS)     # x0, y0, x1, y1
BASILICA = {
	"name": "basilica", "node": "Basilica", "script": "res://scenes/maps/city_map.gd",
	"size": BASILICA_SIZE, "collides": it.make_collides(*BASILICA_SIZE),
	"placements": [
		("curule_chair", 17 * TS, FACE_Y1 + 18), ("voting_urn", 14 * TS, FACE_Y1 + 40),
		("water_clock", 21 * TS, 11 * TS), ("court_curtain", 3 * TS + 6, 9 * TS),
		("court_curtain", 31 * TS - 6, 9 * TS), ("court_curtain", 3 * TS + 6, 16 * TS),
		("court_curtain", 31 * TS - 6, 16 * TS),
		("stools", 9 * TS, 9 * TS), ("stools", 9 * TS, 11 * TS + 8), ("stools", 9 * TS, 14 * TS),
		("stools", 25 * TS, 9 * TS), ("stools", 25 * TS, 11 * TS + 8), ("stools", 25 * TS, 14 * TS),
		("rope_posts", 13 * TS, 19 * TS - 2), ("rope_posts", 21 * TS, 19 * TS - 2),
	],
	"spots": {"Dock": (17 * TS, 11 * TS), "FromForum": door_spot(BASILICA_SIZE)},
	"spawn": door_spot(BASILICA_SIZE),
	"exits": [door_exit("ToForum", BASILICA_SIZE, "forum", "FromBasilica")],
	"people": [
		("Praetor", "npc", "praetor", "praetor", 17 * TS, FACE_Y1 + 30),
		("Sabinus", "npc", "sabinus", "sabinus", 27 * TS, 17 * TS),
		("Rufio", "npc", "rufio", "rufio", 7 * TS, 17 * TS + 8),
		("Clock", "npc", "court_clock", "readable_spot", 21 * TS, 11 * TS + 6),
		("Board", "npc", "court_board", "readable_spot", 14 * TS, 16 * TS),
		("Curtain", "npc", "court_curtain", "readable_spot", 31 * TS - 6, 9 * TS + 6),
		("Urn", "npc", "court_urn", "readable_spot", 14 * TS, FACE_Y1 + 46),
		("Juror1", "walker", "", "extra_b", 10 * TS, 12 * TS + 8),
		("Juror2", "walker", "", "extra_d", 24 * TS, 12 * TS + 8),
		("Crowd1", "walker", "", "extra_a", 12 * TS, 18 * TS),
		("Crowd2", "walker", "", "extra_c", 22 * TS, 18 * TS),
	],
	"preview": "tools/onion_street/preview_basilica.png",
}


def marble_floor(g: Canvas, x0: int, y0: int, x1: int, y1: int, rng) -> None:
	"""Coloured marble in big squares: the Basilica Julia's floor."""
	gd.slabs(g, x0, y0, x1, y1, rng, 32, 32, 32, P1)
	for y in range(y0, y1, 32):
		for x in range(x0, x1, 32):
			if (x // 32 + y // 32) % 2 == 0:
				g.ellipse(x + 16, y + 16, 7, 7, G1 if (x // 64) % 2 else T1)
				g.ellipse(x + 15, y + 15, 3, 3, LIGHT[G1] if (x // 64) % 2 else T2)


def paint_basilica(g: Canvas, w: Canvas, rng) -> None:
	wt, ht = BASILICA_SIZE
	marble_floor(g, TS, FACE_Y1, wt * TS - TS, ht * TS - TS, rng)
	it.paint_shell(w, g, wt, ht, bd.SCHEMES["white"], rng)
	# the gallery above: arches full of people watching for free
	for x in range(TS + 4, wt * TS - 2 * TS, 40):
		fa.arch(w, x + 6, FACE_Y0 + 6, 26, FACE_Y1 - 22, D1)
		for k in range(rng.randint(1, 3)):
			px = x + 9 + rng.randrange(0, 16)
			w.rect(px, FACE_Y1 - 34, 5, 10, rng.choice((P2, U1, R1, O1, G1, S2)))
			w.rect(px + 1, FACE_Y1 - 39, 3, 4, rng.choice((S1, S2, S0)))
		fa.column(w, x, FACE_Y0 + 4, FACE_Y1 - 2, 5, fa.MARBLE, "ionic")
	w.rect(TS, FACE_Y1 - 22, wt * TS - 2 * TS, 4, P0); w.hline(TS, FACE_Y1 - 22, wt * TS - 2 * TS, P2)
	# the dais: a raised stone platform for the praetor and his clerks
	x0, y0, x1, y1 = DAIS
	g.rect(x0, y0, x1 - x0, y1 - y0, P2)
	gd.slabs(g, x0 + 2, y0, x1 - 2, y1 - 8, rng, 8, 14, 22, P2)
	fa.steps(g, x0, x1 - x0, y1 - 8, y1, 4)
	g.rect(x0, y0, 2, y1 - y0, P0); g.rect(x1 - 2, y0, 2, y1 - y0, P0)


# ---------------------------------------------------------------- people

PEOPLE = {
	# the praetor: toga with the purple border, a face that has heard it all
	"praetor": lambda: fp.person(B2, S1, P2, P2, beard=B2, belt=R0, specks=((4, 12, R0), (4, 14, R0), (4, 16, R0), (4, 18, R0))),
	# Sabinus, giving Games to get elected: clean toga, gold rings, well fed
	"sabinus": lambda: fp.person(D2, S2, P2, P1, belt=O1, specks=((3, 15, O2), (12, 15, O2), (5, 12, R1))),
	# the jailer: leather, keys, bread in his beard
	"custos": lambda: fp.person(OUT, S0, D2, S0, beard=D2, belt=B2, specks=((11, 17, B2), (11, 18, B1))),
	# a goose thief, in for the third time, with feathers still on him
	"bibulus": lambda: fp.person(S0, S1, P0, P1, beard=S0, belt=D2, specks=((6, 13, P2), (9, 18, P2), (5, 4, P2))),
	# a lawyer who speaks for anybody, by the hour, timed by the water clock
	"rufio": lambda: fp.person(OUT, S2, P1, P2, belt=U0, specks=((10, 12, U1), (10, 13, U1))),
}


def build_people() -> None:
	for name, make in PEOPLE.items():
		im = make()
		colours = {p for _, p in im.getcolors(1 << 10)}
		bad = {p for p in colours if p[3] and p not in PALETTE}
		if bad:
			raise SystemExit(f"{name}: colours outside the palette: {bad}")
		im.save(f"{mapkit.ROOT}/assets/sprites/npc/{name}.png")


def build_room(spec: dict, painter, seed: int) -> None:
	wt, ht = spec["size"]
	g = Image.new("RGBA", (wt * TS, ht * TS), CLEAR)
	w = Image.new("RGBA", (wt * TS, ht * TS), CLEAR)
	o = Image.new("RGBA", (wt * TS, ht * TS), CLEAR)
	gc = Canvas(g)
	painter(gc, Canvas(w), random.Random(seed))
	mapkit.prop_shadows(gc, spec["placements"])
	mapkit.build(spec, g, w, o)


def build() -> None:
	mapkit.make_props()
	build_people()
	build_room(CARCER, paint_carcer, 1761)
	build_room(BASILICA, paint_basilica, 1762)


if __name__ == "__main__":
	build()
