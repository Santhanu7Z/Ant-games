"""The first race's pigeon: assets/models/vehicles/pigeon.glb.

    /opt/anttools/venv/bin/python tools/assets/vehicles/pigeon.py

Written in Godot axes (x right, y up, -z forward, 1 unit = 1 cm). Three
objects so the game can flap it: body, wing_l and wing_r, each wing with its
origin at the shoulder. Colour is painted per vertex.
"""
import math
import os
import bpy

OUT = os.path.join(os.path.dirname(__file__), "../../../assets/models/vehicles/pigeon.glb")
SHOULDER = (3.6, 2.4, -2.5)


def lin(text):
    out = []
    for i in (1, 3, 5):
        c = int(text[i:i + 2], 16) / 255
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return out


BLUE, PALE, DARK, BAR = lin("#8d97a8"), lin("#b4bbc6"), lin("#4a505e"), lin("#2b2e37")
GREEN, PURPLE, PINK, HORN = lin("#3f7d68"), lin("#76528f"), lin("#c9605f"), lin("#3a3538")
CERE, ORANGE, BLACK, CLAW = lin("#e9e4da"), lin("#e0701c"), lin("#0b0a0a"), lin("#4a3a32")


def mix(a, b, t):
    t = min(1.0, max(0.0, t))
    return [x + (y - x) * t for x, y in zip(a, b)]


def add(a, b):
    return [x + y for x, y in zip(a, b)]


def sub(a, b):
    return [x - y for x, y in zip(a, b)]


def mul(a, k):
    return [x * k for x in a]


def cross(a, b):
    return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]


def unit(a):
    n = math.sqrt(sum(x * x for x in a)) or 1.0
    return [x / n for x in a]


def spline(points, t):
    n = len(points) - 1
    x = min(max(t, 0.0), 1.0) * n
    i = min(int(x), n - 1)
    f = x - i
    p1, p2 = points[i], points[i + 1]
    p0 = points[i - 1] if i else sub(mul(p1, 2), p2)
    p3 = points[i + 2] if i + 2 <= n else sub(mul(p2, 2), p1)
    return [0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3)
            for a, b, c, d in zip(p0, p1, p2, p3)]


