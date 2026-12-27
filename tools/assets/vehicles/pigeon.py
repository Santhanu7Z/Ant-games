"""The first race's pigeon: assets/models/vehicles/pigeon.glb and its feather
maps pigeon_{body,vane}_{n,d}.png.

    blender --background --python tools/assets/vehicles/pigeon.py

Written in Godot axes (x right, y up, -z forward, 1 unit = 1 cm). Three
objects so the game can flap it: body, wing_l and wing_r, each wing with its
origin at the shoulder. Plumage colour is painted per vertex; the maps carry
feather relief (_n), and value and roughness (_d, red and green). Surfaces are
named plumage (body skin maps), vane (single feather maps), bare and eye.
"""
import math
import os
import random
import struct
import zlib
import bpy
import numpy as np

DIR = os.path.join(os.path.dirname(__file__), "../../../assets/models/vehicles")
SHOULDER = (3.6, 2.4, -2.5)
RNG = random.Random(7)


def lin(text):
    out = []
    for i in (1, 3, 5):
        c = int(text[i:i + 2], 16) / 255
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return np.array(out)


BLUE, PALE, SLATE, BAR = lin("#737c8e"), lin("#949ba8"), lin("#484e5c"), lin("#24262d")
RUMP, CORAL, HORN, CERE = lin("#d6d6d2"), lin("#b8504a"), lin("#332c2e"), lin("#d9d0c8")
AMBER, RIM, BLACK, CLAW, LID = lin("#e8780f"), lin("#a8320c"), lin("#060505"), lin("#3b2c27"), lin("#b9a09a")


def V(*a):
    return np.array(a, float)


def unit(a):
    return a / (np.linalg.norm(a) + 1e-12)


def mix(a, b, t):
    return a + (b - a) * min(1.0, max(0.0, t))


def ramp(a, b, x):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def spline(points, t):
    points = np.asarray(points, float)
    n = len(points) - 1
    x = min(max(t, 0.0), 1.0) * n
    i = min(int(x), n - 1)
    f = x - i
    p1, p2 = points[i], points[i + 1]
    p0 = points[i - 1] if i else 2 * p1 - p2
    p3 = points[i + 2] if i + 2 <= n else 2 * p2 - p1
    return 0.5 * (2 * p1 + (p2 - p0) * f + (2 * p0 - 5 * p1 + 4 * p2 - p3) * f * f + (3 * p1 - p0 - 3 * p2 + p3) * f ** 3)


# -- the body's shape ---------------------------------------------------------
# tail stock, belly, deep breast, a thick neck, round head, forehead
PATH = [[0, 1.2, 11.5], [0, .5, 7.5], [0, -.4, 2.5], [0, -.2, -2.5], [0, 1.9, -6.0], [0, 4.9, -8.4], [0, 7.2, -10.1], [0, 7.75, -11.5], [0, 7.45, -12.9]]
RADII = [[1.3, .8], [3.3, 2.8], [4.9, 4.7], [4.95, 5.0], [3.5, 3.6], [2.45, 2.55], [2.25, 2.3], [1.95, 1.95], [.55, .55]]


def skin(t, a):
    """A point on the body and the direction out of it. a = pi/2 is the back."""
    c = spline(PATH, t)
    rx, ry = spline(RADII, t)
    ahead = unit(spline(PATH, min(1, t + .01)) - spline(PATH, max(0, t - .01)))
    side = unit(np.cross(V(0, 1, 0), ahead))
    up = np.cross(ahead, side)
    p = c + side * math.cos(a) * rx + up * math.sin(a) * ry
    return p, unit(side * math.cos(a) / rx + up * math.sin(a) / ry)


def body_tone(p, a):
    belly = max(0.0, -math.sin(a))
    back = max(0.0, math.sin(a))
    c = mix(BLUE, PALE, belly * .55)
    c = mix(c, SLATE, ramp(-5.5, -9.5, p[2]))                              # head and neck
    c = mix(c, PALE, back * ramp(-6.0, -2.0, p[2]) * .5)                   # mantle
    c = mix(c, RUMP, back ** 2 * math.exp(-((p[2] - 6.0) / 2.1) ** 2))     # the rock dove's white rump
    c = mix(c, SLATE, ramp(8.0, 11.0, p[2]))
    mottle = math.sin(p[0] * 1.9 + p[2] * 1.3) * math.sin(p[1] * 2.1 - p[2] * 2.7)
    return c * (1.0 + .09 * mottle)


