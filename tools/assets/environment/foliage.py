"""Clover, grass, moss, flowers, mushrooms, ferns. Run: /opt/anttools/venv/bin/python tools/assets/environment/foliage.py"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from kit import *

STEM, STEM_DARK = "#7fa03c", "#4c6a22"
NEUTRAL = (0.985, 0.02)  # spot in leaf.png with no veins


def flat_uv(*_):
    return NEUTRAL


def stem(m, pts, r0, r1, sides=5, segs=6, col=STEM, col2=STEM_DARK):
    base = len(m.v)
    m.tube(pts, [r0, r1], "plant", col, col2, sides=sides, segs=segs, caps=False, alpha=0.25)
    for i in range(len(m.uv) - (segs - 1) * sides, len(m.uv)):
        m.uv[i] = [NEUTRAL] * 4
    h = max(p[1] for p in m.v[base:]) + 1e-6
    for i in range(base, len(m.v)):
        m.c[i][:3] *= 0.75 + 0.25 * min(1, m.v[i][1] / h)


def leaflet(m, origin, yaw, L, tilt, fold, cols, na=9, nr=4, notch=0.15, droop=0.30, twist=0.0):
    """One clover leaflet: rounded heart, folded on the midrib, drooping at the rim."""
    cy, sy = math.cos(yaw), math.sin(yaw)
    base_c, tip_c = cols

    def ray(u):
        # Points bunch toward the base, where the outline turns fastest; big leaves also get a wavy rim.
        th = math.sin((0.5 - u) * math.pi) * math.radians(85.5) if na > 12 else (0.5 - u) * 2 * math.radians(84)
        r = math.cos(th) ** 0.42 * (1 - notch * math.exp(-(th / 0.20) ** 2))
        if na > 12:
            r *= 1 + (.016 * math.sin(th * 9 + twist * 20) + .011 * math.sin(th * 17 + twist * 37)) * math.cos(th)
        return th, r

    def rib(u, v):
        # Paired secondary veins taper into the curled rim on either side of the fold.
        across = abs(u - .5) * 2
        phase = (v - .31 * across ** 1.3) * 6.0 + twist
        small = math.exp(-((phase - round(phase)) / .095)**2)
        return (.78 * small * (1 - across) + math.exp(-850 * across**2)) * math.sin(math.pi * v)

    def pt(u, v):
        th, r = ray(u)
        r *= L * v
        x, z = r * math.sin(th), r * math.cos(th)
        rr = r / L
        y = abs(x) * fold - droop * L * rr ** 2.4 + 0.05 * L * math.sin(th * 5 + twist * 9) * rr ** 3
        if na > 20:
            y += L * (.021 * rib(u, v) - .058 * v**6 + .029 * math.sin(10 * th + twist) * v**4)
        if na > 53:
            y -= .034 * L * v**15 * rr
        y, z = y * math.cos(tilt) + z * math.sin(tilt), z * math.cos(tilt) - y * math.sin(tilt)
        return origin + v3(x * cy + z * sy, y, -x * sy + z * cy)

    def uv(u, v):
        th, r = ray(u)
        r *= v
        return ((0.5 + r * math.sin(th) * 0.55) * 0.5, 0.02 + r * 0.95)

    def pigment(u, v):
        c = mix(base_c, tip_c, .15 + .85 * v)
        if na > 20:
            c = mix(c * .79, "#dbeb93", .36 * rib(u, v) + .42 * v**34)
        return np.append(c, 1.0)

    if na > 53:
        nr = max(nr, 41)
    elif na > 20:
        na, nr = 53, 33
    m.sheet(pt, na, nr, "plant", pigment, uv)



def clover(seed, h, L, lean=0.25, na=11, nr=5, leaves=3, cols=("#6f9a35", "#a9cb56")):
    m = Mesh(seed)
    g = m.rng
    if 30 < na <= 53:
        na, nr = 53, 16
    top = v3(lean * h * .5, h, g.uniform(-.1, .1) * h)
    spine = [v3(0, -.05, 0), v3(-lean * h * .12, h * .45, g.uniform(-.06, .06) * h), top]
    r0, r1 = .03 * L + .018, .016 * L + .010
    stem(m, spine, r0, r1, *((16, 34) if na > 30 else (10, 14) if na > 10 else (5, 5) if na > 6 else (4, 4) if na > 4 else (3, 3)))
    if na > 30:  # fine hairs that catch the light on the big foreground stems
        g2 = np.random.default_rng(seed + 900)
        path = curve(spine, 34)
        for i in range(150):
            t = g2.integers(2, 33)
            a = g2.uniform(0, TAU)
            d = v3(math.cos(a), g2.uniform(-.1, .5), math.sin(a))
            # Embed the root in the actual tapered, bent stem.
            p = path[t] + d * (.82 * (r0 + (r1 - r0) * t / 33))
            b = len(m.v)
            sd = np.cross(d, UP) * .004
            m.v += [p - sd, p + sd, p + d * g2.uniform(.025, .062)]
            m.c += [np.append(rgb("#b9cf7a"), .75)] * 3
            m.f.append((b, b + 1, b + 2)); m.uv.append([NEUTRAL] * 3); m.m.append("plant"); m.s.append(False)
    y0, age, sag = g.uniform(0, TAU), g.random(), g.uniform(-.15, .35)
    for i in range(leaves):
        k = g.uniform(0, 1)
        c0, c1 = mix(cols[0], "#5d8a34", k), mix(cols[1], "#93ba49", k)
        if age > .82:  # an old head: yellowing, and closing up
            c0, c1 = mix(c0, "#a8963c", .5 + .4 * k), mix(c1, "#c9a04a", .4 + .5 * k)
        young = age < .15
        leaflet(m, top, y0 + i * TAU / leaves + g.uniform(-.24, .24), L * g.uniform(.74, 1.14), sag + g.uniform(-.40, .50) + .6 * young, g.uniform(.18, .62) + .3 * young + .25 * (age > .82),
                (c0, c1), na, nr, droop=g.uniform(.16, .48), twist=k)
    return m


def clover_patch(seed, n, hmin, hmax, L, spread, na=6, nr=3, cols=("#5f8d34", "#97bb4c")):
    m = Mesh(seed)
    for i in range(n):
        a, r = m.rng.uniform(0, TAU), spread * math.sqrt(m.rng.random())
        h = m.rng.uniform(hmin, hmax)
        m.add(clover(seed * 31 + i, h, L * m.rng.uniform(.65, 1.15), m.rng.uniform(.05, .35), na, nr, 4 if m.rng.random() < .06 else 3, cols), (r * math.cos(a), 0, r * math.sin(a)), m.rng.uniform(0, TAU))
    return m


def blade(m, origin, yaw, h, w, bend, col0="#4b6b20", col1="#a6c650", segs=6, twist=0.3, mat="plant", dry=0.0):
    """Arching strap: folded on its midrib, widest at a third, rounded into the tip."""
    cy, sy = math.cos(yaw), math.sin(yaw)
    n = 24
    arc = [(0.0, 0.0)]
    for i in range(n):  # integrate the lean so long blades really droop
        th = .08 + bend * 1.75 * ((i + .5) / n) ** 1.5
        arc.append((arc[-1][0] + h * math.cos(th) / n, arc[-1][1] + h * math.sin(th) / n))

    def pt(u, v):
        v = v ** .9
        wd = w * (.55 + .45 * math.sin(math.pi * min(1, v * 1.5) * .5)) * max(0, 1 - v ** 3.2) ** .62
        i = min(n - 1, int(v * n)); f = v * n - i
        y, z = (arc[i][k] * (1 - f) + arc[i + 1][k] * f for k in (0, 1))
        th = .08 + bend * 1.75 * v ** 1.5
        x = (u - .5) * wd * 2
        lift = (u - .5)**2 * wd * 1.7 + wd*.09*math.sin(v*6+yaw)
        y, z = y + lift * math.sin(th), z - lift * math.cos(th)
        tw = twist * v * (1.6 + .4 * math.sin(yaw)) + .13 * math.sin(v * 7 + yaw)
        x, z = x * math.cos(tw) + lift * math.sin(tw), z + x * math.sin(tw)
        return origin + v3(x * cy + z * sy, y, -x * sy + z * cy)

    def col(u, v):
        c = mix(col0, col1, v ** .8) * (1.10 if u == .5 else .96)
        c = c * (0.5 + 0.5 * min(1, v * 3)) if v < .34 else c
        return np.append(mix(c, "#c9a95a", dry * max(0, v - .6) * 2.2), 0.75)
    m.sheet(pt, 7, max(14, segs), mat, col, lambda u, v: (0.5 + (0.12 + u * .76) * 0.5, v * .98 + .01))


def rosette(seed, n, L, w, cols, rise=(.5, 1.1), ruffle=.03):
    """Broad ribbed leaves from one crown, like plantain or lungwort."""
    m = Mesh(seed)
    g = m.rng
    for i in range(n):
        yaw = i * 2.39996 + g.uniform(-.2, .2)
        cy, sy = math.cos(yaw), math.sin(yaw)
        t0 = rise[1] + (rise[0] - rise[1]) * i / max(1, n - 1)
        l, wd, k = L * g.uniform(.8, 1.12) * (1 - .3 * (1 - i / n)), w * g.uniform(.85, 1.15), g.random()
        curl = g.uniform(1.0, 1.7)

        def pt(u, v):
            y = z = 0.0
            for q in range(10):
                th = t0 - curl * (v * (q + .5) / 10) ** 1.4
                y += math.sin(th) * v / 10; z += math.cos(th) * v / 10
            half = wd * L * (.10 + .90 * max(0, min(1, (v - .16) / .84)) ** .55 * max(0, 1 - max(0, (v - .5) / .5) ** 2.3) ** .55)
            e = (u - .5) * 2
            x = e * half
            rib = .035 * L * abs(math.sin(e * math.pi * 1.5)) * math.sin(math.pi * v) * .5
            y = y * l + e**2 * half * .31 + rib + ruffle * L * math.sin(v * 10 + k * 9) * abs(e) ** 3 * v
            return v3(x * cy + z * l * sy, y, -x * sy + z * l * cy)

        def col(u, v):
            e = abs(u - .5) * 2
            c = mix(cols[0], cols[1], min(1, .15 + .75 * v + .2 * k))
            c = mix(c, cols[2], .75 * (e < .05) + .30 * (e > .96))
            return np.append(c * (.55 + .45 * min(1, v * 2.5)), .85)
        m.sheet(pt, 21, 27, "plant", col, lambda u, v: (.5 + (.03 + u * .94) * .5, v * .96 + .02))
        # Rounded lip and paired ribs follow the same curved sheet.
        for side in (-1, 1):
            edge = [pt(.5 + side * .496, v) for v in np.linspace(.19, 1, 25)]
            m.tube(edge, [.007 * L, .004 * L], "plant", cols[1], cols[2], 5, 25, seed=i)
            for start in (.22, .38, .54, .70):
                rib = [pt(.5 + side * .46 * t, start + .22 * t ** 1.6) for t in np.linspace(0, 1, 10)]
                m.tube(rib, [.008 * L, .001 * L], "plant", mix(cols[1], cols[2], .36), None, 5, 10, seed=i)
    return m


def mushroom_ring(seed, n, r, col, col2, hmin, hmax):
    """A leaning family of caps in stepped sizes."""
    m = Mesh(seed)
    for i in range(n):
        a, d = i * 2.39996, r * math.sqrt(i / n)
        h = hmax + (hmin - hmax) * (i / max(1, n - 1)) ** .7
        k = mushroom(seed + i, h, h * m.rng.uniform(.44, .60), col, col2)
        lean = .16 * d / max(r, .01)
        k.shift(lambda p: v3(p[0] + lean * p[1] * math.cos(a) * 1.6, p[1] - .05, p[2] - lean * p[1] * math.sin(a) * 1.6))
        m.add(k, (d * math.cos(a), 0, -d * math.sin(a)))
    return m


def grass(seed, n, h, w, spread, segs=6):
    m = Mesh(seed)
    for _ in range(n):
        a, r = m.rng.uniform(0, TAU), spread * math.sqrt(m.rng.random())
        k = m.rng.random()
        blade(m, v3(r * math.cos(a), -.05, r * math.sin(a)), m.rng.uniform(0, TAU), h * m.rng.uniform(.5, 1.05), w * m.rng.uniform(.7, 1.2),
              m.rng.uniform(.25, 1.0), mix("#48661d", "#5c7a28", k), mix("#9fc04a", "#b9d25f", k), segs, m.rng.uniform(-.8, .8), dry=1.0 if m.rng.random() < .18 else 0)
    return m


def moss_tufts(m, place, n, h, col=("#4c661f", "#93aa48"), wide=.17, alpha=.8):
    """Fine upright hairs; what makes moss look soft at Pip's eye level."""
    for _ in range(n):
        p, nrm = place()
        t = m.rng.uniform(0, TAU)
        s = unit(np.cross(nrm, v3(math.cos(t), .1, math.sin(t))))
        hh = h * m.rng.uniform(.55, 1.25)
        k = m.rng.random()
        lean = m.rng.normal(size=3) * .42
        w = hh * wide
        tip = p + (nrm + lean) * hh
        mid = p + (nrm + lean * .4) * hh * .55
        b = len(m.v)
        if alpha == .72:
            # A cupped moss leaflet with a convex midrib and a rounded lip.
            # Each cushion has a short nap so the underlying lobes read in silhouette.
            bulge = np.cross(nrm, s) * w
            shoulder = mid * .34 + tip * .66
            m.v += [p - s*w*.45, p + s*w*.45, mid + s*w, shoulder + s*w*.73,
                    tip, shoulder - s*w*.73, mid - s*w, mid + bulge*.75]
            root = mix(col[0], "#394825", k)
            edge = mix(col[1], "#c2c55d", k)
            m.c += [np.append(mix(root, edge, f), alpha) for f in (0, 0, .5, .83, 1, .83, .5, .32)]
            for j in range(7):
                m.f.append((b+j, b+(j+1)%7, b+7))
                m.uv.append([NEUTRAL]*3); m.m.append("plant"); m.s.append(True)
            continue
        m.v += [p - s * w * .7, p + s * w * .7, mid + s * w, mid - s * w, tip]
        c0, c1 = mix(col[0], "#3f5718", k), mix(col[1], "#c3cf66", k)
        m.c += [np.append(c, alpha) for c in (c0, c0, mix(c0, c1, .6), mix(c0, c1, .6), c1)]
        for f in ((b, b + 1, b + 2, b + 3), (b + 3, b + 2, b + 4)):
            m.f.append(f); m.uv.append([NEUTRAL] * len(f)); m.m.append("plant"); m.s.append(True)


