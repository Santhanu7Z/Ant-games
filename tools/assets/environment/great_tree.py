"""The leafcutters' home: a spreading oak at the edge of the yard, lived in from the first fork up.
Origin at the foot of the trunk; +Z faces the Clover Commons. True centimetres.
Run: /opt/anttools/venv/bin/python tools/assets/environment/great_tree.py"""
import sys, os, json
sys.path.insert(0, os.path.dirname(__file__))
from craft import *

SUN = unit(v3(.05, .45, .94))   # the sun in the tree's own frame, set by great_tree.gd's yaw
FORK = 158.0
G = np.random.default_rng(77)
sprigs = []                     # twig tips that carry leaves: position, direction, size


def bark_relief(a, y, r, seed=0.0):
    """Oak bark: long plates split by wandering furrows, broken across by short cracks."""
    q = v3(math.cos(a) * r, y * .24, math.sin(a) * r)
    warp = 2.6 * fbm(q * .16, 1, 2, seed + 3)
    f = abs(fbm(v3(q[0] + warp, q[1], q[2] - warp) * .27, 1, 2, seed + 11))
    furrow = min(1, f / .13) ** .7
    cross = min(1, abs(fbm(v3(q[0] * .22, y * .20, q[2] * .22), 1, 2, seed + 29)) / .05) ** .6
    return furrow, .75 + .25 * cross


def limb(m, pts, radii, sides, segs, seed, deep=1.6, flat_top=0.0, root=None):
    """Sculpted wood along a curve. flat_top presses the upper side level: somewhere to stand."""
    path = curve([np.asarray(p, float) for p in pts], segs)
    rr = np.interp(np.linspace(0, 1, segs), np.linspace(0, 1, len(radii)), radii)
    pos, uvs, cols = [], [], []
    side, dist = None, 0
    for i in range(segs):
        t = unit(path[min(i + 1, segs - 1)] - path[max(i - 1, 0)])
        side = unit(np.cross(t, UP if abs(t[1]) < .9 else v3(1, 0, 0))) if side is None else unit(side - t * side.dot(t))
        up = np.cross(side, t)
        if i:
            dist += np.linalg.norm(path[i] - path[i - 1])
        ring, rc = [], []
        for k in range(sides):
            a = -k / sides * TAU
            r = rr[i] * (1 + .13 * fbm(v3(math.cos(a), math.sin(a), dist * .5 / rr[0]), 1, 2, seed))
            if root:
                r = root(a, path[i][1], r)
            furrow, cross = bark_relief(a, dist + seed * 9, rr[i], seed)
            depth = min(deep, rr[i] * .12)
            r -= depth * (1 - furrow * cross)
            d = side * math.cos(a) + up * math.sin(a)
            p = path[i] + d * r
            if flat_top:
                ease = flat_top * math.sin(math.pi * min(1, max(0, (i / segs - .08) / .80))) ** .4 if .08 < i / segs < .88 else 0
                lid = path[i][1] + rr[i] * .40
                if p[1] > lid:
                    p[1] += (lid + (p[1] - lid) * .10 - p[1]) * ease
            ring.append(p)
            tone = mix(mix("#3a2a24", "#84664e", furrow * cross), "#b39a76", max(0, fbm(p * .05, 1, 2, 5)) * 1.1 * furrow)
            rc.append(np.append(tone, 1.0))
        pos.append(ring); cols.append(rc)
        uvs.append([(k / sides, dist * .1) for k in range(sides + 1)])
    m.grid(pos, uvs, cols, "bark", wrap=True)
    m.fan(pos[-1], path[-1] + t * rr[-1] * .5, rgb("#6a5240"), "bark", .1)
    return path, rr


