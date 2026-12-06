"""Paint the cutaway art for cut_03, cut_04 and cut_05.

Run from the project root:  python3 tools/cutaways/build.py
Writes assets/cutaways/portraits/<npc>_<mood>.png and assets/cutaways/rome/*.
Needs Python 3, Pillow and numpy. Seeded, so a rerun gives the same art.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import backgrounds
import portraits

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))

if __name__ == "__main__":
	rome = os.path.join(ROOT, "assets", "cutaways", "rome")
	os.makedirs(rome, exist_ok=True)
	portraits.build(os.path.join(ROOT, "assets", "cutaways", "portraits"))
	backgrounds.build(rome)
	print("done")
