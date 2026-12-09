"""Sprites for the people you fight in squad battles (16x24, street style).

Writes assets/sprites/battle/<id>.png. Run: python tools/battle/fighters.py
Weapons and shields are drawn by the game (battle_fighter.gd), not here.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "onion_street"))

import forum_people as fp  # noqa: E402
from pixels import *  # noqa: E402,F403

ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT_DIR = os.path.join(ROOT, "assets", "sprites", "battle")


def helmet(colour, crest=None) -> tuple:
	"""Specks for a round helmet over the hair, maybe with a crest on top."""
	specks = [(x, y, colour) for y in range(0, 3) for x in range(3, 13)]
	specks += [(x, 3, SHADE[colour]) for x in (2, 3, 12, 13)]  # cheek guards
	if crest:
		specks += [(x, -1 + 1, crest) for x in range(5, 11)]
		specks += [(x, 0, crest) for x in range(4, 12)]
	return tuple(specks)


def headband(colour) -> tuple:
	return tuple((x, 3, colour) for x in range(3, 13))


FIGHTERS = {
	# the Blues: circus fans, blue rags, bad teeth
	"blue_a": lambda: fp.person(D2, S1, U1, U2, beard=S0, belt=O0, specks=headband(U0)),
	"blue_b": lambda: fp.person(OUT, S2, U0, U1, belt=O0, specks=headband(U2)),
	"blue_boss": lambda: fp.person(B1, S1, U1, U2, beard=B1, belt=O1, shawl=U0,
		specks=headband(O1)),
	# a big one: same size, the game draws him bigger
	"brute": lambda: fp.person(OUT, S0, D2, S0, beard=OUT, belt=OUT),
	# bandits on the road: dusty, green-brown
	"bandit_a": lambda: fp.person(S0, S1, G1, G2, beard=D2, belt=D2, specks=headband(D2)),
	"bandit_b": lambda: fp.person(D2, S2, G0, G1, beard=S0, belt=O0),
	"slinger": lambda: fp.person(OUT, S1, P0, P1, belt=G1, specks=headband(G1)),
	# soldiers paid by Cassius: brown travelling tunics, grey helmets
	"rebel": lambda: fp.person(B1, S1, D2, S0, beard=D2, belt=B2, specks=helmet(B2)),
	"rebel_boss": lambda: fp.person(B1, S1, D1, D2, beard=B1, belt=O2,
		specks=helmet(O1, crest=R1)),
	# friends: soldiers on your side wear the camp's own red, with a bronze helmet
	"friend_soldier": lambda: fp.person(B1, S2, R1, T1, beard=S0, belt=O1, specks=helmet(O1)),
	# gladiators from the other school
	"murmillo": lambda: fp.person(OUT, S1, P1, P2, belt=O1, specks=helmet(B2, crest=T1)),
	"retiarius": lambda: fp.person(D2, S2, P0, P1, belt=O0),
	# the knife robber's granny: small, grey, armed with a ladle
	"granny": lambda: fp.person(B2, S1, OUT, D1, bun=True, long_tunic=True, shawl=B1),
	# gang heavies on Onion Street (the Collegium of Honest Porters)
	"porter_a": lambda: fp.person(S0, S1, T0, T1, beard=OUT, belt=OUT, specks=headband(T0)),
	"porter_b": lambda: fp.person(OUT, S0, B1, B2, belt=OUT),
	"porter_boss": lambda: fp.person(B2, S1, T1, T2, beard=B2, belt=O2, shawl=R0),
}


def build() -> None:
	os.makedirs(OUT_DIR, exist_ok=True)
	for name, make in FIGHTERS.items():
		im = make()
		colours = {p for _, p in im.getcolors(1 << 10)}
		bad = {p for p in colours if p[3] and p not in PALETTE}
		if bad:
			raise SystemExit(f"{name}: colours outside the palette: {bad}")
		im.save(os.path.join(OUT_DIR, f"{name}.png"))
	print(f"wrote {len(FIGHTERS)} fighters to {OUT_DIR}")


if __name__ == "__main__":
	build()
