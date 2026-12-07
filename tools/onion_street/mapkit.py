"""Turn painted layers into Godot files. Shared by every map we paint.

A map is a dict (a "spec") with:
  name        file stem: assets/tilesets/<name>.png/.tres, scenes/maps/<name>.tscn
  scene       scene file stem, if it differs from name
  node        root node name, e.g. "Argiletum"
  script      res:// path of the map script (and "script_uid" if it has one)
  size        (w_tiles, h_tiles)
  collides    function (tx, ty) -> True where Walls tiles block
  placements  [(prop name, feet x, feet y)]
  spots       {"Name": (x, y)}   feet positions for people and arrivals
  spawn       (x, y)
  exits       [(node name, (x, y, w, h), target map id, target spot, (dx, dy))]
              the player must be walking that way to go through. An optional
              sixth entry is a story flag: the door stays locked without it
  people      [(node name, "npc" or "walker", npc id, texture name, x, y)]
              an optional seventh entry is a story flag: without it the
              person is not there
  preview     path for a picture of the whole map
"""
import base64
import os
import random
import struct

from PIL import Image

from pixels import Canvas, PALETTE, CLEAR
import props

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
TS = 16
ATLAS_COLS = 32
EXIT_SCENE = "res://scenes/maps/map_exit.tscn"
NPC_SCENE = "res://scenes/npc/npc.tscn"
WALKER_SCENE = "res://scenes/npc/walker.tscn"

PROP_CACHE = {}


def make_props() -> None:
	"""Paint every prop once and save its sprite sheet."""
	if PROP_CACHE:
		return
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


