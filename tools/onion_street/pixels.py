"""Palette and small drawing helpers for the Onion Street painter.

Only the 29 Rome colours of the bible palette are used (no Station, no Teal).
"""
import random

def _c(h: str) -> tuple:
	return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)

OUT = _c("1E1419"); D1 = _c("3A2430"); D2 = _c("5A3A2E")
T0 = _c("8C3F2B"); T1 = _c("B9573A"); T2 = _c("D98656")
R0 = _c("6E1F24"); R1 = _c("A32E2B")
O0 = _c("9A6A24"); O1 = _c("CF9A3B"); O2 = _c("EBC873")
P0 = _c("B89F7E"); P1 = _c("DCC7A0"); P2 = _c("F4E9D0")
B0 = _c("35363E"); B1 = _c("575A63"); B2 = _c("868892")
G0 = _c("3B4428"); G1 = _c("6B7338"); G2 = _c("A3A557")
U0 = _c("1F3F56"); U1 = _c("3C7391"); U2 = _c("8FBCC4")
S0 = _c("7A4A32"); S1 = _c("A86F48"); S2 = _c("D9A173")
CLEAR = (0, 0, 0, 0)

PALETTE = {OUT, D1, D2, T0, T1, T2, R0, R1, O0, O1, O2, P0, P1, P2,
	B0, B1, B2, G0, G1, G2, U0, U1, U2, S0, S1, S2}

SHADE = {
	P2: P1, P1: P0, P0: B2, B2: B1, B1: B0, B0: OUT,
	T2: T1, T1: T0, T0: D2, R1: R0, R0: D1,
	O2: O1, O1: O0, O0: D2, G2: G1, G1: G0, G0: OUT,
	U2: U1, U1: U0, U0: OUT, S2: S1, S1: S0, S0: D2,
	D2: D1, D1: OUT, OUT: OUT,
}
LIGHT = {
	P1: P2, P0: P1, B2: P0, B1: B2, B0: B1, OUT: D1,
	T1: T2, T0: T1, D2: S0, R0: R1, R1: T1, D1: D2,
	O1: O2, O0: O1, G1: G2, G0: G1, U1: U2, U0: U1,
	S1: S2, S0: S1, T2: S2, O2: P2, G2: O2, U2: P2, S2: P2, P2: P2,
}


class Canvas:
	"""RGBA pixel canvas with clipped drawing."""

	def __init__(self, img):
		self.img = img
		self.px = img.load()
		self.w, self.h = img.size

	def get(self, x: int, y: int) -> tuple:
		if 0 <= x < self.w and 0 <= y < self.h:
			return self.px[x, y]
		return CLEAR

	def set(self, x: int, y: int, c: tuple) -> None:
		if 0 <= x < self.w and 0 <= y < self.h and c is not None:
			self.px[x, y] = c

	def rect(self, x: int, y: int, w: int, h: int, c: tuple) -> None:
		for yy in range(max(0, y), min(self.h, y + h)):
			for xx in range(max(0, x), min(self.w, x + w)):
				self.px[xx, yy] = c

	def hline(self, x: int, y: int, w: int, c: tuple) -> None:
		self.rect(x, y, w, 1, c)

	def vline(self, x: int, y: int, h: int, c: tuple) -> None:
		self.rect(x, y, 1, h, c)

	def outline_rect(self, x: int, y: int, w: int, h: int, c: tuple) -> None:
		self.hline(x, y, w, c); self.hline(x, y + h - 1, w, c)
		self.vline(x, y, h, c); self.vline(x + w - 1, y, h, c)

	def shade(self, x: int, y: int, steps: int = 1) -> None:
		c = self.get(x, y)
		if c[3] == 0:
			return
		for _ in range(steps):
			c = SHADE.get(c, c)
		self.set(x, y, c)

	def light(self, x: int, y: int) -> None:
		c = self.get(x, y)
		if c[3] != 0:
			self.set(x, y, LIGHT.get(c, c))

	def shade_rect(self, x: int, y: int, w: int, h: int, steps: int = 1,
			dither: bool = False) -> None:
		for yy in range(y, y + h):
			for xx in range(x, x + w):
				if dither and (xx + yy) % 2:
					continue
				self.shade(xx, yy, steps)

	def ellipse(self, cx: float, cy: float, rx: float, ry: float, c: tuple) -> None:
		for yy in range(int(cy - ry) - 1, int(cy + ry) + 2):
			for xx in range(int(cx - rx) - 1, int(cx + rx) + 2):
				dx = (xx + 0.5 - cx) / rx
				dy = (yy + 0.5 - cy) / ry
				if dx * dx + dy * dy <= 1.0:
					self.set(xx, yy, c)

	def shade_ellipse(self, cx: float, cy: float, rx: float, ry: float,
			steps: int = 1, dither: bool = False) -> None:
		for yy in range(int(cy - ry) - 1, int(cy + ry) + 2):
			for xx in range(int(cx - rx) - 1, int(cx + rx) + 2):
				dx = (xx + 0.5 - cx) / rx
				dy = (yy + 0.5 - cy) / ry
				if dx * dx + dy * dy <= 1.0:
					if dither and (xx + yy) % 2:
						continue
					self.shade(xx, yy, steps)

	def speckle(self, x: int, y: int, w: int, h: int, rng: random.Random,
			density: float, fn) -> None:
		count = int(w * h * density)
		for _ in range(count):
			fn(x + rng.randrange(w), y + rng.randrange(h))

	def outline_alpha(self, c: tuple = OUT) -> None:
		"""Draw an outline around every opaque area (for sprites)."""
		edge = []
		for yy in range(self.h):
			for xx in range(self.w):
				if self.px[xx, yy][3] != 0:
					continue
				for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
					n = self.get(xx + dx, yy + dy)
					if n[3] != 0 and n != c:
						edge.append((xx, yy))
						break
		for xx, yy in edge:
			self.px[xx, yy] = c
