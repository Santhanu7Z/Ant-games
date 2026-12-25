"""Handcrafted goods at puppet scale: knitting, rope, buttons, leaf panels, stitched pouches, husks."""
import numpy as np
from sculpt import *

R = np.random.default_rng(5)


def merge(parts):
    """Join parts of one kind into one (keeps the part list and the exporter quick)."""
    p0 = parts[0]
    names = []
    for p in parts:
        for b, _ in p.weights:
            if b not in names:
                names.append(b)
    off, F = 0, []
    W = {n: [] for n in names}
    for p in parts:
        F.append(p.f + off)
        off += len(p.v)
        have = {}
        for b, w in p.weights:
            have[b] = have.get(b, 0) + w
        for n in names:
            W[n].append(have.get(n, np.zeros(len(p.v))))
    out = Part(np.concatenate([p.v for p in parts]), np.concatenate(F), np.concatenate([p.n for p in parts]),
               np.concatenate([p.c for p in parts]), p0.kind, [(n, np.concatenate(w)) for n, w in W.items()])
    for k in ("suv", "wear", "rest", "rest_n"):
        setattr(out, k, np.concatenate([getattr(p, k) for p in parts]))
    return out


def strands(paths, radii, normals, colours, weights, sides=5):
    """Many short tapered strands at once. paths: K x n x 3, radii: n or K x n, normals: K x 3."""
    paths = np.asarray(paths, float)
    K, n, _ = paths.shape
    radii = np.broadcast_to(radii, (K, n))
    tan = np.gradient(paths, axis=1)
    tan /= np.maximum(np.linalg.norm(tan, axis=2, keepdims=True), 1e-9)
    nor = np.repeat(np.asarray(normals, float)[:, None], n, 1)
    x = np.cross(tan, nor)
    x /= np.maximum(np.linalg.norm(x, axis=2, keepdims=True), 1e-9)
    z = np.cross(x, tan)
    a = np.linspace(0, 2 * np.pi, sides + 1)
    dirs = x[:, :, None] * np.cos(a)[None, None, :, None] + z[:, :, None] * np.sin(a)[None, None, :, None]
    v = paths[:, :, None] + dirs * radii[:, :, None, None]
    w = sides + 1
    f = []
    for i in range(n - 1):
        for j in range(sides):
            p, q = i * w + j, i * w + j + 1
            f += [(p, q, p + w), (q, q + w, p + w)]
    f = np.array(f)
    m = n * w
    F = (f[None] + (np.arange(K) * m)[:, None, None]).reshape(-1, 3)
    c = np.repeat(np.asarray(colours, float), m, 0)
    W = [(b, np.repeat(np.asarray(k, float), m)) for b, k in weights]
    vv = v.reshape(-1, 3)
    # Face outwards whatever the handedness of the frame.
    t0 = vv[f[0]]
    if np.cross(t0[1] - t0[0], t0[2] - t0[0]) @ dirs[0, 0, 0] < 0:
        F = F[:, ::-1]
    part = Part(vv, F, dirs.reshape(-1, 3), c, YARN, W)
    leng = np.concatenate([np.zeros((K, 1)), np.cumsum(np.linalg.norm(np.diff(paths, axis=1), axis=2), 1)], 1)
    # Yarn coordinates: turns around, distance in yarn widths along; a random start hides repeats.
    rmax = radii.max(1)[:, None]
    along = leng / (rmax * 2) + R.random((K, 1)) * 7
    part.suv = np.stack([np.broadcast_to(a / (2 * np.pi), (K, n, w)), np.repeat(along[:, :, None], w, 2)], -1).reshape(-1, 2)
    return part