def branch(m, start, d, length, r, level, seed):
    """One limb that lifts, wanders and splits until it is thin enough to carry leaves."""
    pts, p, h = [start], np.asarray(start, float), unit(d)
    n = 5
    for i in range(n):
        h = unit(h + G.normal(size=3) * .24 + UP * (.10 if level else .16) - v3(0, max(0, p[1] - 430) * .004, 0))
        p = p + h * length / n
        pts.append(p)
    sides, segs = ((56, 70), (24, 32), (10, 14), (6, 7))[level]
    path, _ = limb(m, pts, [r * 1.18, r, r * .86, r * .70, r * .52, r * .34], sides, segs, seed)
    grow(m, path, r, length, level, seed)
    return path


def grow(m, path, r, length, level, seed, first=.32):
    n = len(path)
    if level == 3:
        for k in (.45, .7, 1.0):
            i = min(n - 1, int(k * (n - 1)))
            sprigs.append((path[i], unit(path[i] - path[max(0, i - 2)] + G.normal(size=3) * 7), G.uniform(.8, 1.15)))
        return
    kids = (5, 5, 5)[level]
    for j in range(kids):
        t = first + (1 - first) * (j + G.uniform(.1, .6)) / kids
        i = min(n - 2, int(t * (n - 1)))
        ahead = unit(path[min(i + 2, n - 1)] - path[max(i - 2, 0)])
        out = unit(np.cross(ahead, G.normal(size=3)) + v3(0, .25, 0))
        branch(m, path[i], ahead * .55 + out * .85, length * G.uniform(.40, .58), r * (.56 - .22 * t), level + 1, seed * 3 + j + 1)
    branch(m, path[-2], unit(path[-1] - path[-3]), length * .42, r * .36, level + 1, seed * 3 + 9)


def trunk(m):
    angles = [(.25, 1.0), (1.35, .75), (2.35, .95), (3.3, .8), (4.2, 1.0), (5.3, .7), (5.95, .55)]

    def flare(a, y, r):
        # Buttress roots stand out of the foot of the trunk and run into the soil.
        k = max(0, 1 - max(0, y) / 74) ** 2.6
        out = sum(w * max(0, math.cos(a - c)) ** 26 for c, w in angles)
        swell = 5.5 * math.exp(-((y - 118) / 15) ** 2) * max(0, math.cos(a - ANG_HALL)) ** 3
        return r + k * (9 + 18 * out) + swell
    return limb(m, [v3(0, -7, 0), v3(-3, 40, 2), v3(2, 85, 5), v3(0, 125, 4), v3(1, FORK, 3), v3(-6, FORK + 42, -10)], [36, 33, 30.5, 30, 31, 20], 330, 300, 3, 2.3, root=flare)


ANG_HALL = -math.pi / 2


