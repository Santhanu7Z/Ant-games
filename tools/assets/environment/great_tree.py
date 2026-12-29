"""The leafcutters' home: a spreading oak at the edge of the yard, lived in from the first fork up.
Origin at the foot of the trunk; +Z faces the Clover Commons. True centimetres.
Run: /opt/anttools/venv/bin/python tools/assets/environment/great_tree.py"""
import sys, os, json
sys.path.insert(0, os.path.dirname(__file__))
from craft import *
from settlement import hut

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
            d = side * math.cos(a) + up * math.sin(a)
            if root:
                # The transported ring frame twists along the trunk. Survey the
                # hollow in the same XZ coordinates as the village platforms.
                r = root(a, path[i][1], r, math.atan2(-d[2], d[0]))
            furrow, cross = bark_relief(a, dist + seed * 9, rr[i], seed)
            depth = min(deep, rr[i] * .12)
            r -= depth * (1 - furrow * cross)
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
        for k in (.25, .45, .62, .78, .9, 1.0):
            i = min(n - 1, int(k * (n - 1)))
            sprigs.append((path[i], unit(path[i] - path[max(0, i - 2)] + G.normal(size=3) * 5), G.uniform(.8, 1.15)))
        return
    kids = (6, 5, 5)[level]
    for j in range(kids):
        t = first + (1 - first) * (j + G.uniform(.1, .6)) / kids
        i = min(n - 2, int(t * (n - 1)))
        ahead = unit(path[min(i + 2, n - 1)] - path[max(i - 2, 0)])
        out = unit(np.cross(ahead, G.normal(size=3)) + v3(0, .25, 0))
        branch(m, path[i], ahead * .55 + out * .85, length * G.uniform(.40, .58), r * (.56 - .22 * t), level + 1, seed * 3 + j + 1)
    branch(m, path[-2], unit(path[-1] - path[-3]), length * .42, r * .36, level + 1, seed * 3 + 9)


def trunk(m):
    angles = [(.25, 1.0), (1.35, .75), (2.35, .95), (3.3, .8), (4.2, 1.0), (5.3, .7), (5.95, .55)]

    def flare(a, y, r, bearing):
        # Buttress roots stand out of the foot of the trunk and run into the soil.
        k = max(0, 1 - max(0, y) / 74) ** 2.6
        out = sum(w * max(0, math.cos(a - c)) ** 26 for c, w in angles)
        off = math.atan2(math.sin(bearing - ANG_HALL), math.cos(bearing - ANG_HALL))
        swell = 5.5 * math.exp(-((y - 118) / 17) ** 2) * max(0, math.cos(off)) ** 3
        # The knothole: an old wound healed round its rim, hollow behind.
        e = math.hypot(off * 33 / HOLE[0], (y - HOLE[2]) / HOLE[1]) + .10 * fbm(v3(math.cos(off * 9), y * .2, off * 5), 1, 2, 4)
        hollow = 19 * min(1, max(0, (1.0 - e) / .16)) ** .7
        rim = 2.6 * math.exp(-((e - 1.10) / .13) ** 2)
        return r + k * (9 + 18 * out) + swell + rim - hollow
    return limb(m, [v3(0, -7, 0), v3(-3, 40, 2), v3(2, 85, 5), v3(0, 125, 4), v3(1, FORK, 3), v3(-6, FORK + 42, -10)], [36, 33, 30.5, 30, 31, 20], 380, 340, 3, 2.3, root=flare)


ANG_HALL = -math.pi / 2
HOLE = (10.5, 14.5, 120.0)      # half width, half height, middle


def leaf(m, o, d, up, L, c0, c1, g):
    """An oak leaf: rounded lobes, folded on the midrib, tip curling under."""
    side = unit(np.cross(d, up)); up = unit(np.cross(side, d))
    curl = g.uniform(.12, .5)

    def pt(u, v):
        # A narrow petiole flows into four pairs of uneven rounded lobes.
        phase = 24 * v + (u - .5) * .68 + curl
        half = L * .265 * math.sin(math.pi * (.008 + v * .988)) ** .51 * (.50 + .76 * v)
        half *= .92 - .26 * math.cos(phase) + .09 * math.sin(phase * .5)

        x = (u - .5) * 2 * half
        ridge = abs(x) * (.27 + .09 * math.sin(phase)) + x * (v - .4) * curl
        return o + d * (L * v * (1 - .1 * v * curl) + abs(x) * .16) + side * x + up * (ridge - curl * L * v * v * .5)
    m.sheet(pt, 3, 29, "plant", lambda u, v: np.append(mix(c0, c1, v) * (1.12 if u == .5 else 1), .85), lambda u, v: (.5 + (.12 + u * .76) * .5, v * .98 + .01))


