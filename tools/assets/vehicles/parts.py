"""Shapes of every cart part. Shared by mounted parts and pickups."""
import math
import numpy as np
import bpy
from kit import Part, V, lin, unit

STEEL, RED, CREAM = lin("#c9cdd0"), lin("#b8402c"), lin("#f0dfb8")


def rot(axis, a):
    x, y, z = unit(np.asarray(axis, float))
    c, s, t = math.cos(a), math.sin(a), 1 - math.cos(a)
    return np.array([[t*x*x+c, t*x*y-s*z, t*x*z+s*y], [t*x*y+s*z, t*y*y+c, t*y*z-s*x], [t*x*z-s*y, t*y*z+s*x, t*z*z+c]])


CREAM_PAINT, TEAL_PAINT, RUST_PAINT = "#f2e3c0", "#3f8f8a", "#c4502f"


def undercarriage(p, reach=.66):
    for i, z in enumerate((-reach, reach)):
        p.twig(V(-.735, .345, z), V(.735, .345, z), .047, .006, .95, 16)
        p.twig(V(-.56, .435, z + .01), V(.57, .425, z - .012), .062, .014, .90, 18)
        for s in (-1, 1):
            p.lash(V(s * .40, .388, z), V(0, 1, 0), V(0, 0, 1), .118, .078, 4, .019, tail=s < 0)
        # A peg keeps each wheel on.
        for s in (-1, 1):
            p.twig(V(s * .868, .285, z), V(s * .868, .405, z + .01), .015, 0, .8, 9)


def twig_chassis(p):
    """Open wagon: corner posts, two crooked rails a side, a slatted bed."""
    p.detail = .55
    undercarriage(p)
    rng = p.rng
    # Bed slats: uneven, one short, one split-off thin.
    for i, x in enumerate(np.linspace(-.405, .405, 7)):
        e, f = rng.uniform(-.07, .06), rng.uniform(-.07, .06)
        r = [.064, .056, .070, .058, .066, .052, .068][i]
        p.twig(V(x + rng.uniform(-.02, .02), .505 + rng.uniform(-.008, .008), .93 + e), V(x + rng.uniform(-.02, .02), .505, -.93 + f), r, .010, .88, 16)
    post = {(-1, -1): (1.10, .094, -.035), (1, -1): (1.02, .088, .045), (-1, 1): (1.04, .086, .03), (1, 1): (1.13, .092, -.03)}
    for (sx, sz), (top, r, lean) in post.items():
        p.twig(V(sx * .485, .36, sz * .80), V(sx * (.52 + lean * .4), top, sz * .83 + lean), r, .014, .88, 18, 0, None, 1.15,
               paint=[(.80, .855, CREAM_PAINT), (.875, .93, TEAL_PAINT)] if sz < 0 else [(.82, .88, CREAM_PAINT)])
    for sx in (-1, 1):
        k = 1 if sx > 0 else 0
        p.twig(V(sx * .48, .42, .03), V(sx * .51, 1.0, -.03), .060, .018, .86, 16)
        # Rails run past the posts and cross the level at different angles.
        p.twig(V(sx * .628, .655 - .03 * k, 1.03), V(sx * .632, .600 + .03 * k, -1.06), .079, .030, .84, 18, 1 - k)
        p.twig(V(sx * .640, .925 + .02 * k, -1.09), V(sx * .632, .855 + .05 * k, 1.07), .076, .034, .84, 18, k,
               paint=[(.44, .465, TEAL_PAINT), (.475, .53, CREAM_PAINT), (.54, .565, TEAL_PAINT)])
        for sz in (-1, 1):
            p.cross_lash(V(sx * .575, .895 + (.02 if sz < 0 else -.01), sz * .825), V(1, 0, 0), V(0, 0, 1), V(0, 1, 0), .158, .118, .0215, 3)
            p.lash(V(sx * .565, .625, sz * .82), V(1, 0, 0), V(0, 1, 0), .160, .098, 3, .020, tail=False)
        p.lash(V(sx * .588, .765, .0), V(1, 0, 0), V(0, 1, 0), .142, .262, 4, .0205)
    for sz in (-1, 1):
        p.twig(V(-.73, .745, sz * .935), V(.71, .715 + .02 * sz, sz * .945), .073, .024, .86, 17)
        p.twig(V(.72, 1.005, sz * .94), V(-.70, .965, sz * .935), .066, .028, .86, 16)
        for sx in (-1, 1):
            p.lash(V(sx * .525, .985, sz * .885), V(0, 0, 1), unit(V(1, 1, 0)), .140, .100, 3, .020, tail=sx * sz > 0)