def pod(m, at, h, r, seed, hang):
    """A home: stitched from cut leaves over a wicker frame, three floors of lit windows, hung from the limb above."""
    g = np.random.default_rng(seed)
    at = np.asarray(at, float)
    cols = [("#5f7d2e", "#a9b84e"), ("#8a5a26", "#d09a40"), ("#7a3b2c", "#c2683e"), ("#486b34", "#8aa650")][seed % 4]

    def profile(v):
        return r * (math.sin(math.pi * min(1, .06 + v * .97)) ** .55) * (1.12 - .34 * v)
    # Overlapping leaf scales from the bottom up, like shingles hung the right way for rain.
    for row in range(9):
        v = row / 9
        n = int(8 + profile(v + .05) * 1.5)
        for i in range(n):
            a = (i + .5 * (row % 2)) / n * TAU + g.normal() * .04
            c = mix(*cols, g.random()) * g.uniform(.8, 1.1)
            wide = TAU / n * .72

            def pt(u, w):
                q = a + (u - .5) * 2 * wide * (1 - .55 * w ** 2.2)
                vv = min(1, v + .19 * (1 - w))
                rr = profile(vv) + .35 + .45 * w - .5 * abs(u - .5)
                return at + v3(math.cos(q) * rr, h * vv, -math.sin(q) * rr)
            m.sheet(pt, 5, 5, "leafcloth", lambda u, w: np.append(c * (.72 + .36 * w) * (1.1 if u == .5 else 1), 1), lambda u, w: (.5 + (.12 + u * .76) * .5, w))
    m.lathe([(r * .35, h * .93), (r * .62, h * .98), (r * .30, h * 1.13), (.25, h * 1.22)], "wood", "#6a4a30", 18, at, rough=.12)
    m.lathe([(.4, -.2), (r * .5, h * .02), (r * .74, h * .09), (r * .66, h * .12)], "wood", "#5a3d28", 18, at, rough=.1)
    top = at + UP * h * 1.2
    m.tube([top, (top + hang) * .5 + v3(.3, 0, .2), hang], [.28, .24, .34], "thread", "#c89b48", None, 8, 14)
    for lvl, n in ((.30, 5), (.50, 5), (.68, 4)):
        for i in range(n):
            a = (i + lvl * 3) / n * TAU
            d = v3(math.cos(a), 0, -math.sin(a))
            rr = profile(lvl) + .8
            light(m, at + d * rr + UP * h * lvl, d, .62)
    a = -math.pi / 2 + g.normal() * .3   # door and gallery face the Commons
    for i in range(22):
        q = a + (i / 21 - .5) * 3.4
        d = v3(math.cos(q), 0, -math.sin(q))
        p = at + UP * h * .16 + d * (profile(.16) + .5)
        m.plank(p, p + d * 2.4, .72, .22, col="#8c6a44", segs=3)
        if i % 3 == 0:
            m.tube([p + d * 2.2, p + d * 2.2 + UP * 1.7], [.10, .08], "bark", "#7a5a40", None, 6, 3)


def light(m, p, d, s):
    """A round-headed window: glowing pane behind a twig frame."""
    d = unit(d); x = unit(np.cross(UP, d)); y = np.cross(d, x)
    ring = [p + x * math.cos(q) * s + y * (math.sin(q) * s * 1.25) for q in np.linspace(0, TAU, 19)[:-1]]
    m.fan([q + d * .10 for q in ring], p + d * .10, rgb("#ffc56a"), "glow", .2)
    m.tube([q + d * .16 for q in ring] + [ring[0] + d * .16], .13, "bark", "#5f4330", None, 6, 24, caps=False)
    m.tube([p - y * s * 1.2 + d * .2, p + y * s * 1.2 + d * .2], .08, "bark", "#5f4330", None, 5, 3, caps=False)


def hall(m):
    """The old knothole: the colony's great door, arched with a rolled lip of healed bark."""
    c = v3(1, 118, 37.5)
    W, H = 9.5, 13.5
    lip = []
    for i in range(41):
        q = -.62 + i / 40 * (math.pi + 1.24)
        lip.append(c + v3(math.cos(q) * W, math.sin(q) * H * (1 if math.sin(q) > 0 else .6), -abs(math.cos(q)) * 2.0))
    limb(m, lip[::4], [3.6, 2.9, 2.6, 2.5, 2.6, 2.9, 3.6], 34, 120, 14, .5)
    dark = [c + v3(math.cos(q) * W * 1.04, math.sin(q) * H * (1.02 if math.sin(q) > 0 else .62), -1.4) for q in np.linspace(0, TAU, 49)[:-1]]
    m.fan(dark, c + v3(0, 2, -1.8), rgb("#ff9f45"), "ember", .1)
    for x in (-5.4, 0, 5.4):       # tall lit windows and a door inside the arch
        light(m, c + v3(x, 2.2 + 2.4 * (x == 0), -.9), v3(0, 0, 1), 1.9 if x else 2.7)
    # A deck on knee braces, wide enough for a court.
    for i in range(34):
        x = -17 + i * 1.03
        reach = 13.5 * math.sqrt(max(.05, 1 - (x / 19) ** 2))
        m.plank(c + v3(x, -8.6 + G.normal() * .08, -5), c + v3(x, -8.6, reach), 1.0, .5, col="#9a744a", segs=5)
    for x in (-13, -5, 5, 13):
        m.tube([c + v3(x * .7, -21, -4), c + v3(x, -14, 3), c + v3(x, -9, 9)], [1.3, 1.0, .9], "bark", "#7a5a44", "#46322a", 12, 12, rough=.2)
        lantern(m, c + v3(x * 1.05, -3.4, 10.5 - abs(x) * .22), 2.0)
    rail = [c + v3(-17.5 + i * 2.5, 0, 0) + v3(0, -8.6, 13.2 * math.sqrt(max(.03, 1 - ((-17.5 + i * 2.5) / 19) ** 2))) for i in range(15)]
    for q in rail:
        m.tube([q, q + UP * 3.0], [.26, .20], "bark", "#7a5a44", None, 7, 3)
    for h in (1.5, 2.7):
        m.tube([q + UP * h for q in rail], .16, "thread", "#d0a24a", None, 6, 40)


