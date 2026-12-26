"""Paint the tiling textures used by the yard. Run: /opt/anttools/venv/bin/python tools/assets/environment/textures.py"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "../../../assets/textures")
rng = np.random.default_rng(7)

IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=2
compress/high_quality=false
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/normal_map={normal}
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/fix_alpha_border=false
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=0
"""


def noise(n, lo, hi, slope=1.0):
    """Seamless band-limited noise, 0..1. lo and hi are cycles per tile."""
    f = np.fft.fftfreq(n) * n
    r = np.hypot(*np.meshgrid(f, f))
    amp = np.where((r >= lo) & (r <= hi), 1.0 / np.maximum(r, 1) ** slope, 0)
    x = np.fft.ifft2(np.fft.fft2(rng.normal(size=(n, n))) * amp).real
    x = (x - x.mean()) / x.std()
    return np.clip(x * 0.22 + 0.5, 0, 1)


def rgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255.0


def ramp(t, *cols):
    t = np.clip(t, 0, 1)[..., None] * (len(cols) - 1)
    out = np.zeros(t.shape[:2] + (3,))
    for i in range(len(cols) - 1):
        k = np.clip(t - i, 0, 1)
        out = rgb(cols[i]) * (1 - k) + rgb(cols[i + 1]) * k if i == 0 else out * (1 - k) + rgb(cols[i + 1]) * k
    return out


def soften(h, r):
    f = np.fft.fftfreq(h.shape[0]) * h.shape[0]
    fx, fy = np.meshgrid(f, f)
    return np.fft.ifft2(np.fft.fft2(h) * np.exp(-2 * (np.pi * r / h.shape[0]) ** 2 * (fx ** 2 + fy ** 2))).real


def normal(h, strength):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
    n = np.dstack([-dx, dy, np.ones_like(h)])
    return n / np.linalg.norm(n, axis=2, keepdims=True) * 0.5 + 0.5


def save(name, arr, is_normal=False):
    arr = (np.clip(arr, 0, 1) * 255).astype(np.uint8)
    Image.fromarray(arr).save(f"{OUT}/{name}.png", optimize=True)
    path = f"{OUT}/{name}.png.import"
    if not os.path.exists(path):
        open(path, "w").write(IMPORT.format(normal=1 if is_normal else 2))


def stamp(h, col, cx, cy, r, shape_fn, colour, lift):
    """Blend a small raised shape into height and colour with wrap-around."""
    n = h.shape[0]
    R = int(r * 1.5) + 2
    ys, xs = np.mgrid[-R:R + 1, -R:R + 1]
    height, mask, tint = shape_fn(xs / r, ys / r)
    iy, ix = (ys + int(cy)) % n, (xs + int(cx)) % n
    shade = np.roll(np.roll(mask, 2, 0), -2, 1) * (1 - mask)
    col[iy, ix] *= (1 - 0.35 * shade)[..., None]
    col[iy, ix] = col[iy, ix] * (1 - mask[..., None]) + np.clip(colour * tint[..., None], 0, 1) * mask[..., None]
    h[iy, ix] = h[iy, ix] * (1 - mask) + (h[iy, ix] * 0.3 + lift * height + 0.35) * mask


def pebble(a, sq, seed):
    c, s = np.cos(a), np.sin(a)

    def fn(x, y):
        u, v = c * x + s * y, (-s * x + c * y) / sq
        ang = np.arctan2(v, u)
        d = np.hypot(u, v) / (1 + 0.09 * np.sin(3 * ang + seed) + 0.05 * np.sin(5 * ang + seed * 2))
        dome = np.sqrt(np.clip(1 - d * d, 0, 1))
        return dome, np.clip((1 - d) * 9, 0, 1), 0.72 + 0.38 * dome - 0.10 * v
    return fn


def leaf(a, w):
    c, s = np.cos(a), np.sin(a)

    def fn(x, y):
        u, v = c * x + s * y, -s * x + c * y
        half = w * np.clip(1 - u * u, 0, 1) ** 0.8
        d = np.abs(v) / np.maximum(half, 1e-3)
        rib = np.exp(-(v / 0.035) ** 2) * 0.35 + 0.12 * (np.sin((u - np.abs(v) * 1.2) * 26) > 0.72)
        m = np.clip((1 - d) * 5, 0, 1) * (np.abs(u) < 1)
        return 0.5 + 0.3 * (1 - d) + rib * 0.3, m, 0.85 + rib + 0.12 * np.sign(v)
    return fn


