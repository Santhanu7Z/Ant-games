"""Rival colonies seen at the borders, and carved signs.
Run: /opt/anttools/venv/bin/python tools/assets/environment/colonies.py"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from craft import *
from rocks import dry_leaf


def grow(base, voxel, mat, smooth=2):
    m = remeshed(base, voxel, smooth, mat)
    keep = [i for i, f in enumerate(m.f) if max(m.v[k][1] for k in f) > -.3]
    m.f, m.uv, m.m, m.s = ([x[i] for i in keep] for x in (m.f, m.uv, m.m, m.s))
    return m


def carpenter_stump():
    """Old stump worked into a fortress: galleries, stairs, stacked boards."""
    m = Mesh(4)
    g = m.rng
    seg, rows = 120, 46
    pos, uvs, cols = [], [], []
    doors = [(math.pi + .15, 1.7, 1.5), (math.pi - .7, 5.2, .9), (math.pi + .75, 6.0, 1.0), (math.pi + .05, 8.2, .8), (2.0, 3.2, 1.0), (4.6, 4.4, .9)]
    for r in range(rows):
        t = r / (rows - 1)
        y = -.5 + 11.5 * t
        ring, rc = [], []
        for k in range(seg):
            a = -k / seg * TAU
            flare = 6.2 + 3.4 * math.exp(-y / 1.6) * (.55 + .45 * abs(math.sin(a * 2.5 + .4)) ** 1.5)
            d = v3(math.cos(a), 0, math.sin(a))
            ridge = abs(math.sin(a * 15 + 2.2 * fbm(d * 3 + v3(0, y * .16, 0), 1, 3))) ** .6
            f = flare * (1 + .06 * fbm(d * 2 + UP * y * .2, 1, 3, 4)) - .55 * (1 - ridge)
            dark = 0
            for da, dy, dr in doors:
                q = math.hypot(math.atan2(math.sin(a - da), math.cos(a - da)) * flare, (y - dy) * .8) / dr
                if q < 1.15:
                    k2 = min(1, (1.15 - q) / .3)
                    f -= 1.7 * k2
                    dark = max(dark, k2)
                elif q < 1.6:
                    f += .16
            top = y + (1.2 * fbm(d * 2.4, 1, 3, 9) if t == 1 else 0)
            ring.append(d * f + UP * top)
            c = mix("#40312c", "#8a6a55", .15 + .85 * ridge)
            rc.append(mix(c, "#c98f55", .85 * dark) if dark else c)
        pos.append(ring); cols.append(rc)
        uvs.append([(k / seg * 14, y * .22) for k in range(seg + 1)])
    m.grid(pos, uvs, cols, "bark", wrap=True)
    rim = pos[-1]
    rings = []
    for q in np.linspace(1, .02, 26):
        rings.append([v3(p[0] * q, p[1] * q + (10.6 + .10 * math.sin(q * 60)) * (1 - q) + .25 * fbm(p * q, .5, 2, 3), p[2] * q) for p in rim])
    m.grid(rings, [[(p[0] * .3, p[2] * .3) for p in r] + [(r[0][0] * .3, r[0][2] * .3)] for r in rings],
           [[mix("#9a6a40", "#dcb07a", .5 + .5 * math.sin(q * 60)) for _ in rim] for q in np.linspace(1, .02, 26)], "wood", wrap=True)
    for da, dy, dr in doors:
        d = v3(math.cos(da), 0, math.sin(da))
        s = v3(-d[2], 0, d[0])
        o = d * 5.6 + UP * dy
        m.fan([o + (s * math.cos(-k / 18 * TAU) + UP * math.sin(-k / 18 * TAU) * 1.2) * dr * .8 for k in range(18)][::-1], o, rgb("#ffab4a"), "glow")
        m.fan([o + (s * math.cos(-k / 18 * TAU) + UP * math.sin(-k / 18 * TAU) * 1.2) * dr * .8 for k in range(18)], o, rgb("#ffab4a"), "glow")
        for i in range(4):
            q = d * (6.7 + i * .35) + UP * (dy - dr * 1.15)
            m.plank(q - s * dr * 1.3, q + s * dr * 1.3, .32, .12, "wood", "#c08e58", "#87603c")
    for i in range(20):  # stair winding up the front
        a = math.pi - 1.25 + i * .075
        d = v3(math.cos(a), 0, math.sin(a))
        m.plank(d * 6.6 + UP * (.4 + i * .27), d * 8.2 + UP * (.4 + i * .27), .55, .13, "wood", "#c08e58", "#87603c")
        if i % 4 == 0:
            m.twig(d * 8.0 + UP * -.2, d * 8.0 + UP * (1.4 + i * .27), .12, BARK, 8, 8, .03, 1, col2=BARK2)
    for j in range(3):  # cut boards
        for i in range(5 - j):
            m.plank((-10.5 + i * .05, .25 + j * .36, 4 + i * .75 + j * .35), (-6 + g.uniform(-.3, .3), .25 + j * .36, 6.2 + i * .75 + j * .35), .66, .30, "wood", "#d3a268", "#9c7044")
    m.bake_ao(.75, 2.5, 14)
    return m


def carpenter_log():
    m = Mesh(6)
    root_limb(m, [v3(-9, 1.7, 0), v3(-3, 2.0, .6), v3(3, 1.8, -.2), v3(9, 1.5, .5)], [2.5, 2.3, 2.2, 1.9], 5, 60, 80, "#80614e", "#3d2e2a", .3, .16)
    g = m.rng
    for i in range(9):
        a = g.uniform(.3, 1.2)
        p = v3(-7 + i * 1.7, 2.0 + 2.1 * math.sin(a), 2.15 * math.cos(a))
        d = unit(v3(0, math.sin(a), math.cos(a)))
        window(m, p + d * .12, d, g.uniform(.35, .6), "#ff9e3e")
    for i in range(3):
        m.blob((-5 + i * 5, .1, 4.2 + g.uniform(-.5, .5)), (1.8, g.uniform(.9, 1.5), 1.6), "soil", "#e0b77c", "#b98a54", 24, 12, .18)
    m.bake_ao(.7, 2.0, 12)
    return m


def fire_mound(seed, r, h):
    """Red crumbled cone with a glowing crater and a palisade of thorns."""
    base = Mesh(seed)
    g = base.rng
    for i in range(6):
        t = i / 5
        base.blob((g.uniform(-.1, .1) * r, h * t * .8, g.uniform(-.1, .1) * r), (r * (1 - .72 * t), h * .30, r * (1 - .72 * t)), "soil", seg=24, rings=12, rough=.25)
    for i in range(14):
        a, q = g.uniform(0, TAU), g.uniform(.5, .95) * r
        base.blob((math.cos(a) * q, .2, math.sin(a) * q), (r * g.uniform(.12, .28),) * 3, "soil", seg=12, rings=8, rough=.3)
    m = grow(base, r * .035, "soil")

    def shape(p):
        rad = math.hypot(p[0], p[2])
        q = np.array(p) + unit(v3(p[0], .5, p[2])) * (.35 * fbm(p, .5, 3, seed) + .12 * fbm(p, 2.0, 2, 7))
        if rad < r * .26 and p[1] > h * .6:
            q[1] -= (r * .26 - rad) * 1.9
        gully = abs(math.sin(math.atan2(p[2], p[0]) * 5 + 2 * fbm(p, .3, 2, 2)))
        q -= unit(v3(p[0], 0, p[2])) * .35 * (1 - gully) ** 3
        return q
    m.shift(shape)
    for i, p in enumerate(m.v):
        t = min(1, max(0, .45 + fbm(p, .9, 3, 3)))
        m.c[i] = np.append(mix("#5a2018", "#b8502c", t), 1.0)
    for i in range(120):
        p = m.v[g.integers(len(m.v))]
        s = g.uniform(.10, .26)
        m.blob(p, (s, s * .8, s), "soil", mix("#6a281c", "#c86a3a", g.random()), None, 7, 5, .25)
    for i in range(7):
        a = g.uniform(0, TAU)
        y = g.uniform(.25, .7) * h
        rr = r * (1 - .80 * y / h) + .35
        d = v3(math.cos(a), .25, math.sin(a))
        window(m, v3(math.cos(a) * rr, y, math.sin(a) * rr), d, g.uniform(.25, .45), "#ff6a24")
    m.blob((0, h * .72, 0), (r * .16, h * .05, r * .16), "glow", "#ff7a2a", None, 16, 8, .2)
    for i in range(15):
        a = i / 15 * TAU + g.uniform(-.1, .1)
        d = v3(math.cos(a), 0, math.sin(a))
        m.tube([d * r * 1.05 - UP * .3, d * r * 1.12 + UP * 1.2, d * r * 1.28 + UP * g.uniform(2.2, 3.2)], [.22, .15, .02], "bark", "#8a4030", "#40201c", 8, 8, rough=.2)
    m.bake_ao(.7, 2.0, 12)
    return m


def weaver_bush():
    """Forked branches holding leaf nests drawn together with silk."""
    m = Mesh(9)
    g = m.rng
    root_limb(m, [v3(0, -.5, 0), v3(.6, 4, .3), v3(-.3, 8, .2), v3(1.2, 13, -.3), v3(.6, 17, 0)], [.95, .75, .6, .42, .2], 3, 24, 50, "#8a6a58", "#46343a")
    for a, y0, L in ((.4, 5, 6.5), (2.6, 7, 6), (4.5, 9, 5.5), (1.5, 11, 4.5), (5.6, 12.5, 3.6)):
        d = v3(math.cos(a), 0, math.sin(a))
        p = root_limb(m, [v3(.2, y0, .1), d * L * .4 + UP * (y0 + 1.8), d * L * .8 + UP * (y0 + 1.9), d * L + UP * (y0 + 1.2)], [.42, .32, .22, .10], int(y0), 14, 30, "#8a6a58", "#46343a")
        leafball(m, p[-1] - UP * 1.6, g.uniform(1.4, 1.9), g)
        for i in range(10):
            q = p[g.integers(8, 29)]
            e = unit(g.normal(size=3) + d * .4)
            leaf_panel(m, q - np.cross(e, UP) * .5 + e * .3, q + np.cross(e, UP) * .5 + e * .3, q + np.cross(e, UP) * .25 + e * 2.1, q - np.cross(e, UP) * .25 + e * 2.1, "#577f35", "#a9c455", .1, i)
    m.bake_ao(.5, 1.5, 8)
    return m


def leafball(m, c, r, g):
    for i in range(26):
        y = 1 - 2 * (i + .5) / 26
        a = i * 2.39996
        d = v3(math.sqrt(1 - y * y) * math.cos(a), y, math.sqrt(1 - y * y) * math.sin(a))
        s = unit(np.cross(d, UP + d * .1 + v3(.05, 0, .02)))
        t = np.cross(s, d)
        L, w = r * .85, r * .42

        def pt(u, v):
            q = d + s * (u - .5) * 2 * w / r * math.sin(math.pi * min(1, v * .9 + .07)) ** .7 + t * (v - .5) * 1.7 * L / r
            return c + unit(q) * r * (1 + .05 * (i % 3) + .06 * (v - .5) ** 2) * v3(.85, 1.2, .85)
        k = g.random()
        m.sheet(pt, 7, 9, "plant", lambda u, v: np.append(mix(mix("#5d8a38", "#9a8a3a", k), "#c0cf62", v * .7), .6), lambda u, v: (.5 + (.05 + u * .9) * .5, v * .96 + .02))
    for i in range(16):
        d = unit(g.normal(size=3))
        e = unit(np.cross(d, g.normal(size=3)))
        m.tube([c + unit(d * math.cos(q) + e * math.sin(q)) * r * 1.13 * v3(.85, 1.2, .85) for q in np.linspace(0, 1.6, 7)], .022, "silk", "#fff4dc", None, 5, 12, caps=False)
    m.blob(c - UP * r * .95, (r * .30, r * .16, r * .30), "glow", "#ffd98a", None, 14, 8, .1)


def trapjaw_lair():
    """Heap of dry leaves over a dark mouth ringed with toothed thorns."""
    m = Mesh(12)
    g = m.rng
    base = Mesh(12)
    base.blob((0, .2, -1.2), (5.2, 3.4, 4.6), "soil", seg=26, rings=14, rough=.3)
    base.blob((-3.4, .1, 1), (2.4, 1.8, 2.2), "soil", seg=16, rings=10, rough=.3)
    base.blob((3.5, .1, 1), (2.3, 1.6, 2.3), "soil", seg=16, rings=10, rough=.3)
    hill = grow(base, .22, "soil")
    hill.shift(lambda p: p + unit(v3(p[0], .6, p[2])) * .3 * fbm(p, .6, 3, 2) - v3(0, 0, 3.4 * max(0, 1 - math.hypot(p[0] / 1.5, (p[1] - .7) / 1.4)) ** .6 if p[2] > 1.5 else 0))
    hill.c = [np.append(mix("#2a1c16", "#5e4230", min(1, max(0, .5 + fbm(p, .9, 3)))), 1.0) for p in hill.v]
    m.add(hill)
    pts = [p for p in hill.v if p[1] > .3 and not (abs(p[0]) < 1.9 and p[1] < 2.4 and p[2] > 0)]
    for i in range(70):
        p = pts[g.integers(len(pts))]
        n = unit(v3(p[0] * .5, 1.4, p[2] * .5))
        s = unit(np.cross(n, g.normal(size=3)))
        leaf = dry_leaf(i, g.uniform(2.0, 3.6), *[("#7a4a28", "#b87c3c"), ("#6a3424", "#b05a34"), ("#80602c", "#c8a04c"), ("#5a4030", "#94704a")][i % 4])
        m.add(leaf, p + n * .1, basis=np.stack([s, n, np.cross(s, n)], 1))
    for sd in (-1, 1):
        for i in range(6):
            t = i / 5
            a = v3(sd * (1.9 - .1 * i), .2 + 2.2 * t, 2.6 - 1.0 * t)
            m.tube([a, a + v3(-sd * .5, .25, .9), a + v3(-sd * 1.15, .15 - .2 * t, 1.5)], [.20, .13, .015], "bark", "#c9b48c", "#6a4a34", 9, 9, rough=.15)
    for i in range(6):
        a = i / 6 * TAU
        glow_mushroom(m, math.cos(a) * 4.8, 2.0 + math.sin(a) * 1.4, g.uniform(.5, 1.0), False)
    m.bake_ao(.7, 1.6, 10)
    return m


def sign(seed, w, h, post_h, planks=2):
    """Blank carved board on a crooked post. Letters are added in the game."""
    m = Mesh(seed)
    g = m.rng
    for sd in (-1, 1):
        x = sd * w * .44
        post(m, (x * 1.04, -.2, -.10), (x + .04, post_h + h + (.30 if sd < 0 else .12), -.12), .085, wraps=())
    for i in range(planks):
        y = post_h + (i + .5) * h / planks
        first = len(m.v)
        m.plank((-w / 2 + g.uniform(-.12, .02), y + g.uniform(-.03, .03), .02), (w / 2 + g.uniform(-.02, .14), y + g.uniform(-.03, .03), .02), h / planks * .97, .13, "wood", "#b9854e", "#7c5434", v3(0, 0, 1), .024, 64, .3, .86)
        # Knife chips on opposite edges. Leave a flat land for the painted letters.
        for vertex in m.v[first:]:
            edge = vertex[1] - y
            if abs(edge) > .16:
                for x0, direction in ((-.73,1),(.28,-1),(.84,1),(-.54,-1)):
                    if edge*direction > 0:
                        chip = max(0,1-abs(vertex[0]-x0-.09*i)/.065)
                        vertex[1] -= direction*.027*chip
                        vertex[2] -= .018*chip
        for j in range(9):
            yy = y + (.166 + .008*(j//2)) * (-1 if j%2 else 1)
            start = -.95 + .16*j
            path = [v3(start+t, yy+.006*math.sin(t*12+j), .085) for t in np.linspace(0,.38,13)]
            m.tube(path,[.001,.004,.001],"wood","#6c3c1b",None,5,13)
        for sd in (-1, 1):
            x = sd * w * .44
            for q in (-1, 1):
                for strand in range(3):
                    path = []
                    for t in np.linspace(-1, 1, 49):
                        a = strand*TAU/3 + 4*math.pi*t
                        z = .142 + .029*q*(1-t*t) - .142*t**6
                        path.append(v3(x+q*.104*t+.014*math.cos(a), y+.17*t, z+.014*math.sin(a)))
                    m.tube(path,.011,"thread",YELLOW,YELLOW2,7,49)
    for i in range(4):
        a = i / 4 * TAU + .5
        m.blob((math.cos(a) * .22, .03, -.1 + math.sin(a) * .2), (.17, .13, .15), "stone", "#9a8f86", None, 14, 9, .25, facet=.3)
    m.bake_ao(.6, .6, 12)
    return m


if __name__ == "__main__":
    export("colonies", {"stump": carpenter_stump(), "log": carpenter_log(), "fire_a": fire_mound(3, 6.5, 8.5), "fire_b": fire_mound(8, 4.4, 5.2), "weaver": weaver_bush(), "trapjaw": trapjaw_lair(),
                        "sign_a": sign(2, 2.5, 1.0, 1.35), "sign_b": sign(5, 2.2, .85, 1.5)})
