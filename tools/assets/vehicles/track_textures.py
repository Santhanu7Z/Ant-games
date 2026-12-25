"""Ground textures for the race track: trodden earth and moss."""
import numpy as np
import textures as T
from textures import _xx as x, _yy as y, noise, ramp, sample, smooth, voronoi, save


def pebbles(cx, seed, lo, hi, keep):
    """Rounded stones pressed into the soil: height, mask, tone."""
    rng = np.random.default_rng(seed)
    pts, rad, val = rng.random((cx, cx, 2)), rng.uniform(lo, hi, (cx, cx)), rng.random((cx, cx))
    live = rng.random((cx, cx)) < keep
    wx, wy = x + (noise(14, 14, seed + 1, 2) - .5) * .02, y + (noise(14, 14, seed + 2, 2) - .5) * .02
    px, py = (wx % 1) * cx, (wy % 1) * cx
    ix, iy = np.floor(px).astype(int), np.floor(py).astype(int)
    h, m, t = np.zeros_like(x), np.zeros_like(x), np.zeros_like(x)
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            jx, jy = (ix + ox) % cx, (iy + oy) % cx
            d = np.hypot(ix + ox + pts[jy, jx, 0] - px, (iy + oy + pts[jy, jx, 1] - py) * (1 + .5 * val[jy, jx])) / rad[jy, jx]
            dome = np.sqrt(np.clip(1 - d * d, 0, 1)) * rad[jy, jx] * live[jy, jx]
            hit = dome > h
            h, t = np.where(hit, dome, h), np.where(hit, val[jy, jx], t)
            m = np.maximum(m, smooth(1 - d, 0, .12) * live[jy, jx])
    return h, m, t


def litter(count, seed, length, width):
    """Scattered straw and bark slivers: mask and per-sliver tone."""
    rng = np.random.default_rng(seed)
    N = T.N
    m, tone = np.zeros((N, N)), np.zeros((N, N))
    for _ in range(count):
        cx, cy, a = rng.random() * N, rng.random() * N, rng.random() * 3.14
        L, W, v = rng.uniform(*length) * N, rng.uniform(*width) * N, rng.random()
        r = int(L + W) + 2
        gy, gx = np.mgrid[-r:r + 1, -r:r + 1]
        u, w = gx * np.cos(a) + gy * np.sin(a), -gx * np.sin(a) + gy * np.cos(a)
        w = w + (u / L) ** 2 * W * rng.uniform(-2, 2)
        k = np.clip((1 - np.abs(u) / L) * 9, 0, 1) * np.clip((1 - np.abs(w) / W) * 1.6, 0, 1)
        ys, xs = (gy + int(cy)) % N, (gx + int(cx)) % N
        old = m[ys, xs]
        m[ys, xs] = np.maximum(old, k)
        tone[ys, xs] = np.where(k > old, v, tone[ys, xs])
    return m, tone


def main():
    e1, w1 = voronoi(11, 11, 101, x + (noise(9, 9, 102, 3) - .5) * .09, y + (noise(9, 9, 103, 3) - .5) * .09)
    e2, w2 = voronoi(34, 34, 104, x + (noise(20, 20, 105, 3) - .5) * .04, y + (noise(20, 20, 106, 3) - .5) * .04)
    big, mid, fine = noise(4, 4, 107, 3), noise(18, 18, 108, 4), noise(90, 90, 109, 3)
    clod = smooth(e1, 0, .16) * (.4 + .6 * w1)
    crumb = smooth(e2, 0, .30) * (.35 + .65 * w2)
    broken = smooth(noise(5, 5, 110, 3), .42, .62)     # crumbly here, trodden smooth there
    h = big * .5 + clod * .16 * broken + crumb * (.05 + .22 * broken) + mid * .24 + fine * .09
    tone = .10 + big * .34 + (mid - .5) * .50 + crumb * .12 * broken + (fine - .5) * .22 + (w2 - .5) * .10
    col = ramp(tone, [(0, "#1c0f0a"), (.25, "#3a2115"), (.48, "#5f3a24"), (.7, "#8a5a38"), (1, "#c08f5d")])
    rough = .90 - (1 - broken) * .26 - (.5 - big) * .4
    for cx, seed, lo, hi, keep, lift in ((9, 111, .08, .20, .26, 1.6), (26, 114, .12, .32, .30, .9), (60, 117, .15, .35, .25, .45)):
        ph, pm, pt = pebbles(cx, seed, lo, hi, keep)
        stone = ramp(.25 + pt * .5 + (fine - .5) * .3 + (mid - .5) * .2, [(0, "#3f342e"), (.4, "#6f5d50"), (.7, "#98836e"), (1, "#cdb795")])
        k = pm[..., None]
        col = col * (1 - k * .9) + stone * k * .9
        h = h * (1 - pm * .6) + ph * lift + pm * h.mean() * .5
        rough = rough * (1 - pm * .3)
    for n, seed, L, W, a, b in ((150, 121, (.012, .034), (.0018, .0034), "#7a4c24", "#cfa064"), (60, 122, (.010, .022), (.004, .008), "#3b2012", "#8f5832")):
        m, t = litter(n, seed, L, W)
        k = m[..., None]
        col = col * (1 - k) + ramp(t, [(0, a), (1, b)]) * k
        h = h + m * .10
    save("earth", col, h, 2.6, rough)

    # Moss: cushions made of tiny upright shoots.
    e, w = voronoi(12, 12, 131, x + (noise(10, 10, 132) - .5) * .05, y + (noise(10, 10, 133) - .5) * .05)
    s, sw = voronoi(74, 74, 134, x + (noise(30, 30, 135, 2) - .5) * .012, y)
    cushion = np.sqrt(np.clip(e, 0, 1))
    tips = np.sqrt(smooth(s, 0, .55))
    t = .10 + cushion * .42 + tips * .34 + (sw - .5) * .25 + (noise(5, 5, 136) - .5) * .5
    save("moss", ramp(t, [(0, "#16260c"), (.3, "#38561a"), (.55, "#648529"), (.8, "#9fb83c"), (1, "#d6dd6e")]), cushion * .6 + tips * .3, 2.0, .93)


if __name__ == "__main__":
    main()