def stair(m):
    """The climb: pegged treads winding once and a half round the trunk, with landings on bracket fungus."""
    n = 150
    rope = []
    for i in range(n):
        t = i / (n - 1)
        y = 3 + t * (FORK - 4)
        a = -math.pi / 2 + 1.0 + t * TAU * 1.42
        base = 33 + 9 * max(0, 1 - y / 74) ** 2.6 + (4 if y < 60 else 0)
        wide = 5.2
        d = v3(math.cos(a), 0, -math.sin(a))
        m.plank(v3(0, y, 4 * min(1, y / 80)) + d * (base - 4), v3(0, y + .25, 4 * min(1, y / 80)) + d * (base + wide), 1.7, .42, col="#94704a" if i % 5 else "#7a5a3c", up=UP, segs=3)
        tip = v3(0, y, 4 * min(1, y / 80)) + d * (base + wide - .3)
        if i % 3 == 0:
            m.tube([tip - UP * .3, tip + UP * 2.6], [.17, .13], "bark", "#6e5038", None, 6, 3)
            rope.append(tip + UP * 2.4)
        if i % 12 == 6:
            m.tube([tip + UP * 2.4, tip + UP * 4.6 + d * .4], [.13, .10], "bark", "#6e5038", None, 6, 3)
            lantern(m, tip + UP * 3.5 + d * .8, 1.5)
        if i % 30 == 20:   # shelf fungus landing
            for s in range(3):
                e = d * (1 - .2 * s)
                m.blob(v3(0, y - 1.2 - s * 2.4, 4) + d * (base + 1.5 - s), (9.5 - 2 * s, 1.0, 9.5 - 2 * s), "wood", "#d2a86c", "#8a5630", 30, 8, .12)
    m.tube(rope, .13, "thread", "#d0a24a", None, 6, len(rope) * 3)


def leaf(m, o, d, up, L, c0, c1, g):
    """An oak leaf: rounded lobes, folded on the midrib, tip curling under."""
    side = unit(np.cross(d, up)); up = unit(np.cross(side, d))
    curl = g.uniform(.12, .45)

    def pt(u, v):
        lobes = 1 + .30 * math.sin(v * 21.5 - 1.1)
        half = L * .30 * math.sin(math.pi * min(1, .05 + v * .97)) ** .6 * (.55 + .62 * v) * lobes
        x = (u - .5) * 2 * half
        return o + d * L * v * (1 - .1 * v * curl) + side * x + up * (abs(x) * .35 - curl * L * v * v * .5)
    m.sheet(pt, 5, 15, "plant", lambda u, v: np.append(mix(c0, c1, v) * (1.12 if u == .5 else 1), .85), lambda u, v: (.5 + (.12 + u * .76) * .5, v * .98 + .01))


