"""Mesh kit for hand-made parts. Author in Godot space (y up, -Z forward);
`Part.object` converts to Blender space, `bake_ao` folds occlusion into the
vertex colours, `export` writes a .glb. Materials are only named here: the
game maps the names to shared materials in src/vehicles/part_kit.gd."""
import math
import os
import numpy as np
import bpy
import textures
from textures import sample, smooth

OUT = os.path.join(os.path.dirname(__file__), "../../../assets/models/vehicles")
V = lambda *a: np.array(a, float)
TAU = math.tau


def relief_map(name):
    """The texture's own height field drives the mesh, so they agree."""
    h = np.load(os.path.join(os.path.dirname(__file__), f".cache_{name}.npy"))
    h = textures.blur(h, 4)
    return h - h.mean()


BARK = relief_map("bark")


def unit(v):
    return v / (np.linalg.norm(v) + 1e-12)


def lin(h):
    c = np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)]) / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def frame(axis):
    axis = unit(axis)
    ref = V(0, 1, 0) if abs(axis[1]) < 0.9 else V(1, 0, 0)
    u = unit(np.cross(ref, axis))
    return u, np.cross(axis, u)


def frames(path):
    """Rotation-minimising frames along a path."""
    path = np.asarray(path, float)
    T = np.gradient(path, axis=0)
    T /= np.linalg.norm(T, axis=1, keepdims=True) + 1e-12
    U = np.zeros_like(path)
    U[0] = frame(T[0])[0]
    for i in range(1, len(path)):
        u = U[i - 1] - T[i] * np.dot(U[i - 1], T[i])
        U[i] = u / (np.linalg.norm(u) + 1e-12)
    return T, U, np.cross(T, U)


def lengths(path):
    return np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])


# Shapes are drawn on a grid where a cart's button wheel has radius .34, and
# leave here in centimetres (docs/SCALE.md): one drawing unit is 1.5 cm.
# So a real thing of S cm is drawn S / 1.5 long.
UNIT = 1.5


