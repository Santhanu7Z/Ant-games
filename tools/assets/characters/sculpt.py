"""Sculpting kit: signed-distance modelling, surface extraction and simple swept parts.

Everything is authored in Godot space (x right, y up, character faces -Z).
A Part is a triangle soup with normals, vertex colours, a material kind and skin weights.
"""
import numpy as np
import bpy

# Material kinds understood by src/characters/ant.gdshader
# SHELL is the character's own base material (clay, felt, tin...), chosen by Body.skin.
SHELL, CLOTH, WOOD, METAL, LEAF, GLOSS, YARN, RESIN, HUSK, FUZZ = range(10)


def vec(*v):
    return np.array(v, dtype=np.float64)


def srgb(hexcode):
    h = hexcode.lstrip("#")
    c = np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    t = np.asarray(t)
    if t.ndim == 1 and np.ndim(b) >= 1:
        t = t[:, None]
    return a * (1 - t) + b * t


def noise(p, freq=1.0, seed=0):
    """Trilinear value noise in [-1, 1]; freq may be a 3-vector."""
    q = p * np.asarray(freq) + seed * 17.31
    i = np.floor(q).astype(np.int64)
    f = q - i
    f = f * f * (3 - 2 * f)
    out = np.zeros(len(p))
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                n = (i[:, 0] + dx) * 374761393 + (i[:, 1] + dy) * 668265263 + (i[:, 2] + dz) * 2147483647
                n = (n ^ (n >> 13)) * 1274126177 & 0x7FFFFFFF
                n = ((n ^ (n >> 16)) & 0xFFFF) / 32767.5 - 1
                w = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
                out += w * n
    return out


def dabs(p, size, seed=0):
    """Thumb facets: 0 at the middle of each press rising to about 1 at the ridges between them."""
    q = p / size
    base = np.floor(q).astype(np.int64)
    best = np.full(len(p), 9.0)
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dz in (-1, 0, 1):
                c = base + (dx, dy, dz)
                h = (c[:, 0] * 73856093) ^ (c[:, 1] * 19349663) ^ (c[:, 2] * 83492791) ^ (seed * 2654435)
                j = np.stack([((h * m) & 0x7FFFFFFF) % 1024 / 1024.0 for m in (48271, 69621, 40692)], 1)
                best = np.minimum(best, ((c + 0.15 + 0.7 * j - q) ** 2).sum(1))
    return np.minimum(best * 1.4, 1.0)


# --- distance functions -------------------------------------------------
def ellipsoid(p, c, r):
    q = p - c
    k0 = np.linalg.norm(q / r, axis=1)
    k1 = np.linalg.norm(q / (r * r), axis=1)
    return k0 * (k0 - 1) / np.maximum(k1, 1e-9)


def capsule(p, a, b, ra, rb=None):
    rb = ra if rb is None else rb
    ab = b - a
    t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
    return np.linalg.norm(p - a - t[:, None] * ab, axis=1) - (ra + (rb - ra) * t)


def union(a, b, k=0.03):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def cut(a, b, k=0.01):
    return -union(-a, b, k)


def groove(d, line, width=0.006, depth=0.005):
    """Press a soft crease into d where |line| is near zero."""
    return d + depth * np.exp(-(line / width) ** 2)


# --- rotations ----------------------------------------------------------
def rot(axis, angle):
    a = np.asarray(axis, float)
    a = a / np.linalg.norm(a)
    x, y, z = a
    c, s = np.cos(angle), np.sin(angle)
    return np.array([[c + x * x * (1 - c), x * y * (1 - c) - z * s, x * z * (1 - c) + y * s],
                     [y * x * (1 - c) + z * s, c + y * y * (1 - c), y * z * (1 - c) - x * s],
                     [z * x * (1 - c) - y * s, z * y * (1 - c) + x * s, c + z * z * (1 - c)]])


def frame(y_dir, hint=(0, 0, 1)):
    """Rotation whose Y column is y_dir and whose Z column is near hint."""
    y = np.asarray(y_dir, float)
    y = y / np.linalg.norm(y)
    x = np.cross(y, hint)
    if np.linalg.norm(x) < 1e-5:
        x = np.cross(y, (1, 0, 0.01))
    x /= np.linalg.norm(x)
    return np.stack([x, y, np.cross(x, y)], axis=1)


