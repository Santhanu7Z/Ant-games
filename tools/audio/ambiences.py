#!/usr/bin/env python3
"""Looping stereo beds: garden, pond, battle (48 s each)."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mastering as m
import effects as e
from effects import SR, T, R, noise, band, low, high, bump, sweep

LEN, EXTRA = 48.0, 3.0


def place(bed, at, x, pan, g):
	"""Add mono x at a time and stereo position, wrapping round the loop."""
	n = len(bed); i = np.arange(int(at * SR), int(at * SR) + len(x)) % n
	a = (pan + 1) * np.pi / 4
	np.add.at(bed, (i, 0), x * g * np.cos(a)); np.add.at(bed, (i, 1), x * g * np.sin(a))


def circ(make):
	"""a stereo noise bed that loops"""
	return np.stack([e.circular(make(LEN + EXTRA), LEN) for _ in (0, 1)], 1)


def slow(cycles, lo, hi, phase=0):
	t = T(LEN)[:, None] / LEN
	return lo + (hi - lo) * (.5 + .5 * np.sin(2 * np.pi * (cycles * t + phase))) ** 1.5


def wind():
	x = circ(lambda d: band(noise(d), 120, 700, 1)) * slow(3, .25, 1) + circ(lambda d: band(noise(d), 1800, 6000, 1)) * slow(5, .03, .28, .2)
	return x + circ(lambda d: low(noise(d), 160)) * .3


def bird(kind):
	"""whistled phrases, each species its own shape"""
	out, t = [], 0
	if kind == 0:   # two clear descending notes
		for f, d in ((3900, .28), (3150, .42)): out.append((t, sweep(f * R(.99, 1.01), f * .97, d) * bump(d, .2, .7), 1)); t += d + .05
	elif kind == 1:   # trill
		f = R(4200, 4900)
		for i in range(int(R(7, 13))): out.append((t, sweep(f, f * 1.22, .035) * bump(.035, .4), .8)); t += .058
	else:   # warble
		for i in range(int(R(4, 7))):
			d, f = R(.07, .17), R(2500, 4100); out.append((t, sweep(f, f * R(.75, 1.4), d) * bump(d, .35), R(.6, 1))); t += d + R(.01, .07)
	return e.air(e.lay(t + .1, *out), .5, .5)


def cricket():
	d, f = R(.5, 1.1), R(4300, 5000)
	t = T(d)
	return np.sin(2 * np.pi * f * t) * np.clip(np.sin(2 * np.pi * 31 * t), 0, 1) ** 2 * bump(d, .3, .5)


def buzz():
	"""an insect flying past"""
	d = R(2.2, 3.8); t = T(d)
	f = R(140, 210) * (1 + .12 * np.tanh((d / 2 - t) * 3)) * (1 + .02 * np.sin(2 * np.pi * 7 * t))
	ph = np.cumsum(f) / SR
	return band(2 * (ph % 1) - 1, 150, 2600, 1) * bump(d, .5, 2.4)


def garden():
	b = wind()
	for i in range(17): place(b, R(0, LEN), bird(i % 3), R(-.9, .9), R(.03, .13))
	for i in range(26): place(b, R(0, LEN), cricket(), R(-1, 1), R(.01, .04))
	for i in range(5): place(b, LEN / 5 * i + R(0, 5), buzz(), R(-.7, .7), R(.05, .11))
	for i in range(22): place(b, R(0, LEN), e.wood_knock(R(500, 1500), .05), R(-1, 1), R(.01, .05))
	return b


def pond():
	b = wind() * .45 + circ(lambda d: band(noise(d), 250, 900, 1)) * slow(12, .1, .5) + circ(lambda d: band(noise(d), 700, 2600, 1)) * slow(12, .02, .22, .12)
	for i in range(150): place(b, R(0, LEN), e.bubble(R(260, 1100), R(.05, .12)), R(-1, 1), R(.02, .16))
	for i in range(9):   # frogs
		f, pan, at, g = R(95, 170), R(-.8, .8), R(0, LEN), R(.12, .3)
		for k in range(int(R(2, 5))):
			d = R(.16, .24); n = int(d * SR)
			x = e.voice_like(np.linspace(f, f * 1.18, n), d, ((420, 1), (950, .8), (2100, .2)), .3) * bump(d, .3, .8)
			place(b, at + k * .38, e.air(x, .4), pan, g)
	for i in range(8): place(b, R(0, LEN), bird(2), R(-.9, .9), R(.015, .05))
	for i in range(4): place(b, 12 * i + R(0, 8), buzz(), R(-.8, .8), R(.05, .1))
	return b


def battle():
	"""a wide, distant fight: feet, shells, throats, horns of wind"""
	b = circ(lambda d: low(noise(d), 220)) * slow(5, .7, 1.3) + wind() * .5
	march = circ(lambda d: band(noise(d), 300, 2400, 1))
	t = T(LEN)[:, None]
	b += march * (.25 + .5 * np.clip(np.sin(2 * np.pi * 3 * t), 0, 1) ** 3) * slow(4, .5, 1)
	b += np.stack([low(e.circular(e.crowd_bed(LEN + EXTRA, .8), LEN), 2600) for _ in (0, 1)], 1) * .32
	for i in range(120): place(b, R(0, LEN), low(e.air(e.clash(), .5), R(1500, 6000)), R(-1, 1), R(.05, .3))
	for i in range(34): place(b, R(0, LEN), e.chitter(), R(-1, 1), R(.05, .2))
	for i in range(30): place(b, R(0, LEN), sweep(90, 38, .35) * e.env(.35, .003, .09), R(-.7, .7), R(.2, .7))
	return b


def main():
	e.rng = np.random.default_rng(77)
	os.makedirs(os.path.join(m.ROOT, "build/audio"), exist_ok=True)
	for name, target in (("garden", -32), ("pond", -30), ("battle", -24)):
		if sys.argv[1:] and name not in sys.argv[1:]: continue
		path = m.export(m.master(globals()[name](), target, wrap=True, squeeze=False), "ambience/%s.ogg" % name, 2, True)
		m.picture(path, os.path.join(m.ROOT, "build/audio/amb_%s.png" % name), "Ambience: " + name)


main()