def knit(path, across, out, half, thick, cols, yarn, colour, weigh, seed=0, skip=None, fly=60, ragged=0.0, dark=0.45, sides=5):
    """A chunky knitted band. path, across, out: n x 3 frames along its length; half, thick: n radii.

    cols stitches run around the band, rows follow from the yarn size. weigh(v) -> [(bone, weight)] with v in 0..1.
    skip(theta, v) -> bool hides stitches nobody can see. Returns [stitches, core, flyaways].
    """
    rng = np.random.default_rng(seed)
    n = len(path)
    seg = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    total = seg[-1]
    rows = max(3, int(round(total / (yarn * 2.75))))
    s = seg / total

    def at(v):
        v = np.clip(v, 0, 1)
        g = lambda arr: np.stack([np.interp(v, s, arr[:, k]) for k in range(3)], 1)
        return g(path), g(across), g(out), np.interp(v, s, half), np.interp(v, s, thick)

    def surf(th, v, lift):
        p, a, o, h, t = at(v)
        # Rounded-rectangle section, theta 0 = +across, pi/2 = outwards.
        c, k = np.cos(th), np.sin(th)
        e = 0.72
        x, y = np.sign(c) * np.abs(c) ** e, np.sign(k) * np.abs(k) ** e
        nx, ny = c / h, k / t
        m = np.hypot(nx, ny)
        nor = a * (nx / m)[:, None] + o * (ny / m)[:, None]
        return p + a * (x * (h + 0))[:, None] + o * (y * t)[:, None] + nor * lift[:, None], nor
    # Even spacing around the perimeter.
    fine = np.linspace(0, 2 * np.pi, 721)
    mid = np.full(721, 0.5)
    pf, _ = surf(fine, mid, np.zeros(721))
    arc = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pf, axis=0), axis=1))])
    theta = lambda u: np.interp((u % 1.0) * arc[-1], arc, fine)
    I, J, S = np.meshgrid(np.arange(cols), np.arange(rows), (-1, 1), indexing="ij")
    I, J, S = I.ravel(), J.ravel(), S.ravel()
    keep = np.ones(len(I), bool)
    if skip is not None:
        keep &= ~skip(theta((I + 0.5) / cols), (J + 0.5) / rows)
    if ragged:
        keep &= ~((J > rows - 3) & (rng.random(len(I)) < ragged))
    I, J, S = I[keep], J[keep], S[keep]
    K = len(I)
    jit = rng.normal(0, 0.05, (K, 2))
    pts, nor = [], None
    for q, off, up in ((-0.10, 0.10, 0.15), (0.35, 0.26, 0.95), (0.80, 0.44, 0.80), (1.18, 0.55, 0.05)):
        u = (I + 0.5 + S * off + jit[:, 0] * 0.6) / cols
        v = (J + q + jit[:, 1]) / rows
        p, m = surf(theta(u), v, np.full(K, yarn * up * 0.9))
        pts.append(p)
        if q == 0.35:
            nor = m
    vc = (J + 0.5) / rows
    tone = 1 + rng.normal(0, 0.07, K) + 0.10 * np.sin(J * 0.9 + I * 1.7)
    hue = rng.normal(0, 0.035, K)
    col = colour[None] * tone[:, None] * np.column_stack([1 + hue * 0.3, 1 - hue, 1 - 2 * hue])
    stitches = strands(np.stack(pts, 1), np.array([0.60, 1.02, 1.0, 0.55]) * yarn, nor, col, weigh(vc), sides)
    side = (stitches.v.reshape(K, -1, 3) - np.stack(pts, 1).mean(1)[:, None])
    height = np.einsum("kij,kj->ki", side, nor) / yarn
    stitches.c[:, 3] = np.clip(0.22 + 0.62 * height, 0.12, 1).ravel()
    # Dark core so gaps read as depth.
    ring = 10
    th = np.linspace(0, 2 * np.pi, ring + 1)
    m = rows + 1
    vv = np.repeat(np.linspace(0, 1, m), ring + 1)
    p, k = surf(np.tile(th, m), vv, np.full(len(vv), -yarn * 0.15))
    f = []
    for i in range(m - 1):
        for j in range(ring):
            a, b = i * (ring + 1) + j, i * (ring + 1) + j + 1
            f += [(a, b, a + ring + 1), (b, b + ring + 1, a + ring + 1)]
    f = np.array(f)
    if (np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]) * k[f[:, 0]]).sum() < 0:
        f = f[:, ::-1]
    core = Part(p, f, k, colour * dark, YARN, weigh(vv))
    core.suv = np.stack([np.tile(th, m), vv * total / yarn], 1)
    core.c[:, 3] = 0.35
    out_parts = [stitches, core]
    if fly:
        out_parts.append(flyaways(np.stack(pts, 1)[:, 1], nor, fly, colour, weigh, vc, rng, yarn))
    return out_parts


