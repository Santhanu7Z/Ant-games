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
        cols.append([base * (1 - min(ch, .93))] * 8)
    p.grid(rows, "matchwood", np.array(cols), uvscale=(1, 1.2), vlen=np.array([0, .012, .2, .4, .6, .75, .87, .95, 1.0]) * L)
    p.cap(rows[0], "matchwood", base * 1.05, flip=True)
    M = np.stack([u, ax, -w], 1)
    hc = lin("#2a221e") if burnt else head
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
    prof = [(-.050, .001), (-.050, r * .50), (-.052, r * .76), (-.060, r * .82), (-.062, r * .90), (-.054, r * .955), (-.040, r * .985), (-.020, r), (.018, r),
            (.040, r * .985), (.058, r * .955), (.070, r * .915), (.073, r * .87), (.068, r * .825), (.054, r * .785), (.040, r * .755), (.033, r * .70), (.031, r * .55), (.030, r * .30), (.034, .001)]
    p.lathe(prof, "button", sides=96, chips=(13, .085), chipcolor=(1.5, 1.42, 1.3), tile=.62)
    # Dirt stays where a rolling button cannot shed it: the groove inside the
    # rim, round the holes, and a worn line on the tread.
    out = []
    for v, f, u, m, c in p.chunks:
        q = np.linalg.norm(v[:, 1:], axis=1)
        a = np.arctan2(v[:, 1], v[:, 2])
        patchy = np.clip(.72 + .3 * np.sin(a * 5 + 1) + .2 * np.sin(a * 13), 0, 1)
        front = v[:, 0] > 0
        k = np.exp(-((q - r * .735) / (r * .040)) ** 2) * front * .75 * patchy
        k = np.maximum(k, (q > r * .97) * np.exp(-((v[:, 0] - .002) / .016) ** 2) * .42 * patchy)
        o = r * .41
        near = np.min([np.hypot(v[:, 1] - y * o, v[:, 2] - z * o) for y in (-1, 1) for z in (-1, 1)], axis=0)
        k = np.maximum(k, np.clip(1.5 - near / .062, 0, 1) * .6)
        out.append((v, f, u, m, c * (1 - k[:, None]) + lin("#6e5136") * k[:, None]))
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
            p.cord(path, .0215, (1, 1, 1), 60)


def cap_wheel(p, r=.36):
    flute = lambda amp: (lambda t, i: 1 + amp[i] * math.cos(21 * t))
    prof = [(.095, .001), (.098, r * .50), (.092, r * .74), (.072, r * .85), (.030, r * .905), (-.020, r * .94), (-.062, r * .985), (-.082, r * .995), (-.084, r * .955)]
    amp = [0, 0, 0, .004, .018, .036, .058, .062, .058]
    # Worn paint: bare metal shows on ridges and rim.
    red, bare = lin("#c4472e"), lin("#d8c3a0")
    rows = []
    N = 84
    a = np.arange(N) / N * math.tau
    cols = []
    for i, (x, rr) in enumerate(prof):
        k = 1 + amp[i] * np.cos(21 * a)
        rows.append(np.stack([np.full(N, x), rr * k * np.cos(a), rr * k * np.sin(a)], 1))
        wear = np.clip((np.cos(21 * a) - .35) * 1.6, 0, 1) * (i / 8) + (i >= 7) * .8
        wear = np.clip(wear, 0, 1)[:, None]
        cols.append(red * (1 - wear) + bare * wear)
    p.grid(rows, "cappaint", np.array(cols), uvscale=(3, 1), flip=True)
    # Liner side: cork-coloured dish with a twig hub.
    inner = [np.stack([np.full(N, x), rr * (1 + am * np.cos(21 * a)) * np.cos(a), rr * (1 + am * np.cos(21 * a)) * np.sin(a)], 1)
             for x, rr, am in ((-.084, r * .955, .058), (-.02, r * .90, .03), (.04, r * .84, 0), (.055, r * .70, 0), (.055, .001, 0))]
    p.grid(inner, "cappaint", lin("#c9b99a"), uvscale=(3, 1), flip=True)
    p.soil((0, 0, 0), r * .93, r * 1.08)
    # Raised cream ring and daisy on the face.
    p.lathe([(.090, r * .70), (.104, r * .69), (.104, r * .63), (.092, r * .62)], "button", color=lin("#f1dfb6"), sides=40)
    for i in range(7):
        t = i / 7 * math.tau
        M = np.stack([V(1, 0, 0), V(0, math.cos(t), math.sin(t)), V(0, -math.sin(t), math.cos(t))], 1)
        p.blob(V(.100, math.cos(t) * r * .33, math.sin(t) * r * .33), V(.011, r * .19, r * .10), "button", lin("#f7ebce"), 10, 6, axes=M)
    p.blob(V(.103, 0, 0), V(.022, r * .12, r * .12), "button", lin("#e0a02c"), 12, 6)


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
    rib = lambda th, i: 1 - (.055 * np.clip(.5 - .9 * np.cos(th * n), 0, 1) if 3 <= i <= 8 else 0)
    h = w / 2
    prof = [(-h, .001), (-h, r * .78), (-h * 1.0, r * .93), (-h * .94, r), (-h * .86, r), (-h * .3, r * .985), (h * .3, r * .97), (h * .74, r * .955), (h * .84, r * .95), (h * .95, r * .90), (h, r * .80), (h * .97, r * .60), (h * .92, r * .57), (h * .92, .001)]
    c = lin("#7db4d8")
    p.lathe(prof, "plastic", color=c, sides=n * 6, radial=rib, tile=.6)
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
    """Maple key: plump seed and a veined papery wing."""
    d, n = unit(np.asarray(direction, float)), unit(np.asarray(normal, float))
    e = np.cross(n, d)
    M = np.stack([d, n, -e], 1)
    p.blob(np.asarray(root, float) + d * .06, V(.115, .058, .080), "samara", lin("#c58a4c") * tone, 12, 8, .05, axes=M)
    rows, rows2, cols = [], [], []
    for i, s in enumerate(1 - (1 - np.linspace(0, 1, 30)) ** 1.7):
        w = wing * (math.sin(min(1, s * 1.15 + .12) * math.pi * .62) ** 1.2) * (1 if s < .66 else math.sqrt(max(.0, 1 - ((s - .66) / .345) ** 2)))
        r = []
        for k in np.linspace(0, 1, 9):
            y = .016 * math.sin(k * 9 + s * 3) * k + .09 * k * s + .012 * math.sin(k * 5 - s * 26) * k
            r.append(np.asarray(root, float) + d * (.10 + s * length) + e * (-.045 + k * w * 1.15) + n * y)
        rows.append(np.array(r) + n * .006)
        rows2.append(np.array(r) - n * .006)
        cols.append([lin("#ffffff") * tone * (1.0 - .20 * (1 - k) - .12 * max(0, math.sin((s - k * .5) * 34)) ** 4) for k in np.linspace(0, 1, 9)])
    p.grid(rows, "samara", np.array(cols), closed=False, uvscale=(1, 1))
    p.tube([np.asarray(root, float) + d * t + e * -.045 + n * .004 for t in np.linspace(.08, .10 + length * .97, 8)], np.linspace(.026, .010, 8), "samara", lin("#b67c42") * tone, 6)
