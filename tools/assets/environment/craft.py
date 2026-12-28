"""Building blocks shared by the settlement and colony models: roots, posts, leaf panes, thread and salvage."""
from kit import *
from rocks import acorn_cap

BARK, BARK2 = "#80644a", "#483729"
PEEL, PEEL2 = "#c99a62", "#8f6238"
YELLOW, YELLOW2 = "#b98a48", "#7a5626"  # undyed flax; the strongest yellow belongs to Pip's scarf


def rot(ax, deg):
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    return {"x": np.array([[1, 0, 0], [0, c, -s], [0, s, c]]), "y": np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]), "z": np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])}[ax]


def root_limb(m, pts, radii, seed, sides=30, segs=70, col="#8b5b44", col2="#4a2d2a", twist=2.2, gnarl=.30, mat="bark"):
    """Big sculpted root: twisting cords, knuckles and pinched creases, all real geometry."""
    path = curve(pts, segs)
    rr = np.interp(np.linspace(0, 1, segs), np.linspace(0, 1, len(radii)), radii)
    side = None
    pos, uvs, cols, dist = [], [], [], 0
    a0, b0, hi = rgb(col), rgb(col2), mix(col, "#e0b08a", .55)
    for i in range(segs):
        t = unit(path[min(i + 1, segs - 1)] - path[max(i - 1, 0)])
        side = unit(np.cross(t, UP if abs(t[1]) < .9 else v3(1, 0, 0))) if side is None else unit(side - t * side.dot(t))
        up = np.cross(side, t)
        if i:
            dist += np.linalg.norm(path[i] - path[i - 1])
        r = rr[i]
        knuckle = 1 + .16 * fbm(v3(dist * .55, seed, 0), 1, 2) + .10 * max(0, fbm(v3(dist * 1.3, seed + 9, 0), 1, 1))
        ring, rc = [], []
        for k in range(sides):
            a = -k / sides * TAU
            # Three big cords of uneven width, then cracks and flakes: bold shape first, fine detail last.
            around = v3(math.cos(a), math.sin(a), dist * .30)
            w = a + twist * dist * .13 + 1.1 * fbm(around * .8, 1, 2, seed)
            cord = abs(math.sin(w * 1.5 + .4)) ** .55
            split = abs(fbm(v3(math.cos(a) * 2.4, math.sin(a) * 2.4, dist * .55), 1, 3, seed + 4))
            crack = min(1, split / .10) ** .6
            flake = fbm(v3(math.cos(a) * 3, math.sin(a) * 3, dist * 1.7), 1, 2, seed + 8)
            fine = min(1, max(0, .5 * crack + .5 + .6 * flake))
            plate = fbm(v3(math.cos(a) * 1.7, math.sin(a) * 1.7, dist * 1.1), 1, 2, seed + 21) * 5
            step = plate - math.floor(plate)
            f = r * knuckle * (1 + .045 * (min(1, step / .18) - .5)) * (1 - gnarl + gnarl * cord - .10 * (1 - crack) + .07 * flake)
            ring.append(path[i] + (side * math.cos(a) + up * math.sin(a)) * f)
            tone = min(1, max(0, .05 + .50 * cord + .45 * fine - .25 * (1 - crack)))
            c = b0 * (1 - tone) + a0 * tone
            rc.append(np.append(c + (hi - c) * max(0, cord * fine - .62) * 1.2, 1.0))
        pos.append(ring)
        cols.append(rc)
        across = max(1, round(TAU * max(rr) / 1.1))
        uvs.append([(k / sides * across, dist * across / (TAU * max(rr))) for k in range(sides + 1)])
    m.grid(pos, uvs, cols, mat, wrap=True)
    for ring, c, fl in ((pos[0], path[0], True), (pos[-1], path[-1], False)):
        m.fan(ring, c, a0 * .7, mat, .4, fl)
    return path


def post(m, a, b, r, wraps=(), col=BARK, col2=BARK2, sides=12, ply=False):
    """Barked twig post with peeled ends and thread bindings."""
    p = m.twig(a, b, r, col, sides, 12, .035, 2, col2=col2, ends="#d6ab70", rough=.26)
    for w in wraps:
        k = int(w * 11)
        m.wrap(p[k], p[min(k + 1, 11)] - p[max(k - 1, 0)], r * 1.06, 5, max(.018, r * .20), ply=ply)
    return p