class Part:
    def __init__(self, v, f, n, col, kind, bone="hips"):
        self.v = np.asarray(v, float)
        self.f = np.asarray(f, np.int64).reshape(-1, 3)
        self.n = np.asarray(n, float)
        self.n /= np.maximum(np.linalg.norm(self.n, axis=1, keepdims=True), 1e-9)
        col = np.asarray(col, float)
        self.c = np.tile(col, (len(self.v), 1)) if col.ndim == 1 else col
        if self.c.shape[1] == 3:
            self.c = np.hstack([self.c, np.ones((len(self.v), 1))])
        self.kind = kind
        self.weights = [(bone, np.ones(len(self.v)))] if isinstance(bone, str) else bone
        self.uv = None                       # eyes only
        self.suv = np.zeros((len(self.v), 2))  # surface coordinates in world units, for cloth
        self.wear = np.zeros(len(self.v))      # 0..1, frayed or rubbed
        self.rest, self.rest_n = self.v.copy(), self.n.copy()

    def move(self, r=None, t=(0, 0, 0)):
        if r is not None:
            self.v = self.v @ np.asarray(r).T
            self.n = self.n @ np.asarray(r).T
        self.v = self.v + np.asarray(t, float)
        return self

    def ao(self, value):
        self.c[:, 3] *= value
        return self

    def mirrored(self, rename):
        p = Part(self.v * [-1, 1, 1], self.f[:, ::-1], self.n * [-1, 1, 1], self.c.copy(), self.kind,
                 [(rename(b), w) for b, w in self.weights])
        p.uv, p.suv, p.wear, p.rest, p.rest_n = self.uv, self.suv, self.wear, self.rest, self.rest_n
        return p


def grid_normals(v, f):
    n = np.zeros_like(v)
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    for k in range(3):
        np.add.at(n, f[:, k], fn)
    # Weld coincident vertices so swept seams shade smoothly.
    key = np.round(v, 5)
    _, inv = np.unique(key, axis=0, return_inverse=True)
    inv = inv.reshape(-1)
    s = np.zeros((inv.max() + 1, 3))
    np.add.at(s, inv, n)
    return s[inv]