def sprig(seed):
    """A twig's end with fifteen leaves of 6 to 10 cm, loose enough to see sky between them."""
    m = Mesh(seed)
    g = m.rng
    path = curve([v3(0, 0, -2), v3(1, 2, 6), v3(2.5, 4, 14)], 24)
    m.tube([*path[::6], path[-1]], [.30, .20, .10], "plant", "#6a5236", None, 5, 7, caps=False, alpha=.1)
    m.uv = [[(0.985, 0.02)] * len(u) for u in m.uv]
    for i in range(15):
        p = path[3 + int(i * 1.5) if i < 13 else 23]
        a = i * 2.4 + g.normal() * .3
        d = unit(v3(math.cos(a), .35 * math.sin(a), .65 if i < 10 else 1.3) + g.normal(size=3) * .18)
        k = g.random()
        leaf(m, p, d, unit(UP + v3(math.cos(a), 0, 0) * .35), g.uniform(5.8, 9.4), mix("#3d6426", "#577f2c", k), mix("#7ea03a", "#a9b84a", k), g)
    return m


def broad_branch(m):
    """Level and flat-topped, reaching toward the yard: room for a fight, but grown, not milled."""
    F = FORK
    line = [v3(2, F - 8, 8), v3(10, F + 4, 34), v3(9, F + 8.2, 62), v3(17, F + 9.0, 88), v3(32, F + 8.4, 112), v3(35, F + 13, 142), v3(48, F + 27, 172)]
    path, _ = limb(m, line, [21, 17.8, 16.4, 17.0, 14.0, 10.5, 5.5], 200, 420, 40, 2.0, flat_top=1.0)
    # An old knot, a lopped stub and a living shoot to climb or be thrown against.
    knot = v3(3, F + 11, 80)
    limb(m, [knot + v3(6, -7, 0), knot + v3(-2, -1, 1), knot + v3(-8, 4.5, 2), knot + v3(-10, 7.5, 2.5)], [7.5, 5.4, 4.0, 3.2], 70, 60, 91, 1.0)
    shoot = v3(33, F + 13, 100)
    branch(m, shoot, v3(.75, .75, .15), 46, 3.4, 2, 97)
    # Leaves only past the far end: the view down to the yard stays open.
    grow(m, path, 9, 95, 1, 40, .86)
    # Plates of bark lifting at their edges.
    top = [(p, n) for p, n in surface(m, 12, F + 6, lambda p: 20 < p[2] < 150)]
    for _ in range(420):
        p, n = top[G.integers(len(top))]
        L, W = G.uniform(1.0, 4.2), G.uniform(.5, 1.5)
        t = unit(v3(G.normal() * .3, 0, 1) - n * n.dot(v3(0, 0, 1))); s = np.cross(n, t)
        lift, tone = G.uniform(.1, .5), G.random()

        def pt(u, v):
            q = (u - .5) * 2
            ragged = 1 + .22 * math.sin(v * 17 + tone * 9) + .12 * math.sin(v * 41)
            return p + t * L * (v - .5) + s * q * W * ragged * (.6 + .4 * math.sin(v * 3)) + n * (.05 + lift * abs(q) ** 2.2 * L * .22 + lift * .5 * max(0, v - .7))
        m.sheet(pt, 7, 9, "bark", lambda u, v: np.append(mix(mix("#4a362a", "#8d6e53", tone), "#b69b76", .5 * (abs(u - .5) > .4)), 1), lambda u, v: (u, v))
    return path


def surface(m, every, floor, keep):
    """Points and normals of upward faces above a height."""
    out = []
    for f in m.f[::every]:
        a, b, c = (m.v[f[k]] for k in (0, 1, 2))
        if a[1] > floor and keep(a):
            n = np.cross(b - a, c - a)
            L = np.linalg.norm(n)
            if L > 1e-6 and n[1] / L > .72:
                out.append((a, n / L))
    return out


def trunk_radius(a, y):
    """Where the bark stands at an angle and height, near enough to fasten things to."""
    key = (int((a % TAU) / TAU * 380), int(max(0, min(339, (y + 7) / (FORK + 49) * 340))))
    return RADII.get(key, 32)


