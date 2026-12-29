"""The leafcutter settlement: nest with its root arch, workshop, huts, lanterns, tools and salvage.
Run: /opt/anttools/venv/bin/python tools/assets/environment/settlement.py"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from craft import *


def nest():
    """Mound with its mouth toward +x. Local origin is the mound centre."""
    base = Mesh(5)
    g = base.rng
    base.blob((-.6, .4, 0), (4.0, 3.9, 4.2), "soil", seg=30, rings=18, rough=.22)
    base.blob((-1.0, 2.6, .3), (2.5, 2.5, 2.4), "soil", seg=24, rings=14, rough=.3)
    for i in range(16):
        a = g.uniform(.65, TAU - .65)
        r = g.uniform(3.0, 4.1)
        base.blob((r * math.cos(a) - .5, .1, r * math.sin(a)), (g.uniform(.7, 1.5), g.uniform(.5, 1.6), g.uniform(.7, 1.4)), "soil", seg=14, rings=9, rough=.35)
    for z in (-2.3, 2.3):
        base.blob((2.5, .5, z), (1.5, 2.3, 1.1), "soil", seg=18, rings=12, rough=.3)
    m = remeshed(base, .165, 2, "soil")

    def carve(p):
        """Press the chamber in, then sculpt ledges and pellets."""
        q = np.array(p)
        yz = math.hypot(q[2] / 1.45, (q[1] - .95) / 1.75)
        n = fbm(q, .55, 3, 3)
        q += unit(v3(q[0], q[1] * .4, q[2])) * (.32 * n)
        q += unit(v3(q[0], 0, q[2])) * .08 * math.sin(q[1] * 4.2 + 2.5 * fbm(q, .3, 2, 8))
        q += unit(v3(q[0], .3, q[2])) * .12 * fbm(q, 2.4, 2, 5)
        if q[0] > .2 and yz < 1.35:
            k = min(1, max(0, (1.35 - yz) / .5))
            k = k * k * (3 - 2 * k)
            # The passage bends behind the comb, below the intact crown.
            bend = math.exp(-((q[2] + .36) / .78)**4 - ((q[1] - .52) / 1.18)**4)
            q[0] = q[0] * (1 - k) + (-1.4 + .5 * n - 1.72 * bend) * k
            q[2] -= .30 * bend * k
        return q
    m.shift(carve)
    keep = [i for i, f in enumerate(m.f) if max(m.v[k][1] for k in f) > -.15]
    m.f, m.uv, m.m, m.s = ([x[i] for i in keep] for x in (m.f, m.uv, m.m, m.s))
    for i, p in enumerate(m.v):
        n = fbm(p, 1.1, 3, 2)
        band = .5 + .5 * math.sin(p[1] * 4.2 + 2.5 * fbm(p, .3, 2, 8))
        c = mix("#5c3b2a", "#a87c55", min(1, max(0, .35 + .4 * band + .5 * n)))
        m.c[i] = np.append(mix(c, "#7d4a3a", max(0, fbm(p, .5, 2, 20)) * .8), 1.0)

    n_mound = len(m.v)
    # Root arch around the mouth, asymmetric, with side roots gripping the mound.
    root_limb(m, [v3(3.9, -.4, 3.2), v3(3.0, 1.1, 2.35), v3(2.65, 2.9, 1.5), v3(2.75, 3.75, -.1), v3(2.8, 3.1, -1.7), v3(3.1, 1.3, -2.45), v3(4.2, -.4, -3.4)],
              [.62, .50, .44, .50, .46, .52, .72], 3, 34, 90)
    root_limb(m, [v3(2.75, 3.6, -.2), v3(1.4, 4.5, .3), v3(-.4, 5.0, 1.3), v3(-2.2, 3.9, 2.8), v3(-3.2, 1.2, 4.0), v3(-3.6, -.3, 4.6)], [.40, .40, .36, .32, .28, .22], 7, 24, 60)
    root_limb(m, [v3(2.7, 3.2, -1.5), v3(1.3, 3.9, -2.2), v3(-.8, 3.6, -3.2), v3(-2.4, 1.6, -4.1), v3(-2.9, -.3, -4.6)], [.32, .30, .26, .22, .16], 11, 20, 50)
    root_limb(m, [v3(3.0, 1.6, 2.3), v3(3.7, 1.25, 3.0), v3(4.1, .35, 3.9), v3(5.0, .10, 4.4), v3(5.9, -.15, 4.3)], [.24, .22, .20, .15, .08], 15, 16, 36)
    for i in range(9):
        z = -1.5 + i * .37
        y0 = 3.45 - .11 * abs(i - 4) ** 1.2
        L = g.uniform(.35, 1.1)
        m.tube([v3(2.85, y0, z), v3(2.95 + g.uniform(-.1, .2), y0 - L * .6, z + g.uniform(-.12, .12)), v3(2.9, y0 - L, z + g.uniform(-.2, .2))], [.05, .03, .012], "bark", "#a06a4a", BARK2, 6, 8, rough=.2)

    # Fungus garden: pale spongy comb the ants have grown, set with glowing brackets.
    comb = Mesh(21)
    for i in range(26):
        y = g.uniform(-.1, 2.0)
        z = g.uniform(-1.25, 1.25) * math.sqrt(max(.1, 1 - ((y - .8) / 1.7) ** 2))
        comb.blob((-1.15 + .5 * abs(z) + g.uniform(-.1, .2), y, z), (g.uniform(.3, .5), g.uniform(.25, .42), g.uniform(.3, .5)), "silk", seg=12, rings=8, rough=.2)
    comb = remeshed(comb, .062, 1, "comb")
    comb.shift(lambda p: p + unit(p - v3(-2.5, .8, 0)) * (.13 * fbm(p, 2.2, 3, 3)))
    # Galleries the gardeners keep open: round holes pressed deep into the comb.
    face = [p for p in comb.v if p[0] > -1.05 + .5 * abs(p[2])]
    pits = [(face[g.integers(len(face))].copy(), g.uniform(.07, .19)) for _ in range(75)]
    P, Q = np.array([p for p, _ in pits]), np.array([q for _, q in pits])
    for i, p in enumerate(comb.v):
        d = np.linalg.norm(P - p, axis=1) / Q
        k = min(1, d.min())
        press = (1 - k * k) ** .6
        lip = math.exp(-((d.min() - 1.08) / .16) ** 2)
        comb.v[i] = p + unit(p - v3(-2.5, .8, 0)) * (.035 * lip - 1.35 * Q[d.argmin()] * press)
        n = fbm(p, 6.5, 2, 9)
        c = mix("#8b7a4a", "#cdb483", min(1, max(0, .5 + 1.2 * n)))
        c = mix(c, "#f3ead2", min(1, .75 * lip + max(0, fbm(p, 2.1, 2, 30)) * 1.3))  # white threads thicken on the ridges
        comb.c[i] = np.append(mix(c, "#2e2114", min(.92, press * 1.1)), 1.0)
    front = [p for p in comb.v if p[0] > -1.1 + .5 * abs(p[2])]
    # Keep the brackets and mycelium attached as the comb wraps the side wall.
    garden = len(m.v)
    m.add(comb)
    for i in range(420):  # chewed leaf, some still green
        p = front[g.integers(len(front))]
        s = g.uniform(.018, .05)
        m.blob(p + v3(.01, 0, 0), (s, s * g.uniform(.4, .9), s * g.uniform(.6, 1.2)), "comb", mix("#5f6b2c", "#b9a468", g.random()) if g.random() < .7 else rgb("#efe6cc"), None, 5, 3, .5)
    for i in range(90):  # mycelium strung across the hollows
        p = front[g.integers(len(front))]
        q = p + v3(g.uniform(-.02, .06), g.uniform(-.30, .12), g.uniform(-.26, .26))
        m.tube([p, (p + q) / 2 + v3(g.uniform(.02, .07), -.02, 0), q], [.010, .005, .009], "cap", "#fbf6e6", None, 3, 6, caps=False)
    for i in range(30):
        p = front[g.integers(len(front))]
        fungus(m, p + v3(.03, 0, 0), .09 + .26 * g.random() ** 2, rot("z", -16), g.random() < .66, i)
    for v in m.v[garden:]:
        x, y, z = v
        v[0] = .60 * z - .64 + .61 * (x + 1.0)
        v[2] = .77 - .56 * (x + 1.0) + .34 * z + .13 * math.sin(y * 2.5)
    for x, z, h, warm in ((1.5, 1.05, .75, 0), (1.9, 1.28, .48, 0), (1.35, -1.12, .62, 1), (1.85, -1.3, .40, 1), (.9, -1.0, .9, 0)):
        # Curl the rim, veil flecks and gills together, keeping the foot planted.
        start = len(m.v)
        glow_mushroom(m, x, z, h, warm)
        phase = x * 5 + z * 3
        for v in m.v[start:]:
            dx, dz = v[0] - x, v[2] - z
            a = math.atan2(dz, dx)
            rim = min(1, math.hypot(dx, dz) / (.44 * h)) ** 2
            t = max(0., v[1]/h)
            v[1] += rim * h * (.096 * math.sin(a + phase) + .034 * math.cos(4 * a + phase))
            v[1] -= h * max(0, t-.93) * (.26 + .15*math.cos(phase))
            v[0] += dx * .63 * max(0.,1-2*t)**2
            v[2] += dz * .63 * max(0.,1-2*t)**2 + h*.12*math.sin(t*3+phase)*t
            v[0] += h * .085 * math.sin(phase) * (v[1] / h) ** 2
            v[2] += dz * rim * .09 * math.sin(3 * a + phase)

    # Earth pellets the diggers stacked, and stones wedged into the mound.
    surf = [p for p in m.v[:n_mound] if p[1] > .1 and p[0] < 3.2 and not (p[0] > -2 and abs(p[2]) < 1.7 and p[1] < 3.0)]
    for i in range(420):
        p = surf[g.integers(len(surf))]
        s = .04 + .13 * g.random() ** 2.2
        m.blob(p, (s, s * .85, s), "soil", mix("#6b442c", "#b88a5c", g.random()), None, 6, 4, .25)
    for i in range(16):
        p = surf[g.integers(len(surf))]
        s = g.uniform(.22, .5)
        # Keep boulders out of the cutaway and off the arch soffit.
        if abs(p[2]) < 1.8 and p[1] < 3.9:
            p = v3(p[0], p[1] * .55, math.copysign(2.1, p[2]))
        m.blob(p * v3(.97, .9, .97), (s, s * .7, s * .85), "stone", "#a09488", "#776c64", 16, 10, .3, facet=.45)
    # A second, divided root crosses the crown and forks around the entrance.
    root_limb(m, [v3(1.2, 4.45, .1), v3(2.64, 4.04, .62), v3(3.1, 3.42, 1.15),
                  v3(3.46, 2.7, 1.88), v3(3.3, 1.15, 2.7), v3(3.6, -.1, 2.95)],
              [.24, .22, .19, .15, .13, .08], 22, 19, 55)
    root_limb(m, [v3(3.13, 3.45, 1.22), v3(3.26, 3.1, 1.95), v3(2.85, 2.5, 2.47),
                  v3(2.73, 1.57, 3.01)], [.16, .11, .10, .04], 23, 14, 39)
    # Rootlets breaking the surface, and cut leaf stacked by the door for the fungus.
    for i in range(20):
        p = surf[g.integers(len(surf))]
        o = unit(v3(p[0], .4, p[2]))
        e = unit(np.cross(o, g.normal(size=3)))
        m.tube([p - o * .06, p + o * .07 + e * .2, p + o * .02 + e * .5, p - o * .05 + e * .72], [.05, .04, .03, .015], "bark", BARK, BARK2, 7, 10, rough=.25)
    for i in range(13):
        c = v3(3.35 + .30 * math.sin(i * 2.3), .05 + .035 * i, -2.55 + .26 * math.cos(i * 1.7))
        a0, R = i * 1.3, g.uniform(.34, .52)
        ca, cb = ("#5f9638", "#a4c850") if i % 4 else ("#8aa83a", "#d6d260")

        def cut(u, v):  # round bites taken out of the rim
            a = u * TAU
            rr = R * v * (1 - .16 * abs(math.sin(a * 2.5 + i)) ** 6)
            q = v3(math.cos(a + a0) * rr, .06 * math.sin(a * 3 + i) * v + .05 * v * v, math.sin(a + a0) * rr)
            return c + q
        m.sheet(cut, 26, 4, "plant", lambda u, v: np.append(mix(cb, ca, v), .6), lambda u, v: (.5 + .25 * (1 + v * math.cos(u * TAU)) * .5 + .12, .5 + v * .45 * math.sin(u * TAU)))
    # Bent plank walk and lashed rails.
    for i in range(8):
        first_board, first_face = len(m.v), len(m.f)
        x = 2.1 + i * .40
        m.plank((x + g.uniform(-.05, .05), .06 + g.uniform(0, .03), -1.15 + g.uniform(-.15, .1)), (x + g.uniform(-.07, .07), .06 + g.uniform(0, .03), 1.15 + g.uniform(-.1, .15)), .36, .09, "bench_wood", "#a87a4c", "#6b4a30", UP, .05, segs=32, uv=.43)
        for face in range(first_face, len(m.f)):
            for j, index in enumerate(m.f[face]):
                u, v = m.uv[face][j]
                point = m.v[index]
                knot = math.exp(-((point[2] - .63*math.sin(2.2*i))/.21)**2)
                m.uv[face][j] = (u + .23 * (point[0]-x) * knot + .009*math.sin(point[2]*5+i), v * 2.4)
        # Bend grain around old knots along the grain of each board.
        for k in range(first_board, len(m.v)):
            v = m.v[k]
            dx, dz = v[0]-x-.046*math.cos(i*3), v[2]-.63*math.sin(2.2*i)
            radius = math.hypot(dx/.071, dz/.135)
            ring = math.exp(-radius*radius*.48)
            v[1] -= .017 * ring
            m.c[k][:3] *= 1 - ring * (.44 + .32*math.cos(13*radius))
        for side in (-1, 1):
            m.blob((x + .036*math.cos(i+side), .110, side * .91), (.05, .027, .05), "wood", "#603921", "#3b2015", 10, 6, .07, seed=i)
    for sd in (-1, 1):
        tops = []
        for i in range(3):
            x = 2.5 + i * 1.15
            tops.append(post(m, (x, -.1, sd * 1.5), (x + g.uniform(-.1, .1), .95 + g.uniform(-.08, .14), sd * (1.55 + g.uniform(0, .1))), .065, wraps=(.82,), ply=True)[9])
        for a, b in zip(tops, tops[1:]):
            m.twig(a + v3(-.12, 0, sd * .08), b + v3(.12, .02, sd * .08), .042, BARK, 9, 9, .05, 0, col2=BARK2)
    for x, y, z, s in ((1.55, 4.15, 1.0, .34), (.9, 2.6, 3.6, .30), (.6, 3.3, -3.1, .28)):
        window(m, v3(x, y, z), v3(x + .9, .15, z), s)
    m.tube([v3(2.9, 3.45, .75), v3(3.1, 3.05, .75)], .014, "thread", YELLOW, sides=5)
    lantern(m, (3.12, 2.5, .75), 1.15)
    m.bake_ao(.85, 1.6, 20)
    return m


def loose_flax(m, hub):
    """One unfinished tie. Three plies spring out of the upper eye,
    loop back over the hub, then splay where the thread was cut."""
    face = rot("y", 55) @ rot("x", 90)
    eye = hub + face @ v3(.051, .043, -.051)
    # Keep the return side of the loop clear of the wheel's raised rim.
    path = curve([eye, eye + v3(.094, .065, .053), v3(-.138, 1.237, .092),
                  v3(.011, 1.266, .082), v3(.076, 1.177, .059),
                  v3(-.012, 1.111, .049), v3(-.053, 1.184, .022),
                  v3(.067, 1.252, -.039), v3(.221, 1.198, -.049),
                  v3(.282, 1.045, -.043), v3(.247, .957, -.009)], 360)
    cords = [[], [], []]
    normal = UP
    length = 0
    for i, p in enumerate(path):
        tangent = unit(path[min(i + 1, len(path)-1)] - path[max(0, i-1)])
        normal = unit(normal - tangent * tangent.dot(normal))
        across = np.cross(tangent, normal)
        if i:
            length += np.linalg.norm(p - path[i-1])
        split = max(0., (i-310)/49)**2
        for k, strand in enumerate(cords):
            phase = TAU * (length / .112 + k/3 - split*.47)
            strand.append(p + (.0085 + split*.021) * (normal*math.cos(phase) + across*math.sin(phase)))
    for k, strand in enumerate(cords):
        m.tube(strand, [.0086]*10 + [.002], "thread", ("#efbf63", "#d59b42", "#ffd487")[k],
               YELLOW, 7, len(strand), caps=False)
        for j in range(4):
            d = unit(strand[-1] - strand[-7] + m.rng.normal(size=3)*.014)
            m.tube([strand[-5], strand[-1], strand[-1]+d*.026, strand[-1]+d*.052+UP*.009],
                   [.0027,.0014,.0005], "thread", "#ffdd99", None, 5, 9, caps=False)


def workshop():
    """Shelter over the bench, open to the south-east where the build camera stands. Origin is the bench centre."""
    m = Mesh(8)
    g = m.rng
    top = .68
    for z in (-.70, -.24, .23, .69):
        m.plank((-1.62 + g.uniform(-.1, .04), top - .11, z), (1.62 + g.uniform(-.04, .12), top - .11, z), .463, .22, "bench_wood", "#ae8054", "#8a5f38", UP, .021, 96, .27)
    # Splintered ends and compression along the two outer shoulders.
    for j, v in enumerate(m.v):
        end = max(0, min(1, (abs(v[0]) - 1.38) / .22))
        split = (.5 + .5 * math.sin(54 * v[2] + v[0])) ** 3
        v[0] -= math.copysign(end * (.055 * split + .024 * math.sin(17 * v[2])), v[0])
        # The lower fibres tear away farther than the rounded working lip.
        depth = max(0, min(1, (top - v[1]) / .22))
        v[0] -= math.copysign(end * depth**2 * (.05 + .07 * split), v[0])
        v[1] -= end * (split * .027 + .013 * (1 - depth)**2)
        m.c[j][:3] *= 1 - .28 * end * split
        # Compress the sawn edge around the two knots in the front rail.
        for knot_x, knot_z in ((-.69, .858), (.76, .794), (.15, -.27)):
            d = ((v[0]-knot_x)/.134)**2 + ((v[2]-knot_z)/.074)**2
            v[1] -= .012 * math.exp(-d)
            m.c[j][:3] *= 1 - .14 * math.exp(-d)
        if v[2] > .79:
            # A worn thumb hollow, two broken corners and torn lower fibres.
            x = v[0]
            shoulder = min(1., (v[2] - .79) / .11)
            wear = sum(w * math.exp(-((x - centre) / span)**2) for centre, span, w in
                       [(-.84, .083, .046), (-.22, .24, .032), (.73, .13, .041), (1.23, .062, .055)])
            v[2] -= shoulder * (wear + .016 * math.sin(10*x + depth))
            v[1] += shoulder * (wear * (2 * depth - 1) + depth * .019 * math.sin(17*x))
            m.c[j][:3] *= 1 + shoulder * (2.9 * wear - depth * .19)
    for x in (-1.22, 1.20):
        m.tube([v3(x, .544, .87), v3(x, .544, .927), v3(x, .544, .939)],
               [.039, .042, .034], "wood", "#865029", "#53321f", 14, 6, ends="#be8547", seed=17)
    # Years of use: saw nicks, knife scores, a knot or two and dried paint rings.
    for i in range(26):
        x, z = g.uniform(-1.5, 1.5), g.choice((-.70, -.24, .23, .69)) + g.uniform(-.17, .17)
        L, a = g.uniform(.06, .24), g.normal() * .35 + math.pi / 2 * (g.random() < .7)
        d = v3(math.cos(a), 0, math.sin(a) * .7) * L / 2
        m.tube([v3(x, top - .009, z) - d, v3(x, top - .004, z), v3(x, top - .009, z) + d], [.003, .009, .003], "wood", "#ba7842", None, 7, 9, caps=False, flat=.5)
    for i in range(9):  # chips out of the front edges
        x, z = g.uniform(-1.4, 1.4), (-.47, -.01, .46, .915)[int(g.integers(4))]
        m.blob((x, top - .050, z - .028), (g.uniform(.04, .09), .017, .012), "wood", "#ad7848", "#926944", 8, 5, .4)
    for x, z, r, c in ((-1.25, .62, .10, "#3d8a94"), (-1.05, .74, .05, "#3d8a94"), (1.30, -.66, .09, "#d0503a"), (1.12, -.76, .04, "#d0503a"), (1.42, .70, .06, "#e6b23a")):
        m.blob((x, top + .001, z), (r, .006, r * .8), "paint", c, None, 16, 5, .25)
    for x in (-1.2, 1.2):
        for z in (-.62, .62):
            post(m, (x * 1.08, -.05, z * 1.12), (x, top - .2, z), .13, wraps=(.75,))
        m.twig((x * 1.05, .24, -.72), (x * 1.05, .26, .72), .065, BARK, 10, 9, .04, 0, col2=BARK2)

    # Leaning posts carry lashed beams with leaves stretched between the rafters.
    P = {"bl": v3(-2.7, 0, -2.0), "br": v3(2.5, 0, -2.25), "fl": v3(-2.9, 0, 1.75), "fr": v3(3.86, 0, 1.2)}
    T = {"bl": v3(-2.9, 2.95, -2.2), "br": v3(2.8, 3.25, -2.45), "fl": v3(-3.15, 3.55, 1.95), "fr": v3(3.91, 3.85, 1.35)}
    for k in P:
        path = post(m, P[k] - UP * .1, T[k] + (T[k] - P[k]) * .10, .15, wraps=(.86, .3), ply=True)
        for j in (3, 9):
            knot = path[j] + v3(0, 0, .17)
            m.blob(knot, (.05, .04, .045), "thread", YELLOW, YELLOW2, 12, 6, .15)
            for side in (-1, 1):
                tip = knot + v3(.06 * side, -.12 + .05 * side, .06)
                m.tube([knot, knot + v3(.09 * side, -.01, .04), tip], [.02, .016], "thread", YELLOW, YELLOW2, 7, 10)
                for f in range(-2, 3):
                    m.tube([tip, tip + v3(.012 * f, -.04, .008 * f * f)], [.006, .002], "thread", YELLOW, None, 4, 3)
    m.twig(T["fl"] - UP * .3, T["fl"] + v3(-.55, .85, .3), .08, BARK, 10, 8, .05, 1, col2=BARK2)
    m.twig(T["br"] - UP * .3, T["br"] + v3(.65, .7, -.2), .08, BARK, 10, 8, .05, 1, col2=BARK2)
    for a, b in (("bl", "br"), ("fl", "fr"), ("bl", "fl"), ("br", "fr")):
        d = unit(T[b] - T[a])
        m.twig(T[a] - d * .55, T[b] + d * .6, .11, BARK, 11, 14, .035, 2, col2=BARK2, ends="#d6ab70")

    def eave(side, t):
        return T[side + "l"] * (1 - t) + T[side + "r"] * t
    for i in range(1, 5):
        a, b = eave("b", i / 5), eave("f", i / 5)
        d = unit(b - a)
        m.twig(a - d * .35 + UP * .13, b + d * .5 + UP * .13, .055, BARK, 8, 10, .04, 1, col2=BARK2)
    cols = [("#6fa036", "#b9d65c"), ("#a8b63c", "#e4d766"), ("#5f9640", "#a6cf60"), ("#c08a34", "#f0c25a"), ("#7fae3d", "#c3d566")]
    for i in range(5):
        t0, t1 = (i - .13) / 5, (i + 1.13) / 5
        A, B, C, D = eave("f", t0), eave("f", t1), eave("b", t1), eave("b", t0)
        out = unit(A - D) * (.45 + .2 * g.random())
        up = UP * (.23 + .085 * (i % 2))
        leaf_panel(m, A + out + up, B + out + up, C - out * .5 + up, D - out * .5 + up, *cols[i], sag=.20, seed=i, veins=True)

    # Woven back wall with hanging tools.
    for i in range(7):
        rail = len(m.v)
        y = .35 + i * .27
        m.twig(P["bl"] * (1 - y / 3) + T["bl"] * y / 3 - v3(.15, 0, 0), P["br"] * (1 - y / 3.2) + T["br"] * y / 3.2 + v3(.15, g.uniform(-.06, .06), 0), .05, PEEL if i % 3 == 1 else BARK, 8, 14, .02, 1, col2=BARK2)
        for v in m.v[rail:]:
            v[1] += .065 * math.sin(v[0] * 1.4 + i * 1.72)
    for i in range(6):
        x = -2.1 + i * .82
        m.twig((x, .1, -2.12 + .02 * (i % 2)), (x + g.uniform(-.1, .1), 2.25, -2.22 + .08 * (i % 2)), .042, BARK, 8, 10, .04, 1, col2=BARK2)
    tools(m, -2.06)

    # Shelf, spools, buttons, thimble bin, stacked sticks, shavings.
    shelf_start = len(m.v)
    m.plank((-2.5, 1.12, -1.72), (-.6, 1.08, -1.78), .52, .08, "wood", "#a87a4c", "#6b4a30")
    for x in (-2.3, -.85):
        m.twig((x, .75, -2.0), (x, 1.08, -1.55), .035, BARK, 7, 6, .03, 0)
    spool(m, (-2.2, 1.15, -1.72), .34, "#bd803c")
    spool(m, (-1.78, 1.15, -1.76), .30, "#3d7f8c")
    button(m, (-1.34, 1.145, -1.74), .205, rot("x", 0), "#e2d2ac")
        # Paint in upturned acorn caps, a leaf-wrapped bundle and a crate of parts under the bench.
    for x, z, c in ((-.98, -1.56, "#3d8a94"), (-.72, -1.66, "#d0503a")):
        acorn_cap_at(m, v3(x, 1.13, z), .13)  # husks of small seeds
        m.blob((x, 1.20, z), (.10, .03, .10), "paint", c, None, 14, 6, .05)
    for j in range(shelf_start,len(m.v)):
        m.v[j][0] -= .34
        m.v[j][1] += .22
        m.c[j][:3] *= .82
    for i in range(4):
        m.plank((-.62, .10 + .13 * (i % 2), -.45 + .75 * (i // 2)), (.55, .10 + .13 * (i % 2), -.42 + .75 * (i // 2)), .12, .04, "wood", "#a87a4c", "#6b4a30", v3(0, 0, 1))
    for i in range(3):
        button(m, (-.12 + .10 * i, .14 + .11 * i, -.03 + .06 * i), .46, rot("z", 5 * i - 4), ("#e6d6b4", "#4f86a8", "#e0a42c")[i])
    for i in range(5):  # washers strung along the front beam
        radius = (.071, .096, .061, .079, .101)[i]
        c = v3(-1.5 + .19 * i, 2.98 + .035 * i, 1.78)
        if i == 2:
            m.tube([c, c - UP * .43], .011, "thread", YELLOW, None, 7, 6)
            m.twig(c - UP * .39, c - UP * .59, .031, PEEL, 9, 8, .01, 0)
            m.tube([c - UP * .56, c - UP * .83], [.027, .003], "metal", "#cfc6b4", None, 9, 6)
            continue
        m.tube([c + v3(math.cos(k / 14 * TAU) * radius, math.sin(k / 14 * TAU) * radius - .30 - .14 * (i % 2), .01 * i) for k in range(15)], .022, "metal", "#cfc6b4", "#9a9080", 6, 26, flat=.6, caps=False)
        m.tube([c + UP * .1, c - UP * (.22 + .14 * (i % 2))], .009, "thread", YELLOW, None, 5, 3)
    spool(m, (-2.63, 0, .55), .72, YELLOW)
    button(m, (2.95, .50, -.42), .52, rot("y", 24) @ rot("x", 70), "#3f7f9c")
    button(m, (3.72, .44, -1.45), .46, rot("y", 62) @ rot("x", 66), "#e6d6b4")
    button(m, (-1.79, .012, -1.29), .45, rot("x", 0), "#c9473a")
    steel_start = len(m.v)
    thimble(m, (2.62, 0, -1.28), .84)
    # Tarnish the crown where the metal has been handled.
    for j in range(steel_start, len(m.v)):
        m.c[j][:3] *= 1 - .31 * max(0., min(1., (m.v[j][1]-1.25)/.4))
    for i in range(5):
        m.twig((-2.75 + .13 * (i % 3), .12 + .16 * (i // 3), -1.6), (-2.6 + .13 * (i % 3), .12 + .16 * (i // 3), .1 - .1 * i), .075, PEEL if i % 2 else BARK, 9, 9, .03, 1, col2=BARK2)
    for p, size in ((v3(-1.75, 2.35, -.4), 1.2), (v3(1.65, 2.62, -.9), 1.0)):
        lantern(m, p, size)
        foot = p - UP * .25 * size
        m.lathe([(r * size, y * size) for r, y in
                 [(0, -.079), (.055, -.064), (.139, -.022), (.15, .018), (.126, .031), (0, .035)]],
                "wood", "#8f4823", 32, foot)
        m.wrap(foot, UP, .144 * size, 2, .009 * size)
    # A half-bound axle and its loose matching wheel.
    axle = v3(-.42, top + .36, .03)
    button(m, axle, .36, rot("y", 55) @ rot("x", 90), "#ba4430")
    end = axle + v3(.85, -.312, .595)
    axis = unit(end - axle)
    # Bevel the cut, with the pale sapwood revealed just inside the bark.
    m.tube([axle, axle + axis*.25, axle + axis*.65 + UP*.009, end-axis*.045,
            end-axis*.014, end], [.057,.053,.051,.05,.049,.042],
           "axle_bark", PEEL, PEEL2, 24, 38, rough=.065, ends="#ffdf99")
    m.tube([end-axis*.006, end+axis*.006, end+axis*.012], [.044,.042,.035],
           "wood", "#d3a56a", "#ffe9b6", 28, 6, ends="#ffeac3")
    knot = axle * .84 + end * .16
    m.wrap(knot, axis, .057, 5, .017, ply=True)
    side = unit(np.cross(UP, axis))
    m.tube([knot + UP*.066, knot + side*.063 + UP*.037,
            knot + side*.078 - UP*.034, knot + side*.055 - UP*.095 + axis*.058,
            knot + side*.06 - UP*.159 + axis*.091],
           [.015, .014, .013, .012, .008], "thread", YELLOW, YELLOW2, 10, 26)
    button(m, (.92, top + .046, -.22), .36, rot("x", 0), "#ba4430")
    spool(m, (-1.29, top, .24), .39, "#39938b")
    # Offcuts lashed to the rear uprights keep small parts on the shelf.
    # Build separately so the plank grain does not reseed the shavings.
    back = Mesh(59)
    loose_flax(back, axle)
    for j in range(6):
        y = 1.06 + .257 * j
        back.plank((-2.94 + .032 * math.sin(j), y, -2.32),
                   (-.30 + .065 * math.cos(4*j), y + .032, -2.38),
                   .281, .075, "wood", "#976343", "#543420", v3(0, 0, 1), .012, 15)
        for x in (-2.65, -.52):
            back.blob((x, y + .02, -2.301 if x < -1 else -2.327),
                      (.028, .027, .029), "wood", "#543420", None, 9, 5, .13)
    # A scattering of pale hand-planed slivers catches the light at the
    # wheel. Keep them clear of both the upright button and its loose mate.
    for i in range(19):
        x = back.rng.uniform(-1.06, -.49)
        z = back.rng.uniform(.20, .42)
        length = back.rng.uniform(.014, .074)
        turn = back.rng.uniform(-1.1, 1.35)
        along = v3(math.cos(turn), 0, math.sin(turn)) * length
        start = v3(x, top-.002, z)
        back.tube([start, start + along*.65 + UP*back.rng.uniform(.004,.024),
                   start + along + UP*.006], [.002,back.rng.uniform(.004,.01),.001],
                  "wood", ("#eeb677","#b16a36","#fddfaa")[i%3], "#b67e44", 6, 9, flat=.58)
    m.add(back)
    shavings_start = len(m.v)
    for i in range(33):
        shaving(m, g)
    # Short broken flakes collect in little drifts against the front leg.
    for x, z in [(1.07, 1.38), (1.51, 1.07), (.78, 1.26)]:
        for _ in range(32):
            p = v3(x + g.normal() * .115, .006, z + g.normal() * .095)
            m.blob(p, (g.uniform(.009, .033), .009, .012), "wood", "#e3b778", None, 7, 4, .21)
    # Thin curls transmit light through their overlapping layers.
    fresh = [c[:3].copy() for c in m.c[shavings_start:]]
    m.bake_ao(.71, 1.1, 24)
    for c, lit in zip(m.c[shavings_start:], fresh):
        c[:3] = .15 * c[:3] + .85 * lit
    return m


def shaving(m, g):
    """A thin curl of planed wood, dropped at the working end of the bench."""
    a, r = g.uniform(0, TAU), abs(g.normal()) * .55
    c = v3(1.35 + r * math.cos(a) * 1.2, .001, 1.15 + r * math.sin(a) * .7)
    w, s, y0, turns = g.uniform(.012, .039), g.uniform(.033, .068), g.uniform(0, TAU), g.uniform(2.1, 9.5)
    d, e = v3(math.cos(y0), 0, math.sin(y0)), v3(-math.sin(y0), 0, math.cos(y0))

    lean = g.uniform(.12, 1.42)
    lift = UP * math.cos(lean) + e * math.sin(lean)
    across = e * math.cos(lean) + UP * math.sin(lean)
    c += UP * (w * 1.18 * math.sin(lean))

    def pt(u, v):
        k = s * (1.0 - .56 * v)
        return c + d * (k * math.sin(v * turns)) + lift * (s - k * math.cos(v * turns)) + across * ((u - .5) * w * (2.35 - 1.95 * v**3) + v * .07) + UP * .008 * (2 * u - 1)**2
    m.sheet(pt, 11, 32, "plant", lambda u, v: np.append(mix("#bf8141", "#f6dcaa", .34 * v + .44 * math.sin(math.pi * u) + .21 * math.sin(u * 24 + v * 3)**2), .63), lambda u, v: (.985, .02))


def tools(m, z):
    """Hand tools hung on the back wall."""
    m.twig((-.43, 1.0, z + .12), (-.15, 1.95, z + .1), .04, PEEL, 8, 8, .02, 0, col2=PEEL2)
    m.blob((-.13, 1.98, z + .12), (.22, .13, .13), "stone", "#8c8f98", "#6a6c74", 16, 10, .15, facet=.3)
    m.wrap((-.14, 1.92, z + .11), (0, 1, 0), .06, 5, .018)
    m.tube([v3(.15, .75, z + .12), v3(.28, 1.5, z + .1), v3(.40, 2.15, z + .1)], [.008, .028, .024], "metal", "#e8e4da", "#d0ccc4", 10, 10)
    m.tube([v3(.40, 2.12, z + .1), v3(.35, 2.22, z + .1), v3(.40, 2.34, z + .1), v3(.45, 2.22, z + .1), v3(.40, 2.12, z + .1)], .014, "metal", "#e8e4da", None, 8, 14)
    m.tube([v3(.40, 2.26, z + .12), v3(.62, 1.7, z + .16), v3(.55, 1.2, z + .14), v3(.75, .9, z + .16)], .016, "thread", "#c9473a", None, 5, 16)
    m.twig((.82, 1.35, z + .1), (.98, 1.72, z + .1), .045, PEEL, 8, 6, .02, 0, col2=PEEL2)
    for i in range(9):
        t0, t1 = i / 9, (i + 1) / 9
        a, b = v3(.98 + .72 * t0, 1.78 + .10 * math.sin(t0 * 3), z + .1), v3(.98 + .72 * t1, 1.78 + .10 * math.sin(t1 * 3), z + .1)
        m.plank(a, b, .15 * (1 - .4 * t0), .03, "metal", "#b8b2a4", "#8d8578", v3(0, 0, 1), 0, 3)
        c = (a + b) / 2
        m.tube([c - UP * .06 * (1 - .4 * t0), c - UP * .15], [.035, .002], "metal", "#d8d2c4", None, 5, 3)
    for i in range(6):
        r = .20 + .012 * (i % 3)
        c = v3(1.95, 1.72 - .01 * i, z + .10 + .022 * i)
        m.tube([c + v3(math.cos(k / 12 * TAU) * r, math.sin(k / 12 * TAU) * r * 1.15, 0) for k in range(13)], .024, "thread", YELLOW, YELLOW2, 6, 26, caps=False)

    # Cross two strands in front of each handle, looping behind the top rails.
    ties = Mesh(17)
    for x, y in ((-.19, 1.80), (.39, 1.97), (.96, 1.66)):
        for slant in (-1, 1):
            path = []
            for t in np.linspace(0, TAU, 45):
                path.append(v3(x + .104 * math.cos(t), y + .090 * slant * math.cos(t),
                               z - .03 + (.225 + .024 * slant) * math.sin(t)))
            ties.tube(path, .019, "thread", YELLOW, YELLOW2, 8, 48, caps=False)
    m.add(ties, (0, 0, 0))


def hut(seed, r, h, tall):
    """Round twig house under an oversized acorn cap, door toward +z."""
    m = Mesh(seed)
    g = m.rng
    n = int(TAU * r / .23)
    for i in range(n):
        a = i / n * TAU
        if abs(math.atan2(math.sin(a - math.pi / 2), math.cos(a - math.pi / 2))) < .32 / r:
            continue
        d = v3(math.cos(a), 0, math.sin(a))
        peel = i % 4 == 0
        m.twig(d * r - UP * .1, d * r * .86 * (1 + .10 * math.sin(a * 2 + seed)) + UP * (h + .12 * math.sin(a * 5)), .115, PEEL if peel else BARK, 9, 9, .03, int(i % 3 == 0), col2=PEEL2 if peel else BARK2)
    for y in (h * .28, h * .74):
        rr = r * (1.0 - .14 * y / h) + .13
        ring = []
        for k in range(26):
            a = k / 28 * TAU + math.pi / 2 + .30
            ring.append(v3(math.cos(a) * rr * (1 + .05 * math.sin(a * 2 + seed)), y + .03 * math.sin(k), math.sin(a) * rr))
        for j in range(3):
            m.tube([p + UP * j * .062 for p in ring], .036, "thread", YELLOW, YELLOW2, 7, 60)
    cap = Mesh(seed + 2)
    acorn_cap(cap, 0, r * 2.15, "#a27c52")
    m.add(cap, (0, h - r * .12, 0), basis=rot("z", 6) @ rot("x", -5))
    zf, dh = r, h * .70
    m.tube([v3(-.42, -.05, zf), v3(-.45, dh * .62, zf - .02), v3(-.26, dh * .95, zf - .04), v3(0, dh * 1.05, zf - .05), v3(.26, dh * .95, zf - .04), v3(.45, dh * .62, zf - .02), v3(.42, -.05, zf)], .085, "bark", PEEL, BARK2, 10, 26, rough=.25)
    for i in range(4):  # door ajar
        x, ht = (-.36 + i * .24) * .8 - .08, dh * (.72 + .24 * math.sin((i + .5) / 4 * math.pi))
        m.plank(v3(x, .03, zf - .10 + i * .06), v3(x, ht, zf - .12 + i * .06), .23, .07, "wood", "#b5793f", "#7a4a28", v3(0, 0, 1), .03)
    m.blob((.22, dh * .45, zf + .08), (.045, .045, .045), "metal", "#d8b25a")
    m.fan([v3(math.cos(-k / 20 * TAU) * .35, dh * .5 + math.sin(-k / 20 * TAU) * dh * .45, zf - .32) for k in range(20)], v3(0, dh * .5, zf - .32), rgb("#ffac48"), "glow")
    for sd in (-1, 1):
        a = math.pi / 2 + sd * 1.0
        d = v3(math.cos(a), 0, math.sin(a))
        window(m, d * (r * 1.06) + UP * h * .52, d, .24)
    hook = m.tube([v3(.62, dh * .9, zf - .1), v3(.8, dh * 1.12, zf + .25), v3(.72, dh * 1.10, zf + .5)], [.05, .04, .03], "bark", BARK, BARK2, 8, 10, rough=.2)
    lantern(m, hook[-1] - UP * .5, .95)
    if tall:
        m.twig((-.2, h + r * .5, 0), (-.35, h + r * 1.25, .1), .13, BARK, 10, 8, .04, 0, col2=BARK2)
    for i in range(5):
        a = g.uniform(0, TAU)
        m.blob((math.cos(a) * (r + .25), .08, math.sin(a) * (r + .25)), (g.uniform(.14, .32),) * 3, "stone", "#9a8f86", None, 14, 9, .25, facet=.3)
    m.bake_ao(.8, 1.2, 18)
    return m


def fence(seed, L):
    m = Mesh(seed)
    g = m.rng
    tops = []
    for i in range(4):
        x = (i / 3 - .5) * L
        tops.append(post(m, (x, -.15, 0), (x + g.uniform(-.09, .09), .95 + g.uniform(-.1, .2), g.uniform(-.07, .07)), .075, wraps=(.42, .82)))
    for lvl in (5, 9):
        m.twig(tops[0][lvl] + v3(-.2, 0, .1), tops[-1][lvl] + v3(.2, g.uniform(-.08, .08), .1), .05, PEEL if lvl == 9 else BARK, 9, 14, .03, 2, col2=PEEL2 if lvl == 9 else BARK2)
    m.bake_ao(.6, .5, 12)
    return m


def lamp_post(seed):
    m = Mesh(seed)
    # One crooked stick, bent over at the top like a shepherd's crook.
    h = m.tube([v3(0, -.15, 0), v3(.05, .5, .03), v3(-.01, 1.1, -.02), v3(.05, 1.7, 0), v3(.22, 2.12, .02), v3(.52, 2.2, .04), v3(.68, 2.02, .05)],
               [.088, .078, .072, .064, .052, .040, .028], "bark", BARK, BARK2, 14, 30, rough=.24)
    m.wrap(h[13], h[14] - h[12], .076, 5, .016, ply=True)
    m.tube([h[8], h[8] + v3(-.05, .05, .06), h[8] + v3(-.08, .13, .09)], [.045, .032, .022], "bark", BARK, BARK2, 9, 6, rough=.25)
    lantern(m, h[-1] - UP * .48, 1.0)
    m.blob((.12, .02, .1), (.22, .14, .2), "stone", "#9a8f86", None, 14, 9, .25, facet=.3)
    m.bake_ao(.6, .6, 12)
    return m


def bunting(seed, L, sag, pods=None):
    """Thread along x hung with petal and leaf flags; ends at y 0."""
    m = Mesh(seed)
    thread_line(m, (-L / 2, 0, 0), (L / 2, 0, 0), sag, .02)
    cols = ["#8f7038", "#7e3d30", "#b3a582", "#46696a", "#8e6066", "#66793f"]
    n = int(L / .62)
    for i in range(n):
        t = (i + .5 + .08*math.sin(i*2.2)) / n
        o = v3((t - .5) * L, -sag * 4 * t * (1 - t), 0)
        if pods and i in pods:
            scale = pods[i]
            m.wrap(o, v3(1, 0, 0), .045, 5, .018, ply=True)
            lantern(m, o - UP * .5 * scale, scale)
            continue
        if pods and i == 16:
            continue  # leave space for the central acorn cap
        c, w, h, tw = cols[i % 6], .21, m.rng.uniform(.42, .52), m.rng.uniform(-.25, .25)
        m.wrap(o, v3(1, 0, 0), .029, 3, .012, ply=bool(pods))
        m.tube([o, o + v3(.022, -.03, .017), o + v3(.035, -.08, .02)], [.009, .004], "thread", YELLOW)
        def flag(u,v):
            edge = 2*u-1
            width = (1-.76*v**1.4) if i%3==1 else (1-v**1.9)**.8
            cut = .23*math.sin(math.pi*u)*v**4 if i%3==1 else 0
            x = edge*w*width + .046*math.sin(i*3)*v*v
            return o + v3(x, -.009-h*(v-cut)*(.92+.18*math.cos(i*1.8)),
                          v*(.13*math.sin(v*3+u*2+i)+tw*edge*.7+.085*edge**4))
        m.sheet(flag, 17, 21, "plant",
                lambda u,v: np.append(mix(c,"#ffda85",.15*v + .35*(v<.10 or u<.07 or u>.93)),.55),
                lambda u,v: (.5+(.1+u*.8)*.5,v*.9+.05))
        for u in (.15,.35,.55,.75):
            m.tube([flag(u,.085), flag(u+.04,.075)+v3(0,0,.006), flag(u+.09,.085)],
                   .006, "thread", "#edd280", None, 5, 6)
    return m


def rack():
    """Leaf-drying frame."""
    m = Mesh(3)
    for x in (-1.3, 1.3):
        post(m, (x, -.1, -.5), (x * .97, 2.2, .08), .085, wraps=(.86,))
        post(m, (x, -.1, .55), (x * .97, 2.2, -.05), .075)
    m.twig((-1.75, 2.02, 0), (1.75, 2.08, 0), .075, PEEL, 10, 12, .03, 1, col2=PEEL2)
    for i, (c, d) in enumerate((("#8fae3c", "#d0d866"), ("#c98a34", "#efc766"), ("#6f9a38", "#b4cf5c"))):
        x = -.85 + i * .85
        leaf_panel(m, v3(x - .36, 1.98, .06), v3(x + .36, 2.0, .06), v3(x + .30, .72, .12), v3(x - .30, .70, .12), c, d, -.10, i)
        m.wrap((x, 2.03, 0), (1, 0, 0), .09, 3, .018)
    m.bake_ao(.6, .7, 14)
    return m


def goods():
    """Salvage pile: a crate of snapped matches, twig reels, a bottle cap for a table, a button."""
    m = Mesh(6)
    w, d, h = 1.5, .95, .5
    z, x = v3(0, 0, 1), v3(1, 0, 0)
    for a, b, up in (((-w / 2, h / 2, -d / 2), (w / 2, h / 2, -d / 2), z), ((-w / 2, h / 2, d / 2), (w / 2, h / 2, d / 2), z), ((-w / 2, h / 2, -d / 2), (-w / 2, h / 2, d / 2), x), ((w / 2, h / 2, -d / 2), (w / 2, h / 2, d / 2), x)):
        m.plank(a, b, h, .06, "wood", "#c8a878", "#a07c50", up, .02)
    m.plank((-w / 2, .05, 0), (w / 2, .05, 0), d, .05, "wood", "#8a6a48")
    for i in range(5):
        a = v3(-.60 + m.rng.uniform(-.05, .1), .20 + .20 * (i // 3), -.28 + .27 * (i % 3) + m.rng.uniform(-.03, .03))
        b = a + v3(m.rng.uniform(1.5, 2.1), m.rng.uniform(.15, .5), m.rng.uniform(-.1, .1))
        m.plank(a, b, .2, .2, "wood", "#e2c48e", "#c09c62")
        m.blob(b, (.20, .15, .15), "paint", "#c2402e", "#8f2a20", 14, 9, .12)
    spool(m, (1.35, 0, -.2), .62, "#3d7f8c")
    spool(m, (1.55, .30, .75), .55, YELLOW, rot("z", 90) @ rot("x", 12))
    cap = Mesh(2)
    R = 1.48
    cap.lathe([(R * 1.02, 0), (R * 1.045, .02), (R * 1.04, .06), (R * 1.01, .14), (R * .99, .38), (R * .97, .52), (R * .93, .58), (R * .4, .60), (.001, .60)], "paint", "#c9473a", 105, wave=lambda a, y: .05 * math.cos(a * 21) * max(0, 1 - y / .42))
    m.add(cap, (-2.45, 0, .75), basis=rot("z", 3))
    acorn_cap_at(m, v3(-2.2, .62, .55), .20)
    spool(m, (-2.85, .60, .95), .22, "#c9473a")
    button(m, (-1.2, .55, -.55), .52, rot("x", 74), "#e6d6b4")
    m.bake_ao(.75, .9, 16)
    return m


def seat():
    m = Mesh(2)
    m.plank((-.8, .42, 0), (.85, .45, 0), .42, .10, "wood", "#b8834e", "#7d5432", UP, .05)
    for x in (-.55, .6):
        m.blob((x, .17, 0), (.24, .20, .22), "stone", "#9a8f86", None, 16, 10, .25, facet=.4)
    m.bake_ao(.6, .5, 12)
    return m


if __name__ == "__main__":
    export("settlement", {"nest": nest(), "workshop": workshop(), "hut_a": hut(12, 1.25, 2.0, True), "hut_b": hut(17, 1.0, 1.7, False), "fence": fence(3, 3.4),
                          "lamp": lamp_post(4), "bunting": bunting(5, 7.5, .55), "rack": rack(), "goods": goods(), "seat": seat()})
