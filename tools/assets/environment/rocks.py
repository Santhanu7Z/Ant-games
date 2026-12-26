"""Stones and fallen litter. Run: /opt/anttools/venv/bin/python tools/assets/environment/rocks.py"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from kit import *


def stone(seed, flat, seg=26, rings=16):
    m = Mesh(seed)
    m.blob((0, flat * .55, 0), (1, flat, .8), "stone", "#a3978a", "#857a6e", seg, rings, .30, .9, facet=.45, floor=-.05)
    m.bake_ao(.7, 1.0, 16)
    return m


def crumbs(seed, n, spread):
    """Loose pellets, grit and a few fibres in one low cluster."""
    m = Mesh(seed)
    g = m.rng
    for i in range(n):
        a, r = g.uniform(0, TAU), spread * math.sqrt(g.random())
        s = .012 + .042 * g.random() ** 2.4
        stone_ = g.random() < .16
        c = mix("#a3978a", "#6f655a", g.random()) if stone_ else mix("#4a3122", "#86643f", g.random())
        m.blob((r * math.cos(a), s * .12, r * math.sin(a)), (s, s * g.uniform(.45, .8), s * g.uniform(.55, 1)), "stone_plain" if stone_ else "soil_plain", c, None, 5, 3, .55)
    for i in range(5):
        a, r, y = g.uniform(0, TAU), spread * g.random(), g.uniform(0, TAU)
        p, d = v3(r * math.cos(a), .015, r * math.sin(a)), v3(math.cos(y), 0, math.sin(y)) * g.uniform(.06, .16)
        m.tube([p - d, p + UP * .02, p + d], [.007, .004], "soil_plain", "#b08a58", None, 3, 4, caps=False)
    return m


def dry_leaf(seed, L, col, col2):
    m = Mesh(seed)

    def pt(u, v):
        lobe = .72 + .28 * abs(math.sin(v * math.pi * 3.5)) ** .6
        w = L * .3 * math.sin(math.pi * min(1, v * .95 + .03)) ** .7 * lobe
        x = (u - .5) * 2 * w
        return v3(x, .10 + abs(x) * .45 + .35 * L * (v - .5) ** 2 + .06 * math.sin(v * 9 + x * 5), (v - .5) * L)
    m.sheet(pt, 9, 24, "plant", lambda u, v: np.append(mix(col, col2, min(1, max(0, .5 + fbm(v3(u * 2, v * 3, seed), 1.5)))), .55),
            lambda u, v: (.5 + (.05 + u * .9) * .5, v * .98))
    k = len(m.uv)
    m.tube([v3(0, .12 + .09 * L, -L * .5), v3(.05, .1, -L * .72)], [.03, .02], "plant", col, sides=5, segs=3, alpha=.2)
    m.uv[k:] = [[(.985, .02)] * len(u) for u in m.uv[k:]]
    return m


def twig(seed, L, r):
    m = Mesh(seed)
    p = m.twig((-L / 2, r, 0), (L / 2, r * 1.1, 0), r, "#7d5a3a", 11, 14, .10, 2, col2="#54402c")
    m.tube([p[8], p[8] + v3(L * .10, L * .05, L * .13), p[8] + v3(L * .2, r * .2, L * .22)], [r * .6, r * .4, r * .22], "bark", "#7d5a3a", "#54402c", sides=8, segs=6, rough=.2)
    m.bake_ao(.6, .6, 12)
    return m


def acorn_cap(m, y0, s=1.0, col="#7a5a3a"):
    prof = [(.48, 0), (.60, .02), (.62, .12), (.59, .21), (.54, .28), (.46, .36), (.36, .42), (.24, .465), (.12, .49), (.06, .51), (.05, .72), (.001, .73)]
    m.lathe([(r * s, y0 + y * s) for r, y in prof], "bark", col, 40, wave=lambda a, y: .035 * math.sin(a * 11 + y * 14 / s) + .03 * math.sin(-a * 11 + y * 14 / s))


def acorn(seed):
    m, b = Mesh(seed), Mesh(seed)
    b.lathe([(.001, -.72), (.05, -.70), (.12, -.655), (.24, -.60), (.36, -.50), (.45, -.35), (.51, -.18), (.535, -.02), (.54, .1), (.50, .35)], "paint", "#a8713a", 26,
            col_fn=lambda a, y, r, n: mix("#c08a48", "#8a5628", min(1, max(0, .5 + n))))
    acorn_cap(b, .3)
    m.add(b, (0, .5, 0), basis=np.array([[1, 0, 0], [0, .25, -.97], [0, .97, .25]]))
    m.bake_ao(.6, .8, 12)
    return m


def husk(seed):
    m = Mesh(seed)
    for i in range(3):
        m.sheet(lambda u, v: v3(math.cos((u - .5) * 2.4) * .22 * math.sin(math.pi * (v * .9 + .05)) + i * .3 - .3, .05 + .2 * math.sin(math.pi * v) * .5 + .02 * i,
                                math.sin((u - .5) * 2.4) * .3 + (v - .5) * .9 * (1 - .2 * i)),
                7, 9, "plant", lambda u, v: np.append(mix("#8f6f3e", "#cbb074", v), .5), lambda u, v: (.985, .02))
    return m


if __name__ == "__main__":
    export("rocks", {"grit_a": stone(5, .62, 10, 6), "grit_b": stone(6, .75, 10, 6), "grit_c": stone(7, .5, 10, 6), "crumbs_a": crumbs(31, 26, .50), "crumbs_b": crumbs(32, 20, .36), "crumbs_c": crumbs(33, 30, .7), "stone_a": stone(1, .62), "stone_b": stone(2, .45), "stone_c": stone(3, .75), "stone_d": stone(4, .55),
                     "leaf_dry_a": dry_leaf(5, 2.4, "#8a5a2c", "#c08a44"), "leaf_dry_b": dry_leaf(6, 1.7, "#7a4426", "#b5673a"),
                     "twig_a": twig(7, 2.6, .10), "twig_b": twig(8, 1.7, .07), "acorn": acorn(9), "husk": husk(10)})
