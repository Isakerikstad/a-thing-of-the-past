"""Modestus's bakery, behind the bakery front on Onion Street (the door
next to the oven counter). A Roman bakery milled, kneaded and baked in one
room: donkey mills, a long kneading table, a domed brick oven in the back
wall, and racks of round loaves scored in eight.

Also paints the bakery's people (16x24, like the street's):
  modestus     the baker: bald, floury, furious
  huvishka     a Bactrian merchant from the Kushan lands, in a long coat
  nanaivandak  a Sogdian merchant, red coat, pointed cap, haggles
  galen        the Emperor's doctor, grey and pleased with himself
  camel        the merchants' Bactrian camel (32x24), two humps, one mood
The merchants, their camel and Galen only stand here once the bakery
stories call them (story flags, data/dialogue/bakery.json).
"""
import os
import random

from PIL import Image

from pixels import *
import buildings as bd
import ground as gd
import interiors as rooms
import mapkit
from forum_people import person

TS = 16
SIZE = (24, 14)
OVEN_X, OVEN_W = 8 * TS, 6 * TS          # the oven in the back wall
OVEN_MOUTH = (OVEN_X + OVEN_W // 2, rooms.FACE_Y1)


def paint_oven(w: Canvas, rng) -> None:
	"""A brick dome built into the back wall, its mouth glowing."""
	x0, x1 = OVEN_X, OVEN_X + OVEN_W
	cx = (x0 + x1) // 2
	top = rooms.FACE_Y0 + 6
	for yy in range(top, rooms.FACE_Y1):
		for xx in range(x0, x1):
			dx = (xx - cx) / (OVEN_W / 2)
			dy = (yy - rooms.FACE_Y1) / (rooms.FACE_Y1 - top)
			if dx * dx + dy * dy <= 1.0:
				brick = ((yy - top) // 4 + (xx // 8 if (yy // 4) % 2 else (xx + 4) // 8)) % 5
				w.set(xx, yy, T1 if brick else T0)
				if (yy - top) % 4 == 0:
					w.set(xx, yy, D2)
	for yy in range(top + 6, top + 22):  # light on the dome, from the upper left
		for xx in range(cx - 22, cx - 2):
			if (xx + yy) % 2 == 0 and w.get(xx, yy) == T1:
				w.light(xx, yy)
	mouth_w, mouth_h = 30, 20
	mx, my = cx - mouth_w // 2, rooms.FACE_Y1 - mouth_h
	w.ellipse(cx, my + 8, mouth_w / 2, 9, OUT)
	w.rect(mx, my + 8, mouth_w, mouth_h - 8, OUT)
	for _ in range(40):  # embers
		ex, ey = rng.randrange(mx + 2, mx + mouth_w - 2), rng.randrange(my + 10, my + mouth_h)
		w.set(ex, ey, rng.choice((R1, O1, O2, T1)))
	w.rect(mx - 3, rooms.FACE_Y1 - 3, mouth_w + 6, 3, B1)  # the stone sill
	w.hline(mx - 3, rooms.FACE_Y1 - 3, mouth_w + 6, B2)
	w.rect(cx - 2, top - 8, 5, 10, D1)  # the flue, smoke-black
	w.shade_rect(cx - 6, rooms.FACE_Y0, 13, top - rooms.FACE_Y0, 1, True)


def paint_bakery(g: Canvas, w: Canvas, rng) -> None:
	wt, ht = SIZE
	gd.slabs(g, TS, rooms.FACE_Y1, wt * TS - TS, ht * TS - TS, rng, 10, 12, 24, B1)
	g.speckle(TS, rooms.FACE_Y1, wt * TS - 2 * TS, ht * TS - TS - rooms.FACE_Y1, rng, 0.05,
		lambda a, b: g.set(a, b, P1))  # flour everywhere
	for cx, cy in ((4 * TS, 9 * TS), (8 * TS, 11 * TS + 8)):  # rings worn by the donkey
		g.shade_ellipse(cx, cy, 30, 12, 1, True)
	rooms.paint_shell(w, g, wt, ht, bd.SCHEMES["ochre"], rng)
	paint_oven(w, rng)
	bd.shelves(w, 16 * TS, rooms.FACE_Y0 + 10, 6 * TS, 4, bd.loaf_item, rng)
	bd.shelves(w, 2 * TS, rooms.FACE_Y0 + 18, 4 * TS, 2, bd.jug_item, rng)
	bd.painted_notice(w, 2 * TS + 4, rooms.FACE_Y1 - 26, 40, 12, rng)  # prices
	bd.graffiti(w, 14 * TS + 6, rooms.FACE_Y1 - 20, 5, rng, D1)
	bd.charm(w, rooms.door_x(wt) + 14, ht * TS - TS - 6)


PLACEMENTS = [
	("mill", 4 * TS, 9 * TS), ("mill", 8 * TS, 11 * TS + 8),
	("donkey", 4 * TS + 26, 9 * TS + 10),
	("kneading_table", 14 * TS, 8 * TS + 4),
	("bread_rack", 21 * TS + 4, 7 * TS),
	("flour_bin", 17 * TS + 4, 6 * TS + 4), ("sacks", 2 * TS + 4, 12 * TS + 8),
	("sacks", 20 * TS, 12 * TS + 8), ("water_jug", 15 * TS, 12 * TS + 10),
	("cat", 18 * TS, 10 * TS + 4),
]

PEOPLE = [
	("Modestus", "npc", "modestus", "modestus", 14 * TS - 8, 10 * TS),
	("Oven", "npc", "bakery_oven", "readable_spot", OVEN_MOUTH[0], OVEN_MOUTH[1] + 6),
	("Leaven", "npc", "bakery_leaven", "readable_spot", 12 * TS, 8 * TS + 2),
	("DonkeyNote", "npc", "bakery_donkey", "readable_spot", 4 * TS + 30, 9 * TS + 12),
	("Prices", "npc", "bakery_prices", "readable_spot", 3 * TS + 8, rooms.FACE_Y1 + 6),
	# only once the bakery stories bring them (bakery.json)
	("Huvishka", "npc", "huvishka", "huvishka", 18 * TS, 11 * TS + 4, "buns_legend"),
	("Nanaivandak", "npc", "nanaivandak", "nanaivandak", 10 * TS + 8, 9 * TS + 8, "buns_legend"),
	("Camel", "npc", "bakery_camel", "camel", 21 * TS, 10 * TS + 8, "buns_legend"),
	("Galen", "npc", "galen", "galen", 16 * TS, 9 * TS + 4, "galen_called"),
]

BAKERY = rooms.spec_for("bakery", "Bakery", SIZE, PLACEMENTS, PEOPLE, "FromBakery")


# ---------------------------------------------------------------- people

def cap(im: Image.Image, col, tip) -> None:
	"""A tall felt cap, as the Sogdians wore, over the hair."""
	c = Canvas(im)
	for i in range(5):
		c.hline(4 + i // 2, i, 8 - i, col)
	c.set(8, 0, tip); c.hline(3, 4, 10, SHADE[col])


def trousers(im: Image.Image, col) -> None:
	"""Legs under the coat: trousers mean barbarian in Rome."""
	c = Canvas(im)
	c.rect(5, 21, 2, 2, col); c.rect(9, 21, 2, 2, col)


def make_modestus() -> Image.Image:
	im = person(S1, S2, P1, P2, belt=S0,
		specks=((5, 13, P2), (9, 17, P2), (7, 19, P2), (10, 12, P2), (6, 7, P2)))
	c = Canvas(im)
	c.hline(5, 5, 2, OUT); c.hline(9, 5, 2, OUT)  # eyebrows, down: he's cross
	c.rect(2, 11, 2, 6, S2); c.rect(12, 11, 2, 6, S2)  # big floury forearms
	c.set(2, 12, P2); c.set(13, 14, P2)
	return im


def make_huvishka() -> Image.Image:
	im = person(OUT, S1, U1, U2, beard=OUT, belt=O1, long_tunic=True)
	cap(im, U0, O2)
	trousers(im, D2)
	return im


def make_nanaivandak() -> Image.Image:
	im = person(D2, S2, R1, T2, beard=D2, belt=O2, long_tunic=True,
		specks=((6, 12, O2), (9, 14, O2), (7, 18, O2)))
	cap(im, P1, R1)
	trousers(im, S0)
	return im


def make_galen() -> Image.Image:
	return person(B2, S2, P2, P2, beard=P1, shawl=U1)


def make_camel() -> Image.Image:
	"""A Bactrian camel lying down, two humps, chewing at you."""
	im = Image.new("RGBA", (32, 24), CLEAR)
	c = Canvas(im)
	c.ellipse(15, 17, 11, 5, O0)                      # body, folded legs
	c.ellipse(10, 10, 4, 5, O1); c.ellipse(19, 10, 4, 5, O1)   # humps
	c.set(9, 6, O2); c.set(18, 6, O2)
	c.rect(4, 18, 6, 3, O0); c.rect(20, 19, 7, 3, O0)          # knees
	c.rect(24, 8, 3, 9, O1)                            # neck
	c.rect(25, 4, 6, 5, O1); c.set(30, 7, OUT); c.set(27, 5, OUT)  # head, eye
	c.hline(26, 3, 2, O0); c.hline(30, 8, 2, O0)       # ear; chewing lip
	c.vline(24, 9, 7, O0)                              # shaggy neck hair
	c.hline(6, 13, 18, R1); c.hline(7, 14, 16, O2)     # a saddle cloth
	c.set(3, 15, O0); c.set(2, 16, OUT)                # tail
	c.outline_alpha()
	return im


PEOPLE_SPRITES = {
	"modestus": make_modestus, "huvishka": make_huvishka,
	"nanaivandak": make_nanaivandak, "galen": make_galen, "camel": make_camel,
}


def build_people() -> None:
	for name, make in PEOPLE_SPRITES.items():
		im = make()
		mapkit.check_palette(im, name)
		im.save(os.path.join(mapkit.ROOT, f"assets/sprites/npc/{name}.png"))


def build() -> None:
	mapkit.make_props()
	build_people()
	rooms.build_room(BAKERY, paint_bakery, 1756)