def moss_patch(seed, radius, n, h, wide=.17):
    m = Mesh(seed)

    def place():
        a, r = m.rng.uniform(0, TAU), radius * m.rng.random() ** .62
        r *= 1 + .25 * math.sin(a * 3 + seed)
        return v3(r * math.cos(a), -.015, r * math.sin(a)), UP
    moss_tufts(m, place, n, h, wide=wide)
    for i in range(int(radius * 9)):
        a, r = m.rng.uniform(0, TAU), radius * m.rng.random() ** .8
        b = Mesh(seed + i)
        b.blob((0, 0, 0), (1, .34, 1), "moss", "#a8a8a8", "#8c8c8c", 7, 4, .25)
        m.add(b, (r * math.cos(a), -.02, r * math.sin(a)), 0, h * m.rng.uniform(1.0, 2.0))
    return m


def moss_cushion(seed, radius, hairs):
    """A mat of moss: rounded cushions pressed together, sinking under the soil at its edge, with a nap of short shoots."""
    m = Mesh(seed)
    g = m.rng
    lobes = [(0, 0, .22, .10)] + [(radius * q * math.cos(i * 2.4), radius * q * math.sin(i * 2.4), g.uniform(.12, .20), g.uniform(.05, .10))
                                  for i, q in enumerate(np.linspace(.35, .86, 11))]

    def high(x, z):
        h = max(t * math.sqrt(max(0, 1 - ((x - a) ** 2 + (z - b) ** 2) / s ** 2)) for a, b, s, t in lobes)
        edge = min(1, max(0, (1 - math.hypot(x, z) / radius) / .30))
        return (.018 + h) * edge ** .5 - .03 * (1 - edge) + .012 * fbm(v3(x, 0, z), 9, 2, seed)

    def pt(u, v):
        a, r = u * TAU, (v * .96 + .04) * radius * (1 + .10 * math.sin(3 * u * TAU + seed) + .06 * math.sin(5 * u * TAU))
        return v3(r * math.cos(a), high(r * math.cos(a), r * math.sin(a)), r * math.sin(a))

    def tint(u, v):
        p = pt(u, v)
        d = .03
        hollow = (high(p[0] + d, p[2]) + high(p[0] - d, p[2]) + high(p[0], p[2] + d) + high(p[0], p[2] - d)) / 4 - p[1]
        k = min(1, max(.30, .86 - hollow * 26 + (p[1] - .05) * 1.2))
        return np.array([k, k, k, 1.0])
    m.sheet(pt, 53, 19, "moss", tint)

    def place():
        a, r = g.uniform(0, TAU), radius * .97 * math.sqrt(g.random())
        x, z, e = r * math.cos(a), r * math.sin(a), .02
        n = unit(v3(high(x - e, z) - high(x + e, z), 2 * e, high(x, z - e) - high(x, z + e)))
        return v3(x, high(x, z) - .004, z), unit(n + UP * .3)
    # Raised whorls above a low velvet nap, with several leaflets per shoot.
    moss_tufts(m, place, hairs - 480, .010, ("#607b2d", "#95a847"), .14, .72)
    for i in range(32):
        base, normal = place()
        length = g.uniform(.019, .042)
        for j in range(4):
            angle = j * TAU / 4 + i * 2.4
            side = unit(np.cross(normal, v3(math.cos(angle), 0, math.sin(angle))))
            out = np.cross(side, normal)
            size = length * g.uniform(.66, 1.12)

            def frond(u, v):
                q = u * 2 - 1
                width = .20 * math.sqrt(max(.01, 1 - (2 * v - 1) ** 2))
                reach = .73 * v ** 1.7 + width * q * q * .55
                return base + size * (normal * math.sin(v * 2.05) + out * reach + side * width * q)

            m.sheet(frond, 5, 8, "plant",
                    lambda u, v: np.append(mix("#405221", "#abba57", v * (.68 + .3 * abs(2*u-1))), .72),
                    lambda u, v: NEUTRAL)
    return m