class Part:
    detail = 1.0    # lower for a big part with a great many lashings

    def __init__(self, seed=1):
        self.rng = np.random.default_rng(seed)
        self.chunks = []   # (verts, faces, uvs, material, colours)
        self.n = 0

    def add(self, verts, faces, uvs, mat, color=(1, 1, 1)):
        """faces (F, 3|4) indices; uvs (F, 3|4, 2)."""
        verts = np.asarray(verts, float)
        color = np.broadcast_to(np.asarray(color, float), verts.shape)
        self.chunks.append((verts, np.asarray(faces, int) + self.n, np.asarray(uvs, float), mat, color))
        self.n += len(verts)

    def grid(self, rows, mat, color=(1, 1, 1), closed=True, uvscale=(1, 1), flip=False, vlen=None, uvoffset=(0, 0), uvs=None):
        """rows (R, S, 3); closed wraps in S. Normals face outward for rings
        that run counter-clockwise seen from the end of the path."""
        rows = np.asarray(rows, float)
        R, S = rows.shape[:2]
        if vlen is None:
            vlen = np.arange(R) / max(1, R - 1)
        cols = S if closed else S - 1
        r, s = np.mgrid[0:R - 1, 0:cols]
        r, s = r.ravel(), s.ravel()
        t = (s + 1) % S
        faces = np.stack([r * S + s, r * S + t, (r + 1) * S + t, (r + 1) * S + s], 1)
        if uvs is None:
            q = np.asarray(vlen, float) * uvscale[1] + uvoffset[1]
            u0, u1 = s / cols * uvscale[0] + uvoffset[0], (s + 1) / cols * uvscale[0] + uvoffset[0]
            uv = np.stack([np.stack([u0, q[r]], 1), np.stack([u1, q[r]], 1), np.stack([u1, q[r + 1]], 1), np.stack([u0, q[r + 1]], 1)], 1)
        else:   # per-vertex (R, S or S + 1, 2)
            t2 = s + 1 if uvs.shape[1] > S else t
            uv = np.stack([uvs[r, s], uvs[r, t2], uvs[r + 1, t2], uvs[r + 1, s]], 1)
        if flip:
            faces, uv = faces[:, ::-1], uv[:, ::-1]
        col = np.asarray(color, float)
        if col.ndim == 3:
            col = col.reshape(-1, 3)
        self.add(rows.reshape(-1, 3), faces, uv, mat, col)

    def cap(self, ring, mat, color=(1, 1, 1), flip=False, dome=0.0):
        ring = np.asarray(ring, float)
        n = len(ring)
        nrm = unit(np.cross(ring[n // 3] - ring[0], ring[2 * n // 3] - ring[0])) * (-1 if flip else 1)
        i = np.arange(n)
        a, b = i / n * TAU, (i + 1) / n * TAU
        f = np.stack([i, (i + 1) % n, np.full(n, n)], 1)
        u = np.stack([.5 + .47 * np.stack([np.cos(a), np.sin(a)], 1), .5 + .47 * np.stack([np.cos(b), np.sin(b)], 1), np.full((n, 2), .5)], 1)
        if flip:
            f, u = f[:, ::-1], u[:, ::-1]
        self.add(np.vstack([ring, ring.mean(0) + nrm * dome]), f, u, mat, color)

    # -- sticks -------------------------------------------------------------
    def tube(self, path, radii, mat, color=(1, 1, 1), sides=6, uvscale=(1, 1), lump=None, ends=True, offset=(0, 0)):
        path = np.asarray(path, float)
        n = len(path)
        radii = np.broadcast_to(np.asarray(radii, float), (n,))
        _, U, W = frames(path)
        a = np.arange(sides) / sides * TAU
        k = radii[:, None] * (lump if lump is not None else np.ones((n, sides)))
        rows = path[:, None] + (np.cos(a) * k)[..., None] * U[:, None] + (np.sin(a) * k)[..., None] * W[:, None]
        self.grid(rows, mat, color, uvscale=uvscale, vlen=lengths(path), uvoffset=offset)
        if ends:
            c = np.asarray(color, float)
            self.cap(rows[0], mat, c[0, 0] if c.ndim == 3 else c, flip=True)
            self.cap(rows[-1], mat, c[-1, 0] if c.ndim == 3 else c)
        return rows

    def twig(self, a, b, r, bend=0.03, taper=0.86, sides=15, stub=0, tint=None, relief=1.0, chewed=True, paint=None):
        """Stick gathered and gnawed to length by ants. The bark texture's
        height displaces the mesh; both ends show tooth-scalloped pale wood.
        paint: [(t0, t1, '#colour'), ...] hand-daubed bands."""
        a, b = np.asarray(a, float), np.asarray(b, float)
        rng = self.rng
        axis = unit(b - a)
        length = np.linalg.norm(b - a)
        u, w = frame(axis)
        ang = rng.random() * TAU
        side = u * math.cos(ang) + w * math.sin(ang)
        n = max(7, int(length / max(.045, r * .75)) + 2)
        t = np.linspace(0, 1, n)
        path = a + np.outer(t, b - a) + np.outer(np.sin(t * math.pi) * bend, side)
        path += np.outer(np.sin(t * math.pi * 3 + rng.random() * 6) * bend * 0.4, np.cross(axis, side))
        th = np.arange(sides) / sides * TAU
        p1, p2 = rng.random(2) * TAU
        L = t * length
        lump = 1 + .06 * np.sin(2 * th + p1 + L[:, None] * 3) + .045 * np.sin(3 * th + p2 - L[:, None] * 5)
        dark = np.ones((n, sides))
        for _ in range(max(1, int(length / 0.5))):   # knots: a swollen collar round a sunk eye
            k, d = rng.uniform(.10, .90) * length, rng.random() * TAU
            dist = np.hypot((L[:, None] - k) / r, ((th - d + math.pi) % TAU - math.pi) * .95)
            lump += .30 * np.exp(-((dist - .55) / .42) ** 2) - .16 * np.exp(-(dist / .28) ** 2)
            dark *= 1 - .55 * np.exp(-(dist / .34) ** 2)
        off = rng.random(2)
        us, vs = max(1, round(r * 11)), 1 / .72
        lump += sample(BARK, np.broadcast_to(th / TAU * us + off[0], (n, sides)), np.broadcast_to((L * vs + off[1])[:, None], (n, sides))) * .40 * relief
        rad = r * (1 - (1 - taper) * t) * (1 + .05 * np.sin(L * 7 + p1))
        if tint is None:
            k = rng.uniform(.80, 1.22)
            tint = V(k * rng.uniform(1.0, 1.08), k, k * rng.uniform(.90, 1.02))
        col = np.asarray(tint, float) * dark[..., None]
        rows = self.tube(path, rad, "bark", col, sides, (us, vs), lump=lump, ends=False, offset=off)
        if chewed:
            self._gnaw(rows[0], -axis, rad[0], tint, True)
            self._gnaw(rows[-1], axis, rad[-1], tint, False)
        else:
            self.cap(rows[0], "cutwood", tint, flip=True, dome=r * .03)
            self.cap(rows[-1], "cutwood", tint, dome=r * .03)
        for t0, t1, colour in paint or ():
            self._daub(rows, path, t0, t1, colour)
        for _ in range(stub):
            q, d = rng.uniform(.25, .75), rng.random() * TAU
            o = unit(u * math.cos(d) + w * math.sin(d) + axis * .7)
            p = a + (b - a) * q
            self.twig(p + o * r * .4, p + o * r * 2.4, r * .36, 0, .8, 10, 0, tint)
        return path

    def _gnaw(self, ring, out, r, tint, flip):
        """Beaver-cut end: facets left by mandibles, leaving a blunt point."""
        rng = self.rng
        S = len(ring)
        fine = max(S, 20)
        c = ring.mean(0)
        idx = np.arange(fine) / fine * S
        i0 = idx.astype(int) % S
        base = ring[i0] * (1 - idx % 1)[:, None] + ring[(i0 + 1) % S] * (idx % 1)[:, None]
        th = np.arange(fine) / fine * TAU
        bites = 5 + int(rng.integers(0, 3))
        ph = rng.random(4) * TAU
        rows, cols = [base], [np.full((fine, 3), .55) * tint]
        depth = rng.uniform(.30, .52)
        tip = c + out * r * depth + (frame(out)[0] * rng.normal(0, .16) + frame(out)[1] * rng.normal(0, .16)) * r
        K = 8
        for j in range(1, K + 1):
            s = j / K
            shrink = 1 - s ** 1.7
            tier = (s * 2.6 + .22 * np.sin(th * bites + ph[0])) % 1.0     # overlapping rows of bites
            scallop = np.abs(np.sin(th * bites * .5 * (2 if s < .55 else 1) + ph[1] + math.floor(s * 2.6) * 1.3))
            rise = depth * r * (1 - shrink ** 1.5)
            q = (base - c) * shrink * (.98 - .12 * (1 - scallop) * (1 - s))[:, None]
            q = c + q + (tip - c) * (1 - shrink ** 1.5) + np.outer(r * (.10 * scallop - .10 * tier) * (1 - .6 * s) * min(1, j / 2), out)
            rows.append(q)
            shade = (.80 + .34 * scallop - .26 * (tier < .16)) * rng.uniform(.94, 1.06)
            cols.append(np.outer(shade, V(1.42, 1.24, 1.02)))
        rows, cols = np.array(rows), np.array(cols)
        uv = np.zeros((K + 1, fine + 1, 2))
        for j in range(K + 1):
            k = np.linalg.norm(rows[j] - c, axis=1)
            uv[j, :fine] = np.stack([.5 + np.cos(th) * .46 * (1 - j / K), .5 + np.sin(th) * .46 * (1 - j / K)], 1)
        uv[:, fine] = uv[:, 0]
        self.grid(rows, "cutwood", cols, flip=flip, uvs=uv)

    def _daub(self, rows, path, t0, t1, colour):
        """Paint brushed round the stick: a thin skin with a ragged edge."""
        rng = self.rng
        n, S = rows.shape[:2]
        i0, i1 = int(t0 * (n - 1)), max(int(t0 * (n - 1)) + 3, int(t1 * (n - 1)))
        i1 = min(i1, n - 2)
        body = rows[i0:i1 + 1].copy()
        c = path[i0:i1 + 1][:, None]
        out = body - c
        body = body + out / (np.linalg.norm(out, axis=2, keepdims=True) + 1e-9) * .0045
        # drag the two borders along the stick unevenly
        th = np.arange(S)
        for e, s in ((0, 1), (-1, -1)):
            step = body[1] - body[0] if e == 0 else body[-1] - body[-2]
            body[e] += step * (rng.normal(0, .45, S) - .1 * s)[:, None]
            body[e] -= out[e] * .055
        k = np.clip(1 + rng.normal(0, .06, body.shape[:2]), .8, 1.15)
        col = lin(colour) * k[..., None]
        L = lengths(path[i0:i1 + 1])
        self.grid(body, "paint", col, uvscale=(1, 1 / .4), vlen=L, uvoffset=rng.random(2))

    # -- twine ----------------------------------------------------------------
    def cord(self, P, r, color=(1, 1, 1), fuzz=15, sides=9, step=None, taper=None):
        """Three-ply twisted twine. The plies are modelled, not painted: the
        section is a trefoil that turns along the length. fuzz: hairs / unit."""
        P = np.asarray(P, float)
        L = lengths(P)
        pitch = r * 6.4
        n = max(4, int(L[-1] / (step or pitch / (5.2 * self.detail))) + 1)
        sides = sides if self.detail == 1 else 6
        s = np.linspace(0, L[-1], n)
        path = np.stack([np.interp(s, L, P[:, k]) for k in range(3)], 1)
        a = np.arange(sides) / sides * TAU
        twist = s / pitch * TAU
        rng = self.rng
        lobe = np.abs(np.cos(1.5 * (a[None] - twist[:, None]))) ** .75     # 1 on a ply, 0 in the groove
        k = .66 + .40 * lobe
        thick = r * (1 + .06 * np.sin(s / r * .23 + rng.random() * 6) + .04 * np.sin(s / r * .71))
        if taper is not None:
            thick = thick * np.interp(s / L[-1], [0, 1], taper)
        _, U, W = frames(path)
        kk = k * thick[:, None]
        rows = path[:, None] + (np.cos(a) * kk)[..., None] * U[:, None] + (np.sin(a) * kk)[..., None] * W[:, None]
        tone = (.34 + .66 * lobe ** .8)[..., None] * np.array([1, 1, 1])
        tone = tone * np.stack([np.ones_like(lobe), .80 + .20 * lobe, .62 + .38 * lobe], -1)   # grooves glow warmer
        # fibres run with the plies
        aa = np.append(a, TAU)
        uv = np.stack([np.broadcast_to(aa / TAU * 3, (n, sides + 1)) - (twist / TAU * 3)[:, None], np.broadcast_to((s / .11)[:, None], (n, sides + 1))], -1)
        self.grid(rows, "thread", tone * np.asarray(color, float), uvs=uv)
        self.cap(rows[0], "thread", np.asarray(color, float) * .7, flip=True)
        self.cap(rows[-1], "thread", np.asarray(color, float) * .7)
        self.fuzz(path, r, int(L[-1] * fuzz), color)
        return path

    def fuzz(self, P, r, count, color=(1, 1, 1), reach=1.0):
        """Flyaway fibres standing off the twine."""
        rng = self.rng
        P = np.asarray(P, float)
        for _ in range(int(count * .55)):
            i = int(rng.integers(0, len(P) - 1))
            t = unit(P[i + 1] - P[i])
            u, w = frame(t)
            a = rng.random() * TAU
            o = u * math.cos(a) + w * math.sin(a)
            L = r * rng.uniform(1.0, 3.6) * reach
            curl = np.cross(t, o) * rng.normal(0, .9) * L + rng.normal(0, .3, 3) * L
            lay = t * rng.uniform(-1.1, 1.1)
            q = np.array([P[i] + o * r * .8 + (o * .55 + lay) * L * k + curl * k * k - V(0, L * .25 * k * k, 0) for k in (0, .3, .65, 1)])
            self.tube(q, np.array([.17, .15, .12, .05]) * r, "fuzz", lin("#ffd36a") * np.asarray(color) * rng.uniform(.7, 1.1), 3, ends=False)

    def fray(self, end, d, r, color=(1, 1, 1), strands=11, length=5.0):
        """Unravelled end: three plies part, then split into fibres."""
        rng = self.rng
        d = unit(d)
        u, w = frame(d)
        for i in range(strands):
            a = i / strands * TAU + rng.normal(0, .3)
            o = u * math.cos(a) + w * math.sin(a)
            L = r * length * rng.uniform(.6, 1.2)
            sp = rng.uniform(.25, .75)
            q = np.array([end + o * r * .45 * (1 - k * .2) + (d + o * sp * k) * L * k - V(0, .30 * L * k * k, 0) + np.cross(d, o) * math.sin(k * 3 + i) * L * .12 for k in np.linspace(0, 1, 6)])
            self.tube(q, np.array([.24, .20, .17, .13, .09, .03]) * r, "fuzz", lin("#ffcf62") * np.asarray(color) * rng.uniform(.65, 1.1), 3, ends=False)

    def _hull(self, center, n1, n2, ax, h1, h2, at, slab):
        """Taut outline of everything already built that crosses this plane:
        radius from the centre for each of 72 directions."""
        th = np.arange(72) / 72 * TAU
        d = np.stack([np.cos(th), np.sin(th)], 1)
        pts = np.concatenate([c[0] for c in self.chunks if c[3] != "fuzz"]) - center
        q = pts @ ax
        pts = pts[np.abs(q - at) < slab]
        xy = np.stack([pts @ n1, pts @ n2], 1)
        xy = xy[(np.abs(xy[:, 0]) < h1) & (np.abs(xy[:, 1]) < h2)]
        if len(xy) < 3:
            return np.full(72, min(h1, h2) * .7)
        support = (xy @ d.T).max(0)                       # convex support function
        ang = (d @ d.T)                                   # radius = min over supporting lines
        with np.errstate(divide="ignore"):
            rad = np.where(ang > .02, np.maximum(support, .004)[None] / np.maximum(ang, .02), 9.0).min(1)
        return rad

    def lash(self, center, n1, n2, h1, h2, turns=4, r=0.021, spread=None, color=(1, 1, 1), seg=30, tail=True, fuzz=15, slack=.012):
        """Twine wound tight round whatever has been built at a joint. The loop
        lies in the plane (n1, n2) and creeps along the third axis; h1 and h2
        bound the sticks it takes in."""
        n1, n2 = unit(np.asarray(n1, float)), unit(np.asarray(n2, float))
        ax = np.cross(n1, n2)
        rng = self.rng
        center = np.asarray(center, float)
        spread = r * 1.86 if spread is None else spread
        whole = int(math.ceil(turns)) + 1
        offs = (np.arange(whole + 1) - turns / 2) * spread
        hulls = np.array([self._hull(center, n1, n2, ax, h1, h2, o, r * 1.3) for o in offs])
        cnt = max(8, int(turns * seg))
        a = np.linspace(0, turns * TAU, cnt)
        k = a / TAU
        i = np.minimum(k.astype(int), whole - 1)
        f = k - i
        j = (k % 1) * 72
        j0 = j.astype(int) % 72
        jf = j - np.floor(j)
        at = lambda h: hulls[h, j0] * (1 - jf) + hulls[h, (j0 + 1) % 72] * jf
        rad = at(i) * (1 - f) + at(np.minimum(i + 1, whole)) * f
        rad = rad + r * (.80 + slack * 8 * np.sin(a * .77 + rng.random() * 6))
        P = center + np.outer(rad * np.cos(a), n1) + np.outer(rad * np.sin(a), n2) + np.outer((k - turns / 2) * spread + r * .35 * np.sin(a * .43 + rng.random() * 6), ax)
        self.cord(P, r, color, fuzz)
        if tail:
            self.knot(P[-1], unit(P[-1] - center), ax, r, color)
        return P

    def knot(self, at, out, ax, r, color=(1, 1, 1), length=.17):
        """Two overhand loops cinched together, with frayed ends."""
        rng = self.rng
        up = np.cross(out, ax)
        c = at + out * r * 1.0
        for s in (1, -1):
            t = np.linspace(0, TAU * .92, 20)
            q = c + np.outer(np.cos(t) * r * 1.75, ax * .8 + up * .6 * s) + np.outer(np.sin(t) * r * 1.35, out) + np.outer(np.sin(t * .5) * r * .9, up * s)
            self.cord(q, r * .95, color, 25)
        for s in (-1, 1):
            L = length * rng.uniform(.75, 1.2)
            d = unit(out * .75 + ax * s * .8 + V(0, -.15, 0))
            q = np.array([c + d * L * k + V(0, -.75 * L * k * k, 0) + ax * .10 * L * math.sin(k * 5 + s) for k in np.linspace(0, 1, 14)])
            self.cord(q, r * .92, color, 30)
            self.fray(q[-1], q[-1] - q[-2], r, color)

    def cross_lash(self, center, out, along, up, h_out, h, r=0.021, turns=3, color=(1, 1, 1), tail=True):
        """An X of twine over a crossing, as on the concept cart."""
        d1 = unit(np.asarray(along, float) + np.asarray(up, float))
        d2 = unit(np.asarray(along, float) - np.asarray(up, float))
        self.lash(center, out, d1, h_out, h, turns, r, None, color, tail=False)
        self.lash(center, out, d2, h_out * 1.0 + r * 1.5, h * 1.06, turns, r, None, color, tail=tail)

    # -- solids -----------------------------------------------------------------
    def blob(self, c, radii, mat, color=(1, 1, 1), sides=12, rings=8, noise=0.0, uv=(2, 2), axes=None):
        ph = self.rng.random(6) * TAU
        p = (np.arange(rings + 1) / rings * math.pi)[:, None]
        t = np.arange(sides) / sides * TAU
        d = np.stack([np.sin(p) * np.cos(t), np.broadcast_to(-np.cos(p), (rings + 1, sides)), -np.sin(p) * np.sin(t)], -1)
        x, y, z = d[..., 0], d[..., 1], d[..., 2]
        k = 1 + noise * (np.sin(x * 3 + ph[0]) * np.cos(z * 2.7 + ph[1]) + .6 * np.sin(y * 5 + ph[2] + x * 3) + .35 * np.sin(z * 8 + ph[3]) * np.sin(x * 7 + ph[4]))
        q = d * k[..., None] * np.asarray(radii, float)
        if axes is not None:
            q = q @ np.asarray(axes).T
        self.grid(q + np.asarray(c, float), mat, color, uvscale=uv)

    def lathe(self, profile, mat, axis_origin=(0, 0, 0), color=(1, 1, 1), sides=48, radial=None, tile=.55, chips=None, chipcolor=None):
        """profile: (x, r) pairs revolved about X. radial(theta, i) scales r.
        chips: (count, depth) knocked out of the rim, tinted chipcolor."""
        rng = self.rng
        prof = np.asarray(profile, float)
        R = prof[:, 1].max()
        th = np.arange(sides) / sides * TAU
        k = np.ones((len(prof), sides))
        if radial:
            k = np.array([[radial(t, i) for t in th] for i in range(len(prof))])
        dx = np.zeros_like(k)
        col = np.ones((len(prof), sides, 3)) * np.asarray(color, float)
        rimness = smooth(prof[:, 1] / R, .84, .95)
        side = np.sign(prof[:, 0]) * smooth(np.abs(prof[:, 0]) / np.abs(prof[:, 0]).max(), .2, .7)
        for _ in range(chips[0] if chips else 0):
            t0, wd, face, deep = rng.random() * TAU, rng.uniform(.035, .16), rng.choice([-1, 1]), rng.uniform(.35, 1)
            x = ((th - t0 + math.pi) % TAU - math.pi) / wd
            # conchoidal: flat floor, sharp ragged lip
            g = smooth(1.15 - np.abs(x) + .18 * np.sin(x * 7 + t0 * 9), 0, .5)
            g = g[None] * (rimness * np.clip(.25 + .75 * face * side, 0, 1))[:, None] * deep
            k -= g * chips[1]
            dx -= np.sign(prof[:, :1]) * g * chips[1] * R * .55
            if chipcolor is not None:
                q = np.clip(g * 2.0, 0, .85)[..., None]
                col = col * (1 - q) + np.asarray(chipcolor) * q
        rows = np.stack([prof[:, :1] + dx, prof[:, 1:] * k * np.cos(th), prof[:, 1:] * k * np.sin(th)], -1)
        off = rng.random(2)
        around = max(1, round(TAU * R / tile))
        # flat faces get planar mapping, rims get cylindrical
        S = sides
        i, s = np.mgrid[0:len(prof) - 1, 0:S]
        i, s = i.ravel(), s.ravel()
        t = (s + 1) % S
        faces = np.stack([i * S + s, i * S + t, (i + 1) * S + t, (i + 1) * S + s], 1)
        flat = rows.reshape(-1, 3)
        planar = flat[faces][:, :, 1:] / tile + off
        ang = np.stack([s, s + 1, s + 1, s], 1) / S * around
        cyl = np.stack([ang, flat[faces][:, :, 0] / tile], -1)
        isflat = (np.abs(np.diff(prof[:, 1])) > np.abs(np.diff(prof[:, 0])))[i]
        self.add(flat + np.asarray(axis_origin, float), faces, np.where(isflat[:, None, None], planar, cyl), mat, col.reshape(-1, 3))

    def soil(self, center, r0, r1, colour="#5a3a22", axis=0):
        """Dust and mud caked toward a wheel's rim."""
        out = []
        for v, f, u, m, c in self.chunks:
            d = v - np.asarray(center, float)
            d = np.delete(d, axis, 1)
            k = smooth(np.linalg.norm(d, axis=1), r0, r1)
            k = k * np.clip(.62 + .5 * np.sin(np.arctan2(d[:, 0], d[:, 1]) * 5 + 1) * np.sin(np.arctan2(d[:, 0], d[:, 1]) * 11), .15, 1)
            out.append((v, f, u, m, c * (1 - k[:, None]) + lin(colour) * k[:, None]))
        self.chunks = out

    # -- output -----------------------------------------------------------------
    def absorb(self, other, at, turn=(1, 1, 1)):
        """Add another part's shapes at a place, optionally with axes flipped
        (two of them, so that faces still point outwards)."""
        for v, f, u, m, c in other.chunks:
            self.chunks.append((v * np.asarray(turn) + at, f + self.n, u, m, c))
        self.n += other.n

    def grow(self, k):
        """Redraw everything so far k times the size (number or x, y, z)."""
        self.chunks = [(v * k, f, u, m, c) for v, f, u, m, c in self.chunks]

    def object(self, name, sharp=48):
        me = bpy.data.meshes.new(name)
        verts = np.concatenate([c[0] for c in self.chunks])
        verts = np.stack([verts[:, 0], -verts[:, 2], verts[:, 1]], 1) * UNIT
        loops = np.concatenate([c[1].ravel() for c in self.chunks])
        sizes = np.concatenate([np.full(len(c[1]), c[1].shape[1]) for c in self.chunks])
        names = list(dict.fromkeys(c[3] for c in self.chunks))
        mats = np.concatenate([np.full(len(c[1]), names.index(c[3])) for c in self.chunks])
        me.vertices.add(len(verts))
        me.vertices.foreach_set("co", verts.ravel())
        me.loops.add(len(loops))
        me.loops.foreach_set("vertex_index", loops)
        me.polygons.add(len(sizes))
        me.polygons.foreach_set("loop_start", np.concatenate([[0], np.cumsum(sizes)[:-1]]))
        for n in names:
            me.materials.append(bpy.data.materials.get(n) or bpy.data.materials.new(n))
        me.polygons.foreach_set("material_index", mats)
        me.uv_layers.new(name="UVMap").data.foreach_set("uv", np.concatenate([c[2].reshape(-1, 2) for c in self.chunks]).ravel())
        col = np.concatenate([c[4] for c in self.chunks])
        me.color_attributes.new("Color", "FLOAT_COLOR", "POINT").data.foreach_set("color", np.hstack([col, np.ones((len(col), 1))]).ravel())
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        me.update(calc_edges=True)
        me.shade_smooth()
        me.set_sharp_from_angle(angle=math.radians(sharp))
        return ob


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.engine = "CYCLES"
    bpy.context.scene.cycles.device = "CPU"
    bpy.context.scene.render.threads_mode = "FIXED"
    bpy.context.scene.render.threads = 2


def bake_ao(objects, reach=0.45, samples=48, strength=0.9, floor=None):
    """Cycles occlusion baked to vertices and multiplied into the colours."""
    scene = bpy.context.scene
    scene.cycles.samples = samples
    if scene.world is None:
        scene.world = bpy.data.worlds.new("w")
    scene.world.light_settings.distance = reach * UNIT
    extra = None
    if floor is not None:
        bpy.ops.mesh.primitive_plane_add(size=30, location=(0, 0, floor))
        extra = bpy.context.object
    for ob in objects:
        me = ob.data
        ao = me.color_attributes.new("AO", "FLOAT_COLOR", "POINT")
        me.color_attributes.active_color = ao
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        scene.render.bake.target = "VERTEX_COLORS"
        bpy.ops.object.bake(type="AO", target="VERTEX_COLORS")
        n = len(me.vertices)
        a, c = np.empty(n * 4), np.empty(n * 4)
        me.color_attributes["AO"].data.foreach_get("color", a)
        me.color_attributes["Color"].data.foreach_get("color", c)
        occ = 1 - strength * (1 - np.clip(a.reshape(n, 4)[:, 0], 0, 1))
        c = c.reshape(n, 4)
        c[:, :3] *= np.stack([occ ** .92, occ ** 1.06, occ ** 1.18], 1)   # creases go warm, not grey
        me.color_attributes["Color"].data.foreach_set("color", c.ravel())
        me.color_attributes.remove(me.color_attributes["AO"])
        me.color_attributes.active_color = me.color_attributes["Color"]
    if extra:
        bpy.data.objects.remove(extra)


def export(name, objects):
    bpy.ops.object.select_all(action="DESELECT")
    tris = 0
    for ob in objects:
        ob.select_set(True)
        ob.data.calc_loop_triangles()
        tris += len(ob.data.loop_triangles)
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", export_format="GLB", use_selection=True, export_yup=True,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_animations=False, export_materials="EXPORT", export_tangents=False)
    print(f"PART {name}: {tris} tris, {os.path.getsize(f'{OUT}/{name}.glb') // 1024} KB", flush=True)
