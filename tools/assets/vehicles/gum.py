"""Chewed gum, pulled about: assets/models/vehicles/track_gum.glb, one wad.

    blender --background --python tools/assets/vehicles/gum.py

Godot axes, 1 unit = 1 cm, sitting on y = 0. Colour is painted per vertex;
the soft surface is the "gum" material in src/vehicles/part_kit.gd.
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
PRESSED, SOIL, STONE = lin("#674034"), lin("#926440"), lin("#80604a")
# angle, extra reach, half width of each pulled tongue
TONGUES = [(0.35, .28, .20), (2.55, .34, .15), (3.9, .18, .26), (5.25, .30, .16)]
# x, z, height, spread of each lump
# The two big ones are squashed wide: chewed folds, not peaks.
LUMPS = [(-.20, .06, .17, .38), (.34, -.20, .16, .32), (.18, .36, .22, .22), (-.44, -.30, .19, .19), (.52, .26, .16, .16)]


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
    # Two long folds, rolled over by the last bite.
    for cx, cz, turn, long in ((-.06, .02, .5, .62), (.20, -.04, 2.2, .46)):
        u = (x - cx) * math.cos(turn) + (z - cz) * math.sin(turn)
        v = (z - cz) * math.cos(turn) - (x - cx) * math.sin(turn) + .10 * math.sin(u * 6)
        along = math.exp(-(u / long) ** 4)
        folds += along * (.085 * math.exp(-(v / .085) ** 2) - .075 * math.exp(-((v - .14) / .055) ** 2))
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
            tone = mix(tone, FOLD, -dent * 14 + max(0, q - .82) * .5)
            # Dust catches on the thin, stretched edges.
            dust = noise(x * 10, z * 10)
            tone = mix(tone, SOIL, (q - .94 + .10 * (dust - .5)) * 7)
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

    # Broken patches of pressed soil taper into the road between grains.
    soil = len(faces)
    for n in range(42):
        a = math.tau * hash2(n, 5.3)
        width = .03 + .09 * hash2(n, 4.6)
        for j in range(-2, 3):
            angle = a + width * j / 2
            x, z = math.cos(angle), math.sin(angle)
            r = outline(angle)
            spread = .1 * (1 - abs(j) * .47) * hash2(n, 8)
            inner = vert([x * (r - .03), .013, z * (r - .03)], PRESSED)
            outer = vert([x * (r + spread), -.004, z * (r + spread)], SOIL)
            if j > -2:
                faces.append([inner - 2, inner, outer, outer - 2])

    for n in range(150):
        a = math.tau * hash2(n, 1.3)
        r = outline(a) * (.99 + .17 * hash2(n, 7.1) ** 2)
        size = .016 + .036 * hash2(n, 4.9) ** 3
        c = [math.cos(a) * r, size * .12, math.sin(a) * r]
        tone = mix(PRESSED, STONE, hash2(n, 9.2))
        ids = [vert([c[0] + dx * size * (.7 + .6 * hash2(n, i)), c[1] + dy * size * .42,
                     c[2] + dz * size * (.7 + .6 * hash2(i, n))], tone)
               for i, (dx, dy, dz) in enumerate(((1, 0, 0), (0, 0, 1), (-1, 0, 0), (0, 0, -1), (0, 1, 0), (0, -1, 0)))]
        for i in range(4):
            k = (i + 1) % 4
            faces.append([ids[k], ids[i], ids[4]])
            faces.append([ids[i], ids[k], ids[5]])

    data = bpy.data.meshes.new("gum")
    data.from_pydata([(v[0], -v[2], v[1]) for v in verts], [], faces)
    attr = data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for i, c in enumerate(cols):
        attr.data[i].color = (*c, 1.0)
    mat = bpy.data.materials.new("gum")
    mat.use_nodes = True
    col = mat.node_tree.nodes.new("ShaderNodeVertexColor")
    col.layer_name = "Col"
    mat.node_tree.links.new(col.outputs["Color"], mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    data.materials.append(mat)
    dry = mat.copy()
    dry.name = "gum_dry"
    data.materials.append(dry)
    matte = mat.copy()
    matte.name = "grit"       # not in part_kit's table: plain matte
    data.materials.append(matte)
    for i, poly in enumerate(data.polygons):
        x, z, _ = poly.center
        poly.material_index = 2 if i >= soil else int(noise(x * 5, z * 5) > .48)
        poly.use_smooth = True
    bpy.context.scene.collection.objects.link(bpy.data.objects.new("gum", data))


bpy.ops.wm.read_factory_settings(use_empty=True)
build()
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_animations=False)
print("wrote", OUT)
