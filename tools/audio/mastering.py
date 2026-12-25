"""Loudness, limiting, seamless loops, ogg export and measurement plots."""
import os, subprocess, tempfile
import numpy as np
import soundfile as sf
from scipy.ndimage import maximum_filter1d, uniform_filter1d
from scipy.signal import butter, sosfilt, resample_poly

SR = 44100
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "audio")


def stereo(x):
	return np.repeat(x[:, None], 2, 1) if x.ndim == 1 else x


def blocks(x, size=.4, hop=.1):
	"""K-weighted block loudness (LUFS)"""
	from math import tan, pi, sqrt
	x = stereo(x)
	def biquad(b, a, y):
		return sosfilt(np.array([[*b, *a]]) / a[0], y, axis=0)
	k = tan(pi * 1681.97 / SR); q = .7071752; vh = 10 ** (3.99984 / 20); vb = vh ** .4996667
	a0 = 1 + k / q + k * k
	y = biquad([(vh + vb * k / q + k * k) / a0, 2 * (k * k - vh) / a0, (vh - vb * k / q + k * k) / a0],
		[1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0], x)
	k = tan(pi * 38.1355 / SR); q = .5003270; a0 = 1 + k / q + k * k
	y = biquad([1, -2, 1], [1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0], y)
	p = np.concatenate([[0], np.cumsum((y ** 2).sum(1))])
	n, h = int(size * SR), int(hop * SR)
	if len(y) < n:
		return np.array([-0.691 + 10 * np.log10(max(p[-1] / len(y), 1e-12))])
	i = np.arange(0, len(y) - n + 1, h)
	return -0.691 + 10 * np.log10(np.maximum((p[i + n] - p[i]) / n, 1e-12))


def lufs(x):
	b = blocks(x)
	b = b[b > -70]
	if not len(b):
		return -99.0
	mean = lambda v: 10 * np.log10(np.mean(10 ** (v / 10)))
	return float(mean(b[b > mean(b) - 10]))


def true_peak(x):
	return 20 * np.log10(np.abs(resample_poly(x, 4, 1, axis=0)).max() + 1e-12)


def limit(x, ceiling=-1.5, wrap=False):
	"""Look-ahead limiter; wrap=True treats the signal as circular so loops stay seamless."""
	c = 10 ** (ceiling / 20)
	peak = np.abs(stereo(x)).max(1)
	mode = "wrap" if wrap else "nearest"
	g = np.minimum(1, c / np.maximum(maximum_filter1d(peak, 1 + 2 * int(.005 * SR), mode=mode), 1e-9))
	g = -maximum_filter1d(-g, 1 + 2 * int(.03 * SR), mode=mode)
	g = uniform_filter1d(g, 1 + 2 * int(.03 * SR), mode=mode)
	return x * (g[:, None] if x.ndim == 2 else g)


def compress(x, threshold=-22, ratio=1.8, window=.25, wrap=False):
	"""Gentle bus compression from a smoothed level."""
	mode = "wrap" if wrap else "nearest"
	p = uniform_filter1d((stereo(x) ** 2).mean(1), int(window * SR), mode=mode)
	over = np.maximum(0, 10 * np.log10(np.maximum(p, 1e-10)) - threshold)
	g = 10 ** (-over * (1 - 1 / ratio) / 20)
	return x * (g[:, None] if x.ndim == 2 else g)


def fold(x, seconds):
	"""Wrap everything after `seconds` back onto the start: a loop with its own tail."""
	n = int(round(seconds * SR))
	y = x[:n].copy()
	tail = x[n:]
	while len(tail):
		y[:len(tail[:n])] += tail[:n]
		tail = tail[n:]
	return y


def highpass(x, f=28):
	return sosfilt(butter(2, f, "high", fs=SR, output="sos"), x, axis=0)


def master(x, target, wrap=False, squeeze=True):
	x = highpass(np.concatenate([x[-SR:], x]) if wrap else x)
	x = x[SR:] if wrap else x
	if squeeze:
		x = x * 10 ** ((-19 - lufs(x)) / 20)
		x = compress(x, wrap=wrap)
	for _ in range(3):
		x = limit(x * 10 ** ((target - lufs(x)) / 20), wrap=wrap)
	return x


def export(x, rel, quality=4, loop=False):
	"""Encode as Vorbis; loops also get their Godot import flag."""
	path = os.path.join(OUT, rel)
	os.makedirs(os.path.dirname(path), exist_ok=True)
	with tempfile.NamedTemporaryFile(suffix=".wav") as f:
		sf.write(f.name, x, SR, subtype="FLOAT")
		subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", f.name, "-c:a", "libvorbis", "-q:a", str(quality),
			"-fflags", "+bitexact", "-flags:a", "+bitexact", path], check=True)
	back, _ = sf.read(path)
	info = "%-32s %7.2fs  %6.1f LUFS  peak %5.1f  %6.0f kB" % (rel, len(x) / SR, lufs(back), true_peak(back), os.path.getsize(path) / 1000)
	if len(back) != len(x):
		info += "  LENGTH %+d samples" % (len(back) - len(x))
	if loop:
		info += "  seam %.4f (typical step %.4f)" % seam(back)
	print(info, flush=True)
	set_loop(path, loop)
	return path


def seam(x):
	"""Jump across the loop point against the 99.9th percentile of ordinary sample steps."""
	x = stereo(x)
	return float(np.abs(x[0] - x[-1]).max()), float(np.percentile(np.abs(np.diff(x, axis=0)), 99.9))


def set_loop(path, loop):
	imp = path + ".import"
	text = open(imp).read() if os.path.exists(imp) else '[remap]\n\nimporter="oggvorbisstr"\ntype="AudioStreamOggVorbis"\n\n[params]\n\nloop=false\nloop_offset=0\nbpm=0\nbeat_count=0\nbar_beats=4\n'
	text = text.replace("loop=true", "loop=false")
	if loop:
		text = text.replace("loop=false", "loop=true")
	open(imp, "w").write(text)


def picture(path, png, title, marks=()):
	import matplotlib
	matplotlib.use("Agg")
	import matplotlib.pyplot as plt
	x, _ = sf.read(path)
	x = stereo(x)
	fig, ax = plt.subplots(3, 1, figsize=(12, 7), sharex=True, gridspec_kw=dict(height_ratios=(1, 2, 1)))
	t = np.arange(len(x)) / SR
	step = max(1, len(x) // 6000)
	env = np.abs(x).max(1)[:len(x) // step * step].reshape(-1, step).max(1)
	ax[0].fill_between(t[::step][:len(env)], -env, env, color="#3b7a57", lw=0)
	ax[0].set_ylabel("level")
	ax[1].specgram(x.mean(1), NFFT=4096, Fs=SR, noverlap=2048, cmap="magma", vmin=-130, vmax=-40)
	ax[1].set_yscale("symlog", linthresh=200); ax[1].set_ylim(30, 16000); ax[1].set_ylabel("Hz")
	b = blocks(x, 1.0, .25)
	ax[2].plot(np.arange(len(b)) * .25 + .5, b, color="#b5651d")
	ax[2].set_ylim(-60, -5); ax[2].set_ylabel("loudness (LUFS)"); ax[2].set_xlabel("seconds"); ax[2].grid(alpha=.3)
	for at, name in marks:
		for a in ax:
			a.axvline(at, color="#888", lw=.8, ls="--")
		ax[0].text(at + .4, ax[0].get_ylim()[1] * .82, name, fontsize=8)
	ax[0].set_title(title); ax[0].margins(x=0)
	fig.tight_layout(); fig.savefig(png, dpi=80); plt.close(fig)
