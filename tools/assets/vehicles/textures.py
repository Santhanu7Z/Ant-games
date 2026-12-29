"""Tileable painted textures shared by every cart part (albedo, normal, roughness)."""
import os
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "../../../assets/models/vehicles")
N = 1024


def noise(fx, fy, seed, octaves=4, gain=0.5):
    """Periodic value noise, fx/fy cells across the tile."""
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:N, 0:N] / N
    out, amp, total = np.zeros((N, N)), 1.0, 0.0
    for _ in range(octaves):
        g = rng.random((fy, fx))
        px, py = x * fx, y * fy
        ix, iy = px.astype(int), py.astype(int)
        u, v = px - ix, py - iy
        u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
        ix1, iy1 = (ix + 1) % fx, (iy + 1) % fy
        out += amp * ((g[iy, ix] * (1 - u) + g[iy, ix1] * u) * (1 - v) + (g[iy1, ix] * (1 - u) + g[iy1, ix1] * u) * v)
        total += amp
        amp *= gain
        fx, fy = fx * 2, fy * 2
    return out / total


def hexc(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)]) / 255.0


def ramp(t, stops):
    t = np.clip(t, 0, 1)
    pos = [s[0] for s in stops]
    cols = np.array([hexc(s[1]) for s in stops])
    return np.stack([np.interp(t, pos, cols[:, c]) for c in range(3)], -1)


def blur(a, r):
    """Periodic box blur, applied twice."""
    for _ in range(2):
        for ax in (0, 1):
            c = np.cumsum(np.concatenate([np.take(a, range(-r, 0), ax), a, np.take(a, range(0, r + 1), ax)], ax), ax)
            a = (np.take(c, range(2 * r, 2 * r + N), ax) - np.take(c, range(0, N), ax)) / (2 * r)
    return a


def smooth(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def sample(tex, x, y):
    """Bilinear, wrapping lookup; x and y in tiles."""
    px, py = (x % 1) * N, (y % 1) * N
    ix, iy = px.astype(int) % N, py.astype(int) % N
    u, v = px - np.floor(px), py - np.floor(py)
    jx, jy = (ix + 1) % N, (iy + 1) % N
    return (tex[iy, ix] * (1 - u) + tex[iy, jx] * u) * (1 - v) + (tex[jy, ix] * (1 - u) + tex[jy, jx] * u) * v


def voronoi(cx, cy, seed, x, y, stretch=(1, 1)):
    """Periodic cells: distance to edge and a random value per cell."""
    rng = np.random.default_rng(seed)
    pts = rng.random((cy, cx, 2))
    val = rng.random((cy, cx))
    px, py = (x % 1) * cx, (y % 1) * cy
    ix, iy = np.floor(px).astype(int), np.floor(py).astype(int)
    d1 = np.full(x.shape, 9.0); d2 = d1.copy(); who = np.zeros(x.shape)
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            jx, jy = (ix + ox) % cx, (iy + oy) % cy
            d = np.hypot((ix + ox + pts[jy, jx, 0] - px) * stretch[0], (iy + oy + pts[jy, jx, 1] - py) * stretch[1])
            near = d < d1
            d2 = np.where(near, d1, np.minimum(d2, d))
            who = np.where(near, val[jy, jx], who)
            d1 = np.where(near, d, d1)
    return d2 - d1, who


def save(name, rgb, height, strength=3.0, rough=0.8, metal=0.0):
    np.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), f".cache_{name}.npy"), height.astype(np.float32))
    _save(name, rgb, height, strength, rough, metal)