def ground():
    n = 1024
    # Worn dirt: soft lumps, crumbs and scattered grit.
    big, mid, fine = noise(n, 2, 9), noise(n, 6, 40, 1.1), noise(n, 60, 340, 0.3)
    h = 0.30 * big + 0.42 * mid + 0.28 * fine
    col = ramp((h - 0.25) * 2.0, "#6d4a2c", "#94683f", "#ad8252", "#c39a68")
    col *= (0.86 + 0.28 * fine)[..., None]
    for _ in range(900):
        r = rng.uniform(2, 6)
        stamp(h, col, *rng.uniform(0, n, 2), r, pebble(rng.uniform(0, 6), rng.uniform(.6, 1), rng.uniform(0, 6)),
              rgb(rng.choice(["#8d6b48", "#b08c62", "#a58259", "#755233"])), 0.25)
    for _ in range(70):
        r = 7 + 17 * rng.random() ** 3
        stamp(h, col, *rng.uniform(0, n, 2), r, pebble(rng.uniform(0, 6), rng.uniform(.6, 1), rng.uniform(0, 6)),
              rgb(rng.choice(["#9c8a74", "#8b7a68", "#b3a088", "#a88f72"])), 0.45)
    save("dirt_n", normal(soften(h - 0.28 * fine * 0.8, 1.6), 9), True)
    save("dirt", np.dstack([col, h]))

    # Moss: thousands of tiny overlapping rosettes.
    h = noise(n, 3, 16) * 0.45
    tone = noise(n, 2, 12)
    ys, xs = np.mgrid[-14:15, -14:15]
    for _ in range(15000):
        r = rng.uniform(5, 12)
        a = rng.uniform(0, 6.3)
        d = np.hypot(xs, ys) / r
        ang = np.arctan2(ys, xs) + a
        star = np.clip(1 - d * (1.0 + 0.45 * np.cos(ang * rng.integers(5, 8))), 0, 1)
        cy, cx = rng.integers(0, n, 2)
        iy, ix = (ys + cy) % n, (xs + cx) % n
        base = h[cy, cx] * 0.72 + rng.uniform(0.05, 0.22)
        h[iy, ix] = np.maximum(h[iy, ix], np.where(star > 0, base + star * 0.30, 0))
    h = (h - h.min()) / (h.max() - h.min())
    col = ramp(h * 1.05 - 0.05 + (tone - 0.5) * 0.35, "#27330f", "#4a6020", "#6f8a31", "#95ab42", "#bcc75e")
    save("moss_n", normal(h, 6), True)
    save("moss", np.dstack([col, h]))

    # Litter: shredded leaves, husks and needles over dark humus.
    h = noise(n, 4, 60, 0.7) * 0.4
    col = ramp(noise(n, 5, 200, 0.5), "#33241a", "#4d3826", "#694d31")
    tones = ["#7a5836", "#8f6a3c", "#6a4a30", "#a07c48", "#7d6a3a", "#5e4630", "#94854a"]
    for i in range(1500):
        r = rng.uniform(10, 34)
        narrow = rng.random() < 0.45
        stamp(h, col, *rng.uniform(0, n, 2), r, leaf(rng.uniform(0, 6.3), rng.uniform(.05, .1) if narrow else rng.uniform(.25, .48)),
              rgb(rng.choice(tones)) * rng.uniform(.75, 1.1), 0.25 + 0.25 * i / 1500)
    save("litter_n", normal(h, 6), True)
    save("litter", np.dstack([col, h]))


