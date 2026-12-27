"""The outer meadow: turf, arching and seeding grasses, meadow flowers, garden shrubs.
Run: /opt/anttools/venv/bin/python tools/assets/environment/meadow.py"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from foliage import *

GREENS = (("#33521d", "#86ac45"), ("#3c5c22", "#a3bf50"), ("#2f5528", "#6f9f52"), ("#4c5f22", "#c0c763"))


def sward(seed, n, h, w, spread, segs, bend=(.2, .9), dry=.12, crowd=.6):
    """A tuft whose blades fan out from a crowded heart, tallest in the middle."""
    m = Mesh(seed)
    g = m.rng
    for _ in range(n):
        a, k = g.uniform(0, TAU), g.random() ** crowd
        r = spread * k
        lo, hi = GREENS[g.choice(4, p=(.4, .3, .2, .1))]
        blade(m, v3(r * math.cos(a), -.08, r * math.sin(a)), math.pi / 2 - a + g.normal() * .7, h * g.uniform(.55, 1.05) * (1.1 - .45 * k),
              w * g.uniform(.7, 1.25), g.uniform(*bend) * (.5 + .7 * k), lo, hi, segs, g.uniform(-.9, .9), dry=1.0 if g.random() < dry else 0)
    return m


def seeding(seed, n, h, spread, plume):
    """Flowering culms above a skirt of blades: a dense brush, or an open nodding plume."""
    m = sward(seed, n * 4, h * .55, .13, spread, 6)
    g = m.rng
    for i in range(n):
        a, r = g.uniform(0, TAU), spread * .6 * math.sqrt(g.random())
        hh, out = h * g.uniform(.8, 1.1), g.uniform(.08, .24)
        foot = v3(r * math.cos(a), -.05, r * math.sin(a))
        d = v3(math.cos(a), 0, math.sin(a))
        path = curve([foot, foot + UP * hh * .55 + d * hh * out * .3, foot + UP * hh + d * hh * out], 40)
        stem(m, [path[0], path[20], path[39]], .045, .022, 6, 10, "#a8a758", "#59752c")
        tone = g.random()
        lo, hi = mix("#7c6a4c", "#8c5a5e", tone), mix("#d9c48c", "#d8a59c", tone)
        for k in range(130 if plume else 170):
            t = g.uniform(.70, 1.0) if plume else g.uniform(.80, 1.0)
            p = path[min(39, int(t * 39))]
            q = g.uniform(0, TAU)
            side = v3(math.cos(q), 0, math.sin(q))
            f = (t - .70) / .30 if plume else (t - .80) / .20
            reach = (1.05 * (1 - f) ** .8 + .10) * g.uniform(.3, 1) if plume else .17 * math.sin(min(1, f * .92 + .1) * math.pi) ** .5
            at = p + side * reach + UP * (reach * .35)
            L = .20 if plume else .26
            up = unit(side * (.55 if plume else .7) + UP)
            s = unit(np.cross(up, side + v3(.01, .02, 0))) * L * (.20 if plume else .15)
            b = len(m.v)
            m.v += [at - up * L * .3, at + s, at + up * L * .7, at - s]
            m.c += [np.append(c, .75) for c in (rgb(lo) if isinstance(lo, str) else lo, mix(lo, hi, .6), hi, mix(lo, hi, .6))]
            m.f.append((b, b + 1, b + 2, b + 3)); m.uv.append([NEUTRAL] * 4); m.m.append("plant"); m.s.append(True)
            if plume and k % 6 == 0:
                m.tube([p - UP * .1, at], [.010, .005], "plant", "#b9a565", None, 3, 3, caps=False, alpha=.4)
    return m


def clover_bloom(seed, h, col0, col1, n=3):
    """White or red clover in flower: a ball of small standing florets, browned at its skirt."""
    m = Mesh(seed)
    g = m.rng
    m.add(clover_patch(seed + 5, 5, h * .25, h * .6, .55, .9, 8, 4))
    for i in range(n):
        a, r = g.uniform(0, TAU), .75 * math.sqrt(g.random())
        foot, hh = v3(r * math.cos(a), -.05, r * math.sin(a)), h * g.uniform(.72, 1.08)
        top = foot + v3(math.cos(a) * hh * .14, hh, math.sin(a) * hh * .14)
        stem(m, [foot, foot + UP * hh * .5, top], .05, .038, 7, 8)
        m.blob(top + UP * .28, (.24, .26, .24), "plant", "#8fa553", None, 10, 7, .05, alpha=.4)
        for k in range(74):
            y = 1 - 1.72 * (k + .5) / 74
            q = k * 2.39996 + g.normal() * .08
            s = math.sqrt(max(0, 1 - y * y))
            d = v3(math.cos(q) * s, y, math.sin(q) * s)
            up = unit(d + UP * (.55 if y > -.35 else -.7))
            L = .46 * g.uniform(.88, 1.1)
            p = top + UP * .28 + d * .20
            side = unit(np.cross(up, d + v3(.013, .02, .01)))
            out = unit(np.cross(side, up))
            fade = max(0, -.25 - y) * 1.3
            c0, c1 = mix(col0, "#7d6240", fade), mix(col1, "#b08a5a", fade)

            def pt(u, v):
                x = (u - .5) * 2 * .072 * math.sin(min(1, v * .8 + .24) * math.pi) ** .6
                return p + up * L * v + side * x + out * (.05 * v - abs(x) * .7)
            m.sheet(pt, 3, 4, "plant", lambda u, v: np.append(mix(c0, c1, v ** .7), .95), flat_uv)
    return m


def buttercup(seed, h, col0="#e09a16", col1="#ffd83c", heads=4, L=.72):
    """Loose cups on branching stems, over cut leaves."""
    m = Mesh(seed)
    g = m.rng
    m.add(rosette(seed + 3, 7, h * .24, .13, ("#3f6a2c", "#84ac48", "#bcd070"), (.4, 1.0)))
    for i in range(heads):
        a = i * TAU / heads + g.uniform(-.5, .5)
        hh, out = h * g.uniform(.65, 1.05), h * g.uniform(.10, .26)
        top = v3(math.cos(a) * out, hh, math.sin(a) * out)
        stem(m, [v3(0, -.05, 0), v3(math.cos(a) * out * .3, hh * .55, math.sin(a) * out * .3), top], .055, .032, 7, 9)
        for ring in range(2):
            n = 5
            for k in range(n):
                yaw = (k + .5 * ring) * TAU / n + a
                cy, sy = math.cos(yaw), math.sin(yaw)
                size = L * (1 - .1 * ring) * g.uniform(.94, 1.05)

                def pt(u, v):
                    x = (u - .5) * 2 * size * .50 * math.sin(min(1, v * .72 + .16) * math.pi) ** .55
                    r = size * .92 * math.sin(v * 1.35)
                    y = size * (.62 * v ** 2.1 + .22 * v) + abs(x) ** 2 * .5
                    return top + v3(x * cy + r * sy, y + .02 * ring, -x * sy + r * cy)
                m.sheet(pt, 7, 8, "plant", lambda u, v: np.append(mix(col0, col1, v ** .5) * (1 - .06 * abs(math.sin(u * 14))), .95), flat_uv)
        m.blob(top + UP * .10, (.13, .11, .13), "plant", "#a8b23a", "#7c8c2c", 10, 7, .1)
        for k in range(26):
            q = k * 2.4
            d = v3(math.cos(q) * .24, .20 + .06 * math.sin(k), math.sin(q) * .24)
            m.tube([top + UP * .05, top + d], [.008, .012], "plant", "#f0b428", None, 4, 3, alpha=.95)
    return m


def fescue_far(seed):
    """What the meadow is made of past sixty centimetres: the same tuft, fewer folds."""
    return sward(seed, 22, 5.2, .15, 1.9, 3, (.25, 1.0), .16)


def leaf_shell(m, c, r, n, L, cols, flower=None):
    """Whole pointed leaves, folded at the midrib and hanging outward like shingles."""
    g = m.rng
    for i in range(n):
        y = 1 - 1.55 * (i + .5) / n
        q = i * 2.39996 + g.normal() * .3
        s = math.sqrt(max(0, 1 - y * y))
        d = unit(v3(math.cos(q) * s, y, math.sin(q) * s) + g.normal(size=3) * .10)
        lump = 1 + .16 * fbm(d, 2.1, 3, c[0]) + g.uniform(-.13, .05)
        p = c + d * r * lump
        up = unit(d * r[::-1] * .2 + d + UP * .25)
        out = unit(d * v3(1, .15, 1) + v3(0, -.35 + .5 * max(0, d[1]), 0) + g.normal(size=3) * .28)
        side = unit(np.cross(out, up))
        up = unit(np.cross(side, out))
        size, k = L * g.uniform(.65, 1.2), g.random()
        depth = min(1, max(0, (lump - .82) * 3.4))
        c0 = mix(cols[0], cols[1], min(1, .25 + .6 * k)) * (.50 + .50 * depth)
        c1 = mix(cols[1], cols[2], k ** 2 * .9) * (.62 + .38 * depth)

        def pt(u, v):
            x = (u - .5) * 2 * size * .27 * math.sin(min(1, v * .93 + .05) * math.pi) ** .7
            return p + out * size * (v - .2) + side * x + up * (abs(x) * .55 - .22 * size * v * v)
        m.sheet(pt, 5, 6, "plant", lambda u, v: np.append(mix(c0, c1, v ** .7) * (1.12 if u == .5 else 1), .8), lambda u, v: (0.5 + (0.12 + u * .76) * 0.5, v * .98 + .01))
        if flower and g.random() < flower[2] and d[1] > -.2:
            head(m, p + d * size * .5, unit(d + UP * .25), size * 1.15, flower)


def head(m, at, axis, R, flower):
    """Hydrangea mophead: four-petalled florets tiled over a dome."""
    g = m.rng
    a0 = unit(np.cross(axis, v3(.3, .1, .9)))
    b0 = np.cross(axis, a0)
    blue = g.random()
    m.blob(at, (R * .55, R * .5, R * .55), "plant", mix(flower[0], "#3c4a2c", .5), None, 8, 6, .1, alpha=.4)
    n = 64
    for i in range(n):
        y = 1 - 1.15 * (i + .5) / n
        s, q = math.sqrt(1 - y * y), i * 2.39996
        d = unit(axis * y + (a0 * math.cos(q) + b0 * math.sin(q)) * s + g.normal(size=3) * .05)
        p = at + d * R * g.uniform(.60, .74)
        d = unit(d + g.normal(size=3) * .22)
        t = unit(np.cross(d, a0 + axis * .3)); w = np.cross(d, t)
        c = mix(mix(flower[0], flower[1], .35 + .65 * g.random()), "#c9b4e8", blue * .5) * (.80 + .20 * max(0, y))
        spin, f = g.uniform(0, TAU), R * g.uniform(.20, .25)
        for k in range(4):
            e = spin + k * TAU / 4
            o, z = t * math.cos(e) + w * math.sin(e), w * math.cos(e) - t * math.sin(e)
            b = len(m.v)
            lift = d * f * (.05 + .05 * (k % 2))
            m.v += [p] + [p + o * f * x + z * f * u + d * f * h + lift for x, u, h in ((.45, .46, .12), (.88, .40, .05), (1.06, 0, -.04), (.88, -.40, .05), (.45, -.46, .12))]
            m.c += [np.append(c * v, .95) for v in (.70, .92, 1.02, 1.05, 1.02, .92)]
            m.f.append(tuple(range(b, b + 6))); m.uv.append([NEUTRAL] * 6); m.m.append("plant"); m.s.append(True)


def bush(seed, h, r, cols, L, n, flower=None):
    """A clipped garden shrub at true size, built of lobes of real leaves over a dark heart."""
    m = Mesh(seed)
    g = m.rng
    lobes = [(v3(0, h * .56, 0), v3(r * .66, h * .44, r * .66))]
    for i in range(7):
        a = i / 7 * TAU + g.uniform(-.3, .3)
        lobes.append((v3(math.cos(a) * r * .56, h * g.uniform(.26, .5), math.sin(a) * r * .56), v3(r * g.uniform(.36, .48), h * g.uniform(.26, .36), r * g.uniform(.36, .48))))
    for c, e in lobes:
        # A dim inner layer closes the gaps, so nobody sees through to the core.
        m.blob(c, tuple(e * .62), "plant", mix(cols[0], "#16220f", .5), None, 14, 10, .2, alpha=.05)
        leaf_shell(m, c, e * .80, n // len(lobes) // 2, L * 1.15, (mix(cols[0], "#16220f", .35), cols[0], cols[1]))
        leaf_shell(m, c, e, n // len(lobes), L, cols, flower)
    return m


if __name__ == "__main__":
    out = {
        "turf_a": sward(201, 46, 2.3, .085, 1.7, 5, (.3, 1.2), .10, .5), "turf_b": sward(202, 38, 3.2, .095, 1.6, 6, (.3, 1.1), .14, .5),
        "tall_a": sward(203, 30, 8.4, .17, 1.7, 9), "tall_b": sward(204, 24, 6.4, .20, 1.5, 8, (.3, 1.1), .2), "tall_c": sward(205, 34, 10.5, .15, 1.9, 10, (.35, 1.0), .16),
        "brush": seeding(206, 5, 12.5, 1.2, False), "plume": seeding(207, 5, 14.0, 1.3, True),
        "bloom_white": clover_bloom(208, 5.2, "#c9d49a", "#fffaf0"), "bloom_red": clover_bloom(209, 6.4, "#b45a86", "#f0a0c4"),
        "buttercup": buttercup(210, 8.2), "speedwell": buttercup(211, 4.6, "#e8ecff", "#5c78e0", 6, .40),
        "meadow_far": fescue_far(212), "tall_far": sward(213, 20, 9.4, .19, 1.8, 4, (.3, 1.0), .22),
        "bush_green": bush(214, 72, 56, ("#2f5524", "#6b9a3c", "#bccf62"), 6.0, 6800),
        "bush_mauve": bush(215, 66, 54, ("#2f5524", "#5c8c3c", "#a6c25c"), 8.0, 4000, ("#cf6aa8", "#f6bcd8", .080)),
    }
    export("meadow", out)
