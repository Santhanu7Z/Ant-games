"""Small score language and sampled-orchestra renderer.

Notes are placed in seconds (via Section, which knows its tempo), written to one
MIDI stem per part, rendered dry by FluidSynth and mixed here with panning,
tone shaping and a synthetic concert-hall reverb.
"""
import os, re, struct, subprocess, tempfile
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

SR = 44100
SOUNDFONT = os.environ.get("ANT_SOUNDFONT", "/usr/share/sounds/sf2/FluidR3_GM.sf2")
STEPS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}

# name: (bank, program, pan -1..1, gain dB, reverb send, high-shelf dB)
INSTRUMENTS = {
	"piccolo": (0, 72, .15, -5, .38, -2), "flute": (0, 73, .12, 0, .38, -1),
	"oboe": (0, 68, .18, -2, .36, -2), "horn_eng": (0, 69, .2, -1, .38, -2),
	"clarinet": (0, 71, -.15, 0, .34, -1), "bassoon": (0, 70, .22, 0, .32, -1),
	"horns": (0, 60, -.35, 1, .5, -2), "trumpets": (0, 56, .3, -3, .42, -3),
	"trombones": (0, 57, .4, -1, .42, -3), "tuba": (0, 58, .45, 0, .36, -2),
	"brass": (0, 61, .1, -4, .42, -3),
	"violins": (0, 48, -.42, 0, .42, -2), "violins2": (0, 49, -.18, -1, .44, -3),
	"violas": (0, 48, .15, -1, .42, -3), "celli": (0, 48, .38, 1, .4, -3),
	"basses": (0, 49, .48, 1, .34, -4), "tremolo": (0, 44, -.2, -1, .42, -2),
	"solo_violin": (0, 40, -.3, -2, .42, -5), "solo_cello": (0, 42, .3, 1, .42, -3),
	"solo_bass": (0, 43, .5, 1, .3, -3),
	"pizz": (0, 45, -.1, 1, .34, 0), "pizz_low": (0, 45, .35, 2, .32, 0),
	"harp": (0, 46, -.5, 2, .42, 0), "guitar": (0, 24, -.35, 1, .26, 0),
	"banjo": (0, 105, .4, -4, .24, -2), "fiddle": (0, 110, -.25, -4, .3, -3),
	"celesta": (0, 8, .3, 0, .45, 0), "glock": (0, 9, .35, -7, .45, -1),
	"musicbox": (0, 10, .1, -2, .5, 0), "vibes": (0, 11, .25, -3, .45, 0),
	"marimba": (0, 12, .3, 1, .3, 0), "xylophone": (0, 13, .4, -5, .3, -1),
	"kalimba": (0, 108, -.3, 0, .32, 0), "bells": (0, 14, -.4, -2, .55, 0),
	"choir": (0, 52, 0, -2, .6, -3), "oohs": (0, 53, 0, -3, .6, -3),
	"timpani": (0, 47, -.1, 3, .42, 0), "taiko": (0, 116, .05, 3, .4, 0),
	"toms": (0, 117, -.25, 0, .36, 0), "woodblock": (0, 115, .4, -6, .3, 0),
	"kit": (128, 48, 0, 1, .4, 0), "ocarina": (0, 79, .1, -4, .42, 0),
}


def db(x):
	return 10 ** (x / 20)


def pitch(s):
	m = re.fullmatch(r"([A-G])([#b]*)(-?\d)", s)
	if not m:
		raise ValueError("bad pitch " + s)
	return STEPS[m[1]] + m[2].count("#") - m[2].count("b") + 12 * (int(m[3]) + 1)


QUALITY = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "maj7": (0, 4, 7, 11),
	"add9": (0, 4, 7, 14), "madd9": (0, 3, 7, 14), "sus4": (0, 5, 7), "sus2": (0, 2, 7), "dim": (0, 3, 6),
	"dim7": (0, 3, 6, 9), "aug": (0, 4, 8), "5": (0, 7), "6": (0, 4, 7, 9), "m6": (0, 3, 7, 9), "7sus4": (0, 5, 7, 10)}


