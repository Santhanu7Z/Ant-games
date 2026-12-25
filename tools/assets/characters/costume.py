"""Clothing, tools and colony-specific details added on top of a Body."""
import numpy as np
from sculpt import *
from body import lr


def cloth_paint(col, seed=0, stripe=None):
    def f(uv):
        p = np.column_stack([uv * 3, np.full(len(uv), seed * 1.7)])
        k = 1 + 0.12 * noise(p, 2.2, seed) + 0.05 * noise(p, 9, seed)
        c = np.tile(col, (len(uv), 1)) * k[:, None]
        return c if stripe is None else stripe(c, uv)
    return f


def chain(names, ts):
    """Weights along v for a hanging cloth: names[i] takes over at ts[i]."""
    def f(uv, _p):
        t, out = uv[:, 1], []
        rest = np.ones(len(t))
        for i in range(len(names) - 1, 0, -1):
            w = smooth(ts[i] - 0.14, ts[i] + 0.14, t) * rest
            out.append((names[i], w))
            rest = rest - w
        return out + [(names[0], rest)]
    return f


def roll(body, centre, radius, thick, colour, bone="chest", folds=3, pinch=0.45, dip=0.02, seed=0, sides=14, n=40, twist=2.0, kind=CLOTH):
    """A soft rolled band around the body, gathered towards the front knot."""
    th = np.linspace(0, 2 * np.pi, n + 1)
    ph = np.linspace(0, 2 * np.pi, sides + 1)
    v, uv = [], []
    for a in th:
        # a = 0 is the front (-Z).
        out = vec(np.sin(a), 0, -np.cos(a))
        front = np.exp(-(min(a, 2 * np.pi - a) / 0.42) ** 2)
        k = 1 - pinch * front
        c = centre + out * [radius[0], 0, radius[1]] + vec(0, -dip * (1 + np.cos(a)) / 2, 0)
        lump = 1 + 0.10 * np.sin(a * 5 + seed) + 0.06 * np.sin(a * 11 + 2 * seed)
        for b in ph:
            f = 1 + 0.17 * (np.abs(np.sin((b * folds + a * twist * np.sign(np.pi - a)) / 2)) - 0.6) * (1 + front)
            v.append(c + out * np.cos(b) * thick[0] * k * lump * f + vec(0, np.sin(b) * thick[1] * k * lump * f, 0))
            crease = np.abs(np.sin((b * folds + a * twist * np.sign(np.pi - a)) / 2))
            uv.append((a, crease))
    v, uv = np.array(v), np.array(uv)
    w, f = sides + 1, []
    for i in range(n):
        for j in range(sides):
            a, b = i * w + j, i * w + j + 1
            f += [(a, a + w, b), (b, a + w, b + w)]
    f = np.array(f)
    c0 = np.repeat(np.array([v[i * w:(i + 1) * w].mean(0) for i in range(n)]), sides * 2, axis=0)
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    if ((v[f].mean(1) - c0) * fn).sum() < 0:
        f = f[:, ::-1]
    col = colour * (1 + 0.08 * noise(v, 25, seed))[:, None]
    p = Part(v, f, grid_normals(v, f), col, kind, bone)
    p.c[:, 3] = 0.35 + 0.65 * smooth(0.0, 0.5, uv[:, 1])
    p.suv = np.stack([np.repeat(th, w) * radius[0], np.tile(ph, n + 1) * thick[1]], 1)
    body.body.append(p)
    return p


def knot(body, c, r, colour, bone="chest"):
    def f(p):
        q = p - c
        d = ellipsoid(p, c, np.asarray(r))
        for x in (-0.35, 0.35):
            d = groove(d, q[:, 0] - x * r[0] - 0.25 * q[:, 1] * np.sign(x), 0.0035, 0.0035)
        return d
    body.body.append(sculpt(f, c - np.asarray(r) - 0.01, c + np.asarray(r) + 0.01, 0.006, 420, colour, CLOTH, bone, ao=0.02))