def moss_mound(seed, r, h, hairs):
    """Cushion of lobes with a fuzz of hairs, as beside Pip in the concept."""
    base = Mesh(seed)
    g = base.rng
    base.blob((r * .15, h * .1, 0), (r * .62, h * .85, r * .60), "moss", seg=20, rings=12, rough=.3)
    for _ in range(13):
        a, d = g.uniform(0, TAU), g.uniform(.45, 1.0) * r
        s = g.uniform(.22, .46) * r
        base.blob((d * math.cos(a), h * .08, d * math.sin(a)), (s, h * g.uniform(.25, .70) * (1.25 - d / r * .6), s), "moss", seg=14, rings=8, rough=.25)
    m = remeshed(base, max(r, h) * .055, 3, "moss")
    keep = [i for i, f in enumerate(m.f) if max(m.v[k][1] for k in f) > -.05]
    m.f, m.uv, m.m, m.s = ([x[i] for i in keep] for x in (m.f, m.uv, m.m, m.s))
    used = sorted({k for f in m.f for k in f})
    remap = {k: i for i, k in enumerate(used)}
    m.v, m.c, m.f = [m.v[k] for k in used], [m.c[k] for k in used], [tuple(remap[k] for k in f) for f in m.f]
    m.shift(lambda p: p * (1 + .10 * fbm(p, 2.2 / r, 3, seed)))
    m.bake_ao(.8, r * .6, 16)
    faces = list(m.f)
    pts, cols = list(m.v), list(m.c)

    def place():
        f = faces[m.rng.integers(len(faces))]
        w = m.rng.random(3); w /= w.sum()
        a, b, c = (pts[f[i]] for i in range(3))
        return a * w[0] + b * w[1] + c * w[2], unit(unit(np.cross(b - a, c - a)) + UP * .35)
    moss_tufts(m, place, hairs, .085 + .02 * r)
    return m


