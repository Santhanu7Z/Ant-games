"""Chewed gum, pulled about: assets/models/vehicles/track_gum.glb, one wad.

    blender --background --python tools/assets/vehicles/gum.py

Godot axes, 1 unit = 1 cm, sitting on y = 0. Colour is painted per vertex;
the wet surface is the "gum" material in src/vehicles/part_kit.gd.
"""
import math
import os
import bpy

OUT = os.path.join(os.path.dirname(__file__), "../../../assets/models/vehicles/track_gum.glb")


def lin(text):
    out = []
    for i in (1, 3, 5):
        c = int(text[i:i + 2], 16) / 255
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return out


BODY, CREST, FOLD, GRIT = lin("#8c3654"), lin("#bd6b82"), lin("#45182a"), lin("#4c3122")
# angle, extra reach, half width of each pulled tongue
TONGUES = [(0.35, .28, .20), (2.55, .34, .15), (3.9, .18, .26), (5.25, .30, .16)]
# x, z, height, spread of each lump
LUMPS = [(-.20, .06, .46, .27), (.34, -.20, .40, .21), (.18, .36, .30, .17), (-.44, -.30, .24, .15), (.52, .26, .18, .13)]


def mix(a, b, t):
    t = min(1.0, max(0.0, t))
    return [x + (y - x) * t for x, y in zip(a, b)]


def hash2(x, z):
    return (math.sin(x * 127.1 + z * 311.7) * 43758.5453) % 1.0


def noise(x, z):
    i, j = math.floor(x), math.floor(z)
    f, g = x - i, z - j
    f, g = f * f * (3 - 2 * f), g * g * (3 - 2 * g)
    a, b, c, d = hash2(i, j), hash2(i + 1, j), hash2(i, j + 1), hash2(i + 1, j + 1)
    return a + (b - a) * f + (c - a) * g + (a - b - c + d) * f * g


def wrap(a):
    return (a + math.pi) % math.tau - math.pi


def outline(a):
    r = .82 + .12 * math.sin(2 * a + 1.1) + .09 * math.sin(3 * a + .4) + .07 * math.sin(5 * a + 2) + .03 * math.sin(11 * a)
    return r + sum(reach * math.exp(-(wrap(a - at) / width) ** 2) for at, reach, width in TONGUES)


def height(x, z, q, a):
    """Thickness of the wad at (x, z); q is 0 at the middle, 1 at the edge."""
    lumps = sum(h * math.exp(-((x - cx) ** 2 + (z - cz) ** 2) / s ** 2) for cx, cz, h, s in LUMPS)
    # Folds run out along each tongue, where the gum was dragged.
    drag = sum(math.exp(-(wrap(a - at) / (width * 2.2)) ** 2) for at, _, width in TONGUES)
    folds = .035 * drag * math.sin(a * 23 + 2 * noise(x * 3, z * 3)) * max(0.0, min(1.0, (q - .4) * 2.5))
    wrinkle = .05 * (noise(x * 6.5, z * 6.5) - .5) + .02 * (noise(x * 17, z * 17) - .5)
    # Creases where one chewed fold has been pressed over another.
    crease = -.11 * max(0.0, 1 - abs(noise(x * 3.1 + 7, z * 3.1) - .5) * 9) * (1 - q)
    edge = max(0.0, 1 - q ** 7) ** .42    # a rounded bead, not a knife edge
    return max(.012, (.22 + lumps + folds + wrinkle + crease) * edge), folds + wrinkle + crease


def build():
    verts, cols, faces = [], [], []

    def vert(p, c):
        verts.append(p)
        cols.append(c)
        return len(verts) - 1

    rings, sides = 46, 180
    rows = []
    for i in range(1, rings + 1):
        q = i / rings
        row = []
        for j in range(sides):
            a = math.tau * j / sides
            r = outline(a) * q
            x, z = math.cos(a) * r, math.sin(a) * r
            y, dent = height(x, z, q, a)
            tone = mix(BODY, CREST, (y - .26) * 2.6)
            tone = mix(tone, FOLD, -dent * 14 + max(0, q - .82) * 2.0)
            if q > .6 and noise(x * 23, z * 23) > .80:
                tone = mix(tone, GRIT, .9)
            row.append(vert([x, y, z], tone))
        rows.append(row)
    middle = vert([0, height(0, 0, 0, 0)[0], 0], BODY)
    for j in range(sides):
        k = (j + 1) % sides
        faces.append([middle, rows[0][k], rows[0][j]])
        for i in range(rings - 1):
            faces.append([rows[i][j], rows[i][k], rows[i + 1][k], rows[i + 1][j]])

    def thread(start, end, lift, thick, thin):
        steps, n = 26, 12
        ids = []
        way = [e - s for s, e in zip(start, end)]
        flat = math.hypot(way[0], way[2])
        side = [-way[2] / flat, 0, way[0] / flat]
        for i in range(steps + 1):
            t = i / steps
            c = [s + w * t for s, w in zip(start, way)]
            c[1] += lift * math.sin(math.pi * t)
            c = [p + s * .06 * math.sin(t * 7) * math.sin(math.pi * t) for p, s in zip(c, side)]
            # Fat where it leaves the wad, drawn thin, closing to a dab on the ground.
            rad = thin + (thick - thin) * max(0.0, 1 - 2 * t) ** 2.0 + .022 * math.exp(-((t - .93) / .06) ** 2)
            rad *= min(1.0, .08 + (1 - t) * 14)
            ids.append([vert([c[0] + side[0] * rad * math.cos(math.tau * j / n),
                              max(.005, c[1] + rad * math.sin(math.tau * j / n)),
                              c[2] + side[2] * rad * math.cos(math.tau * j / n)],
                             mix(BODY, CREST, .35 + .5 * math.sin(math.pi * t))) for j in range(n)])
        for i in range(steps):
            for j in range(n):
                k = (j + 1) % n
                faces.append([ids[i][j], ids[i][k], ids[i + 1][k], ids[i + 1][j]])

    for start, at, far, lift in (([-.18, .46, .05], .35, 1.55, .12), ([.30, .36, -.18], 5.25, 1.62, .06),
                                 ([-.20, .44, .06], 2.55, 1.48, .16)):
        thread(start, [math.cos(at) * far * .84, .02, math.sin(at) * far * .84], lift, .10, .026)

    data = bpy.data.meshes.new("gum")
    data.from_pydata([(v[0], -v[2], v[1]) for v in verts], [], faces)
    attr = data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for i, c in enumerate(cols):
        attr.data[i].color = (*c, 1.0)
    for poly in data.polygons:
        poly.use_smooth = True
    mat = bpy.data.materials.new("gum")
    mat.use_nodes = True
    col = mat.node_tree.nodes.new("ShaderNodeVertexColor")
    col.layer_name = "Col"
    mat.node_tree.links.new(col.outputs["Color"], mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    data.materials.append(mat)
    bpy.context.scene.collection.objects.link(bpy.data.objects.new("gum", data))


bpy.ops.wm.read_factory_settings(use_empty=True)
build()
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_animations=False)
print("wrote", OUT)
