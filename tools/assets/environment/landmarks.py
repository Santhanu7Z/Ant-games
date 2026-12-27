"""Human things at ant scale: ice cream, can, flowerpot, fence, house, garage, trees behind the fence.
Run: /opt/anttools/venv/bin/python tools/assets/environment/landmarks.py"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from craft import *


def ice_cream():
    """Scoop landed face-down, cone tipped up behind it, melt running toward +z."""
    base = Mesh(4)
    g = base.rng
    base.blob((0, 2.2, 0), (3.7, 3.3, 3.6), "cream", seg=30, rings=20, rough=.10, floor=.02)
    for i in range(15):  # skirt of the scoop
        a = i / 15 * TAU
        base.blob((math.cos(a) * 3.2, .9 + .35 * math.sin(i * 2.3), math.sin(a) * 3.1), (g.uniform(.8, 1.25), g.uniform(.6, 1.0), g.uniform(.8, 1.2)), "cream", seg=14, rings=9, rough=.15)
    for i in range(22):  # melt pools and runs
        a = g.uniform(0, TAU)
        r = g.uniform(3.2, 5.6) * (1.12 if math.sin(a) > 0 else .92)
        s = g.uniform(.7, 1.7)
        base.blob((math.cos(a) * r, .02, math.sin(a) * r), (s, .26, s * g.uniform(.7, 1.2)), "cream", seg=16, rings=8, rough=.1)
    for i in range(7):
        a = i * .9 + .3
        base.tube([v3(math.cos(a) * 2.9, 3.4, math.sin(a) * 2.8), v3(math.cos(a) * 3.55, 2.2, math.sin(a) * 3.4), v3(math.cos(a) * 3.7, 1.1 - .1 * i % .5, math.sin(a) * 3.6)], [.28, .34, .40], "cream", sides=10, segs=9)
    m = remeshed(base, .15, 7, "cream")

    def churn(p):
        n = unit(v3(p[0], p[1] - 1.8, p[2]))
        k = min(1, max(0, (p[1] - .4) / .8))
        return p + n * k * (.16 * abs(math.sin(p[1] * 2.1 + 3 * fbm(p, .35, 2, 3))) ** 2 + .20 * fbm(p, .8, 3, 6) - .10 * abs(fbm(p, 2.6, 2, 9)))
    m.shift(churn)
    keep = [i for i, f in enumerate(m.f) if max(m.v[k][1] for k in f) > .03]
    m.f, m.uv, m.m, m.s = ([x[i] for i in keep] for x in (m.f, m.uv, m.m, m.s))
    for i, p in enumerate(m.v):
        t = min(1, max(0, .5 + fbm(p, .5, 3, 2) * .9))
        c = mix("#ee8fae", "#ffc4d2", t)
        c = mix(c, "#d4557f", max(0, .55 - abs(fbm(p, .7, 2, 14)) * 6) * .5)  # berry ripple
        m.c[i] = np.append(mix(c, "#f7a3bb", max(0, 1 - p[1] / .5) * .5), 1.0)
    pts = [p for p in m.v if p[1] > 1.4]
    tints = ["#ffd23f", "#58b8d8", "#8fce4a", "#ff7a3c", "#fff4e0", "#9a6ad0"]
    for i in range(44):
        p = pts[g.integers(len(pts))]
        n = unit(v3(p[0], p[1] - 1.8, p[2]))
        d = unit(np.cross(n, g.normal(size=3))) * .24
        m.tube([p - d + n * .03, p + n * .06, p + d + n * .03], .075, "paint", tints[i % 6], tints[i % 6], 9, 6, ends=tints[i % 6])
    for i in range(9):
        a, r = g.uniform(0, TAU), g.uniform(4.6, 7.2)
        c, d = v3(math.cos(a) * r, .10, math.sin(a) * r), v3(math.cos(a * 3), 0, math.sin(a * 3)) * .24
        m.tube([c - d, c, c + d], .075, "paint", tints[i % 6], tints[i % 6], 9, 6, ends=tints[i % 6])

    # Cone: rolled wafer with real lattice relief, pressed rim and a broken bite.
    cone = Mesh(7)
    L, R = 13.6, 3.15

    def lattice(a, y):
        t = y / L
        u, w = a * 5.0, t * 19
        d = min(abs(math.sin(u + w)), abs(math.sin(u - w)))
        return (.05 if t > .97 else 0) + .055 * math.exp(-(d / .30) ** 2)

    def toast(a, y, r, n):
        t = y / L
        d = min(abs(math.sin(a * 5 + t * 19)), abs(math.sin(a * 5 - t * 19)))
        return mix(mix("#a8682e", "#d99b52", min(1, d * 1.5)), "#f0c078", .35 + .5 * n if d < .3 else .1)
    prof = [(.02, 0), (.10, .03)] + [(.10 + (R - .10) * t, L * t) for t in np.linspace(.03, 1, 120)] + [(R - .16, L), (R - .25, L - .4), (R * .6, L - 3)]
    cone.lathe(prof, "wafer", "#cf9450", 150, col_fn=toast, wave=lambda a, y: lattice(a, y) if y < L else 0)
    seam = [v3(math.cos(.1 * t) * (R * t + .13), L * t, math.sin(.1 * t) * (R * t + .13)) for t in np.linspace(.02, 1, 12)]
    cone.tube(seam, [.05, .16], "wafer", "#d99b52", "#a8682e", 9, 20, rough=.15)
    m.add(cone, (12.2, 11.25, -4.1), basis=rot("y", 18) @ rot("z", 126))
    m.bake_ao(.55, 2.2, 16)
    return m


def soda_can():
    """Dented can on its side along z; painted sun-and-leaf bands, no lettering."""
    m = Mesh(3)
    R, L = 3.6, 12.0
    body = [(.001, .55), (1.9, .5), (2.4, .28), (2.7, .02), (2.95, 0), (3.1, .12), (3.3, .55), (3.52, .95), (3.6, 1.3)] + [(3.6, y) for y in np.linspace(1.5, 10.2, 40)] + \
           [(3.58, 10.5), (3.45, 10.85), (3.2, 11.2), (3.0, 11.45), (2.98, 11.6), (3.12, 11.75), (3.14, 11.9), (3.05, 12), (2.94, 11.95), (2.86, 11.6), (2.75, 11.5), (.001, 11.55)]

    def dent(a, y):
        d = math.hypot((a - 1.0) * 3.2, (y - 5.5))
        d2 = math.hypot((a - 3.6) * 3.4, (y - 8.4) * 1.2)
        return -.20 * math.exp(-(d / 1.6) ** 2) + .03 * math.exp(-((d - 2.3) / .5) ** 2) - .13 * math.exp(-(d2 / 1.2) ** 2)

    def paint(a, y, r, n):
        if y < 1.0 or y > 10.7:
            return mix("#cfcac0", "#a7a29a", .5 + n)
        c = rgb("#c23a2c")
        wave = y - 3.3 - .7 * math.sin(a * 2)
        if abs(wave) < .75:
            c = rgb("#f6e3b8")
        elif -1.2 < wave < -.75 or .75 < wave < 1.05:
            c = rgb("#e9a52b")
        q = math.hypot(math.atan2(math.sin(a - 1.9), math.cos(a - 1.9)) * R, y - 7.4)
        ang = math.atan2(y - 7.4, math.atan2(math.sin(a - 1.9), math.cos(a - 1.9)) * R)
        if q < 1.15:
            c = rgb("#f2b632")
        elif q < 1.9 and math.sin(ang * 12) > .15:
            c = rgb("#f6e3b8")
        return mix(c, "#b9b2a6", 1.0 if n > .40 else 0) * (1 + .12 * n)
    can = Mesh(5)
    can.lathe([(r, y) for r, y in body], "paint", "#c23a2c", 120, col_fn=paint, wave=dent)
    can.m = ["metal" if (max(can.v[k][1] for k in f) < 1.0 or min(can.v[k][1] for k in f) > 10.7) else "paint" for f in can.f]
    can.tube([v3(math.cos(k / 20 * TAU) * .55, 11.68, math.sin(k / 20 * TAU) * .95 + .4) for k in range(21)], [.12, .12], "metal", "#d8d3c8", None, 9, 34, flat=.6)
    m.add(can, (0, R - .12, -6), basis=rot("x", 90))
    m.bake_ao(.5, 2.0, 14)
    return m


def pot():
    """Terracotta pot with a rolled rim, chips, crack and salt bloom; soil and a drip saucer."""
    m = Mesh(4)
    prof = [(5.9, 0), (6.4, .02), (6.6, .3)] + [(6.6 + 2.6 * t, .4 + 9.6 * t) for t in np.linspace(0, 1, 34)] + [(9.35, 10.05), (9.9, 10.15), (10.15, 10.4), (10.2, 11), (10.25, 12), (10.2, 12.6), (10.0, 12.95), (9.6, 13.05), (9.25, 12.9), (9.1, 12.4), (9.0, 11.6)]

    def chip(a, y):
        w = .012 * math.sin(a * 3 + y) + .010 * fbm(v3(math.cos(a) * 3, y * .5, math.sin(a) * 3), 1, 3)
        for a0, y0, s in ((1.0, 12.9, .9), (4.4, 12.8, .6), (2.5, 10.2, .5), (5.6, 12.9, .5)):
            d = math.hypot(math.atan2(math.sin(a - a0), math.cos(a - a0)) * 9, y - y0) / s
            w -= .09 * max(0, 1 - d) ** .6
        crack = abs(math.atan2(math.sin(a - .3 - .05 * math.sin(y * 2.1)), math.cos(a - .3 - .05 * math.sin(y * 2.1))))
        return w - (.03 if crack < .012 and y > 4 else 0)

    def tint(a, y, r, n):
        c = mix("#a4522e", "#cf7a48", min(1, max(0, .5 + n * 1.2)))
        bloom = max(0, fbm(v3(math.cos(a) * 4, y * .35, math.sin(a) * 4), .6, 3, 5)) * 1.3
        return mix(mix(c, "#ecc9a6", min(.6, bloom)), "#5d5a34", max(0, 1 - y / 2.6) * .7)
    m.lathe(prof, "clay", "#b8663c", 150, col_fn=tint, wave=chip)
    m.lathe([(9.1, 11.7), (7, 12.0), (4, 12.2), (.001, 12.35)], "soil", "#4a3322", 60, rough=.7)
    m.bake_ao(.6, 3.0, 14)
    return m


def picket(seed, top):
    m = Mesh(seed)
    m.plank((0, -4, 0), (0, top, 0), 10.5, 2.0, "wood_far", "#a08a78", "#66564c", v3(0, 0, 1), .014, 6, .25, .06, point=11)
    return m


def rail():
    m = Mesh(2)
    m.plank((-60, 0, 0), (60, 0, 0), 9, 3.0, "wood_far", "#7a685a", "#54473e", UP, .01, 5, .2, .06)
    return m


def grown(m, k):
    """Modelled small, delivered at true size."""
    m.v = [p * k for p in m.v]
    return m


def paver(seed, w, d, h, col, col2):
    """Weathered concrete: chipped front edge, pitted top. Front faces +z, top at y h."""
    m = Mesh(seed)
    nx, prof = 40, [(0.0, 0.0), (0, .35), (0, .72), (-.004, .90), (-.020, .985), (-.06, 1.0), (-.2, 1.0), (-.45, 1.0), (-.75, 1.0), (-1, 1.0)]

    def pt(u, v):
        i = min(len(prof) - 2, int(v * (len(prof) - 1))); f = v * (len(prof) - 1) - i
        z = (prof[i][0] * (1 - f) + prof[i + 1][0] * f) * d
        y = (prof[i][1] * (1 - f) + prof[i + 1][1] * f) * h
        x = (u - .5) * w
        q = v3(x, y, z)
        edge = math.exp(-((y - h) ** 2 + z ** 2) / 2.2)
        chip = max(0, fbm(v3(x * .22, 0, seed), 1, 3) - .12) * 5.5 * edge
        rough = .16 * fbm(q, .55, 3, seed)
        corner = .5 * max(0, abs(u - .5) * 2 - .985) / .015
        return q + v3(-corner * np.sign(u - .5), -chip * .7 + (rough if y >= h * .98 else 0) - corner * (y > h * .9), -chip + (rough if y < h * .98 else 0))

    def tint(u, v):
        p = pt(u, v)
        c = mix(col, col2, min(1, max(0, .5 + .5 * fbm(p, .5, 4, seed))))
        c = mix(c, "#6b7040", max(0, 1 - p[1] / 3.5) * .7)
        return np.append(mix(c, "#54504a", max(0, fbm(p, 1.1, 2, seed + 9) - .25) * .8), 1.0)
    m.sheet(pt, nx * 2 + 1, 64, "stone", tint, lambda u, v: (u * w * .3, v * (d + h) * .3))
    for sd in (-1, 1):
        ring = [v3(sd * w / 2, 0, 0), v3(sd * w / 2, h - .3, 0), v3(sd * w / 2, h - .3, -d), v3(sd * w / 2, 0, -d)]
        m.fan(ring if sd > 0 else ring[::-1], np.mean(ring, axis=0), rgb(col2), "stone")
    m.bake_ao(.5, 3.0, 10)
    return m


def brick(seed):
    """Edging brick, 21.5 long, bedded so 8 stand clear of the lawn."""
    m = Mesh(seed)
    c = [("#b0583c", "#7c3a2c"), ("#a86044", "#6e4034"), ("#c07a56", "#8a4a38")][seed % 3]
    m.plank((-10.6, 3.0, 0), (10.6, 3.0, 0), 10.2, 10.0, "clay", *c, UP, .012, 16, .09, .16)
    m.shift(lambda p: p + unit(p - v3(p[0], 3, 0)) * (.22 * fbm(p, .5, 3, seed) - .5 * max(0, fbm(p, .3, 2, seed + 5) - .28)))
    m.bake_ao(.5, 2.0, 10)
    return m


def box(m, lo, hi, mat, col, bevel=.12):
    lo, hi = np.asarray(lo, float), np.asarray(hi, float)
    s = hi - lo
    ax = int(np.argmax(s))
    e = np.zeros(3); e[ax] = 1
    o = [i for i in range(3) if i != ax]
    up = np.zeros(3); up[o[1]] = 1
    a, b = (lo + hi) / 2, (lo + hi) / 2
    a = a - e * s[ax] / 2; b = b + e * s[ax] / 2
    side = np.cross(e, up)
    w = abs(s @ np.abs(side))
    m.plank(a, b, w, s[o[1]], mat, col, None, up, .004, 5, bevel, .16)


def house():
    """Weatherboard house with porch, warm windows, gutters and shingled roof. Front faces +z at z 0; origin at x of the front door."""
    m = Mesh(6)
    g = m.rng
    x0, x1, h = -29, 87, 40  # world -58..58 once placed at x -29
    # Boards, each slightly tilted like real lap siding.
    box(m, (x0, 1, -1.5), (x1, h, .0), "plaster", "#8a6f50")
    y = 3.0
    while y < h:
        for a, b in ((x0, 18), (18, 45), (45, x1)):
            if a == 45 and False:
                continue
            c = mix("#d8b98c", "#c6a273", g.random())
            pos = [[v3(a, y, .30), v3(b, y, .30)], [v3(a, y + .25, .42), v3(b, y + .25, .42)], [v3(a, y + 2.1, .06), v3(b, y + 2.1, .06)]]
            m.grid(pos, [[(p[0] * .08, p[1] * .16 + y) for p in r] for r in pos], [[c * .55, c * .55], [c, c], [c * .92, c * .92]], "plaster", smooth=False)
        y += 2.05
    box(m, (x0 - .5, 0, -1), (x1 + .5, 3.1, 1.0), "stone", "#8c857c")
    for x in (x0, 18, 45, x1):
        box(m, (x - .8, 3, -.2), (x + .8, h, .9), "plaster", "#f0e3c8")
    # Roof: overhang, fascia, gutter and shingle courses.
    box(m, (x0 - 3, h - .8, -1), (x1 + 3, h + .9, 4.6), "plaster", "#efe0c4")
    m.tube([v3(x0 - 3.2, h + .5, 4.9), v3(x1 + 3.2, h + .2, 4.9)], .62, "metal", "#cbbfae", None, 12, 8)
    for i in range(15):
        yy, zz = h + .7 + i * 1.02, 4.8 - i * 1.55
        c = mix("#7a4c48", "#5a3a40", g.random())
        pos = [[v3(x, yy - .35, zz) for x in np.linspace(x0 - 3.5, x1 + 3.5, 60)], [v3(x, yy + (.12 if k % 2 else .0), zz + .1) for k, x in enumerate(np.linspace(x0 - 3.5, x1 + 3.5, 60))],
               [v3(x, yy + 1.1, zz - 1.7) for x in np.linspace(x0 - 3.5, x1 + 3.5, 60)]]
        tone = [c * g.uniform(.8, 1.15) for _ in range(60)]
        m.grid(pos, [[(p[0] * .2, p[2] * .2) for p in r] for r in pos], [[t * .4 for t in tone], tone, tone], "plaster", smooth=False)
    for x in (x0 + 1, x1 - 1):
        m.tube([v3(x, h, 4.8), v3(x, h - 2.4, 1.6), v3(x, 2, 1.5), v3(x, .8, 3)], .5, "metal", "#cbbfae", None, 12, 14)
    # Front door under a small porch.
    box(m, (-6.2, 3, .3), (6.2, 26, .9), "plaster", "#f0e3c8")
    box(m, (-4.6, 3.4, .8), (4.6, 24.3, 1.3), "paint", "#9c3f34")
    for yy in (5.0, 14.5):
        for xx in (-2.2, 2.2):
            box(m, (xx - 1.6, yy, 1.2), (xx + 1.6, yy + 7.6, 1.55), "paint", "#b04c3e")
    m.blob((3.7, 12.5, 1.9), (.45, .45, .45), "metal", "#e0b860", None, 14, 9, 0)
    for i in range(3):
        box(m, (-9 - i, 0 + (2 - i) * 1.05, 1.0 + i * 2.2), (9 + i, 1.05 + (2 - i) * 1.05, 5.2 + i * 2.2), "stone", "#a39b90")
    for x in (-8.2, 8.2):
        box(m, (x - .7, 3, 4.4), (x + .7, 27.5, 5.8), "plaster", "#f0e3c8")
    pos = [[v3(-10.5, 27.5, 7.4), v3(10.5, 27.5, 7.4)], [v3(-10.5, 28.4, 7.4), v3(10.5, 28.4, 7.4)], [v3(-9.2, 33, .5), v3(9.2, 33, .5)]]
    m.grid(pos, [[(0, 0), (1, 0)], [(0, .2), (1, .2)], [(0, 1), (1, 1)]], [[rgb("#efe0c4")] * 2, [rgb("#7a4c48")] * 2, [rgb("#6a4246")] * 2], "plaster", smooth=False)
    m.grid([[v3(10.5, 27.5, 7.4), v3(-10.5, 27.5, 7.4)], [v3(10.5, 27.4, .5), v3(-10.5, 27.4, .5)]][::-1], [[(0, 0), (1, 0)], [(0, 1), (1, 1)]], [[rgb("#b89f80")] * 2] * 2, "plaster", smooth=False)
    for x, w, lit in ((-19, 5.2, 1), (19 + 8.5, 5.0, 0), (76, 4.6, 1)):
        sash(m, x, 21, w, 6.2, lit)
    # Garage: x 60 in this frame is world 31.
    box(m, (41.4, 3, .3), (78.6, 27, .9), "plaster", "#f0e3c8")
    for i in range(5):
        for j in range(4):
            x, yy = 43.2 + j * 8.6, 1.6 + i * 4.8
            box(m, (x - .5, yy - .2, .8), (x + 8.0, yy + 4.5, 1.15), "paint", "#e6d5b4")
            if i < 4:
                box(m, (x + .6, yy + .9, 1.05), (x + 6.9, yy + 3.4, 1.45), "paint", "#f2e4c8")
            else:
                m.grid([[v3(x + .5, yy + .7, 1.2), v3(x + 7, yy + .7, 1.2)], [v3(x + .5, yy + 3.6, 1.2), v3(x + 7, yy + 3.6, 1.2)]], [[(0, 0), (1, 0)], [(0, 1), (1, 1)]], [[rgb("#ffb75a")] * 2] * 2, "window")
    box(m, (57, 1.9, 1.3), (63, 2.4, 2.0), "metal", "#b9b0a2")
    # Porch lamp
    m.blob((11.5, 20, 2.4), (.9, 1.4, .9), "window", "#ffcf80", None, 14, 10, 0)
    m.lathe([(.4, 21.3), (1.3, 21.2), (1.2, 21.6), (.3, 22.4), (.001, 22.6)], "metal", "#4a4038", 16, (11.5, 0, 2.4))
    m.bake_ao(.55, 5.0, 14)
    return m


def sash(m, x, y, w, h, lit):
    box(m, (x - w - 1, y - h - 1, .3), (x + w + 1, y + h + 1, .85), "plaster", "#f4e8ce")
    c0, c1 = ("#ffc468", "#ff9a3c") if lit else ("#8f9fc4", "#5a6a94")
    m.grid([[v3(x - w, y - h, .95), v3(x + w, y - h, .95)], [v3(x - w, y + h, .95), v3(x + w, y + h, .95)]], [[(0, 0), (1, 0)], [(0, 1), (1, 1)]], [[rgb(c1)] * 2, [rgb(c0)] * 2], "window" if lit else "paint")
    for k in (-1, 0, 1):
        box(m, (x + k * w - .22, y - h, .9), (x + k * w + .22, y + h, 1.3), "plaster", "#f4e8ce")
    for k in (-1, 0, 1):
        box(m, (x - w, y + k * h - .25, .9), (x + w, y + k * h + .25, 1.35), "plaster", "#f4e8ce")
    box(m, (x - w - 1.6, y - h - 1.8, .3), (x + w + 1.6, y - h - 1, 2.0), "plaster", "#efe0c4")


def leaf_cloud(m, centre, radii, n, size, cols, bark=True):
    """Shell of single leaves around a lumpy crown."""
    g = m.rng
    for _ in range(n):
        d = unit(g.normal(size=3))
        d[1] = abs(d[1]) * .9 - .25 if g.random() < .8 else d[1]
        p = centre + d * radii * (g.uniform(.72, 1.05) + .22 * fbm(d, 1.6, 2, centre[0]))
        nrm = unit(d + g.normal(size=3) * .55)
        s = unit(np.cross(nrm, g.normal(size=3)))
        t = np.cross(nrm, s)
        L = size * g.uniform(.7, 1.3)
        k = len(m.v)
        c = mix(cols[0], cols[1], min(1, max(0, .5 + .5 * d[1] + g.uniform(-.3, .3))))
        c = mix(c, cols[2], max(0, g.uniform(-.8, 1)) * .8)
        m.v += [p - t * L * .5, p + s * L * .30 + nrm * L * .06, p + t * L * .55, p - s * L * .30 + nrm * L * .06]
        m.c += [np.append(c * q, 1.0) for q in (.8, .95, 1.05, .95)]
        for f in ((k, k + 1, k + 2), (k, k + 2, k + 3)):
            m.f.append(f); m.uv.append([(.985, .02)] * 3); m.m.append("plant"); m.s.append(True)


def crown(m, blobs, cols, leaf, n):
    """Merged soft masses with a fringe of small leaves; reads as foliage through haze."""
    base = Mesh(3)
    for c, r in blobs:
        base.blob(c, r, "plant", seg=16, rings=10, rough=.25)
    lo, hi = min(c[1] - r[1] for c, r in blobs), max(c[1] + r[1] for c, r in blobs)
    size = max(r[0] for _, r in blobs)
    k = remeshed(base, size * .16, 2, "plant")
    k.shift(lambda p: p + unit(p - v3(0, (lo + hi) * .5, 0)) * size * (.20 * fbm(p, 2.2 / size, 3, 4) + .10 * fbm(p, 6 / size, 2, 9)))
    for i, p in enumerate(k.v):
        t = (p[1] - lo) / (hi - lo)
        c = mix(mix(cols[0], "#2c2a30", .35), cols[1], min(1, max(0, t * .9 + .7 * fbm(p, 4 / size, 3, 2))))
        k.c[i] = np.append(mix(c, cols[2], max(0, fbm(p, 1.2 / size, 2, 6)) * 1.2), 1.0)
    m.add(k)
    for c, r in blobs:
        leaf_cloud(m, np.asarray(c, float), np.asarray(r, float) * 1.04, n, leaf, cols)


def tree(seed, h, r, cols):
    m = Mesh(seed)
    g = m.rng
    root_limb(m, [v3(0, -2, 0), v3(1, h * .25, .5), v3(-.5, h * .5, 0), v3(.5, h * .75, 0)], [h * .055, h * .042, h * .034, h * .02], seed, 16, 24, "#7a5a50", "#40303a")
    blobs = [((0, h * .95, 0), (r * .55, r * .44, r * .55))]
    for i in range(9):
        a = i / 9 * TAU + g.uniform(-.3, .3)
        q = v3(math.cos(a) * r * g.uniform(.35, .72), h * g.uniform(.52, .92), math.sin(a) * r * g.uniform(.35, .72))
        m.tube([v3(0, h * .40, 0), q * .6 + v3(0, h * .2, 0), q], [h * .02, h * .012, h * .005], "bark", "#7a5a50", "#40303a", 7, 7, rough=.2)
        blobs.append((q, (r * g.uniform(.34, .48), r * g.uniform(.26, .36), r * g.uniform(.34, .48))))
    crown(m, blobs, cols, r * .042, 420)
    return m


def shrub(seed, h, r, cols, n=4600):
    """A loose mound of many small leaves: a small dark heart for depth, lumpy
    boughs that leave gaps between them, and sprigs breaking the outline."""
    m = Mesh(seed)
    g = m.rng
    boughs = [((0, h * .55, 0), (r * .66, h * .44, r * .66)), ((0, h * .22, 0), (r * .72, h * .30, r * .72))]
    for i in range(10):
        a = i / 10 * TAU + g.uniform(-.35, .35)
        out = g.uniform(.42, .75)
        boughs.append(((math.cos(a) * r * out, h * g.uniform(.16, .70), math.sin(a) * r * out),
                       (r * g.uniform(.34, .48), h * g.uniform(.22, .34), r * g.uniform(.34, .48))))
    for c, rad in boughs:
        m.blob(c, tuple(x * .78 for x in rad), "plant", mix(cols[0], "#1c2420", .55), seg=12, rings=8, rough=.4)
        leaf_cloud(m, np.asarray(c, float), np.asarray(rad, float) * 1.05, n // len(boughs), r * .105, cols)
    for i in range(14):
        a = g.uniform(0, TAU)
        tip = np.asarray((math.cos(a) * r * g.uniform(.9, 1.15), h * g.uniform(.25, 1.0), math.sin(a) * r * g.uniform(.9, 1.15)), float)
        leaf_cloud(m, tip, np.asarray((r * .13, h * .09, r * .13), float), 16, r * .075, cols)
    return m


if __name__ == "__main__":
    export("landmarks", {"ice_cream": grown(ice_cream(), .82), "soda_can": soda_can(), "pot": pot()})
    H, T = 9.3, 9.0  # house and trees are modelled at a tenth and scaled to centimetres here
    export("backdrop", {"picket_a": picket(2, 93), "picket_b": picket(5, 97), "picket_c": picket(7, 90), "rail": rail(), "house": grown(house(), H),
                        "tree_green": grown(tree(11, 46, 24, ("#4e7434", "#8fb04a", "#c8c25a")), T), "tree_gold": grown(tree(14, 40, 21, ("#a85a28", "#e0983c", "#f0c258")), T), "tree_red": grown(tree(17, 36, 18, ("#8a3030", "#cc5a38", "#e88a48")), T),
                        "shrub": grown(shrub(21, 11, 8, ("#3f6a3a", "#7fa548", "#b8c25a")), 7), "shrub_mauve": grown(shrub(23, 9, 7, ("#6a4470", "#b070a0", "#e0a0b8")), 7.5)})
    export("edging", {"paver_a": paver(3, 44.6, 44.6, 9.5, "#c4ad8c", "#93806a"), "paver_b": paver(8, 44.6, 44.6, 9.2, "#cbb290", "#9c8768"), "step": paver(12, 60, 32, 14.5, "#b8a68e", "#857660"),
                      "brick_a": brick(3), "brick_b": brick(4), "brick_c": brick(5)})