def chord(sym):
	"""'F#m7/A' -> (bass pitch class, [pitch classes])"""
	top, _, bass = sym.partition("/")
	m = re.fullmatch(r"([A-G][#b]?)(.*)", top)
	root = pitch(m[1] + "0") % 12
	pcs = [(root + i) % 12 for i in QUALITY[m[2]]]
	return (pitch(bass + "0") % 12 if bass else root), pcs


def near(pc, centre):
	"""pitch of class pc closest to centre"""
	d = (pc - centre) % 12
	return centre + (d if d <= 6 else d - 12)


def voicing(sym, previous, low, high, count):
	"""Smoothly voice-led notes for a chord inside [low, high]."""
	_, pcs = chord(sym)
	pool = [p for p in range(low, high + 1) if p % 12 in pcs]
	if not previous:
		centre = (low + high) / 2
		start = min(range(len(pool) - count + 1), key=lambda i: abs(np.mean(pool[i:i + count]) - centre))
		return pool[start:start + count]
	best = None
	for i in range(len(pool) - count + 1):
		v = pool[i:i + count]
		if len({p % 12 for p in v}) < min(count, len(set(pcs)), 3):
			continue
		cost = sum(abs(a - b) for a, b in zip(v, previous))
		if best is None or cost < best[0]:
			best = (cost, v)
	return best[1] if best else pool[:count]


