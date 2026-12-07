"""Make the game's placeholder sounds from maths (no recordings needed).

Run from the project root:  python3 tools/sfx/build_sfx.py
Writes assets/sfx/*.wav (mono, 22050 Hz, 16 bit). Seeded, so a rerun gives
the same files. Needs Python 3 and numpy. Replace with real sounds in M7.
"""
import os
import wave

import numpy as np

RATE = 22050
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "sfx")
rng = np.random.default_rng(175)


def t(seconds):
	return np.arange(int(seconds * RATE)) / RATE


def lowpass(x, cutoff):
	a = np.exp(-2.0 * np.pi * cutoff / RATE)
	y = np.zeros_like(x)
	acc = 0.0
	for i, v in enumerate(x):
		acc = (1 - a) * v + a * acc
		y[i] = acc
	return y


def bandpass(x, low, high):
	return lowpass(x, high) - lowpass(x, low)


def env(n, attack, decay):
	"""Fast attack, exponential decay, in seconds."""
	tt = np.arange(n) / RATE
	a = np.clip(tt / max(attack, 1e-4), 0, 1)
	return a * np.exp(-tt / decay)


def pluck(freq, seconds, damp=0.996):
	"""Karplus-Strong string: sounds like a lyre."""
	period = int(RATE / freq)
	buf = rng.uniform(-1, 1, period)
	out = np.zeros(int(seconds * RATE))
	for i in range(len(out)):
		j = i % period
		nxt = buf[(i + 1) % period]
		out[i] = buf[j]
		buf[j] = damp * 0.5 * (buf[j] + nxt)
	return out


def loop_fade(x, seconds=0.5):
	"""Make a loop seamless by cross-fading its tail into its head."""
	n = int(seconds * RATE)
	head, tail = x[:n].copy(), x[-n:]
	ramp = np.linspace(0, 1, n)
	x = x[:-n].copy()
	x[:n] = head * ramp + tail * (1 - ramp)
	return x


def save(name, x, peak=0.8):
	x = x / (np.max(np.abs(x)) + 1e-9) * peak
	data = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
	os.makedirs(OUT, exist_ok=True)
	with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
		w.setnchannels(1)
		w.setsampwidth(2)
		w.setframerate(RATE)
		w.writeframes(data)
	print("wrote", name)


def talk_blip():
	tt = t(0.055)
	tone = np.sign(np.sin(2 * np.pi * 330 * tt)) * 0.5 + np.sin(2 * np.pi * 660 * tt) * 0.5
	return lowpass(tone, 2400) * env(len(tt), 0.003, 0.025)


def step(seed):
	local = np.random.default_rng(seed)
	tt = t(0.09)
	noise = bandpass(local.uniform(-1, 1, len(tt)), 300, 2200 + seed * 300)
	thump = np.sin(2 * np.pi * (110 + seed * 12) * tt) * 0.6
	return (noise + thump) * env(len(tt), 0.002, 0.018)


def box_open():
	tt = t(0.16)
	sweep = np.sin(2 * np.pi * (180 - 400 * tt) * tt)
	noise = lowpass(rng.uniform(-1, 1, len(tt)), 900) * 0.6
	return (sweep + noise) * env(len(tt), 0.01, 0.05)


def tick():
	tt = t(0.03)
	return np.sin(2 * np.pi * 1500 * tt) * env(len(tt), 0.001, 0.006)


def pop():
	tt = t(0.12)
	freq = 500 + 900 * tt / 0.12
	return np.sin(2 * np.pi * np.cumsum(freq) / RATE) * env(len(tt), 0.004, 0.04)


def coin():
	out = np.zeros(int(0.55 * RATE))
	for k, start in enumerate([0.0, 0.07, 0.15]):
		tt = t(0.4)
		f = 2300 + k * 260
		ring = np.sin(2 * np.pi * f * tt) + 0.6 * np.sin(2 * np.pi * f * 2.76 * tt)
		s = int(start * RATE)
		out[s:s + len(tt)] += ring * env(len(tt), 0.001, 0.08)
	return out