class Mesh:
    def __init__(self):
        self.verts, self.cols, self.uvs, self.faces, self.mats = [], [], [], [], []

    def grid(self, rows, cols, uvs, mat, closed=False):
        """rows of points; uvs match. closed rows are stitched end to end."""
        ids = []
        for row, col, uv in zip(rows, cols, uvs):
            ids.append([])
            for p, c, t in zip(row, col, uv):
                ids[-1].append(len(self.verts))
                self.verts.append(p)
                self.cols.append(c)
                self.uvs.append(t)
        n = len(ids[0])
        for i in range(len(ids) - 1):
            for j in range(n if closed else n - 1):
                k = (j + 1) % n
                self.faces.append([ids[i][j], ids[i][k], ids[i + 1][k], ids[i + 1][j]])
                self.mats.append(mat)

    def loft(self, path, radii, colour, mat="bare", rows=16, sides=14, v=1.0):
        rs, cs, us = [], [], []
        for i in range(rows + 1):
            t = i / rows
            c = spline(path, t)
            rx, ry = spline(radii, t)
            ahead = unit(spline(path, min(1, t + .02)) - spline(path, max(0, t - .02)))
            ref = V(0, 1, 0) if abs(ahead[1]) < .9 else V(0, 0, 1)
            side = unit(np.cross(ref, ahead))
            up = np.cross(ahead, side)
            angles = [math.tau * j / sides for j in range(sides + 1)]
            row = [c + side * math.cos(a) * max(rx, .015) + up * math.sin(a) * max(ry, .015) for a in angles]
            rs.append(row)
            cs.append([colour(t, a, p) for a, p in zip(angles, row)])
            us.append([(j / sides, t * v) for j in range(sides + 1)])
        self.grid(rs, cs, us, mat)

    def feather(self, root, tip, width, tone, normal=None, droop=.4, cup=.18, point=.5, notch=1.0, seg=20):
        """One vane with a rounded or pointed end, an uneven edge and a few splits.
        tone(t, s): colour at t along it and s across it (-1 leading, 1 trailing)."""
        along = tip - root
        normal = V(0, 1, 0) if normal is None else unit(normal)
        side = unit(np.cross(normal, along))
        if side[0] * root[0] < 0:
            side = -side
        splits = [(RNG.uniform(.35, .85), RNG.choice((-1, 1)), RNG.uniform(.18, .38)) for _ in range(3)]
        rs, cs, us = [], [], []
        for i in range(seg + 1):
            t = i / seg
            end = max(0.0, (t - .72) / .28)
            w = width * .5 * (.42 + .58 * min(1.0, t * 3.2)) * (1 - end ** 2 * (.55 + .45 * point)) ** (.5 + point * .5)
            w = max(w, width * .03)
            c = root + along * t - normal * droop * t * t
            row, col, uv = [], [], []
            for s in (-1.0, -.66, -.2, 0.0, .2, .66, 1.0):
                # Edges: a fine uneven fringe, and barbs that have parted.
                k = 1.0
                if abs(s) == 1.0:
                    k -= notch * .07 * RNG.random()
                    for at, which, deep in splits:
                        if which == s and abs(t - at) < .5 / seg:
                            k -= deep * notch
                edge = 1.15 if (s * side[0] if abs(side[0]) > .3 else s) > 0 else .85
                row.append(c + side * s * w * k * edge - normal * cup * width * (abs(s) ** 2 - .3) * .5 + normal * (.05 if s == 0 else 0))
                col.append(tone(t, s) * (1.0 + .05 * s))
                uv.append((.5 + s * .5, t))
            rs.append(row)
            cs.append(col)
            us.append(uv)
        self.grid(rs, cs, us, "vane")

    def build(self, name, origin=(0, 0, 0)):
        data = bpy.data.meshes.new(name)
        local = [v - np.array(origin) for v in self.verts]
        data.from_pydata([(float(v[0]), float(-v[2]), float(v[1])) for v in local], [], self.faces)
        attr = data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
        for i, c in enumerate(self.cols):
            attr.data[i].color = (*[float(min(1.0, max(0.0, x))) for x in c], 1.0)
        layer = data.uv_layers.new(name="UVMap")
        names = sorted(set(self.mats))
        for name_ in names:
            mat = bpy.data.materials.get(name_) or bpy.data.materials.new(name_)
            mat.use_nodes = True
            mat.use_backface_culling = False
            tree = mat.node_tree
            if "Color Attribute" not in tree.nodes:
                col = tree.nodes.new("ShaderNodeVertexColor")
                col.layer_name = "Col"
                tree.links.new(col.outputs["Color"], tree.nodes["Principled BSDF"].inputs["Base Color"])
            tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.8
            data.materials.append(mat)
        for poly, mat in zip(data.polygons, self.mats):
            poly.use_smooth = True
            poly.material_index = names.index(mat)
            for loop, vertex in zip(poly.loop_indices, poly.vertices):
                u, v = self.uvs[vertex]
                layer.data[loop].uv = (u, 1.0 - v)
        obj = bpy.data.objects.new(name, data)
        obj.location = (origin[0], -origin[2], origin[1])
        bpy.context.scene.collection.objects.link(obj)


