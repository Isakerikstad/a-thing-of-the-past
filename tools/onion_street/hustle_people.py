"""Sprites for the street hustlers (16x24, same style as the Forum's people).

Writes assets/sprites/npc/pompo.png, lucrio.png, silo.png, vappa.png,
porcia.png, celer.png. Run on its own (python hustle_people.py) or via build.py.
"""
import os

from pixels import *
from forum_people import person, ROOT

PEOPLE = {
	# the chariot bookie: fat purse, red for the Reds, a wax tablet of debts
	"pompo": lambda: person(D1, S1, R1, T2, beard=D1, belt=O1, specks=((10, 14, P2), (10, 15, P2), (11, 14, P2))),
	# the walnut man: blue sleeves, very wide ones, for walnuts
	"lucrio": lambda: person(OUT, S2, U1, U2, belt=O0, shawl=U0),
	# an old fisherman, grey beard, tunic the colour of the river
	"silo": lambda: person(B2, S1, G0, G1, beard=P1, belt=S0),
	# the barman: stained apron
	"vappa": lambda: person(D2, S2, P0, P1, beard=D2, specks=((6, 15, R1), (9, 17, R1), (7, 19, R0))),
	# the food seller: hair up, apron spotted with fish sauce
	"porcia": lambda: person(T0, S2, O0, O1, bun=True, long_tunic=True, belt=P1, specks=((7, 18, S0), (10, 16, S0))),
	# the runner: short tunic, sweat band, quick legs
	"celer": lambda: person(S0, S1, T1, T2, belt=O2, specks=((4, 2, O2), (11, 2, O2))),
}


def build() -> None:
	for name, make in PEOPLE.items():
		im = make()
		colours = {p for _, p in im.getcolors(1 << 10)}
		bad = {p for p in colours if p[3] and p not in PALETTE}
		if bad:
			raise SystemExit(f"{name}: colours outside the palette: {bad}")
		im.save(os.path.join(ROOT, f"assets/sprites/npc/{name}.png"))


if __name__ == "__main__":
	build()
