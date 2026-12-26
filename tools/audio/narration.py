#!/usr/bin/env python3
"""Record the opening narration in docs/NARRATION.md with stock voices of Kokoro (Apache 2.0).

  narration.py MODELS audition [voice …]   each voice mixed over the score: docs/handoff/auditions/
  narration.py MODELS final                the chosen voice: assets/audio/voice/opening_<n>.ogg

MODELS is a folder holding kokoro-v1.0.onnx and voices-v1.0.bin from
https://github.com/thewh1teagle/kokoro-onnx/releases/tag/model-files-v1.0
Speech is never sped up to fit: a line longer than its window is reported so the cue can move."""
import os, re, subprocess, sys, tempfile
import numpy as np
import soundfile as sf
from kokoro_onnx import Kokoro
from scipy.signal import butter, resample_poly, sosfilt
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mastering as m

RATE = 24000
FINAL = "heart"
# Pace of single lines
PACES = {2: .98, 3: 1.0, 7: .9, 8: .92, 11: .98, 12: .9, 13: .96}
# name: (stock voice, default pace, {line: pace})
VOICES = {
	"heart": ("af_heart", .95, {**PACES, 1: .91, 7: .94}),
	"bella": ("af_bella", .97, {n: p + .02 for n, p in PACES.items()}),
	"sarah": ("af_sarah", .95, PACES),
}
# Lines spoken more quietly, in dB
QUIET = {6: -1, 7: -2, 8: -2, 12: -1}
DUCK, ATTACK, RELEASE = 9.0, .25, .9     # as in src/audio/audio_director.gd


def script():
	doc = open(os.path.join(m.ROOT, "docs/NARRATION.md")).read()
	rows = re.findall(r"^\| (\d+) \| ([\d.]+) \| ([\d.]+) \| (.*?) \|\s*$", doc, re.M)
	return [(int(n), float(cue), float(window), text) for n, cue, window, text in rows]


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


def record(models, name):
	stock, default, paces = VOICES[name]
	reader = Kokoro(models + "/kokoro-v1.0.onnx", models + "/voices-v1.0.bin")
	for n, cue, window, text in script():
		x = polish(trim(reader.create(text, voice=stock, speed=paces.get(n, default), lang="en-us")[0]), QUIET.get(n, 0))
		takes = os.path.join(m.ROOT, "build/audio/takes")
		os.makedirs(takes, exist_ok=True)
		sf.write(os.path.join(takes, "%s_%d.wav" % (name, n)), x, m.SR)
		if len(x) / m.SR > window:
			print("line %d runs %.2f s in a %.1f s window: move the cue" % (n, len(x) / m.SR, window))
		yield n, cue, x


def audition(models, name):
	"""The whole opening as the player hears it: score, ducking, voice (no effects or ambience)."""
	music, _ = sf.read(os.path.join(m.OUT, "music/opening.ogg"))
	music = music[:150 * m.SR]
	voice, speaking = np.zeros(len(music)), np.zeros(len(music), bool)
	for n, cue, x in record(models, name):
		i = int(cue * m.SR)
		voice[i:i + len(x)] += x
		speaking[i:i + len(x)] = True
	step = 441
	duck, level = np.zeros(len(music) // step + 1), 0.0
	for i, on in enumerate(speaking[::step]):
		level = min(DUCK, level + DUCK * .01 / ATTACK) if on else max(0, level - DUCK * .01 / RELEASE)
		duck[i] = level
	gain = 10 ** (-np.interp(np.arange(len(music)), np.arange(len(duck)) * step, duck) / 20)
	mix = m.limit(music * gain[:, None] + voice[:, None], -1)
	out = os.path.join(m.ROOT, "docs/handoff/auditions")
	os.makedirs(out, exist_ok=True)
	with tempfile.NamedTemporaryFile(suffix=".wav") as f:
		sf.write(f.name, mix, m.SR)
		subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", f.name, "-c:a", "libvorbis", "-q:a", "2",
			os.path.join(out, "audition_%s.ogg" % name)], check=True)
		if os.environ.get("ANT_LISTEN"):     # also an mp3 copy, for players without Vorbis
			subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", f.name, "-b:a", "160k",
				os.path.join(os.environ["ANT_LISTEN"], "audition_%s.mp3" % name)], check=True)
	print("audition", name)


def main():
	models, job, names = sys.argv[1], sys.argv[2], sys.argv[3:]
	if job == "audition":
		for name in names or VOICES:
			audition(models, name)
	else:
		for n, _, x in record(models, FINAL):
			m.export(x, "voice/opening_%d.ogg" % n, 5)


if __name__ == "__main__":
	main()