RADII = {}


def survey(m):
    for p in m.v[:380 * 340]:
        q = v3(p[0], 0, p[2] - AXIS(p[1]))
        a = math.atan2(-q[2], q[0]) % TAU
        k = (int(a / TAU * 380), int(max(0, min(339, (p[1] + 7) / (FORK + 49) * 340))))
        RADII[k] = max(RADII.get(k, 0), math.hypot(q[0], q[2]))


def AXIS(y):
    return 4.5 * min(1, max(0, y) / 80)


def on_bark(a, y, out=0.0):
    d = v3(math.cos(a), 0, -math.sin(a))
    r = max(trunk_radius(a + k, y + h) for k in (-.03, 0, .03) for h in (-1, 0, 1))
    return v3(0, y, AXIS(y)) + d * (r + out), d


def rail(m, pts, h=1.25, every=2):
    """Twig posts and two flax ropes along the outer edge of a walk."""
    for i, q in enumerate(pts):
        if i % every == 0:
            m.tube([q - UP * .15, q + UP * h * 1.06], [.075, .055], "bark", "#6e5038", None, 5, 2)
    for k in (.55, 1.0):
        m.tube([q + UP * h * k for q in pts], .035, "thread", "#c79a4a", None, 4, max(4, len(pts) * 2), caps=False)


def pane(m, p, d, s):
    """A small round-headed window in a bent-twig frame: amber light, one bar."""
    d = unit(d); x = unit(np.cross(UP, d)); y = np.cross(d, x)
    ring = [p + x * math.cos(q) * s + y * (math.sin(q) * s * 1.3) for q in np.linspace(0, TAU, 13)[:-1]]
    m.fan([q + d * .03 for q in ring], p + d * .03, rgb("#ffa548"), "glow", .2)
    m.tube([q + d * .05 for q in ring] + [ring[0] + d * .05], s * .20, "bark", "#5a4030", None, 5, 14, caps=False)
    m.tube([p - y * s * 1.25 + d * .06, p + y * s * 1.25 + d * .06], s * .09, "bark", "#5a4030", None, 4, 2, caps=False)


def purse(m, at, h, r, seed, hang, face):
    """A hanging house for two or three ants, stitched from cut oak leaves. at is its lowest point."""
    g = np.random.default_rng(seed)
    cols = [("#4d5f2c", "#7f8c44"), ("#5c4a2c", "#8d7446"), ("#48552e", "#748047"), ("#614326", "#94703f")][seed % 4]

    def profile(v):
        return r * (math.sin(math.pi * min(1, .10 + v * .90)) ** .6) * (1.10 - .30 * v)
    for row in range(6):
        v = row / 6
        n = 7 if row else 5
        for i in range(n):
            a = (i + .5 * (row % 2)) / n * TAU + g.normal() * .08
            c = mix(*cols, g.random()) * g.uniform(.8, 1.08)

            def pt(u, w):
                q = a + (u - .5) * 2 * TAU / n * .74 * (1 - .75 * w ** 2.4)
                vv = min(1, max(0, v + .26 * (1 - w)))
                rr = profile(vv) + .05 + .10 * w - .12 * abs(u - .5)
                return at + v3(math.cos(q) * rr, h * vv, -math.sin(q) * rr)
            m.sheet(pt, 5, 5, "leafcloth", lambda u, w: np.append(c * (.70 + .36 * w) * (1.12 if u == .5 else 1), 1), lambda u, w: (.5 + (.12 + u * .76) * .5, w))
            seam = [pt(.03, w) + unit(pt(.03, w) - at - UP * h * .5) * .03 for w in np.linspace(.1, .9, 6)]
            m.tube(seam, .022, "thread", "#a8874e", None, 4, 6, caps=False)
    top = at + UP * h
    m.tube([top - UP * .1, top + UP * .25, (top + hang) * .5, hang], [.32, .26, .22, .30], "thread", "#a3834c", None, 5, 12)
    for a, y in ((face, .42), (face + 1.0, .56), (face - 1.1, .50), (face + 2.6, .48)):
        d = v3(math.cos(a), 0, -math.sin(a))
        pane(m, at + d * (profile(y) + .10) + UP * h * y, d, .20)
    d = v3(math.cos(face), 0, -math.sin(face))
    porch = at + UP * h * .16
    for i in range(7):
        m.plank(porch + d * (profile(.2) * .5) + np.cross(UP, d) * (i - 3) * .30, porch + d * (r + 1.0) + np.cross(UP, d) * (i - 3) * .30, .28, .08, col="#7d6242", segs=2)
    lantern(m, porch + d * (r + .7) + np.cross(UP, d) * 1.0 + UP * .9, .8)
    return porch + d * (r + .9)