def tail(body, root, tip, width, colour, names, ts, out=vec(0, 0, -1), curl=0.02, seed=0, point=True, thick=0.009):
    """A pointed, creased cloth end hanging from a knot."""
    root, tip = np.asarray(root, float), np.asarray(tip, float)
    along = tip - root
    across = np.cross(along, out)
    across /= np.linalg.norm(across)

    def f(u, v):
        s = u * 2 - 1
        w = width * (0.30 + 0.95 * np.sin(np.minimum(v * 1.25 + 0.12, 1.0) * np.pi / 2) ** 1.2)
        if point:
            w = w * np.clip((1.02 - v) / 0.42, 0, 1) ** 0.75
        bow = 0.45 * width * (1 - s ** 2) * (1 - 0.5 * v)
        fold = 0.10 * width * np.sin(s * 5 + v * 3 + seed) * (1 - 0.6 * v)
        lift = curl * np.sin(v * np.pi * 0.9 + seed * 0.7)
        return root + np.outer(v, along) + np.outer(s * w, across) + np.outer(bow + fold + lift, out)
    body.body.append(sheet(f, 9, 11, thick, cloth_paint(colour, seed), CLOTH, chain(names, ts)))


def drape(body, colour, top_y, bottom_y, half, surf, names, ts, seed=0, point=1.0, thick=0.010, nu=17, nv=12, wrap=1.0, folds=0.010, stripe=None, hem=0.0):
    """Cloth lying over the back. surf(x, y) returns the z it rests on."""
    def f(u, v):
        s = u * 2 - 1
        w = half * ((1 - v) ** point * 0.98 + 0.02) if point else half * (1 + hem * v)
        x = s * w
        y = top_y + (bottom_y - top_y) * v + 0.02 * wrap * s ** 2 * (1 - v)
        if not point:
            y = y - 0.03 * np.cos(s * 9 + seed) * v ** 2 * 0.5
        z = surf(x, y) + 0.012 + folds * np.sin(s * 7.5 + seed) * (0.35 + v) + 0.012 * v
        return np.stack([x, y, z], 1)
    body.body.append(sheet(f, nu, nv, thick, cloth_paint(colour, seed, stripe), CLOTH, chain(names, ts)))


def back_of_thorax(body, pad=0.0):
    s = body.s
    r, ty = s["thorax_r"], s["thorax_y"]

    def surf(x, y):
        k = 1 - (x / (r[0] * 1.35)) ** 2 - ((y - ty) / (r[1] * 1.25)) ** 2
        return r[2] * (0.30 + 0.75 * np.sqrt(np.clip(k, 0, 1))) + pad
    return surf


def neckerchief(body, colour, back=True):
    s = body.s
    ny = body.neck_y
    r = s["thorax_r"]
    k = r[0] / 0.132
    c = vec(0, ny - 0.010, 0)
    roll(body, c, (0.100 * k, 0.088 * k), (0.043 * k, 0.036), colour, seed=1)
    front = c + vec(0, -0.030, -0.120 * k)
    knot(body, front, (0.031, 0.034, 0.026), colour * 1.05)
    for side, x, ln, w in (("_r", 0.050, 0.135, 0.030), ("_l", -0.058, 0.165, 0.036)):
        b1, b2 = "scarf1" + side, "scarf2" + side
        root = front + vec(0.10 * x, -0.018, -0.004)
        tip = root + vec(x, -ln, 0.012)
        body.bone(b1, "chest", root)
        body.bone(b2, b1, root * 0.5 + tip * 0.5)
        tail(body, root, tip, w, colour, (b1, b2), (0, 0.5), seed=2 if x > 0 else 5)
    if back:
        top, bottom = ny + 0.005, ny - 0.255
        surf = back_of_thorax(body, 0.012)
        for i, t in enumerate((0.12, 0.45, 0.75)):
            y = top + (bottom - top) * t
            body.bone("back%d" % (i + 1), "back%d" % i if i else "chest", (0, y, surf(np.zeros(1), np.full(1, y))[0] + 0.01))
        drape(body, colour * 0.97, top, bottom, 0.150 * k, surf, ("chest", "back1", "back2", "back3"), (0, 0.2, 0.5, 0.8), seed=3, point=0.85, folds=0.007)


