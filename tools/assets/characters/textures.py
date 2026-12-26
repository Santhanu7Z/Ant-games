#!/usr/bin/env python
"""Tileable detail maps for characters: RG = normal, B = height (cavity tint), A = roughness offset."""
import os
import sys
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


def lines(n, count, lengths, width, bend=0.0012, straight=None):
    """Random hairline strokes, softly blurred, 0..1."""
    out = np.zeros((n, n))
    for _ in range(count):
        x, y = R.random(2) * n
        a = R.uniform(0, 2 * np.pi) if straight is None else R.normal(straight, 0.25)
        l = R.uniform(*lengths) * n
        t = np.arange(0, l, 0.5)
        b = R.normal(0, bend)
        px, py = x + np.cos(a + b * t) * t, y + np.sin(a + b * t) * t
        out[py.astype(int) % n, px.astype(int) % n] = np.maximum(out[py.astype(int) % n, px.astype(int) % n], np.sin(np.pi * t / l) * R.uniform(0.4, 1))
    fr = np.fft.fftfreq(n)
    k = np.exp(-(fr[None, :] ** 2 + fr[:, None] ** 2) * (2 * np.pi * width) ** 2 / 2)
    out = np.fft.ifft2(np.fft.fft2(out) * k).real
    return out / max(out.max(), 1e-6)


def clay(n=1024):
    """Handled stop-motion clay: thumb prints, soft presses, tool scrapes, grit. Tile is about 0.5 units."""
    y, x = np.mgrid[0:n, 0:n] / n
    h = 0.9 * band(n, 2, 5) + 0.10 * band(n, 8, 20)
    prints = np.zeros((n, n))
    for _ in range(17):
        cx, cy, a = *R.random(2), R.uniform(0, np.pi)
        dx, dy = (x - cx + 0.5) % 1 - 0.5, (y - cy + 0.5) % 1 - 0.5
        u, v = dx * np.cos(a) + dy * np.sin(a), -dx * np.sin(a) + dy * np.cos(a)
        rx, ry = R.uniform(0.075, 0.105), R.uniform(0.11, 0.15)
        mask = np.clip(1.25 - (u / rx) ** 2 - (v / ry) ** 2, 0, 1)
        mask = mask * mask * (3 - 2 * mask)
        # A loop pattern: concentric arches about a point below the centre.
        ring = np.hypot(u * 1.25, v + 0.045) + 0.010 * np.sin(9 * np.arctan2(v + 0.045, u)) * 0.3
        ridge = np.cos(ring * 2 * np.pi / 0.0125)
        broken = np.clip(0.8 + 0.5 * band(n, 8, 24), 0, 1)
        prints += mask * (0.50 * ridge * broken * R.uniform(0.5, 1.0) - 0.8)
    scrape = lines(n, 26, (0.05, 0.24), 1.5)
    grit = np.clip(band(n, 90, 260) - 2.2, 0, 2)
    h = 1.25 * h + prints * 0.50 - 1.3 * scrape + 0.07 * band(n, 50, 160) - 0.5 * grit
    save("clay_detail.png", h, 1.15, 0.10 * np.clip(prints, -1, 0.3) + 0.04 * band(n, 4, 16) + 0.12 * scrape + 0.03 * band(n, 60, 200))


def yarn(n=512):
    """Plied yarn. u once around, v one yarn width per tile; three plies per turn with loose fibre."""
    y, x = np.mgrid[0:n, 0:n] / n
    ph = (x * 3 + y * 1.0) % 1.0
    ply = np.abs(np.sin(np.pi * ph)) ** 1.1
    # Fibres run steeper than the plies.
    s = band(n, 26, 90)
    a = (np.arange(n)[None, :] + (y * n * 2).astype(int)) % n
    f = band(n, 24, 70, 0.6, 7)
    fibre = np.take_along_axis(f, np.broadcast_to(a, (n, n)), 1)
    h = 12.0 * ply + 0.13 * fibre + 0.03 * s
    save("yarn_detail.png", h, 2.6, 0.03 * fibre)