def petals(m, c, n, L, w, tilt, col0, col1, lift=0.0, nu=4, nv=5, cup=.2, normal=None, curled=False):
    for i in range(n):
        yaw = i * TAU / n + m.rng.uniform(-.08, .08)
        t = tilt + m.rng.uniform(-.12, .12)
        cy, sy = math.cos(yaw), math.sin(yaw)
        l = L * m.rng.uniform(.9, 1.06)

        def pt(u, v):
            x = (u - .5) * 2 * w * (math.sin(min(1, v * 1.02 + .08) * math.pi * .86) ** .55)
            z = l * v
            y = cup * abs(x) * 1.2 - .22 * l * v * v + lift
            if curled:  # notched, curling rays of the golden dandelion
                q = 2 * u - 1
                z -= l * v ** 6 * (.055 * q * q + .022 * math.cos(q * 9))
                y += w * (.52 * q * q + .16 * math.cos(q * 7)) * v + .15 * l * v ** 5
            y, z = y * math.cos(t) + z * math.sin(t), z * math.cos(t) - y * math.sin(t)
            return c + v3(x * cy + z * sy, y, -x * sy + z * cy)
        m.sheet(pt, nu, nv, "plant", lambda u, v: np.append(mix(col0, col1, v ** .6) * (1 - .07 * abs(u - .5) * 2), .7), flat_uv)


def turn(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]], float)


def ray_petals(m, n, L, w, tilt, col0, col1, lift):
    """Long petals that bow up and out, overlap like tiles and end in a notched tip."""
    for i in range(n):
        yaw = i * TAU / n + m.rng.uniform(-.07, .07)
        t, l, roll, bow = tilt + m.rng.uniform(-.13, .13), L * m.rng.uniform(.90, 1.06), m.rng.uniform(.10, .30), m.rng.uniform(.26, .46)
        cy, sy = math.cos(yaw), math.sin(yaw)

        def pt(u, v):
            q = (u - .5) * 2
            half = w * (.42 + .58 * math.sin(min(1, v * 1.25) * math.pi / 2)) * (1 - max(0, (v - .74) / .26) ** 2.6 * .82)
            x, z = q * half, l * v * (1 - .035 * (v > .97) * (abs(q) < .3))
            y = half * (.42 * q * q + .23 * q ** 8) + .07 * q * v ** 3 - .11 * l * v ** 9 + .009 * math.cos(u * 6 * TAU) * v + roll * x + l * (.30 * math.sin(v * math.pi * .55) - bow * v ** 2.4) + lift
            y, z = y * math.cos(t) + z * math.sin(t), z * math.cos(t) - y * math.sin(t)
            return v3(x * cy + z * sy, y, -x * sy + z * cy)
        # A fluted ray with fine longitudinal ribs and warmer pollen near its root.
        def tint(u, v):
            rib = math.cos((u * 6 + v * .18) * TAU)
            c = mix("#da9d47", mix(col0, col1, v ** .6), min(1, v * 2.7))
            return np.append(c * (.94 + .055 * rib - .09 * abs(u - .5)), .95)
        m.sheet(pt, 17, 19, "plant", tint, flat_uv)


def daisy(seed, h):
    m = Mesh(seed)
    top = v3(h * .1, h, 0)
    stem(m, [v3(0, 0, 0), v3(-.05 * h, h * .5, .02 * h), top], .11, .075, 7, 9)
    head = Mesh(seed + 3)
    ray_petals(head, 13, 1.52, .235, .26, "#f0dfae", "#fffaf0", 0)
    ray_petals(head, 12, 1.42, .225, .46, "#f3e4ba", "#fffdf5", .03)
    # Green cup of overlapping scales that holds the rays; this is what an ant sees from below.
    head.blob((0, -.10, 0), (.40, .20, .40), "plant", "#6f9438", "#4f7028", 28, 15, .05, alpha=.3)
    for row, (n, y, r0, L, rise) in enumerate(((15, -.03, .37, .30, .75), (12, -.13, .30, .28, .45), (9, -.22, .18, .25, .15))):
        for i in range(n):
            a = (i + .5 * row) / n * TAU
            o, side = v3(math.cos(a), 0, math.sin(a)), v3(-math.sin(a), 0, math.cos(a))

            def scale(u, v):
                w = .082 * math.sin(min(1, v * .9 + .25) * math.pi) ** .7
                return o * (r0 + L * v * .55 + .02) + UP * (y + L * v * rise - .02 * abs(u - .5)) + side * (u - .5) * 2 * w
            head.sheet(scale, 7, 10, "plant", lambda u, v: np.append(mix(mix("#4c6d27", "#8db045", v), "#6a4a34", .5 * (v > .95)), .35), flat_uv)
    tilt = head.rng.uniform(.14, .30)
    m.add(head, top, head.rng.uniform(0, TAU), basis=turn(tilt))
    for i in range(110):
        r = .42 * math.sqrt(i / 110)
        a = i * 2.39996
        m.blob(top + turn(tilt) @ v3(r * math.cos(a), .14 + .2 * math.sqrt(max(0, 1 - (r / .46) ** 2)), r * math.sin(a)), .052, "plant", mix("#e09a1c", "#f7cf45", 1 - r / .42), None, 5, 3, 0)
    fix_neutral(m)
    for i in range(5):
        blade(m, v3(0, 0, 0), i * 1.3, h * .26, .24, 1.4, "#44641f", "#7fa03c", 18)
    return m


def fix_neutral(m):
    m.uv = [[NEUTRAL] * len(u) for u in m.uv]


def dandelion_leaves(m, n, L):
    for i in range(n):
        yaw, ll, b = i * TAU / n + m.rng.uniform(-.2, .2), L * m.rng.uniform(.75, 1.1), m.rng.uniform(.55, 1.1)
        cy, sy = math.cos(yaw), math.sin(yaw)

        def pt(u, v):
            tooth = .55 + .45 * abs(math.sin(v * math.pi * 4.5)) ** .7
            w = ll * .15 * (0.25 + v * 1.3) * (1 - v ** 5) * (1 - (1 - tooth)*abs(2*u - 1)**2)
            x = (u - .5) * 2 * w
            y = ll * (math.sin(v * 1.9) * .38 * b) + abs(x) * .4
            z = ll * v * .9
            return v3(x * cy + z * sy, y, -x * sy + z * cy)
        m.sheet(pt, 11, 33, "plant", lambda u, v: np.append(mix("#4c6e22", "#8db045", v), .8), lambda u, v: (.5 + (.1 + u * .8) * .5, v * .98))