def coil(centre, r, turns, thread, colour, axis=vec(0, 1, 0), bone="hand_r", seed=0):
    """Thread wound around a stick."""
    fr = frame(axis)
    t = np.linspace(0, 1, int(turns * 14))
    a = t * turns * 2 * np.pi
    pts = [centre + fr @ vec(np.cos(x) * r, (y - 0.5) * turns * thread * 1.9 + 0.004 * np.sin(x * 1.3 + seed), np.sin(x) * r) for x, y in zip(a, t)]
    return sweep(pts, [thread] * len(pts), colour, CLOTH, bone, sides=5, up=axis)


def stick(path, radii, tris, light, darkc, bone, branches=(), knots=(), step=0.009, seed=0):
    """Gnarled twig: a bent trunk with sawn ends, branches, knots and bark ridges."""
    path = [np.asarray(p, float) for p in path]
    segs = [(path[i], path[i + 1], radii[i], radii[i + 1]) for i in range(len(path) - 1)]
    allseg = list(segs)
    for b in branches:
        pts = [np.asarray(p, float) for p in b[0]]
        allseg += [(pts[i], pts[i + 1], b[1][i], b[1][i + 1]) for i in range(len(pts) - 1)]
    ends = [(segs[0][0], segs[0][0] - segs[0][1])]
    ends += [(np.asarray(b[0][-1], float), np.asarray(b[0][-1], float) - np.asarray(b[0][-2], float)) for b in branches]
    if not branches:
        ends.append((segs[-1][1], segs[-1][1] - segs[-1][0]))
    ends = [(p, d / np.linalg.norm(d)) for p, d in ends]

    def core(p):
        d = None
        for a, b, ra, rb in allseg:
            e = capsule(p, a, b, ra, rb)
            d = e if d is None else union(d, e, 0.018)
        for c, r in knots:
            d = union(d, ellipsoid(p, np.asarray(c, float), np.full(3, r)), 0.02)
        for c, n in ends:
            near = np.linalg.norm(p - c, axis=1) < 0.07
            d = np.where(near, np.maximum(d, (p - c) @ n), d)
        return d

    def bark(p):
        return noise(p, (55, 7, 55), seed) * 0.6 + noise(p, (95, 15, 95), seed + 1) * 0.4

    def f(p):
        return core(p) + 0.0050 * bark(p)

    def colour(p, n):
        b = bark(p)
        c = mix(np.tile(light, (len(p), 1)), darkc, smooth(-0.30, 0.45, b))
        c = c * (1 + 0.15 * noise(p, 6, seed))[:, None]
        for q, m in ends:
            cap = smooth(0.7, 0.9, n @ m) * (np.linalg.norm(p - q, axis=1) < 0.05)
            c = mix(c, srgb("#c79a63"), cap)
        return c
    P = np.concatenate([np.array([a, b]) for a, b, _, _ in allseg])
    pad = max(radii) + 0.03
    return sculpt(f, P.min(0) - pad, P.max(0) + pad, step, tris, colour, WOOD, bone, ao=0.03)


