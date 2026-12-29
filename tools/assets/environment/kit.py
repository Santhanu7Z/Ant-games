"""Mesh-building kit for the yard's models. Coordinates are Godot's (y up), one unit is Pip's height / 1.5.

Vertex colours are stored as sRGB values and decoded by the shaders. Ambient occlusion is baked into them.
Alpha is free for shaders to use: translucency on plants, moss amount on props.
"""
import math
import os

import bpy
import numpy as np
from mathutils import Vector, noise as mnoise
from mathutils.bvhtree import BVHTree

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../../assets/models/environment"))
TAU = math.tau
UP = np.array([0.0, 1.0, 0.0])


def rgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255.0


def mix(a, b, t):
    a = rgb(a) if isinstance(a, str) else np.asarray(a, float)
    b = rgb(b) if isinstance(b, str) else np.asarray(b, float)
    return a * (1 - t) + b * t


def v3(*p):
    return np.array(p, float)


def unit(v):
    v = np.asarray(v, float)
    return v / max(np.linalg.norm(v), 1e-9)


def fbm(p, scale=1.0, octaves=3, seed=0.0):
    q = Vector((p[0] * scale + seed * 7.13, p[1] * scale - seed * 3.7, p[2] * scale + seed * 1.9))
    return mnoise.fractal(q, 1.0, 2.0, octaves, noise_basis="PERLIN_ORIGINAL")


def curve(points, n):
    """Catmull-Rom resample through the control points."""
    p = [np.asarray(q, float) for q in points]
    if len(p) == 2:
        return [p[0] + (p[1] - p[0]) * i / (n - 1) for i in range(n)]
    p = [2 * p[0] - p[1]] + p + [2 * p[-1] - p[-2]]
    out = []
    for i in range(n):
        t = i / (n - 1) * (len(p) - 3)
        k = min(int(t), len(p) - 4)
        t -= k
        a, b, c, d = p[k:k + 4]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out