def materials():
    n = 512
    # Grey detail textures multiply the painted vertex colour. 0.5 is neutral in the shader.
    y, x = np.mgrid[0:n, 0:n] / n
    warp = noise(n, 1, 4) * 0.35 + noise(n, 4, 14) * 0.08
    rings = 0.5 + 0.5 * np.sin((x * 9 + warp * 6) * 2 * np.pi)
    f = np.fft.fftfreq(n) * n
    fx, fy = np.meshgrid(f, f)
    streak = np.fft.ifft2(np.fft.fft2(rng.normal(size=(n, n))) * np.exp(-(fy / 3.5) ** 2 - (fx / 110) ** 2)).real
    streak = np.clip(streak / streak.std() * 0.2 + 0.5, 0, 1)
    h = 0.35 * rings ** 0.6 + 0.65 * streak
    save("wood", 0.26 + 0.5 * h)
    save("wood_n", normal(h, 3.2), True)
    ridge = 1 - np.abs(noise(n, 2, 12) - 0.5) * 2
    h = 0.4 * noise(n, 2, 10) + 0.25 * ridge + 0.35 * noise(n, 24, 200, .4)
    save("stone", 0.25 + 0.5 * h)
    save("stone_n", normal(h, 4.0), True)
    # Water ripples, seamless.
    save("ripple_n", normal(noise(n, 3, 22, 1.2), 6.0), True)
    # General noise: R broad, G medium, B fine.
    save("noise", np.dstack([noise(n, 1, 5), noise(n, 5, 28, .8), noise(n, 28, 200, .4)]))


def aniso(n, lo, hi, stretch, slope=1.0):
    """Seamless noise drawn out along y by stretch."""
    f = np.fft.fftfreq(n) * n
    fx, fy = np.meshgrid(f, f)
    r = np.hypot(fx, fy / stretch)
    amp = np.where((r >= lo) & (r <= hi), 1.0 / np.maximum(r, 1) ** slope, 0)
    x = np.fft.ifft2(np.fft.fft2(rng.normal(size=(n, n))) * amp).real
    return (x - x.mean()) / x.std()


def edges(n, kx, ky, warp):
    """Seamless warped Voronoi: 0 on cell borders, rising inward. kx and ky cells across and along."""
    px, py = rng.uniform(.08, .92, (ky, kx)), rng.uniform(.08, .92, (ky, kx))
    y, x = np.mgrid[0:n, 0:n] / n
    X = x * kx + warp * (noise(n, 2, 24, 1.1) - .5) * 5
    Y = y * ky + warp * (noise(n, 2, 24, 1.1) - .5) * 5
    cx, cy = np.floor(X).astype(int), np.floor(Y).astype(int)
    d1, d2 = np.full((n, n), 9.0), np.full((n, n), 9.0)
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            j, i = cy + oy, cx + ox
            d = np.hypot(i + px[j % ky, i % kx] - X, j + py[j % ky, i % kx] - Y)
            near = d < d1
            d2 = np.where(near, d1, np.minimum(d2, d))
            d1 = np.where(near, d, d1)
    return d2 - d1


def pack(name, h, strength, cavity_r=9):
    """R height tone, G cavity (dark in creases), B worn high edges."""
    wide = soften(h, cavity_r)
    rel = (h - wide) / (np.std(h - wide) + 1e-6)
    save(name, np.dstack([np.clip(.5 + (h - h.mean()) / h.std() * .17, 0, 1), np.clip(.78 + rel * .22, 0, 1), np.clip(rel * .45 - .25, 0, 1)]))
    save(name + "_n", normal(h, strength), True)


