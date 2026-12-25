#!/usr/bin/env python
"""Tileable detail maps for characters: RG = normal, B = height (cavity tint), A = roughness offset."""
import os
import numpy as np
from PIL import Image

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../../assets/textures/characters"))
R = np.random.default_rng(11)


def band(n, lo, hi, sx=1.0, sy=1.0):
    """Periodic band-limited noise, unit variance. lo..hi in cycles per tile; sx, sy stretch it."""
    fx = np.fft.fftfreq(n, 1 / n)[None, :] * sx
    fy = np.fft.fftfreq(n, 1 / n)[:, None] * sy
    f = np.hypot(fx, fy)
    amp = np.exp(-(np.log(np.maximum(f, 1e-6) / np.sqrt(lo * hi)) / np.log(hi / lo + 1e-6) * 1.6) ** 2)
    amp[0, 0] = 0
    h = np.fft.ifft2(np.fft.fft2(R.normal(size=(n, n))) * amp).real
    return h / h.std()


def cells(n, count):
    """Periodic Worley distances (nearest, second nearest) in tile units."""
    pts = R.random((count, 2))
    g = (np.arange(n) + 0.5) / n
    d1, d2 = np.full((n, n), 9.0), np.full((n, n), 9.0)
    rad = 3.2 / np.sqrt(count)
    for x, y in pts:
        ix = np.arange(int((x - rad) * n), int((x + rad) * n) + 1)
        iy = np.arange(int((y - rad) * n), int((y + rad) * n) + 1)
        d = np.hypot((ix + 0.5)[None, :] / n - x, (iy + 0.5)[:, None] / n - y)
        sel = np.ix_(iy % n, ix % n)
        a, b = d1[sel], d2[sel]
        d2[sel] = np.where(d < a, a, np.minimum(b, d))
        d1[sel] = np.minimum(a, d)
    s = np.sqrt(count)
    return d1 * s, d2 * s


def save(name, h, strength, rough):
    n = len(h)
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
    inv = 1 / np.sqrt(dx * dx + dy * dy + 1)
    hh = (h - np.percentile(h, 1)) / (np.percentile(h, 99) - np.percentile(h, 1))
    out = np.stack([0.5 - 0.5 * dx * inv, 0.5 + 0.5 * dy * inv, hh, 0.5 + rough], -1)
    Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, name), optimize=True)
    print(name, n)


def shell(n=1024):
    # Fine chitin: shallow plates of polygonal micro-relief, pores, and a few hairline scratches.
    d1, d2 = cells(n, 1500)
    plate = np.clip((d2 - d1) / 0.25, 0, 1) ** 0.6
    p1, _ = cells(n, 420)
    pores = np.exp(-(p1 / 0.10) ** 2)
    scratch = np.zeros((n, n))
    for _ in range(46):
        x, y, a, l = *R.random(2) * n, R.normal(0.5, 0.5), R.uniform(0.05, 0.22) * n
        t = np.arange(0, l, 0.5)
        bend = R.normal(0, 0.0012)
        px, py = x + np.cos(a + bend * t) * t, y + np.sin(a + bend * t) * t
        scratch[py.astype(int) % n, px.astype(int) % n] += np.sin(np.pi * t / l) * R.uniform(0.4, 1)
    k = np.exp(-(np.fft.fftfreq(n) ** 2)[None, :] * 60) * np.exp(-(np.fft.fftfreq(n) ** 2)[:, None] * 60)
    scratch = np.fft.ifft2(np.fft.fft2(np.clip(scratch, 0, 1)) * k).real
    soft = band(n, 3, 14)
    h = 0.55 * plate + 0.10 * soft + 0.05 * band(n, 60, 220) - 1.0 * pores - 0.7 * scratch
    save("shell_detail.png", h, 2.4, 0.09 * soft * 0.6 + 0.16 * pores + 0.14 * scratch - 0.05 * plate)


def bark(n=1024):
    # Long fissures running along v, with cross-cracks and fibrous grain.
    w = band(n, 2, 6, 1, 0.6) * 0.022
    y, x = np.mgrid[0:n, 0:n] / n
    warp = lambda f, s: f[(np.arange(n)[:, None] + (w * n * 0.2)).astype(int) % n, (np.arange(n)[None, :] + (w * n * s)).astype(int) % n]
    ridges = 1 - np.abs(band(n, 5, 14, 1.0, 7.0))
    ridges = warp(np.clip(ridges, -1.2, 1), 1.4)
    fibre = warp(band(n, 40, 120, 1.0, 14.0), 1.0)
    crack = np.clip(1.0 - np.abs(band(n, 6, 16, 5.0, 1.0)) * 5, 0, 1) * np.clip(band(n, 3, 8), 0, 1)
    h = 1.0 * ridges + 0.20 * fibre - 0.5 * crack + 0.10 * band(n, 90, 240)
    save("bark_detail.png", h, 3.6, 0.05 * fibre - 0.06 * ridges)


def weave(n=512, threads=16):
    # Plain linen weave with uneven yarn.
    y, x = np.mgrid[0:n, 0:n] / n
    wob = band(n, 2, 9) * 0.0035
    u, v = (x + wob) * threads, (y + band(n, 2, 9) * 0.0035) * threads
    over = np.cos(np.pi * u) * np.cos(np.pi * v)
    iu, iv = np.floor(u), np.floor(v)
    par = np.where((iu + iv) % 2 == 0, 1.0, -1.0)
    warp_h = np.sqrt(np.clip(1 - (2 * (u - iu) - 1) ** 2, 0, 1)) * (0.62 + 0.38 * par * np.sin(np.pi * (v - iv)))
    weft_h = np.sqrt(np.clip(1 - (2 * (v - iv) - 1) ** 2, 0, 1)) * (0.62 - 0.38 * par * np.sin(np.pi * (u - iu)))
    h = np.maximum(warp_h, weft_h)
    fibre = np.where(warp_h > weft_h, band(n, 40, 110, 1, 5), band(n, 40, 110, 5, 1))
    h = h + 0.06 * fibre + 0.05 * band(n, 3, 10)
    save("weave_detail.png", h, 2.6, 0.03 * fibre)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    shell()
    bark()
    weave()