def chime():
	"""Two lyre notes going up: something changed in the quest."""
	out = np.zeros(int(1.4 * RATE))
	for start, freq in [(0.0, 392.0), (0.16, 587.3)]:
		note = pluck(freq, 1.2)
		s = int(start * RATE)
		out[s:s + len(note)] += note
	return lowpass(out, 3500)


def flap():
	tt = t(0.6)
	beats = (np.sin(2 * np.pi * 17 * tt) > 0.2).astype(float)
	noise = bandpass(rng.uniform(-1, 1, len(tt)), 400, 3000)
	fade = np.exp(-tt / 0.3)
	return noise * lowpass(beats, 120) * fade


def coo():
	tt = t(0.7)
	vib = 330 + 25 * np.sin(2 * np.pi * 6 * tt) - 60 * tt
	tone = np.sin(2 * np.pi * np.cumsum(vib) / RATE)
	shape = np.sin(np.pi * np.clip(tt / 0.7, 0, 1)) ** 2 * (0.6 + 0.4 * np.sin(2 * np.pi * 3 * tt))
	return lowpass(tone * shape, 900)


def fountain_loop():
	tt = t(4.5)
	water = bandpass(rng.uniform(-1, 1, len(tt)), 500, 4500) * 0.5
	for _ in range(90):
		s = rng.integers(0, len(tt) - 2000)
		f = rng.uniform(600, 1600)
		d = t(0.04)
		chirp = np.sin(2 * np.pi * np.cumsum(f + 3000 * d) / RATE) * env(len(d), 0.002, 0.012)
		water[s:s + len(d)] += chirp * rng.uniform(0.1, 0.35)
	return loop_fade(water)


def street_loop():
	"""Distant crowd: murmur, a hammer far off, the odd swallow."""
	seconds = 16.0
	tt = t(seconds)
	murmur = np.zeros(len(tt))
	for voice in range(7):
		syll = rng.uniform(3, 6)
		gate = (np.sin(2 * np.pi * syll * tt + rng.uniform(0, 6)) + np.sin(2 * np.pi * 0.3 * tt * (voice + 1))) > 0.6
		voiced = bandpass(rng.uniform(-1, 1, len(tt)), 180 + voice * 40, 900)
		murmur += voiced * lowpass(gate.astype(float), 18)
	murmur *= 0.5
	for start in np.arange(1.2, seconds - 1, 2.9):
		for k in range(3):
			s = int((start + k * 0.42) * RATE)
			d = t(0.12)
			knock = np.sin(2 * np.pi * 240 * d) * env(len(d), 0.001, 0.02)
			murmur[s:s + len(d)] += knock * 0.18
	for start in [3.3, 9.8, 13.1]:
		s = int(start * RATE)
		d = t(0.18)
		f = 4200 + 900 * np.sin(2 * np.pi * 14 * d)
		tweet = np.sin(2 * np.pi * np.cumsum(f) / RATE) * env(len(d), 0.01, 0.05)
		murmur[s:s + len(d)] += tweet * 0.12
	return loop_fade(lowpass(murmur, 2500), 1.0)


def splat():
	"""A pot of something landing: wet slap and drips."""
	local = np.random.default_rng(31)
	tt = t(0.5)
	slap = lowpass(local.uniform(-1, 1, len(tt)), 1400) * env(len(tt), 0.002, 0.06)
	thud = np.sin(2 * np.pi * (90 - 40 * tt) * tt) * env(len(tt), 0.002, 0.08)
	out = slap + thud
	for start in [0.18, 0.27, 0.39]:
		s = int(start * RATE)
		d = t(0.05)
		drip = np.sin(2 * np.pi * np.cumsum(700 + 2500 * d) / RATE) * env(len(d), 0.001, 0.015)
		out[s:s + len(d)] += drip * 0.3
	return out


def clap():
	local = np.random.default_rng(32)
	tt = t(0.08)
	return bandpass(local.uniform(-1, 1, len(tt)), 800, 5000) * env(len(tt), 0.001, 0.012)


def cheer():
	"""A courtroom crowd clapping and shouting for a second or so."""
	local = np.random.default_rng(33)
	tt = t(1.4)
	out = np.zeros(len(tt))
	for _ in range(70):
		s = local.integers(0, len(tt) - 2000)
		d = t(0.06)
		out[s:s + len(d)] += bandpass(local.uniform(-1, 1, len(d)), 700, 4500) * env(len(d), 0.001, 0.01)
	voices = bandpass(local.uniform(-1, 1, len(tt)), 250, 1200) * 0.4
	return (out + voices) * np.exp(-tt / 0.7)


