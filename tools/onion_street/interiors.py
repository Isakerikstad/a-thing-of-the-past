"""Rooms you can walk into from Onion Street: Asellina's tavern and
Crispus's lamp shop. Each room: back wall seen face on, side walls seen
from above, a door gap in the front wall that leads back to the street.
"""
import random

from PIL import Image

from pixels import *
import buildings as bd
import ground as gd
import mapkit

TS = 16
FACE_Y0, FACE_Y1 = TS, 5 * TS       # the back wall's face, under its top
DOOR_W = 2 * TS


def door_x(w_tiles: int) -> int:
	return (w_tiles // 2 - 1) * TS


def make_collides(w_tiles: int, h_tiles: int):
	door_tx = door_x(w_tiles) // TS
	def collides(tx: int, ty: int) -> bool:
		if ty < FACE_Y1 // TS or tx == 0 or tx == w_tiles - 1:
			return True
		return ty == h_tiles - 1 and not (door_tx <= tx < door_tx + 2)
	return collides


def paint_shell(w: Canvas, g: Canvas, w_tiles: int, h_tiles: int, sch, rng) -> None:
	"""Walls around the room, the back wall's face, and the door gap."""
	mw, mh = w_tiles * TS, h_tiles * TS
	dx = door_x(w_tiles)
	for x, y, ww, hh in ((0, 0, mw, TS), (0, 0, TS, mh), (mw - TS, 0, TS, mh),
			(0, mh - TS, dx, TS), (dx + DOOR_W, mh - TS, mw - dx - DOOR_W, TS)):
		w.rect(x, y, ww, hh, D1)
		w.speckle(x, y, ww, hh, rng, 0.08, lambda a, b: w.set(a, b, D2))
	w.hline(TS - 1, TS - 1, mw - 2 * TS + 2, OUT)
	w.vline(TS - 1, TS, mh - 2 * TS, OUT); w.vline(mw - TS, TS, mh - 2 * TS, OUT)
	w.hline(TS - 1, mh - TS, dx - TS + 1, OUT); w.hline(dx + DOOR_W, mh - TS, mw - dx - DOOR_W - TS + 1, OUT)
	w.vline(dx - 1, mh - TS, TS, OUT); w.vline(dx + DOOR_W, mh - TS, TS, OUT)
	bd.wall_fill(w, TS, FACE_Y0, mw - 2 * TS, FACE_Y1 - FACE_Y0, sch, rng)
	bd.dado(w, TS, mw - 2 * TS, FACE_Y1 - 14, FACE_Y1, sch, rng)
	# threshold and daylight from the street
	g.rect(dx, mh - TS, DOOR_W, TS, P2)
	g.hline(dx, mh - TS, DOOR_W, P1)
	for yy in range(mh - 3 * TS, mh - TS):
		for xx in range(dx - 6, dx + DOOR_W + 6):
			if (xx + yy) % 2 == 0 and abs(xx - dx - DOOR_W / 2) < DOOR_W / 2 + 6 - (mh - TS - yy) / 4:
				g.light(xx, yy)
	gd.ambient_strip(g, TS, mw - TS, FACE_Y1, 3)


def signinum(c: Canvas, x0: int, y0: int, x1: int, y1: int, rng) -> None:
	"""Floor of crushed pot in mortar, with white chips set in it."""
	c.rect(x0, y0, x1 - x0, y1 - y0, T0)
	c.speckle(x0, y0, x1 - x0, y1 - y0, rng, 0.12, lambda a, b: c.set(a, b, T1))
	c.speckle(x0, y0, x1 - x0, y1 - y0, rng, 0.05, lambda a, b: c.set(a, b, D2))
	for y in range(y0 + 4, y1, 9):
		for x in range(x0 + 4 + (y // 9 % 2) * 4, x1, 9):
			c.set(x, y, P2)


def fresco(c: Canvas, x: int, y: int, w: int, h: int) -> None:
	"""Red wall panel with a yellow frame, in the Pompeii style."""
	c.rect(x, y, w, h, O1); c.rect(x + 2, y + 2, w - 4, h - 4, R1)
	c.outline_rect(x + 4, y + 4, w - 8, h - 8, O2)
	c.rect(x + w // 2 - 3, y + h // 2 - 2, 6, 4, G1); c.set(x + w // 2, y + h // 2 - 3, G2)


def spec_for(name: str, node: str, size: tuple, placements: list, people: list,
		back_to: str) -> dict:
	w_tiles, h_tiles = size
	dx = door_x(w_tiles)
	spot = (dx + DOOR_W // 2, h_tiles * TS - 34)
	return {
		"name": name, "node": node, "script": "res://scenes/maps/city_map.gd",
		"size": size, "collides": make_collides(w_tiles, h_tiles),
		"placements": placements, "spots": {"FromStreet": spot}, "spawn": spot,
		"exits": [("ToStreet", (dx, h_tiles * TS - 12, DOOR_W, 12), "onion_street", back_to, (0, 1))],
		"people": people, "preview": f"tools/onion_street/preview_{name}.png",
	}


# ---------------------------------------------------------------- the rooms

TAVERN_SIZE = (22, 14)
TAVERN = spec_for("tavern", "Tavern", TAVERN_SIZE, [
	("tavern_counter", 8 * TS, 8 * TS + 4),
	("amphora_stack", 2 * TS + 4, FACE_Y1 + 10), ("amphora_stack", 4 * TS + 4, FACE_Y1 + 10),
	("brazier", 2 * TS, 10 * TS),
	("table_stools", 14 * TS, 7 * TS), ("table_stools", 18 * TS, 9 * TS + 8),
	("table_stools", 14 * TS, 11 * TS + 8), ("bench", 18 * TS, FACE_Y1 + 12),
	("cat", 5 * TS, 11 * TS), ("crates", 20 * TS + 4, 12 * TS + 8),
], [
	("Prices", "npc", "tavern_prices", "readable_spot", 11 * TS, FACE_Y1 + 6),
	("WallGraffiti", "npc", "tavern_wall", "graffiti", 16 * TS, FACE_Y1 + 6),
], "FromTavern")

LAMP_SHOP_SIZE = (20, 12)
LAMP_SHOP = spec_for("lamp_shop", "LampShop", LAMP_SHOP_SIZE, [
	("shop_counter", 10 * TS, 7 * TS + 4),
	("crate_pile", 3 * TS + 8, 8 * TS), ("crate_pile", 16 * TS + 8, 7 * TS + 4),
	("crates", 2 * TS, 10 * TS + 8), ("crates", 18 * TS, 10 * TS),
	("fish_plate", 14 * TS, 9 * TS + 8), ("sacks", 6 * TS, 10 * TS + 12),
], [
	("Crates", "npc", "lamp_crates", "readable_spot", 3 * TS + 8, 8 * TS + 8),
	("Fish", "npc", "lamp_fish", "readable_spot", 14 * TS, 9 * TS + 14),
	("Ledger", "npc", "lamp_ledger", "readable_spot", 13 * TS + 4, 7 * TS + 12),
], "FromLampShop")


def paint_tavern(g: Canvas, w: Canvas, rng) -> None:
	wt, ht = TAVERN_SIZE
	signinum(g, TS, FACE_Y1, wt * TS - TS, ht * TS - TS, rng)
	paint_shell(w, g, wt, ht, bd.SCHEMES["cream"], rng)
	bd.shelves(w, 6 * TS, FACE_Y0 + 12, 6 * TS, 3, bd.jug_item, rng)
	bd.painted_notice(w, 10 * TS - 4, FACE_Y0 + 14, 40, 26, rng)   # the price list
	fresco(w, 14 * TS, FACE_Y0 + 8, 40, 36)
	fresco(w, 17 * TS + 8, FACE_Y0 + 8, 40, 36)
	bd.graffiti(w, 15 * TS + 4, FACE_Y1 - 22, 5, rng, D1)
	# doorway to the back room, behind a curtain
	cx = 3 * TS
	w.rect(cx, FACE_Y0 + 10, 22, FACE_Y1 - FACE_Y0 - 10, D1)
	for i in range(0, 22, 3):
		w.vline(cx + i, FACE_Y0 + 12, FACE_Y1 - FACE_Y0 - 14, U1 if i % 6 else U0)
	w.hline(cx - 2, FACE_Y0 + 10, 26, S0)


def paint_lamp_shop(g: Canvas, w: Canvas, rng) -> None:
	wt, ht = LAMP_SHOP_SIZE
	gd.slabs(g, TS, FACE_Y1, wt * TS - TS, ht * TS - TS, rng, 10, 12, 24, P0)
	paint_shell(w, g, wt, ht, bd.SCHEMES["white"], rng)
	bd.shelves(w, 2 * TS, FACE_Y0 + 6, wt * TS - 4 * TS, 5, bd.lamp_item, rng)
	bd.painted_notice(w, 8 * TS, FACE_Y1 - 12, 64, 10, rng)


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
	build_room(TAVERN, paint_tavern, 1751)
	build_room(LAMP_SHOP, paint_lamp_shop, 1752)