def flyaways(points, normals, count, colour, weigh, vc, rng, yarn, length=(2.5, 6.0)):
    """Loose hair-thin fibres that break up the silhouette."""
    pick = rng.integers(0, len(points), count)
    p, n = points[pick], normals[pick]
    d = n * 0.8 + rng.normal(0, 0.8, (count, 3))
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    b = np.cross(d, rng.normal(0, 1, (count, 3)))
    b /= np.linalg.norm(b, axis=1, keepdims=True)
    L = rng.uniform(*length, count)[:, None] * yarn
    curl = rng.uniform(-0.7, 0.7, count)[:, None]
    path = np.stack([p + d * L * t + b * curl * L * t * t * 1.3 for t in (0, 0.35, 0.7, 1.0)], 1)
    part = strands(path, np.array([1.0, 0.8, 0.6, 0.25]) * yarn * 0.085, b, np.tile(colour * 1.15, (count, 1)), weigh(vc[pick]), 3)
    part.kind = FUZZ
    return part


def rope(points, r, colour, weigh, plies=3, pitch=6.0, sides=5, step=None, seed=0):
    """Twisted cord through points. weigh(v) as in knit, or a bone name."""
    pts = np.asarray(points, float)
    seg = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    n = max(6, int(seg[-1] / (step or r * 2.2)))
    t = np.linspace(0, seg[-1], n)
    # Catmull-ish smoothing by dense linear interpolation and a short blur.
    p = np.stack([np.interp(t, seg, pts[:, k]) for k in range(3)], 1)
    for _ in range(3):
        p[1:-1] = (p[:-2] + 2 * p[1:-1] + p[2:]) / 4
    tan = np.gradient(p, axis=0)
    parts = []
    # Parallel-transported frame, so the twist is even.
    fr = frame(tan[0], (0.3, 0.2, 1))
    xs, zs = [], []
    x = fr[:, 0]
    for i in range(n):
        d = tan[i] / np.linalg.norm(tan[i])
        x = x - d * (x @ d)
        x /= np.linalg.norm(x)
        xs.append(x)
        zs.append(np.cross(x, d))
    xs, zs = np.array(xs), np.array(zs)
    w = [(weigh, np.ones(1))] if isinstance(weigh, str) else None
    for k in range(plies):
        a = t / (r * pitch) * np.pi + 2 * np.pi * k / plies
        q = p + (xs * np.cos(a)[:, None] + zs * np.sin(a)[:, None]) * r * 0.52
        shade = colour * (1 + 0.07 * (k - 1))
        part = strands(q[None], np.full(n, r * 0.60), xs[:1], shade[None], w or [("hips", np.ones(1))], sides)
        out = np.repeat((xs * np.cos(a)[:, None] + zs * np.sin(a)[:, None]), sides + 1, 0)
        part.c[:, 3] = 0.45 + 0.55 * smooth(-0.6, 0.8, (part.n * out).sum(1))
        if w is None:
            part.weights = [(b, np.repeat(g, sides + 1)) for b, g in weigh(t / seg[-1])]
        parts.append(part)
    return merge(parts)


