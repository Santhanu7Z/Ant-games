#!/usr/bin/env python3
"""Render the opening narration from docs/NARRATION.md with Kokoro (Apache 2.0).

  narration.py MODEL_DIR [narration.md] [line numbers…]

MODEL_DIR holds kokoro-v1.0.onnx and voices-v1.0.bin from
https://github.com/thewh1teagle/kokoro-onnx/releases/tag/model-files-v1.0
Lines are never stretched past their window: pauses are tightened first, then the
reading is sped up slightly; anything still too long is reported and not written."""
import os, re, sys
import numpy as np
from scipy.signal import butter, resample_poly, sosfilt
from kokoro_onnx import Kokoro
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mastering as m

VOICE, PACE, FASTEST = "bm_george", .93, 1.2
RATE = 24000
# Lines split across picture cuts: fragment start times inside the line
CUTS = {18: (0, 1.85, 4.05)}
# Spelling that reads correctly aloud
SAY = {"leafcutters": "leaf-cutters", "Vale is": "Vayl is"}


def trim(x, floor=.006):
	loud = np.flatnonzero(np.abs(x) > floor)
	return x[max(0, loud[0] - int(.012 * RATE)):loud[-1] + int(.09 * RATE)]


def tighten(x, longest):
	"""Shorten pauses inside a line to at most `longest` seconds."""
	quiet = np.convolve(np.abs(x), np.ones(480) / 480, "same") < .006
	keep, run = np.ones(len(x), bool), 0
	for i, q in enumerate(quiet):
		run = run + 1 if q else 0
		if run > longest * RATE:
			keep[i] = False
	return x[keep]


def say(kokoro, text, room):
	for a, b in SAY.items():
		text = text.replace(a, b)
	text = text.strip("“”").replace("”", "").replace("“", "")
	for pace in (PACE, .97, 1.02, 1.08, 1.13, FASTEST):
		x = trim(kokoro.create(text, voice=VOICE, speed=float(pace), lang="en-gb")[0])
		for pause in (.45, .32, .24):
			y = tighten(x, pause)
			if len(y) / RATE <= room:
				return y, pace
	return None, len(y) / RATE


def polish(x):
	"""Close, warm and dry, with a trace of room."""
	x = resample_poly(x, 147, 80)
	x = sosfilt(butter(2, 70, "high", fs=m.SR, output="sos"), x)
	x += .22 * sosfilt(butter(1, (110, 260), "band", fs=m.SR, output="sos"), x)
	hiss = sosfilt(butter(2, (5200, 9500), "band", fs=m.SR, output="sos"), x)
	x -= .3 * hiss
	x = m.compress(x * 10 ** ((-19 - m.lufs(x)) / 20), -24, 2.2, .08)
	return m.limit(x * 10 ** ((-17 - m.lufs(x)) / 20), -2)


def main():
	models = sys.argv[1]
	doc = sys.argv[2] if len(sys.argv) > 2 else os.path.join(m.ROOT, "docs/NARRATION.md")
	only = {int(a) for a in sys.argv[3:]}
	kokoro = Kokoro(os.path.join(models, "kokoro-v1.0.onnx"), os.path.join(models, "voices-v1.0.bin"))
	for n, cue, window, text in re.findall(r"^\| (\d+) \| ([\d.]+) \| ([\d.]+) \| (.*?) \|\s*$", open(doc).read(), re.M):
		n, window = int(n), float(window)
		if only and n not in only:
			continue
		if n in CUTS:
			out, parts = np.zeros(int(window * RATE)), re.findall(r"[^.]+\.", text)
			for i, (at, part) in enumerate(zip(CUTS[n], parts)):
				end = CUTS[n][i + 1] if i + 1 < len(parts) else window
				x, pace = say(kokoro, part.strip(), end - at - .1)
				if x is None:
					raise SystemExit("line %d does not fit its cuts" % n)
				out[int(at * RATE):int(at * RATE) + len(x)] += x
			x = trim(out)
		else:
			x, pace = say(kokoro, text, window - .03)
		if x is None:
			print("line %d is too long: %.2f s for a %.1f s window" % (n, pace, window))
			continue
		print("pace %.2f" % pace, end="  ")
		m.export(polish(x), "voice/opening_%d.ogg" % n, 5)


main()