class Mesh:
    def __init__(self):
        self.verts, self.cols, self.faces = [], [], []
        self.sheen = set()   # faces that take the iridescent material

    def vert(self, p, c):
        self.verts.append(p)
        self.cols.append(c)
        return len(self.verts) - 1

    def loft(self, path, radii, colour, rows=40, sides=32, ruffle=0.0):
        """A closed tube along a smooth path; radii are (half width, half height)."""
        ids = []
        for i in range(rows + 1):
            t = i / rows
            c = spline(path, t)
            rx, ry = spline(radii, t)
            ahead = unit(sub(spline(path, min(1, t + .01)), spline(path, max(0, t - .01))))
            side = unit(cross([0, 1, 0], ahead))
            up = cross(ahead, side)
            row = []
            for j in range(sides):
                a = math.tau * j / sides
                k = 1.0 + ruffle * math.sin(a * 16 + (i % 2) * math.pi) * math.sin(i * math.pi / 2 + .4)
                p = add(c, add(mul(side, math.cos(a) * max(rx, .02) * k), mul(up, math.sin(a) * max(ry, .02) * k)))
                speck = 1.0 + .07 * math.sin(p[0] * 9.1 + p[2] * 5.3) * math.sin(p[1] * 8.7 - p[2] * 3.1)
                row.append(self.vert(p, mul(colour(t, a, p), speck)))
            ids.append(row)
        for i in range(rows):
            for j in range(sides):
                k = (j + 1) % sides
                self.faces.append([ids[i][j], ids[i][k], ids[i + 1][k], ids[i + 1][j]])
        for end, row in ((0, ids[0]), (1, ids[-1])):
            tip = self.vert(spline(path, end), self.cols[row[0]])
            for j in range(sides):
                k = (j + 1) % sides
                self.faces.append([row[k], row[j], tip] if end == 0 else [row[j], row[k], tip])

    def feather(self, root, tip, width, colour, lift=0.12, steps=18, bend=0.0):
        """Arched vanes with a fine raised rachis and a round distal cap."""
        along = sub(tip, root)
        side = unit(cross([0, 1, 0], along))
        # The last half-width is an elliptical cap. Sample its arc by angle
        # to keep the end round even on the longest flight feathers.
        cap = min(.38, width * .52 / math.sqrt(sum(v * v for v in along)))
        rows = []
        section = (-1, -.68, -.28, -.07, 0, .07, .28, .68, 1)
        for i in range(steps + 5):
            angle = max(0, i - steps) * math.pi / 10
            t = (1 - cap) * min(1, i / steps) + cap * math.sin(angle)
            w = width * .5 * (.65 + .35 * math.sin(math.pi * t * .82)) * math.cos(angle)
            c = add(root, mul(along, t))
            c[1] += lift * math.sin(math.pi * t)
            c[2] += bend * math.sin(math.pi * t)
            tone = colour(t)
            row = []
            for x in section:
                point = add(c, mul(side, w * x))
                camber = .18 * (1 - x * x) + (.045 if x == 0 else 0)
                point[1] += w * (camber + .09 * x * math.sin(t * math.pi))
                shade = .92 - .13 * abs(x) + (.25 if x == 0 else 0)
                row.append(self.vert(point, mul(tone, shade)))
            if rows:
                for j in range(len(row) - 1):
                    self.faces.append([rows[-1][j], row[j], row[j + 1], rows[-1][j + 1]])
            rows.append(row)
        end = self.vert(tip, mul(colour(1), .90))
        for j in range(len(section) - 1):
            self.faces.append([rows[-1][j], end, rows[-1][j + 1]])

    def contour(self, root, tip, normal, width, tone, sheen=False):
        """One small body feather: dark at the root, pale at the rounded tip,
        so that neighbours overlap into visible scallops."""
        along = sub(tip, root)
        side = unit(cross(normal, along))
        ids = []
        for t, w, lift, shade in ((0.0, .45, .02, .62), (.42, 1.0, .16, .86), (.78, .82, .22, 1.04), (1.0, .10, .20, 1.22)):
            c = add(add(root, mul(along, t)), mul(normal, lift))
            ids.append([self.vert(add(c, mul(side, -width * w / 2)), mul(tone, shade)),
                        self.vert(add(c, mul(normal, .07)), mul(tone, shade * .78)),
                        self.vert(add(c, mul(side, width * w / 2)), mul(tone, shade))])
        for i in range(3):
            for j in range(2):
                if sheen:
                    self.sheen.add(len(self.faces))
                self.faces.append([ids[i][j], ids[i + 1][j], ids[i + 1][j + 1], ids[i][j + 1]])

    def build(self, name, origin=(0, 0, 0)):
        # Godot (x, y, z) -> Blender (x, -z, y), which the exporter turns back.
        data = bpy.data.meshes.new(name)
        local = [sub(v, origin) for v in self.verts]
        data.from_pydata([(v[0], -v[2], v[1]) for v in local], [], self.faces)
        attr = data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
        for i, c in enumerate(self.cols):
            attr.data[i].color = (*[min(1.0, max(0.0, x)) for x in c], 1.0)
        for poly in data.polygons:
            poly.use_smooth = True
        mat = bpy.data.materials.get("plumage") or bpy.data.materials.new("plumage")
        mat.use_nodes = True
        mat.use_backface_culling = False
        nodes = mat.node_tree.nodes
        bsdf = nodes["Principled BSDF"]
        col = nodes.get("Color Attribute") or nodes.new("ShaderNodeVertexColor")
        col.layer_name = "Col"
        mat.node_tree.links.new(col.outputs["Color"], bsdf.inputs["Base Color"])
        bsdf.inputs["Roughness"].default_value = 0.62
        data.materials.append(mat)
        if self.sheen:
            glint = bpy.data.materials.get("sheen") or mat.copy()
            glint.name = "sheen"
            data.materials.append(glint)
            for i in self.sheen:
                data.polygons[i].material_index = 1
        obj = bpy.data.objects.new(name, data)
        obj.location = (origin[0], -origin[2], origin[1])
        bpy.context.scene.collection.objects.link(obj)


def body_colour(t, a, p):
    belly = max(0.0, -math.sin(a))
    c = mix(BLUE, PALE, belly * .8)
    c = mix(c, DARK, (p[2] - 6) / 5)                       # rump and tail base
    # The neck's sheen: green below, purple above.
    neck = max(0.0, 1 - abs(p[2] + 8.6) / 2.6) * (1.0 if p[1] > 1.5 else 0.0)
    sheen = mix(GREEN, PURPLE, (p[1] - 5) / 3 + .25 * math.sin(p[0] * 2.3 + p[2] * 3.7))
    return mix(c, sheen, neck * .95)


BODY_PATH = [[0, 1.0, 11.0], [0, .4, 6.5], [0, -.3, 1.0], [0, .4, -4.0], [0, 3.0, -7.4], [0, 6.0, -9.2], [0, 7.7, -10.8], [0, 7.4, -12.9]]
BODY_RADII = [[1.2, .6], [3.4, 3.0], [5.0, 4.9], [4.6, 4.5], [2.7, 2.9], [1.95, 2.0], [2.45, 2.35], [.55, .55]]


