# res://scripts/cine_kit.gd
class_name CineKit
extends RefCounted
## Building blocks for 3D cinematics: simple low-poly Rome made of boxes,
## cylinders and cones. Each piece comes from one entry in a cinematic's
## "set" list (data/cinematics/*.json), e.g.
##   {"kind": "insula", "at": [0, 0, -10], "size": [8, 10, 6], "turn": 90}
## "at" is the middle of the piece's base, in metres. "turn" spins it (degrees).
## The palette shader turns all of it into pixel art afterwards.

## Named colours from the bible's palette. Pieces take a name or a "#hex".
const COLORS: Dictionary = {
	"outline": "#1E1419", "dark": "#3A2430", "brown": "#5A3A2E",
	"terracotta_dark": "#8C3F2B", "terracotta": "#B9573A", "terracotta_light": "#D98656",
	"red_dark": "#6E1F24", "red": "#A32E2B",
	"ochre_dark": "#9A6A24", "ochre": "#CF9A3B", "gold": "#EBC873",
	"plaster_dark": "#B89F7E", "plaster": "#DCC7A0", "marble": "#F4E9D0",
	"basalt_dark": "#35363E", "basalt": "#575A63", "basalt_light": "#868892",
	"olive_dark": "#3B4428", "olive": "#6B7338", "olive_light": "#A3A557",
	"blue_dark": "#1F3F56", "blue": "#3C7391", "sky": "#8FBCC4",
	"skin_dark": "#7A4A32", "skin": "#A86F48", "skin_light": "#D9A173",
	"hoodie": "#4A5560", "jeans": "#232B36",
}

static var _materials: Dictionary = {}


## Builds one piece from its data entry. Unknown kinds give an empty node.
static func build(spec: Dictionary) -> Node3D:
	var kind: String = str(spec.get("kind", ""))
	var piece: Node3D
	match kind:
		"ground": piece = ground(spec)
		"insula": piece = insula(spec)
		"temple": piece = temple(spec)
		"column": piece = column(float(spec.get("height", 6.0)), color(spec, "color", "marble"))
		"arch": piece = arch(spec)
		"arena": piece = arena(spec)
		"hill": piece = hill(spec)
		"cypress": piece = cypress(float(spec.get("height", 7.0)))
		"pine": piece = pine(float(spec.get("height", 8.0)))
		"person": piece = person(spec)
		"statue": piece = statue(spec)
		"awning": piece = awning(spec)
		"box": piece = box_piece(spec)
		"row": piece = row(spec)
		"crowd": piece = crowd(spec)
		_:
			push_error("CineKit: unknown piece kind '" + kind + "'")
			piece = Node3D.new()
	piece.position = vec3(spec.get("at", [0, 0, 0]))
	piece.rotation_degrees.y = float(spec.get("turn", 0.0))
	return piece


# ------------------------------------------------------------ pieces

static func ground(spec: Dictionary) -> Node3D:
	var size: Vector3 = vec3(spec.get("size", [200, 200]), true)
	return box(Vector3(size.x, 0.2, size.z), Vector3(0.0, -0.1, 0.0), color(spec, "color", "plaster_dark"))


## A Roman block of flats: plaster walls, dark windows, a tiled roof,
## a shop arch on the ground floor facing +z.
static func insula(spec: Dictionary) -> Node3D:
	var root: Node3D = Node3D.new()
	var size: Vector3 = vec3(spec.get("size", [8, 10, 6]))
	var wall: Color = color(spec, "color", "plaster")
	root.add_child(box(size, Vector3(0.0, size.y / 2.0, 0.0), wall))
	root.add_child(box(Vector3(size.x + 0.6, 0.5, size.z + 0.6), Vector3(0.0, size.y + 0.25, 0.0), color(spec, "roof", "terracotta")))
	var floors: int = maxi(int(size.y / 3.0) - 1, 1)
	var across: int = maxi(int(size.x / 2.5), 1)
	var window: Color = hex("dark")
	for f: int in range(floors):
		for w: int in range(across):
			var x: float = (float(w) + 0.5) / float(across) * size.x - size.x / 2.0
			var y: float = 4.2 + float(f) * 3.0
			root.add_child(box(Vector3(0.8, 1.1, 0.1), Vector3(x, y, size.z / 2.0 + 0.02), window))
	root.add_child(box(Vector3(size.x * 0.45, 2.6, 0.1), Vector3(0.0, 1.3, size.z / 2.0 + 0.02), hex("brown")))
	root.add_child(box(Vector3(size.x, 0.25, 1.0), Vector3(0.0, 3.2, size.z / 2.0 + 0.5), hex("terracotta_dark")))
	return root


