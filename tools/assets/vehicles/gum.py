"""Chewed gum, pulled about: assets/models/vehicles/track_gum.glb, one wad.

    blender --background --python tools/assets/vehicles/gum.py

Godot axes, 1 unit = 1 cm, sitting on y = 0. Colour is painted per vertex;
the soft surface uses src/vehicles/gum.gdshader.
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


BODY, CREST, FOLD, GRIT = lin("#b1647c"), lin("#d7889e"), lin("#974c5d"), lin("#4c3122")
SOIL, STONE = lin("#a47450"), lin("#d6b58b")
# angle, extra reach, half width of each pulled tongue
TONGUES = [(0.35, .28, .20), (2.55, .34, .15), (3.9, .18, .26), (5.25, .23, .22)]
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
    r += .019 * math.sin(17*a + .3) + .009 * math.sin(31*a + 1.3)
    return r + sum(reach * math.exp(-(wrap(a - at) / width) ** 2) for at, reach, width in TONGUES)


def height(x, z, q, a):
    """Thickness of the wad at (x, z); q is 0 at the middle, 1 at the edge."""
    lumps = sum(h * math.exp(-((x - cx) ** 2 + (z - cz) ** 2) / s ** 2) for cx, cz, h, s in LUMPS)
    # Folds run out along each tongue, where the gum was dragged.
    drag = sum(math.exp(-(wrap(a - at) / (width * 2.2)) ** 2) for at, _, width in TONGUES)
    folds = .024 * drag * math.sin(a * 23 + 2 * noise(x * 3, z * 3)) * max(0.0, min(1.0, (q - .4) * 2.5))
    wrinkle = .05 * (noise(x * 6.5, z * 6.5) - .5) + .02 * (noise(x * 17, z * 17) - .5)
    # Two long folds, rolled over by the last bite.
    for cx, cz, turn, long in ((-.06, .02, .5, .62), (.20, -.04, 2.2, .46)):
        u = (x - cx) * math.cos(turn) + (z - cz) * math.sin(turn)
        v = (z - cz) * math.cos(turn) - (x - cx) * math.sin(turn) + .10 * math.sin(u * 6)
        along = math.exp(-(u / long) ** 4)
        folds += along * (.064 * math.exp(-(v / .112) ** 2) - .049 * math.exp(-((v - .14) / .074) ** 2))
    # Creases where one chewed fold has been pressed over another.
    crease = -.032 * max(0.0, 1 - abs(noise(x * 3.1 + 7, z * 3.1) - .5) * 9) * (1 - q)
    # Shallow crescent of tooth cups, with a little gum displaced around each.
    for cx, cz, w, h in ((-.39, -.13, .089, .064), (-.24, -.24, .080, .095),
                         (-.055, -.285, .076, .119), (.126, -.29, .078, .10),
                         (.295, -.246, .069, .084), (.418, -.156, .057, .065)):
        u, v = x - cx, z - cz
        d = math.hypot((u + v * cx) / w, (v - u * cx) / h)
        folds += .017 * math.exp(-((d - 1.04) / .25) ** 2) - .055 * math.exp(-d ** 3)
    # Compressed diagonal tread, partly erased by the rolled fold.
    for i in range(5):
        u = x - .052 - .108 * i
        v = z + .39 - .048 * i
        distance = ((abs(u + v * .40) / .046) ** 4 + (abs(v - u * .40) / .096) ** 4) ** .25
        folds += .013 * math.exp(-((distance - 1.14) / .33) ** 2) - .041 * math.exp(-distance ** 4)
    # Partial incisor prints on the high folds, crossing their grain.
    for cx, cz, angle, width in ((-.43, -.28, -.48, .084), (-.27, -.17, -.32, .077),
                                 (-.11, -.096, .15, .068), (.134, .08, .28, .075),
                                 (.294, .01, .42, .078), (.43, -.077, .68, .069)):
        u = ((x - cx) * math.cos(angle) - (z - cz) * math.sin(angle)) / width
        v = ((x - cx) * math.sin(angle) + (z - cz) * math.cos(angle)) / .088
        d = (abs(u)**3 + abs(v + .22 * u*u)**3)**(1/3)
        folds += .019 * math.exp(-((d - 1.21) / .31)**2) - .065 * math.exp(-d**3)
    # A feathered skirt continues below the road to accommodate small height changes.
    t = min(1, max(0, (q - .44) / .37))
    edge = 1 - t * t * (3 - 2 * t)
    # The skirt lands in a flattened pad. Round over the last few
    # millimetres before continuing below the uneven road surface.
    roll = .018 + .013 * noise(10*x, 10*z)
    lip = roll * math.exp(-((q - .795 - .019 * math.sin(17*a)) / .065) ** 2)
    apron = .034 + lip + .009 * (noise(20*x, 20*z) - .5) - .184 * q ** 14
    y = (.141 + .42 * lumps + .56 * folds + .78 * wrinkle + crease) * edge + apron * (1 - edge)
    # A soft raised lip pressed back into the front face.
    u = z + .32 - .065*math.sin(7*x + .4)
    y += math.exp(-((x-.025)/.42)**4) * (.032*math.exp(-(u/.052)**2) - .015*math.exp(-((u+.065)/.057)**2))
    # Ease the tops where two folds meet.
    if y > .28:
        y = .28 + .11 * math.tanh((y - .28) / .11)
    return y, folds + wrinkle + crease


def surface(x, z):
    a = math.atan2(z, x)
    return height(x, z, math.hypot(x, z) / outline(a), a)[0]


def build():
    verts, cols, faces = [], [], []

    def vert(p, c):
        verts.append(p)
        cols.append(c)
        return len(verts) - 1

    rings, sides = 68, 272
    rows = []
    for i in range(1, rings + 1):
        q = i / rings
        row = []
        for j in range(sides):
            a = math.tau * j / sides
            r = outline(a) * q
            x, z = math.cos(a) * r, math.sin(a) * r
            y, dent = height(x, z, q, a)
            tone = mix(BODY, CREST, (y - .09) * 2.1)
            tone = mix(tone, FOLD, -dent * 4.2)
            # Dust catches on the thin, stretched edges.
            dust = noise(x * 10, z * 10)
            tone = mix(tone, SOIL, (q - .825 + .18 * (dust - .5)) * 6)
            row.append(vert([x, y, z], tone))
        rows.append(row)
    middle = vert([0, height(0, 0, 0, 0)[0], 0], BODY)
    for j in range(sides):
        k = (j + 1) % sides
        faces.append([middle, rows[0][k], rows[0][j]])
        for i in range(rings - 1):
            faces.append([rows[i][j], rows[i][k], rows[i + 1][k], rows[i + 1][j]])

    # Round the rolled edges without smoothing away the small bite prints.
    for _ in range(6):
        old = [v[1] for v in verts]
        for i in range(1, rings - 1):
            for j in range(sides):
                m = rows[i][j]
                adjacent = (m-sides, m+sides, rows[i][j-1], rows[i][(j+1)%sides])
                verts[m][1] = .46 * old[m] + .135 * sum(old[k] for k in adjacent)

    # Nearby gum vertices receive a small contact stain below each grain.
    cells = {}
    for i, (x, y, z) in enumerate(verts):
        cells.setdefault((math.floor(x*10), math.floor(z*10)), []).append(i)

    def thread(start, end, bow, lift, radius, colour):
        # Draw a tapering filament across a crease, rooted into the fold at each end.
        x, z = start
        dx, dz = end[0] - x, end[1] - z
        length = math.hypot(dx, dz)
        nx, nz = -dz / length, dx / length
        y0, y1 = surface(x, z), surface(*end)
        for j in range(19):
            t = j / 18
            arc = 4 * t * (1 - t)
            px, pz = x + dx * t + nx * arc * bow, z + dz * t + nz * arc * bow
            bed = surface(px, pz)
            span = max(0, y0 + (y1 - y0) * t + lift * arc - bed)
            py = bed + span * arc - .023 * (1 - arc) ** 2
            r = radius * (.06 + 4.5 * arc * (1.065 - arc))
            base = len(verts)
            for k in range(7):
                angle = math.tau * k / 7
                lateral = r * math.cos(angle)
                vert([px + nx * lateral, py + r * math.sin(angle), pz + nz * lateral], colour)
            if j:
                for k in range(7):
                    m, n = base + k, base + (k + 1) % 7
                    faces.append([m - 7, m, n, n - 7])

    for x, z, ex, ez, bow in ((-.48, .10, -.06, .27, .045), (.05, .18, .39, .35, -.038),
                               (.23, -.04, .57, .19, .028), (-.51, -.29, -.17, -.41, -.05),
                               (-.24, .31, -.56, .46, -.02), (-.10, -.23, .16, -.15, -.031)):
        for j in range(1 + int(hash2(x, z) * 3)):
            thread((x, z + j * .037), (ex - .028 * j, ez - .008 * j), bow + j * .013,
                   .011 + .009 * j, (.0055, .0036, .0028)[j], mix(BODY, CREST, .42 - .11 * j))

    # A folded strip of gum. The free edge rolls back underneath, with
    # stretched fibres along it and the scalloped print of a row of teeth.
    for i in range(107):
        t = i / 106
        x = -.59 + 1.17*t
        z = -.018 + .086 * math.sin(5.3*t + .68) + .28*x
        taper = math.sin(math.pi*t)**.63
        y = .018 + .203*taper + .024 * math.sin(10*t + .5)
        for j in range(48):
            a = j * math.tau / 48
            u, v = math.cos(a), math.sin(a)
            crease = .005 * math.sin(13*a + 3*t) + .005 * math.sin(23*a - 6*t)
            radius = taper * (.16 + crease + .032*math.cos(t*12 + 1.3)) + .001
            px = x + .035*v*taper
            pz = z + radius*u - .049*v*taper
            py = y + radius*v*.92
            dent = 0
            for k in range(5):
                dx = (px + .34 - .159*k) / .062
                dz = (pz + .081 - .04*math.sin(2*k)) / .074
                dent += math.exp(-((dx + .32 * dz)**4 + dz**4))
            py -= .065 * dent * max(0, v)
            tone = mix(BODY, CREST, .15 + .34*v + crease*8 - dent*.28)
            m = vert([px, py, pz], mix(tone, FOLD, -v))
            if i:
                other = m + 1 if j < 47 else m - 47
                faces.append([m-48, m, other, other-48])

    # Flatten the wad and its adhering fibres together.
    for v in verts:
        if v[1] > .049:
            v[1] = .049 + (v[1] - .049) * .71

    # Worn sand, tiny flakes of bark and pale quartz pressed into the surface.
    soil = len(faces)
    for n in range(535):
        a = math.tau * hash2(n, 1.3)
        q = .76 + .20 * hash2(n, 7.1) if n < 230 else .12 + .65 * hash2(n, 2.4)
        if n >= 310:
            # Broken clusters of road crumbs outside the lip.
            a = math.tau * hash2(n // 12, .3) + .26 * (hash2(n, 7.2) - .5)
            q = .94 + .34 * hash2(n, .58)
        r = outline(a) * q
        x, z = math.cos(a) * r, math.sin(a) * r
        if n >= 450:
            group = (n - 450) // 17
            cx, cz = ((-.54,-.78),(-.69,-.85),(.88,-.56),(-1.04,-.47),(-.06,-.92))[group]
            x, z = cx + .12*math.cos(n*2.4)*hash2(n, 3), cz + .062*math.sin(n*2.4)*hash2(n, 1)
        size = .006 + .023 * hash2(n, 4.9) ** 3
        if n >= 310:
            size *= 1.18
        bed = surface(x, z)
        if bed > .049:
            bed = .049 + (bed - .049) * .71
        if bed < .012:
            size = .020 + size * .73
            y = -.049 + .011 * hash2(n, 9)
        else:
            y = bed - size * (.32 + .28 * hash2(n, 3.8))
        if n >= 450:
            size = .015 + .027*hash2(n, 3)**2
            y = -.014 + .014*hash2(1.5, n)
        # Orient the grain on the fold. Gravel off the wad has a buried foot.
        sx = sz = 0
        if bed > .015:
            sx = (surface(x + size, z) - surface(x - size, z)) / (2 * size)
            sz = (surface(x, z + size) - surface(x, z - size)) / (2 * size)
        for ix in range(math.floor(x*10)-1, math.floor(x*10)+2):
            for iz in range(math.floor(z*10)-1, math.floor(z*10)+2):
                for i in cells.get((ix, iz), ()):
                    vx, vy, vz = verts[i]
                    d = ((vx-x)**2 + (vz-z)**2) / size**2
                    if d < 3:
                        pressure = math.exp(-d * .85)
                        verts[i][1] -= .19 * size * pressure
                        cols[i] = mix(cols[i], GRIT, .26 * pressure)
        tone = mix(GRIT, STONE if n % 4 == 0 else SOIL, hash2(n, 9.2) ** 2)
        base = len(verts)
        turn = n * 2.4
        sides = 11 if size > .023 else 6
        for level, width in ((-.50, .64), (-.14, .96), (.28, 1), (.57, .62)):
            for k in range(sides):
                angle = math.tau * k / sides
                u = size * width * math.cos(angle) * (.85 + .21 * hash2(n, k))
                v = size * width * math.sin(angle) * (.59 + .22 * hash2(k, n))
                vert([x + u * math.cos(turn) - v * math.sin(turn), y + size * (level + .10 * hash2(n, k)),
                      z + v * math.cos(turn) + u * math.sin(turn)], mix(tone, STONE, level * .16))
        top = vert([x + size * .14, y + size * .69, z], mix(tone, STONE, .10))
        for i in range(base, top):
            v = verts[i]
            v[1] += (v[0]-x)*sx + (v[2]-z)*sz
            cols[i] = mix(cols[i], GRIT, .30 * (1 - (i-base) // sides / 3))
        bottom = vert([x, y - size * .71, z], GRIT)
        for k in range(sides):
            m, j = base + k, base + (k + 1) % sides
            faces.append([m, j, bottom])
            for _ in range(3):
                faces.append([j, m, m + sides, j + sides])
                m, j = m + sides, j + sides
            faces.append([j, m, top])

    # Shallow, broken clods of packed soil immediately around the gum.
    for n, (x, z, length, width, tilt) in enumerate(((-.46, -.77, .28, .093, .47),
            (-.57, -.88, .14, .064, -.5), (-.94, -.34, .22, .11, .27),
            (.88, -.56, .24, .126, -.23), (.31, -.84, .12, .082, -.6),
            (-1.12, .06, .145, .08, .82), (-.20, -.71, .12, .076, -.4))):
        for j in range(24):
            u = j / 11.5 - 1
            for k in range(15):
                v = k / 7 - 1
                px = x + length*u*math.cos(tilt) - width*v*math.sin(tilt)
                pz = z + length*u*math.sin(tilt) + width*v*math.cos(tilt)
                grit = noise(px*59, pz*59)
                relief = .062*noise(px*21, pz*21) + .028*grit
                py = -.018 + relief - .11*(u*u + v*v)
                tone = mix(lin("#492b20"), lin("#95674a"), .28*grit + .27*noise(px*34, pz*34))
                m = vert([px, py, pz], tone)
                if j and k:
                    faces.append([m-16, m-15, m, m-1])

    # Tiny clover sprigs torn up with the dirt. Pairs of lobes, a pale
    # chevron and a folded central vein on each leaflet.
    leaves = len(faces)
    root, leaf, vein = lin("#473623"), lin("#23512b"), lin("#99b665")
    for n, (x, z, scale, turn) in enumerate(((.95, -.58, .68, .49), (-.96, -.53, 1.06, 2.1),
                                            (-1.12, -.41, .52, .82), (-.76, -.59, .37, 2.84))):
        # Bent stalk joining the three leaflets.
        for i in range(13):
            t = i/12
            for k in range(8):
                theta = math.tau*k/8
                m = vert([x + .012*math.cos(theta) + .052*(1-t)**2, -.085 + .15*t,
                          z + .012*math.sin(theta) + .047*(1-t)], mix(root, vein, .7*t))
                if i:
                    other = m + 1 if k < 7 else m - 7
                    faces.append([other-8, other, m, m-8])
        for j in range(3):
            a = turn + j * 2.094 + .29 * hash2(j, n)
            length = scale * (.118 + .105 * hash2(n, j))
            shade = mix(leaf, vein, .28 * hash2(n + 1, j))
            for k in range(25):
                t = .5 - .5*math.cos(math.pi*k / 24)
                for col in range(-10, 11):
                    v = col / 10
                    u = abs(v)
                    reach = length * t * (1 - .13 * math.exp(-u*u*16))
                    side = length * .49 * math.sqrt(.003 + 4*t*(1-t)) * v * (.54 + .61*t)
                    px = x + reach * math.cos(a) - side * math.sin(a)
                    pz = z + reach * math.sin(a) + side * math.cos(a)
                    arch = math.sin(t * 2.12)
                    py = .055 + (.018 + .043 * hash2(j+.3, n)) * arch - .035*t*t
                    py += length * (.19 * u - .27 * v*v + .07 * math.sin(5*t+a) * v) * arch
                    stripe = math.exp(-((t - .63 + .18*u) / .046)**2)
                    ribs = max(0, math.cos(33*(t - .27*u)))**6
                    py += .003 * (ribs + math.exp(-v*v*65))
                    tone = mix(shade, vein, .45 * stripe + (.68 if col == 0 else .29 * ribs + .09 * hash2(k, col)))
                    m = vert([px, py, pz], mix(root, tone, min(1, .51 + 2*t)))
                    if k and col > -10:
                        faces.append([m-22, m-21, m, m-1])

    # A torn scrap of waxed foil is pinched under one lip. The printed
    # face carries a berry and cream stripes, with bare foil at the tears.
    wrapper = len(faces)
    ink, paper, foil = lin("#196875"), lin("#efddae"), lin("#b5bfd1")
    berry = lin("#c33454")
    for i in range(73):
        t = i/72
        for j in range(47):
            v = j/46
            u = t + (.007 * math.sin(j*1.3) + .024*noise(v*13, 3)) * t**9
            side = v + (.038 * noise(22*t, 4) - .021) * (2*v-1)**8
            x = .25 + u*.57 - side*.18
            z = -.33 - u*.36 - side*.36
            # Small buckles across the two larger creases, and a turned corner.
            crinkle = .011 * (noise(29*u, 22*v) - .5) + .006 * abs(math.sin(37*u + 22*v))
            lift = max(0, u + v - 1.68)
            y = -.085 + .169 * math.sin(2.49*u) + .024 * math.sin(9*u + 3*v) + crinkle
            y += .034 * math.exp(-((u-.74+.15*v)/.029)**2) + .73*lift*lift
            x -= .46*lift*lift
            z += .32*lift*lift
            border = min(1-t, v, 1-v)
            tone = ink
            if border < .042 or lift > .20:
                tone = foil
            elif border < .092 or .15 < border < .18:
                tone = paper
            d = math.hypot((t-.58)*1.53, v-.51)
            if d < .263:
                tone = paper
            if math.hypot((t-.545)*1.53, v-.55) < .108 or math.hypot((t-.645)*1.53, v-.50) < .096:
                tone = berry
            if ((t-.55)/.068)**2 + ((v-.38+1.16*(t-.55))/.048)**2 < 1:
                tone = leaf
            m = vert([x, y, z], mix(tone, GRIT, .16*noise(u*31, v*26)))
            if i and j:
                faces.append([m-48, m-47, m, m-1])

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
    matte = mat.copy()
    matte.name = "gum_grit"
    data.materials.append(matte)
    clover = mat.copy()
    clover.name = "gum_clover"
    data.materials.append(clover)
    scrap = mat.copy()
    scrap.name = "gum_wrapper"
    data.materials.append(scrap)
    for i, poly in enumerate(data.polygons):
        poly.material_index = 3 if i >= wrapper else 2 if i >= leaves else int(i >= soil)
        poly.use_smooth = True
    bpy.context.scene.collection.objects.link(bpy.data.objects.new("gum", data))


bpy.ops.wm.read_factory_settings(use_empty=True)
build()
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_animations=False)
print("wrote", OUT)
