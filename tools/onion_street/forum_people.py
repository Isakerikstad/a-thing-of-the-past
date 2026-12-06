"""Sprites for the Forum's people (16x24, same style as the street's).

Writes assets/sprites/npc/gallus.png, felix.png, myrtale.png, tertulla.png.
"""
import os

from PIL import Image

from pixels import *

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))


def person(hair, skin, tunic, tunic_hi, beard=None, bun=False, long_tunic=False,
		belt=None, shawl=None, specks=()) -> Image.Image:
	im = Image.new("RGBA", (16, 24), CLEAR)
	c = Canvas(im)
	if bun:  # hair up, as Roman women wore it
		c.rect(5, 0, 6, 2, hair)
	c.rect(3, 1 if bun else 0, 10, 4 if bun else 4, hair)
	c.rect(2, 4, 12, 4, skin); c.rect(3, 8, 10, 2, skin)
	c.vline(2, 4, 4, OUT); c.vline(13, 4, 4, OUT)
	c.set(2, 8, CLEAR); c.set(13, 8, CLEAR)
	c.vline(2, 8, 2, CLEAR); c.vline(3, 8, 2, OUT); c.vline(12, 8, 2, OUT)
	c.set(6, 6, OUT); c.set(9, 6, OUT)
	if bun:
		c.vline(3, 4, 3, hair); c.vline(12, 4, 3, hair)
	if beard:
		c.rect(4, 7, 8, 3, beard); c.rect(6, 8, 4, 1, SHADE[skin])
	# body
	bottom = 22
	c.rect(4, 10, 8, 1, OUT); c.set(3, 10, OUT); c.set(12, 10, OUT)
	c.rect(4, 11, 8, bottom - 11, tunic)
	c.vline(4, 11, bottom - 11, tunic_hi)
	c.vline(3, 11, bottom - 11, OUT); c.vline(12, 11, bottom - 11, OUT)
	c.rect(6, 10, 4, 1, skin)
	if belt:
		c.hline(4, 16, 8, belt)
	if shawl:
		for i in range(8):  # worn over one shoulder
			c.set(4 + i, 11 + i, shawl); c.set(4 + i, 12 + i, shawl)
	for sx, sy, col in specks:
		c.set(sx, sy, col)
	c.hline(3, bottom, 10, OUT)
	if long_tunic:
		c.rect(4, 23, 2, 1, OUT); c.rect(10, 23, 2, 1, OUT)
	else:
		c.rect(4, 23, 2, 1, OUT); c.rect(10, 23, 2, 1, OUT)
		c.rect(5, 22, 1, 1, skin); c.rect(10, 22, 1, 1, skin)
	return im


PEOPLE = {
	# a professional applauder, paid by the speech
	"gallus": lambda: person(D2, S2, O1, O2, beard=S0, belt=S0),
	# a money-changer: grey, careful, rich
	"felix": lambda: person(B2, S1, U1, U2, beard=P1, belt=O0),
	# a painter who touches up the statues, spattered with paint
	"myrtale": lambda: person(S0, S2, G1, G2, bun=True, long_tunic=True,
		specks=((6, 13, R1), (9, 15, U2), (7, 19, O2), (10, 12, R1), (5, 17, P2))),
	# a dice player on the Basilica steps
	"tertulla": lambda: person(OUT, S1, R1, T2, bun=True, long_tunic=True, shawl=P1),
}


def build() -> None:
	for name, make in PEOPLE.items():
		im = make()
		colours = {p for _, p in im.getcolors(1 << 10)}
		bad = {p for p in colours if p[3] and p not in PALETTE}
		if bad:
			raise SystemExit(f"{name}: colours outside the palette: {bad}")
		im.save(os.path.join(ROOT, f"assets/sprites/npc/{name}.png"))