def skin(t, a):
    """A point on the body loft, and the direction out of it."""
    c = spline(BODY_PATH, t)
    rx, ry = spline(BODY_RADII, t)
    ahead = unit(sub(spline(BODY_PATH, min(1, t + .01)), spline(BODY_PATH, max(0, t - .01))))
    side = unit(cross([0, 1, 0], ahead))
    up = cross(ahead, side)
    p = add(c, add(mul(side, math.cos(a) * rx), mul(up, math.sin(a) * ry)))
    out = unit(add(mul(side, math.cos(a) / max(rx, .05)), mul(up, math.sin(a) / max(ry, .05))))
    return p, out


def plumage(m):
    """Rows of overlapping feathers from the tail to the brow, laid backwards.
    They shrink on the neck and head and leave the eyes and bill clear."""
    t, row = .10, 0
    while t < .93:
        rx, ry = spline(BODY_RADII, t)
        small = t > .60
        width = 1.05 if small else 1.9
        count = max(8, int(math.pi * (rx + ry) / (width * .62)))
        for j in range(count):
            a = math.tau * (j + .5 * (row % 2)) / count
            root, out = skin(t, a)
            if t > .84 and abs(root[0]) > 1.3 and root[1] > 7.2:
                continue
            tip, _ = skin(max(0, t - (.040 if small else .075)), a)
            tone = body_colour(t, a, root)
            jitter = 1.0 + .13 * math.sin(j * 12.9 + row * 4.1)
            neck = .60 < t < .80
            if neck:
                tone = mix(GREEN, PURPLE, (root[1] - 3.0) / 3.5)
            m.contour(add(root, mul(out, .04)), add(tip, mul(out, .24)), out, width, mul(tone, jitter), sheen=neck)
        t += .019 if small else .030
        row += 1


def wing(sign):
    m = Mesh()
    sx, sy, sz = SHOULDER

    def at(out, y, back):
        return [sign * (sx + out), sy + y, sz + back]

    # The arm: a rounded leading edge out to the wrist.
    m.loft([at(-.6, 0, .4), at(5, .9, -.8), at(10, 1.1, -.6), at(15, .9, 1.0)],
           [[1.6, 1.0], [1.25, .8], [.85, .55], [.35, .22]], lambda t, a, p: mix(BLUE, DARK, t * .6), rows=18, sides=12)
    # Primaries sweep from the hand, dark-tipped, each bowed and lying over the next.
    for i in range(10):
        f = i / 9
        root = at(10.0 + 4.0 * (1 - f), .75 - .09 * i, .1 + f * 1.0)
        tip = at(26.8 + 1.5 * math.sin(f * math.pi) - 11.8 * f ** 1.8,
                 1.7 - .22 * i, 1.6 + 11.1 * math.sin(f * 1.48))
        m.feather(root, tip, 3.25, lambda t: mix(BLUE, mix(DARK, BAR, .35 + .45 * f), (t - .2) * 1.8),
                  lift=1.25 - .4 * f, steps=24, bend=.75 - .55 * f)
    # A short row over their roots, so the hand is not a comb of bare shafts.
    for i in range(9):
        f = i / 8
        m.feather(at(9.6 + 5.0 * (1 - f), 1.25 - .05 * i, f * .7), at(19.5 - 7.0 * f, 1.1 - .12 * i, 2.6 + 6.4 * f), 2.4,
                  lambda t: mix(BLUE, DARK, t * .8), lift=.5, bend=.8)
    # Secondaries, with the two black bars a rock dove carries.
    for i in range(10):
        f = i / 9
        out = 10.5 - 10.3 * f
        m.feather(at(out, .35, .3), at(out * 1.30, -.35 - .10 * i, 12.0 - 3.4 * f ** 2), 2.5,
                  lambda t: BAR if .64 < t < .82 or t > .93 else mix(PALE, BLUE, t * .5))
    # Coverts overlap the roots in two rows.
    for row, (length, width, lift) in enumerate(((5.6, 1.9, 1.0), (3.2, 1.5, 1.45))):
        for i in range(13):
            out = .3 + 13.0 * i / 12
            m.feather(at(out, lift, -.5 + .1 * row), at(out + 1.3, lift - .55, length - .5 + .8 * math.sin(i)), width,
                      lambda t, row=row: BAR if row == 0 and .55 < t < .88 else mix(BLUE, PALE, t * .7), lift=.3)
    # Small feathers wrap the leading edge, above and below, so the arm never shows.
    for y, drop, back in ((1.25, -.25, 2.6), (.55, -.35, 2.2), (-.75, .15, 2.4)):
        for i in range(24):
            out = .2 + 14.6 * i / 23
            arm = .9 * math.sin(math.pi * min(1.0, out / 17.0))
            thick = 1.0 - out / 24.0
            m.feather(at(out, arm + y * thick, -1.45 + .12 * out ** .8 * (out > 10)), at(out + .7, arm + y * thick + drop, back - 1.2),
                      1.35, lambda t: mix(BLUE, PALE, t * .5) if y > 0 else mix(PALE, BLUE, t * .4), lift=.3, steps=8)
    # Bow the whole wing: tips swept back and curled up, as on a downstroke.
    for v in m.verts:
        u = max(0.0, sign * v[0] - sx) / 28.0
        v[1] += 5.0 * u * u - 1.6 * math.sin(math.pi * min(1.0, u))  * u
        v[2] += 4.1 * u ** 2.2
    m.build("wing_l" if sign < 0 else "wing_r", [sign * sx, sy, sz])