class Mesh:
    def __init__(self, seed=1):
        self.v, self.c, self.f, self.uv, self.m, self.s = [], [], [], [], [], []
        self.rng = np.random.default_rng(seed)

    # --- raw surfaces -------------------------------------------------
    def grid(self, pos, uvs, cols, mat, wrap=False, smooth=True):
        """pos, uvs, cols are [rows][cols]. Faces wind so that du x dv points outward."""
        base = len(self.v)
        rows, n = len(pos), len(pos[0])
        for r in range(rows):
            self.v += [np.asarray(p, float) for p in pos[r]]
            self.c += [np.append(np.asarray(k, float), 1.0)[:4] for k in cols[r]]
        for r in range(rows - 1):
            for i in range(n - 1 if not wrap else n):
                j = (i + 1) % n
                self.f.append((base + r * n + i, base + r * n + j, base + (r + 1) * n + j, base + (r + 1) * n + i))
                u = [uvs[r][i], uvs[r][i + 1], uvs[r + 1][i + 1], uvs[r + 1][i]]
                self.uv.append(u)
                self.m.append(mat)
                self.s.append(smooth)
        return base

    def fan(self, ring, centre, col, mat, uv_scale=1.0, flip=False):
        base = len(self.v)
        self.v += [np.asarray(p, float) for p in ring] + [np.asarray(centre, float)]
        self.c += [np.append(col, 1.0)[:4]] * (len(ring) + 1)
        n = len(ring)
        for i in range(n):
            f = (base + i, base + (i + 1) % n, base + n)
            u = [(self.v[k] - centre)[[0, 2]] * uv_scale + 0.5 for k in f]
            if flip:
                f, u = f[::-1], u[::-1]
            self.f.append(f)
            self.uv.append(u)
            self.m.append(mat)
            self.s.append(True)

    # --- solids ---------------------------------------------------------
    def tube(self, points, radii, mat="bark", col="#7a5236", col2=None, sides=8, segs=None, rough=0.0, caps=True,
             flat=1.0, ends="#b98d5d", uv=0.35, seed=None, smooth=True, alpha=1.0):
        """Round limb along points. radii may be a number or list spread along the length."""
        seed = self.rng.uniform(0, 50) if seed is None else seed
        segs = segs or max(2, len(points))
        if mat == "thread":
            uv = 1 / (np.max(radii) * 10)  # one twist of the plies every few thicknesses
        across = None
        if mat == "bark":
            around = TAU * np.max(radii)
            across = max(1, round(around / .9))
            uv = across / around
        path = curve(points, segs)
        radii = np.interp(np.linspace(0, 1, segs), np.linspace(0, 1, np.size(radii)), np.atleast_1d(radii)) \
            if np.size(radii) > 1 else np.full(segs, float(radii if np.isscalar(radii) else radii[0]))
        side = None
        pos, uvs, cols, dist = [], [], [], 0.0
        ca, cb = rgb(col) if isinstance(col, str) else col, None
        cb = (rgb(col2) if isinstance(col2, str) else col2) if col2 is not None else ca * 0.72
        for i in range(segs):
            t = unit(path[min(i + 1, segs - 1)] - path[max(i - 1, 0)])
            if side is None:
                side = unit(np.cross(t, UP if abs(t[1]) < 0.9 else v3(1, 0, 0)))
            side = unit(side - t * side.dot(t))
            up = np.cross(side, t)
            if i:
                dist += np.linalg.norm(path[i] - path[i - 1])
            ring, ru, rc = [], [], []
            for k in range(sides):
                a = -k / sides * TAU
                d = side * math.cos(a) + up * math.sin(a) * flat
                n = fbm(path[i] * 1.0 + d * radii[i] * 1.5, 0.9 / max(radii[i], .05) ** 0.7, 3, seed) if rough or col2 is not None else 0
                ring.append(path[i] + d * radii[i] * (1 + rough * n))
                tone = ca * (1 - min(max(0.5 - n * 0.9, 0), 1)) + cb * min(max(0.5 - n * 0.9, 0), 1)
                rc.append(np.append(tone, alpha))
            for k in range(sides + 1):
                ru.append((k / sides * (across or max(1, round(TAU * max(radii) * uv))), dist * uv))
            pos.append(ring); uvs.append(ru); cols.append(rc)
        self.grid(pos, uvs, cols, mat, wrap=True, smooth=smooth)
        if caps:
            e = np.append(rgb(ends) if isinstance(ends, str) else ends, alpha)
            t0, t1 = unit(path[1] - path[0]), unit(path[-1] - path[-2])
            mat = "wood" if mat == "bark" else mat  # a cut shows the wood inside
            self.fan(pos[0], path[0] - t0 * radii[0] * 0.18, e, mat, 0.6, True)
            self.fan(pos[-1], path[-1] + t1 * radii[-1] * 0.18, e, mat, 0.6)
        return path

    def twig(self, a, b, r, col="#7a5236", sides=8, segs=7, bend=0.06, knots=1, **kw):
        """A crooked natural stick with cut ends and the odd snapped side shoot."""
        a, b = np.asarray(a, float), np.asarray(b, float)
        L = np.linalg.norm(b - a)
        pts = [a + (b - a) * i / 4 + self.rng.normal(size=3) * bend * L * 0.35 * (0 < i < 4) for i in range(5)]
        rr = [r * (1.08 - 0.22 * i / 6 + self.rng.uniform(-.09, .09)) for i in range(7)]
        path = self.tube(pts, rr, col=col, sides=sides, segs=segs, rough=kw.pop("rough", 0.22), **kw)
        for _ in range(knots):
            k = self.rng.integers(1, segs - 1)
            d = unit(np.cross(b - a, self.rng.normal(size=3))) * 0.8 + unit(b - a) * 0.6
            # A swollen collar, then a tapering shoot snapped off to pale wood.
            c2 = kw.get("col2")
            self.tube([path[k], path[k] + unit(d) * r * 1.2, path[k] + unit(d) * r * 1.9 + unit(b - a) * r * .5], [r * .78, r * .50, r * .36, r * .30], col=col, col2=c2, sides=12, segs=7, rough=0.3)
        return path

    def plank(self, a, b, width, thick, mat="wood", col="#94704a", col2=None, up=UP, wobble=0.02, segs=6, chamfer=0.22, uv=0.4, point=0.0):
        """Hand-cut board from a to b with softened edges. point > 0 cuts a picket tip of that length."""
        a, b = np.asarray(a, float), np.asarray(b, float)
        t = unit(b - a)
        s = unit(np.cross(t, up))
        n = np.cross(s, t)
        L = np.linalg.norm(b - a)
        c = thick * chamfer
        w, h = width / 2, thick / 2
        shape = [(w, -h + c), (w, h - c), (w - c, h), (w * .33, h), (-w * .33, h), (-w + c, h), (-w, h - c), (-w, -h + c), (-w + c, -h), (w - c, -h)][::-1]
        seed = self.rng.uniform(0, 90)
        ca = rgb(col) if isinstance(col, str) else col
        cb = (rgb(col2) if isinstance(col2, str) else col2) if col2 is not None else ca * 0.78
        ts = [0, c / L] + list(np.linspace(0, 1, segs)[1:-1]) + [1 - c / L, 1]
        if point:
            ts = [0, c / L] + list(np.linspace(0, 1 - point / L, segs)[1:]) + [1 - point / L * .5, 1 - c / L, 1]
        pos, uvs, cols = [], [], []
        per = np.cumsum([0] + [np.hypot(shape[i][0] - shape[(i + 1) % 10][0], shape[i][1] - shape[(i + 1) % 10][1]) for i in range(10)])
        off = self.rng.uniform(0, 5)
        for q in ts:
            end = 1 - (c / w if q in (0, 1) else 0)
            taper = min(1.0, (1 - q) * L / point * 0.94 + 0.06) if point and q > 1 - point / L else 1.0
            ring, rc = [], []
            for x, y in shape:
                p = a + t * q * L + s * x * end * taper + n * y * (1 - (c / h * .6 if q in (0, 1) else 0))
                k = fbm(p, 0.35 / max(width, .1) ** .5, 2, seed)
                ring.append(p + (n * 0.6 + s) * k * wobble * width * 2)
                g = min(max(0.5 + fbm(v3(x * 3 / width, q * L * .2, seed), 1.0, 2) * 1.2, 0), 1)
                rc.append(ca * g + cb * (1 - g))
            pos.append(ring); cols.append(rc)
            uvs.append([(per[i] * uv + off, q * L * uv * 0.5 + off) for i in range(11)])
        self.grid(pos, uvs, cols, mat, wrap=True)
        for ring, q, fl in ((pos[0], a, True), (pos[-1], b, False)):
            self.fan(ring, np.mean(ring, axis=0), ca * 1.08, mat, 0.5, fl)

    def blob(self, centre, radii, mat="stone", col="#9a8b78", col2=None, seg=16, rings=10, rough=0.15, scale=1.2, seed=None, basis=None,
             floor=None, uv=0.5, facet=0.0, alpha=1.0):
        """Lumpy ellipsoid: stones, seeds, moss, mud."""
        seed = self.rng.uniform(0, 90) if seed is None else seed
        centre, radii = np.asarray(centre, float), np.asarray(radii, float) * np.ones(3)
        ca = rgb(col) if isinstance(col, str) else col
        cb = (rgb(col2) if isinstance(col2, str) else col2) if col2 is not None else ca * 0.78
        pos, uvs, cols = [], [], []
        for r in range(rings + 1):
            ph = math.pi * r / rings
            ring, ru, rc = [], [], []
            for k in range(seg):
                th = k / seg * TAU
                d = v3(math.sin(ph) * math.cos(th), -math.cos(ph), -math.sin(ph) * math.sin(th))
                n = fbm(d, scale, 3, seed)
                if facet:
                    n -= facet * abs(fbm(d, scale * .8, 1, seed + 5))
                p = d * radii * (1 + rough * n)
                if basis is not None:
                    p = basis @ p
                p = p + centre
                if floor is not None and p[1] < floor:
                    p[1] = floor + (p[1] - floor) * 0.15
                ring.append(p)
                g = min(max(0.5 + n * 0.9, 0), 1)
                rc.append(np.append(ca * g + cb * (1 - g), alpha))
            for k in range(seg + 1):
                ru.append((k / seg * TAU * max(radii[0], radii[2]) * uv, -math.cos(ph) * radii[1] * uv * 1.5))
            pos.append(ring); uvs.append(ru); cols.append(rc)
        self.grid(pos, uvs, cols, mat, wrap=True)

    def lathe(self, profile, mat, col, seg=32, centre=(0, 0, 0), rough=0.0, seed=0.0, uv=0.3, col_fn=None, wave=None):
        """Revolve (radius, y) pairs listed bottom to top."""
        centre = np.asarray(centre, float)
        base = rgb(col) if isinstance(col, str) else col
        pos, uvs, cols, dist = [], [], [], 0.0
        for i, (r, y) in enumerate(profile):
            if i:
                dist += math.hypot(r - profile[i - 1][0], y - profile[i - 1][1])
            ring, rc = [], []
            for k in range(seg):
                a = k / seg * TAU
                d = v3(math.cos(a), 0, -math.sin(a))
                n = fbm(d * r + v3(0, y, 0), 0.7, 3, seed) if rough or col_fn is None else 0
                w = wave(a, y) if wave else 0
                ring.append(centre + d * (r * (1 + w) + rough * n) + v3(0, y + rough * n * 0.3, 0))
                rc.append(col_fn(a, y, r, n) if col_fn else base * (1 + 0.18 * n))
            pos.append(ring); cols.append(rc)
            uvs.append([(k / seg * max(1, round(TAU * r * uv + .5)), dist * uv) for k in range(seg + 1)])
        self.grid(pos, uvs, cols, mat, wrap=True)

    def sheet(self, fn, nu, nv, mat, col_fn, uv_fn=None):
        """Parametric surface; fn(u, v) with u and v in 0..1."""
        us, vs = np.linspace(0, 1, nu), np.linspace(0, 1, nv)
        self.grid([[fn(u, v) for u in us] for v in vs], [[(uv_fn or (lambda a, b: (a, b)))(u, v) for u in us] for v in vs],
                  [[col_fn(u, v) for u in us] for v in vs], mat)

    def wrap(self, p, axis, r, turns=4, thick=0.022, col="#d9a02c", ply=False):
        """Yellow thread binding wound around a joint."""
        axis = unit(axis)
        s = unit(np.cross(axis, v3(.3, .9, .2)))
        t = np.cross(axis, s)
        n = turns * 9
        pts = [np.asarray(p) + (s * math.cos(i / 9 * TAU) + t * math.sin(i / 9 * TAU)) * (r + thick * .6) + axis * (i / n - .5) * turns * thick * 2.0
               + self.rng.normal(size=3) * thick * .16 for i in range(n + 1)]
        if ply:
            # Smooth the core and both plies on the same helical path.
            n *= 2
            pts = curve(pts, n + 1)
        self.tube(pts, thick, "thread", col, mix(col, "#8a5a14", .6), sides=6, segs=n + 1, ends=col)
        if ply:
            for phase in (0, math.pi):
                strand = []
                for i in range(n * 4):
                    j, f = divmod(i, 4)
                    q = pts[j] + (pts[j+1] - pts[j]) * f / 4
                    radial = unit(q - p - axis * axis.dot(q - p))
                    a = phase + TAU * i / 7
                    strand.append(q + thick * .94 * (radial * math.cos(a) + axis * math.sin(a)))
                self.tube(strand, thick * .26, "thread", mix(col, "#f4dc95", .43), None, 5, len(strand))
        for i in range(turns * 3):  # stray fibres roughen the outline
            q = pts[self.rng.integers(len(pts))]
            o = unit(q - np.asarray(p) - axis * axis.dot(q - np.asarray(p)))
            e = unit(np.cross(axis, o) + self.rng.normal(size=3) * .5)
            self.tube([q + o * thick * .8, q + o * thick * 2.0 + e * thick * 1.6, q + o * thick * 1.7 + e * thick * 4.0], [thick * .13, thick * .05], "thread", mix(col, "#fff0c8", .35), None, 3, 4, caps=False)

    def add(self, other, offset=(0, 0, 0), yaw=0.0, scale=1.0, basis=None):
        base = len(self.v)
        c, s = math.cos(yaw), math.sin(yaw)
        R = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
        if basis is not None:
            R = basis @ R
        self.v += [R @ (p * scale) + np.asarray(offset, float) for p in other.v]
        self.c += other.c
        self.f += [tuple(i + base for i in f) for f in other.f]
        self.uv += other.uv
        self.m += other.m
        self.s += other.s

    # --- output ---------------------------------------------------------
    def bake_ao(self, strength=0.75, reach=2.0, rays=20, ground=True):
        verts = [Vector(p) for p in self.v]
        faces = [f for f in self.f]
        if ground:
            k = len(verts)
            verts += [Vector(p) for p in ((-99, -.02, -99), (-99, -.02, 99), (99, -.02, 99), (99, -.02, -99))]
            faces = faces + [(k, k + 1, k + 2, k + 3)]
        tree = BVHTree.FromPolygons(verts, faces)
        normals = np.zeros((len(self.v), 3))
        for f in self.f:
            n = np.cross(self.v[f[1]] - self.v[f[0]], self.v[f[2]] - self.v[f[0]])
            for i in f:
                normals[i] += n
        i = np.arange(rays) + 0.5
        ph, th = np.arccos(np.sqrt(1 - i / rays)), TAU * i * 0.618034
        hemi = np.stack([np.sin(ph) * np.cos(th), np.sin(ph) * np.sin(th), np.cos(ph)], 1)
        for k, p in enumerate(self.v):
            n = unit(normals[k])
            s = unit(np.cross(n, v3(.31, .73, .61)))
            t = np.cross(n, s)
            hit = 0.0
            o = Vector(p + n * reach * 0.012)
            for h in hemi:
                loc, _, _, d = tree.ray_cast(o, Vector(s * h[0] + t * h[1] + n * h[2]), reach)
                if loc is not None:
                    hit += 1 - (d / reach) * 0.8
            c = self.c[k].copy()
            c[:3] *= (1 - strength * hit / rays)
            self.c[k] = c

    def shift(self, fn):
        self.v = [np.asarray(fn(p), float) for p in self.v]

    def tris(self):
        return sum(len(f) - 2 for f in self.f)

    def to_blender(self, name):
        me = bpy.data.meshes.new(name)
        me.from_pydata([(p[0], -p[2], p[1]) for p in self.v], [], self.f)
        names = list(dict.fromkeys(self.m))
        for n in names:
            me.materials.append(material(n))
        me.polygons.foreach_set("material_index", [names.index(n) for n in self.m])
        me.polygons.foreach_set("use_smooth", self.s)
        layer = me.uv_layers.new(name="UVMap")
        layer.data.foreach_set("uv", np.array([c for u in self.uv for c in u], float).ravel())
        attr = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
        attr.data.foreach_set("color", np.clip(np.array(self.c), 0, 1).ravel())
        me.color_attributes.active_color = attr
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        return ob


