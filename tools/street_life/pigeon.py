"""Draw the pigeon sheet: 4 frames of 10x8 (stand, peck, wings up, wings down).

Run from the project root:  python3 tools/street_life/pigeon.py
Writes assets/sprites/props/pigeon_sheet.png. Colours from the bible palette.
"""
import os

from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
COLOURS = {
	"o": (0x1E, 0x14, 0x19), "d": (0x35, 0x36, 0x3E), "m": (0x57, 0x5A, 0x63),
	"l": (0x86, 0x88, 0x92), "b": (0x3C, 0x73, 0x91), "y": (0xCF, 0x9A, 0x3B),
	"w": (0xDC, 0xC7, 0xA0),
}
FRAMES = [
	[  # stand
		"..........",
		"......oo..",
		".....omlo.",
		"..oooobmy.",
		".olmmmbmo.",
		"oddlllmmo.",
		".ooooooo..",
		"...y..y...",
	],
	[  # peck
		"..........",
		"..........",
		"..........",
		"..oooooo..",
		".olmmmmboo",
		"oddllllmby",
		".oooooooo.",
		"...y..y...",
	],
	[  # wings up
		".o.....o..",
		"olo...olo.",
		".oll.ollo.",
		"..olmlbmy.",
		".odlllmo..",
		"..oooooo..",
		"..........",
		"..........",
	],
	[  # wings down
		"..........",
		"......oo..",
		"..ooooomy.",
		".odlllbmo.",
		"oddlllmo..",
		".olo.olo..",
		"..o...o...",
		"..........",
	],
]


def main():
	sheet = Image.new("RGBA", (10 * len(FRAMES), 8), (0, 0, 0, 0))
	for index, rows in enumerate(FRAMES):
		for y, row in enumerate(rows):
			for x, ch in enumerate(row):
				if ch in COLOURS:
					sheet.putpixel((index * 10 + x, y), COLOURS[ch] + (255,))
	path = os.path.join(ROOT, "assets", "sprites", "props", "pigeon_sheet.png")
	sheet.save(path)
	print("wrote", path)


if __name__ == "__main__":
	main()
