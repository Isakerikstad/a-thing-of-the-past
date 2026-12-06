"""Painted portraits, 960x1080, chest up, for TALK cutaways.

Each NPC is a flat drawing with three moods (neutral, amused, alarmed),
painted by brush.paint(). Only the face changes between moods, and the
same seed is used, so the moods match.
"""
from PIL import Image, ImageDraw

from brush import paint, shade, glow

W, H = 960, 1080
HEAD = (480, 410)          # centre of the face
OUTLINE = (40, 28, 30)

PEOPLE = {
	"crispus": {
		"skin": (206, 150, 108), "skin_dark": (160, 104, 72),
		"hair": None, "beard": (92, 58, 40), "beard_style": "curly",
		"brows": (82, 52, 38), "tunic": (150, 104, 44), "tunic_dark": (112, 76, 32),
		"head_w": 330, "head_h": 350, "body_w": 820, "prop": "lamp", "seed": 31,
	},
	"asellina": {
		"skin": (178, 118, 80), "skin_dark": (134, 84, 56),
		"hair": (52, 34, 40), "hair_style": "big", "beard": None,
		"brows": (46, 30, 34), "tunic": (150, 66, 48), "tunic_dark": (110, 46, 36),
		"apron": (206, 190, 156), "head_w": 300, "head_h": 345, "body_w": 760,
		"prop": "cup", "lips": (150, 70, 66), "earrings": True, "seed": 47,
	},
	"scaurus": {
		"skin": (214, 164, 124), "skin_dark": (168, 118, 86),
		"hair": (150, 150, 150), "hair_style": "short", "beard": None,
		"brows": (120, 120, 120), "tunic": (226, 218, 196), "tunic_dark": (176, 166, 144),
		"toga": True, "head_w": 300, "head_h": 370, "body_w": 740,
		"prop": "tablet", "seed": 59,
	},
	"hermeros": {
		"skin": (118, 76, 52), "skin_dark": (84, 52, 36),
		"hair": (28, 22, 24), "hair_style": "short", "beard": (30, 24, 26), "beard_style": "trim",
		"brows": (26, 20, 22), "tunic": (176, 40, 36), "tunic_dark": (120, 26, 28),
		"head_w": 290, "head_h": 380, "body_w": 720, "prop": "rings", "seed": 73,
	},
}


def _ellipse(d, cx, cy, rx, ry, fill, outline=None, width=0):
	d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=fill, outline=outline, width=width)


def _body(d, p):
	cx, cy = HEAD
	bw = p["body_w"] // 2
	top = cy + p["head_h"] // 2 + 40
	d.polygon([(cx - bw, H), (cx - bw + 60, top + 70), (cx - 120, top), (cx + 120, top),
		(cx + bw - 60, top + 70), (cx + bw, H)], fill=p["tunic"])
	for i in range(5):
		x = cx - bw + 120 + i * (2 * bw - 240) / 4
		d.line([(x, top + 140), (x + (i - 2) * 30, H)], fill=p["tunic_dark"], width=14)
	# neck
	d.rectangle([cx - 70, cy + 120, cx + 70, top + 30], fill=p["skin_dark"])
	d.chord([cx - 110, top - 40, cx + 110, top + 60], 0, 180, fill=p["tunic_dark"])
	if p.get("toga"):
		d.polygon([(cx - bw + 40, top + 120), (cx - 60, top + 10), (cx + 40, top + 40),
			(cx + bw - 20, H), (cx + 120, H)], fill=(236, 230, 214))
		for i in range(4):
			d.line([(cx - 200 + i * 70, top + 80 + i * 30), (cx + 160 + i * 60, H)], fill=(196, 188, 168), width=10)
	if p.get("apron"):
		d.rectangle([cx - 230, top + 160, cx + 230, H], fill=p["apron"])
		d.line([(cx - 230, top + 160), (cx - 120, top + 20)], fill=p["apron"], width=26)
		d.line([(cx + 230, top + 160), (cx + 120, top + 20)], fill=p["apron"], width=26)