def leaf_panel(m, a, b, c, d, col="#7fae3d", col2="#c3d566", sag=.18, seed=0, veins=False):
    """Whole leaf stretched as a pane: a-b front edge, d-c back edge."""
    a, b, c, d = (np.asarray(p, float) for p in (a, b, c, d))
    mid = (a + b + c + d) / 4

    def pt(u, v):
        p = (a * (1 - u) + b * u) * (1 - v) + (d * (1 - u) + c * u) * v
        if veins:
            edge = (2*u - 1)**4
            p += UP * edge * (.091 + .068 * math.sin(v*13 + seed))
            p += UP * (.095 * math.sin(6*v+seed)*math.sin(math.pi*u)
                       - .22 * (1-v)**6 * math.sin(math.pi*u)**2)
            p += (a-d) * .07 * (1-v)**4 * math.sin(math.pi*u)
            p += (b-a) * edge * .058 * math.cos(v*18 + seed)
        else:
            p = mid + (p - mid) * (1 + .05 * math.sin(v * 17 + seed) * (u < .02 or u > .98))
        return p - UP * sag * math.sin(math.pi * u) * math.sin(math.pi * v) + UP * .05 * abs(u - .5) * math.sin(v * 20 + seed)
    if veins:
        for edge in (0., 1.):
            m.tube([pt(edge, v) for v in np.linspace(0, 1, 44)], [.027, .016], "plant", col, col2, 9, 52, seed=54)
            m.tube([pt(u, edge) for u in np.linspace(0, 1, 28)], .018, "plant", col, col2, 8, 30, seed=37)
        m.tube([pt(.5, v) - UP * .012 for v in np.linspace(0, 1, 28)], [.034, .009], "plant", col, col2, 7, 30)
        for v in np.linspace(.07, .79, 6):
            for side in (-1, 1):
                m.tube([pt(.5 + side * .46 * t, v + .18 * t**1.35 + .019*side*t) - UP * .014 for t in np.linspace(0, 1, 10)], [.019, .004], "plant", col, col2, 7, 16)
                for j in (.32, .61):
                    m.tube([pt(.5 + side * (.46*j + .109*t), v + .18*j**1.35 + .019*side*j + .014*t)
                            - UP*.011 for t in np.linspace(0,1,8)], [.011,.002], "plant", col, col2, 5, 8, seed=6)
        # Alternating flax stitches join the rain-facing margins.
        for j in range(9):
            v = .11 + .093*j
            m.tube([pt(.94, v) + UP*.02, pt(.91, v+.01) - UP*.04,
                    pt(.84, v+.018) - UP*.048, pt(.81, v+.026) + UP*.02],
                   .016, "thread", "#dcad59", "#91501b", 7, 14, seed=7)
    m.sheet(pt, 27 if veins else 15, 41 if veins else 19, "plant", lambda u, v: np.append(mix(col, col2, .5 + .5 * math.sin(v * 3 + u * 2 + seed)) * (1 - .25 * (abs(u - .5) > .47)), 1.0),
            lambda u, v: (.5 + (.04 + u * .92) * .5, .02 + v * .96))


def thread_line(m, a, b, sag, thick=.022, col=YELLOW):
    a, b = np.asarray(a, float), np.asarray(b, float)
    pts = [a + (b - a) * t - UP * sag * 4 * t * (1 - t) for t in np.linspace(0, 1, 9)]
    m.tube(pts, thick, "thread", col, mix(col, "#7a5010", .6), sides=5, segs=14, caps=False)
    return pts


def acorn_cap_at(m, p, s, col="#7a5a3a"):
    b = Mesh(int(abs(p[0]) * 100) + 1)
    acorn_cap(b, 0, s, col)
    m.add(b, p)