def leaf_surface(p, L, W, height, tone=1.0, thick=.018, nu=22, nv=36, curl=.26, ragged=True):
    """Bowed leaf: hull along Z, with midrib, side veins and a stem."""
    def pt(s, t):
        w = W * max(0.0, 1 - abs(s) ** 2.4) ** .75 * (1 - .10 * s)
        if ragged:
            w *= 1 + .035 * math.sin(s * 19) * abs(t) ** 3
        y = height(s, t) + curl * abs(s) ** 3.2
        y += .013 * math.cos((s * 1.1 + abs(t) * .32) * 26) * abs(t)
        return V(t * w, y, -s * L)
    S = np.linspace(-1, 1, nv)
    T = np.linspace(-1, 1, nu)
    top = np.array([[pt(s, t) for t in T] for s in S])
    col = np.array([[lin("#ffffff") * tone * (1 - .35 * max(0, abs(t) - .8) / .2) * V(1 + .5 * max(0, abs(t) - .86) / .14, 1, .8)
                     for t in T] for s in S])
    p.grid(top, "leaf", col, closed=False, uvscale=(2, 3.4))
    under = top - V(0, thick, 0)
    p.grid(under, "leaf", col * .72, closed=False, uvscale=(2, 3.4), flip=True)
    for j, fl in ((0, True), (-1, False)):
        edge = np.stack([under[:, j], top[:, j]], 1)
        p.grid(edge, "leaf", lin("#c9b26a"), closed=False, flip=fl)
    vein = lin("#d9e39a")
    mid = np.array([pt(s, 0) + V(0, .006, 0) for s in np.linspace(-1, .97, 24)])
    p.tube(mid, np.linspace(.030, .010, 24), "leafvein", vein, 7)
    for s0 in np.linspace(-.80, .62, 8):
        for sd in (-1, 1):
            q = np.array([pt(min(.96, s0 + .30 * k), sd * k * .93) + V(0, .003, 0) for k in np.linspace(0, 1, 9)])
            p.tube(q, np.linspace(.015, .005, 9), "leafvein", vein, 5, ends=False)
    return pt


def leaf_chassis(p):
    undercarriage(p)
    p.twig(V(.02, .47, 1.02), V(-.01, .47, -1.0), .058, .01, .8)
    h = lambda s, t: .515 + .40 * abs(t) ** 2.3 * (1 - .35 * abs(s))
    pt = leaf_surface(p, 1.16, .66, h)
    # Stem sweeps back and up as a tail.
    stem = np.array([V(.02 * math.sin(k * 5), .775 + .30 * k * k, 1.13 + .30 * k) for k in np.linspace(0, 1, 8)])
    p.tube(stem, np.linspace(.034, .046, 8), "leafvein", lin("#b9c46a"), 8)
    # Bent-twig ribs hold the hull open.
    for s in (-.52, .04, .57):
        rib = np.array([pt(s, t) - V(0, .045, 0) + V(np.sign(t) * .03 * abs(t), 0, 0) for t in np.linspace(-1.06, 1.06, 15)])
        p.tube(rib, .032 + .004 * np.sin(np.arange(15) * 1.7), "bark", lin("#e2d8cc"), 8, (3, 1.5))
        p.lash(V(0, .505, -s * 1.16), V(1, 0, 0), V(0, 1, 0), .11, .13, 4, .017, tail=False)
        for sd in (-1, 1):
            c = pt(s, sd * .93) - V(0, .02, 0)
            p.lash(c, V(1, 0, 0), V(0, 1, 0), .085, .11, 3, .017, tail=sd > 0)
    # Whip-stitched gunwale.
    for sd in (-1, 1):
        rail = np.array([pt(s, sd * .985) + V(sd * .012, .012, 0) for s in np.linspace(-.84, .84, 22)])
        p.tube(rail, .024 + .003 * np.sin(np.arange(22) * 1.3), "bark", lin("#f0e2cc"), 7, (2, 1.5))
        for s in np.linspace(-.76, .76, 11):
            if min(abs(s - k) for k in (-.52, .04, .57)) > .09:
                p.lash(pt(s, sd * .965), V(1, 0, 0), V(0, 1, 0), .05, .06, 1.3, .013, .03, tail=False, seg=14)