## A temple facing +z: podium, steps, a row of columns, a cella and a roof.
static func temple(spec: Dictionary) -> Node3D:
	var root: Node3D = Node3D.new()
	var w: float = float(spec.get("width", 14.0))
	var d: float = float(spec.get("depth", 22.0))
	var h: float = float(spec.get("height", 10.0))
	var stone: Color = color(spec, "color", "marble")
	var podium: float = 3.0
	root.add_child(box(Vector3(w, podium, d), Vector3(0.0, podium / 2.0, 0.0), hex("plaster_dark")))
	for s: int in range(3):
		var step_h: float = podium * float(3 - s) / 3.0
		root.add_child(box(Vector3(w * 0.7, step_h, 1.0), Vector3(0.0, step_h / 2.0, d / 2.0 + 0.5 + float(s)), hex("plaster")))
	var cols: int = int(spec.get("columns", 6))
	for c: int in range(cols):
		var x: float = lerpf(-w / 2.0 + 0.9, w / 2.0 - 0.9, float(c) / float(maxi(cols - 1, 1)))
		var col: Node3D = column(h, stone)
		col.position = Vector3(x, podium, d / 2.0 - 1.2)
		root.add_child(col)
	root.add_child(box(Vector3(w - 2.4, h, d * 0.6), Vector3(0.0, podium + h / 2.0, -d * 0.15), hex("plaster")))
	root.add_child(box(Vector3(w + 0.4, 1.0, d + 0.4), Vector3(0.0, podium + h + 0.5, 0.0), stone))
	var roof: MeshInstance3D = mesh(PrismMesh.new(), color(spec, "roof", "terracotta"))
	(roof.mesh as PrismMesh).size = Vector3(w + 0.6, h * 0.3, d + 0.6)
	roof.position = Vector3(0.0, podium + h + 1.0 + h * 0.15, 0.0)
	root.add_child(roof)
	return root


static func column(height: float, stone: Color) -> Node3D:
	var root: Node3D = Node3D.new()
	var shaft: MeshInstance3D = mesh(CylinderMesh.new(), stone)
	var cyl: CylinderMesh = shaft.mesh as CylinderMesh
	cyl.height = height - 0.8
	cyl.top_radius = 0.42
	cyl.bottom_radius = 0.5
	cyl.radial_segments = 10
	shaft.position.y = 0.4 + cyl.height / 2.0
	root.add_child(shaft)
	root.add_child(box(Vector3(1.3, 0.4, 1.3), Vector3(0.0, 0.2, 0.0), stone))
	root.add_child(box(Vector3(1.3, 0.4, 1.3), Vector3(0.0, height - 0.2, 0.0), stone))
	return root


## A triumphal or street arch facing +z.
static func arch(spec: Dictionary) -> Node3D:
	var root: Node3D = Node3D.new()
	var w: float = float(spec.get("width", 10.0))
	var h: float = float(spec.get("height", 10.0))
	var stone: Color = color(spec, "color", "plaster")
	var pier: float = w * 0.3
	for side: float in [-1.0, 1.0]:
		root.add_child(box(Vector3(pier, h * 0.7, 3.0), Vector3(side * (w - pier) / 2.0, h * 0.35, 0.0), stone))
	root.add_child(box(Vector3(w, h * 0.3, 3.0), Vector3(0.0, h * 0.85, 0.0), stone))
	root.add_child(box(Vector3(w * 0.6, h * 0.1, 3.2), Vector3(0.0, h * 0.82, 0.0), hex("plaster_dark")))
	return root