def lantern(m, p, s=1.0):
    """Seed-pod lantern: a glowing amber drop in a twig cage. p is the centre of the drop."""
    p = np.asarray(p, float)
    prof = [(.001, -.24), (.05, -.23), (.10, -.205), (.145, -.15), (.17, -.09), (.182, -.02), (.18, .04), (.155, .10), (.11, .15), (.05, .19), (.001, .20)]
    m.lathe([(r * s, y * s) for r, y in prof], "glow", "#ffb84a", 20, p, col_fn=lambda a, y, r, n: mix("#ff9a2e", "#ffe2a0", min(1, max(0, .5 + y * 2 / s))))
    acorn_cap_at(m, p + v3(0, .13 * s, 0), .30 * s)
    for i in range(5):
        a = i / 5 * TAU
        d = v3(math.cos(a), 0, math.sin(a))
        m.tube([p + d * .15 * s + UP * .16 * s, p + d * .235 * s, p + d * .12 * s - UP * .25 * s], .016 * s, "bark", BARK, BARK2, 5, 6)
    m.tube([p + UP * .30 * s, p + UP * .5 * s], .012 * s, "thread", YELLOW, sides=5)


def button(m, p, r, basis=None, col="#e6d6b4", thick=.12, holes=4):
    """Moulded button: worn chipped rim, a groove, a raised ring, then the dished well."""
    b = Mesh(9)
    t = r * thick * 2
    prof = [(.001, 0), (.5, 0), (.90, 0), (.965, .08), (.992, .22), (1, .5), (.992, .78), (.965, .94), (.92, 1.02), (.87, 1.02), (.835, .95), (.815, .80), (.79, .72), (.765, .74),
            (.745, .84), (.715, .90), (.685, .86), (.665, .72), (.64, .57), (.59, .50), (.45, .46), (.30, .46)]
    c0 = rgb(col) if isinstance(col, str) else col
    chips = [(b.rng.uniform(0, TAU), b.rng.uniform(.03, .09)) for _ in range(9)]

    def chip(a, y):
        if y < t * .7:
            return 0
        return -.018 * r * max(max(0, 1 - (math.atan2(math.sin(a - q), math.cos(a - q)) / w)**2)**2 for q, w in chips)

    def tint(a, y, rr, n):
        q, up = rr / r, y > t * .3
        worn = math.exp(-((q - .945) / .045) ** 2) * (.45 + .9 * fbm(v3(math.cos(a) * 3, 2, math.sin(a) * 3), 1, 3)) + .30 * math.exp(-((q - .715) / .02) ** 2)
        dirt = (math.exp(-((q - .79) / .025) ** 2) * .6 + math.exp(-((q - .64) / .03) ** 2) * .45) * (.7 + .3 * math.sin(a * 5 + 1)) + .25 * (q < .5)
        c = mix(c0 * (1 + .10 * n), "#fff4dc", min(.6, max(0, worn)) * up)
        return mix(c, "#4a3322", min(.7, dirt) * up)
    b.lathe([(q * r, y * t) for q, y in prof], "button", col, 168, col_fn=tint, wave=chip)
    b.fan([v3(math.cos(-k / 168 * TAU), 0, math.sin(-k / 168 * TAU)) * r * .30 + UP * t * .46 for k in range(168)], v3(0, t * .46, 0), mix(c0, "#4a3322", .25), "button")
    for i in range(holes):
        a = i / holes * TAU + .78
        b.blob((math.cos(a) * r * .20, t * .5, math.sin(a) * r * .20), (r * .075, t * .10, r * .075), "paint", "#2a1c14", None, 12, 6, 0)
    for k in (0, 1):
        a = k * math.pi / 2 + .78
        d = v3(math.cos(a), 0, math.sin(a)) * r * .2
        b.tube([-d + UP * t * .4, UP * t * .95, d + UP * t * .4], r * .05, "thread", YELLOW, YELLOW2, 6, 7)
    m.add(b, p, basis=basis)