def match(p, a, b, r=.052, burnt=False, tint=None, head=lin("#c23a26")):
    a, b = np.asarray(a, float), np.asarray(b, float)
    ax = unit(b - a)
    L = np.linalg.norm(b - a)
    ref = V(0, 1, 0) if abs(ax[1]) < .8 else V(1, 0, 0)
    u = unit(np.cross(ref, ax))
    w = np.cross(ax, u)
    n = 9
    k = p.rng.uniform(.88, 1.08)
    base = (V(k, k, k) if tint is None else tint)
    rows, cols = [], []
    sq = [(-1, -.72), (-.72, -1), (.72, -1), (1, -.72), (1, .72), (.72, 1), (-.72, 1), (-1, .72)]
    for i, t in enumerate([0, .012, .2, .4, .6, .75, .87, .95, 1.0]):
        g = r * (.86 if i == 0 else 1) * (1 + p.rng.normal(0, .015))
        rows.append([a + ax * L * t + u * x * g + w * y * g for x, y in sq])
        ch = max(0, (t - .68) / .3) if burnt else max(0, (t - .90) / .1) * .35
        cols.append([base * (1 - min(ch, .84))] * 8)
    p.grid(rows, "matchwood", np.array(cols), uvscale=(1, 1.2), vlen=np.array([0, .012, .2, .4, .6, .75, .87, .95, 1.0]) * L)
    p.cap(rows[0], "matchwood", base * 1.05, flip=True)
    M = np.stack([u, ax, -w], 1)
    hc = lin("#5a4f48") if burnt else head
    p.blob(b + ax * r * .75, V(r * 1.48, r * 2.25, r * 1.48) * (.82 if burnt else 1), "matchhead", hc, 14, 10, .06 if not burnt else .14, axes=M)


def match_chassis(p):
    """Whole matches, 4.5 cm each, laid log-cabin fashion."""
    undercarriage(p, .947)
    for i, x in enumerate(np.linspace(-.36, .36, 6)):
        j = .06 * math.sin(i * 2.7)
        match(p, V(x, .515, 1.36 + j), V(x + .006, .515, -1.38 + j), .064, burnt=i == 4)
    for s in (-1, 1):
        match(p, V(s * .53, .60, 1.40), V(s * .55, .59, -1.42), .068)
        match(p, V(s * .55, .84, -1.42), V(s * .55, .82, 1.42), .066, burnt=s > 0)
    for z, y, head in ((-1.10, .725, 0), (1.06, .72, 1)):   # snapped short: no head
        a, b = V(-.68, y, z), V(.70, y + .01, z + .02)
        match(p, a, b, .064, head=lin("#d9aa6a"))
    for s in (-1, 1):
        for z in (-1.10, 1.06):
            p.cross_lash(V(s * .545, .72, z), V(0, 1, 0), V(1, 0, 0), V(0, 0, 1), .24, .125, .021, 3)
        p.lash(V(s * .55, .71, 0), V(1, 0, 0), V(0, 1, 0), .11, .24, 4, .021)


