"""Shared sculpting, rigging and clip baking for the creatures.

Everything is written in Godot axes (x right, y up, -z forward, metres = game
units) and converted to Blender axes only when data is handed to bpy.
Arthropods have rigid plates, so each part is bound to exactly one bone.
"""
import math
import os
import sys
import bpy
import numpy as np
from mathutils import Matrix, Vector

FPS = 30
OUT = os.path.join(os.path.dirname(__file__), "../../../assets/models/creatures")
# Godot -> Blender: (x, y, z) -> (x, -z, y)
AXES = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
AXES_INV = AXES.inverted()


def V(*a):
    return np.array(a, dtype=float)


def unit(v):
    n = np.linalg.norm(v)
    return v / n if n > 1e-9 else v * 0.0


def lerp(a, b, t):
    return a + (b - a) * t


def smooth(t):
    t = min(1.0, max(0.0, t))
    return t * t * (3 - 2 * t)


def keys(t, *pairs):
    """Eased interpolation through (time, value) pairs."""
    if t <= pairs[0][0]:
        return pairs[0][1]
    for (t0, v0), (t1, v1) in zip(pairs, pairs[1:]):
        if t <= t1:
            return lerp(v0, v1, smooth((t - t0) / (t1 - t0)))
    return pairs[-1][1]


def rgb(text):
    out = []
    for i in (1, 3, 5):
        c = int(text[i:i + 2], 16) / 255
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return np.array(out)


def _hash(i, j, k):
    s = math.sin(i * 127.1 + j * 311.7 + k * 74.7) * 43758.5453
    return s - math.floor(s)


def noise(p):
    i, j, k = (math.floor(c) for c in p)
    f = [smooth(p[0] - i), smooth(p[1] - j), smooth(p[2] - k)]
    v = 0.0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                w = (f[0] if a else 1 - f[0]) * (f[1] if b else 1 - f[1]) * (f[2] if c else 1 - f[2])
                v += w * _hash(i + a, j + b, k + c)
    return v


def catmull(points, t):
    n = len(points) - 1
    x = min(max(t, 0.0), 1.0) * n
    i = min(int(x), n - 1)
    f = x - i
    p1, p2 = points[i], points[i + 1]
    p0 = points[i - 1] if i > 0 else 2 * p1 - p2
    p3 = points[i + 2] if i + 2 <= n else 2 * p2 - p1
    return 0.5 * (2 * p1 + (p2 - p0) * f + (2 * p0 - 5 * p1 + 4 * p2 - p3) * f * f + (3 * p1 - p0 - 3 * p2 + p3) * f ** 3)


def eye_paint(u, a, pupil, dark, bright):
    """Iris on a ball whose pole (u = 1) looks outward: pupil, fibres, dark limbal ring."""
    r = math.sin(math.pi * min(max(1 - u, 0), 1))  # 0 at the pole
    if u < .5:
        return dark * .4
    fibre = .72 + .28 * math.sin(a * 23 + 3 * math.sin(a * 7)) * math.sin(a * 11)
    c = lerp(bright * fibre, dark, smooth((r - .56) / .2))
    c = lerp(pupil, c, smooth((r - .43) / .05))
    return lerp(c, dark * .3, smooth((r - .72) / .1))


SHELL, EYE, HAIR = 0, 1, 2
# Surface mask: (membrane/translucency, granulation, polish[, fur length 0..1])
PLATE, LIMB, SKIN, HORN = (0.0, 1.0, 0.45), (0.30, 0.35, 0.55), (1.0, 0.0, 0.25), (0.05, 0.05, 1.0)