def seed_ladder(m, h):
    """Flax ladder tied to a seed stalk. Use its wind shader so the ties stay put."""
    path = np.asarray(curve([v3(0, 0, 0), v3(-.06 * h, h * .5, 0), v3(.08 * h, h, .05 * h)], 49)[::5][:7])
    front = unit(v3(-.57, 0, -.82))
    side = np.cross(UP, front)
    flax, pale = "#b67428", "#ffda7a"

    def strand(points, r, colour):
        start = len(m.f)
        m.tube(points, r, "plant", colour, pale, 7, len(points), alpha=.24, caps=False)
        for j in range(start, len(m.f)):
            m.uv[j] = [NEUTRAL] * len(m.f[j])

    for sign in (-1, 1):
        rail = curve([p + front * .16 + side * sign * .32 for p in path], 240)
        strand(rail[::3] + [rail[-1]], .032, flax)
        for phase in (0, math.pi):
            strand([p + .028 * (front * math.cos(i*.52 + phase) + side * math.sin(i*.52 + phase))
                    for i, p in enumerate(rail)], .014, pale)
    for i in range(13):
        p = (path[i//2] + path[(i+1)//2]) * .5 + front * .16
        reach = .465 + .045 * math.sin(i * 2.4)
        # Cut ends vary in length and slope. Tie the rope at the real twig height.
        slope = .078 * math.sin(4.1 * i)
        tangent = side + UP * slope
        rung_start = len(m.f)
        rung = m.twig(p - tangent * reach, p + tangent * reach, .055, "#b87239", 15, 21, .052, 1, col2="#5e3019", ends="#eaba7c")
        # Lengthwise slivers of exposed sapwood just proud of the bark.
        for j in range(3):
            start = 4 + 3 * j
            strand([rung[start + k] + front*.047
                    + UP*(.022*(j-1) + .009*math.sin(i+k)) for k in range(7)],
                   [.003,.009,.002], "#d69545")
        # The cut twig and its knots must sway with the ladder.
        for face in range(rung_start, len(m.f)):
            m.m[face] = "plant"
            m.uv[face] = [NEUTRAL] * len(m.f[face])
        for sign in (-1, 1):
            peg = p + tangent * sign * reach
            strand([peg - side * .02, peg, peg + side * .02], .052, "#db9944")
        for sign in (-1, 1):
            strand([p + sign * tangent * .32 + front * .056 * math.cos(a) + UP * .056 * math.sin(a)
                    + side * (a - TAU) * .007 for a in np.linspace(0, TAU * 2, 24)], .023, pale)
            # Two loose fibres trail away from each hitch.
            for ply in (-1, 1):
                knot = p + sign*tangent*.32 + front*.068
                strand([knot + side*(sign*t*.09 + ply*.018*math.sin(t*4))
                        + front*.018*t - UP*(t*.093 + ply*.020*t*t)
                        for t in np.linspace(0, 1, 8)], .008, flax)
        if i % 4 == 0:
            strand([p + side * (.36 * math.cos(a)) + front * (.16 * math.sin(a) - .115) + UP * (.011 * a)
                    for a in np.linspace(0, 2 * TAU, 38)], .032, pale)


    # Slatted picking perch with diagonal stays under the last rung.
    seat = path[6] + front * .18
    for j in range(5):
        c = seat + front * (.12 * j)
        reach = .53 - .029 * (j - 2)**2
        strand([c - side * reach, c - UP * .026, c + side * reach], .063, "#90532a")
    # Bent willow edging binds the five slats into one oval basket lip.
    for lift in (0, .051):
        strand([seat + front * (.24 + .323 * math.sin(a)) + side * (.57 * math.cos(a))
                + UP * (lift + .025 * math.sin(3*a)) for a in np.linspace(0, TAU, 52)], .033, flax)
    for sign in (-1, 1):
        strand([path[5] + front * .16 + side * sign * .32, seat + front * .44 + side * sign * .4], .041, flax)


    # Bent twig davit with a suspended basket for the seed harvest.
    side = -side
    base = seat + side*.45 + front*.21
    hook = base + side*.92 + UP*.57
    strand(curve([base - UP*.19, base+UP*.42, base+UP*.65+side*.24,
                  hook-side*.24+UP*.08, hook], 36), .046, "#814329")
    strand([base+UP*.14, base+UP*.49+side*.38, hook-side*.25+UP*.075], .033, flax)
    for p in (base,base+UP*.34,hook):
        strand([p + .06*(side*math.cos(a)+front*math.sin(a))+UP*a*.005
                for a in np.linspace(-2*TAU,2*TAU,70)], .016, pale)
    lip = hook - UP*1.09
    for k in range(3):
        strand([hook - UP * .74*t + .016 * (side*math.cos(a)+front*math.sin(a))
                for t in np.linspace(0, 1, 70) for a in [t*7*TAU+k*TAU/3]], .014, pale if k else flax)
    for j in range(12):
        d = side*math.cos(j*TAU/12)+front*math.sin(j*TAU/12)
        if j % 4 == 0:
            strand([lip+UP*.35, lip+d*.29], .017, pale)
        strand([lip + d * (.29 - .165*t*t) - UP*.36*t for t in np.linspace(-.08,1,15)], .020, "#693616")
    for j in range(10):
        r = .29 - .165*(j/9)**2
        strand([lip-UP*(j*.039+.013*math.sin(a*3+j*.42))+(side*math.cos(a)+front*math.sin(a))*(r+.033*math.cos(a*6+j*math.pi)+.016*math.sin(a*3+j*.39))
                for a in np.linspace(0,TAU,97)], .020, "#da8830" if j%3 else "#ad4f25")
    # A pair of twisted reeds binds the cut uprights at the rim.
    for phase in (0, math.pi):
        strand([lip + (side*math.cos(a)+front*math.sin(a))*(.29+.014*math.sin(a*16+phase))
                + UP*(.018+.014*math.cos(a*16+phase)) for a in np.linspace(0,TAU,145)], .016, pale)
    # Wind-blown split pennant lashed to the lift.
    mast = base + UP*.86
    strand([base, mast], .032, flax)
    def flag(u,v):
        t = u*(1-.19*math.sin(math.pi*v)**2)
        return mast-side*t*.72+front*.104*math.sin(t*7)-UP*(v*.25+.062*math.sin(t*6))
    m.sheet(flag, 27, 13, "plant", lambda u,v: np.append(mix("#bd3011","#ffbc4f", .85 if .23<u<.31 or v<.1 or v>.9 else .13), .73), flat_uv)


def dandelion(seed, h, puff, harvest=False):
    m = Mesh(seed)
    top = v3(.08 * h, h, .05 * h)
    stem(m, [v3(0, 0, 0), v3(-.06 * h, h * .5, 0), top], .105, .075, 20, 85, "#a9b45a", "#8a7a45")
    if puff:
        m.blob(top, .19, "plant", "#c9b68a", "#8f7a50", 10, 7, .1)
        n = 150
        for i in range(n):
            y = 1 - 2 * (i + .5) / n
            a = i * 2.39996
            r = math.sqrt(1 - y * y)
            d = v3(r * math.cos(a), y, r * math.sin(a))
            R = 1.05 * m.rng.uniform(.94, 1.04)
            if harvest and d @ unit(v3(-.24, .30, -.91)) > .54 and i % 7:
                continue
            s = unit(np.cross(d, v3(.2, .9, .3)))
            t = np.cross(d, s)
            p = top + d * R * .82
            # Crossed ribbons stay connected to the heart even at grazing angles.
            for axis in (s, t):
                b = len(m.v)
                foot = top + d * .14
                m.v += [foot-axis*.010, foot+axis*.010, p+axis*.008, p-axis*.008]
                m.c += [np.append(rgb(c), .95) for c in ("#aa9462", "#aa9462", "#eee2ca", "#eee2ca")]
                m.f.append((b,b+1,b+2,b+3))
                m.uv.append([NEUTRAL]*4)
                m.m.append("plant")
                m.s.append(False)
            for k in range(17):
                q = k / 17 * TAU + i * 1.37
                e = s * math.cos(q) + t * math.sin(q)
                sd = np.cross(d, e) * .014
                b = len(m.v)
                mid = p + e*.079 + d*R*.124
                tip = p + e*(.20 + .035 * math.sin(k * 5 + i)) + d*R*.17
                m.v += [p-sd, p+sd, mid+sd*.75, mid-sd*.75, tip]
                m.c += [np.append(rgb(col), .95) for col in
                        ("#dbc998","#dbc998","#fff8db","#fff8db","#fffdf3")]
                for face in [(b,b+1,b+2,b+3),(b+3,b+2,b+4)]:
                    m.f.append(face)
                    m.uv.append([NEUTRAL]*len(face))
                    m.m.append("plant")
                    m.s.append(False)
    else:
        m.blob(top - v3(0, .1, 0), (.24, .24, .24), "plant", "#6f8f35", None, 10, 7, .1)
        for k, (n, L, t) in enumerate(((26, .92, .10), (24, .82, .42), (20, .66, .75), (14, .46, 1.1))):
            petals(m, top + v3(0, .05, 0), n, L, .075, t, "#dc9716", "#ffd63c", 0, 10, 13, .1, curled=True)
    fix_neutral(m)
    dandelion_leaves(m, 7, 2.6)
    if harvest:
        seed_ladder(m, h)
    return m


def parachute(seed):
    """One dandelion seed on the wind, hanging below its tuft."""
    m = Mesh(seed)
    m.tube([v3(0, -.42, 0), v3(.01, 0, 0)], [.006, .004], "plant", "#d8c79a", None, 3, 2, alpha=.9)
    m.tube([v3(0, -.60, 0), v3(0, -.50, 0), v3(0, -.40, 0)], [.006, .022, .006], "plant", "#8a6a3c", None, 5, 4, alpha=.3)
    for k in range(22):
        q, r = k / 22 * TAU, .26 * m.rng.uniform(.85, 1.1)
        e, sd = v3(math.cos(q), .42 + .25 * (k % 2), math.sin(q)), v3(-math.sin(q), 0, math.cos(q)) * .009
        b = len(m.v)
        m.v += [-sd, sd, e * r]
        m.c += [np.append(rgb("#fffaf0"), .9)] * 3
        m.f.append((b, b + 1, b + 2)); m.uv.append([NEUTRAL] * 3); m.m.append("plant"); m.s.append(False)
    fix_neutral(m)
    return m


def violet(seed):
    """Wild violets: five separate petals on nodding heads, each stem its own height."""
    m = Mesh(seed)
    for i in range(5):
        a, h = i * 1.31 + m.rng.uniform(-.2, .2), (1.75, 1.05, 1.45, .75, 1.25)[i] * m.rng.uniform(.92, 1.08)
        d = v3(math.cos(a), 0, math.sin(a))
        o = d * .30
        top = d * (.42 + .24 * h) + UP * h
        neck = top - d * .05 + UP * .09
        stem(m, [o * .4, o + UP * h * .6, neck, top + d * .03], .034, .020, 12, 24)
        head = Mesh(seed * 9 + i)
        # Petal: angle round the face, length, half width.
        for ang, L, w in ((.50, .29, .095), (-.50, .29, .095), (1.72, .27, .085), (-1.72, .27, .085), (math.pi, .32, .125)):
            ang += head.rng.uniform(-.10, .10)
            ca, sa, back, wave = math.cos(ang), math.sin(ang), head.rng.uniform(.10, .30), head.rng.uniform(0, 6)

            def pt(u, v):
                q = (u - .5) * 2
                half = w * math.sin(min(1, v * .80 + .06) * math.pi) ** .62 * (.72 + .28 * v)
                x, r = q * half, L * v * (1 - (.13 * q ** 4 + .05 * math.exp(-q*q*20)) * v ** 5)
                z = .10 * v - back * v * v * L * 1.8 + half * (.32 * q * q + .21 * q ** 8) + .012 * math.sin(q * 5 + wave) * v
                z += .005 * math.cos(q * (9.5 + 4 * v)) * math.sin(v * math.pi)
                return v3(x * ca + r * sa, r * ca - x * sa, z)

            def tint(u, v):
                c = mix("#f4e2f0", mix("#ce9de7", "#aa7bd8", v), min(1, max(0, (v - .10) * 3.6)))
                # Nectar guides fork outward over a pale throat.
                veins = max(0, math.cos((u - .5) * (19 + 8 * v))) ** 5
                guide = math.exp(-((v - .36) / .25) ** 2)
                return np.append(mix(c, "#432068", .82 * veins * guide), .70 + .26 * v)
            head.sheet(pt, 21, 19, "plant", tint, flat_uv)
        # Five pollen-bearing anthers cupped around the stigma.
        for j in range(5):
            az = j * TAU / 5
            head.blob((.028 * math.cos(az), .028 * math.sin(az), .053), (.020, .019, .030),
                      "plant", "#ffcf52", "#cd712a", 10, 7, .14, alpha=.78)
        head.blob((0, 0, .065), (.017, .017, .024), "plant", "#fff2bc", None, 10, 7, .10, alpha=.85)
        head.blob((0, .02, -.04), (.06, .07, .10), "plant", "#6f9438", None, 16, 9, .1, alpha=.3)
        # The face looks outward and a little up.
        lift = head.rng.uniform(.25, .85)
        f = unit(d * math.cos(lift) + UP * math.sin(lift))
        sx = unit(np.cross(UP, f))
        m.add(head, top + d * .05, basis=np.stack([sx, np.cross(f, sx), f], axis=1))
    fix_neutral(m)
    for i in range(6):
        k = clover(seed + i, m.rng.uniform(.3, .7), .5, .3, 23, 10, 1, ("#40662a", "#76a045"))
        m.add(k, (0, 0, 0), i * 1.05)
    return m


def mushroom(seed, h, cap, col, col2):
    """Capped mushroom with real gills, a torn worn rim and pale scales left from its veil."""
    m = Mesh(seed)
    g = m.rng
    r = cap
    m.lathe([(h * .17, -.1), (h * .135, h * .12), (h * .11, h * .4), (h * .10, h * .66), (h * .12, h * .82)], "cap", "#d8c8a6", 12, rough=.05 * h, seed=seed,
            col_fn=lambda a, y, rr, n: mix("#a08c6a", "#efe3c6", min(1, max(0, .25 + y / h + .5 * n + .12 * math.sin(a * 9)))))
    prof = [(h * .1, h * .835), (r * .6, h * .815), (r * .93, h * .775), (r * .975, h * .754), (r * 1.01, h * .80), (r * .97, h * .86), (r * .88, h * .925), (r * .74, h * .985), (r * .56, h * 1.03), (r * .36, h * 1.062), (r * .16, h * 1.08), (.001, h * 1.085)]
    q = seed * 1.7

    def cf(a, y, rr, n):
        if y < h * .83 and rr < r * .96 and y < h * .84 and rr < r * .95 and y - h * .76 < h * .08 and rr <= r * .935:
            return mix("#7d5c44", "#b89a78", rr / r)
        t = min(1, max(0, (y / h - .78) / .30))
        c = mix(col, col2, min(1, max(0, .05 + .30 * (1 - t) + .35 * math.sin(a * 13 + q) * (1 - t) * .5 + .8 * n)))
        c = mix(c, mix(col, "#2a1210", .5), .45 * t * t)
        worn = max(0, 1 - (y / h - .765) / .035) * (.5 + .5 * math.sin(a * 5 + q) * math.sin(a * 11 + 2 * q))
        return mix(c, "#f0d8b0", min(.55, worn))
    # Roll the cap margin into the underside with a rounded return.
    rolled = prof[:3] + [(r * .955, h * .759), prof[3], (r * .994, h * .761), (r * 1.007, h * .78)] + prof[4:]
    m.lathe(rolled, "cap", col, 56, rough=.022, seed=seed, col_fn=cf, wave=lambda a, y: (.035 * math.sin(a * 3 + q) + .02 * math.sin(a * 8 + q) - .06 * max(0, math.sin(a * 2.0 + q)) ** 14) * (1 if y < h * .9 else .4))
    n = 34
    for i in range(n):  # gills
        a = i / n * TAU
        d, sd = v3(math.cos(a), 0, math.sin(a)), v3(-math.sin(a), 0, math.cos(a)) * .004 * h
        k = len(m.v)
        r0 = r * (.14 if i % 2 == 0 else .45)
        m.v += [d * r0 + UP * h * .84, d * r * .95 + UP * h * .785, d * r * .90 + UP * h * .745, d * (r0 + r * .1) + UP * h * .765]
        m.c += [np.append(rgb(c), 1.0) for c in ("#a98a68", "#cdb48e", "#f2e4c6", "#e2cda6")]
        for f in ((k, k + 1, k + 2, k + 3), (k + 3, k + 2, k + 1, k)):
            m.f.append(f); m.uv.append([NEUTRAL] * 4); m.m.append("cap"); m.s.append(False)
    ys = [p[1] for p in prof[4:]]
    rs = [p[0] for p in prof[4:]]
    for i in range(13):  # flat scales
        t = g.uniform(.12, .95) ** .8
        rr = r * t * .94
        y = np.interp(rr, rs[::-1], ys[::-1])
        a = i * 2.39996 + g.uniform(-.3, .3)
        z = r * g.uniform(.035, .085)
        tilt = math.atan2(h * .14 * t * t * 2, r)
        m.blob((rr * math.cos(a), y - r * .004, rr * math.sin(a)), (z, z * .28, z * g.uniform(.6, 1)), "cap", "#f0dcb8", "#c9a882", 7, 4, .4)
    # Warp the whole fruiting body, including the gills and scales, so
    # the tilted cap stays joined to the stem along its entire collar.
    for p in m.v:
        x, y, z = p
        t = max(0, y / h)
        a = math.atan2(z, x)
        rim = min(1, math.hypot(x, z) / r)**2
        p[1] += h * rim * (.075 * math.sin(a + q) + .039 * math.sin(4*a + q) + .017 * math.cos(9*a))
        p[0] += h * .11 * math.sin(q) * t**2
        p[2] += h * .065 * math.cos(q) * math.sin(t * 3.0)
    m.bake_ao(.6, h, 14)
    return m


def fern(seed, n, L):
    m = Mesh(seed)
    for i in range(n):
        yaw = i * TAU / n + m.rng.uniform(-.25, .25)
        d, s = v3(math.sin(yaw), 0, math.cos(yaw)), v3(math.cos(yaw), 0, -math.sin(yaw))
        l = L * m.rng.uniform(.75, 1.1)
        pts = [v3(0, 0, 0), d * l * .28 + UP * l * .55, d * l * .66 + UP * l * .72, d * l + UP * l * .42]
        rib = curve(pts, 17)
        stem(m, pts, .05, .015, 4, 9)
        for k in range(2, 17):
            t = k / 16
            size = l * .27 * math.sin(math.pi * min(1, t * .9 + .1)) ** .7
            fwd = unit(rib[min(k + 1, 16)] - rib[k - 1])
            for sd in (-1, 1):
                o, dr = rib[k], unit(s * sd + fwd * .5 - UP * .15)

                def pt(u, v):
                    wd = l * .035 * math.sin(math.pi * min(1, v * .85 + .15)) * (1.15 if u in (0, 1) else 1)
                    return o + dr * size * v + fwd * (u - .5) * 2 * wd * sd * -1 - UP * size * .25 * v * v
                m.sheet(pt, 3, 4, "plant", lambda u, v: np.append(mix("#4f7626", "#93b84a", t * .6 + v * .4), .85), lambda u, v: (.5 + (.1 + u * .8) * .5, v * .98))
    return m


def reed(seed, h, head):
    """Rush: arching blades and a stalk with a velvet head."""
    m = Mesh(seed)
    for i in range(6):
        blade(m, v3(m.rng.uniform(-.15, .15), 0, m.rng.uniform(-.15, .15)), m.rng.uniform(0, TAU), h * m.rng.uniform(.6, 1.0), .15, m.rng.uniform(.15, .75), "#3f6a30", "#a4b852", 9, .5)
    if head:
        top = v3(.1 * h, h * 1.08, .04 * h)
        k = len(m.uv)
        stem(m, [v3(0, 0, 0), v3(.02 * h, h * .5, 0), top], .06, .045, 7, 9, "#8a9a4a")
        m.tube([top - UP * .1, top + v3(.02, .25, 0), top + v3(.05, 1.0, .01), top + v3(.06, 1.15, .01)], [.09, .17, .17, .06], "plant", "#8a4f2c", "#5a321c", 12, 10, alpha=.1)
        m.tube([top + v3(.06, 1.1, .01), top + v3(.08, 1.6, .02)], [.035, .01], "plant", "#b99a52", None, 5, 3)
        m.uv[k:] = [[NEUTRAL] * len(u) for u in m.uv[k:]]
    return m


def lily(seed, r, flower):
    m = Mesh(seed)

    def pt(u, v):
        a = .075 + u * (TAU - .15) + .06 * math.sin(v * 4)
        edge = 1 + .035*math.sin(a*7) + .012*math.sin(a*19) - .13*abs(2*u-1)**22
        rr = r * v * edge
        curl = (.027 + .019*math.sin(a*5) + .011*math.cos(a*13)) * v**6
        return v3(math.cos(a)*rr, -.016 + .013*v + curl, -math.sin(a)*rr)

    def shade(u, v):
        green = mix("#9db752","#39743a", min(1,v*1.45))
        return np.append(mix(green, "#984f32", max(0,v-.955)*13), .58)

    m.sheet(pt, 117, 28, "plant", shade, flat_uv)
    for i in range(15):
        u = (i+.4)/15
        def vein(t):
            return pt(u+.008*math.sin(t*6+i),t) + UP*.004
        m.tube([vein(t) for t in np.linspace(.018,.95,22)], [.014,.006,.001],
               "plant","#bec968","#86a444",6,22,alpha=.65)
        for t in (.34,.52,.72):
            for sign in (-1,1):
                m.tube([vein(t),pt(u+sign*.013,t+.09)+UP*.005,pt(u+sign*.029,t+.16)+UP*.003],
                       [.006,.001],"plant","#9aad4b",None,5,6,alpha=.62)
    if flower:
        c = v3(.26, .058, .12)
        for n, L, w, t in ((9, 1.0, .24, .30), (8, .85, .22, .65), (7, .66, .19, 1.0)):
            petals(m, c, n, L, w, t, "#f7a8c8", "#fff0f4", 0, 13, 19, .48)
        m.blob(c + v3(0, .14, 0), (.16, .13, .16), "plant", "#f5c23c", "#d98a1e", 12, 8, .2)
    fix_neutral(m)
    return m


def gobo(seed):
    """Leafy branch used only as an off-screen shadow caster."""
    m = Mesh(seed)
    main = curve([v3(-5.5, 0, 0), v3(-2, .4, .6), v3(2, 0, -.4), v3(5.5, .3, .5)], 24)
    m.tube(main, [.16, .05], "plant", "#5a4030", None, 6, 24)
    for i in range(2, 24):
        for sd in (-1, 1):
            if m.rng.random() < .2:
                continue
            L = m.rng.uniform(1.0, 1.9)
            tip = main[i] + v3(m.rng.uniform(.2, .9), m.rng.uniform(-.3, .3), sd * m.rng.uniform(.7, 2.4))
            m.tube([main[i], tip], [.04, .02], "plant", "#5a4030", None, 4, 3)
            y = m.rng.uniform(0, TAU)
            d, s = v3(math.cos(y), .1, math.sin(y)), v3(-math.sin(y), .05, math.cos(y))
            m.sheet(lambda u, v: tip + d * (v - .1) * L + s * (u - .5) * L * .62 * math.sin(math.pi * min(1, v * .9 + .06)) ** .8, 5, 8, "plant", lambda u, v: v3(.3, .5, .2), flat_uv)
    fix_neutral(m)
    return m


def far_grass(seed, n, h, spread):
    """Three-triangle blades for the lawn beyond the play space."""
    m = Mesh(seed)
    for _ in range(n):
        a, r = m.rng.uniform(0, TAU), spread * math.sqrt(m.rng.random())
        o = v3(r * math.cos(a), 0, r * math.sin(a))
        y = m.rng.uniform(0, TAU)
        s, d = v3(math.cos(y), 0, -math.sin(y)), v3(math.sin(y), 0, math.cos(y))
        hh, w, b = h * m.rng.uniform(.55, 1.1), m.rng.uniform(.14, .24), m.rng.uniform(.1, .5)
        k = len(m.v)
        mid = o + UP * hh * .55 + d * hh * b * .25
        m.v += [o - s * w, o + s * w, mid + s * w * .8, mid - s * w * .8, o + UP * hh + d * hh * b]
        q = m.rng.random()
        m.c += [np.append(c, .75) for c in (rgb("#4a641f"), rgb("#4a641f"), mix("#7d9c39", "#8cab44", q), mix("#7d9c39", "#8cab44", q), mix("#b5cb60", "#c7c469", q))]
        for f in ((k, k + 1, k + 2, k + 3), (k + 3, k + 2, k + 4)):
            m.f.append(f); m.uv.append([NEUTRAL] * len(f)); m.m.append("plant"); m.s.append(True)
    return m


if __name__ == "__main__":
    out = {
        "clover_a": clover(1, 3.4, 1.25, .28, 33, 10), "clover_b": clover(2, 2.4, .95, .4, 33, 10), "clover_c": clover(3, 4.4, 1.5, .16, 35, 11, 4),
        "clover_mid_a": clover_patch(4, 7, .7, 1.9, .5, .9, 21, 9), "clover_mid_b": clover_patch(5, 9, .5, 1.5, .42, 1.1, 21, 9),
        "clover_low_a": clover_patch(6, 9, .12, .5, .2, .55, 13, 6, ("#41672b", "#7a9c44")), "clover_low_b": clover_patch(7, 6, .1, .36, .16, .4, 13, 6, ("#41672b", "#7a9c44")),
        "clover_far": clover_patch(8, 9, 1.4, 3.6, .95, 2.2, 4, 2),
        "clover_giant_a": clover(51, 6.2, 2.7, .42, 35, 12), "clover_giant_b": clover(52, 5.0, 2.3, .55, 35, 12, 4), "clover_giant_c": clover(53, 7.4, 2.9, .30, 35, 12),
        "gobo": gobo(61), "reed_a": reed(62, 3.6, False), "reed_b": reed(63, 3.9, True), "lily": lily(64, 1.5, False), "lily_flower": lily(65, 1.5, True),
        "grass_a": grass(11, 13, 4.4, .12, .45, 10), "grass_b": grass(12, 10, 3.1, .10, .35, 9), "grass_c": grass(13, 14, 1.1, .035, .35, 10),
        "broad_a": rosette(71, 9, 2.3, .25, ("#3f6a35", "#86ad4c", "#cfe08c")), "broad_b": rosette(72, 7, 1.5, .30, ("#4c7a34", "#a4c257", "#e0e8a0")),
        "plum_a": rosette(73, 8, 1.9, .22, ("#433048", "#80536d", "#b88188"), (.6, 1.2), .05), "plum_b": rosette(74, 7, 1.1, .26, ("#483449", "#915e73", "#c88e89"), (.5, 1.0), .05),
        "shrooms_a": mushroom_ring(75, 6, 1.1, "#a8482a", "#e08a4c", .6, 2.3), "shrooms_b": mushroom_ring(80, 8, .8, "#b07a3a", "#ecc67c", .3, 1.2),
        "grass_far": far_grass(14, 16, 5.0, 1.9),
        "moss_mat_a": moss_cushion(26, .50, 1780), "moss_mat_b": moss_cushion(27, .42, 1330), "moss_a": moss_patch(21, .5, 120, .085), "moss_b": moss_patch(22, .8, 210, .115),
        "mound_a": moss_mound(23, 1.5, 1.5, 1500), "mound_b": moss_mound(24, 2.3, 2.4, 2300), "mound_c": moss_mound(25, .8, .6, 700),
        "daisy_a": daisy(31, 6.5), "daisy_b": daisy(32, 4.6), "dandelion": dandelion(33, 5.6, False), "dandelion_puff": dandelion(34, 6.4, True),
        "dandelion_harvest": dandelion(34, 6.4, True, harvest=True),
        "violet": violet(35), "parachute": parachute(37), "fern": fern(36, 8, 4.2),
        "mushroom_a": mushroom(41, 1.5, .8, "#a8552c", "#d98a4a"), "mushroom_b": mushroom(42, .8, .42, "#b98a4a", "#e6c07c"),
    }
    export("foliage", out)