# -- wheels: axis X, outer face +X ------------------------------------------
def button_wheel(p, r=.34):
    """Moulded button: fat worn rim, dished well, chipped edges."""
    prof = [(-.050, .001), (-.050, r * .50), (-.052, r * .76), (-.060, r * .82), (-.062, r * .90), (-.054, r * .955), (-.040, r * .985), (-.030, r * .994), (-.020, r), (-.012, r), (-.006, r * .990), (.000, r * .988), (.006, r * .990), (.012, r), (.020, r), (.030, r * .994),
            (.040, r * .985), (.058, r * .955), (.070, r * .915), (.073, r * .87), (.068, r * .825), (.054, r * .785), (.040, r * .755), (.033, r * .70), (.031, r * .55), (.030, r * .30), (.034, .001)]
    p.lathe(prof, "button", sides=300, chips=(13, .085), chipcolor=(1.5, 1.42, 1.3), tile=.62)
    # Dirt stays where a rolling button cannot shed it: the groove inside the
    # rim, round the holes, and a worn line on the tread.
    out = []
    for v, f, u, m, c in p.chunks:
        q = np.linalg.norm(v[:, 1:], axis=1)
        a = np.arctan2(v[:, 1], v[:, 2])
        patchy = np.clip(.72 + .3 * np.sin(a * 5 + 1) + .2 * np.sin(a * 13), 0, 1)
        front = np.abs(v[:, 0]) > r * .06          # both faces: the back is what the race camera sees
        k = np.exp(-((q - r * .735) / (r * .040)) ** 2) * front * .75 * patchy
        k = np.maximum(k, (q > r * .97) * np.exp(-((v[:, 0] - .002) / .016) ** 2) * .42 * patchy)
        k = np.maximum(k, (np.abs(v[:, 0]) > r * .05) * (q > r * .80) * np.clip(.35 * np.sin(a * 3 + 2) * np.sin(a * 7) + .30 * np.sin(a * 17 + q * 60) * np.sin(a * 4) + .28, 0, .7))      # road dust on the rim
        # The tread: earth ground into the mould seam, scuffs across it, bare streaks between.
        grit = np.sin(a * 41 + v[:, 0] * 90) * np.sin(a * 67 - v[:, 0] * 130) + .6 * np.sin(a * 113 + v[:, 0] * 210) + .8 * np.sin(a * 9 + 2)
        tread = q > r * .95
        k = np.maximum(k, tread * np.clip(.42 + .34 * grit, .05, .82))
        k = np.maximum(k, (q > r * .97) * (np.abs(v[:, 0]) < .009) * .88)
        o = r * .41
        near = np.min([np.hypot(v[:, 1] - y * o, v[:, 2] - z * o) for y in (-1, 1) for z in (-1, 1)], axis=0)
        k = np.maximum(k, np.clip(1.5 - near / .062, 0, 1) * .6)
        out.append((v, f, u, m, c * (1 - k[:, None]) + lin("#5d432b") * k[:, None]))
    p.chunks = out


def cut_holes(ob, r=.34, at=.155, radius=.062):
    for sy in (-1, 1):
        for sz in (-1, 1):
            bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=r * radius / .34 * .9, depth=.5, location=(0, r * at / .34 * .9 * sz, r * at / .34 * .9 * sy), rotation=(0, math.pi / 2, 0))
            c = bpy.context.object
            m = ob.modifiers.new("h", "BOOLEAN")
            m.object, m.operation, m.solver = c, "DIFFERENCE", "EXACT"
            bpy.context.view_layer.objects.active = ob
            bpy.ops.object.modifier_apply(modifier="h")
            bpy.data.objects.remove(c)
    b = ob.modifiers.new("b", "BEVEL")
    b.width, b.segments, b.limit_method, b.angle_limit = .006, 2, "ANGLE", math.radians(50)
    bpy.ops.object.modifier_apply(modifier="b")
    col = ob.data.color_attributes["Color"]
    for i in range(len(col.data)):
        if sum(col.data[i].color[:3]) < .3:   # cut faces start black
            col.data[i].color = (.6, .55, .5, 1)
    ob.data.shade_smooth()
    ob.data.set_sharp_from_angle(angle=math.radians(42))


def button_thread(p, r=.34, x=.045):
    """Two plied stitches through each pair of holes, crossing in an X."""
    o = r * .41
    for i, (sy, sz) in enumerate(((1, 1), (1, -1))):
        for k in (-.021, .021):
            q = np.array([V(x - .06, sy * o, sz * o), V(x + .002, sy * o * .97, sz * o * .97), V(x + .018 + i * .010, sy * o * .62, sz * o * .62), V(x + .026 + i * .034, 0, 0),
                          V(x + .018 + i * .010, -sy * o * .62, -sz * o * .62), V(x + .002, -sy * o * .97, -sz * o * .97), V(x - .06, -sy * o, -sz * o)])
            t = np.linspace(0, 6, 25)
            path = np.stack([np.interp(t, np.arange(7), q[:, a]) for a in range(3)], 1) + V(0, k * sz, -k * sy) * .8 + p.rng.normal(0, .0015, (25, 3))
            p.cord(path, .0215, (1, 1, 1), 12)