def _save(name, rgb, height, strength, rough, metal):
    """Cavity shading is folded into the albedo so relief reads in flat light."""
    cav = np.clip((blur(height, 9) - height) * 1.5, 0, .5) + np.clip((blur(height, 3) - height) * 1.6, 0, .35)
    rgb = rgb * (1 - cav[..., None] * np.array([.85, 1.0, 1.1]))
    Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).save(f"{OUT}/{name}.png", optimize=True)
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength * 8
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength * 8
    n = np.stack([-dx, dy, np.ones_like(dx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8)).save(f"{OUT}/{name}_n.png", optimize=True)
    r = np.broadcast_to(np.asarray(rough, float), height.shape)
    m = np.broadcast_to(np.asarray(metal, float), height.shape)
    Image.fromarray((np.clip(np.stack([r, m, np.zeros_like(r)], -1), 0, 1) * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS).save(f"{OUT}/{name}_r.png", optimize=True)


_yy, _xx = np.mgrid[0:N, 0:N] / N


def bark_height():
    """Long plates of bark parted by clean fissures. Big shapes first; the
    fine fibre is kept low so the wood reads smooth and carved, not crumpled."""
    x, y = _xx, _yy
    wx = (noise(4, 2, 1, 2) - .5) * .13 + (noise(12, 5, 41, 2) - .5) * .018
    wy = (noise(5, 3, 42, 2) - .5) * .12
    edge, who = voronoi(8, 3, 43, x + wx, y + wy, (1.0, .42))
    edge2, who2 = voronoi(17, 5, 44, x + wx * 1.2, y + wy, (1.0, .38))
    plate = smooth(edge, .01, .26) * (.6 + .4 * who)
    small = smooth(edge2, .0, .16) * (.7 + .3 * who2)
    fibre = sample(noise(64, 4, 3, 3), x + wx * 1.4, y)
    return plate * .62 + small * .16 + fibre * .10 + noise(90, 60, 45, 2) * .03, who, plate, fibre


def rust_mask(seed, amount):
    n = noise(6, 6, seed, 6, .62)
    return smooth(n, amount, amount + .07), smooth(n, amount - .06, amount + .10)


def scratches(seed, count, length=.35):
    rng = np.random.default_rng(seed)
    im = Image.new("L", (N * 2, N * 2), 0)
    from PIL import ImageDraw
    d = ImageDraw.Draw(im)
    for _ in range(count):
        x, y, a, L = rng.random() * 2 * N, rng.random() * 2 * N, rng.random() * 6.28, rng.random() ** 2 * length * 2 * N
        bend = rng.normal(0, .25)
        pts = [(x + np.cos(a + bend * t) * L * t, y + np.sin(a + bend * t) * L * t) for t in np.linspace(0, 1, 7)]
        for ox in (-2 * N, 0):
            for oy in (-2 * N, 0):
                d.line([(p[0] + ox, p[1] + oy) for p in pts], fill=int(rng.uniform(70, 255)), width=int(rng.integers(1, 5)))
    return np.asarray(im.resize((N, N), Image.LANCZOS)) / 255.0


def main():
    x, y = _xx, _yy
    h, who, plate, fibre = bark_height()
    tone = .34 + plate * .30 + (who - .5) * .20 + (fibre - .5) * .34 + (noise(4, 4, 46) - .5) * .45
    col = ramp(tone, [(0, "#2c170d"), (.25, "#5a3420"), (.48, "#8a5836"), (.7, "#b27c50"), (.88, "#cf9f6e"), (1, "#e3bf90")])
    raw = smooth(noise(5, 4, 47, 5) + who * .12, .66, .70)[..., None]      # bark rubbed through to pale wood
    col = col * (1 - raw * .75) + ramp(.5 + (fibre - .5) * 1.1, [(0, "#a8713f"), (.5, "#d6a267"), (1, "#eccb93")]) * raw * .75
    lichen = smooth(noise(9, 8, 5, 6, .6), .60, .68)[..., None] * smooth(noise(3, 3, 48), .45, .6)[..., None]
    col = col * (1 - lichen * .7) + ramp(noise(70, 70, 49, 2), [(0, "#5d6b34"), (1, "#aeb878")]) * lichen * .7
    save("bark", col, h * (1 - raw[..., 0] * .45), 2.2, .94 - raw[..., 0] * .22 - plate * .06)

    r = np.hypot(x - .5, y - .5) * 2 + (noise(5, 5, 7) - .5) * .13
    ring = .5 + .5 * np.sin(r * 58 + noise(4, 4, 50) * 3)
    ang = np.arctan2(y - .5, x - .5)
    crack = np.zeros_like(x)
    for a, L, w in ((.7, .85, 20), (2.9, .6, 26), (-1.4, .7, 24)):
        crack = np.maximum(crack, np.clip(1 - np.abs((ang - a + (noise(9, 9, 8) - .5) * .5) * np.maximum(r, .12)) * w, 0, 1) * (r < L))
    saw = noise(140, 5, 51, 2)
    save("cutwood", ramp(.66 - ring * .26 + (saw - .5) * .5 + (noise(40, 40, 9) - .5) * .3 - crack * .75 - smooth(r, .84, 1.0) * .8,
                         [(0, "#3f2413"), (.4, "#a87443"), (.7, "#d8a869"), (1, "#f0d09a")]), ring * .18 + saw * .15 - crack * .8, 1.4, .82)

    # Twine fibre: one ply of combed wool, fibres along v. Plies are geometry.
    f1 = sample(noise(26, 2, 11, 4), x + .10 * np.sin(y * 6.283), y)
    f2 = sample(noise(70, 3, 12, 3), x - .06 * np.sin(y * 6.283 + 1), y)
    fh = f1 * .6 + f2 * .5
    gap = smooth(.47 - f1, 0, .12)
    save("thread", ramp(.50 + (fh - .55) * 1.5 - gap * .35, [(0, "#9a5a0c"), (.3, "#d98f1c"), (.6, "#f7b935"), (.85, "#ffd669"), (1, "#fff0b8")]), fh, 1.9, .94)

    # Milk paint, brushed on: streaky and thin, bark ghosting through.
    br = sample(noise(4, 46, 16, 4), x, y + (noise(3, 3, 18) - .5) * .05)
    thin = smooth(noise(9, 7, 19, 5) * .7 + br * .4, .60, .72)[..., None]
    save("paint", (np.clip(.86 + (br - .5) * .5, 0, 1)[..., None] * np.array([1, .98, .95])) * (1 - thin * .55) + np.array([.42, .28, .18]) * thin * .55, br * .5 - thin[..., 0] * .15, 1.0, .74)

    e1, w1 = voronoi(30, 30, 52, x + (noise(8, 8, 53) - .5) * .05, y)
    e2, _ = voronoi(9, 9, 54, x + (noise(9, 9, 55) - .5) * .07, y + (noise(9, 9, 56) - .5) * .07)
    cell = smooth(e1, .0, .22)
    net = 1 - smooth(e2, .0, .07)
    spots = smooth(noise(8, 8, 57, 5), .70, .76)
    t = .40 + (noise(4, 4, 14) - .5) * .8 + (w1 - .5) * .10 + cell * .08 + net * .22
    lc = ramp(t, [(0, "#33591a"), (.4, "#5f8f2b"), (.75, "#93bb3f"), (1, "#c5dc72")])
    lc = lc * (1 - spots[..., None] * .8) + hexc("#8a5a26") * spots[..., None] * .8
    save("leaf", lc, cell * .28 + net * .45 - spots * .2, 1.1, .42 + spots * .4 + (1 - cell) * .12)

    g = sample(noise(48, 2, 15, 5), x + (noise(4, 3, 58) - .5) * .05, y)
    pore = smooth(noise(150, 7, 59, 2), .66, .78)
    save("matchwood", ramp(.62 + (g - .5) * 1.2 - pore * .3, [(0, "#9a6530"), (.45, "#d9aa6a"), (1, "#f6dfae")]), g * .6 - pore * .3, 1.3, .78 + pore * .1)

    # Moulded plastic: scratches, scuffs and grime; the hue comes from a tint.
    c = noise(5, 5, 17, 6)
    sc = scratches(60, 260)
    fine = scratches(61, 900, .12)
    scuff = smooth(noise(7, 7, 62, 6, .65), .60, .74)
    grime = smooth(noise(4, 4, 63, 6, .6), .54, .72)
    al = np.clip(.90 + (c - .5) * .16 + sc * .16 + fine * .05 - grime * .30, 0, 1)[..., None] * (1 - grime[..., None] * np.array([.02, .12, .26]))
    save("painted", al, noise(16, 16, 64, 3) * .10 - sc * .22 - fine * .10 - scuff * .03, 1.0, .42 + sc * .3 + scuff * .38 + grime * .25 + (c - .5) * .3)

    # Smooth moulded plastic: clean faces, hairline scratches, no blotches.
    hair = scratches(161, 420, .10)
    al = np.clip(.95 + (c - .5) * .05 + sc * .05 + hair * .03, 0, 1)[..., None] * np.ones(3)
    save("moulded", al, -sc * .035 - hair * .015, 1.0, .30 + sc * .16 + hair * .08 + scuff * .16 + (c - .5) * .08)

    # Bottle-cap lacquer: chips with crisp edges, bright tin under them, rust
    # only in the middle of the old ones.
    # Flakes break along straight cracks, so the edge is stepped from cell to cell.
    e7, w7 = voronoi(44, 44, 167, x + (noise(30, 30, 168) - .5) * .012, y)
    raw = noise(7, 7, 65, 5, .55) + (w7 - .5) * .13
    chip = smooth(raw, .690, .694)
    chip = np.maximum(chip, smooth(sc, .62, .70))
    rim = smooth(raw, .673, .686) * (1 - chip)
    old = smooth(raw, .722, .745) * smooth(noise(5, 5, 166, 3), .45, .5)
    rn = noise(24, 24, 66, 4)
    rustc = ramp(rn * 1.3 - .15, [(0, "#4a200e"), (.45, "#8a3d16"), (.75, "#c0651f"), (1, "#e0994a")])
    lac = np.clip(.96 + (c - .5) * .08 - hair * .03, 0, 1)[..., None] * hexc("#b85e50") * (1 - rim[..., None] * .08)
    # Vertex colour multiplies this, so the metal is lifted to stay bright.
    tinned = np.clip(hexc("#eee6d8") * (.80 + fine[..., None] * .3), 0, 1)
    m, o = chip[..., None], old[..., None]
    save("cappaint", lac * (1 - m) + (tinned * (1 - o) + rustc * o) * m, -chip * .34 + rn * .12 * old, 1.6,
         (.24 + sc * .2 + scuff * .12) * (1 - chip) + chip * (.36 * (1 - old) + .9 * old), chip * (1 - old) * .85)

    rust, rh = rust_mask(69, .67)
    brush = noise(3, 160, 70, 3)
    st = np.clip(.74 + (c - .5) * .35 + (brush - .5) * .25 + sc * .25 - rh * .25, 0, 1)[..., None] * np.array([1.0, .97, .92])
    m = rust[..., None]
    pit = smooth(noise(60, 60, 71, 2), .62, .75) * rust
    save("steel", st * (1 - m) + rustc * m, rust * .16 + rn * .22 * rust - sc * .18 - pit * .4 + brush * .06, 1.3,
         (.28 + (brush - .5) * .25 + sc * .2 + rh * .2) * (1 - rust) + .92 * rust, (1 - rust) * .95)

    f = sample(noise(46, 2, 21, 4), x + np.sin(y * 6.28) * .03, y)
    v = smooth(noise(34, 2, 72, 1), .60, .82)
    save("samara", ramp(.86 + (f - .5) * .45 - v * .34 + (noise(6, 6, 73) - .5) * .25, [(0, "#6b3f17"), (.45, "#c08c42"), (.8, "#e6c27a"), (1, "#f8e5b4")]), f * .4 + v * .5, 1.2, .62)

    save("wingskin", np.clip(.95 + (f - .5) * .05 + (noise(7, 7, 173) - .5) * .12, 0, 1)[..., None] * np.array([1, .985, .95]), f * .06 + noise(60, 60, 174, 2) * .08, 1.0, .55)

    # Sharpened cedar: long grain, pores, the odd tear.
    g2 = sample(noise(70, 2, 181, 5), x + (noise(4, 3, 182) - .5) * .03, y)
    dark = smooth(sample(noise(26, 2, 183, 2), x + (noise(3, 3, 184) - .5) * .06, y), .60, .74)
    save("cedar", ramp(.72 + (g2 - .5) * .9 - dark * .38, [(0, "#a8683a"), (.4, "#d99f64"), (.75, "#f2cb94"), (1, "#fff0cf")]), g2 * .5 - dark * .45, 1.2, .74)

    s6 = noise(6, 6, 23, 7, .62)
    e3, w3 = voronoi(13, 13, 74, x + (noise(9, 9, 75) - .5) * .06, y)
    fleck = smooth(noise(120, 120, 24, 2), .72, .80)
    save("stone", np.clip(.70 + (s6 - .5) * .95 + fleck * .2 - (1 - smooth(e3, 0, .05)) * .18 * smooth(noise(4, 4, 76), .5, .6), 0, 1)[..., None] * np.array([1, .97, .91]),
         s6 * 1.0 + noise(70, 70, 77, 3) * .14, 2.0, .9 - fleck * .3)


if __name__ == "__main__":
    main()