def material(name):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_backface_culling = True
    return m


def export(file, meshes):
    """Write {name: Mesh} to one .glb. Meshes sit at the origin; the game places them."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    total = 0
    for name, mesh in meshes.items():
        mesh.to_blender(name)
        total += mesh.tris()
        print(f"  {name}: {mesh.tris()} tris")
    os.makedirs(OUT, exist_ok=True)
    path = f"{OUT}/{file}.glb"
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_animations=False, export_skins=False,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_image_format="NONE")
    print(f"{file}.glb {total} tris {os.path.getsize(path) // 1024} KB")


def remeshed(mesh, voxel, smooth=6, mat="skin"):
    """Fuse overlapping parts into one sculpted surface; returns a Mesh with white vertex colour and triplanar-friendly UVs."""
    ob = mesh.to_blender("tmp")
    bpy.context.view_layer.objects.active = ob
    m = ob.modifiers.new("r", "REMESH")
    m.mode, m.voxel_size = "VOXEL", voxel
    s = ob.modifiers.new("s", "SMOOTH")
    s.iterations, s.factor = smooth, 0.5
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    out = Mesh(3)
    out.v = [v3(p.co[0], p.co[2], -p.co[1]) for p in ev.vertices]
    out.c = [np.ones(4) for _ in out.v]
    for p in ev.polygons:
        f = tuple(p.vertices)
        out.f.append(f)
        out.uv.append([(out.v[i][0] + out.v[i][2] * .6, out.v[i][1] + out.v[i][2] * .4) for i in f])
        out.m.append(mat)
        out.s.append(True)
    bpy.data.objects.remove(ob)
    return out
