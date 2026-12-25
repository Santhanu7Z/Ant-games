"""Mesh kit for hand-made parts. Author in Godot space (y up, -Z forward);
`Part.export` converts to Blender space, bakes ambient occlusion into the
vertex colours and writes a .glb. Materials are only named here: the game maps
the names to shared materials in src/vehicles/part_kit.gd."""
import math
import os
import numpy as np
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import textures

BARK = textures.bark_height()[0]
BARK = textures.blur(BARK, 5) - BARK.mean()

OUT = os.path.join(os.path.dirname(__file__), "../../../assets/models/vehicles")
V = lambda *a: np.array(a, float)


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


class Part:
    def __init__(self, seed=1):
        self.rng = np.random.default_rng(seed)
        self.v, self.f, self.uv, self.m, self.c, self.smooth = [], [], [], [], [], []
        self.xf = None

    # -- raw ------------------------------------------------------------
    def add(self, verts, faces, uvs, mat, color=(1, 1, 1)):
        """faces: index lists; uvs: per-face lists of (u, v)."""
        base = len(self.v)
        verts = np.asarray(verts, float)
        if self.xf is not None:
            verts = verts @ self.xf[0].T + self.xf[1]
        color = np.asarray(color, float)
        for i, p in enumerate(verts):
            self.v.append(p)
            self.c.append(color[i] if color.ndim == 2 else color)
        for f, u in zip(faces, uvs):
            self.f.append([base + i for i in f])
            self.uv.append(u)
            self.m.append(mat)

    def grid(self, rows, mat, color=(1, 1, 1), closed=True, uvscale=(1, 1), flip=False, vlen=None, uvoffset=(0, 0)):
        """rows: (R, S, 3) rings; closed wraps in S. Normals point outward for
        rings that run counter-clockwise seen from the end of the path."""
        rows = np.asarray(rows, float)
        R, S = rows.shape[:2]
        faces, uvs = [], []
        if vlen is None:
            vlen = np.arange(R) / max(1, R - 1)
        for r in range(R - 1):
            for s in range(S if closed else S - 1):
                t = (s + 1) % S
                f = [r * S + s, r * S + t, (r + 1) * S + t, (r + 1) * S + s]
                den = S if closed else S - 1
                u = [(s / den * uvscale[0], vlen[r] * uvscale[1]), ((s + 1) / den * uvscale[0], vlen[r] * uvscale[1]),
                     ((s + 1) / den * uvscale[0], vlen[r + 1] * uvscale[1]), (s / den * uvscale[0], vlen[r + 1] * uvscale[1])]
                u = [(a + uvoffset[0], b + uvoffset[1]) for a, b in u]
                if flip:
                    f, u = f[::-1], u[::-1]
                faces.append(f)
                uvs.append(u)
        col = np.asarray(color, float)
        if col.ndim == 3:
            col = col.reshape(-1, 3)
        self.add(rows.reshape(-1, 3), faces, uvs, mat, col)

    def cap(self, ring, mat, color=(1, 1, 1), flip=False, dome=0.0):
        ring = np.asarray(ring, float)
        n = len(ring)
        c = ring.mean(0)
        nrm = unit(np.cross(ring[1] - ring[0], ring[2] - ring[1])) * (-1 if flip else 1)
        faces, uvs = [], []
        for i in range(n):
            j = (i + 1) % n
            a, b = i / n * math.tau, (i + 1) / n * math.tau
            f = [i, j, n]
            u = [(.5 + .47 * math.cos(a), .5 + .47 * math.sin(a)), (.5 + .47 * math.cos(b), .5 + .47 * math.sin(b)), (.5, .5)]
            faces.append(f[::-1] if flip else f)
            uvs.append(u[::-1] if flip else u)
        self.add(np.vstack([ring, c + nrm * dome]), faces, uvs, mat, color)

    # -- craft ------------------------------------------------------------
    def tube(self, path, radii, mat, color=(1, 1, 1), sides=6, uvscale=(1, 1), closed=False, lump=None, ends=True, offset=(0, 0)):
        path = np.asarray(path, float)
        n = len(path)
        radii = np.broadcast_to(np.asarray(radii, float), (n,))
        rows, u = [], None
        dist = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
        for i in range(n):
            t = unit(path[min(i + 1, n - 1)] - path[max(i - 1, 0)])
            if u is None:
                u, _ = frame(t)
            u = unit(u - t * np.dot(u, t))
            w = np.cross(t, u)
            a = np.arange(sides) / sides * math.tau
            k = radii[i] * (lump[i] if lump is not None else np.ones(sides))
            rows.append(path[i] + np.outer(np.cos(a) * k, u) + np.outer(np.sin(a) * k, w))
        self.grid(rows, mat, color, uvscale=(uvscale[0], uvscale[1]), vlen=dist, uvoffset=offset)
        if ends:
            self.cap(rows[0], mat, color, flip=True)
            self.cap(rows[-1], mat, color)
        return rows

    def twig(self, a, b, r, bend=0.03, taper=0.86, sides=16, stub=0, tint=None, relief=1.0):
        """Knobbly stick. The bark texture's height field also displaces the
        mesh, so plates and fissures break the silhouette."""
        a, b = np.asarray(a, float), np.asarray(b, float)
        rng = self.rng
        axis = unit(b - a)
        length = np.linalg.norm(b - a)
        u, w = frame(axis)
        ang = rng.random() * math.tau
        side = u * math.cos(ang) + w * math.sin(ang)
        n = max(6, int(length / max(.032, r * .62)) + 2)
        t = np.linspace(0, 1, n)
        path = a + np.outer(t, b - a) + np.outer(np.sin(t * math.pi) * bend, side)
        path += np.outer(np.sin(t * math.pi * 3 + rng.random() * 6) * bend * 0.35, np.cross(axis, side))
        th = np.arange(sides) / sides * math.tau
        p1, p2 = rng.random(2) * math.tau
        L = t * length
        lump = np.array([1 + .05 * np.sin(2 * th + p1 + l * 3) + .035 * np.sin(3 * th + p2 - l * 5) for l in L])
        for _ in range(max(1, int(length / 0.55))):  # knots
            k, d = rng.uniform(.08, .92) * length, rng.random() * math.tau
            bump = np.exp(-((L - k) / (r * .8)) ** 2)[:, None] * np.clip(np.cos(th - d), 0, 1)[None] ** 3
            lump += bump * .30
        off = rng.random(2)
        us, vs = max(1, round(r * 13)), 1 / .62
        lump += textures.sample(BARK, (th / math.tau * us)[None] + off[0], (L * vs)[:, None] + off[1]) * .42 * relief
        rad = r * (1 - (1 - taper) * t)
        # Uneven, worn chamfer at each cut end.
        path = np.vstack([a, a + axis * r * .10, a + axis * r * .28, path[1:-1], b - axis * r * .28, b - axis * r * .10, b])
        rad = np.concatenate([[rad[0] * .80, rad[0] * .93, rad[0]], rad[1:-1], [rad[-1], rad[-1] * .93, rad[-1] * .80]])
        L = np.concatenate([[0, r * .1, r * .28], L[1:-1], [length - r * .28, length - r * .1, length]])
        chew = 1 + rng.normal(0, .035, sides)
        lump = np.vstack([lump[:1] * chew, lump[:1], lump, lump[-1:], lump[-1:] * chew])
        if tint is None:
            k = rng.uniform(.78, 1.16)
            tint = V(k * rng.uniform(.98, 1.05), k, k * rng.uniform(.92, 1.03))
        rows = self.tube(path, rad, "bark", tint, sides, (us, vs), lump=lump, ends=False, offset=off)
        self.cap(rows[0], "cutwood", tint, flip=True, dome=r * .03)
        self.cap(rows[-1], "cutwood", tint, dome=r * .03)
        for _ in range(stub):
            q = rng.uniform(.25, .75)
            d = rng.random() * math.tau
            o = unit(u * math.cos(d) + w * math.sin(d) + axis * .7)
            p = a + (b - a) * q
            self.twig(p + o * r * .4, p + o * r * 2.6, r * .36, 0, .8, 9, 0, tint)
        return path

    def fuzz(self, P, r, count, color=(1, 1, 1)):
        """Loose fibres standing off a thread."""
        rng = self.rng
        P = np.asarray(P, float)
        for _ in range(count):
            i = rng.integers(0, len(P) - 1)
            t = unit(P[i + 1] - P[i])
            u, w = frame(t)
            a = rng.random() * math.tau
            o = u * math.cos(a) + w * math.sin(a)
            L = r * rng.uniform(1.6, 4.6)
            curl = rng.normal(0, .8, 3) * L * .5
            q = np.array([P[i] + o * r * .8 + (o * .8 + t * rng.uniform(-.9, .9)) * L * k + curl * k * k for k in (0, .35, .7, 1)])
            self.tube(q, np.array([.085, .07, .05, .02]) * r, "fuzz", lin("#f6c85e") * np.asarray(color), 3, ends=False)

    def lash(self, center, n1, n2, h1, h2, turns=4, r=0.016, spread=0.034, color=(1, 1, 1), seg=22, tail=True, fuzz=5):
        """Thread wound round a joint. The loop lies in the plane (n1, n2)
        with half sizes h1, h2 and creeps along the third axis."""
        n1, n2 = unit(np.asarray(n1, float)), unit(np.asarray(n2, float))
        ax = np.cross(n1, n2)
        rng = self.rng
        cnt = int(turns * seg)
        a = np.linspace(0, turns * math.tau, cnt)
        pw = .72  # squared-off loop hugging the sticks
        cx, sx = np.cos(a), np.sin(a)
        wob = 1 + .03 * np.sin(a * .31 + rng.random() * 6)
        P = np.asarray(center, float) + np.outer(np.sign(cx) * np.abs(cx) ** pw * h1 * wob, n1) + np.outer(np.sign(sx) * np.abs(sx) ** pw * h2 * wob, n2)
        P += np.outer((np.linspace(-.5, .5, cnt)) * spread * (turns - 1) + .008 * np.sin(a * .5 + rng.random() * 6), ax)
        thick = r * (1 + .07 * np.sin(a * 1.7 + rng.random() * 6) + .05 * np.sin(a * 4.1))
        self.tube(P, thick, "thread", color, 7, (1, 5))
        self.fuzz(P, r, int(turns * fuzz), color)
        if tail:
            for s in (-1, 1):
                p0 = P[-1]
                d = unit(n1 * .5 * np.sign(np.dot(P[-1] - center, n1) or 1) + ax * s * .8 - V(0, .5, 0))
                q = np.array([p0 + d * L * .16 + V(0, -.10 * L * L, 0) + ax * .012 * math.sin(L * 5) for L in np.linspace(0, 1, 6)])
                self.tube(q, np.linspace(r, r * .8, 6), "thread", color, 7, (1, 5))
                self.fuzz(q, r, 5, color)
                for _ in range(9):   # frayed end
                    o = unit(q[-1] - q[-2]) + rng.normal(0, .38, 3)
                    self.tube([q[-1] - o * r * .6, q[-1] + o * r * 1.6, q[-1] + o * r * 3.2 + V(0, -r * .8, 0)], [r * .22, r * .16, r * .05], "fuzz", lin("#f6c85e"), 3, ends=False)
            self.blob(P[-1], V(1.9, 1.7, 1.9) * r, "thread", color, 8, 5)

    def cross_lash(self, center, out, along, up, h_out, h, r=0.016, turns=3, color=(1, 1, 1)):
        """X of thread over a crossing, as on the concept cart."""
        d1, d2 = unit(np.asarray(along, float) + np.asarray(up, float)), unit(np.asarray(along, float) - np.asarray(up, float))
        self.lash(center, out, d1, h_out, h, turns, r, r * 2.1, color)
        self.lash(center, out, d2, h_out * 1.12, h * 1.05, turns, r, r * 2.1, color, tail=False)

    def blob(self, c, radii, mat, color=(1, 1, 1), sides=12, rings=8, noise=0.0, uv=(2, 2), axes=None):
        rows = []
        rng = self.rng
        ph = rng.random(6) * math.tau
        for i in range(rings + 1):
            p = math.pi * i / rings
            row = []
            for j in range(sides):
                t = math.tau * j / sides
                d = V(math.sin(p) * math.cos(t), -math.cos(p), -math.sin(p) * math.sin(t))
                k = 1 + noise * (math.sin(d[0] * 3 + ph[0]) * math.cos(d[2] * 2.7 + ph[1]) + .6 * math.sin(d[1] * 5 + ph[2] + d[0] * 3) + .35 * math.sin(d[2] * 8 + ph[3]) * math.sin(d[0] * 7 + ph[4]))
                q = d * k * np.asarray(radii, float)
                if axes is not None:
                    q = axes @ q
                row.append(np.asarray(c, float) + q)
            rows.append(row)
        self.grid(rows, mat, color, uvscale=uv)

    def lathe(self, profile, mat, axis_origin=(0, 0, 0), color=(1, 1, 1), sides=48, radial=None, tile=.55, chips=None, chipcolor=None):
        """profile: (x, r) pairs, revolved about X. radial(theta, i) scales r.
        chips: (count, depth) knocks out of the rim, tinted chipcolor."""
        rng = self.rng
        prof = np.asarray(profile, float)
        R = prof[:, 1].max()
        th = np.arange(sides) / sides * math.tau
        k = np.ones((len(prof), sides))
        if radial:
            k = np.array([[radial(t, i) for t in th] for i in range(len(prof))])
        dx = np.zeros_like(k)
        col = np.ones((len(prof), sides, 3)) * np.asarray(color, float)
        if chips:
            for _ in range(chips[0]):
                t0, wd, face = rng.random() * math.tau, rng.uniform(.05, .15), rng.choice([-1, 1])
                g = np.exp(-(((th - t0 + math.pi) % math.tau - math.pi) / wd) ** 2)
                rimness = np.clip((prof[:, 1] / R - .84) / .1, 0, 1) * np.clip(.35 + face * prof[:, 0] / np.abs(prof[:, 0]).max(), 0, 1)
                g = g[None] * rimness[:, None] * rng.uniform(.4, 1)
                k -= g * chips[1]
                dx -= np.sign(prof[:, :1]) * g * chips[1] * R * .5
                if chipcolor is not None:
                    q = np.clip(g * 2.2, 0, .8)[..., None]
                    col = col * (1 - q) + np.asarray(chipcolor) * q
        rows = np.stack([prof[:, :1] + dx, prof[:, 1:] * k * np.cos(th), prof[:, 1:] * k * np.sin(th)], -1)
        S, off = sides, rng.random(2)
        faces, uvs = [], []
        around = max(1, round(math.tau * R / tile))
        for i in range(len(prof) - 1):
            planar = abs(prof[i + 1, 1] - prof[i, 1]) > abs(prof[i + 1, 0] - prof[i, 0])
            for s in range(S):
                q = [(i, s), (i, s + 1), (i + 1, s + 1), (i + 1, s)]
                faces.append([a * S + b % S for a, b in q])
                uvs.append([tuple(rows[a, b % S, 1:] / tile + off) if planar else (b / S * around, rows[a, b % S, 0] / tile) for a, b in q])
        self.add(rows.reshape(-1, 3) + np.asarray(axis_origin, float), faces, uvs, mat, col.reshape(-1, 3))

    # -- output -----------------------------------------------------------
    def object(self, name, sharp=38):
        me = bpy.data.meshes.new(name)
        vs = [(p[0], -p[2], p[1]) for p in self.v]
        me.from_pydata(vs, [], self.f)
        names = list(dict.fromkeys(self.m))
        for n in names:
            me.materials.append(bpy.data.materials.get(n) or bpy.data.materials.new(n))
        me.polygons.foreach_set("material_index", [names.index(m) for m in self.m])
        layer = me.uv_layers.new(name="UVMap")
        layer.data.foreach_set("uv", [c for f in self.uv for uv in f for c in uv])
        col = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
        col.data.foreach_set("color", [x for c in self.c for x in (c[0], c[1], c[2], 1.0)])
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        me.validate()
        me.update()
        me.shade_smooth()
        me.set_sharp_from_angle(angle=math.radians(sharp))
        return ob


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def bake_ao(objects, reach=0.45, rays=28, strength=0.85, floor=None):
    """Multiply hemisphere occlusion into vertex colours."""
    rng = np.random.default_rng(4)
    verts, polys = [], []
    for ob in objects:
        base = len(verts)
        verts += [ob.matrix_world @ v.co for v in ob.data.vertices]
        polys += [[base + i for i in p.vertices] for p in ob.data.polygons]
    if floor is not None:
        b = len(verts)
        verts += [Vector((x, y, floor)) for x, y in ((-9, -9), (9, -9), (9, 9), (-9, 9))]
        polys.append([b, b + 1, b + 2, b + 3])
    tree = BVHTree.FromPolygons(verts, polys)
    dirs = [Vector(unit(d)) for d in rng.normal(size=(rays, 3))]
    for ob in objects:
        attr = ob.data.color_attributes["Color"]
        rot = ob.matrix_world.to_3x3()
        for v in ob.data.vertices:
            n = (rot @ v.normal).normalized()
            o = ob.matrix_world @ v.co + n * 0.006
            hit = 0.0
            for d in dirs:
                k = d + n * 1.02
                if k.length < 1e-4:
                    continue
                loc, _, _, dist = tree.ray_cast(o, k.normalized(), reach)
                if loc is not None:
                    hit += 1 - 0.5 * dist / reach
            occ = 1 - strength * hit / rays
            c = attr.data[v.index].color
            # warm shadow: blue falls fastest
            attr.data[v.index].color = (c[0] * occ, c[1] * occ ** 1.12, c[2] * occ ** 1.25, 1)


def export(name, objects):
    bpy.ops.object.select_all(action="DESELECT")
    tris = 0
    for ob in objects:
        ob.select_set(True)
        ob.data.color_attributes.active_color_index = 0
        ob.data.calc_loop_triangles()
        tris += len(ob.data.loop_triangles)
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", export_format="GLB", use_selection=True, export_yup=True,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_animations=False, export_materials="EXPORT", export_tangents=False)
    print(f"PART {name}: {tris} tris, {os.path.getsize(f'{OUT}/{name}.glb') // 1024} KB")
