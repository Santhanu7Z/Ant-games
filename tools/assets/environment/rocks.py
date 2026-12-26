"""Stones and fallen litter. Run: /opt/anttools/venv/bin/python tools/assets/environment/rocks.py"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from kit import *


def stone(seed, flat, seg=26, rings=16):
    m = Mesh(seed)
    m.blob((0, flat * .55, 0), (1, flat, .8), "stone", "#b8ab9c", "#92877a", seg, rings, .30, .9, facet=.45, floor=-.05)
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
        c = mix("#a3978a", "#6f655a", g.random()) if stone_ else mix("#5a483a", "#85705a", g.random())
        m.blob((r * math.cos(a), s * .12, r * math.sin(a)), (s, s * g.uniform(.45, .8), s * g.uniform(.55, 1)), "stone_plain" if stone_ else "soil_plain", c, None, 6, 4, .4)
    for i in range(int(n * .22)):  # trodden clods, half sunk
        a, r, q = g.uniform(0, TAU), spread * math.sqrt(g.random()), g.uniform(.05, .13)
        m.blob((r * math.cos(a), -q * .12, r * math.sin(a)), (q, q * g.uniform(.35, .6), q * g.uniform(.6, 1)), "soil_plain", mix("#54402f", "#7d6248", g.random()), None, 9, 6, .5)
    for i in range(5):
        a, r, y = g.uniform(0, TAU), spread * g.random(), g.uniform(0, TAU)
        p, d = v3(r * math.cos(a), .015, r * math.sin(a)), v3(math.cos(y), 0, math.sin(y)) * g.uniform(.06, .16)
        m.tube([p - d, p + UP * .02, p + d], [.007, .004], "soil_plain", "#b08a58", None, 3, 4, caps=False)
    return m


def plates(seed, n, spread):
    """Dried earth as overlapping crumb plates: broken edges, a dished face, each tipped its own way."""
    m = Mesh(seed)
    g = m.rng
    for i in range(n):
        a, r = i * 2.39996 + g.uniform(-.3, .3), spread * math.sqrt((i + .5) / n)
        size = g.uniform(.020, .046) if g.random() < .84 else g.uniform(.046, .082)
        k = int(g.integers(6, 9))
        thick, yaw = size * g.uniform(.55, .85), g.uniform(0, TAU)
        tip = v3(g.normal(0, .16), 1, g.normal(0, .16))
        tip = unit(tip)
        sx = unit(np.cross(tip, v3(0, 0, 1))); sz = np.cross(sx, tip)
        at = v3(r * math.cos(a), thick * .20 + g.uniform(-.006, .012), r * math.sin(a))
        c = mix("#66503a", "#80664b", g.random())
        radii = [size * g.uniform(.78, 1.12) * (1 if q % 2 else .92) for q in range(k)]
        def ring(scale, y):
            return [at + (sx * math.cos(yaw - q / k * TAU) + sz * math.sin(yaw - q / k * TAU)) * radii[q] * scale + tip * y for q in range(k)]
        rows = [ring(.86, -thick), ring(1.0, -.25 * thick), ring(.88, .28 * thick), ring(.50, .50 * thick)]
        base = len(m.v)
        cols = [mix(c, "#1c130c", .7), mix(c, "#2a1d12", .30), mix(c, "#c4a37c", .10), mix(c, "#c4a37c", .16)]
        for row, cc in zip(rows, cols):
            m.v += row
            m.c += [np.append(cc * g.uniform(.93, 1.07), 1.0) for _ in row]
        m.v.append(at + tip * thick * .54); m.c.append(np.append(cols[3], 1.0))
        for j in range(3):
            for q in range(k):
                w = (q + 1) % k
                m.f.append((base + j * k + q, base + j * k + w, base + (j + 1) * k + w, base + (j + 1) * k + q))
                m.uv.append([(0, 0)] * 4); m.m.append("soil_plain"); m.s.append(True)
        for q in range(k):
            m.f.append((base + 3 * k + q, base + 3 * k + (q + 1) % k, base + 4 * k))
            m.uv.append([(0, 0)] * 3); m.m.append("soil_plain"); m.s.append(True)
    # Crumbs broken off the plates lie in the gaps.
    for i in range(int(n * .8)):
        a, r, s = g.uniform(0, TAU), spread * math.sqrt(g.random()), g.uniform(.008, .022)
        m.blob((r * math.cos(a), s * .9, r * math.sin(a)), (s, s * .8, s * .9), "soil_plain", mix("#6a523c", "#a58a6a", g.random()), None, 5, 4, .4)
    return m


LEAF_TEX = None


def leaf_vein(u, v):
    """Vein strength from the painted leaf texture, so raised veins and colour agree."""
    global LEAF_TEX
    if LEAF_TEX is None:
        from PIL import Image
        LEAF_TEX = np.asarray(Image.open(os.path.join(os.path.dirname(__file__), "../../../assets/textures/leaf.png")).convert("RGB").resize((256, 256), Image.BOX)) / 255.0
    return LEAF_TEX[min(255, int(v * 255)), min(255, int(u * 255)), 0]


def dry_leaf(seed, L, col, col2, nu=27, nv=46):
    """Fallen leaf: raised veins, a torn and curling edge, holes where something fed."""
    m = Mesh(seed)
    g = m.rng
    holes = [(g.uniform(.15, .85), g.uniform(.15, .85), g.uniform(.022, .05)) for _ in range(5)]
    bites = [(g.choice((0, 1)), g.uniform(.2, .85), g.uniform(.06, .13)) for _ in range(4)]

    def width(v, side):
        lobe = .72 + .28 * abs(math.sin(v * math.pi * 3.5)) ** .6
        ragged = 1 + .06 * fbm(v3(v * 9, side * 5, seed), 1, 3) + .05 * fbm(v3(v * 34, side * 5, seed), 1, 1)
        bite = sum(b[2] * 2.4 * math.exp(-((v - b[1]) / b[2]) ** 4) for b in bites if b[0] == side)
        return L * .3 * math.sin(math.pi * min(1, v * .95 + .03)) ** .7 * lobe * ragged * (1 - min(.6, bite))

    def pt(u, v):
        k = (u - .5) * 2
        x = k * width(v, int(k > 0))
        edge = abs(k) ** 5
        y = .10 + abs(x) * .28 + .35 * L * (v - .5) ** 2 + .05 * math.sin(v * 7 + x * 3) + .02 * L * fbm(v3(x * 1.4, v * L * 2.2, seed), 1, 2)
        y += .016 * L * leaf_vein(.5 + (.05 + u * .9) * .5, v * .98) + edge * L * (.03 + .05 * fbm(v3(v * 5, k, seed + 4), 1, 2))
        return v3(x * (1 - .10 * edge), y, (v - .5) * L)

    def near_hole(u, v):
        return min(math.hypot((u - h[0]) * .62, v - h[1]) - h[2] * (1 + .35 * math.sin(math.atan2(v - h[1], u - h[0]) * 3 + h[2] * 90)) for h in holes)

    def tone(u, v):
        n = fbm(v3(u * 3, v * 5, seed), 1.5, 3)
        c = mix(col, col2, min(1, max(0, .45 + 1.1 * n)))
        c = mix(c, "#3e2416", min(.45, max(0, .8 * fbm(v3(u * 5, v * 8, seed + 7), 1, 2) - .16)))  # blotches
        c = mix(c, "#e0b272", .35 * leaf_vein(.5 + (.05 + u * .9) * .5, v * .98))
        rim = max(0, 1 - near_hole(u, v) / .03) + abs((u - .5) * 2) ** 12
        return np.append(mix(c, "#35200f", min(.8, rim * .5)), .5)
    m.sheet(pt, nu, nv, "plant", tone, lambda u, v: (.5 + (.05 + u * .9) * .5, v * .98))
    keep = [i for i, uv in enumerate(m.uv) if near_hole((np.mean([q[0] for q in uv]) - .525) / .45, np.mean([q[1] for q in uv]) / .98) > 0]
    m.f, m.uv, m.m, m.s = ([x[i] for i in keep] for x in (m.f, m.uv, m.m, m.s))
    k = len(m.uv)
    y0 = pt(.5, 0)[1]
    m.tube([v3(0, y0 + .02, -L * .42), v3(0, y0, -L * .5), v3(.05, y0 * .7, -L * .62), v3(.02, .06, -L * .78)], [.028, .032, .028, .040], "plant", mix(col, "#3e2416", .3), sides=8, segs=10, alpha=.1)
    m.uv[k:] = [[(.985, .02)] * len(u) for u in m.uv[k:]]
    return m


def twig(seed, L, r):
    m = Mesh(seed)
    p = m.twig((-L / 2, r, 0), (L / 2, r * 1.1, 0), r, "#7d5a3a", 11, 14, .10, 2, col2="#54402c")
    m.tube([p[8], p[8] + v3(L * .10, L * .05, L * .13), p[8] + v3(L * .2, r * .2, L * .22)], [r * .6, r * .4, r * .22], "bark", "#7d5a3a", "#54402c", sides=8, segs=6, rough=.2)
    m.bake_ao(.6, .6, 12)
    return m


CAP = [(.40, -.03), (.52, -.05), (.60, -.02), (.63, .06), (.615, .15), (.58, .23), (.52, .31), (.43, .38), (.32, .435), (.20, .475), (.10, .495), (.055, .52), (.045, .72), (.001, .73)]


def acorn_cap(m, y0, s=1.0, col="#7a5a3a", rows=None):
    """Acorn cup: a rounded lip and rows of overlapping scales, smaller toward the stalk."""
    g = np.random.default_rng(int(s * 1000) + 3)
    rows = rows or (11 if s > 1.5 else 6)
    m.lathe([(r * s, y0 + y * s) for r, y in CAP], "bark", mix(col, "#2c1c12", .2), 40 if s > 1.5 else 18, uv=1 / max(s, .5), wave=lambda a, y: .02 * math.sin(a * 5 + 1) + .012 * math.sin(a * 13))
    body = np.array(CAP[2:11]) * s
    along = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(body, axis=0).T))])
    total = along[-1]

    def at(d):
        return np.interp(d, along, body[:, 0]), np.interp(d, along, body[:, 1])
    for i in range(rows):
        d0 = total * (i + .2) / rows  # the tip of each scale hangs over the row below
        d1 = min(total, d0 + total / rows * 2.0)
        n = max(5, int(TAU * at(d0)[0] / (total / rows * 1.15)))
        for k in range(n):
            a = (k + .5 * (i % 2) + g.uniform(-.13, .13)) / n * TAU
            half = TAU / n * .60 * g.uniform(.85, 1.12)
            lift, tone, short = s * .022 * g.uniform(.6, 1.7), g.uniform(-.25, .3), g.uniform(0, .25)

            def pt(u, v):
                dd = d1 + (d0 - d1) * v * (1 - short * .5)
                r, y = at(dd)
                w = half * (1 - .85 * v ** 3.5) * (u - .5) * 2
                out = lift * v ** 1.5 + s * .010 * (1 - (2 * u - 1) ** 2)
                return v3(math.cos(a + w) * (r + out), y0 + y + out * .6, math.sin(a + w) * (r + out))
            m.sheet(pt, 5 if s > 1.5 else 3, 5 if s > 1.5 else 3, "bark", lambda u, v: np.append(mix(mix(col, "#e0b880", max(0, .18 + tone + .5 * v)), "#4a3222", .45 * (1 - v) + .6 * max(0, -tone)), 1.0),
                    lambda u, v: (k * .37 + u * .12 * s, i * .23 + v * .16 * s))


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
    export("rocks", {"grit_a": stone(5, .62, 10, 6), "grit_b": stone(6, .75, 10, 6), "grit_c": stone(7, .5, 10, 6), "plates_a": plates(61, 250, .48), "plates_b": plates(62, 250, .48), "crumbs_a": crumbs(31, 26, .50), "crumbs_b": crumbs(32, 20, .36), "crumbs_c": crumbs(33, 30, .7), "stone_a": stone(1, .62), "stone_b": stone(2, .45), "stone_c": stone(3, .75), "stone_d": stone(4, .55),
                     "leaf_dry_a": dry_leaf(5, 2.4, "#a8662f", "#d6a052"), "leaf_dry_b": dry_leaf(6, 1.7, "#97502b", "#cf7f45"),
                     "twig_a": twig(7, 2.6, .10), "twig_b": twig(8, 1.7, .07), "acorn": acorn(9), "husk": husk(10)})