def sculpted():
    """Surfaces for a centimetre world: flaking bark and earth pressed from pellets."""
    n = 1024
    # Bark: thin layers that lift and break off in flakes, long cracks, breathing pores.
    q = aniso(n, 1, 7, .5, 1.0) * 1.0 + aniso(n, 7, 40, .6, 1.2) * .20
    layer = np.floor(q)
    lip = np.clip((q - layer) / .10, 0, 1)
    h = layer * .16 + lip * .16 + (q - layer) * .03
    rib = aniso(n, 5, 16, .14, .6)
    h += .05 * rib
    gap = edges(n, 6, 2, .07)  # long plates that part along the grain
    open_ = .05 + .13 * noise(n, 1, 6)
    h += .10 * np.clip(gap / .35, 0, 1) ** .5
    h -= .30 * np.clip(1 - gap / open_, 0, 1) ** .7
    for _ in range(150):  # pores: short raised lips across the grain
        cx, cy, w = rng.integers(0, n), rng.integers(0, n), rng.integers(9, 26)
        ys, xs = np.mgrid[-6:7, -w:w + 1]
        e = (xs / w) ** 2 + (ys / 5.0) ** 2
        iy, ix = (ys + cy) % n, (xs + cx) % n
        h[iy, ix] += np.where(e < 1, .10 * (1 - e), 0) - .13 * np.exp(-(ys / 1.3) ** 2) * (np.abs(xs) < w * .75)
    h += .014 * aniso(n, 60, 330, .5, .3)
    pack("bark", h, 13)
    # Earth: pellets the ants carried out and pressed together, grit between them.
    h = .30 * (noise(n, 1, 6) - .5)
    for count, r0, r1 in ((1500, 9, 20), (420, 22, 40), (90, 40, 62)):
        for _ in range(count):
            r = rng.uniform(r0, r1)
            sq, a = rng.uniform(.72, 1), rng.uniform(0, 3.2)
            R = int(r) + 2
            ys, xs = np.mgrid[-R:R + 1, -R:R + 1] / r
            e = np.hypot(np.cos(a) * xs + np.sin(a) * ys, (np.cos(a) * ys - np.sin(a) * xs) / sq)
            e = e + .10 * np.sin(np.arctan2(ys, xs) * 3 + a * 5) + .05 * np.sin(np.arctan2(ys, xs) * 7 + a)
            cy, cx = rng.integers(0, n, 2)
            iy, ix = (ys * r + cy).round().astype(int) % n, (xs * r + cx).round().astype(int) % n
            dome = h[cy, cx] * .8 + r / 62 * .34 * np.sqrt(np.clip(1 - e ** 2, 0, 1))
            h[iy, ix] = np.maximum(h[iy, ix], np.where(e < 1, dome, -9))
    h += .035 * (noise(n, 50, 330, .3) - .5) * 2
    gap = edges(n, 4, 4, .05)  # drying cracks, broken into short runs
    h -= .22 * np.clip(1 - gap / .045, 0, 1) * np.clip((noise(n, 1, 6) - .48) * 9, 0, 1)
    pack("pellets", h, 11, 12)


def thread():
    """Two twisted plies with separate fibres; tiles in both directions."""
    n = 256
    y, x = np.mgrid[0:n, 0:n] / n
    ply = np.abs(np.sin(np.pi * (x + y))) ** .7
    fibre = 0.5 + 0.25 * np.sin(2 * np.pi * (9 * x + 7 * y + .8 * noise(n, 2, 6))) + 0.25 * np.sin(2 * np.pi * (17 * x + 14 * y + noise(n, 3, 9)))
    h = 0.68 * ply + 0.32 * fibre * (.4 + .6 * ply)
    save("thread", 0.16 + 0.62 * h)
    save("thread_n", normal(h, 3.0), True)


def leaves():
    # Left half: clover leaflet, u -0.5..0.5 across, v 0..1 from stem to tip. Right half: long leaf.
    # R vein, G pale chevron, B mottling. A corner strip is neutral for stems.
    S = 1024
    im = Image.new("L", (S, S // 2), 0)
    d = ImageDraw.Draw(im)
    H = S // 2
    for side in (-1, 1):
        for i in range(17):
            v = 0.05 + i * 0.053
            pts = []
            for k in range(14):
                t = k / 13
                pts.append((H * (0.5 + side * t * 0.55), H * (1 - (v + t * 0.42 - t * t * 0.10))))
            d.line(pts, fill=150, width=3)
            for k in (5, 9):
                x0, y0 = pts[k]
                d.line([(x0, y0), (x0 + side * 26, y0 - 34)], fill=80, width=2)
    d.line([(H * .5, H), (H * .5, 0)], fill=255, width=7)
    for side in (-1, 1):
        for i in range(22):
            v = i * 0.05 - 0.05
            d.line([(H * 1.5 + side * t * H * .5, H * (1 - v - t * .22)) for t in (0, .33, .66, 1)], fill=130, width=2)
    d.line([(H * 1.5, H), (H * 1.5, 0)], fill=255, width=8)
    vein = np.asarray(im.filter(ImageFilter.GaussianBlur(1.3))) / 255.0
    yy, xx = np.mgrid[0:H, 0:S] / H
    u, v = np.abs(xx - 0.5), 1 - yy
    c = v - (0.60 - u * 0.75)
    chevron = np.exp(-(c / 0.065) ** 2) * (xx < 1) * np.clip(1.2 - u * 1.5, 0, 1)
    nz = np.tile(noise(H, 3, 60, .7), (1, 2))
    save("leaf", np.dstack([vein, chevron, nz]))


if __name__ == "__main__":
    ground(); materials(); sculpted(); thread(); leaves()
    os.system(f"du -sh {OUT}")