def rope_walk(m, a, b, sag=2.2):
    """Slats on two ropes with hand lines, one ant wide."""
    L = np.linalg.norm(b - a)
    n = max(4, int(L / .62))
    pts = [a + (b - a) * t - UP * sag * 4 * t * (1 - t) for t in np.linspace(0, 1, n)]
    s = unit(np.cross(b - a, UP))
    for p in pts:
        m.plank(p - s * .62, p + s * .62, .38, .07, col="#8a6a46" if G.random() < .7 else "#6d5238", segs=2)
    # Paired woven runners carry the slats across the longer gaps.
    for k in (-1, 1):
        m.tube([p + s * k * .36 - UP * .22 for p in pts], .24, "bark", "#704328", "#956744", 8, n)
        for h, t in ((0, .085), (1.2, .065)):
            m.tube([p + s * k * .6 + UP * h for p in pts], t, "thread", "#b8924c", None, 4, n, caps=False)
        for p in pts[::4]:
            m.tube([p + s * k * .6, p + s * k * .6 + UP * 1.2], .025, "thread", "#b8924c", None, 4, 2, caps=False)


def landing(m, angle, height, length):
    """Braced loading pier with woven leaf sails above the hoist."""
    root, out = on_bark(angle, height)
    side = np.cross(UP, out)
    tip = root + out * length
    for sign in (-1, 1):
        foot = root - out * 6 + side * sign * 3.2
        end = tip + side * sign * 3.2
        m.twig(foot - UP, end - UP, .68, BARK, 10, 18, .025, 1, col2=BARK2)
        m.twig(foot - UP * 15, end - UP * 1.4, .58, BARK, 10, 18, .024, 1, col2=BARK2)
        m.wrap(end - UP, out, .72, 5, .095)
        m.tube([foot + UP * 24, root + out * length * .44 + UP * 10 + side * sign * 3.2, end], .37, "thread", YELLOW, YELLOW2, 7, 18)
    n = int((length + 4) / .55)
    for j in range(n):
        p = root + out * (-4 + .55 * (j + .5))
        width = 4.9 + .25 * math.sin(j * 1.3)
        m.plank(p - side * width, p + side * width, .53, .52, col="#a76b3e", segs=6)
    rail(m, [tip + side * x for x in np.linspace(-4.6, 4.6, 14)])
    # Double rails, pegged through the deck. A line of lanterns marks each berth.
    for sign in (-1, 1):
        rim = root + side * sign * 4.45
        m.twig(rim - out * 3, rim + out * length, .39, BARK, 9, 24, .008, 0)
        rail(m, [rim + out * x for x in np.linspace(-2, length, 38)])
        for d in (length - 3, length - 9, length - 15):
            lantern(m, rim + out * d - UP * .9, 1.5)
    # A woven cargo basket suspended beneath the outboard crosspiece.
    basket = tip - UP * 12
    for sign in (-1, 1):
        m.tube([tip + side * sign * 3.2, basket + out * sign * 2.7], .21, "thread", YELLOW, YELLOW2)
    for j in range(7):
        r = 2.85 - .045 * j * j
        m.tube([basket - UP * j * .52 + r * v3(math.sin(a), 0, math.cos(a))
                for a in np.linspace(0, TAU, 22)], .30, "thread", YELLOW, YELLOW2, 7, 23)
    posts = []
    # A broad storm sail over the upper pier and a smaller, lower one
    # over the basket winch. The mast shoulders carry the full canopy.
    upper = height > 90
    beam = 9.8 if upper else 7.5
    for i, dist in enumerate((length - (30 if upper else 24), length - 1)):
        centre = root + out * dist
        high = centre + UP * ((22.0 if upper else 15.0) if i == 0 else 6.4)
        m.twig(centre - UP * 2, high + UP, .40, BARK, 9, 12, .02, 1, col2=BARK2)
        m.twig(high - side * beam, high + side * beam, .38, BARK, 9, 10, .025, 1, col2=BARK2)
        m.wrap(high, UP, .48, 5, .085)
        for sign in (-1, 1):
            lantern(m, high + side * sign * (beam - 1) - UP * .8, 1.65)
        posts.append(high)
    for i in range(4):
        a, b = beam * (i * .5 - 1), beam * (i * .5 - .47)
        leaf_panel(m, posts[1] + side*a, posts[1] + side*b, posts[0] + side*b,
                   posts[0] + side*a, "#c56522" if i % 2 else "#9c9624", "#ffcf58", sag=1.8 + .3 * (i % 2), seed=i)