def leaf(root, along, across, length, width, colour, bone, vein=1.25, kind=LEAF, cup=0.15, nu=7, nv=10, tipness=1.0):
    along, across = np.asarray(along, float), np.asarray(across, float)
    along, across = along / np.linalg.norm(along), across / np.linalg.norm(across)
    up = np.cross(along, across)

    def f(u, v):
        s = u * 2 - 1
        w = width * np.sin(np.pi * np.clip(v, 0, 1) ** 0.72) ** 0.8 + 0.002
        return root + np.outer(v * length, along) + np.outer(s * w, across) + np.outer(cup * width * (np.abs(s) * 2 - np.cos(v * 4)), up)

    def paint(uv):
        s, v = uv[:, 0] * 2 - 1, uv[:, 1]
        ribs = np.exp(-(s / 0.10) ** 2) + 0.4 * np.exp(-(np.sin((v * 5 - np.abs(s) * 0.8) * np.pi) / 0.25) ** 2)
        return np.tile(colour, (len(uv), 1)) * (0.85 + (vein - 0.85) * np.clip(ribs, 0, 1))[:, None]
    part = sheet(f, nu, nv, 0.004, paint, kind, bone)
    part.suv = part.suv / part.suv.max(0) * [2, 1] - [1, 0]
    return part


def in_hand(body, parts, side="_r", offset=(0.0, 0.0, 0.0)):
    """Props are modelled upright about the grip at the origin, then seated in the resting fist (thumb end is -Z)."""
    w = body.pos("hand" + side)
    k = body.s["hand"]
    sx = 1 if side == "_r" else -1
    grip = w + vec(-0.052 * sx, -0.080, 0) * k + np.asarray(offset)
    r = rot((1, 0, 0), -np.pi / 2)
    for p in parts:
        body.prop.append(p.move(r, grip))
    if getattr(body, "light", None):
        body.light["at"] = r @ np.asarray(body.light["at"]) + grip - w


def forked_staff(body):
    light, dark = srgb("#a97249"), srgb("#5b3620")
    y0, y1 = -1.13, 0.78
    trunk = [(-0.030, y0, 0.01), (0.012, y0 + 0.45, -0.01), (-0.006, -0.18, 0.006), (0.004, 0.10, 0), (-0.012, 0.42, 0.004), (0.0, y1 - 0.10, 0)]
    rad = [0.041, 0.037, 0.034, 0.033, 0.034, 0.038]
    fork = vec(0, y1 - 0.10, 0)
    branches = [([fork, fork + vec(-0.055, 0.075, 0.01), fork + vec(-0.085, 0.145, 0.02)], (0.030, 0.027, 0.024)),
                ([fork, fork + vec(0.020, 0.12, -0.01), fork + vec(0.050, 0.30, -0.03)], (0.031, 0.024, 0.021)),
                ([fork, fork + vec(0.095, 0.095, 0.01), fork + vec(0.200, 0.245, 0.03)], (0.029, 0.025, 0.022))]
    parts = [stick(trunk, rad, 3600, light, dark, "hand_r", branches, knots=[((0.030, -0.42, 0.0), 0.022), ((-0.030, -0.60, 0.01), 0.020), ((0.020, 0.24, -0.02), 0.018)], seed=4)]
    y = body.accent
    for cy, turns in ((0.46, 4.2), (-0.68, 3.4)):
        x = np.interp(cy, [p[1] for p in trunk], [p[0] for p in trunk])
        parts.append(coil(vec(x, cy, 0.0), 0.0405, turns, 0.0085, y))
        parts.append(coil(vec(x, cy, 0.0), 0.0475, 1.0, 0.0075, y * 0.95, axis=vec(0.45, 1, 0.2), seed=2))
    s = vec(-0.045, 0.43, -0.02)
    parts.append(sweep([s, s + vec(-0.03, -0.02, -0.01), s + vec(-0.052, -0.055, -0.014)], [0.005, 0.0045, 0.004], srgb("#8a9a35"), LEAF, "hand_r", sides=5))
    parts.append(leaf(s + vec(-0.050, -0.052, -0.014), (-0.55, -1, -0.1), (0.9, -0.5, 0.25), 0.165, 0.050, srgb("#7fae36"), "hand_r"))
    in_hand(body, parts)
