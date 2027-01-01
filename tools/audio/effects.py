#!/usr/bin/env python3
"""Sound effects, designed by layering noise, resonant modes and tones. effects.py [id ...]
Every repeated sound gets several variants (<id>_1.ogg …). All are mono so they can be
placed in the world. Levels are matched by peak loudness, per group."""
import os, sys, zlib
import numpy as np
from scipy.signal import butter, sosfilt
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mastering as m

SR = 44100
rng = np.random.default_rng(1)


# --- building blocks
def T(d): return np.arange(int(d * SR)) / SR
def noise(d): return rng.normal(size=int(d * SR)) * .3
def band(x, lo, hi, order=2): return sosfilt(butter(order, (lo, min(hi, 20000)), "band", fs=SR, output="sos"), x)
def low(x, f, order=2): return sosfilt(butter(order, f, "low", fs=SR, output="sos"), x)
def high(x, f, order=2): return sosfilt(butter(order, f, "high", fs=SR, output="sos"), x)
def env(d, attack, decay, curve=1.0):
	t = T(d)
	return np.minimum(1, t / max(attack, 1e-4)) * np.exp(-np.maximum(0, t - attack) / decay * curve)
def bump(d, peak=.5, power=1.5):
	"""rise and fall over the whole duration"""
	t = T(d) / d
	return np.where(t < peak, t / peak, (1 - t) / (1 - peak)).clip(0) ** power
def sweep(f0, f1, d, curve=1.0):
	t = T(d) / d
	return np.sin(2 * np.pi * np.cumsum(f0 * (f1 / f0) ** (t ** curve)) / SR)
def modes(freqs, decays, amps, d, jitter=.02):
	"""struck object: a set of decaying partials"""
	t, out = T(d), np.zeros(int(d * SR))
	for f, k, a in zip(freqs, decays, amps):
		out += a * np.sin(2 * np.pi * f * (1 + rng.normal(0, jitter)) * t + rng.uniform(0, 6)) * np.exp(-t / k)
	return out * np.minimum(1, t / .0008)
def moving(x, f0, f1, width=.5, steps=24):
	"""band-pass whose centre glides from f0 to f1"""
	out, n = np.zeros(len(x)), len(x)
	pos = np.linspace(0, 1, steps)
	for p in pos:
		f = f0 * (f1 / f0) ** p
		w = np.clip(1 - np.abs(np.arange(n) / n - p) * (steps - 1), 0, 1)
		out += band(x, f * (1 - width / 2), f * (1 + width / 2)) * w
	return out