# -- parts --------------------------------------------------------------------
def torso(m):
    rows, sides = 110, 72
    rs, cs, us = [], [], []
    for i in range(rows + 1):
        t = i / rows
        row, col, uv = [], [], []
        for j in range(sides + 1):
            a = -math.pi / 2 + math.tau * j / sides    # the seam runs under the belly
            p, out = skin(t, a)
            # Plumage is never a smooth egg: low swells where the tracts lie.
            p = p + out * (.11 * math.sin(a * 7 + t * 31) * math.sin(t * 57 - a * 3) + .06 * math.sin(a * 17) * math.sin(t * 90)) * ramp(.93, .8, t)
            row.append(p)
            col.append(body_tone(p, a))
            uv.append((j / sides, t))
        rs.append(row)
        cs.append(col)
        us.append(uv)
    m.grid(rs, cs, us, "plumage")
    # Loose contour feathers break the outline at breast, flank, rump and belly.
    for t0, t1, count, length, width, lo, hi in ((.14, .30, 26, 4.2, 1.5, .15, math.pi - .15), (.28, .44, 22, 2.6, 1.3, -1.3, -.2),
                                                  (.28, .44, 22, 2.6, 1.3, math.pi + .2, math.pi + 1.3), (.12, .24, 14, 3.0, 1.2, -2.7, -.45)):
        for i in range(count):
            t = RNG.uniform(t0, t1)
            a = lo + (hi - lo) * (i + RNG.random()) / count
            root, out = skin(t, a)
            back, out2 = skin(max(0, t - length / 34), a)
            tone = body_tone(root, a) * RNG.uniform(.94, 1.08)
            m.feather(root - out * .12, back + out2 * RNG.uniform(.18, .42), width, lambda u, s, tone=tone: tone * (.95 + .14 * u),
                      normal=out, droop=.15, cup=.3, point=.35, seg=8)


def tail(m):
    for i in sorted(range(12), key=lambda i: -abs(i - 5.5)):
        f = (i - 5.5) / 5.5
        root = V(f * 1.3, 1.5 - abs(f) * .45, 8.0)
        tip = V(f * 6.6 + RNG.uniform(-.2, .2), 1.0 - abs(f) * .9, 19.0 - abs(f) ** 2 * 2.2 + RNG.uniform(-.35, .2))
        m.feather(root, tip, 2.9, lambda t, s: mix(mix(BLUE, SLATE, t), BAR, ramp(.70, .76, t) * ramp(.97, .93, t)), droop=.25, point=.15)
    for above, length in ((.55, 6.0), (-.55, 4.5)):
        for i in range(7):
            f = (i - 3) / 3
            root = V(f * 1.8, 1.4 + above * 1.6, 7.4)
            m.feather(root, root + V(f * 1.4, -above * 1.1, length - abs(f)), 2.2,
                      lambda t, s, a=above: mix(RUMP if a > 0 else PALE, SLATE, ramp(.3, .9, t)), point=.3, seg=10)