def spool(m, p, s, col=YELLOW, basis=None):
    b = Mesh(4)
    prof = [(.001, 0), (.47, 0), (.51, .02), (.53, .05), (.53, .11), (.50, .15), (.40, .19), (.24, .22), (.22, .30), (.22, 1.10), (.24, 1.18), (.40, 1.21), (.50, 1.25), (.53, 1.29), (.53, 1.35), (.51, 1.38), (.47, 1.40), (.14, 1.40), (.12, 1.3), (.001, 1.3)]
    b.lathe(prof, "wood", "#a27446", 64, uv=.8)
    # Turned spool ends are cut across the board. Unwrap the wood across
    # the disc instead of pinching the grain together at the centre.
    for j, face in enumerate(b.f):
        b.uv[j] = [(b.v[k][0]*.33 + .12*b.v[k][1], b.v[k][2]*.33 + b.v[k][1]*.23)
                   for k in face]
    turns = 19
    n = turns * 14
    pts = [v3(math.cos(i / 14 * TAU), 0, math.sin(i / 14 * TAU)) * (.385 + .035 * math.sin(i / n * math.pi) + .008 * math.sin(i * .9)) + UP * (.235 + .93 * i / n) for i in range(n + 1)]
    b.lathe([(.37, .22), (.40, .5), (.40, .9), (.37, 1.18)], "thread", mix(col, "#000000", .35), 24)
    b.tube(pts, .029, "thread", col, mix(col, "#7a4a10", .5), 6, len(pts), caps=False)
    b.tube([pts[-1], v3(.62, 1.0, .2), v3(.8, .3, .4), v3(.9, .03, .8), v3(1.4, .03, .7), v3(1.6, .03, 1.1)], .027, "thread", col, None, 6, 18)
    if s > .6:
        # Two cross-wound turns and a frayed end on the standing bobbin.
        for j in range(2):
            def coil(t):
                a = TAU * (2.35*t + .42*j)
                return v3(math.cos(a), 0, math.sin(a)) * (.433 + .023*math.sin(math.pi*t) + .013*j) + UP*(.23 + .935*t)
            b.tube([coil(t) for t in np.linspace(0,1,136)], .025, "thread", col, "#e3bb6d", 9, 136)
            for t in np.linspace(.07,.9,11):
                q = coil(t)
                b.tube([q, coil(t+.007)+UP*.027, coil(t+.011)+UP*.042], [.005,.002,.001], "thread", "#f1d591", None, 4, 6)
        for q in b.v:
            if q[1] > 1.25:
                a = math.atan2(q[0],q[2])
                q[1] += .012*math.sin(5*a) - .036*math.exp(-((a-.6)/.11)**2)
    m.add(b, p, 0, s, basis)


def thimble(m, p, r):
    """Steel thimble: rolled rim, a chased band, then rows of pressed dimples up to the crown."""
    side = [(.93 - .20 * t - .05 * t ** 6, .30 + 1.50 * t) for t in np.linspace(.015, 1, 101)]
    prof = [(.90, .02), (.95, -.005), (1.01, .01), (1.05, .05), (1.06, .10), (1.05, .15), (1.01, .19), (.965, .205), (.935, .225), (.945, .245), (.955, .262), (.945, .28), (.93, .30)]
    # Quarter ellipse blends the shoulder into a domed crown.
    prof += side + [(.68 * math.cos(a), 1.80 + .25 * math.sin(a))
                    for a in np.linspace(.05, math.pi / 2 - .001, 26)]
    b = Mesh(3)
    lo, step, around = .52, .152, 26

    def pit(a, y):
        t = y / r
        row = round((t - lo) / step)
        if row < 0 or row > 8:
            return 0
        u = (a / TAU * around + .5 * (row % 2)) % 1 - .5
        q = math.hypot(u * TAU * .84 / around, t - lo - row * step) / .068
        return max(0, 1 - q * q)

    def tint(a, y, rr, n):
        k = pit(a, y)
        c = mix("#cbc4b8", "#b3aa9b", min(1, max(0, .5 + n)))
        c = mix(c, "#54483c", k * .46)
        t = y / r
        seam = math.exp(-((t - .215) / .02) ** 2) + .6 * math.exp(-((t - .30) / .02) ** 2) + max(0, 1 - t / .05) * .5
        return mix(c, "#57493a", min(.75, seam * .7))
    def stamping(a, y):
        depth = pit(a, y)
        # Pressed steel rises at the lip where the punch displaced metal.
        return .012 * math.sin(math.pi * depth ** .55) - .065 * depth

    b.lathe([(q * r, y * r) for q, y in prof], "steel", "#c9c2b6", 312, col_fn=tint, wave=stamping)
    m.add(b, p, .4)


