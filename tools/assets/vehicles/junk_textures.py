"""Cling film (with alpha) and thin tinplate."""
import math
import os
import numpy as np
from PIL import Image
import textures as T
from textures import _xx as x, _yy as y, noise, sample, hexc, smooth, voronoi, scratches, ramp, rust_mask, save, blur


def main():
    # Film that has been screwed up and pulled flat again: a few hundred
    # straight folds, each with a sharp crest, crossing one another.
    rng = np.random.default_rng(201)
    h, line = np.zeros_like(x), np.zeros_like(x)
    for i in range(520):
        big = i < 20
        corner = 20 <= i < 130
        cx, cy = rng.random(2) * 1.2 - .1
        ang = rng.normal(math.pi / 2, .42) if rng.random() < .62 else rng.random() * math.pi
        if big and rng.random() < .6:      # long pulls fan out from the ties along the top
            cx, cy = (rng.integers(0, 11) + .5) / 11, rng.uniform(.80, 1.0)
        if corner:      # short gathers running out of the two tied corners
            sx, far = int(rng.random() < .5), rng.uniform(.03, .34)
            ang = rng.uniform(.12, 1.45)
            ang = math.pi - ang if sx else ang
            cx, cy = sx + math.cos(ang) * far, math.sin(ang) * far
        c, s_ = math.cos(ang), math.sin(ang)
        d, t = -(x - cx) * s_ + (y - cy) * c, (x - cx) * c + (y - cy) * s_
        half = rng.uniform(.16, .48) if big else rng.uniform(.03, .15)
        w = half * rng.uniform(.07, .20)
        d = d + rng.normal(0, .04) * t * t / half
        run = np.clip(1 - (np.abs(t) / half) ** 2, 0, 1)
        sign = 1 if rng.random() < .6 else -1
        side = np.where(d > 0, w, w * rng.uniform(.25, .8))
        h += sign * w * 9 * np.exp(-np.abs(d) / side) * run
        line += np.exp(-(d / (.0011 + .0022 * run * big)) ** 2) * run * (.55 if big else .46) * rng.uniform(.3, 1)
    gy, gx = np.gradient(h)
    slope = np.clip(np.hypot(gx, gy) * 26, 0, 1)
    fold = np.clip(line, 0, 1)
    milky = smooth(noise(5, 5, 207, 5), .50, .80)
    h = (h - h.min()) / (h.max() - h.min())
    a = np.clip(.17 + fold * .50 + slope * .30 + milky * .20, 0, 1)
    rgb = np.clip(.93 + fold[..., None] * .07 - (1 - fold[..., None]) * np.array([.05, .01, .0]), 0, 1)
    # The sun, put on with a chewed-grass brush: streaky, thin at the ends of
    # each stroke, flaked off along the folds. v runs down the sail.
    V = 1 - y
    px, py = (x - .5) * 1.90, (V - .47) * 1.40        # in the sail's own units
    rad, ang = np.hypot(px, py), np.arctan2(py, px)
    hairs = noise(5, 210, 221, 3)
    sweep = sample(noise(90, 4, 222, 3), (ang / math.tau) % 1, (rad * 1.7) % 1)
    shaky = (noise(9, 9, 223, 4) - .5)
    crack = smooth(fold, .18, .5)
    layer = np.zeros_like(x)
    ink = np.zeros(x.shape + (3,))
    def dab(shape, colour, streak, body):
        nonlocal layer, ink
        m = np.clip(shape, 0, 1) * np.clip(body + (streak - .5) * 1.0, .12, 1) * (1 - crack * .85)
        ink = ink * (1 - m[..., None]) + hexc(colour) * m[..., None]
        layer = np.maximum(layer, m)
    edge = lambda q, soft=.010: smooth(-q, -soft, soft)
    dab(edge(rad - .255 - shaky * .075 - (hairs - .5) * .06), "#d23c25", hairs, .84)
    dab(edge(rad - .150 - shaky * .09), "#e8662f", hairs, .30)
    dab(edge(np.abs(rad - .330 - shaky * .05) - .017 - shaky * .02), "#efa529", sweep, .82)
    for i in range(9):          # rays: one loaded stroke each, running dry
        t = i / 9 * math.tau + .1
        r2, a2 = rad - .465, (ang - t + math.pi) % math.tau - math.pi
        across = np.abs(a2 * rad + shaky * .05) - .030 * (1.25 - (r2 + .07) * 4.5)
        dry = np.clip(1.15 - (r2 + .07) * 4.2, 0, 1)
        dab(edge(across, .007) * edge(np.abs(r2) - .085 - shaky * .05), "#d23c25" if i % 2 else "#efa529", sweep * .6 + dry * .45, .68)
    for dx, L in ((-.08, .19), (.10, .11), (.03, .26)):     # it ran a little
        run = edge(np.abs(px - dx - shaky * .03) - .008, .004) * smooth(py, .18, .22) * (1 - smooth(py, .22 + L, .23 + L))
        dab(run, "#d23c25", hairs, .5)
    rgb = rgb * (1 - layer[..., None]) + ink * layer[..., None]
    a = np.maximum(a, np.clip(layer * 1.05, 0, .93))
    save("wrap", rgb, h, 3.2, .07 + milky * .20 + layer * .38)
    p = f"{T.OUT}/wrap.png"
    im = np.asarray(Image.open(p).convert("RGB"))
    Image.fromarray(np.dstack([np.full_like(im, 255) * 0 + (rgb * 255).astype(np.uint8), (a * 255).astype(np.uint8)])).save(p, optimize=True)

    # Tinplate: brushed, dented, speckled with rust only in small patches.
    rust, halo = rust_mask(211, .66)
    brush = noise(4, 170, 212, 3)
    sc, fine = scratches(213, 160), scratches(214, 700, .12)
    dull = smooth(noise(5, 5, 215, 5), .45, .70)
    al = np.clip(.86 + (brush - .5) * .16 + sc * .12 - dull * .14 - halo * .16, 0, 1)[..., None] * np.array([1.0, .99, .97])
    rc = ramp(noise(26, 26, 216, 4), [(0, "#5a2a12"), (.6, "#a9561f"), (1, "#d08a45")])
    m = rust[..., None] * .85
    save("tin", al * (1 - m) + rc * m, noise(5, 5, 217, 3) * .35 + brush * .05 - sc * .16 - fine * .05 + rust * .10, 1.0,
         (.26 + dull * .24 + (brush - .5) * .2 + sc * .15) * (1 - rust) + .9 * rust, 1 - rust * .95)


if __name__ == "__main__":
    main()
