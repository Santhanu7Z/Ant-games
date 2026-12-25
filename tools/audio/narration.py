#!/usr/bin/env python3
"""Record the opening narration in docs/NARRATION.md with synthetic voices.

  narration.py MODELS audition [voice …]   each voice mixed over the score: docs/handoff/auditions/
  narration.py MODELS final                the chosen voice: assets/audio/voice/opening_<n>.ogg

MODELS is a folder holding
  kokoro-v1.0.onnx, voices-v1.0.bin   https://github.com/thewh1teagle/kokoro-onnx/releases/tag/model-files-v1.0
  sherpa-onnx-pocket-tts-2026-01-26/  https://github.com/k2-fsa/sherpa-onnx/releases/tag/tts-models
Speech is never sped up to fit: a line longer than its window is reported so the cue can move."""
import os, re, subprocess, sys, tempfile
import numpy as np
import soundfile as sf
from scipy.signal import butter, resample_poly, sosfilt
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mastering as m

RATE = 24000
FINAL = "heart"
# voice: (engine, stock voice, default setting, {line: setting}). The setting is the pace
# for Kokoro and the random seed (which take) for Pocket TTS.
PACES = {2: .98, 3: 1.0, 7: .9, 8: .92, 11: .98, 12: .9, 13: .96}
VOICES = {
	"heart": ("kokoro", "af_heart", .95, PACES),
	"bella": ("kokoro", "af_bella", .97, {n: p + .02 for n, p in PACES.items()}),
	"sarah": ("kokoro", "af_sarah", .95, PACES),
	"linked": ("pocket", "af_heart", 1, {}),
}
# Lines spoken more quietly, in dB
QUIET = {6: -1, 7: -2, 8: -2, 12: -1}
# What Pocket TTS hears to learn its timbre: a synthetic Kokoro voice, never a recording of a person
PROMPT = ("Okay, so here's the thing nobody tells you about wheels. They're only as good as the road, and we didn't have a road, "
	"we had mud. But I built it anyway, because Pip asked me to, and honestly, I'd do it again.")
DUCK, ATTACK, RELEASE = 9.0, .25, .9     # as in src/audio/audio_director.gd


def script():
	doc = open(os.path.join(m.ROOT, "docs/NARRATION.md")).read()
	rows = re.findall(r"^\| (\d+) \| ([\d.]+) \| ([\d.]+) \| (.*?) \|\s*$", doc, re.M)
	return [(int(n), float(cue), float(window), text) for n, cue, window, text in rows]


class Kokoro:
	def __init__(self, models, voice):
		from kokoro_onnx import Kokoro as Model
		self.voice, self.model = voice, Model(models + "/kokoro-v1.0.onnx", models + "/voices-v1.0.bin")

	def say(self, text, pace):
		return self.model.create(text, voice=self.voice, speed=float(pace), lang="en-us")[0]


class Pocket:
	def __init__(self, models, voice):
		import sherpa_onnx as so
		p = models + "/sherpa-onnx-pocket-tts-2026-01-26/"
		files = dict(lm_flow="lm_flow.onnx", lm_main="lm_main.onnx", encoder="encoder.onnx", decoder="decoder.onnx",
			text_conditioner="text_conditioner.onnx", vocab_json="vocab.json", token_scores_json="token_scores.json")
		pocket = so.OfflineTtsPocketModelConfig(**{k: p + v for k, v in files.items()})
		self.so, self.model = so, so.OfflineTts(so.OfflineTtsConfig(model=so.OfflineTtsModelConfig(num_threads=2, pocket=pocket)))
		self.prompt = Kokoro(models, voice).say(PROMPT, 1.0).astype("f4")

	def say(self, text, seed):
		g = self.so.GenerationConfig()
		g.reference_audio, g.reference_sample_rate, g.num_steps, g.extra = self.prompt, RATE, 10, {"seed": str(seed)}
		x = np.asarray(self.model.generate(text, g).samples)
		return breathe(trim(x), len(re.findall(r"[.?!] ", text)))


def trim(x, floor=.006):
	loud = np.flatnonzero(np.abs(x) > floor)
	return x[max(0, loud[0] - int(.012 * RATE)):loud[-1] + int(.09 * RATE)]


def breathe(x, sentences, gap=.42):
	"""Pocket TTS hardly stops between sentences: widen its longest pauses, one per sentence break."""
	quiet = np.convolve(np.abs(x), np.ones(480) / 480, "same") < .008
	edges = np.flatnonzero(np.diff(np.r_[0, quiet.astype(int), 0]))
	runs = sorted(zip(edges[::2], edges[1::2]), key=lambda r: r[0] - r[1])
	runs = [r for r in runs if r[0] > 0 and r[1] < len(x)][:sentences]
	for a, b in sorted(runs, reverse=True):
		x = np.insert(x, (a + b) // 2, np.zeros(max(0, int(gap * RATE) - (b - a))))
	return x


def polish(x, gain):
	"""Close and dry: rumble out, sibilance eased, light levelling."""
	x = resample_poly(x, 147, 80)
	x = sosfilt(butter(2, 80, "high", fs=m.SR, output="sos"), x)
	x -= .25 * sosfilt(butter(2, (5500, 9500), "band", fs=m.SR, output="sos"), x)
	x = m.compress(x * 10 ** ((-19 - m.lufs(x)) / 20), -24, 1.8, .1)
	return m.limit(x * 10 ** ((-17 + gain - m.lufs(x)) / 20), -2)


def record(models, name):
	engine, stock, default, settings = VOICES[name]
	reader = {"kokoro": Kokoro, "pocket": Pocket}[engine](models, stock)
	for n, cue, window, text in script():
		x = polish(trim(reader.say(text, settings.get(n, default))), QUIET.get(n, 0))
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
