#!/usr/bin/env python3
"""Contact sheet of every effect (first variant): waveform over spectrogram, for checking shape and balance."""
import glob, os, sys
import numpy as np, soundfile as sf
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from scipy.signal import spectrogram

root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")
files = sorted(f for f in glob.glob(root + "/assets/audio/sfx/*.ogg") if not f[:-4].rsplit("_", 1)[-1].isdigit() or f.endswith("_1.ogg"))
fig, axes = plt.subplots(5, 6, figsize=(16, 10))
for a in axes.flat: a.axis("off")
for a, f in zip(axes.flat, files):
	x, sr = sf.read(f)
	a.axis("on"); a.set_xticks([]); a.set_yticks([])
	x = np.pad(x, (0, max(0, 4096 - len(x))))
	_, _, z = spectrogram(x, sr, nperseg=512, noverlap=400)
	a.imshow(10 * np.log10(z[::-1] + 1e-15), cmap="magma", vmin=-125, vmax=-50, extent=(0, 1, 0, .7), aspect="auto")
	n = max(1, len(x) // 500); e = np.abs(x[:len(x) // n * n]).reshape(-1, n).max(1); e = e / e.max() * .13
	a.fill_between(np.linspace(0, 1, len(e)), .85 - e, .85 + e, color="#3b7a57", lw=0)
	a.set_xlim(0, 1); a.set_ylim(0, 1)
	a.set_title("%s  %.1fs" % (os.path.basename(f)[:-4], len(x) / sr), fontsize=9)
fig.tight_layout(); fig.savefig(sys.argv[1], dpi=65)