def rattle():
	"""Knucklebones shaken in a hand, then tumbling."""
	local = np.random.default_rng(34)
	tt = t(0.6)
	out = np.zeros(len(tt))
	for start in np.sort(local.uniform(0, 0.55, 14)):
		s = int(start * RATE)
		d = t(0.03)
		f = local.uniform(1800, 3200)
		out[s:s + len(d)] += np.sin(2 * np.pi * f * d) * env(len(d), 0.001, 0.006)
	return out


def whistle():
	"""Something falling: a tone sliding down."""
	tt = t(0.4)
	f = 1400 - 1800 * tt
	return np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.clip(tt / 0.05, 0, 1) * 0.6


def slash():
	"""A knife through the air: a quick hiss that sweeps up."""
	local = np.random.default_rng(35)
	tt = t(0.22)
	noise = local.uniform(-1, 1, len(tt))
	hiss = bandpass(noise, 1500, 6000) * np.sin(np.pi * np.clip(tt / 0.22, 0, 1)) ** 2
	return hiss


def punch():
	"""A fist meeting a face: low thud plus a slap."""
	local = np.random.default_rng(36)
	tt = t(0.18)
	thud = np.sin(2 * np.pi * np.cumsum(140 - 300 * tt) / RATE) * env(len(tt), 0.002, 0.05)
	slap = bandpass(local.uniform(-1, 1, len(tt)), 600, 3500) * env(len(tt), 0.001, 0.012)
	return thud + slap * 0.7


def fart():
	"""The sick ward's song: a buzzing low tone that wobbles and sputters."""
	local = np.random.default_rng(37)
	tt = t(0.9)
	freq = 85 + 25 * np.sin(2 * np.pi * 3.0 * tt) + local.uniform(-8, 8, len(tt))
	buzz = np.sign(np.sin(2 * np.pi * np.cumsum(freq) / RATE))
	flutter = (np.sin(2 * np.pi * 23 * tt) > -0.3).astype(float)
	shape = np.clip(tt / 0.03, 0, 1) * np.clip((0.9 - tt) / 0.25, 0, 1)
	wet = bandpass(local.uniform(-1, 1, len(tt)), 200, 1400) * 0.35
	return lowpass((buzz * lowpass(flutter, 60) + wet) * shape, 900)
def bang():
	"""A pistol shot: a sharp crack, a low thump, and the street echoing back."""
	local = np.random.default_rng(35)
	tt = t(1.2)
	crack = local.uniform(-1, 1, len(tt)) * env(len(tt), 0.0005, 0.02)
	thump = np.sin(2 * np.pi * (70 - 30 * tt) * tt) * env(len(tt), 0.001, 0.09)
	tail = lowpass(local.uniform(-1, 1, len(tt)), 900) * env(len(tt), 0.01, 0.35) * 0.5
	out = crack + thump * 0.9 + tail
	echo = int(0.14 * RATE)
	out[echo:] += out[:-echo] * 0.3
	return out


def main():
	save("talk_blip", talk_blip(), 0.6)
	for i in range(3):
		save("step_%d" % (i + 1), step(i), 0.5)
	save("box_open", box_open(), 0.5)
	save("tick", tick(), 0.3)
	save("pop", pop(), 0.5)
	save("coin", coin(), 0.6)
	save("chime", chime(), 0.6)
	save("flap", flap(), 0.6)
	save("coo", coo(), 0.4)
	save("fountain_loop", fountain_loop(), 0.5)
	save("street_loop", street_loop(), 0.5)
	save("splat", splat(), 0.7)
	save("clap", clap(), 0.5)
	save("cheer", cheer(), 0.5)
	save("rattle", rattle(), 0.5)
	save("whistle", whistle(), 0.4)
	save("slash", slash(), 0.5)
	save("punch", punch(), 0.7)
	save("fart", fart(), 0.6)
	save("bang", bang(), 0.9)


if __name__ == "__main__":
	main()