def scaled(m, path, thick, thin, plates):
    """A leg or toe in overlapping horny rings."""
    rows = plates * 4
    for i in range(plates):
        t0, t1 = i / plates, (i + 1.12) / plates
        r = thick + (thin - thick) * t0
        m.loft([spline(path, t0), spline(path, (t0 + t1) / 2), spline(path, min(1, t1))], [[r * .84, r * .84], [r, r], [r * 1.12, r * 1.12]],
               lambda t, a, p: mul(PINK, (.55 + .55 * t) * (1.1 if math.sin(a) > 0 else .9)), rows=4, sides=10)


def body():
    m = Mesh()
    # Tail stock, deep breast, neck and head in one piece.
    m.loft(BODY_PATH, BODY_RADII, body_colour, rows=84, sides=40, ruffle=.012)
    plumage(m)
    # Tail fan with its dark end band.
    for i in range(11):
        f = (i - 5) / 5
        m.feather([f * 1.1, 1.0 - abs(f) * .3, 8.5], [f * 6.4, .5 - abs(f) * .5, 19.0 - abs(f) * 1.8], 2.7,
                  lambda t: BAR if .70 < t < .93 else mix(BLUE, DARK, t * .4), lift=.3)
    # Bill: dark, with the white cere over its root.
    m.loft([[0, 7.3, -12.4], [0, 7.05, -14.0], [0, 6.55, -15.2]], [[.72, .62], [.42, .36], [.04, .04]], lambda t, a, p: HORN, rows=12, sides=14)
    m.loft([[0, 7.82, -12.5], [0, 7.75, -13.2], [0, 7.4, -13.9]], [[.62, .30], [.56, .34], [.12, .08]], lambda t, a, p: CERE, rows=8, sides=12)
    for side in (-1.0, 1.0):
        # Eyes: orange iris proud of the head, black pupil proud of the iris.
        for x, r, tone in ((2.05, .62, ORANGE), (2.45, .34, BLACK)):
            m.loft([[side * (x - .32), 8.15, -11.35], [side * x, 8.15, -11.4], [side * (x + .24), 8.15, -11.42]],
                   [[r * .9, r * .9], [r, r], [.03, .03]], lambda t, a, p, tone=tone: tone, rows=8, sides=16)
        # Legs tucked under, toes spread to seize.
        hip = [side * 1.9, -3.6, .6]
        foot = [side * 2.3, -7.6, -.2]
        m.loft([hip, [side * 2.2, -5.0, 1.0], [side * 2.25, -5.9, .85]], [[1.0, 1.0], [.62, .62], [.46, .46]], lambda t, a, p: mix(BLUE, DARK, t), rows=10, sides=12)
        shank = [[side * 2.25, -5.8, .9], [side * 2.3, -6.7, .45], foot]
        scaled(m, shank, .46, .40, 9)
        for toe in ([side * 1.4, -.5, -2.4], [0, -.6, -2.9], [side * -1.2, -.5, -2.3], [0, -.4, 1.8]):
            end = add(foot, toe)
            knuckle = add(foot, add(mul(toe, .55), [0, .35, 0]))
            scaled(m, [foot, knuckle, end], .42, .24, 8)
            m.loft([end, add(end, mul(toe, .18)), add(end, add(mul(toe, .28), [0, -.55, 0]))], [[.19, .19], [.13, .13], [.02, .02]], lambda t, a, p: CLAW, rows=6, sides=8)
    m.build("body")


bpy.ops.wm.read_factory_settings(use_empty=True)
body()
wing(-1.0)
wing(1.0)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_animations=False)
print("wrote", OUT)