def town(m, wood):
    """Everything the ants built, at ant size: treads 0.4 high, rails at 1.25, windows half a centimetre."""
    survey(wood)
    huts = []          # x, y, z, yaw, which: placed by the game from the settlement's own houses
    crowd = np.array([p for p in wood.v[380 * 340:]])
    # The climb winds once and a half round the trunk, passing under the knothole.
    n, outer, climb = 430, [], []
    even = stair_line(n)
    for i in range(n):
        t = i / (n - 1)
        y = 2 + t * (FORK - 3)
        a = ANG_HALL + .8 + t * TAU * 1.42
        p, d = on_bark(a, y, -.6)
        e = v3(0, y, AXIS(y)) + d * (even[i] + 2.3)
        m.plank(p - d * 1.0, e, .95, .16, col="#8f6d48" if i % 7 else "#74563a", segs=2, mat="tread")
        if i % 6 == 0:
            m.tube([p - UP * 1.9, e - UP * .2 - d * .4], [.16, .12], "bark", "#654a36", None, 5, 3)
        outer.append(e - d * .1)
        climb.append((p, e))
        if i % 26 == 13:
            m.tube([e, e + UP * 1.9, e + UP * 2.2 + d * .35], [.07, .05, .04], "bark", "#654a36", None, 5, 5)
            lantern(m, e + UP * 1.75 + d * .4, .95)
    rail(m, outer, every=5)
    # Shelf fungus up the trunk, each one a street with a few houses.
    for k in range(15):
        t = (k + .7) / 15.5
        y = 10 + t * (FORK - 24)
        a = ANG_HALL + (-1.35 + 2.7 * ((k * .618) % 1))
        if abs(math.atan2(math.sin(a - ANG_HALL), math.cos(a - ANG_HALL))) < .48 and abs(y - HOLE[2]) < 21:
            a += .75 if k % 2 else -.75
        turn_ = (y - 2) / (FORK - 3)
        stair_y = [2 + (FORK - 3) * ((a - ANG_HALL - .8 + TAU * q) / (TAU * 1.42)) for q in (-1, 0, 1, 2)]
        if min(abs(y - s) for s in stair_y) < 4.5:
            y += 6
        R = G.uniform(5.0, 8.0)
        c, d = on_bark(a, y, R * .35)
        side = np.cross(UP, d)
        for s in range(1 + k % 3):
            rr = R * (1 - .17 * s)
            prof = [(.01, -.9), (rr * .55, -.75), (rr * .92, -.30), (rr, .12), (rr * .93, .34), (rr * .5, .30), (.01, .30)]
            m.lathe([(q, h) for q, h in prof], "cap", "#b98a58", 40, c - UP * (s * .92) - d * s * 1.35 + side * (s * math.sin(k)), col_fn=lambda q, h, r0, z: mix(mix("#7d5030", "#9f754e", min(1, r0 / rr * 1.1)), "#d7ba87", max(0, r0 / rr - .82) * 4),
                    wave=lambda q, h: .07 * math.sin(q * 3 + k) + .04 * math.sin(q * 7 + k * 2))
        edge = [c + UP * .32 + (d * math.cos(q) + side * math.sin(q)) * (R * .93) for q in np.linspace(-1.75, 1.75, 22)]
        rail(m, edge, every=3)
        many = 3 if R > 6.6 else 2
        for i in range(many):
            q = (i - (many - 1) / 2) * (2.0 / many + .55)
            p = c + UP * .28 + (d * math.cos(q) + side * math.sin(q)) * R * .50
            look = d * math.cos(q * .6) + side * math.sin(q * .6)
            huts.append([*p, math.atan2(look[0], look[2]), k + i])
    # Rows of little windows where the wood itself has been hollowed out.
    for k in range(120):
        a = ANG_HALL + G.normal() * .62
        y = 118 + G.normal() * 24
        off = abs(math.atan2(math.sin(a - ANG_HALL), math.cos(a - ANG_HALL)))
        if y > FORK - 6 or y < 40 or math.hypot(off * 33 / HOLE[0], (y - HOLE[2]) / HOLE[1]) < 1.35:
            continue
        p, d = on_bark(a, y, .12)
        pane(m, p, d, G.uniform(.26, .44))
        if k % 3 == 0:
            m.plank(p - UP * .75 - np.cross(UP, d) * .8, p - UP * .75 + np.cross(UP, d) * .8, .8, .10, col="#7d6242", up=UP, segs=2)
    knothole(m, huts)
    # Hanging streets: twos and threes under the limbs, tied together with rope walks.
    last = None
    for i, (x, y, z, k) in enumerate(((-30, 146, 34, 3), (-46, 150, 24, 2), (-58, 158, 8, 3), (30, 143, 36, 3), (47, 148, 28, 2), (60, 156, 14, 3), (-8, 148, 52, 2), (12, 146, 74, 3), (20, 148, 100, 2), (-74, 172, 0, 2), (76, 170, 6, 3))):
        ends = []
        for j in range(k):
            at = v3(x + (j - (k - 1) / 2) * 4.6 + G.normal() * .3, y + G.uniform(-1.4, 1.4), z + G.normal() * 1.4)
            near = crowd[np.argmin(np.hypot(crowd[:, 0] - at[0], crowd[:, 2] - at[2]) * 3 + np.abs(crowd[:, 1] - at[1] - 11) + 99 * (crowd[:, 1] < at[1] + 6))]
            ends.append(purse(m, at, G.uniform(3.8, 5.0), G.uniform(1.4, 1.9), 300 + i * 5 + j, near.copy(), -math.pi / 2 + G.normal() * .5))
        for a, b in zip(ends, ends[1:]):
            rope_walk(m, a, b, .5)
        if last is not None and np.linalg.norm(last - ends[0]) < 34:
            rope_walk(m, last, ends[0], 2.0)
        last = ends[-1]
        if i in (0, 3, 6):
            p, _ = on_bark(math.atan2(-(z - 4), x), y - 2, 1.5)
            rope_walk(m, p, ends[0], 1.6)
    # Moss grows in cushions on the broad branch, thick along its sides and worn thin down the middle.
    moss = []
    for p, nrm in surface(wood, 5, FORK + 5, lambda p: 26 < p[2] < 150 and -14 < p[0] < 52 and p[1] < FORK + 22):
        if G.random() < .085 * (.35 + max(0, fbm(p * .10, 1, 2, 31)) * 5):
            moss.append([round(float(q), 2) for q in (*p, *nrm, G.uniform(.8, 1.9))])
    landing(m, -2.67, 99, 43)
    landing(m, -.58, 74, 32)
    foot = stair_foot(m)
    climb = foot + climb + lookout(m, n, even)
    print("huts", len(huts), "moss", len(moss))
    return {"huts": [[round(float(q), 3) for q in h] for h in huts], "moss": moss,
            # Inner and outer edge of every tread from the ground up: great_tree.gd makes them solid.
            "climb": [[round(float(q), 2) for q in (*p, *e)] for p, e in climb]}