def prop_shadows(c: Canvas, placements: list) -> None:
	for name, x, y in placements:
		frames, feet, body, fps = PROP_CACHE[name]
		props.ground_shadow(c, name, x, y, body[0] if body else frames[0].width // 2)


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
		self.tiles = []        # (image, collide)
		self.index = {}

	def add(self, tile: Image.Image, collide: bool) -> tuple:
		key = (tile.tobytes(), collide)
		if key not in self.index:
			self.index[key] = len(self.tiles)
			self.tiles.append((tile, collide))
		i = self.index[key]
		return (i % ATLAS_COLS, i // ATLAS_COLS)


def slice_layer(img: Image.Image, atlas: Atlas, collides, skip=None) -> list:
	"""Cut a layer into 16 px tiles. collides is None for layers without walls."""
	cells = []
	for ty in range(img.height // TS):
		for tx in range(img.width // TS):
			tile = img.crop((tx * TS, ty * TS, tx * TS + TS, ty * TS + TS))
			if tile.getbbox() is None:
				continue
			if skip and skip(tx, ty):
				continue
			coll = bool(collides and collides(tx, ty))
			cells.append((tx, ty, atlas.add(tile, coll)))
	return cells


def tile_data(cells: list) -> str:
	out = bytearray(struct.pack("<H", 0))
	for tx, ty, (ax, ay) in cells:
		out += struct.pack("<hhHHHH", tx, ty, 0, ax, ay, 0)
	return base64.b64encode(bytes(out)).decode()


def write_tileset(atlas: Atlas, name: str) -> None:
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
	sheet.save(os.path.join(ROOT, f"assets/tilesets/{name}.png"))
	text = ["[gd_resource type=\"TileSet\" format=3]", "",
		f"[ext_resource type=\"Texture2D\" path=\"res://assets/tilesets/{name}.png\" id=\"1_tex\"]", "",
		f"[sub_resource type=\"TileSetAtlasSource\" id=\"TileSetAtlasSource_{name.split('_')[0]}\"]",
		"texture = ExtResource(\"1_tex\")"] + lines + ["", "[resource]",
		"physics_layer_0/collision_layer = 1",
		"physics_layer_0/collision_mask = 0",
		f"sources/0 = SubResource(\"TileSetAtlasSource_{name.split('_')[0]}\")", ""]
	with open(os.path.join(ROOT, f"assets/tilesets/{name}.tres"), "w") as f:
		f.write("\n".join(text))
	print(f"{name}: {n} unique tiles, atlas {sheet.size}")


def pascal(name: str) -> str:
	return "".join(p.capitalize() for p in name.split("_"))


def _ext_resources(spec: dict) -> tuple:
	uid = f" uid=\"{spec['script_uid']}\"" if spec.get("script_uid") else ""
	ext = [f"[ext_resource type=\"Script\"{uid} path=\"{spec['script']}\" id=\"1_script\"]",
		f"[ext_resource type=\"TileSet\" path=\"res://assets/tilesets/{spec['name']}.tres\" id=\"2_tiles\"]"]
	ids = {}
	for i, name in enumerate(sorted({p[0] for p in spec["placements"]})):
		ids[name] = f"{i + 3}_{name}"
		ext.append(f"[ext_resource type=\"Texture2D\" path=\"res://assets/sprites/props/{name}.png\" id=\"{ids[name]}\"]")
	extra = []
	if spec.get("exits"):
		extra.append(("exit", "PackedScene", EXIT_SCENE))
	kinds = {p[1] for p in spec.get("people", [])}
	if "npc" in kinds:
		extra.append(("npc", "PackedScene", NPC_SCENE))
	if "walker" in kinds:
		extra.append(("walker", "PackedScene", WALKER_SCENE))
	for tex in sorted({p[3] for p in spec.get("people", [])}):
		extra.append((f"tex_{tex}", "Texture2D", f"res://assets/sprites/npc/{tex}.png"))
	start = len(ids) + 3
	for i, (key, kind, path) in enumerate(extra):
		ids[key] = f"{start + i}_{key}"
		ext.append(f"[ext_resource type=\"{kind}\" path=\"{path}\" id=\"{ids[key]}\"]")
	return ext, ids


def _sub_resources(spec: dict, ids: dict) -> tuple:
	subs = []; shape_id = {}; frames_id = {}
	for name, _, _ in spec["placements"]:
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
					f"atlas = ExtResource(\"{ids[name]}\")",
					f"region = Rect2({i * fw}, 0, {fw}, {fh})", ""]
				refs.append(f"{{\"duration\": 1.0, \"texture\": SubResource(\"{aid}\")}}")
			frames_id[name] = f"Frames_{name}"
			subs += [f"[sub_resource type=\"SpriteFrames\" id=\"{frames_id[name]}\"]",
				"animations = [{\"frames\": [" + ", ".join(refs) + f"], \"loop\": true, \"name\": &\"default\", \"speed\": {fps}.0}}]", ""]
	map_w, map_h = spec["size"][0] * TS, spec["size"][1] * TS
	subs += ["[sub_resource type=\"RectangleShape2D\" id=\"Shape_bound_h\"]",
		f"size = Vector2({map_w + 64}, 32)", "",
		"[sub_resource type=\"RectangleShape2D\" id=\"Shape_bound_v\"]",
		f"size = Vector2(32, {map_h + 64})", ""]
	return subs, shape_id, frames_id


def _prop_nodes(spec: dict, ids: dict, shape_id: dict, frames_id: dict) -> list:
	n = []
	used = {}
	for name, x, y in spec["placements"]:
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
			n.append(f"texture = ExtResource(\"{ids[name]}\")")
		n += ["centered = false", f"offset = Vector2({-feet[0]}, {-feet[1]})", ""]
	return n


def _people_nodes(spec: dict, ids: dict) -> list:
	n = []
	for node, kind, npc_id, tex, x, y, *flag in spec.get("people", []):
		n += [f"[node name=\"{node}\" parent=\"Entities\" instance=ExtResource(\"{ids[kind]}\")]",
			f"position = Vector2({x}, {y})"]
		if kind == "npc":
			n.append(f"npc_id = \"{npc_id}\"")
		if flag:
			n.append(f"needs_flag = \"{flag[0]}\"")
		n += [f"texture = ExtResource(\"{ids['tex_' + tex]}\")", ""]
	return n


def _marker_nodes(spec: dict, ids: dict) -> list:
	n = ["[node name=\"SpawnPoint\" type=\"Marker2D\" parent=\".\"]",
		f"position = Vector2({spec['spawn'][0]}, {spec['spawn'][1]})", ""]
	n += ["[node name=\"Spots\" type=\"Node2D\" parent=\".\"]", ""]
	for spot, (x, y) in spec["spots"].items():
		n += [f"[node name=\"{spot}\" type=\"Marker2D\" parent=\"Spots\"]",
			f"position = Vector2({x}, {y})", ""]
	if spec.get("exits"):
		n += ["[node name=\"Exits\" type=\"Node2D\" parent=\".\"]", ""]
		for node, (x, y, w, h), target, target_spot, (dx, dy), *flag in spec["exits"]:
			n += [f"[node name=\"{node}\" parent=\"Exits\" instance=ExtResource(\"{ids['exit']}\")]",
				f"position = Vector2({x + w / 2}, {y + h / 2})",
				f"size = Vector2({w}, {h})", f"direction = Vector2({dx}, {dy})",
				f"target_map = \"{target}\"", f"target_spot = \"{target_spot}\""]
			n += [f"needs_flag = \"{flag[0]}\"", ""] if flag else [""]
	return n


def _bounds_nodes(spec: dict) -> list:
	map_w, map_h = spec["size"][0] * TS, spec["size"][1] * TS
	n = ["[node name=\"Bounds\" type=\"StaticBody2D\" parent=\".\"]", "collision_mask = 0", ""]
	for bname, (bx, by, shp) in {
			"North": (map_w / 2, -16, "h"), "South": (map_w / 2, map_h + 16, "h"),
			"West": (-16, map_h / 2, "v"), "East": (map_w + 16, map_h / 2, "v")}.items():
		n += [f"[node name=\"{bname}\" type=\"CollisionShape2D\" parent=\"Bounds\"]",
			f"position = Vector2({bx}, {by})", f"shape = SubResource(\"Shape_bound_{shp}\")", ""]
	return n


def write_scene(spec: dict, ground_cells, wall_cells, over_cells) -> None:
	ext, ids = _ext_resources(spec)
	subs, shape_id, frames_id = _sub_resources(spec, ids)
	n = [f"[node name=\"{spec['node']}\" type=\"Node2D\"]", "script = ExtResource(\"1_script\")", ""]
	for layer, cells in (("Ground", ground_cells), ("Walls", wall_cells)):
		n += [f"[node name=\"{layer}\" type=\"TileMapLayer\" parent=\".\"]",
			f"tile_map_data = PackedByteArray(\"{tile_data(cells)}\")",
			"tile_set = ExtResource(\"2_tiles\")", ""]
	n += ["[node name=\"Entities\" type=\"Node2D\" parent=\".\"]", "y_sort_enabled = true", ""]
	n += _prop_nodes(spec, ids, shape_id, frames_id)
	n += _people_nodes(spec, ids)
	n += ["[node name=\"Overhead\" type=\"TileMapLayer\" parent=\".\"]",
		f"tile_map_data = PackedByteArray(\"{tile_data(over_cells)}\")",
		"tile_set = ExtResource(\"2_tiles\")", ""]
	n += _marker_nodes(spec, ids)
	n += _bounds_nodes(spec)
	text = ["[gd_scene format=3]", ""] + ext + [""] + subs + n
	scene = spec.get("scene", spec["name"])
	with open(os.path.join(ROOT, f"scenes/maps/{scene}.tscn"), "w") as f:
		f.write("\n".join(text))


def build(spec: dict, g: Image.Image, w: Image.Image, o: Image.Image) -> None:
	"""Check the palette, slice the three layers, write tileset, scene, preview."""
	for img, label in ((g, "ground"), (w, "walls"), (o, "overhead")):
		check_palette(img, f"{spec['name']} {label}")
	atlas = Atlas()
	wall_cells = slice_layer(w, atlas, spec["collides"])
	opaque = {(tx, ty) for tx, ty, _ in wall_cells
		if w.crop((tx * TS, ty * TS, tx * TS + TS, ty * TS + TS)).getextrema()[3][0] == 255}
	ground_cells = slice_layer(g, atlas, None, lambda tx, ty: (tx, ty) in opaque)
	over_cells = slice_layer(o, atlas, None)
	write_tileset(atlas, spec["name"])
	write_scene(spec, ground_cells, wall_cells, over_cells)
	preview = g.copy(); preview.alpha_composite(w)
	for name, x, y in sorted(spec["placements"], key=lambda p: p[2]):
		frames, feet, body, fps = PROP_CACHE[name]
		preview.alpha_composite(frames[0], (x - feet[0], y - feet[1]))
	preview.alpha_composite(o)
	preview.save(os.path.join(ROOT, spec["preview"]))