def tassel(at, along, n, length, yarn, colour, weigh, seed=0, spread=0.35):
    """A frayed end: uneven strands spilling out of torn knitting. at: n x 3 roots."""
    rng = np.random.default_rng(seed)
    d = along / np.linalg.norm(along) + rng.normal(0, spread, (n, 3))
    L = length * rng.uniform(0.45, 1.25, n)[:, None]
    bend = rng.normal(0, 0.35, (n, 3))
    path = np.stack([at + d * L * t + bend * L * t * t for t in (0, 0.3, 0.6, 0.85, 1.0)], 1)
    col = colour * rng.uniform(0.8, 1.15, n)[:, None]
    return strands(path, np.array([0.8, 0.75, 0.7, 0.55, 0.2]) * yarn, rng.normal(0, 1, (n, 3)), col, weigh, 4)


def button(centre, normal, r, colour, bone, thread, holes=4, up=(0, 1, 0), chip=True, tris=1500):
    """A sewn button with a rolled rim, dished face, holes and crossed thread."""
    y = np.asarray(normal, float) / np.linalg.norm(normal)
    fr = frame(y, up)
    hs = [(0.24 * np.cos(a), 0.24 * np.sin(a)) for a in np.pi / 4 + np.arange(holes) * 2 * np.pi / holes]

    def f(p):
        q = p / r
        rr = np.hypot(q[:, 0], q[:, 2])
        d = np.maximum(rr - 1, np.abs(q[:, 1]) - 0.13)
        edge = np.hypot(np.maximum(rr - 0.90, -0.1), q[:, 1]) - 0.155
        d = union(np.maximum(rr - 0.95, np.abs(q[:, 1]) - 0.105), np.where(rr > 0.7, edge, 1.0), 0.06)
        for x, z in hs:
            d = cut(d, np.hypot(q[:, 0] - x, q[:, 2] - z) - 0.105, 0.05)
        if chip:
            d = cut(d, np.linalg.norm(q - [0.86, 0.08, 0.52], axis=1) - 0.17, 0.06)
        return d * r

    def col(p, n):
        rr = np.hypot(p[:, 0], p[:, 2]) / r
        c = np.tile(colour, (len(p), 1)) * (1 + 0.12 * noise(p, 40, 2))[:, None]
        return mix(c, c * 1.35 + 0.02, smooth(0.86, 0.97, rr) * smooth(0.0, 0.05, p[:, 1] / r))
    lim = vec(1.12, 0.35, 1.12) * r
    b = sculpt(f, -lim, lim, r * 0.055, tris, col, HUSK, bone, ao=r * 0.25)
    parts = [b]
    for (x0, z0), (x1, z1) in ((hs[0], hs[2]), (hs[1], hs[3])) if holes == 4 else ((hs[0], hs[1]),):
        for o in (-0.035, 0.035):
            nx, nz = -(z1 - z0), (x1 - x0)
            k = o / np.hypot(nx, nz)
            pts = np.array([(x0 + nx * k, -0.05, z0 + nz * k), (x0 * 0.8 + nx * k, 0.14, z0 * 0.8 + nz * k), (nx * k, 0.19, nz * k), (x1 * 0.8 + nx * k, 0.14, z1 * 0.8 + nz * k), (x1 + nx * k, -0.05, z1 + nz * k)]) * r
            parts.append(strands(pts[None], np.full(5, 0.045 * r), y[None] * 0 + [[0, 1, 0]], thread[None], [(bone, np.ones(1))], 5))
    for p in parts:
        p.move(fr, centre)
    return parts