def sprig(seed):
    m = Mesh(seed)
    g = m.rng
    tip = v3(3, 5, 17)
    path = curve([v3(0, 0, -2), v3(1, 2, 7), tip], 24)
    m.tube(path[::6], [.42, .28, .15], "plant", "#6a5236", None, 6, 9, caps=False, alpha=.1)
    m.uv = [[(0.985, 0.02)] * len(u) for u in m.uv]
    for i in range(11):
        p = path[5 + int(i * 1.8) if i < 10 else 23]
        a = i * 2.4 + g.normal() * .3
        d = unit(v3(math.cos(a), .25 * math.sin(a), .75 if i < 7 else 1.3) + g.normal(size=3) * .15)
        k = g.random()
        leaf(m, p, d, unit(UP + v3(math.cos(a), 0, 0) * .35), g.uniform(7.5, 11.5), mix("#3d6426", "#577f2c", k), mix("#84a83c", "#b3bf4c", k), g)
    return m


def shade_of(points):
    """How much sun gets through the crown to each point: soft occlusion by the leaf clusters."""
    P = np.array([s[0] for s in sprigs])
    out = []
    for p in points:
        v = P - p
        along = v @ SUN
        off = np.linalg.norm(v - np.outer(along, SUN), axis=1)
        out.append(math.exp(-.085 * np.sum((along > 6) * np.exp(-(off / 15) ** 2))))
    return np.array(out)


if __name__ == "__main__":
    wood = Mesh(1)
    path, rr = trunk(wood)
    # The broad branch: level, flat-topped, reaching toward the yard. Room for a fight.
    broad = [v3(2, FORK - 8, 8), v3(8, FORK + 5, 36), v3(16, FORK + 8.5, 74), v3(21, FORK + 9, 112), v3(34, FORK + 12, 146), v3(40, FORK + 25, 176)]
    bp, _ = limb(wood, broad, [21, 17.5, 16, 14.5, 11.5, 6.5], 120, 230, 40, 1.3, flat_top=1.0)
    # Leaves only past the far end: the view down to the yard stays open.
    grow(wood, bp, 9, 95, 1, 40, .86)
    for i, (a, rise, L, r) in enumerate(((2.75, .55, 185, 15), (.15, .62, 175, 14.5), (1.25, .8, 170, 14), (3.75, .75, 170, 14), (-.85, 1.0, 165, 13), (2.0, 1.5, 165, 14.5))):
        branch(wood, v3(math.cos(a) * 9, FORK + 8 + 5 * i, -math.sin(a) * 9), v3(math.cos(a), rise, -math.sin(a)), L, r, 0, 50 + i)
    print("sprigs", len(sprigs))
    homes = Mesh(2)
    hall(homes)
    stair(homes)
    limbs = [p for p in wood.v[330 * 300:]]
    for i, (x, y, z, h, r) in enumerate(((-34, 141, 34, 17, 5.6), (38, 138, 26, 19, 6.2), (-58, 152, 8, 15, 5.2), (10, 141, 66, 14, 4.8), (62, 158, 30, 16, 5.4), (-22, 176, 44, 15, 5.0), (30, 183, 52, 17, 5.6), (-76, 178, 30, 14, 5.0), (31, 145, 118, 12, 4.3))):
        near = min((p for p in limbs if y + h * 1.2 + 1 < p[1] < y + h * 1.2 + 34), key=lambda p: math.hypot(p[0] - x, p[2] - z) * 2 + (p[1] - y - h) * .5)
        pod(homes, (near[0], y, near[2]), h, r, 300 + i, near + UP * .8)
    sh = shade_of(wood.v[::1]) if len(wood.v) < 60000 else np.concatenate([np.repeat(shade_of(wood.v[i:i + 1]), 6) for i in range(0, len(wood.v), 6)])[:len(wood.v)]
    for i, k in enumerate(sh):
        wood.c[i][3] = k
    export("great_tree", {"wood": wood, "homes": homes, "sprig_a": sprig(5), "sprig_b": sprig(8), "sprig_c": sprig(13)})
    lit = shade_of([s[0] for s in sprigs])
    rows = [[round(float(x), 2) for x in (*p, *d, s, k)] for (p, d, s), k in zip(sprigs, lit)]
    json.dump(rows, open(f"{OUT}/great_tree_leaves.json", "w"), separators=(",", ":"))