def window(m, o, d, s, fill="#ffb95a"):
    """Round window with a bent-twig frame, bars and warm light, facing d."""
    d = unit(d)
    s1 = unit(np.cross(d, UP))
    u1 = np.cross(s1, d)
    ring = [o + (s1 * math.cos(k / 16 * TAU) + u1 * math.sin(k / 16 * TAU)) * s for k in range(17)]
    m.tube(ring, s * .22, "bark", PEEL, BARK2, 9, 34, rough=.2, caps=False)
    for flip in (False, True):
        m.fan(ring[:-1][::-1] if flip else ring[:-1], o - d * .02, rgb(fill), "glow")
    for q in (s1, u1):
        m.twig(o + d * .04 - q * s, o + d * .04 + q * s, s * .09, BARK, 7, 5, .04, 0)


def gills(m, r, y_in, y_out, drop, n, col, col2, mat="cap"):
    for i in range(n):
        a = i / n * TAU
        d = v3(math.cos(a), 0, math.sin(a))
        k = len(m.v)
        r0 = r * (.15 if i % 2 == 0 else .45)
        m.v += [d * r0 + UP * y_in, d * r * .95 + UP * y_out, d * r * .9 + UP * (y_out - drop * .6), d * (r0 + r * .08) + UP * (y_in - drop)]
        m.c += [np.append(rgb(c), 1.0) for c in (col, col, col2, col2)]
        for f in ((k, k + 1, k + 2, k + 3), (k + 3, k + 2, k + 1, k)):
            m.f.append(f); m.uv.append([(.985, .02)] * 4); m.m.append(mat); m.s.append(False)


def fungus(m, p, r, basis, warm, wob=0):
    """Bracket cap: ribbed underneath, speckled and worn on top, only the rim glows through."""
    c0, c1 = ("#d9854a", "#ffe3a8") if warm else ("#2a9488", "#b8fff0")
    g = np.random.default_rng(wob + 50)
    b = Mesh(1)
    prof = [(.15, -.36), (.55, -.10), (.90, -.03), (1, .04), (.97, .13), (.84, .23), (.62, .31), (.32, .37), (.001, .39)]
    b.lathe([(q * r, y * r) for q, y in prof], "glowcap", c0, 17, col_fn=lambda a, y, rr, n: mix(mix(c0, c1, min(1, max(0, (rr / r) ** 2 * .95 + .25 * math.sin(a * 7 + wob) * .5))), "#5a4028", .35 * max(0, math.sin(a * 3 + wob * 2)) * (rr > r * .9)),
            wave=lambda a, y: .10 * math.sin(a * 5 + wob) + .05 * math.sin(a * 11 + wob * 3))
    gills(b, r, -.13 * r, -.02 * r, .13 * r, 14, "#9c7a58", "#f4e4c4")
    for i in range(7):
        a, t = i * 2.4 + wob, g.uniform(.15, .8)
        z = r * g.uniform(.05, .10)
        b.blob((t * r * math.cos(a), r * (.38 - .22 * t * t), t * r * math.sin(a)), (z, z * .35, z), "cap", "#fff1d0", None, 6, 3, .3)
    m.add(b, p, basis=basis)


def glow_mushroom(m, x, z, h, warm, y=0.0):
    c0, c1 = ("#ff9b3a", "#ffe3a8") if warm else ("#2fb8a8", "#c8fff2")
    m.tube([v3(x, y, z), v3(x + .06 * h, y + h * .5, z), v3(x, y + h, z)], [h * .10, h * .06], "plant", "#e6d9bd", "#b8a888", 9, 7, alpha=.6)
    prof = [(.06, .92), (.25, .905), (.40, .90), (.44, .94), (.43, .99), (.37, 1.10), (.27, 1.19), (.14, 1.255), (.001, 1.28)]
    k = Mesh(1)
    gills(k, .43 * h, .985 * h, .935 * h, .09 * h, 28, "#8a7c60", "#f2ead0")
    for i in range(9):
        a, t = i * 2.4, .1 + .32 * ((i * .618) % 1)
        k.blob((t * h * math.cos(a), h * (1.275 - 1.15 * t * t), t * h * math.sin(a)), (.024 * h,) * 3, "cap", "#fff6de", None, 6, 3, .3)
    m.add(k, (x, y, z))
    m.lathe([(q * h, t * h) for q, t in prof], "glowcap", c0, 26, (x, y, z), col_fn=lambda a, yy, r, n: mix(c1, c0, min(1, max(0, (yy / h - .9) * 2.6))))