def cap_wheel(p, r=.36):
    """Pressed tin cap: 21 even round flutes, a rolled bright edge with real
    thickness, and a cork-coloured liner inside."""
    N = 21 * 32
    a = np.arange(N) / N * math.tau
    # Flat lands with crisp pinches between, as the press leaves them.
    wave = np.tanh(1.7 * np.cos(21 * a) + .45)
    wave = (wave - wave.min()) / (wave.max() - wave.min())
    # Teeth bent by the opener, and by being driven on.
    bent = sum(k * np.exp(-((((a - t + math.pi) % math.tau) - math.pi) / w) ** 2) for t, w, k in ((.62, .13, .085), (.92, .07, -.05), (2.7, .09, -.055), (4.4, .11, .05), (5.3, .06, -.045)))
    def ring(x, rr, amp):
        q = rr * (1 + amp * (wave - .45) + bent * np.clip((.01 - x) / .09, 0, 1) ** 1.5)
        return np.stack([np.full(N, x), q * np.cos(a), q * np.sin(a)], 1)
    prof = [(.098, .001, 0), (.0985, r * .30, 0), (.098, r * .56, 0), (.0965, r * .77, 0), (.093, r * .828, 0), (.086, r * .862, 0), (.074, r * .884, 0), (.059, r * .895, 0),
            (.044, r * .897, .001), (.034, r * .907, .004), (.026, r * .914, .016), (.018, r * .920, .036), (.010, r * .925, .054), (.000, r * .930, .066), (-.018, r * .937, .076), (-.036, r * .944, .082), (-.054, r * .951, .086), (-.068, r * .957, .088)]
    # Rounded through, so the outline shows no straight pieces.
    # The printed face carries many rings, so the shade round the print has a clean edge.
    fine = np.concatenate([np.linspace(0, 4, 65)[:-1], np.linspace(4, len(prof) - 1, (len(prof) - 5) * 4 + 1)])
    table, soft = np.array(prof, float), []
    for t in fine:
        k = min(int(t), len(prof) - 2)
        q0, q1, q2, q3, u = table[max(k - 1, 0)], table[k], table[k + 1], table[min(k + 2, len(prof) - 1)], t - k
        soft.append(.5 * (2 * q1 + (q2 - q0) * u + (2 * q0 - 5 * q1 + 4 * q2 - q3) * u ** 2 + (3 * q1 - q0 - 3 * q2 + q3) * u ** 3))
    prof = [tuple(q) for q in soft]
    red, dirty, bare = lin("#d8cbc7"), lin("#c9b4a4"), lin("#f4ecda")
    rows, cols = [], []
    for i, (x, rr, am) in enumerate(prof):
        rows.append(ring(x, rr, am))
        low = (1 - wave) * min(1, am / .06) * .6
        k = low[:, None] * np.clip((.03 - x) / .10, 0, 1) * (.35 + .65 * np.clip(np.sin(a * 4 + 2) * np.sin(a * 9) + .55, 0, 1))[:, None]
        cols.append((red * (1 - low[:, None] * .30) + dirty * low[:, None] * .30) * (1 - k) + lin("#6b3a1c") * k)
    p.grid(rows, "cappaint", np.array(cols), uvscale=(4, 1), vlen=np.linspace(0, 1, len(prof)), flip=True)
    # Cut edge: rolled over, rubbed to bright metal.
    lip = [(-.068, r * .957, .088), (-.069, r * .964, .088), (-.072, r * .968, .088), (-.077, r * .968, .088), (-.081, r * .964, .088), (-.083, r * .957, .088), (-.081, r * .950, .088), (-.077, r * .946, .088)]
    grit = np.clip(.5 + .5 * np.sin(a * 5 + 1) * np.sin(a * 13) + .3 * np.sin(a * 37), 0, 1)[:, None]
    worn = lin("#d2ccc0") * (1 - grit * .45) + lin("#7a3b17") * grit * .45
    p.grid([ring(*q) for q in lip], "rimtin", np.repeat(worn[None], len(lip), 0) * V(1.25, 1.16, 1.02), uvscale=(7, .5), flip=True)
    inner = [(-.077, r * .946, .088), (-.055, r * .932, .084), (-.020, r * .915, .074), (.010, r * .900, .050), (.026, r * .885, .012), (.045, r * .862, .004), (.060, r * .82, 0)]
    p.grid([ring(*q) for q in inner], "brightedge", lin("#b9b2a2"), uvscale=(4, .6), flip=True)
    liner = [(.052, r * .84, 0), (.046, r * .80, 0), (.050, r * .74, 0), (.058, r * .68, 0), (.058, .001, 0)]
    p.grid([ring(*q) for q in liner], "button", lin("#d9c9a8"), uvscale=(3, 1), flip=True)
    # Raised cream ring and daisy on the face.
    # printed, so it is no thicker than paint, and a hair off centre.
    slip = V(0, .012 * r, -.009 * r)
    first = len(p.chunks)
    p.lathe([(.094, r * .70), (.0975, r * .695), (.0995, r * .63), (.0975, r * .62)], "enamel", sides=160, tile=.9)
    for i in range(7):
        t = i / 7 * math.tau
        M = np.stack([V(1, 0, 0), V(0, math.cos(t), math.sin(t)), V(0, -math.sin(t), math.cos(t))], 1)
        mid, b = V(0, math.cos(t) * r * .35, math.sin(t) * r * .35), np.arange(40) / 40 * math.tau
        petal = lambda x, k: V(x, 0, 0) + mid + (M @ np.stack([0 * b, np.cos(b) * r * .20 * k, np.sin(b) * r * .108 * k * (1 + .22 * np.cos(b))], 0)).T
        rows = np.array([petal(.0960, 1.0), petal(.0998, .985), petal(.1000, .5), petal(.1000, .01)])
        p.grid(rows, "enamel", (1, 1, 1), uvs=np.concatenate([rows, rows[:, :1]], 1)[..., 1:] * .9)
    p.lathe([(.0998, r * .10), (.1002, r * .09), (.1003, .001)], "enamel", color=lin("#e0a02c"), sides=40, tile=.9)
    p.chunks[first:] = [(v + slip, f, u, m, c) for v, f, u, m, c in p.chunks[first:]]