## The great amphitheatre: stacked rings of arches, seen from afar.
static func arena(spec: Dictionary) -> Node3D:
	var root: Node3D = Node3D.new()
	var radius: float = float(spec.get("radius", 24.0))
	var h: float = float(spec.get("height", 20.0))
	var ring: MeshInstance3D = mesh(CylinderMesh.new(), color(spec, "color", "plaster"))
	var cyl: CylinderMesh = ring.mesh as CylinderMesh
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = h
	cyl.radial_segments = 32
	ring.position.y = h / 2.0
	root.add_child(ring)
	var arches: int = 28
	for level: int in range(3):
		for i: int in range(arches):
			var a: float = TAU * float(i) / float(arches)
			var hole: MeshInstance3D = box(Vector3(1.4, h * 0.18, 0.4), Vector3(sin(a) * radius, h * (0.17 + float(level) * 0.27), cos(a) * radius), hex("brown"))
			hole.rotation.y = a
			root.add_child(hole)
	var inner: MeshInstance3D = mesh(CylinderMesh.new(), hex("ochre_dark"))
	var inner_cyl: CylinderMesh = inner.mesh as CylinderMesh
	inner_cyl.top_radius = radius * 0.8
	inner_cyl.bottom_radius = radius * 0.8
	inner_cyl.height = 0.4
	inner.position.y = h + 0.05
	root.add_child(inner)
	return root


static func hill(spec: Dictionary) -> Node3D:
	var size: Vector3 = vec3(spec.get("size", [60, 14, 40]))
	var blob: MeshInstance3D = mesh(SphereMesh.new(), color(spec, "color", "olive"))
	var sphere: SphereMesh = blob.mesh as SphereMesh
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 16
	sphere.rings = 8
	blob.scale = Vector3(size.x, size.y * 2.0, size.z)
	var root: Node3D = Node3D.new()
	root.add_child(blob)
	return root


static func cypress(height: float) -> Node3D:
	var root: Node3D = Node3D.new()
	var cone: MeshInstance3D = mesh(CylinderMesh.new(), hex("olive_dark"))
	var cyl: CylinderMesh = cone.mesh as CylinderMesh
	cyl.top_radius = 0.0
	cyl.bottom_radius = height * 0.14
	cyl.height = height
	cyl.radial_segments = 8
	cone.position.y = height / 2.0 + 0.4
	root.add_child(cone)
	return root


## An umbrella pine: a thin trunk and a flat green cap.
static func pine(height: float) -> Node3D:
	var root: Node3D = Node3D.new()
	root.add_child(box(Vector3(0.4, height, 0.4), Vector3(0.0, height / 2.0, 0.0), hex("brown")))
	var cap: MeshInstance3D = mesh(SphereMesh.new(), hex("olive"))
	var sphere: SphereMesh = cap.mesh as SphereMesh
	sphere.radius = height * 0.4
	sphere.height = height * 0.25
	sphere.radial_segments = 12
	sphere.rings = 6
	cap.position.y = height
	root.add_child(cap)
	return root


## A person about 1.75 m tall. "body" is the tunic or toga colour, "legs"
## shows trousers (the player's jeans), "hair" can be "none" for bald.
static func person(spec: Dictionary) -> Node3D:
	var root: Node3D = Node3D.new()
	var s: float = float(spec.get("scale", 1.0))
	var body: Color = color(spec, "body", "plaster")
	var legs: Color = color(spec, "legs", "skin")
	root.add_child(box(Vector3(0.16, 0.8, 0.16) * s, Vector3(-0.12, 0.4, 0.0) * s, legs))
	root.add_child(box(Vector3(0.16, 0.8, 0.16) * s, Vector3(0.12, 0.4, 0.0) * s, legs))
	var torso: MeshInstance3D = mesh(CylinderMesh.new(), body)
	var cyl: CylinderMesh = torso.mesh as CylinderMesh
	cyl.top_radius = 0.2 * s
	cyl.bottom_radius = (0.3 if spec.get("legs", "") == "" else 0.24) * s
	cyl.height = 0.75 * s
	cyl.radial_segments = 8
	torso.position.y = 1.15 * s
	torso.name = "Torso"
	root.add_child(torso)
	var head: MeshInstance3D = mesh(SphereMesh.new(), color(spec, "skin", "skin"))
	var ball: SphereMesh = head.mesh as SphereMesh
	ball.radius = 0.17 * s
	ball.height = 0.36 * s
	ball.radial_segments = 8
	ball.rings = 4
	head.position.y = 1.68 * s
	root.add_child(head)
	if str(spec.get("hair", "")) != "none":
		root.add_child(box(Vector3(0.3, 0.12, 0.3) * s, Vector3(0.0, 1.82, -0.02) * s, color(spec, "hair", "dark")))
	return root


