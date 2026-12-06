"""Paint Onion Street and write the Godot files.

Run from the project root:  python3 tools/onion_street/build.py
Writes:
  assets/tilesets/onion_street.png + .tres   (tiles for Ground, Walls, Overhead)
  assets/sprites/props/*.png                  (fountain, shrine, trees, ...)
  scenes/maps/roman_street.tscn               (the whole map)
  tools/onion_street/preview.png              (picture of the whole map)
Needs Python 3 and Pillow. Everything is seeded, so a rerun gives the same map.
"""
import base64
import os
import random
import struct
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from pixels import Canvas, PALETTE, CLEAR
from layout import *
import ground
import buildings
import overhead
import props

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
ATLAS_COLS = 32
TILESET_PATH = "res://assets/tilesets/onion_street.tres"
SCRIPT_UID = "uid://dn4winmvo7dvn"


def collides(tx: int, ty: int) -> bool:
	if ty <= 12 or ty >= 44:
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
	for name, x, y in PLACEMENTS:
		frames, feet, body, fps = PROP_CACHE[name]
		props.ground_shadow(gc, name, x, y, body[0] if body else frames[0].width // 2)
	return g, w, o


def check_palette(img: Image.Image, label: str) -> None:
	colours = {c for _, c in img.getcolors(1 << 24)}
	bad = {p for p in colours if p[3] != 0 and p not in PALETTE}
	if bad:
		raise SystemExit(f"{label}: colours outside the palette: {sorted(bad)[:5]}")
	alphas = {p[3] for p in colours}
	if not alphas <= {0, 255}:
		raise SystemExit(f"{label}: half-transparent pixels")


class Atlas:
	def __init__(self) -> None:
		self.tiles = []        # (bytes, collide)
		self.index = {}

	def add(self, tile: Image.Image, collide: bool) -> tuple:
		key = (tile.tobytes(), collide)
		if key not in self.index:
			self.index[key] = len(self.tiles)
			self.tiles.append((tile, collide))
		i = self.index[key]
		return (i % ATLAS_COLS, i // ATLAS_COLS)


def slice_layer(img: Image.Image, atlas: Atlas, use_collision: bool,
		skip=None) -> list:
	cells = []
	for ty in range(H_TILES):
		for tx in range(W_TILES):
			tile = img.crop((tx * TS, ty * TS, tx * TS + TS, ty * TS + TS))
			if tile.getbbox() is None:
				continue
			if skip and skip(tx, ty):
				continue
			coll = use_collision and collides(tx, ty)
			cells.append((tx, ty, atlas.add(tile, coll)))
	return cells


def tile_data(cells: list) -> str:
	out = bytearray(struct.pack("<H", 0))
	for tx, ty, (ax, ay) in cells:
		out += struct.pack("<hhHHHH", tx, ty, 0, ax, ay, 0)
	return base64.b64encode(bytes(out)).decode()


def write_tileset(atlas: Atlas) -> None:
	n = len(atlas.tiles)
	rows = (n + ATLAS_COLS - 1) // ATLAS_COLS
	sheet = Image.new("RGBA", (ATLAS_COLS * TS, rows * TS), CLEAR)
	lines = []
	for i, (tile, coll) in enumerate(atlas.tiles):
		ax, ay = i % ATLAS_COLS, i // ATLAS_COLS
		sheet.paste(tile, (ax * TS, ay * TS))
		lines.append(f"{ax}:{ay}/0 = 0")
		if coll:
			lines.append(f"{ax}:{ay}/0/physics_layer_0/polygon_0/points = "
				"PackedVector2Array(-8, -8, 8, -8, 8, 8, -8, 8)")
	sheet.save(os.path.join(ROOT, "assets/tilesets/onion_street.png"))
	text = ["[gd_resource type=\"TileSet\" format=3]", "",
		"[ext_resource type=\"Texture2D\" path=\"res://assets/tilesets/onion_street.png\" id=\"1_tex\"]", "",
		"[sub_resource type=\"TileSetAtlasSource\" id=\"TileSetAtlasSource_onion\"]",
		"texture = ExtResource(\"1_tex\")"] + lines + ["", "[resource]",
		"physics_layer_0/collision_layer = 1",
		"physics_layer_0/collision_mask = 0",
		"sources/0 = SubResource(\"TileSetAtlasSource_onion\")", ""]
	with open(os.path.join(ROOT, "assets/tilesets/onion_street.tres"), "w") as f:
		f.write("\n".join(text))
	print(f"tiles: {n} unique, atlas {sheet.size}")


PROP_CACHE = {}


def make_props() -> None:
	os.makedirs(os.path.join(ROOT, "assets/sprites/props"), exist_ok=True)
	for name, fn in props.PROPS.items():
		frames, feet, body, fps = fn(random.Random(sum(map(ord, name))))
		PROP_CACHE[name] = (frames, feet, body, fps)
		fw, fh = frames[0].size
		sheet = Image.new("RGBA", (fw * len(frames), fh), CLEAR)
		for i, fr in enumerate(frames):
			check_palette(fr, name)
			sheet.paste(fr, (i * fw, 0))
		sheet.save(os.path.join(ROOT, f"assets/sprites/props/{name}.png"))


def pascal(name: str) -> str:
	return "".join(p.capitalize() for p in name.split("_"))


def write_scene(ground_cells, wall_cells, over_cells) -> None:
	ext = [f"[ext_resource type=\"Script\" uid=\"{SCRIPT_UID}\" path=\"res://scenes/maps/roman_street.gd\" id=\"1_script\"]",
		f"[ext_resource type=\"TileSet\" path=\"{TILESET_PATH}\" id=\"2_tiles\"]"]
	tex_id = {}
	for i, name in enumerate(sorted({p[0] for p in PLACEMENTS})):
		tex_id[name] = f"{i + 3}_{name}"
		ext.append(f"[ext_resource type=\"Texture2D\" path=\"res://assets/sprites/props/{name}.png\" id=\"{tex_id[name]}\"]")
	subs = []; shape_id = {}; frames_id = {}
	for name, _, _ in PLACEMENTS:
		frames, feet, body, fps = PROP_CACHE[name]
		if body and body not in shape_id:
			shape_id[body] = f"Shape_{body[0]}x{body[1]}"
			subs += [f"[sub_resource type=\"RectangleShape2D\" id=\"{shape_id[body]}\"]",
				f"size = Vector2({body[0]}, {body[1]})", ""]
		if fps and name not in frames_id:
			fw, fh = frames[0].size
			refs = []
			for i in range(len(frames)):
				aid = f"Atlas_{name}_{i}"
				subs += [f"[sub_resource type=\"AtlasTexture\" id=\"{aid}\"]",
					f"atlas = ExtResource(\"{tex_id[name]}\")",
					f"region = Rect2({i * fw}, 0, {fw}, {fh})", ""]
				refs.append(f"{{\"duration\": 1.0, \"texture\": SubResource(\"{aid}\")}}")
			frames_id[name] = f"Frames_{name}"
			subs += [f"[sub_resource type=\"SpriteFrames\" id=\"{frames_id[name]}\"]",
				"animations = [{\"frames\": [" + ", ".join(refs) + f"], \"loop\": true, \"name\": &\"default\", \"speed\": {fps}.0}}]", ""]
	subs += ["[sub_resource type=\"RectangleShape2D\" id=\"Shape_bound_h\"]",
		f"size = Vector2({MAP_W + 64}, 32)", "",
		"[sub_resource type=\"RectangleShape2D\" id=\"Shape_bound_v\"]",
		f"size = Vector2(32, {MAP_H + 64})", ""]
	n = ["[node name=\"RomanStreet\" type=\"Node2D\"]", "script = ExtResource(\"1_script\")", ""]
	for layer, cells in (("Ground", ground_cells), ("Walls", wall_cells)):
		n += [f"[node name=\"{layer}\" type=\"TileMapLayer\" parent=\".\"]",
			f"tile_map_data = PackedByteArray(\"{tile_data(cells)}\")",
			"tile_set = ExtResource(\"2_tiles\")", ""]
	n += ["[node name=\"Entities\" type=\"Node2D\" parent=\".\"]", "y_sort_enabled = true", ""]
	used = {}
	for name, x, y in PLACEMENTS:
		frames, feet, body, fps = PROP_CACHE[name]
		used[name] = used.get(name, 0) + 1
		node = pascal(name) + (str(used[name]) if used[name] > 1 else "")
		path = f"Entities/{node}"
		if body:
			n += [f"[node name=\"{node}\" type=\"StaticBody2D\" parent=\"Entities\"]",
				f"position = Vector2({x}, {y})", "collision_mask = 0", ""]
			n += [f"[node name=\"Body\" type=\"CollisionShape2D\" parent=\"{path}\"]",
				f"position = Vector2(0, {-body[1] / 2 + 1})",
				f"shape = SubResource(\"{shape_id[body]}\")", ""]
			parent = path
		else:
			parent = "Entities"
		sprite_name = "Sprite" if body else node
		sprite_type = "AnimatedSprite2D" if fps else "Sprite2D"
		n.append(f"[node name=\"{sprite_name}\" type=\"{sprite_type}\" parent=\"{parent}\"]")
		if not body:
			n.append(f"position = Vector2({x}, {y})")
		if fps:
			n += [f"sprite_frames = SubResource(\"{frames_id[name]}\")", "autoplay = \"default\""]
		else:
			n.append(f"texture = ExtResource(\"{tex_id[name]}\")")
		n += ["centered = false", f"offset = Vector2({-feet[0]}, {-feet[1]})", ""]
	n += ["[node name=\"Overhead\" type=\"TileMapLayer\" parent=\".\"]",
		f"tile_map_data = PackedByteArray(\"{tile_data(over_cells)}\")",
		"tile_set = ExtResource(\"2_tiles\")", ""]
	n += ["[node name=\"SpawnPoint\" type=\"Marker2D\" parent=\".\"]",
		f"position = Vector2({SPAWN[0]}, {SPAWN[1]})", ""]
	n += ["[node name=\"Spots\" type=\"Node2D\" parent=\".\"]", ""]
	for spot, (x, y) in SPOTS.items():
		n += [f"[node name=\"{spot}\" type=\"Marker2D\" parent=\"Spots\"]",
			f"position = Vector2({x}, {y})", ""]
	n += ["[node name=\"Bounds\" type=\"StaticBody2D\" parent=\".\"]", "collision_mask = 0", ""]
	for bname, (bx, by, shp) in {
			"North": (MAP_W / 2, -16, "h"), "South": (MAP_W / 2, MAP_H + 16, "h"),
			"West": (-16, MAP_H / 2, "v"), "East": (MAP_W + 16, MAP_H / 2, "v")}.items():
		n += [f"[node name=\"{bname}\" type=\"CollisionShape2D\" parent=\"Bounds\"]",
			f"position = Vector2({bx}, {by})", f"shape = SubResource(\"Shape_bound_{shp}\")", ""]
	text = ["[gd_scene format=3]", ""] + ext + [""] + subs + n
	with open(os.path.join(ROOT, "scenes/maps/roman_street.tscn"), "w") as f:
		f.write("\n".join(text))


def main() -> None:
	make_props()
	g, w, o = paint()
	for img, label in ((g, "ground"), (w, "walls"), (o, "overhead")):
		check_palette(img, label)
	atlas = Atlas()
	wall_cells = slice_layer(w, atlas, True)
	opaque = {(tx, ty) for tx, ty, _ in wall_cells
		if w.crop((tx * TS, ty * TS, tx * TS + TS, ty * TS + TS)).getextrema()[3][0] == 255}
	ground_cells = slice_layer(g, atlas, False, lambda tx, ty: (tx, ty) in opaque)
	over_cells = slice_layer(o, atlas, False)
	write_tileset(atlas)
	write_scene(ground_cells, wall_cells, over_cells)
	preview = g.copy(); preview.alpha_composite(w)
	for name, x, y in sorted(PLACEMENTS, key=lambda p: p[2]):
		frames, feet, body, fps = PROP_CACHE[name]
		preview.alpha_composite(frames[0], (x - feet[0], y - feet[1]))
	preview.alpha_composite(o)
	preview.save(os.path.join(ROOT, "tools/onion_street/preview.png"))
	print("done")


if __name__ == "__main__":
	main()