def stair_line(n):
    """How far out the stair runs at each tread: clear of every bulge in the bark, without jumping in and out."""
    r = np.array([np.linalg.norm((on_bark(ANG_HALL + .8 + i / (n - 1) * TAU * 1.42, 2 + i / (n - 1) * (FORK - 3))[0] - v3(0, 0, AXIS(2 + i / (n - 1) * (FORK - 3))))[[0, 2]]) for i in range(n)])
    high = np.array([r[max(0, i - 5):i + 6].max() for i in range(n)])
    return np.array([high[max(0, i - 6):i + 7].mean() for i in range(n)])


def lookout(m, n, even):
    """The stair ends in a level deck over the yard, with a rail, two lanterns and a bench."""
    out, outer = [], []
    y = FORK - 1
    for i in range(1, 19):
        a = ANG_HALL + .8 + (1 + i / (n - 1)) * TAU * 1.42
        p, d = on_bark(a, y, -.6)
        wide = 2.3 + 4.2 * math.sin(min(1, i / 6) * math.pi / 2)
        e = v3(0, y, AXIS(y)) + d * (even[-1] + wide)
        m.plank(p - d, e, .95, .16, col="#8f6d48" if i % 5 else "#74563a", segs=2, mat="tread")
        if i % 4 == 2:
            m.tube([p - UP * 6, e - UP * .2 - d * .8], [.30, .20], "bark", "#654a36", None, 6, 4)
        if i in (7, 16):
            m.tube([e - d * .1, e + UP * 2.2 - d * .1], [.09, .06], "bark", "#654a36", None, 5, 3)
            lantern(m, e + UP * 1.75 + d * .2, .95)
        outer.append(e - d * .1)
        out.append((p, e))
    # The end is railed too.
    end = [p + (e - p) * k for k in np.linspace(1, .15, 8)]
    rail(m, outer + [q - d * .1 for q in end], every=3)
    return out


