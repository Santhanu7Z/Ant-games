#!/usr/bin/env python3
"""Record the opening narration in docs/NARRATION.md with a stock voice of Kokoro (Apache 2.0).

  narration.py MODELS final [n …]   record all lines, or some: assets/audio/voice/opening_<n>.ogg
  narration.py - preview OUT        the recorded lines over the score at final levels (mp3 or ogg)

MODELS is a folder holding kokoro-v1.0.onnx and voices-v1.0.bin from
https://github.com/thewh1teagle/kokoro-onnx/releases/tag/model-files-v1.0
Speech is never sped up to fit. `preview` prints every line's start, length and gap."""
import os, re, subprocess, sys, tempfile
import numpy as np
import soundfile as sf
from scipy.signal import butter, resample_poly, sosfilt
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mastering as m

RATE = 24000
VOICE, PACE = "af_bella", .97
PACES = {6: .94, 7: .92}
# Level of single lines in dB. Line 6 is raised because it sits on the loudest music
LEVEL = {6: 2, 7: -2}
# Start of each line in seconds, set from the recorded lengths
CUES = {1: 6.0, 2: 30.4, 3: 42.6, 4: 58.4, 5: 68.4, 6: 77.2, 7: 89.6, 8: 95.3, 9: 107.9, 10: 116.4, 11: 124.8, 12: 132.4, 13: 139.6, 14: 143.9}
DUCK, ATTACK, RELEASE = 9.0, .25, .9     # as in src/audio/audio_director.gd


def script():
	doc = open(os.path.join(m.ROOT, "docs/NARRATION.md")).read()
	return [(int(n), text) for n, text in re.findall(r"^\| (\d+) \| (.*?) \|\s*$", doc, re.M)]


def trim(x, floor=.006):
	loud = np.flatnonzero(np.abs(x) > floor)
	return x[max(0, loud[0] - int(.012 * RATE)):loud[-1] + int(.09 * RATE)]


def polish(x, gain):
	"""Close and dry: rumble out, sibilance eased, light levelling."""
	x = resample_poly(x, 147, 80)
	x = sosfilt(butter(2, 80, "high", fs=m.SR, output="sos"), x)
	x -= .25 * sosfilt(butter(2, (5500, 9500), "band", fs=m.SR, output="sos"), x)
	x = m.compress(x * 10 ** ((-19 - m.lufs(x)) / 20), -24, 1.8, .1)
	return m.limit(x * 10 ** ((-17 + gain - m.lufs(x)) / 20), -2)


def final(models, only):
	from kokoro_onnx import Kokoro
	reader = Kokoro(models + "/kokoro-v1.0.onnx", models + "/voices-v1.0.bin")
	for n, text in script():
		if not only or n in only:
			x = reader.create(text, voice=VOICE, speed=PACES.get(n, PACE), lang="en-us")[0]
			m.export(polish(trim(x), LEVEL.get(n, 0)), "voice/opening_%d.ogg" % n, 5)


def preview(out):
	"""The whole opening as the player hears it: score, ducking, voice (no effects or ambience)."""
	music, _ = sf.read(os.path.join(m.OUT, "music/opening.ogg"))
	voice, speaking = np.zeros(len(music)), np.zeros(len(music), bool)
	lines = [n for n, _ in script()]
	for n in lines:
		x, _ = sf.read(os.path.join(m.OUT, "voice/opening_%d.ogg" % n))
		i, end = int(CUES[n] * m.SR), CUES[n] + len(x) / m.SR
		voice[i:i + len(x)] += x
		speaking[i:i + len(x)] = True
		print("| %d | %.1f | %.2f | %.2f |  then %.2f s" % (n, CUES[n], len(x) / m.SR, end, CUES.get(n + 1, 150) - end))
	step = 441
	duck, level = np.zeros(len(music) // step + 1), 0.0
	for i, on in enumerate(speaking[::step]):
		level = min(DUCK, level + DUCK * .01 / ATTACK) if on else max(0, level - DUCK * .01 / RELEASE)
		duck[i] = level
	gain = 10 ** (-np.interp(np.arange(len(music)), np.arange(len(duck)) * step, duck) / 20)
	with tempfile.NamedTemporaryFile(suffix=".wav") as f:
		sf.write(f.name, m.limit(music * gain[:, None] + voice[:, None], -1), m.SR)
		subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", f.name, "-q:a", "3", out], check=True)


if __name__ == "__main__":
	if sys.argv[2] == "final":
		final(sys.argv[1], {int(n) for n in sys.argv[3:]})
	else:
		preview(sys.argv[3])