def lay(d, *parts):
	"""mix (offset seconds, signal, gain)"""
	out = np.zeros(int(d * SR))
	for at, x, g in parts:
		i = int(at * SR)
		n = min(len(x), len(out) - i)
		if n > 0:
			y, k = x[:n] * g, min(n // 4, 530)     # no layer may stop dead: that clicks
			if k: y[-k:] *= np.linspace(1, 0, k)
			out[i:i + n] += y
	return out
def soft(x, drive=1.0): return np.tanh(x * drive) / np.tanh(max(drive, 1e-3))
def air(x, mix=.12, length=.25):
	"""short outdoor reflections so nothing sounds pasted on"""
	out = np.pad(x, (0, int(length * SR)))
	dry = out.copy()
	for d, g in ((.017, .5), (.031, .4), (.047, .32), (.071, .22), (.103, .15), (.149, .1)):
		k = int(d * SR)
		out[k:] += low(dry, 4500, 1)[:-k] * g * mix * 3
	return out
def R(a, b): return rng.uniform(a, b)
def grains(d, rate, make, density=None):
	out = np.zeros(int(d * SR))
	t = 0.0
	while True:
		t += rng.exponential(1 / rate)
		if t >= d: return out
		g = make() * (density(t / d) if density else 1)
		i = int(t * SR); n = min(len(g), len(out) - i)
		out[i:i + n] += g[:n]


# --- effects
def footstep():
	k = R(.85, 1.2)
	grit = grains(.09, 260, lambda: band(noise(.006), 2500 * k, 8500) * env(.006, .0004, .002) * R(.2, 1), lambda p: (1 - p))
	return lay(.2, (0, sweep(150 * k, 70 * k, .09) * env(.09, .002, .022), .7), (0, band(noise(.1), 250, 1100 * k) * env(.1, .003, .02), .9),
		(.004, grit, .8), (R(.035, .06), band(noise(.06), 700, 3000) * env(.06, .004, .012), .35))
def jump():
	k = R(.93, 1.08)
	return lay(.34, (0, moving(noise(.26), 500 * k, 2400 * k) * bump(.26, .3), 1.2), (0, sweep(190 * k, 420 * k, .16) * bump(.16, .25), .35), (0, footstep(), .5))
def land():
	k = R(.9, 1.1)
	return lay(.42, (0, sweep(130 * k, 48, .2) * env(.2, .002, .05), 1.1), (0, low(noise(.18), 900 * k) * env(.18, .002, .035), 1.2),
		(.01, grains(.28, 130, lambda: band(noise(.008), 1800, 7000) * env(.008, .0005, .002) * R(.2, .9), lambda p: (1 - p) ** 2), .7))
def staff_swing():
	k, d = R(.88, 1.15), R(.26, .32)
	return lay(.4, (0, moving(noise(d), 420 * k, 1500 * k, .7) * bump(d, .55, 2.2), 2.2), (.02, moving(noise(d), 1800 * k, 4200 * k, .4) * bump(d, .6, 3), .6))
def wood_knock(f, d=.25): return modes([f, f * 2.42, f * 3.9, f * 5.3], [.045, .022, .012, .007], [1, .6, .35, .2], d)
def hit():
	k = R(.88, 1.14)
	return soft(lay(.4, (0, wood_knock(430 * k), .8), (0, sweep(210 * k, 62, .16) * env(.16, .001, .045), 1.2), (0, band(noise(.05), 900, 6000) * env(.05, .0005, .009), 1.4), (.005, low(noise(.12), 700) * env(.12, .002, .03), .7)), 1.6)
def voice_like(f, d, formants, rough=.0, bright=1.0):
	"""pulse-train voice through formants; f is an array of pitches"""
	ph = np.cumsum(f * (1 + rough * low(rng.normal(size=len(f)), 60) * 4)) / SR
	src = 2 * (ph % 1) - 1 + noise(d)[:len(f)] * .5
	return sum(band(src, c * .88, c * 1.14) * a * bright for c, a in formants)
def hurt():
	d, k = R(.2, .27), R(.92, 1.1)
	f = 330 * k * np.interp(T(d) / d, (0, .15, 1), (1, 1.35, .72))
	v = voice_like(f, d, ((760, 1), (1500, .7), (3100, .3)), .25) * bump(d, .15, 1.0)
	return lay(.42, (0, v, 1.5), (0, sweep(170, 60, .14) * env(.14, .001, .04), .9), (0, band(noise(.05), 500, 3000) * env(.05, .001, .012), .8))
def pluck(f, d=.5, bright=.5):
	"""plucked fibre (Karplus-Strong)"""
	n = int(SR / f); buf = low(rng.uniform(-1, 1, n * 3), 3000 + 9000 * bright)[n:2 * n]
	out = np.empty(int(d * SR))
	for i in range(0, len(out), n):
		out[i:i + n] = buf[:len(out[i:i + n])]
		buf = .498 * (buf + np.roll(buf, 1))
	return out
def chime(f, d=.7): return modes([f, f * 2.0, f * 3.01, f * 5.1], [.22, .12, .07, .03], [1, .35, .18, .1], d, .001)
def pickup():
	k = rng.choice([1, 9 / 8, 5 / 4])
	return lay(.75, (0, chime(587.3 * k), .5), (.075, chime(880 * k), .6), (.01, pluck(293.7 * k, .4), .5), (0, moving(noise(.12), 900, 3500) * bump(.12), .4))
def craft():
	out, t = [], 0
	for i, g in enumerate((.8, 1, .9)):
		out += [(t, wood_knock(R(620, 760) * (1 + .12 * i)), g), (t, band(noise(.03), 1500, 7000) * env(.03, .0005, .006), g * .9), (t, sweep(180, 90, .07) * env(.07, .001, .02), g * .7)]
		t += R(.13, .16)
	for i in range(7):   # thread pulled tight through a hole
		out.append((t + i * .028, band(noise(.012), 2200, 6500) * env(.012, .0005, .003), .5 + i * .05))
	out += [(t + .22, pluck(R(280, 330), .4, .8), .7), (t + .22, wood_knock(880, .2), .5)]
	return lay(1.1, *out)
def ui_move(): return lay(.2, (0, wood_knock(R(1150, 1260), .18), .7), (0, band(noise(.01), 3000, 9000) * env(.01, .0003, .002), .4))
def ui_accept(): return lay(.55, (0, wood_knock(780, .2), .6), (0, chime(587.3, .4), .35), (.07, wood_knock(1170, .2), .5), (.07, chime(880, .45), .45))
def ui_back(): return lay(.4, (0, wood_knock(900, .2), .6), (.07, wood_knock(600, .2), .7), (.07, chime(440, .3), .25))
def roll_bed(d, wobble=6):
	"""wooden wheels over dirt; periodic so that it loops"""
	t = T(d)
	x = band(noise(d), 90, 420) * 1.6 + band(noise(d), 500, 1500) * .35
	x *= .75 + .25 * np.sin(2 * np.pi * wobble * t) * (1 + .3 * np.sin(2 * np.pi * 2 * t))
	x += grains(d, 46, lambda: wood_knock(R(300, 900), .06) * R(.03, .22))
	x += grains(d, 60, lambda: band(noise(.007), 2000, 7000) * env(.007, .0004, .002) * R(.1, .5))
	return x
def circular(x, d):
	"""crossfade the surplus over the head to make a loop of d seconds"""
	n = int(d * SR); k = len(x) - n
	f = np.linspace(0, np.pi / 2, k)
	y = x[:n].copy()
	y[:k] = y[:k] * np.sin(f) + x[n:] * np.cos(f)
	return y
def cart_roll(): return roll_bed(1.1) * bump(1.1, .3, .7)
def cart_roll_loop(): return circular(roll_bed(4.4), 4.0)
def boost():
	k = R(.95, 1.06)
	return lay(1.15, (0, pluck(98 * k, .5, 1.0), 1.0), (.02, moving(noise(.9), 380 * k, 3200 * k, .6) * bump(.9, .35, 1.4), 2.0), (.03, sweep(110 * k, 440 * k, .55, .6) * bump(.55, .3), .4),
		(.03, grains(.5, 45, lambda: wood_knock(R(500, 900), .05) * .3), .8))
def sticky():
	k, d = R(.88, 1.12), .5
	pops = grains(d, 48, lambda: sweep(R(280, 600) * k, R(700, 1500) * k, .022) * bump(.022, .3) * R(.3, 1), lambda p: 1 - .6 * p)
	return lay(.6, (0, moving(noise(d), 900 * k, 260 * k, .5) * bump(d, .2), 1.8), (0, pops, .6), (0, sweep(190 * k, 80 * k, .2) * env(.2, .005, .06), .8))
def orchestra_note(parts, d, tail):
	from orchestra import Score
	s = Score(d + tail, 3); q = s.section(0.01, 60, 0)
	for part, at, dur, p, v in parts: q.note(part, at, dur, p, v)
	return s.render(room=.7, decay=1.1).mean(1) * 3
def countdown(): return orchestra_note([("taiko", 0, .5, "D3", 112), ("timpani", 0, .4, "D3", 96), ("woodblock", 0, .3, "D5", 90), ("pizz", 0, .3, "D4", 100)], .3, .5)
def go(): return orchestra_note([("taiko", 0, .8, "D3", 124), ("kit", 0, 1, 49, 86), ("timpani", 0, .5, "D3", 112), ("trumpets", 0, .7, "D5", 116), ("trumpets", 0, .7, "A4", 112), ("horns", 0, .7, "F#4", 112), ("horns", 0, .7, "D4", 112), ("woodblock", 0, .3, "D6", 100)], .8, 1.0)
def horn():
	k = {0: ("D3", "A3"), 1: ("C3", "G3")}[int(rng.integers(2))]
	return orchestra_note([("horns", 0, .4, k[0], 112), ("horns", .42, 1.5, k[1], 120), ("trombones", .42, 1.5, k[0], 100), ("tuba", .42, 1.5, k[0], 80)], 1.95, .9)
def clash():
	f = R(900, 1250)
	shell = modes(f * np.array([1, 1.47, 2.09, 2.76, 3.4, 4.6]), [.11, .09, .07, .05, .04, .02], [1, .8, .7, .5, .4, .3], .5)
	return soft(lay(.6, (0, shell, .5), (0, wood_knock(R(300, 420)), .9), (0, band(noise(.04), 1500, 9000) * env(.04, .0004, .007), 1.5), (R(.05, .09), moving(noise(.16), 5000, 2200, .4) * bump(.16, .2), .7)), 1.5)
def rain_bed(d):
	"""leaves overhead: hiss, plus drops of three sizes"""
	x = band(noise(d), 1400, 9000, 1) * .35 + band(noise(d), 300, 1200, 1) * .15
	x += grains(d, 240, lambda: band(noise(.008), R(2000, 4500), 11000) * env(.008, .0003, .0015) * rng.pareto(3) * .7)
	x += grains(d, 34, lambda: sweep(R(700, 1500), R(300, 600), .03) * env(.03, .001, .007) * R(.05, .35))
	return x + grains(d, 5, lambda: lay(.12, (0, wood_knock(R(180, 340), .1), .35), (0, band(noise(.05), 800, 5000) * env(.05, .001, .01), .5)))
def rain(): return rain_bed(5.0) * np.interp(T(5.0), (0, 1, 3.6, 5), (0, 1, 1, 0))
def bubble(f, d=.07): return sweep(f, f * R(1.5, 2.3), d) * env(d, .004, .018)
def splash():
	k = R(.88, 1.15)
	drops = grains(.8, 42, lambda: bubble(R(500, 1500) * k, R(.03, .07)) * R(.1, .6), lambda p: (1 - p) ** 1.4)
	return lay(1.1, (0, sweep(160 * k, 60, .16) * env(.16, .003, .05), 1.0), (0, moving(noise(.6), 1100 * k, 3600 * k, .9) * env(.6, .012, .12), 2.0), (.04, high(noise(.6), 3000) * env(.6, .05, .13), .7), (.07, drops, .9))
def crowd_bed(d, excitement=1.0):
	"""many small throats: each a short formant call with its own pitch"""
	def call():
		n, f = R(.25, .7), R(260, 620) * (1 + .2 * excitement)
		p = f * np.interp(T(n) / n, (0, .3, 1), (R(.8, 1), R(1.1, 1.35), R(.7, 1)))
		fm = ((R(650, 900), 1), (R(1100, 1500), .7), (R(2500, 3300), .3))
		return voice_like(p, n, fm, .15) * bump(n, R(.15, .4), .8) * R(.1, .4)
	x = grains(d, 34 * excitement, call)
	x += band(noise(d), 500, 2200, 1) * .25 * (1 + .5 * low(rng.normal(size=int(d * SR)), 3) * 20)
	return x + grains(d, 30 * excitement, lambda: band(noise(.012), 1200, 6000) * env(.012, .0005, .003) * R(.1, .5))
def crowd(): return air(crowd_bed(3.6, 1.3) * np.interp(T(3.6), (0, .35, 1.6, 3.6), (0, 1, .85, 0)) ** 1.3, .25, .4)
def click(f): return modes([f, f * 1.7, f * 2.6], [.004, .003, .002], [1, .6, .4], .02, .05)
def chitter():
	out, t, f = [], 0, R(1500, 2300)
	for _ in range(int(rng.integers(2, 5))):
		rate = R(34, 52)
		for i in range(int(rng.integers(4, 9))):
			out.append((t, click(f * R(.94, 1.06) * (1 + i * .02)), R(.6, 1))); t += 1 / rate
		t += R(.04, .09)
	return lay(t + .06, *out)
def creature_hiss():
	k, d = R(.85, 1.12), R(.9, 1.15)
	x = moving(noise(d), 2600 * k, 5200 * k, .9) * 1.6 + band(noise(d), 5000, 11000) * .5
	x *= (.65 + .35 * np.sign(np.sin(2 * np.pi * np.cumsum(np.linspace(48, 26, len(x))) / SR))) if rng.random() < .5 else 1
	low_growl = voice_like(np.linspace(74, 52, len(x)) * k, d, ((210, 1), (480, .7), (1100, .25)), .6)
	return (low(x, 11000) + low_growl * .8) * bump(d, .22, .9)
def creature_hit():
	k = R(.88, 1.12)
	d = .3
	yelp = voice_like(np.linspace(420, 170, int(d * SR)) * k, d, ((900, 1), (2100, .8), (3900, .4)), .8) * bump(d, .08, 1.2)
	crack = modes(k * np.array([640, 1130, 1810, 2700]), [.03, .02, .014, .01], [1, .8, .6, .5], .15)
	return soft(lay(.5, (0, crack, .9), (0, sweep(180 * k, 52, .18) * env(.18, .001, .05), 1.3), (0, band(noise(.05), 700, 5000) * env(.05, .0004, .01), 1.3), (.03, yelp, 1.0)), 1.5)


# id: (variants, momentary loudness target)
LIST = {"footstep": (6, -30), "jump": (3, -25), "land": (3, -23), "staff_swing": (4, -23), "hit": (5, -17), "hurt": (4, -18),
	"pickup": (3, -21), "craft": (3, -20), "ui_move": (3, -28), "ui_accept": (1, -23), "ui_back": (1, -25), "cart_roll": (4, -25),
	"boost": (2, -18), "sticky": (3, -19), "countdown": (1, -17), "go": (1, -15), "horn": (2, -17), "clash": (5, -18),
	"rain": (2, -26), "splash": (3, -19), "crowd": (3, -20), "chitter": (6, -24), "creature_hiss": (4, -19), "creature_hit": (4, -17),
	"cart_roll_loop": (1, -25)}


def main():
	global rng
	for name in sys.argv[1:] or LIST:
		count, target = LIST[name]
		loop = name.endswith("_loop")
		for i in range(1, count + 1):
			rng = np.random.default_rng(zlib.crc32(name.encode()) + i)
			x = globals()[name]()
			if name in ("horn",) : x = x
			elif not loop and name not in ("rain", "crowd", "countdown", "go", "ui_move"):
				x = air(x)
			assert np.isfinite(x).all()
			if not loop:
				x = high(x, 35)
				x[-int(.015 * SR):] *= np.linspace(1, 0, int(.015 * SR))
			# loudest 400 ms window, padding very short sounds
			loud = m.blocks(np.pad(x, (0, max(0, int(.4 * SR) - len(x)))), .4, .05).max()
			x = m.limit(x * 10 ** ((target - loud) / 20), -2, wrap=loop)
			m.export(x, "sfx/%s.ogg" % (name if count == 1 else "%s_%d" % (name, i)), 3, loop)


if __name__ == "__main__":
	import foley, pigeon
	bank = foley.recipes(sys.modules[__name__])
	bird = pigeon.recipes(sys.modules[__name__])
	for key, (fn, count, level) in bank.items():
		globals()[key] = fn
		LIST[key] = (count, level)
	for key, (fn, count, level) in bird.items():
		globals()[key] = fn
		LIST[key] = (count, level)
	if sys.argv[1:] == ["--pigeon"]:
		sys.argv[1:] = list(bird)
	if sys.argv[1:] == ["--foley"]:
		sys.argv[1:] = list(bank)
	main()