def bark(n=1024):
    # Long fissures running along v, with cross-cracks and fibrous grain.
    w = band(n, 2, 5, 1, 1.0) * 0.007
    y, x = np.mgrid[0:n, 0:n] / n
    warp = lambda f, s: f[(np.arange(n)[:, None] + (w * n * 0.2)).astype(int) % n, (np.arange(n)[None, :] + (w * n * s)).astype(int) % n]
    ridges = 1 - np.abs(band(n, 5, 14, 1.0, 7.0))
    ridges = warp(np.clip(ridges, -1.2, 1), 1.6)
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


def gouges(n, count, long, wide):
    """Scoops left by a curved chisel: the lower envelope of long shallow bowls, sharp ridges between."""
    pts = R.random((count, 2))
    g = (np.arange(n) + 0.5) / n
    h = np.full((n, n), 9.0)
    for x, y in pts:
        s = R.uniform(0.8, 1.25)
        lean = R.normal(0, 0.10)
        dx, dy = (g[None, :] - x + 0.5) % 1 - 0.5, (g[:, None] - y + 0.5) % 1 - 0.5
        h = np.minimum(h, ((dx - lean * dy) / (wide * s)) ** 2 + (dy / (long * s)) ** 2 + R.uniform(0, 0.25))
    return np.minimum(h, 2.2)


def chestnut(n=1024):
    """Oiled chestnut worked with a gouge: scalloped cuts over long ring grain. Grain runs along v."""
    y, x = np.mgrid[0:n, 0:n] / n
    wob = band(n, 1, 3, 1, 2.0) * 0.010
    ring = (x + wob) * 11
    late = np.clip(1 - np.abs((ring % 1.0) - 0.8) / 0.2, 0, 1) ** 1.6
    pores = np.clip(band(n, 60, 150, 1.0, 16.0) - 1.1, 0, 2)
    fibre = band(n, 40, 120, 1.0, 20.0)
    cut = gouges(n, 120, 0.120, 0.050)
    h = 3.2 * cut - 0.35 * late - 0.7 * pores + 0.12 * fibre
    save("chestnut_detail.png", h, 1.5, 0.10 * pores - 0.03 * late + 0.03 * fibre)
    # The tint channel shows the grain rather than the cuts.
    path = os.path.join(OUT, "chestnut_detail.png")
    a = np.asarray(Image.open(path)).copy()
    tint = 0.72 - 0.42 * late - 0.22 * pores + 0.07 * fibre + 0.05 * np.clip(cut, 0, 1.5)
    a[..., 2] = (np.clip(tint, 0, 1) * 255).astype(np.uint8)
    Image.fromarray(a, "RGBA").save(path, optimize=True)


def copper(n=1024):
    """Hand-beaten copper: overlapping hammer dimples, fine scratches, soot in the hollows."""
    d1, d2 = cells(n, 210)
    dimple = np.clip(d1, 0, 1.2) ** 2
    scratch = lines(n, 90, (0.03, 0.16), 0.8)
    soot = np.clip(0.5 + 0.35 * band(n, 2, 7) + 0.15 * band(n, 14, 50), 0, 1)
    h = 1.5 * dimple - 0.5 * scratch + 0.05 * band(n, 50, 200)
    save("copper_detail.png", h, 1.5, 0.16 * (soot - 0.5) - 0.10 * scratch)
    path = os.path.join(OUT, "copper_detail.png")
    a = np.asarray(Image.open(path)).copy()
    a[..., 2] = (np.clip(0.95 - 0.75 * soot + 0.35 * dimple * 0.5 + 0.25 * scratch, 0, 1) * 255).astype(np.uint8)
    Image.fromarray(a, "RGBA").save(path, optimize=True)


MAPS = dict(copper=copper, clay=clay, chestnut=chestnut, bark=bark, weave=weave, yarn=yarn)

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name in sys.argv[1:] or MAPS:
        MAPS[name]()