class Score:
	def __init__(self, length, seed=1):
		self.length = length
		self.rng = np.random.default_rng(seed)
		self.notes = {}   # part -> [(t, dur, pitch, vel)]
		self.dyn = {}     # part -> [(t, 0..127)]
		self.gain = {}    # part -> extra dB

	def section(self, t0, bpm, loose=1.0):
		return Section(self, t0, 60.0 / bpm, loose)

	def add(self, part, t, dur, p, vel, loose):
		if part not in INSTRUMENTS:
			raise ValueError(part)
		self.notes.setdefault(part, []).append(
			(max(0, t + self.rng.normal(0, .007) * loose), max(.03, dur), int(p),
			 int(np.clip(vel + self.rng.normal(0, 3), 8, 127))))

	# --- rendering
	def _midi(self, part):
		bank, prog = INSTRUMENTS[part][:2]
		ch = 9 if bank == 128 else 0
		ev = [(0, 0, bytes([0xC0 | ch, prog])), (0, 0, bytes([0xB0 | ch, 7, 110]))]
		notes = sorted(self.notes[part])
		last = {}
		for i, (t, d, p, v) in enumerate(notes):   # avoid a note cutting its own repeat
			if p in last and notes[last[p]][0] + notes[last[p]][1] > t - .012:
				j = last[p]
				notes[j] = (notes[j][0], max(.02, t - .012 - notes[j][0]), p, notes[j][3])
			last[p] = i
		for t, d, p, v in notes:
			ev.append((int(t * 1000), 2, bytes([0x90 | ch, p, v])))
			ev.append((int((t + d) * 1000), 1, bytes([0x80 | ch, p, 0])))
		curve = sorted(self.dyn.get(part, [(0, 100)]))
		ts = np.arange(0, self.length, .04)
		vals = np.interp(ts, [c[0] for c in curve], [c[1] for c in curve]).round().astype(int)
		prev = -1
		for t, v in zip(ts, vals):
			if v != prev:
				ev.append((int(t * 1000), 0, bytes([0xB0 | ch, 11, int(np.clip(v, 0, 127))])))
				prev = v
		ev.sort(key=lambda e: (e[0], e[1]))
		out, now = bytearray(b"\x00\xff\x51\x03\x07\xa1\x20"), 0   # 120 bpm, 500 ppq: 1 tick = 1 ms
		for t, _, data in ev:
			out += varlen(t - now) + data
			now = t
		out += varlen(max(0, int(self.length * 1000) - now)) + b"\xff\x2f\x00"
		return b"MThd" + struct.pack(">IHHH", 6, 0, 1, 500) + b"MTrk" + struct.pack(">I", len(out)) + bytes(out)

	def _stem(self, part):
		with tempfile.TemporaryDirectory() as d:
			open(d + "/s.mid", "wb").write(self._midi(part))
			subprocess.run(["fluidsynth", "-ni", "-q", "-R", "0", "-C", "0", "-r", str(SR), "-g", "0.5",
				"-T", "raw", "-O", "float", "-F", d + "/s.raw", SOUNDFONT, d + "/s.mid"],
				check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
			x = np.fromfile(d + "/s.raw", "<f4").reshape(-1, 2).astype(np.float64)
		n = int(self.length * SR)
		x = np.pad(x[:n], ((0, max(0, n - len(x))), (0, 0)))
		return x

	def render(self, room=1.0, decay=2.1):
		"""Mix all stems. Returns stereo float array of self.length seconds."""
		n = int(self.length * SR)
		dry, wet = np.zeros((n, 2)), np.zeros((n, 2))
		parts = list(self.notes)
		with ThreadPoolExecutor(2) as pool:
			for part, x in zip(parts, pool.map(self._stem, parts)):
				_, _, pan, g, send, shelf = INSTRUMENTS[part]
				if part != "kit":
					m = x.mean(1)
					ang = (pan * .8 + 1) * np.pi / 4
					side = (x[:, 0] - x[:, 1]) * .25
					x = np.stack([m * np.cos(ang) + side, m * np.sin(ang) - side], 1) * 1.414
				x = highshelf(x, 3500, shelf) * db(g + self.gain.get(part, 0))
				dry += x
				wet += x * send * room
		return dry * .8 + hall(wet, decay)


class Section:
	"""Places music relative to a start time, measured in beats."""
	def __init__(self, score, t0, spb, loose):
		self.s, self.t0, self.spb, self.loose = score, t0, spb, loose

	def at(self, beat):
		return self.t0 + beat * self.spb

	def shift(self, beats):
		return Section(self.s, self.at(beats), self.spb, self.loose)

	def note(self, part, beat, dur, p, vel):
		self.s.add(part, self.at(beat), dur * self.spb, pitch(p) if isinstance(p, str) else p, vel, self.loose)

	def mel(self, parts, beat, text, vel=80, up=0, leg=1.02, shape=6):
		"""'D5:1 E5:.5 r:1 D4+F4:2 A5:1!' ; ! accents, . after duration shortens."""
		if isinstance(parts, str):
			parts = [parts]
		toks = [t for t in text.split() if t != "|"]
		for i, tok in enumerate(toks):
			name, d = tok.split(":")
			acc, stac = d.endswith("!"), d.endswith("'")
			d = float(d.rstrip("!'"))
			if name != "r":
				arch = shape * np.sin(np.pi * (i + .5) / len(toks))
				for one in name.split("+"):
					for part in parts:
						self.note(part, beat, d * (.45 if stac else leg), pitch(one) + up, vel + arch + (14 if acc else 0))
			beat += d
		return beat

	def dyn(self, parts, *points):
		"""Expression curve: (beat, 0..127) pairs."""
		for part in ([parts] if isinstance(parts, str) else parts):
			self.s.dyn.setdefault(part, []).extend((self.at(b), v) for b, v in points)

	def pads(self, part, beat, chords, low, high, count=3, vel=70, leg=1.03):
		"""chords: 'Dm:4 Bb:4 …' sustained with smooth voice leading"""
		prev = None
		for tok in chords.split():
			if tok == "|":
				continue
			sym, d = tok.split(":")
			d = float(d)
			if sym != "r":
				prev = voicing(sym, prev, pitch(low), pitch(high), count)
				for p in prev:
					self.note(part, beat, d * leg, p, vel)
			beat += d
		return beat

	def bass(self, part, beat, chords, centre="D2", vel=80, pattern=None, leg=1.0):
		"""pattern: list of (offset, dur, 'r'|'5'|'8'|'3') per chord, or None for whole notes"""
		for tok in chords.split():
			if tok == "|":
				continue
			sym, d = tok.split(":")
			d = float(d)
			if sym != "r":
				b, pcs = chord(sym)
				root = near(b, pitch(centre))
				if not pattern:
					self.note(part, beat, d * leg, root, vel)
				else:
					for off, dur, kind in pattern:
						if off < d:
							p = {"r": root, "8": root + 12, "5": near(pcs[min(2, len(pcs) - 1)], root + 6), "3": near(pcs[1], root + 4)}[kind]
							self.note(part, beat + off, min(dur, d - off) * leg, p, vel if off == 0 else vel - 8)
			beat += d
		return beat

	def arp(self, part, beat, chords, low, high, step=.5, vel=66, order="up", dur=1.5):
		for tok in chords.split():
			if tok == "|":
				continue
			sym, d = tok.split(":")
			d = float(d)
			_, pcs = chord(sym) if sym != "r" else (0, [])
			pool = [p for p in range(pitch(low), pitch(high) + 1) if p % 12 in pcs]
			n = int(round(d / step))
			for i in range(n if pool else 0):
				m = len(pool)
				if order == "up": idx = i % m
				elif order == "down": idx = m - 1 - i % m
				elif order == "wave": idx = [*range(m), *range(m - 2, 0, -1)][i % max(1, 2 * m - 2)]
				else: idx = order[i % len(order)] % m
				# damp shortly after the harmony moves on
				self.note(part, beat + i * step, min(step * dur, d - i * step + .3), pool[idx], vel + (8 if i == 0 else 0))
			beat += d
		return beat

	def hits(self, part, beat, pattern, p, step=.25, vel=80, times=1):
		"""'X..x.g.' : X accent, x normal, g ghost"""
		levels = {"X": 18, "x": 0, "g": -24}
		pat = pattern.replace(" ", "").replace("|", "")
		for r in range(times):
			for i, c in enumerate(pat):
				if c in levels:
					self.note(part, beat + (r * len(pat) + i) * step, step * 1.6, p, vel + levels[c])
		return beat + times * len(pat) * step

	def roll(self, part, beat, dur, p, v0, v1, rate=.07):
		"""Roll with crescendo; rate in seconds"""
		n = max(2, int(dur * self.spb / rate))
		for i in range(n):
			f = i / (n - 1)
			self.note(part, beat + dur * i / n, rate * 1.7 / self.spb, p, v0 + (v1 - v0) * f ** 1.4)


def varlen(n):
	out = [n & 127]
	while n > 127:
		n >>= 7
		out.append((n & 127) | 128)
	return bytes(reversed(out))


def highshelf(x, f, gain):
	if not gain:
		return x
	lo = sosfilt(butter(1, f, "low", fs=SR, output="sos"), x, axis=0)
	return lo + (x - lo) * db(gain)


_halls = {}


def hall(x, decay=2.1, seed=5):
	"""Convolution with a synthetic hall: early reflections plus frequency-dependent tail."""
	if decay not in _halls:
		rng = np.random.default_rng(seed)
		n = int(SR * decay * 1.25)
		t = np.arange(n) / SR
		ir = np.zeros((n, 2))
		for lo, hi, scale in ((60, 300, 1.05), (300, 1200, 1.0), (1200, 4000, .72), (4000, 11000, .4)):
			band = sosfilt(butter(2, (lo, hi), "band", fs=SR, output="sos"), rng.normal(size=(n, 2)), axis=0)
			band /= np.sqrt((band ** 2).mean()) * np.sqrt(1 + lo / 500)
			ir += band * np.exp(-6.9 * t / (decay * scale))[:, None]
		ir *= np.minimum(1, t / .035)[:, None]
		for d, g in ((.013, 9), (.021, -8), (.029, 7), (.037, -6), (.047, 5)):
			ir[int(d * SR), 0] += g
			ir[int((d + .004) * SR), 1] += g
		_halls[decay] = np.pad(ir / np.sqrt((ir ** 2).sum(0)), ((int(.018 * SR), 0), (0, 0)))
	ir = _halls[decay]
	x = sosfilt(butter(1, 120, "high", fs=SR, output="sos"), x, axis=0)
	return np.stack([fftconvolve(x[:, c], ir[:, c])[:len(x)] for c in (0, 1)], 1)
