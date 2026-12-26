"""Cling film (with alpha) and thin tinplate."""
import math
import os
import numpy as np
from PIL import Image
import textures as T
from textures import _xx as x, _yy as y, noise, smooth, voronoi, scratches, ramp, rust_mask, save, blur


def main():
    # Film that has been screwed up and pulled flat again: a few hundred
    # straight folds, each with a sharp crest, crossing one another.
    rng = np.random.default_rng(201)
    h, line = np.zeros_like(x), np.zeros_like(x)
    for i in range(420):
        big = i < 46
        cx, cy = rng.random(2) * 1.2 - .1
        ang = rng.normal(math.pi / 2, .42) if rng.random() < .62 else rng.random() * math.pi
        if big and rng.random() < .6:      # long pulls fan out from the ties along the top
            cx, cy = (rng.integers(0, 11) + .5) / 11, rng.uniform(.80, 1.0)
        c, s_ = math.cos(ang), math.sin(ang)
        d, t = -(x - cx) * s_ + (y - cy) * c, (x - cx) * c + (y - cy) * s_
        half = rng.uniform(.16, .48) if big else rng.uniform(.03, .15)
        w = half * rng.uniform(.07, .20)
        d = d + rng.normal(0, .04) * t * t / half
        run = np.clip(1 - (np.abs(t) / half) ** 2, 0, 1)
        sign = 1 if rng.random() < .6 else -1
        side = np.where(d > 0, w, w * rng.uniform(.25, .8))
        h += sign * w * 9 * np.exp(-np.abs(d) / side) * run
        line += np.exp(-(d / (.0011 + .0022 * run * big)) ** 2) * run * (.8 if big else .42) * rng.uniform(.3, 1)
    gy, gx = np.gradient(h)
    slope = np.clip(np.hypot(gx, gy) * 26, 0, 1)
    fold = np.clip(line, 0, 1)
    milky = smooth(noise(5, 5, 207, 5), .50, .80)
    h = (h - h.min()) / (h.max() - h.min())
    a = np.clip(.10 + fold * .34 + slope * .20 + milky * .14, 0, 1)
    rgb = np.clip(.93 + fold[..., None] * .07 - (1 - fold[..., None]) * np.array([.05, .01, .0]), 0, 1)
    save("wrap", rgb, h, 3.2, .07 + milky * .28)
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