def head(m):
    # Upper and lower mandible: a slim dark bill, tip bent down a little.
    m.loft([[0, 7.25, -12.3], [0, 7.05, -13.6], [0, 6.65, -14.7], [0, 6.15, -15.25]], [[.82, .55], [.5, .38], [.3, .24], [.02, .02]],
           lambda t, a, p: mix(lin("#5a4c4a"), HORN, t * 1.6), rows=24, sides=18)
    m.loft([[0, 6.55, -12.4], [0, 6.38, -13.6], [0, 6.2, -14.6]], [[.64, .34], [.36, .22], [.04, .03]],
           lambda t, a, p: mix(lin("#8a706a"), HORN, t), rows=16, sides=14)
    for side in (-1.0, 1.0):
        # The cere: two soft pale swellings over the nostril slits.
        m.loft([[side * .34, 7.62, -12.3], [side * .36, 7.73, -12.95], [side * .17, 7.45, -13.75]], [[.2, .12], [.4, .29], [.04, .04]],
               lambda t, a, p: CERE * (1.0 + .08 * math.sin(p[2] * 23) * math.sin(p[1] * 29)), rows=16, sides=14)
        m.loft([[side * .70, 7.34, -12.8], [side * .55, 7.3, -13.5]], [[.05, .07], [.02, .02]], lambda t, a, p: BLACK, rows=6, sides=8)
        # Eye: a domed amber iris, darker at its edge, black pupil, a bright
        # catch of sky, and the bare ring of skin round it.
        t = .835
        p, out = skin(t, .42 if side > 0 else math.pi - .42)
        look = unit(out + V(0, 0, -.32))
        u = unit(np.cross(V(0, 1, 0), look))
        w = np.cross(look, u)

        def disc(radius, dome, lift, colour, mat="eye", inner=0.0):
            rs, cs, us = [], [], []
            for i in range(9):
                r = inner + (1 - inner) * i / 8
                row = [p + look * (lift + dome * math.sqrt(max(0, 1 - (r * .96) ** 2))) + (u * math.cos(math.tau * j / 32) + w * math.sin(math.tau * j / 32)) * radius * r for j in range(33)]
                rs.append(row)
                cs.append([colour(r, j) for j in range(33)])
                us.append([(j / 32, r) for j in range(33)])
            m.grid(rs, cs, us, mat)

        disc(.74, .34, .02, lambda r, j: mix(AMBER * (1.0 + .25 * math.sin(j * 2.7) * math.sin(j * 1.3)), RIM, ramp(.55, 1.0, r)))
        disc(.30, .12, .34, lambda r, j: BLACK)
        ring = [p + look * .12 + (u * math.cos(math.tau * i / 40) + w * math.sin(math.tau * i / 40)) * .80 for i in range(41)]
        m.loft(ring, [[.15, .15]] * 41, lambda t, a, q: LID * (1.0 + .2 * math.sin(t * 190)), rows=60, sides=10)
        # A heavy upper lid, lowered toward the bill: it is hunting.
        brow = [p + look * (.30 - .16 * x * x) + u * x * .86 + w * (.56 - .12 * x * x + .14 * x * side) for x in (-1.0, -.5, 0, .5, 1.0)]
        m.loft(brow, [[.04, .04], [.13, .10], [.16, .12], [.13, .10], [.04, .04]], lambda t, a, q: SLATE * .9, mat="plumage", rows=18, sides=10, v=.03)