def _surface_nets(fn, lo, hi, step):
    n = np.ceil((hi - lo) / step).astype(int) + 1
    axes = [lo[i] + np.arange(n[i]) * step for i in range(3)]
    g = np.stack(np.meshgrid(*axes, indexing="ij"), -1).reshape(-1, 3)
    d = np.concatenate([fn(c) for c in np.array_split(g, max(1, len(g) // 200000))]).reshape(n)
    s = d < 0
    corners = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    m = n - 1
    sl = lambda a, o: a[o[0]:o[0] + m[0], o[1]:o[1] + m[1], o[2]:o[2] + m[2]]
    count = sum(sl(s, c).astype(int) for c in corners)
    cells = np.argwhere((count > 0) & (count < 8))
    acc = np.zeros((len(cells), 3))
    num = np.zeros(len(cells))
    for a in corners:
        for ax in range(3):
            if a[ax]:
                continue
            b = list(a)
            b[ax] = 1
            da = d[tuple((cells + a).T)]
            db = d[tuple((cells + b).T)]
            hit = (da < 0) != (db < 0)
            t = np.where(hit, da / np.where(hit, da - db, 1), 0)
            pt = cells + np.array(a, float)
            pt[:, ax] += t
            acc += np.where(hit[:, None], pt, 0)
            num += hit
    verts = lo + acc / num[:, None] * step
    index = -np.ones(m, int)
    index[tuple(cells.T)] = np.arange(len(cells))
    faces = []
    for ax in range(3):
        u, w = (ax + 1) % 3, (ax + 2) % 3
        o = [slice(None)] * 3
        o2 = [slice(None)] * 3
        o[ax], o2[ax] = slice(0, -1), slice(1, None)
        a, b = s[tuple(o)], s[tuple(o2)]
        e = np.argwhere(a != b)
        e = e[(e[:, u] > 0) & (e[:, w] > 0) & (e[:, u] < m[u]) & (e[:, w] < m[w])]
        inside = a[tuple(e.T)]
        q = []
        for du, dw in ((0, 0), (1, 0), (1, 1), (0, 1)):
            c = e.copy()
            c[:, u] -= du
            c[:, w] -= dw
            q.append(index[tuple(c.T)])
        q = np.stack(q, 1)
        q[~inside] = q[~inside][:, ::-1]
        faces.append(np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]))
    return verts, np.concatenate(faces)


def gradient(fn, v, h=0.002):
    g = np.zeros_like(v)
    for ax in range(3):
        o = np.zeros(3)
        o[ax] = h
        g[:, ax] = fn(v + o) - fn(v - o)
    return g / (2 * h)


def decimate(v, f, tris):
    if len(f) <= tris:
        return v, f
    me = bpy.data.meshes.new("d")
    me.from_pydata(v.tolist(), [], f.tolist())
    ob = bpy.data.objects.new("d", me)
    bpy.context.collection.objects.link(ob)
    mod = ob.modifiers.new("d", "DECIMATE")
    mod.ratio = tris / len(f)
    dg = bpy.context.evaluated_depsgraph_get()
    out = ob.evaluated_get(dg).to_mesh()
    out.calc_loop_triangles()
    nv = np.zeros(len(out.vertices) * 3, np.float32)
    out.vertices.foreach_get("co", nv)
    nf = np.zeros(len(out.loop_triangles) * 3, np.int32)
    out.loop_triangles.foreach_get("vertices", nf)
    bpy.data.objects.remove(ob)
    return nv.reshape(-1, 3).astype(float), nf.reshape(-1, 3)


def sculpt(fn, lo, hi, step, tris, colour, kind, bone, ao=0.05):
    """Turn a distance function into a tidy, smoothly shaded Part.

    colour is an rgb or a function (points, normals) -> rgb array.
    """
    v, f = _surface_nets(fn, np.asarray(lo, float), np.asarray(hi, float), step)
    v = v - gradient(fn, v) * fn(v)[:, None]
    v, f = decimate(v, f, tris)
    for _ in range(2):
        g = gradient(fn, v)
        v = v - g * np.clip(fn(v) / np.maximum((g * g).sum(1), 0.2), -step, step)[:, None]
    n = gradient(fn, v, 0.003)
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    col = colour(v, n) if callable(colour) else np.tile(np.asarray(colour, float), (len(v), 1))
    occ = np.ones(len(v))
    if ao:
        for k, dist in enumerate((ao * 0.3, ao * 0.7, ao)):
            occ -= np.clip(dist - fn(v + n * dist), 0, dist) / dist * (0.4, 0.3, 0.25)[k]
    part = Part(v, f, n, np.hstack([col, np.clip(occ, 0.15, 1)[:, None]]), kind, bone if not callable(bone) else "hips")
    if callable(bone):
        part.weights = bone(v)
    return part


def sweep(points, radii, colour, kind, bone, sides=10, up=(0, 0, 1), squash=None, bump=None, caps=True):
    """Tube through points with per-ring radii and hemispherical ends."""
    pts = [np.asarray(p, float) for p in points]
    rad = list(radii)
    if caps:
        d0 = (pts[0] - pts[1]) / np.linalg.norm(pts[0] - pts[1])
        d1 = (pts[-1] - pts[-2]) / np.linalg.norm(pts[-1] - pts[-2])
        angs = (0.02, 0.5, 1.05)
        head = [(pts[0] + d0 * rad[0] * np.cos(a), rad[0] * np.sin(a)) for a in angs]
        tail = [(pts[-1] + d1 * rad[-1] * np.cos(a), rad[-1] * np.sin(a)) for a in reversed(angs)]
        pts = [h[0] for h in head] + pts + [t[0] for t in tail]
        rad = [h[1] for h in head] + rad + [t[1] for t in tail]
    pts = np.array(pts)
    m = len(pts)
    tan = np.gradient(pts, axis=0)
    ang = np.linspace(0, 2 * np.pi, sides + 1)
    v = []
    for i in range(m):
        fr = frame(tan[i], up)
        r = np.full(sides + 1, rad[i])
        if bump is not None:
            r = r * (1 + bump(i / (m - 1), ang))
        x, z = np.cos(ang) * r, np.sin(ang) * r
        if squash is not None:
            x, z = x * squash[0], z * squash[1]
        v.append(pts[i] + np.outer(x, fr[:, 0]) + np.outer(z, fr[:, 2]))
    v = np.concatenate(v)
    f = []
    w = sides + 1
    for i in range(m - 1):
        for j in range(sides):
            a, b = i * w + j, i * w + j + 1
            f += [(a, a + w, b), (b, a + w, b + w)]
    f = np.array(f)
    # Orient outwards.
    mid = v[f].mean(1)
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    ring = np.repeat(pts[:-1] + np.diff(pts, axis=0) / 2, sides * 2, axis=0)
    if ((mid - ring) * fn).sum() < 0:
        f = f[:, ::-1]
    part = Part(v, f, grid_normals(v, f), colour, kind, bone)
    dist = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    part.suv = np.stack([np.tile(ang, m) * max(rad), np.repeat(dist, w)], 1)
    return part


def blob(centre, radii, colour, kind, bone, sides=12, rings=8, flat=None):
    """Ellipsoid; flat clamps local y from below (used for soles)."""
    th = np.linspace(0, np.pi, rings + 1)
    ph = np.linspace(0, 2 * np.pi, sides + 1)
    t, p = np.meshgrid(th, ph, indexing="ij")
    u = np.stack([np.sin(t) * np.cos(p), np.cos(t), np.sin(t) * np.sin(p)], -1).reshape(-1, 3)
    v = u * radii
    if flat is not None:
        v[:, 1] = np.maximum(v[:, 1], flat)
    w = sides + 1
    f = []
    for i in range(rings):
        for j in range(sides):
            a, b = i * w + j, i * w + j + 1
            if i:
                f.append((a, b, a + w))
            if i < rings - 1:
                f.append((b, b + w, a + w))
    f = np.array(f)
    return Part(v + centre, f, grid_normals(v, f), colour, kind, bone)


def sheet(fn, nu, nv, thick, colour, kind, bone):
    """Cloth with real thickness. fn(u, v) -> points for u, v in [0, 1]."""
    u, v = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv), indexing="ij")
    p = fn(u.ravel(), v.ravel())
    f = []
    for i in range(nu - 1):
        for j in range(nv - 1):
            a, b, c, d = i * nv + j, i * nv + j + 1, (i + 1) * nv + j, (i + 1) * nv + j + 1
            f += [(a, b, c), (b, d, c)]
    f = np.array(f)
    n = grid_normals(p, f)
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    edge = np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v)).ravel()
    t = thick * (0.35 + 0.65 * np.minimum(edge * 8, 1))
    top, bot = p + n * t[:, None] / 2, p - n * t[:, None] / 2
    m = len(p)
    rim = [i * nv for i in range(nu)] + [(nu - 1) * nv + j for j in range(1, nv)] + \
          [i * nv + nv - 1 for i in range(nu - 2, -1, -1)] + [j for j in range(nv - 2, 0, -1)]
    side = []
    for a, b in zip(rim, rim[1:] + rim[:1]):
        side += [(a, b, a + m), (b, b + m, a + m)]
    pts = np.concatenate([top, bot])
    faces = np.concatenate([f, f[:, ::-1] + m, np.array(side)])
    nor = np.concatenate([n, -n])
    uv = np.stack([u.ravel(), v.ravel()], 1)
    col = colour(uv) if callable(colour) else np.tile(np.asarray(colour, float), (m, 1))
    part = Part(pts, faces, nor, np.concatenate([col, col * 0.8]), kind, "hips")
    uv2 = np.concatenate([uv, uv])
    span = [np.linalg.norm(np.diff(p.reshape(nu, nv, 3), axis=a), axis=2).sum(a).max() for a in (0, 1)]
    part.suv = uv2 * span
    part.wear = np.concatenate([np.clip(1 - edge * 9, 0, 1)] * 2)
    part.weights = bone(uv2, pts) if callable(bone) else [(bone, np.ones(2 * m))]
    return part
