"""Turns a flat drawing into a painting made of brush strokes.

Draw shapes flat with Pillow, then call paint(). Strokes follow the edges,
big brushes first, small ones last, then a little of the sharp drawing is
laid back on top so faces stay readable. Seeded, so reruns match.
"""
import math
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter


def _edge_angles(rgb: np.ndarray) -> np.ndarray:
	lum = rgb[..., 0] * 0.3 + rgb[..., 1] * 0.59 + rgb[..., 2] * 0.11
	gy, gx = np.gradient(lum)
	# Strokes run along edges, so turn the gradient a quarter.
	return np.arctan2(gy, gx) + math.pi / 2.0


def paint(flat: Image.Image, seed: int, brushes=(28, 14, 7), detail: float = 0.35,
		jitter: int = 10) -> Image.Image:
	"""flat: RGB or RGBA drawing. Returns the painted image, same mode and size."""
	rng = random.Random(seed)
	has_alpha = flat.mode == "RGBA"
	src = flat.convert("RGBA")
	w, h = src.size
	arr = np.asarray(src).astype(np.float32)
	rgb = arr[..., :3]
	alpha = arr[..., 3]
	angles = _edge_angles(np.asarray(src.convert("RGB").filter(ImageFilter.GaussianBlur(6))).astype(np.float32))
	canvas = src.filter(ImageFilter.GaussianBlur(brushes[0] // 2)) if not has_alpha else Image.new("RGBA", (w, h), (0, 0, 0, 0))
	draw = ImageDraw.Draw(canvas, "RGBA")
	for size in brushes:
		step = max(3, int(size * 0.7))
		points = [(x, y) for y in range(0, h, step) for x in range(0, w, step)]
		rng.shuffle(points)
		for x0, y0 in points:
			x = min(w - 1, max(0, x0 + rng.randint(-step // 2, step // 2)))
			y = min(h - 1, max(0, y0 + rng.randint(-step // 2, step // 2)))
			a = alpha[y, x]
			if a < 128:
				continue
			r, g, b = rgb[y, x]
			j = rng.randint(-jitter, jitter)
			color = (int(min(255, max(0, r + j + rng.randint(-3, 3)))),
				int(min(255, max(0, g + j + rng.randint(-3, 3)))),
				int(min(255, max(0, b + j + rng.randint(-3, 3)))), 235)
			ang = angles[y, x] + rng.uniform(-0.35, 0.35)
			length = size * rng.uniform(1.2, 2.4)
			dx, dy = math.cos(ang) * length / 2, math.sin(ang) * length / 2
			draw.line([(x - dx, y - dy), (x + dx, y + dy)], fill=color, width=max(2, int(size * rng.uniform(0.6, 1.0))))
	if detail > 0:
		sharp = src.copy()
		sharp.putalpha(Image.fromarray((alpha * detail).astype(np.uint8)))
		canvas.alpha_composite(sharp)
	if has_alpha:
		# Keep the shape's own outline, roughened a little by the strokes.
		mask = Image.fromarray(alpha.astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.5))
		out = canvas.copy()
		out.putalpha(mask)
		return _grain(out, seed)
	return _grain(canvas.convert("RGB"), seed)


def _grain(img: Image.Image, seed: int) -> Image.Image:
	"""Canvas grain: faint noise so flat areas don't look digital."""
	nrng = np.random.default_rng(seed)
	arr = np.asarray(img).astype(np.int16)
	noise = nrng.integers(-5, 6, size=arr.shape[:2])[..., None]
	arr[..., :3] = np.clip(arr[..., :3] + noise, 0, 255)
	return Image.fromarray(arr.astype(np.uint8), img.mode)


# ---------- helpers for the flat drawings ----------

def vgradient(size, top, bottom) -> Image.Image:
	w, h = size
	t = np.linspace(0, 1, h)[:, None, None]
	arr = np.array(top)[None, None, :] * (1 - t) + np.array(bottom)[None, None, :] * t
	return Image.fromarray(np.repeat(arr, w, axis=1).astype(np.uint8), "RGB")


def glow(img: Image.Image, center, radius, color, strength=0.6) -> None:
	"""Adds a soft round light, in place."""
	w, h = img.size
	yy, xx = np.mgrid[0:h, 0:w]
	d = np.sqrt((xx - center[0]) ** 2 + (yy - center[1]) ** 2) / radius
	f = np.clip(1 - d, 0, 1) ** 2 * strength
	arr = np.asarray(img).astype(np.float32)
	for c in range(3):
		arr[..., c] = arr[..., c] * (1 - f) + color[c] * f
	img.paste(Image.fromarray(arr.astype(np.uint8)[..., :3] if img.mode == "RGB" else arr.astype(np.uint8), img.mode))


def shade(img: Image.Image, left_light=True, amount=0.35) -> None:
	"""Darkens towards the right (light from upper left), in place, RGB only."""
	w, h = img.size
	t = np.linspace(0, 1, w)[None, :] if left_light else np.linspace(1, 0, w)[None, :]
	v = np.linspace(0, 1, h)[:, None]
	f = 1 - amount * (0.6 * t + 0.4 * v)
	arr = np.asarray(img).astype(np.float32)
	arr[..., :3] *= f[..., None]
	img.paste(Image.fromarray(arr.astype(np.uint8), img.mode))