def leg(m, side):
    hip, ankle, foot = V(side * 2.0, -3.4, .8), V(side * 2.35, -5.7, 1.5), V(side * 2.4, -7.5, -.1)
    # feathered thigh
    m.loft([V(side * 1.7, -2.0, .4), hip, ankle], [[1.7, 1.7], [1.25, 1.25], [.55, .55]], lambda t, a, p: mix(BLUE, SLATE, t), mat="plumage", rows=18, sides=18, v=.2)

    def scales(t, a, p):
        seam = .5 + .5 * math.cos(t * 62)
        return CORAL * (.78 + .34 * (1 - seam ** 6)) * (1.0 + .12 * math.sin(p[0] * 17 + p[1] * 13))

    m.loft([ankle, (ankle + foot) / 2 + V(0, 0, -.12), foot], [[.50, .50], [.40, .46], [.50, .46]], scales, rows=40, sides=16)
    for toe, length in (((side * .55, -.12, -1.0), 3.3), ((0, -.18, -1.0), 3.7), ((side * -.62, -.12, -.95), 3.1), ((side * -.15, -.12, 1.0), 2.2)):
        d = unit(V(*toe))
        k1 = foot + d * length * .38 + V(0, .28, 0)
        k2 = foot + d * length * .72 + V(0, .10, 0)
        end = foot + d * length + V(0, -.32, 0)
        # swollen at each joint, thin between
        m.loft([foot, (foot + k1) / 2, k1, (k1 + k2) / 2, k2, (k2 + end) / 2, end], [[.46, .42], [.30, .29], [.39, .37], [.25, .24], [.31, .30], [.21, .20], [.23, .21]], scales, rows=36, sides=12)
        hook = [end - d * .1, end + d * .55 + V(0, .02, 0), end + d * .95 + V(0, -.34, 0), end + d * 1.05 + V(0, -.82, 0)]
        m.loft(hook, [[.20, .22], [.15, .18], [.08, .10], [.01, .01]], lambda t, a, p: mix(CLAW, BLACK, t), rows=14, sides=10)


