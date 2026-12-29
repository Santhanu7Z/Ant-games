"""Printed and worn finishes: enamel (cream print on a cap), housing and
housing_onyx (tin-toy print), roller (a scuffed screw cap).

    python tools/assets/vehicles/wear_textures.py       (numpy, pillow; about 20 s)
"""
import numpy as np
from textures import N, _xx as x, _yy as y, hexc, noise, ramp, save, scratches, smooth

hair, deep = scratches(301, 420, .10), scratches(302, 90, .30)
cloud, fine = noise(5, 5, 303, 5), noise(40, 40, 304, 3)
rust_tone = ramp(noise(24, 24, 305, 4) * 1.3 - .15, [(0, "#3d1a0c"), (.5, "#8a3d16"), (1, "#c9762c")])


def chips(seed, where, amount):
    """Flaked lacquer: a crisp edge, and more of it where `where` is high."""
    raw = noise(9, 9, seed, 6, .6) + (fine - .5) * .10 + where
    chip = np.maximum(smooth(raw, amount, amount + .008), smooth(deep, .60, .68))
    return chip, smooth(raw, amount - .03, amount) * (1 - chip), smooth(raw, amount + .05, amount + .09)


def lacquer(name, paint, chip, lip, old, metal="#d9dcda"):
    """Paint over tin over rust."""
    bare = hexc(metal) * (.86 + .22 * fine[..., None])
    under = bare * (1 - old[..., None]) + rust_tone * old[..., None]
    top = paint * (.90 + .16 * cloud[..., None] - .10 * hair[..., None]) * (1 - .45 * lip[..., None])
    rgb = top * (1 - chip[..., None]) + under * chip[..., None]
    rough = (.40 + .22 * smooth(cloud, .45, .7) + .20 * hair + .15 * deep) * (1 - chip) + chip * (.38 + .5 * old)
    save(name, rgb, -chip * .5 + fine * .02 - deep * .1, 1.4, rough, chip * (1 - old) * .9)


# Enamel print: cream, crazed and rubbed, the red ground showing at the misprint.
c, l, o = chips(311, 0, .66)
stain = smooth(noise(4, 4, 312, 5), .5, .75)[..., None]
lacquer("enamel", hexc("#efdcb0") * (1 - stain * np.array([.14, .24, .40])), c, l, o)

# Tin-toy housings. The faces are mapped as discs, so the print is drawn round the middle.
r, a = np.hypot(x - .5, y - .5) * 2, np.arctan2(y - .5, x - .5)
off = (noise(3, 3, 321, 2) - .5) * .012                              # the second colour never lines up
frame = smooth(r + off, .800, .806) * (1 - smooth(r + off, .850, .856))
fine_line = smooth(r + off, .745, .749) * (1 - smooth(r + off, .762, .766))
rays = smooth(np.cos(a * 12), .10, .18) * smooth(r + off, .335, .342) * (1 - smooth(r + off, .690, .697))
sun = 1 - smooth(r + off, .270, .277)
eye = 1 - smooth(r + off, .150, .157)
rivet = np.maximum.reduce([1 - smooth(np.hypot(x - .5 - .465 * np.cos(t), y - .5 - .465 * np.sin(t)), .014, .017) for t in np.arange(12) / 12 * 2 * np.pi])
for name, ground, one, two, seed in (("housing", "#b5301f", "#f0b64a", "#5b1710", 322), ("housing_onyx", "#37333d", "#e4d6b6", "#8c2a20", 323)):
    paint = np.ones((N, N, 3)) * hexc(ground)
    for mask, colour in ((rays, two), (np.maximum(frame, fine_line), one), (sun, one), (eye, two)):
        paint = paint * (1 - mask[..., None]) + hexc(colour) * mask[..., None]
    if name == "housing":                                            # Ember's: licked by the exhaust
        soot = smooth(noise(5, 5, 324, 5) + (y - .5) * .5, .45, .75)[..., None]
        paint = paint * (1 - soot * .70)
    c, l, o = chips(seed, smooth(r, .84, .99) * .15, .765)
    lacquer(name, paint, np.maximum(c, rivet), np.maximum(l, 0), o * (1 - rivet), "#8d8b84")

# Screw cap plastic: chalky from the sun, scuffed grey, road dirt ground in.
scuff = smooth(noise(9, 9, 331, 6, .65), .56, .70)
grime = smooth(noise(5, 5, 332, 6, .62), .50, .70)
rgb = (.94 + (cloud - .5) * .14 + scuff * .06)[..., None] * np.ones(3)
rgb = rgb * (1 - grime[..., None] * np.array([.12, .17, .30])) * (1 - deep[..., None] * .22)
save("roller", rgb, -deep * .25 - hair * .06 - scuff * .06 + fine * .05, 1.4, .46 + scuff * .28 + grime * .30)
