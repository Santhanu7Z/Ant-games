"""Riven sandstone for the crazy paving: paving.png (r tone, g roughness,
b hairline cracks) and paving_n.png. Tiles in both directions.

    python3 tools/assets/vehicles/paving_textures.py       (needs numpy, pillow)
"""
import os
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "../../../assets/models/vehicles")
N = 1024
rng = np.random.default_rng(21)
fx, fy = np.meshgrid(np.fft.fftfreq(N) * N, np.fft.fftfreq(N) * N)
FREQ = np.hypot(fx, fy)
FREQ[0, 0] = 1.0


def noise(low, high, slope=1.0):
    """Tiling noise with detail between two scales (cycles across the tile), 0..1."""
    keep = np.where((FREQ >= low) & (FREQ <= high), FREQ ** -slope, 0.0)
    a = np.fft.ifft2(np.fft.fft2(rng.standard_normal((N, N))) * keep).real
    lo, hi = np.percentile(a, [1, 99])
    return np.clip((a - lo) / (hi - lo), 0, 1)


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


bed = noise(2, 26, 1.9)
levels = bed * 7
terrace = (np.floor(levels) + step(.70, 1.0, levels % 1)) / 7          # the stone splits in thin sheets
grain = noise(90, 420, .3)
rough = noise(20, 160, 1.0)
pits = step(.80, .95, noise(40, 130, .4))
line = np.abs(noise(3, 40, 1.6) - .5)
cracks = (1 - step(.002, .010, line)) * step(.45, .65, noise(2, 7, 1.0))
height = terrace * 11 + rough * 1.5 + grain * .55 - pits * 1.6 - cracks * 3.0
dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * .5
dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * .5
n = np.stack([-dx * 1.5, dy * 1.5, np.ones_like(dx)], -1)
n /= np.linalg.norm(n, axis=-1, keepdims=True)
specks = step(.93, .99, noise(120, 400, .2)) * .30 - step(.93, .99, noise(120, 400, .2)) * .22
tone = np.clip(.42 + .30 * (terrace - .5) + .18 * (rough - .5) + .16 * (grain - .5) + specks - pits * .16 - cracks * .3, 0, 1)
Image.fromarray((np.stack([tone, np.clip(.86 - .18 * grain, 0, 1), cracks], -1) * 255).astype(np.uint8)).save(os.path.join(OUT, "paving.png"))
Image.fromarray(((n * .5 + .5) * 255).astype(np.uint8)).save(os.path.join(OUT, "paving_n.png"))
