"""Cling film (with alpha) and thin tinplate."""
import os
import numpy as np
from PIL import Image
import textures as T
from textures import _xx as x, _yy as y, noise, smooth, voronoi, scratches, ramp, rust_mask, save, blur


def main():
    # Film: flat facets between sharp creases, brighter and denser on the fold.
    wx, wy = x + (noise(5, 5, 201, 3) - .5) * .16, y + (noise(5, 5, 202, 3) - .5) * .16
    e1, w1 = voronoi(6, 5, 203, wx, wy, (1, .7))
    e2, w2 = voronoi(17, 13, 204, wx, wy, (1, .55))
    fold = np.maximum(1 - smooth(e1, 0, .035), (1 - smooth(e2, 0, .06)) * .55 * smooth(noise(4, 4, 205), .4, .6))
    h = w1 * .55 + w2 * .22 + fold * .25 + noise(24, 24, 206, 3) * .10
    a = np.clip(.13 + fold * .42 + (w2 - .5) * .07 + smooth(noise(6, 6, 207, 5), .62, .75) * .16, 0, 1)
    rgb = np.clip(.90 + fold[..., None] * .10 - (1 - fold[..., None]) * np.array([.05, .01, .0]), 0, 1)
    save("wrap", rgb, h, 1.1, .10 + smooth(noise(7, 7, 208, 5), .55, .75) * .30)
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