def leaf_panel(place, nu, nv, thick, colour, weigh, veins=6, bites=(), seed=0, rib=0.007, back=0.8):
    """A leaf used as cloth. place(s, v) -> points for s in [-1, 1], v in [0, 1] (stem to tip).

    bites: (side, v, radius in v units) half-moons nibbled from the edge, as leafcutters do.
    """
    u, v = np.meshgrid(np.linspace(-1, 1, nu), np.linspace(0, 1, nv), indexing="ij")
    s, v = u.ravel(), v.ravel()
    lim = np.ones(len(s))
    for side, at, rad in bites:
        h = 1 - np.clip(1 - ((v - at) / rad) ** 2, 0, 1) ** 0.5 * rad * 2.1
        lim = np.where(s * side > 0, np.minimum(lim, h), lim)
    s = s * lim
    p = place(s, v)
    f = []
    for i in range(nu - 1):
        for j in range(nv - 1):
            a, b, c, d = i * nv + j, i * nv + j + 1, (i + 1) * nv + j, (i + 1) * nv + j + 1
            f += [(a, b, c), (b, d, c)]
    f = np.array(f)
    n = grid_normals(p, f)
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    mid = np.exp(-(s / 0.045) ** 2) * (1.1 - v)
    ph = (v * veins - np.abs(s) * 1.15) % 1.0
    side = np.exp(-((ph - 0.5) / 0.075) ** 2) * smooth(0.02, 0.10, np.abs(s)) * smooth(1.0, 0.75, np.abs(s))
    ph2 = ((v * veins - np.abs(s) * 1.15) * 1.0 + np.abs(s) * 5) % 1.0
    net = np.exp(-((ph2 - 0.5) / 0.16) ** 2) * 0.35
    vein = np.clip(mid + 0.75 * side + 0.18 * net, 0, 1)
    q = p + n * ((mid * 1.3 + side * 0.45) * rib)[:, None] + n * (0.0035 * noise(p, 26, seed) - 0.004 * (1 - side) * smooth(0, 0.3, np.abs(s)) * 0.6)[:, None]
    nf = grid_normals(q, f)
    nf /= np.maximum(np.linalg.norm(nf, axis=1, keepdims=True), 1e-9)
    edge = np.minimum((lim - np.abs(s)) / np.maximum(lim, 0.1) * 0 + (1 - np.abs(u.ravel())), np.minimum(v, 1 - v) * 2)
    rim_wear = smooth(0.10, 0.0, edge)
    base = np.tile(colour, (len(s), 1)) * (1 + 0.16 * noise(p, 7, seed) + 0.06 * noise(p, 30, seed + 1))[:, None]
    c = mix(base, np.clip(colour * [1.9, 1.45, 1.2] + 0.03, 0, 1), vein * 0.75)
    c = mix(c, srgb("#8a5a24"), rim_wear * 0.75)
    spots = smooth(0.55, 0.75, noise(p, 22, seed + 4))
    c = mix(c, srgb("#7d6a2a"), spots * 0.35)
    m = len(p)
    bot = p - n * thick
    rim = [i * nv for i in range(nu)] + [(nu - 1) * nv + j for j in range(1, nv)] + [i * nv + nv - 1 for i in range(nu - 2, -1, -1)] + [j for j in range(nv - 2, 0, -1)]
    wall = []
    for a, b in zip(rim, rim[1:] + rim[:1]):
        wall += [(a, b, a + m), (b, b + m, a + m)]
    part = Part(np.concatenate([q, bot]), np.concatenate([f, f[:, ::-1] + m, np.array(wall)]), np.concatenate([nf, -n]), np.concatenate([c, c * back]), LEAF, "hips")
    part.weights = weigh(np.concatenate([s, s]), np.concatenate([v, v]))
    part.suv = np.concatenate([np.stack([s, v], 1)] * 2)
    part.c[:, 3] = np.concatenate([1 - 0.35 * side * 0, np.full(m, 0.8)])
    return part