class Sculpt:
    def __init__(self):
        self.verts, self.cols, self.bones, self.masks = [], [], [], []
        self.faces, self.uvs, self.mats = [], [], []
        self.detail = 1.0  # texture density for what is sculpted next; raise it for faces and hands

    def _vert(self, p, colour, bone, mask):
        self.masks.append(mask)
        self.verts.append(p)
        self.cols.append(np.clip(colour, 0, 1))
        self.bones.append(bone)
        return len(self.verts) - 1

    def rings(self, rings, bone, colour, up=None, sides=16, mat=SHELL, warp=None, wobble=0.015, power=2.0, shade=0.45, mask=PLATE):
        """rings: list of (centre, rx, ry). Zero radius makes a pole.
        colour: rgb or f(u, angle, point). warp: f(u, angle) -> radius factor.
        power > 2 squares the cross-section. shade darkens the underside."""
        up = V(0, 1, 0) if up is None else up
        centres = [r[0] for r in rings]
        ids, dist = [], 0.0
        fine = self.detail if mat == SHELL else .05  # eyes and hair are coloured per vertex
        girth = math.tau * max(max(r[1], r[2]) for r in rings) * 0.9 * fine
        # Rounded ends are mapped as flat discs: wrapping them would smear into the pole.
        steep = [abs(max(a[1], a[2]) - max(b[1], b[2])) > .8 * np.linalg.norm(b[0] - a[0]) for a, b in zip(rings, rings[1:])]
        head = next((k for k, x in enumerate(steep) if not x), len(steep) // 2)
        foot = len(steep) - next((k for k, x in enumerate(steep[::-1]) if not x), len(steep) // 2)
        lengths = []
        for i, (c, rx, ry) in enumerate(rings):
            if i:
                dist += np.linalg.norm(c - centres[i - 1]) * fine
            lengths.append(dist)
            u = i / (len(rings) - 1)
            t = unit(centres[min(i + 1, len(rings) - 1)] - centres[max(i - 1, 0)])
            # Carry the frame along the path so that bends never twist it.
            s = np.cross(up, t) if i == 0 else side_was - t * np.dot(side_was, t)
            s = unit(s) if np.linalg.norm(s) > 1e-3 else V(1, 0, 0)
            side_was = s
            n = np.cross(t, s)
            row = []
            count = 1 if max(rx, ry) < 1e-5 else sides
            for j in range(count):
                a = math.tau * j / sides - math.pi / 2  # seam underneath
                ca, sa = math.cos(a), math.sin(a)
                k = (abs(ca) ** power + abs(sa) ** power) ** (-1 / power)
                if warp:
                    k *= warp(u, a)
                p = c + s * (ca * rx * k) + n * (sa * ry * k)
                k2 = 1 + wobble * (noise(p * 5.0) * 2 - 1)
                p = c + (p - c) * k2
                col = colour(u, a, p) if callable(colour) else colour
                mottle = 0.86 + 0.28 * noise(p * 7.0 + 9.0) * (0.6 + 0.4 * noise(p * 23.0))
                under = 1 - shade * max(0.0, -(n * sa + s * ca)[1]) ** 0.8
                row.append(self._vert(p, col * (1 if mat == EYE else mottle * under), bone, mask(u, a, p) if callable(mask) else mask))
            ids.append(row)
        for i in range(len(ids) - 1):
            a, b = ids[i], ids[i + 1]
            disc = i < head or i >= foot
            for j in range(sides):
                j2 = (j + 1) % sides

                def at(k, step, c=rings, i=i):
                    if disc:
                        w = math.tau * step / sides
                        return (c[k][1] * math.cos(w) * fine, c[k][2] * math.sin(w) * fine * (1 if i < head else -1))
                    return (step / sides * girth, lengths[k])
                if len(a) == 1 and len(b) == 1:
                    continue
                if len(a) == 1:
                    f, uv = [a[0], b[j2], b[j]], [at(i, j + .5), at(i + 1, j + 1), at(i + 1, j)]
                elif len(b) == 1:
                    f, uv = [a[j], a[j2], b[0]], [at(i, j), at(i, j + 1), at(i + 1, j + .5)]
                else:
                    f, uv = [a[j], a[j2], b[j2], b[j]], [at(i, j), at(i, j + 1), at(i + 1, j + 1), at(i + 1, j)]
                self.faces.append(f)
                self.uvs.append(uv)
                self.mats.append(mat)

    def tube(self, path, radii, bone, colour, n=12, cap=0.6, **kw):
        """Tube through control points; radii are floats or (rx, ry) control values."""
        path = [np.asarray(p, float) for p in path]
        rad = [np.array(r if isinstance(r, tuple) else (r, r), float) for r in radii]
        rows = []
        for i in range(n):
            t = i / (n - 1)
            r = np.maximum(catmull(rad, t), 0.0)
            rows.append((catmull(path, t), r[0], r[1]))
        for end in (0, 1):
            c, rx, ry = rows[0] if end == 0 else rows[-1]
            if max(rx, ry) < 1e-4:
                continue
            other = rows[1][0] if end == 0 else rows[-2][0]
            out = unit(c - other) * min(rx, ry) * cap
            extra = [(c + out * math.sin(a), rx * math.cos(a), ry * math.cos(a)) for a in ((0.35, 0.7, 1.05, 1.32) if cap >= .3 else (0.5, 1.0))] + [(c + out, 0, 0)]
            rows = extra[::-1] + rows if end == 0 else rows + extra
        warp = kw.get("warp")
        if warp and cap >= .3:  # grooves and keels fade out on the caps, so nothing pinches at the pole
            last = len(rows) - 1

            def calm(u, a):
                i = u * last
                return 1 + (warp(u, a) - 1) * smooth((min(i, last - i) - 2) / 5)
            kw["warp"] = calm
        self.rings(rows, bone, colour, **kw)

    def blob(self, centre, radii, bone, colour, axis=None, n=14, **kw):
        """Ellipsoid; radii = (across, tall, along axis). Default axis +z."""
        axis = unit(V(0, 0, 1) if axis is None else axis)
        rows = []
        for i in range(n + 1):
            a = -math.pi / 2 + math.pi * i / n
            k = 0.0 if i in (0, n) else math.cos(a)
            rows.append((centre + axis * radii[2] * math.sin(a), radii[0] * k, radii[1] * k))
        self.rings(rows, bone, colour, **kw)

    def spike(self, base, tip, r, bone, colour, sides=5, mat=SHELL, bend=None, n=3):
        mid = (base + tip) / 2 + (bend if bend is not None else 0)
        rows = [(catmull([base, mid, tip], i / n), r * (1 - i / n), r * (1 - i / n)) for i in range(n)] + [(tip, 0, 0)]
        self.rings(rows, bone, colour, sides=sides, mat=mat, wobble=0, shade=0.2)

    def hairs(self, pick, count, length, bone, colour, rng, r=0.0030, lean=(0, 0, 0.5), droop=0.35, sides=3):
        """Fine curved bristles; pick(rng) -> (surface point, normal)."""
        for _ in range(count):
            p, n = pick(rng)
            d = unit(n + rng.normal(0, 0.22, 3) + V(*lean))
            size = length * rng.uniform(0.45, 1.35)
            tip = p + d * size + V(0, -droop * size * 0.4, 0) + V(*lean) * size * 0.35
            tint = colour * rng.uniform(0.6, 1.5)
            mid = p + d * size * 0.55
            rows = [(catmull([p - n * 0.01, mid, tip], k), r * (1 - k * 0.8), r * (1 - k * 0.8)) for k in (0, .55)] + [(tip, 0, 0)]
            self.rings(rows, bone, tint, sides=sides, mat=HAIR, wobble=0, shade=0)

    def bead(self, p, n, r, bone, colour, mask=PLATE, sides=6):
        """Low rounded tubercle sitting on a surface."""
        n = unit(n)
        rows = [(p - n * r * .6, r * 1.45, r * 1.45), (p + n * r * .15, r * 1.12, r * 1.12), (p + n * r * .62, r * .66, r * .66), (p + n * r * .82, 0, 0)]
        self.rings(rows, bone, colour, sides=sides, mask=mask, wobble=0, shade=.1, up=V(.3, .9, .2))

    def knuckle(self, p, r, bone, colour, axis, skin, sides=16, mask=LIMB):
        """Closed joint: a rounded cap over the bend and pleated skin bulging beneath it."""
        axis = unit(axis)
        self.blob(p, (r, r, r * 1.12), bone, colour, axis=axis, sides=sides, n=10, mask=mask)
        self.blob(p + V(0, -r * .30, 0), (r * .90, r * .84, r * 1.30), bone, skin, axis=axis, sides=sides, n=16, mask=SKIN,
                  warp=lambda u, a: 1 + .045 * math.sin(u * 44))

    def segment(self, path, radii, bone, colour, n=10, skin=None, ridges=(), ridge=0.07, start=0.60, lip=0.12, mask=LIMB, small=False, **kw):
        """Armoured limb segment: soft neck, flared rolled lips, a slight waist and keels.
        ridges: angles (radians) of raised keels."""
        path = [np.asarray(p, float) for p in path]
        rad = [np.array(r if isinstance(r, tuple) else (r, r), float) for r in radii]
        shape = [(0, start * .9), (.045, start), (.06, 1.0), (.085, 1.0 + lip), (.12, 1.0 + lip * .8), (.17, 1.0), (.5, .93),
                 (.78, 1.0), (.87, 1.0 + lip * .9), (.915, 1.0 + lip), (.945, 1.0 + lip * .3), (.97, .84), (.99, .60), (1.0, .34)]
        if small:  # same outline with fewer rings, for parts seen in dozens
            shape = [(0, start), (.045, start), (.06, 1.0), (.10, 1.0 + lip), (.18, 1.0), (.80, 1.0), (.91, 1.0 + lip), (.97, .82), (1.0, .40)]
        ts = sorted(set([k for k, _ in shape] + [i / n for i in range(1, n) if .17 < i / n < .8]))
        ks, vs = zip(*shape)
        rows = []
        for t in ts:
            f = float(np.interp(t, ks, vs))
            r = np.maximum(catmull(rad, t), 0) * f
            rows.append((catmull(path, t), r[0], r[1]))
        a, b = rows[0], rows[-1]
        rows = [(a[0], 0, 0)] + rows + [(b[0] + unit(b[0] - rows[-2][0]) * max(b[1], b[2]) * .15, 0, 0)]
        soft = colour if skin is None else skin
        count = len(ts) + 2

        def at(u):
            return ts[min(max(round(u * (count - 1)) - 1, 0), len(ts) - 1)]

        def paint(u, a, p):
            t = at(u)
            if t < .05:
                return soft
            c = colour(t, a, p) if callable(colour) else colour
            return c * (1 - .45 * (t > .96))

        def cover(u, a, p):
            return SKIN if at(u) < .05 else (mask(u, a, p) if callable(mask) else mask)

        def keel(u, a):
            t = at(u)
            k = smooth((t - .1) / .1) * smooth((.93 - t) / .1)
            return 1 + ridge * k * sum(math.exp(-((math.remainder(a - g, math.tau)) / .16) ** 2) for g in ridges)
        self.rings(rows, bone, paint, mask=cover, warp=keel if ridges else None, **kw)


class Rig:
    def __init__(self):
        self.order, self.bones = [], {}
        self.legs = []

    def bone(self, name, parent, head, tail):
        self.order.append(name)
        self.bones[name] = (parent, np.asarray(head, float), np.asarray(tail, float))

    def leg(self, name, parent, hip, knee, ankle, foot, group=0.0):
        """Three-link leg solved by IK to a foot position."""
        joints = [np.asarray(p, float) for p in (hip, knee, ankle, foot)]
        for i, part in enumerate(("a", "b", "c")):
            self.bone(name + part, parent if i == 0 else name + "ab"[i - 1], joints[i], joints[i + 1])
        self.legs.append(dict(name=name, parent=parent, joints=joints, phase=group))


def translate(v):
    return Matrix.Translation(Vector(v))


def rotate(x=0, y=0, z=0):
    return Matrix.Rotation(y, 4, 'Y') @ Matrix.Rotation(x, 4, 'X') @ Matrix.Rotation(z, 4, 'Z')


def frame(d, n):
    d = unit(d)
    n = unit(n - d * np.dot(n, d))
    b = np.cross(d, n)
    return Matrix(((d[0], n[0], b[0]), (d[1], n[1], b[1]), (d[2], n[2], b[2]))).to_4x4()


class Pose:
    """World-space deltas from the rest pose, one per bone."""

    def __init__(self, rig):
        self.rig = rig
        self.local, self.world = {}, {}
        self.feet = {}
        self.poles = {}  # leg name -> direction its knee points; upward when absent
        self.folds = {}  # leg name -> (ankle, toe direction, amount): a limp leg laid out by hand

    def turn(self, name, x=0.0, y=0.0, z=0.0, move=(0, 0, 0)):
        old = self.local.get(name, (np.zeros(3), np.zeros(3)))
        self.local[name] = (old[0] + V(x, y, z), old[1] + np.asarray(move, float))

    def delta(self, name):
        if name in self.world:
            return self.world[name]
        parent, head, _ = self.rig.bones[name]
        base = self.delta(parent) if parent else Matrix.Identity(4)
        if name in self.local:
            r, m = self.local[name]
            base = base @ translate(head + m) @ rotate(*r) @ translate(-head)
        self.world[name] = base
        return base

    def solve_legs(self):
        for leg in self.rig.legs:
            hip0, knee0, ankle0, foot0 = leg["joints"]
            foot = self.feet.get(leg["name"], foot0)
            d = self.delta(leg["parent"])
            hip = np.array(d @ Vector(hip0))
            up = np.array(d.to_3x3() @ Vector((0, 1, 0)))
            up = unit(up * 0.5 + V(0, 1, 0) * 0.5) if up[1] > -0.2 else up
            if leg["name"] in self.poles:
                up = unit(self.poles[leg["name"]])
            flat0, flat = unit((foot0 - hip0) * V(1, 0, 1)), unit((foot - hip) * V(1, 0, 1))
            swing = math.atan2(flat[0], flat[2]) - math.atan2(flat0[0], flat0[2])
            toe = np.array(Matrix.Rotation(swing, 3, 'Y') @ Vector(foot0 - ankle0))
            ankle = foot - toe
            if leg["name"] in self.folds:
                laid, along_toe, k = self.folds[leg["name"]]
                ankle = lerp(ankle, laid, k)
                toe = unit(lerp(unit(toe), unit(along_toe), k)) * np.linalg.norm(toe)
                foot = ankle + toe
            la, lb = np.linalg.norm(knee0 - hip0), np.linalg.norm(ankle0 - knee0)
            span = ankle - hip
            dist = np.linalg.norm(span)
            if dist > (la + lb) * 0.995:
                ankle = hip + span / dist * (la + lb) * 0.995
                foot = ankle + toe
                span, dist = ankle - hip, (la + lb) * 0.995
            if dist < abs(la - lb) * 1.05 + .02:  # folded tighter than the bones allow
                dist = abs(la - lb) * 1.05 + .02
                ankle = hip + unit(span) * dist
                foot = ankle + toe
                span = ankle - hip
            along = (la * la - lb * lb + dist * dist) / (2 * dist)
            high = math.sqrt(max(la * la - along * along, 0.0))
            axis = span / dist
            pole = unit(up - axis * np.dot(up, axis))
            knee = hip + axis * along + pole * high
            n0 = np.cross(foot0 - hip0, V(0, 1, 0))
            n1 = np.cross(axis, pole)
            for part, a0, b0, a1, b1 in (("a", hip0, knee0, hip, knee), ("b", knee0, ankle0, knee, ankle), ("c", ankle0, foot0, ankle, foot)):
                r = frame(b1 - a1, n1) @ frame(b0 - a0, n0).inverted()
                self.world[leg["name"] + part] = translate(a1) @ r @ translate(-a0)


def gait(rig, pose, t, stride, lift, duty, lateral=0.0):
    """Feet planted on the ground and dragged back at constant speed: phase t in 0..1."""
    for leg in rig.legs:
        f = (t + leg["phase"]) % 1.0
        rest = leg["joints"][3]
        if f < duty:
            z, y = lerp(-stride / 2, stride / 2, f / duty), 0.0
        else:
            k = (f - duty) / (1 - duty)
            z, y = lerp(stride / 2, -stride / 2, smooth(k)), math.sin(math.pi * k ** 0.85) * lift
        pose.feet[leg["name"]] = rest + V(math.copysign(lateral * y, rest[0]), y, z)


def build(name, sculpt, rig, clips, look=None):
    """clips: name -> (seconds, loop, f(pose, t01)). Writes <name>.glb."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS
    mesh = bpy.data.meshes.new(name)
    to_b = lambda p: (p[0], -p[2], p[1])
    mesh.from_pydata([to_b(p) for p in sculpt.verts], [], sculpt.faces)
    mesh.uv_layers.new(name="UVMap")
    flat = [uv for f in sculpt.uvs for uv in f]
    mesh.uv_layers[0].data.foreach_set("uv", [c for uv in flat for c in uv])
    att = mesh.color_attributes.new("Col", 'FLOAT_COLOR', 'POINT')
    att.data.foreach_set("color", [c for col in sculpt.cols for c in (*col, 1.0)])
    att2 = mesh.color_attributes.new("Mask", 'FLOAT_COLOR', 'POINT')
    att2.data.foreach_set("color", [c for m in sculpt.masks for c in (*m[:3], 1.0)])
    for label, rough in (("shell", 0.5), ("eye", 0.08), ("hair", 0.6)):
        m = bpy.data.materials.new(label)
        m.use_nodes = True
        bsdf = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
        bsdf.inputs["Roughness"].default_value = rough
        col = m.node_tree.nodes.new("ShaderNodeVertexColor")
        col.layer_name = "Col"
        m.node_tree.links.new(col.outputs[0], bsdf.inputs["Base Color"])
        mesh.materials.append(m)
    mesh.polygons.foreach_set("material_index", sculpt.mats)
    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    body = bpy.data.objects.new("Body", mesh)
    bpy.context.collection.objects.link(body)
    import chitin
    chitin.pack(body)
    if "--nobake" not in sys.argv:
        # Bake with the rigid parts pulled apart: a limb must not leave its shadow on the body
        # it rests against, because the clips move it. Textures read the Rest position instead.
        spot = {b: V(k % 6, k // 6 % 6, k // 36) * 12.0 for k, b in enumerate(rig.order)}
        rest_at = mesh.attributes.new("Rest", 'FLOAT_VECTOR', 'POINT')
        home = [c for p in sculpt.verts for c in to_b(p)]
        rest_at.data.foreach_set("vector", home)
        mesh.vertices.foreach_set("co", [c for p, b in zip(sculpt.verts, sculpt.bones) for c in to_b(p + spot[b])])
        mesh.update()
        chitin.bake(body, name, os.path.abspath(OUT), look or {})
        mesh.vertices.foreach_set("co", home)
        mesh.attributes.remove(mesh.attributes["Rest"])
        mesh.update()
    # The shell is textured now, so its vertex colour can carry fur length (red) instead.
    shell = [False] * len(sculpt.verts)
    for f, m in zip(sculpt.faces, sculpt.mats):
        if m == SHELL:
            for i in f:
                shell[i] = True
    mesh.color_attributes["Col"].data.foreach_set("color", [c for i, col in enumerate(sculpt.cols) for c in (
        (sculpt.masks[i][3] if len(sculpt.masks[i]) > 3 else 0.0, 0.0, 0.0, 1.0) if shell[i] else (*col, 1.0))])
    mesh.color_attributes.remove(mesh.color_attributes["Mask"])
    groups = {}
    for i, b in enumerate(sculpt.bones):
        groups.setdefault(b, []).append(i)
    for b, ids in groups.items():
        assert b in rig.bones, b
        body.vertex_groups.new(name=b).add(ids, 1.0, 'REPLACE')

    arm = bpy.data.objects.new("Rig", bpy.data.armatures.new("Rig"))
    bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    for b in rig.order:
        parent, head, tail = rig.bones[b]
        e = arm.data.edit_bones.new(b)
        e.head, e.tail = to_b(head), to_b(tail)
        if parent:
            e.parent = arm.data.edit_bones[parent]
    bpy.ops.object.mode_set(mode='OBJECT')
    body.parent = arm
    body.modifiers.new("Armature", 'ARMATURE').object = arm

    arm.animation_data_create()
    rest = {b: arm.data.bones[b].matrix_local.copy() for b in rig.order}
    for pb in arm.pose.bones:
        pb.rotation_mode = 'QUATERNION'
    for clip, (seconds, loop, fn) in clips.items():
        action = bpy.data.actions.new(clip)
        action.use_fake_user = True
        arm.animation_data.action = action
        frames = max(2, round(seconds * FPS))
        prev = {}
        for f in range(frames + 1):
            pose = Pose(rig)
            fn(pose, f / frames)
            pose.solve_legs()
            for b in rig.order:
                parent = rig.bones[b][0]
                d = pose.delta(b)
                if parent:
                    d = pose.delta(parent).inverted() @ d
                basis = rest[b].inverted() @ (AXES @ d @ AXES_INV) @ rest[b]
                loc, rot, _ = basis.decompose()
                if b in prev and prev[b].dot(rot) < 0:
                    rot.negate()
                prev[b] = rot
                pb = arm.pose.bones[b]
                pb.location, pb.rotation_quaternion = loc, rot
                pb.keyframe_insert("rotation_quaternion", frame=f)
                pb.keyframe_insert("location", frame=f)
    arm.animation_data.action = None
    path = os.path.abspath(os.path.join(OUT, name + ".glb"))
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', export_animation_mode='ACTIONS',
                              export_force_sampling=True, export_frame_range=False, export_yup=True,
                              export_optimize_animation_size=True, export_skins=True, export_all_influences=False)
    print("BUILT %s: %d verts, %d faces, %d bones, %.1f kB" % (name, len(sculpt.verts), len(sculpt.faces), len(rig.order), os.path.getsize(path) / 1024))