def stair_foot(m):
    """The last treads, down to the lawn, wider as they go. Its own pass, so nothing above moves."""
    out, outer = [], []
    down = 9
    for i in range(down, 0, -1):
        t = -i / 429
        y = max(-.02, 2 + t * (FORK - 3) * (2.2 / (down * .3613)) )
        a = ANG_HALL + .8 + t * TAU * 1.42
        p, d = on_bark(a, y, -.6)
        e = p + d * (2.9 + .16 * i)
        m.plank(p - d * 1.0, e, .95, .16, col="#8f6d48" if i % 4 else "#74563a", segs=2, mat="tread")
        if i % 3 == 0 and y > .5:
            m.tube([e - d * .4 - UP * (y + .3), e - UP * .1 - d * .4], [.16, .12], "bark", "#654a36", None, 5, 3)
        outer.append(e - d * .1)
        out.append((p, e))
    rail(m, outer, every=4)
    lantern(m, outer[0] + UP * 1.75, .95)
    m.tube([outer[0] - UP * .2, outer[0] + UP * 2.2], [.09, .06], "bark", "#654a36", None, 5, 3)
    return out


def knothole(m, huts):
    """A small town in the old wound: four crescent streets round a warm hollow."""
    c = v3(0, HOLE[2], AXIS(HOLE[2]))
    for tier, (h, wide, deep, front) in enumerate(((-10.0, 7.4, 13, 37.5), (-4.2, 9.2, 8, 31), (1.8, 8.6, 6.5, 28.5), (7.6, 6.4, 5.5, 27))):
        n = int(wide * 2 / .52)
        lip = []
        for i in range(n + 1):
            x = -wide + i * 2 * wide / n
            z = front - (x / wide) ** 2 * (3.0 if tier == 0 else -2.0)
            m.plank(c + v3(x, h, z - deep - 4), c + v3(x, h + G.normal() * .03, z), .50, .16, col="#8f6d48" if G.random() < .8 else "#6d5238", segs=2)
            lip.append(c + v3(x, h + .05, z - .1))
        rail(m, lip, every=4)
        for i in range(0, n + 1, 5):
            m.tube([lip[i] - UP * 3.2 - v3(0, 0, 3.5), lip[i] - UP * .2 - v3(0, 0, .5)], [.20, .14], "bark", "#654a36", None, 6, 4)
        many = (3, 4, 4, 3)[tier]
        for i in range(many):
            x = (i - (many - 1) / 2) * wide * 1.65 / many
            huts.append([*(c + v3(x, h + .08, front - deep * .62 - (1 if tier else 2))), G.normal() * .25 - x * .04, tier + i])
        for i in range(many + 1):
            x = (i - many / 2) * wide * 1.7 / many
            lantern(m, c + v3(x, h + 2.7, front - 1.2 - (x / wide) ** 2 * (3.0 if tier == 0 else -2.0)), .95)
            m.tube([c + v3(x, h, front - 1.3), c + v3(x, h + 3.3, front - 1.2)], [.07, .05], "bark", "#654a36", None, 5, 2)
        if tier:
            foot = c + v3((-1) ** tier * wide * .55, h - 5.9, front - 1.5)
            head_ = c + v3((-1) ** tier * wide * .10, h, front - 1.2)
            rope_walk(m, foot, head_, -.05)
    # Knee braces under the front street, and a few banners cut from leaf.
    for x in (-5.5, -1.8, 1.8, 5.5):
        m.tube([c + v3(x * .8, -17, 30), c + v3(x, -13.5, 35), c + v3(x, -10.3, 36)], [.6, .45, .4], "bark", "#7a5a44", "#46322a", 9, 9, rough=.2)
    for i in range(9):
        x = -7 + i * 1.75
        y = 14.2 - (x / 9) ** 2 * 5
        m.sheet(lambda u, v: c + v3(x + (u - .5) * 1.0 * (1 - v ** 2), y - v * 1.9, 34.5 + .12 * math.sin(v * 4 + i)), 3, 6, "leafcloth", lambda u, v: np.append(rgb(("#5f7038", "#8a6a38", "#7a4a30")[i % 3]), 1), lambda u, v: (.5 + u * .4, v))