def husk(centre, r, frame_, colour, stripe, bone, ridges=7, hollow=True, tris=2600, point=0.35, wall=0.10):
    """Half of a seed husk: ridged outside, thin-walled, tapering to a point along +Z of its frame."""
    r = np.asarray(r, float)

    def f(p):
        q = p / r
        t = np.clip(q[:, 2], -1.2, 1.2)
        k = 1 - point * smooth(-0.2, 1.1, t)
        a = np.arctan2(q[:, 0], q[:, 1])
        rad = np.sqrt((q[:, 0] / k) ** 2 + (q[:, 1] / k) ** 2 + q[:, 2] ** 2)
        rid = 0.030 * np.cos(a * ridges) * smooth(1.05, 0.5, np.abs(t))
        d = rad - 1 - rid
        if hollow:
            d = np.maximum(d, (1 - wall) - rad)
            d = np.maximum(d, -(q[:, 1] + 0.12 + 0.05 * np.sin(q[:, 2] * 9) + 0.03 * np.sin(q[:, 0] * 14)))
        return d * r.min() * 0.8

    def col(p, n):
        a = np.arctan2(p[:, 0] / r[0], p[:, 1] / r[1])
        c = mix(np.tile(colour, (len(p), 1)), stripe, smooth(0.05, 0.55, np.cos(a * ridges + 0.25 * noise(p, 14, 3) * 3)))
        inside = smooth(0.96, 0.90, np.sqrt(((p / r) ** 2).sum(1)))
        c = c * (1 + 0.16 * noise(p, (30, 30, 7), 1))[:, None]
        return mix(c, colour * 0.45, inside * 0.7)
    lim = r * 1.12
    part = sculpt(f, -lim, lim, r.min() * 0.075, tris, col, HUSK, bone, ao=0.03)
    return part.move(frame_, centre)


def stitches(points, normals, across, length, r, colour, weigh):
    """Oversized hand-sewn running stitches at the given points."""
    points, normals, across = (np.asarray(a, float) for a in (points, normals, across))
    path = np.stack([points + across * length * t + normals * h * r for t, h in ((-0.5, -0.6), (-0.3, 0.9), (0, 1.2), (0.3, 0.9), (0.5, -0.6))], 1)
    col = np.tile(colour, (len(points), 1))
    return strands(path, np.full(5, r), normals, col, weigh, 5)


def wrap(a, b, r0, r1, turns, yarn, colour, bone, seed=0, spill=True):
    """Thread bound around a limb between a and b, slightly uneven, with a loose tail."""
    rng = np.random.default_rng(seed)
    a, b = np.asarray(a, float), np.asarray(b, float)
    fr = frame(b - a)
    n = int(turns * 12)
    t = np.linspace(0, 1, n)
    ang = t * turns * 2 * np.pi
    wob = np.interp(t * turns, np.arange(int(turns) + 2), rng.normal(0, 0.18, int(turns) + 2)) * yarn * 1.5
    r = r0 + (r1 - r0) * t + yarn * 0.75
    pts = a + np.outer(t, b - a) + np.outer(np.cos(ang) * r, fr[:, 0]) + np.outer(np.sin(ang) * r, fr[:, 2]) + np.outer(wob, fr[:, 1])
    nor = (pts - (a + np.outer(t, b - a)))
    part = strands(pts[None], np.full(n, yarn), (fr[:, 1] * -1)[None], colour[None], [(bone, np.ones(1))], 6)
    out = np.repeat(nor / np.linalg.norm(nor, axis=1, keepdims=True), 7, 0)
    part.c[:, 3] = 0.4 + 0.6 * smooth(-0.7, 0.6, (part.n * out).sum(1))
    part.c[:, :3] *= (1 + 0.10 * np.sin(np.repeat(np.floor(t * turns), 7) * 2.3))[:, None]
    parts = [part]
    if spill:
        e, o = pts[-1], nor[-1] / np.linalg.norm(nor[-1])
        d = (b - a) / np.linalg.norm(b - a)
        tail = np.stack([e, e + o * 0.012 + d * 0.012, e + o * 0.022 + d * 0.036, e + o * 0.018 + d * 0.060])
        parts.append(strands(tail[None], np.array([1, 0.9, 0.8, 0.4]) * yarn, fr[:, 0][None], colour[None], [(bone, np.ones(1))], 5))
    return parts