def wing(sign):
    m = Mesh()
    s0 = V(sign * SHOULDER[0], SHOULDER[1], SHOULDER[2])

    def at(out, back, up=0.0):
        """out from the shoulder, back from the leading edge line; the wing is cambered."""
        edge = float(np.interp(out, [0, 5, 10.5, 15], [-.3, -1.5, -1.2, .6]))
        chord = float(np.interp(out, [0, 5, 10.5, 15], [9.0, 8.2, 6.4, 3.0]))
        c = min(1.0, max(0.0, back / chord))
        camber = 1.5 * math.sin(math.pi * c ** .6) * max(.25, 1 - out / 22)
        rise = 1.1 * math.sin(min(out, 15) / 15 * math.pi * .8)
        return s0 + V(sign * out, rise + camber + up, edge + back)

    def arm(out, back):
        chord = float(np.interp(out, [0, 5, 10.5, 15.1], [4.0, 3.6, 2.7, .7]))
        c = min(1.0, back / chord)
        thick = (1.0 - .75 * min(out, 15.5) / 15.5) * .8 * math.sin(math.pi * min(1.0, c * .85 + .02) ** .5)
        return thick * .55 + .1

    # Primaries, outermost last so each lies over its inner neighbour.
    for i in range(9, -1, -1):
        f = i / 9                    # 0 the outermost
        root = at(10.2 + 3.9 * (1 - f), .5 + f * 1.6, -.28 + .045 * i)
        length = [27.0, 27.4, 26.9, 25.6, 23.9, 22.0, 20.0, 18.2, 16.6, 15.4][i]
        tip = s0 + V(sign * (length - SHOULDER[0] * .2) * (1.0 - .012 * f), .9 - .35 * f + RNG.uniform(-.12, .12), 1.2 + 9.4 * f ** .85)
        m.feather(root, tip, 2.75 - (.55 if i < 2 else 0), lambda t, s: mix(mix(BLUE, SLATE, ramp(.25, .65, t)), BAR, ramp(.55, .9, t) + max(0, -s) * .25),
                  droop=.5 - .3 * f, point=.75 - .5 * f, seg=26)
    # Secondaries, each carrying the second black bar near its end.
    for i in range(11):
        f = i / 10
        out = .4 + 10.0 * f
        root = at(out, 3.2, -.30 + .02 * i)
        tip = at(out * 1.04 + .3, 0, -.5) + V(0, 0, float(np.interp(out, [0, 5, 10.5], [10.4, 10.6, 9.2])) + RNG.uniform(-.3, .3))
        m.feather(root, tip, 2.45, lambda t, s: mix(mix(PALE, BLUE, t), BAR, ramp(.52, .60, t) * ramp(.82, .76, t) + ramp(.90, .98, t) * .8), droop=.35, point=.2)
    # Greater and median coverts: two staggered rows of small feathers, the
    # first dark bar running across the greater ones.
    for count, back, length, width, up, bar in ((15, 1.7, 4.9, 1.9, .10, 1.0), (17, .8, 3.3, 1.5, .22, 0.0), (19, .2, 2.0, 1.15, .32, 0.0)):
        for i in range(count):
            out = .2 + 12.6 * (i + .5) / count + RNG.uniform(-.15, .15)
            end = back + length + RNG.uniform(-.25, .25)
            root = at(out, back, arm(out, back) + up)
            tip = at(out + .7, end, arm(out, end) * .5 + up - .1)
            m.feather(root, tip, width, lambda t, s, bar=bar, k=RNG.uniform(.93, 1.07): mix(mix(PALE, BLUE, .25 + t * .3) * k, BAR, bar * ramp(.40, .52, t) * ramp(1.02, .92, t)),
                      droop=.05, cup=.08, point=.25, notch=.35, seg=10)
    # The alula, a small dark thumb at the wrist.
    for i in range(3):
        root = at(10.6 + i * .4, .1, .5)
        m.feather(root, root + V(sign * (3.6 - i * .6), -.1, 1.3 + i * .5), .9, lambda t, s: SLATE, point=.8, seg=10)
    # The arm: a thick rounded leading edge thinning into the coverts, over and under.
    for face in (1.0, -1.0):
        rs, cs, us = [], [], []
        for i in range(31):
            out = -.5 + 15.6 * i / 30
            chord = float(np.interp(out, [0, 5, 10.5, 15.1], [4.0, 3.6, 2.7, .7]))
            row, col, uv = [], [], []
            for j in range(13):
                c = j / 12
                thick = face * (1.0 - .75 * out / 15.5) * .8 * math.sin(math.pi * min(1.0, c * .85 + .02) ** .5)
                row.append(at(max(0, out), c * chord, thick * .55 + .1) + V(sign * min(0, out), 0, 0))
                col.append(mix(SLATE, mix(BLUE, PALE, c), ramp(0, .35, c)) if face > 0 else mix(PALE, RUMP, c * .5))
                uv.append((c * .28 + .1, .25 + out / 34))
            rs.append(row)
            cs.append(col)
            us.append(uv)
        m.grid(rs, cs, us, "plumage")
    m.build("wing_l" if sign < 0 else "wing_r", tuple(s0))


def body():
    m = Mesh()
    torso(m)
    tail(m)
    head(m)
    leg(m, -1.0)
    leg(m, 1.0)
    m.build("body")


