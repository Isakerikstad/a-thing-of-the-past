"""Paint the maps of Rome and write the Godot files.

Run from the project root:  python3 tools/onion_street/build.py
Writes:
  assets/tilesets/onion_street.png + .tres   (tiles for Ground, Walls, Overhead)
  assets/sprites/props/*.png                  (fountain, shrine, trees, ...)
  scenes/maps/roman_street.tscn               (Onion Street)
  scenes/maps/argiletum.tscn                  (the booksellers' street, argiletum.py)
  scenes/maps/tavern.tscn, lamp_shop.tscn     (rooms, interiors.py)
  scenes/maps/forum.tscn                      (the Forum, forum.py)
  assets/sprites/npc/<forum people>.png       (forum_people.py)
  assets/sprites/npc/<street hustlers>.png    (hustle_people.py)
  scenes/maps/garret, via_nomentana, villa    (the home quests, homes.py)
  scenes/maps/amphitheatre, baths, ludus, riverbank (side stories, southeast.py)
  scenes/maps/hospital.tscn                   (the sick ward on the Tiber Island, hospital.py)
  scenes/maps/castra                          (the army camp, castra.py)
  scenes/maps/curia.tscn + politicians' sprites (the politics path, curia.py)
  scenes/maps/carcer, basilica               (the cell and the court, court.py)
  scenes/maps/bakery.tscn + its people         (the bakery path, bakery.py)
  tools/onion_street/preview*.png             (pictures of the whole maps)
Needs Python 3 and Pillow. Everything is seeded, so a rerun gives the same map.
"""
import os
import random
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from pixels import Canvas, CLEAR
from layout import *
import ground
import buildings
import overhead
import mapkit
import argiletum
import interiors
import forum
import forum_people
import hustle_people
import homes
import southeast
import hospital
import castra
import curia
import court
import bakery

SCRIPT_UID = "uid://dn4winmvo7dvn"


def collides(tx: int, ty: int) -> bool:
	if ty >= 44:
		return not (ARCH_X0 // TS <= tx < ARCH_X1 // TS)
	if ty <= 12:
		return True
	if 23 <= ty <= 37:
		return not (SQ_X0 // TS <= tx < SQ_X1 // TS)
	return False


def paint() -> tuple:
	g = Image.new("RGBA", (MAP_W, MAP_H), CLEAR)
	w = Image.new("RGBA", (MAP_W, MAP_H), CLEAR)
	o = Image.new("RGBA", (MAP_W, MAP_H), CLEAR)
	gc = Canvas(g)
	ground.paint_ground(gc, random.Random(175))
	buildings.paint_walls(Canvas(w), random.Random(1975))
	overhead.paint_overhead(Canvas(o), random.Random(75))
	mapkit.prop_shadows(gc, PLACEMENTS)
	return g, w, o


SPEC = {
	"name": "onion_street", "scene": "roman_street", "node": "RomanStreet",
	"script": "res://scenes/maps/roman_street.gd", "script_uid": SCRIPT_UID,
	"size": (W_TILES, H_TILES), "collides": collides,
	"placements": PLACEMENTS, "spots": SPOTS, "spawn": SPAWN, "exits": EXITS,
	"preview": "tools/onion_street/preview.png",
}


def build_onion_street() -> None:
	mapkit.make_props()
	g, w, o = paint()
	mapkit.build(SPEC, g, w, o)


def main() -> None:
	build_onion_street()
	argiletum.build()
	interiors.build()
	forum_people.build()
	hustle_people.build()
	curia.build_people()
	forum.build()
	homes.build()
	southeast.build()
	hospital.build()
	castra.build()
	curia.build()
	court.build()
	bakery.build()
	print("done")


if __name__ == "__main__":
	main()