def crown_cap(p):
    """Crown cap 3 cm across and .6 deep, with an ant-made hub."""
    cap_wheel(p, 1.0)
    p.grow(V(2.2, 1, 1))
    p.twig(V(-.27, 0, 0), V(.31, .004, 0), .075, 0, .95, 13)
    for i in range(3):
        t = i / 3 * math.pi + .3
        d = V(0, math.cos(t), math.sin(t))
        p.twig(-d * .90 + V(-.12, 0, 0), d * .90 + V(-.10, 0, 0), .045, .01, .9, 11)
    p.lash(V(-.11, 0, 0), V(0, 1, 0), V(0, 0, 1), .13, .13, 4, .020)


def cap_tub(p):
    """The same crown cap as a seat: no hub, and tied down through two
    punched holes. The open side faces +X (up, on a seat)."""
    q = Part(78)
    cap_wheel(q, 1.0)
    q.grow(V(2.2, 1, 1))
    p.absorb(q, V(.19, 0, 0), V(-1, -1, 1))
    for s in (-1, 1):
        t = np.linspace(0, math.tau * 2.4, 60)
        p.cord(np.stack([.03 + .09 * np.sin(t), .30 * s + .10 * np.cos(t), (t / math.tau - 1.2) * .05], 1), .022, (1, 1, 1), 8)


def tube_cap(p, r=.42, w=.56):
    """Ribbed screw cap from a toothpaste tube, 1.26 cm across. Axis X."""
    n = 30
    rib = lambda th, i: 1 - (.055 * np.clip(.5 - .9 * np.cos(th * n), 0, 1) if 3 <= i <= 20 else 0)
    h = w / 2
    prof = [(-h, .001), (-h, r * .78), (-h * 1.0, r * .93), (-h * .94, r), *((h * x, r * float(np.interp(x, [-.86, .74], [1.0, .955]))) for x in np.linspace(-.86, .74, 16)), (h * .84, r * .95), (h * .95, r * .90), (h, r * .80), (h * .97, r * .60), (h * .92, r * .57), (h * .92, .001)]
    c = lin("#7db4d8")
    p.lathe(prof, "roller", color=c, sides=n * 8, radial=rib, tile=.9)
    out = []
    for v, f, u, m, k in p.chunks:          # dirt packed in the grooves, ridges rubbed pale, a moulding seam
        q, t = np.linalg.norm(v[:, 1:], axis=1), np.arctan2(v[:, 1], v[:, 2])
        full = r * np.interp(v[:, 0], [-h * .86, h * .74], [1.0, .955])
        on = (np.abs(v[:, 0]) < h * .80) & (q > r * .85)
        patchy = np.clip(.62 + .22 * np.sin(np.round(t * n / math.tau) * 2.4) + .20 * np.sin(v[:, 0] * 31 + np.round(t * n / math.tau) * 1.7), .2, 1)      # each groove packed on its own
        low = (on * np.clip((1 - q / full) / .035, 0, 1) * patchy)[:, None]
        high = (on * np.clip(1 - (1 - q / full) / .010, 0, 1) * .45)[:, None]
        k = k * (1 - low * .9) + lin("#4a3322") * low * .9
        k = k * (1 - high) + lin("#dfe6e8") * high
        out.append((v, f, u, m, k))
    p.chunks = out
    p.soil((0, 0, 0), r * .93, r * 1.06, "#7a5536")
    p.lathe([(h * .93, r * .54), (h * 1.05, r * .52), (h * 1.05, r * .44), (h * .93, r * .42)], "paint", color=lin("#c4502f"), sides=40)
    p.twig(V(-h - .10, 0, 0), V(h + .09, .004, 0), .055, 0, .95, 12)
    p.lash(V(h + .045, 0, 0), V(0, 1, 0), V(0, 0, 1), .085, .085, 3, .016, tail=False)