def shade_of(points, P):
    """How much sun gets through the crown to each point: soft occlusion by the leaf clusters."""
    out = []
    for p in points:
        v = P - p
        along = v @ SUN
        off = np.linalg.norm(v - np.outer(along, SUN), axis=1)
        out.append(math.exp(-.030 * np.sum((along > 6) * np.exp(-(off / 15) ** 2))))
    return np.array(out)


if __name__ == "__main__":
    wood = Mesh(1)
    path, rr = trunk(wood)
    bp = broad_branch(wood)
    for i, (a, rise, L, r) in enumerate(((2.75, .55, 185, 15), (.15, .62, 175, 14.5), (1.25, .8, 170, 14), (3.75, .75, 170, 14), (-.85, 1.0, 165, 13), (2.0, 1.5, 165, 14.5))):
        branch(wood, v3(math.cos(a) * 9, FORK + 8 + 5 * i, -math.sin(a) * 9), v3(math.cos(a), rise, -math.sin(a)), L, r, 0, 50 + i)
    homes = Mesh(2)
    spots = town(homes, wood)
    # Grow secondary scaffold limbs after the town survey so the tether
    # anchors, houses and the level fighting branch keep their placements.
    for i, (elbow, shoulder, tip, radius) in enumerate((
        ((-42, 205, -23), (-105, 228, -20), (-166, 248, -6), 10.5),
        ((41, 213, -32), (95, 252, -15), (153, 277, 17), 11.5),
        ((-10, 243, -32), (15, 300, -43), (31, 354, -27), 12.0),
    )):
        pts = [v3(0, FORK + 18, -4), v3(*elbow), v3(*shoulder), v3(*tip)]
        path, _ = limb(wood, pts, [radius * 1.25, radius, radius * .71, radius * .31], 42, 58, 217 + i)
        grow(wood, path, radius, 143 + 6 * i, 0, 217 + i, first=.28)
    # A second tier fans toward the Commons. Keep the undersides of the two
    # low arms above the broad walk and leave the lantern piers in view.
    for i, (elbow, shoulder, tip, radius) in enumerate((
        ((-52, 211, 27), (-108, 246, 59), (-154, 277, 81), 10.8),
        ((49, 218, 20), (111, 236, 49), (164, 239, 76), 11.2),
        ((-12, 234, 22), (-41, 294, 45), (-50, 352, 57), 11.7),
        ((39, 225, 10), (74, 273, 44), (114, 324, 32), 9.8),
    )):
        pts = [v3(0, FORK + 26, 1), v3(*elbow), v3(*shoulder), v3(*tip)]
        path, _ = limb(wood, pts, [radius * 1.3, radius, radius * .65, radius * .35], 42, 58, 320 + i)
        grow(wood, path, radius, 121 + i * 4, 0, 320 + i, first=.43)
    print("sprigs", len(sprigs))
    # Reuse the same canopy coordinates for all samples.
    canopy = np.array([s[0] for s in sprigs])
    step = 1 if len(wood.v) < 60000 else 6
    sh = np.repeat(shade_of(wood.v[::step], canopy), step)[:len(wood.v)]
    for i, k in enumerate(sh):
        wood.c[i][3] = k
    export("great_tree", {"wood": wood, "homes": homes, "hut_a": hut(12, 1.25, 2.0, True), "hut_b": hut(17, 1.0, 1.7, False), "sprig_a": sprig(5), "sprig_b": sprig(8), "sprig_c": sprig(13)})
    lit = shade_of(canopy, canopy)
    rows = [[round(float(x), 2) for x in (*p, *d, s, k)] for (p, d, s), k in zip(sprigs, lit)]
    json.dump({"sprigs": rows, **spots}, open(f"{OUT}/great_tree_leaves.json", "w"), separators=(",", ":"))