static func statue(spec: Dictionary) -> Node3D:
	var root: Node3D = Node3D.new()
	root.add_child(box(Vector3(1.6, 2.0, 1.6), Vector3(0.0, 1.0, 0.0), hex("plaster")))
	var figure: Node3D = person({"body": "gold", "legs": "gold", "skin": "gold", "hair": "gold", "scale": 1.6})
	figure.position.y = 2.0
	root.add_child(figure)
	return root


static func awning(spec: Dictionary) -> Node3D:
	var root: Node3D = Node3D.new()
	var cloth: MeshInstance3D = box(vec3(spec.get("size", [4, 0.1, 2])), Vector3.ZERO, color(spec, "color", "red"))
	cloth.rotation_degrees.x = 15.0
	root.add_child(cloth)
	return root


static func box_piece(spec: Dictionary) -> Node3D:
	var size: Vector3 = vec3(spec.get("size", [1, 1, 1]))
	var root: Node3D = Node3D.new()
	root.add_child(box(size, Vector3(0.0, size.y / 2.0, 0.0), color(spec, "color", "plaster")))
	return root


## The same piece again and again: "piece", "count", "step" [x, y, z].
## "vary" > 0 changes heights a little so a street isn't a wall of clones.
static func row(spec: Dictionary) -> Node3D:
	var root: Node3D = Node3D.new()
	var step: Vector3 = vec3(spec.get("step", [8, 0, 0]))
	var base: Dictionary = spec.get("piece", {})
	var colors_list: Array = spec.get("colors", [])
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(spec.get("seed", 1))
	for i: int in range(int(spec.get("count", 1))):
		var one: Dictionary = base.duplicate(true)
		one["at"] = [step.x * i, step.y * i, step.z * i]
		if one.has("size") and float(spec.get("vary", 0.0)) > 0.0:
			var size: Array = one["size"]
			size[1] = float(size[1]) + rng.randf_range(-1.0, 1.0) * float(spec["vary"])
		if not colors_list.is_empty():
			one["color"] = colors_list[i % colors_list.size()]
		root.add_child(build(one))
	return root


## Random people in a rectangle: "size" [w, d], "count", "seed".
static func crowd(spec: Dictionary) -> Node3D:
	var root: Node3D = Node3D.new()
	var size: Vector3 = vec3(spec.get("size", [10, 10]), true)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(spec.get("seed", 7))
	var tunics: Array = spec.get("colors", ["plaster", "terracotta", "ochre", "olive", "blue", "red", "marble"])
	for i: int in range(int(spec.get("count", 20))):
		var one: Node3D = person({"body": tunics[rng.randi() % tunics.size()], "skin": ["skin", "skin_light", "skin_dark"][rng.randi() % 3], "hair": ["dark", "brown", "none", "outline"][rng.randi() % 4]})
		one.position = Vector3(rng.randf_range(-0.5, 0.5) * size.x, 0.0, rng.randf_range(-0.5, 0.5) * size.z)
		one.rotation.y = rng.randf() * TAU
		root.add_child(one)
	return root


# ------------------------------------------------------------ helpers

static func box(size: Vector3, pos: Vector3, tint: Color) -> MeshInstance3D:
	var cube: MeshInstance3D = mesh(BoxMesh.new(), tint)
	(cube.mesh as BoxMesh).size = size
	cube.position = pos
	return cube


static func mesh(shape: PrimitiveMesh, tint: Color) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	shape.material = material(tint)
	node.mesh = shape
	return node


## One matte material per colour, shared.
static func material(tint: Color) -> StandardMaterial3D:
	var key: String = tint.to_html(false)
	if not _materials.has(key):
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = tint
		mat.roughness = 1.0
		_materials[key] = mat
	return _materials[key]


## A colour from the spec (palette name or "#hex"), or the fallback name.
static func color(spec: Dictionary, key: String, fallback: String) -> Color:
	return hex(str(spec.get(key, fallback)))


static func hex(name: String) -> Color:
	if name.begins_with("#"):
		return Color(name)
	if COLORS.has(name):
		return Color(str(COLORS[name]))
	push_error("CineKit: unknown colour '" + name + "'")
	return Color(str(COLORS["plaster"]))


## [x, y, z] as a Vector3. flat: [w, d] means x and z.
static func vec3(value: Variant, flat: bool = false) -> Vector3:
	var list: Array = value if value is Array else []
	if flat and list.size() == 2:
		return Vector3(float(list[0]), 0.0, float(list[1]))
	if list.size() < 3:
		return Vector3.ZERO
	return Vector3(float(list[0]), float(list[1]), float(list[2]))
