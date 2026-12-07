"""Props for the sick ward on the Tiber Island. Same rules as props.py:
each returns (frames, feet, body, fps)."""
from PIL import Image

from pixels import *


def _img(w: int, h: int):
	im = Image.new("RGBA", (w, h), CLEAR)
	return im, Canvas(im)


def latrine_bucket(rng):
	"""The one bucket for the whole ward, a sponge on a stick in it, and
	the flies that live there. Three frames: the flies move."""
	frames = []
	flies = [(rng.randrange(2, 20), rng.randrange(0, 10)) for _ in range(7)]
	for f in range(3):
		im, c = _img(22, 26)
		c.ellipse(11, 22, 9, 3, D2)                       # what missed
		c.rect(4, 12, 14, 11, S0); c.vline(4, 12, 11, S1); c.vline(17, 12, 11, D2)
		c.hline(4, 15, 14, B1); c.hline(4, 20, 14, B1)    # iron hoops
		c.ellipse(11, 12, 7, 2, S1); c.ellipse(11, 12, 5, 1, D2)
		c.vline(15, 3, 10, S1); c.vline(16, 3, 9, S0)     # the stick
		c.ellipse(15, 3, 3, 2, O1); c.set(14, 2, O2)       # the sponge, yellow once
		c.outline_alpha()
		for i, (fx, fy) in enumerate(flies):
			dx = (f * 3 + i * 5) % 5 - 2
			dy = (f * 2 + i * 3) % 3 - 1
			c.set(fx + dx, fy + dy, OUT)
		frames.append(im)
	return frames, (11, 24), (14, 6), 5


def votive_table(rng):
	"""A table of clay thank-yous to the god: the body parts he mended.
	Feet, ears, eyes, a womb, and far too many willies."""
	im, c = _img(44, 24)
	c.rect(2, 12, 40, 4, S1); c.hline(2, 12, 40, S2); c.hline(2, 15, 40, S0)
	for x in (4, 38):
		c.rect(x, 16, 3, 7, S0); c.vline(x, 16, 7, S1)
	x = 4
	while x < 39:
		kind = rng.choice(("foot", "ear", "eye", "willy", "willy", "womb"))
		if kind == "foot":
			c.rect(x, 8, 3, 4, T1); c.rect(x, 10, 5, 2, T1); c.set(x, 8, T2); x += 6
		elif kind == "ear":
			c.ellipse(x + 2, 9, 2, 3, T2); c.set(x + 2, 9, T0); x += 5
		elif kind == "eye":
			c.ellipse(x + 2, 10, 3, 2, P1); c.set(x + 2, 10, U0); x += 6
		elif kind == "womb":
			c.ellipse(x + 3, 9, 3, 3, T1); c.set(x, 7, T1); c.set(x + 6, 7, T1); x += 8
		else:
			c.rect(x + 1, 6, 2, 6, T2); c.set(x, 11, T1); c.set(x + 3, 11, T1)
			c.set(x + 1, 6, T1); x += 5
	c.outline_alpha()
	return [im], (22, 22), (40, 6), 0


def mat(rng):
	"""A sick mat: rush matting, a stain, a blanket nobody washed."""
	im, c = _img(34, 14)
	c.rect(1, 3, 32, 10, O0); c.rect(2, 2, 30, 9, O1)
	for xx in range(3, 32, 3):
		c.vline(xx, 3, 8, O0)
	c.ellipse(20, 7, 5, 2, S0); c.set(19, 6, D2)
	c.rect(22, 2, 10, 9, B1); c.hline(22, 2, 10, B2)
	c.outline_alpha()
	return [im], (17, 13), (30, 6), 0


def lying(hair, skin, blanket, blanket_hi, bandage=False, beard=None, breath=0) -> Image.Image:
	"""Someone flat on a mat, face up, blanket to the chin. 32x24, so the
	same Npc scene (sprite drawn 12 px up) puts the mat on the floor."""
	im = Image.new("RGBA", (32, 24), CLEAR)
	c = Canvas(im)
	c.rect(1, 17, 30, 6, O0); c.rect(2, 16, 28, 6, O1)          # the mat
	for xx in range(3, 30, 3):
		c.vline(xx, 17, 5, O0)
	c.rect(2, 13, 6, 6, P1); c.hline(2, 13, 6, P2)              # wool pillow
	c.rect(4, 11, 6, 6, skin); c.rect(3, 11, 2, 6, hair)        # head
	c.set(6, 12, OUT); c.set(6, 15, OUT)                         # eyes, shut
	if beard:
		c.rect(8, 12, 2, 4, beard)
	if bandage:
		c.vline(5, 10, 8, P2); c.vline(6, 10, 8, P2); c.set(6, 13, R1)
	c.rect(10, 12 - breath, 19, 7 + breath, blanket); c.hline(10, 12 - breath, 19, blanket_hi)
	c.rect(25, 10, 4, 3, blanket); c.hline(25, 10, 4, blanket_hi)  # knees up
	c.set(29, 14, skin); c.set(29, 16, skin)                     # toes out the end
	c.rect(14, 14, 3, 2, SHADE[blanket])                         # a hand on the belly
	c.outline_alpha()
	return im


def patient(hair, skin, blanket, blanket_hi, **kw):
	"""A patient nobody has time for: breathes (two frames), says nothing."""
	frames = [lying(hair, skin, blanket, blanket_hi, breath=b, **kw) for b in (0, 1)]
	return frames, (16, 22), (28, 6), 1


HOSPITAL_PROPS = {
	"latrine_bucket": latrine_bucket, "votive_table": votive_table, "sick_mat": mat,
	"patient_a": lambda r: patient(S0, S1, G1, G2),
	"patient_b": lambda r: patient(OUT, S2, B1, B2, beard=OUT),
	"patient_c": lambda r: patient(O0, S2, U0, U1, bandage=True),
	"patient_d": lambda r: patient(B2, S0, T0, T1, beard=B2),
}