def washer_wheel(p, r=.35):
    prof = [(-.042, r * .44), (-.048, r * .47), (-.048, r * .94), (-.034, r), (.034, r), (.048, r * .94), (.048, r * .47), (.042, r * .44), (-.042, r * .44)]
    p.lathe(prof, "steel", sides=72, chips=(6, .03))
    p.soil((0, 0, 0), r * .92, r * 1.03)
    # A twig plug fills the hole, held by thread spokes.
    p.twig(V(-.075, 0, 0), V(.095, .004, 0), r * .33, 0, .97, 16)
    for i in range(6):
        t = i / 6 * math.tau + .2
        c = V(0, math.cos(t) * r * .56, math.sin(t) * r * .56)
        p.lash(c, V(1, 0, 0), V(0, math.cos(t), math.sin(t)), .09, r * .34, 3, .0165, None, tail=False)


# -- drives ----------------------------------------------------------------
def coil(p, a, b, r, wire, turns, mat, color, seg=18, flare=0.0):
    a, b = np.asarray(a, float), np.asarray(b, float)
    ax = unit(b - a)
    u = unit(np.cross(V(0, 1, 0) if abs(ax[1]) < .9 else V(1, 0, 0), ax))
    w = np.cross(ax, u)
    n = int(turns * seg)
    t = np.linspace(0, 1, n)
    th = t * turns * math.tau
    rr = r * (1 + flare * (2 * t - 1) ** 2)
    path = a + np.outer(t, b - a) + (np.cos(th) * rr)[:, None] * u + (np.sin(th) * rr)[:, None] * w
    p.tube(path, wire, mat, color, 8, (1, 4))


def spool(p, half=.30, r=.20):
    """Thread wound fat round a gnawed stick, axis X, centred on the origin."""
    p.twig(V(-half - .05, 0, 0), V(half + .06, .004, 0), .062, .002, .95, 13)
    w = half - .06
    for lay in range(4):
        rr = .078 + lay * .038
        k = 1 - lay * .17
        turns = 11 - lay
        n = turns * 20
        t = np.linspace(0, 1, n)
        th = t * turns * math.tau
        rad = rr + .012 * np.sin(t * 9 + lay * 2)
        path = np.stack([(-1 + 2 * t) * w * k * (1 if lay % 2 else -1), rad * np.cos(th), rad * np.sin(th)], 1)
        p.cord(path, .0265, (1, 1, 1), 6 if lay == 3 else 0)