# -- maps ---------------------------------------------------------------------
def png(name, rgb):
    h, w, _ = rgb.shape
    data = (np.clip(rgb, 0, 1) * 255 + .5).astype(np.uint8)
    raw = b"".join(b"\0" + data[y].tobytes() for y in range(h))
    chunk = lambda k, d: struct.pack(">I", len(d)) + k + d + struct.pack(">I", zlib.crc32(k + d))
    with open(os.path.join(DIR, name), "wb") as out:
        out.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def maps(name, height, value, rough, strength):
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * .5
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * .5
    n = np.stack([-dx * strength, dy * strength, np.ones_like(height)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    png(name + "_n.png", n * .5 + .5)
    png(name + "_d.png", np.stack([value, rough, np.zeros_like(value)], -1))


def body_maps(size=1536):
    """Overlapping contour feathers, sized in centimetres over the body."""
    v, u = np.mgrid[0:size, 0:size] / size
    ts = np.linspace(0, 1, 400)
    pts = np.array([spline(PATH, t) for t in ts])
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    radii = np.array([spline(RADII, t) for t in ts])
    circ = math.pi * (radii[:, 0] + radii[:, 1])
    length = np.interp(ts, [0, .45, .62, .8, 1], [1.5, 1.35, .8, .5, .34])
    phase = np.concatenate([[0], np.cumsum(np.diff(s) / ((length[1:] + length[:-1]) / 2))])
    q = np.interp(v, ts, phase)
    rng = np.random.default_rng(3)
    noise = rng.random((4096, 3))
    height = np.zeros_like(u)
    value = np.full_like(u, .80)
    done = np.zeros(u.shape, bool)
    # Feathers lie tailward (falling q), each under its headward neighbour.
    for k in (2, 1, 0, -1):
        row = np.floor(q).astype(int) + k
        at = np.interp(row + .5, phase, ts)
        count = np.maximum(6, np.round(np.interp(at, ts, circ) / (np.interp(at, ts, length) * .72))).astype(int)
        col = u * count + .5 * (row % 2)
        cell = np.floor(col).astype(int)
        rnd = noise[(row * 131 + np.mod(cell, count) * 17) % 4096]
        x = (col - cell - .5 + (rnd[..., 0] - .5) * .25) * 2.0          # -1..1 across
        along = (row + 1 - q) + (rnd[..., 1] - .5) * .25               # 0 root, grows to the tip
        reach = 1.95 - .75 * np.abs(x) ** 2.2
        inside = (~done) & (along >= 0) & (along <= reach) & (np.abs(x) < 1.12)
        t = np.clip(along / np.maximum(reach, .1), 0, 1)
        barbs = np.sin((np.abs(x) * 2.2 - along * 3.4 + rnd[..., 2] * 3) * 7.0)
        shaft = np.exp(-(x / .07) ** 2) * (1 - t)
        height[inside] = (.25 + .75 * t + .10 * barbs * (1 - .5 * t) + .35 * shaft - .25 * np.abs(x) ** 3)[inside]
        shade = .72 + .26 * t + .04 * barbs + .14 * (rnd[..., 2] - .5) + .10 * np.exp(-((t - .93) / .07) ** 2)
        value[inside] = shade[inside]
        done |= inside
    soft = (height + np.roll(height, 1, 0) + np.roll(height, -1, 0) + np.roll(height, 1, 1) + np.roll(height, -1, 1)) / 5
    maps("pigeon_body", soft, value, np.clip(.86 - .1 * value + .05 * height, 0, 1), 3.2)


def vane_maps(w=256, h=1024):
    v, u = np.mgrid[0:h, 0:w]
    u, v = u / w, v / h
    x = u * 2 - 1
    shaft = np.exp(-(x / (.075 * (1 - .75 * v))) ** 2)
    rng = np.random.default_rng(5)
    q = v * 150 - np.abs(x) * 24 + np.interp(v, np.linspace(0, 1, 40), rng.random(40)) * 2.5
    barbs = np.sin(q * math.tau / 2.6)
    parted = np.zeros_like(u)
    for at in rng.uniform(.3, .9, 7):
        side = rng.choice((-1, 1))
        parted += np.exp(-((q - (at * 150 - 20)) / 1.1) ** 2) * np.clip((x * side - rng.uniform(.3, .6)) * 3, 0, 1)
    height = .22 * barbs * np.clip(1 - np.abs(x) ** 4, 0, 1) + 1.3 * shaft - .5 * parted
    value = .93 + .06 * barbs - .3 * parted + .12 * shaft - .10 * np.abs(x) ** 3
    maps("pigeon_vane", height, value, .78 - .2 * shaft, 1.6)


bpy.ops.wm.read_factory_settings(use_empty=True)
body_maps()
vane_maps()
body()
wing(-1.0)
wing(1.0)
bpy.ops.export_scene.gltf(filepath=os.path.join(DIR, "pigeon.glb"), export_format="GLB", export_yup=True, export_animations=False, export_colors=True, export_tangents=True)
print("wrote pigeon")