def _hair_back(d, p):
	cx, cy = HEAD
	hw, hh = p["head_w"] // 2, p["head_h"] // 2
	if p.get("hair_style") == "big":
		_ellipse(d, cx, cy - hh + 10, hw + 120, hh - 10, p["hair"])
		_ellipse(d, cx, cy - hh - 90, hw - 10, 110, p["hair"])
		for i in range(7):
			_ellipse(d, cx - 200 + i * 66, cy - hh - 20 + (i % 2) * 30, 70, 64, p["hair"])


def _head(d, p):
	cx, cy = HEAD
	hw, hh = p["head_w"] // 2, p["head_h"] // 2
	_ellipse(d, cx - hw + 4, cy + 10, 34, 56, p["skin_dark"])   # ears
	_ellipse(d, cx + hw - 4, cy + 10, 34, 56, p["skin_dark"])
	_ellipse(d, cx, cy, hw, hh, p["skin"])
	style = p.get("hair_style")
	if style == "short":
		d.chord([cx - hw - 6, cy - hh - 16, cx + hw + 6, cy + hh // 3], 180, 360, fill=p["hair"])
		d.rectangle([cx - hw - 6, cy - hh // 3, cx - hw + 26, cy + 10], fill=p["hair"])
		d.rectangle([cx + hw - 26, cy - hh // 3, cx + hw + 6, cy + 10], fill=p["hair"])
	elif style == "big":
		d.chord([cx - hw - 20, cy - hh - 30, cx + hw + 20, cy + hh // 2], 180, 360, fill=p["hair"])
	elif p["hair"] is None:
		# bald: a shine and a fringe of beard-coloured hair over the ears
		_ellipse(d, cx - 60, cy - hh + 70, 70, 34, (232, 186, 146))
		d.rectangle([cx - hw - 4, cy - 40, cx - hw + 30, cy + 40], fill=p["beard"])
		d.rectangle([cx + hw - 30, cy - 40, cx + hw + 4, cy + 40], fill=p["beard"])
	if p.get("earrings"):
		_ellipse(d, cx - hw + 4, cy + 80, 14, 22, (226, 186, 80))
		_ellipse(d, cx + hw - 4, cy + 80, 14, 22, (226, 186, 80))


def _beard(d, p, mood):
	if not p.get("beard"):
		return
	cx, cy = HEAD
	hw, hh = p["head_w"] // 2, p["head_h"] // 2
	if p.get("beard_style") == "curly":
		for i in range(9):
			for j in range(3):
				x = cx - hw + 30 + i * (2 * hw - 60) / 8
				y = cy + 92 + j * 50 + abs(i - 4) * -6
				if j == 2 and (i < 2 or i > 6):
					continue
				_ellipse(d, x, y + 30, 44, 40, p["beard"])
		_ellipse(d, cx, cy + hh - 10, hw - 50, 70, p["beard"])
	else:
		d.chord([cx - hw + 20, cy + 20, cx + hw - 20, cy + hh + 30], 0, 180, fill=p["beard"])
	# mouth hole in the beard
	mouth_open = 34 if mood == "alarmed" else 18
	_ellipse(d, cx, cy + 112, 70, mouth_open, p["skin_dark"])


def _face(d, p, mood):
	cx, cy = HEAD
	eye_y = cy - 10
	for side in (-1, 1):
		ex = cx + side * 72
		if mood == "amused":
			d.arc([ex - 38, eye_y - 18, ex + 38, eye_y + 26], 200, 340, fill=OUTLINE, width=10)
		else:
			wide = 1.35 if mood == "alarmed" else 1.0
			_ellipse(d, ex, eye_y, 38 * wide, 20 * wide, (236, 228, 214))
			pupil = 9 if mood == "alarmed" else 15
			_ellipse(d, ex + 3, eye_y + 2, pupil, pupil, (50, 36, 30))
			d.line([(ex - 40 * wide, eye_y - 16 * wide), (ex + 40 * wide, eye_y - 16 * wide)], fill=p["skin_dark"], width=8)
		lift = {"neutral": 0, "amused": 22 if side == 1 else 0, "alarmed": 34}[mood]
		tilt = -8 * side if mood != "alarmed" else 6 * side
		d.line([(ex - 46, eye_y - 50 - lift + tilt), (ex + 46, eye_y - 50 - lift - tilt)], fill=p["brows"], width=18)
	# nose
	d.polygon([(cx - 6, cy - 4), (cx - 34, cy + 66), (cx + 20, cy + 70)], fill=p["skin_dark"])
	_ellipse(d, cx - 30, cy - 70, 60, 30, tuple(min(255, c + 14) for c in p["skin"]))
	_mouth(d, p, mood)


def _mouth(d, p, mood):
	cx, cy = HEAD
	my = cy + 112
	lips = p.get("lips", (120, 60, 56))
	if mood == "alarmed":
		_ellipse(d, cx, my, 30, 34, (58, 30, 32))
	elif mood == "amused":
		d.arc([cx - 70, my - 40, cx + 50, my + 24], 20, 150, fill=lips, width=12)
	else:
		d.line([(cx - 44, my), (cx + 40, my - 4)], fill=lips, width=12)


def _prop(d, p):
	kind = p.get("prop")
	if kind == "lamp":
		# a clay oil lamp held up in a fist: a gladiator with two left feet on top
		_ellipse(d, 250, 930, 90, 70, p["skin"])
		_ellipse(d, 250, 860, 150, 62, (176, 104, 62))
		d.polygon([(370, 840), (450, 830), (440, 880), (370, 890)], fill=(176, 104, 62))
		_ellipse(d, 446, 852, 16, 12, (60, 40, 30))
		_ellipse(d, 250, 840, 70, 26, (140, 80, 46))
		d.line([(232, 836), (262, 820), (250, 852), (236, 852)], fill=(80, 48, 30), width=8)
	elif kind == "cup":
		d.polygon([(640, 880), (780, 880), (760, 1000), (660, 1000)], fill=(160, 90, 60))
		_ellipse(d, 710, 880, 70, 18, (100, 40, 50))
		_ellipse(d, 720, 1010, 100, 60, p["skin"])
	elif kind == "tablet":
		d.polygon([(180, 820), (420, 800), (440, 1010), (200, 1030)], fill=(120, 80, 48))
		d.polygon([(200, 836), (404, 818), (420, 990), (218, 1008)], fill=(70, 56, 40))
		for i in range(4):
			d.line([(220, 860 + i * 34), (390, 846 + i * 34)], fill=(150, 130, 100), width=4)
		_ellipse(d, 410, 1000, 80, 56, p["skin"])
	elif kind == "rings":
		# a hand raised to show the rings, one on every finger
		d.rectangle([600, 940, 790, H], fill=p["tunic_dark"])
		d.rounded_rectangle([596, 770, 790, 960], 60, fill=p["skin"], outline=p["skin_dark"], width=8)
		gems = [(200, 40, 50), (60, 140, 90), (70, 90, 190), (230, 190, 70)]
		for i in range(4):
			x = 600 + i * 48
			top = 650 + abs(i - 1.5) * 24
			d.rounded_rectangle([x, top, x + 42, 810], 20, fill=p["skin"], outline=p["skin_dark"], width=6)
			d.rectangle([x - 2, 730, x + 44, 752], fill=(226, 186, 80))
			_ellipse(d, x + 21, 741, 13, 13, gems[i])
		d.rounded_rectangle([560, 820, 640, 900], 30, fill=p["skin"], outline=p["skin_dark"], width=6)


def flat_portrait(name: str, mood: str) -> Image.Image:
	p = PEOPLE[name]
	img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)
	_hair_back(d, p)
	_body(d, p)
	_head(d, p)
	_beard(d, p, mood)
	_face(d, p, mood)
	_prop(d, p)
	shade(img, amount=0.4)
	glow(img, (HEAD[0] - 120, HEAD[1] - 120), 360, (255, 226, 180), 0.18)
	return img


def build(out_dir: str) -> None:
	for name, p in PEOPLE.items():
		for mood in ("neutral", "amused", "alarmed"):
			art = paint(flat_portrait(name, mood), p["seed"], brushes=(22, 11, 6), detail=0.3, jitter=16)
			art.save(f"{out_dir}/{name}_{mood}.png", optimize=True)
			print("portrait", name, mood)