def samara(p, root, direction, normal, length=.62, wing=.20, tone=1.0):
    """Maple key: a fat ribbed seed and a thin wing whose veins leave the
    thick front edge, bend back and fork toward a torn trailing edge."""
    root = np.asarray(root, float)
    d, n = unit(np.asarray(direction, float)), unit(np.asarray(normal, float))
    e = np.cross(n, d)
    M = np.stack([d, n, -e], 1)
    big = 1.0 + .75 * max(0, length - .62)
    ph = p.rng.random(4) * 6
    def width(s):
        grow = .16 + .84 * np.clip(s / .62, 0, 1) ** .85
        return wing * grow * np.sqrt(np.clip(1 - (max(0, s - .60) / .40) ** 2.4, .0, 1))
    def at(s, k, lift=0.0):
        w = width(s)
        torn = 1 + (.030 * math.sin(s * 19 + ph[0]) + .024 * math.sin(s * 43 + ph[1]) * math.sin(s * 7) + .014 * math.sin(s * 131 + ph[2]) - .13 * abs(math.sin(s * 57)) ** .6 * math.exp(-((s - .47) / .030) ** 2) - .09 * math.exp(-((s - .71) / .012) ** 2) * (.6 + .4 * math.sin(s * 300))) * k ** 5
        y = wing * (.10 * k * k * (.4 + s) + .035 * math.sin(k * 4 + s * 7 + ph[2]) * k + .34 * s * s * (.5 - k) + .05 * math.sin(s * 11 + ph[3]) * k * k + .16 * max(0, s - .7) ** 2 * 9 * k)
        bow = -.10 * wing * math.sin(s * math.pi)
        return root + d * (.06 + s * length + .10 * wing * k * (1 - s)) + e * (bow - .03 + k * w * 1.20 * torn) + n * (y + lift)
    S = 1 - (1 - np.linspace(0, .998, 480)) ** 1.5
    K = np.linspace(0, 1, 150)
    # Veins, drawn into the surface: they leave the thick edge, bend back and fork to the torn margin.
    vein = np.zeros((len(S), len(K)))
    for j in range(46):
        s0, reach = -.30 + 1.10 * (j / 46) ** 1.05 + p.rng.uniform(-.006, .006), p.rng.uniform(.40, .52)
        main = s0 + reach * K ** .62 * (1 - .35 * K) + .006 * np.sin(K * 9 + j * 2.4) + .003 * np.sin(K * 23 + j)
        for c, k0, strong in ((0, 0, 1.0), (.085, .18, .7), (-.075, .42, .55), (.17, .55, .5), (-.14, .66, .4)):
            line, w = main + c * np.maximum(K - k0, 0), .0036 * (1 - .72 * K)
            vein = np.maximum(vein, strong * (1 - .35 * K) * (K >= k0) * np.exp(-((S[:, None] - line) / w) ** 2))
    rows = [[at(s, k, .0024 * vein[a, b]) for b, k in enumerate(K)] for a, s in enumerate(S)]
    base, edge, brown = lin("#d6c8a6"), lin("#efe6cc"), lin("#7d5f3e")
    cols = [[(base * (1 - k ** 3) + edge * k ** 3) * (1 - .5 * math.exp(-s * 9)) + brown * .5 * math.exp(-s * 9) for k in K] for s in S]
    cols = np.array(cols)
    blotch = np.array([[.5 + .25 * math.sin(s * 9 + k * 5 + ph[1]) + .25 * math.sin(s * 23 - k * 11 + ph[2]) * math.sin(k * 7) for k in K] for s in S])[..., None]
    cols = cols * (.80 + .34 * blotch) * (1 - blotch ** 4 * V(.02, .08, .14)) * (1 - np.clip(K[None, :, None] - .86, 0, 1) * V(1.2, 2.2, 3.4)) * (1 - vein[..., None] * V(.26, .36, .46))
    p.grid(rows, "wingskin", cols * tone * .72, closed=False, uvscale=(1, 1))
    # Front edge: a rib that thins to nothing.
    t = np.linspace(0, .995, 40)
    p.tube([at(s, 0) for s in t], (1 - t) ** .8 * .030 * big + .0012, "samara", lin("#a5814f") * tone, 8)
    # Seed: plump, ribbed, flattened where its twin broke off.
    seed = V(.135, .058, .084) * big
    p.blob(root + d * .055 * big + e * .012, seed, "husk", lin("#d0a467") * tone, 44, 28, .045, axes=M)
    for j in range(26):             # raised veins all round, gathered at both ends
        ang = j / 26 * math.tau + p.rng.normal(0, .05)
        q = []
        for u in np.linspace(.25, 2.9, 12):
            q.append(root + d * .055 * big + e * .012 + (d * -math.cos(u) * seed[0] + (n * math.cos(ang) * seed[1] + e * math.sin(ang) * seed[2]) * math.sin(u)) * (1.008 + .012 * math.sin(u * 5 + j * 2.1)))
        p.tube(q, .0062 * big * p.rng.uniform(.6, 1.2), "samara", lin("#c49a66") * tone, 6, ends=False)

