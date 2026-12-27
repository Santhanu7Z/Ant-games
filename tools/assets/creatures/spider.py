"""Wolf spider: deep chestnut velvet painted with cream bars and a cream racing
stripe, moss-green sheen in two great front eyes, and thick bristled legs."""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from creature_lib import *

FUR, CREAM, DARK = rgb("#7a3416"), rgb("#f0cd8a"), rgb("#1f0e0c")
RUST, JAW, SKIN_C = rgb("#c0561a"), rgb("#8f2412"), rgb("#6a3a22")
BLACK = rgb("#070404")
IRIS = lambda u, a, p: eye_paint(u, a, BLACK * .5, rgb("#07140d"), rgb("#3f8a2c"))
# The soft coat is drawn by creature_fur.gdshader; the last value is its length.
FURRY, VELVET, TRIM = (.10, .10, .05, .75), (.12, .25, .0, 1.0), (.10, .10, .05, .35)
rng = np.random.default_rng(7)
s, rig = Sculpt(), Rig()
rig.bone("root", None, (0, .80, 0), (0, .80, -.5))
rig.bone("front", "root", (0, .80, 0), (0, .80, -1.0))
rig.bone("abdomen", "root", (0, .82, .12), (0, .95, 1.5))


def bump(x, at, width):
    return math.exp(-((x - at) / width) ** 2)


def marble(p, scale, lo, hi):
    n = .65 * noise(p * scale + 3.0) + .35 * noise(p * scale * 2.3 + 8.0)
    return smooth((n - lo) / (hi - lo))


def head_col(u, a, p):
    """Cream stripe down the middle, dark either side, rust skirts edged in cream."""
    x, up = abs(p[0]), math.sin(a)
    width = .055 + .075 * smooth((u - .45) / .4) + .02 * noise(p * 14)
    c = lerp(DARK, FUR, .5 * marble(p, 7, .45, .65))
    c = lerp(c, RUST, smooth((.35 - up) / .25) * .8)
    c = lerp(c, CREAM, smooth((width - x) / .025) * (up > 0))
    return lerp(c, CREAM * .9, .85 * bump(up, .22 + .06 * noise(p * 9), .09))


def abdo_col(u, a, p):
    """Cream heart mark, then paired bars narrowing to the tail."""
    x, up = abs(p[0]), math.sin(a)
    n = .05 * (noise(p * 8) - .5)
    c = lerp(FUR, DARK, .55 * marble(p, 5, .4, .65))
    heart = smooth((.105 + n - x) / .025) * smooth((.46 - u) / .04) * smooth((u - .08) / .05)
    core = smooth((.045 + n * .5 - x) / .02) * smooth((.42 - u) / .04) * smooth((u - .13) / .05)
    bars = 0.0
    for k in range(5):
        at = .50 + k * .092 + x * .16
        bars = max(bars, bump(u, at, .020) * smooth((.40 - k * .055 - x) / .05) * smooth((x - .03) / .03))
    c = lerp(c, CREAM, min(1, (heart + bars) * (up > 0)))
    c = lerp(c, RUST, core * .9)
    c = lerp(c, RUST * .9, smooth((.30 - up) / .3) * (1 - .6 * marble(p, 11, .45, .6)))
    edge = -.30 + .55 * (noise(p * 5 + 2) - .5) + .40 * (noise(p * 17) - .5)  # broken, like a real coat
    c = lerp(c, CREAM * .65, smooth((edge - up) / .22))
    return lerp(c, DARK * 1.6, .7 * smooth((-.45 - up) / .3) * marble(p, 9, .56, .66))


def carapace(u, a):
    up, ca = max(0, math.sin(a)), abs(math.cos(a))
    k = 1 - .10 * bump(ca, 0, .10) * bump(u, .30, .10) * up       # the central pit
    for i in range(4):                                             # grooves running to each hip
        k -= .045 * bump(u, .16 + i * .17 - .05 * ca, .025) * smooth((ca - .25) / .2) * up
    return k + .04 * bump(u, .02, .04)


s.tube([(0, .80, .06), (0, .84, -.15), (0, .88, -.50), (0, .92, -.82), (0, .88, -1.06)],
       [(.25, .22), (.40, .29), (.47, .33), (.44, .32), (.30, .23)], "front", head_col, n=28, sides=40, power=2.3, warp=carapace, mask=FURRY)
s.tube([(0, .60, -.02), (0, .58, -.4), (0, .60, -.85)], [(.20, .10), (.27, .12), (.17, .10)], "front", SKIN_C, n=16, sides=24)
AC, AR = V(0, .95, .90), (.66, .58, .88)
s.blob(AC, AR, "abdomen", abdo_col, n=34, sides=44, axis=unit(V(0, .10, 1)), mask=VELVET,
       warp=lambda u, a: 1.0 + .16 * (u - .45) + .012 * math.sin(u * 40) * smooth((.2 - math.sin(a)) / .6) + .02 * noise(V(u * 9, math.cos(a) * 3, math.sin(a) * 3)))
s.tube([(0, .80, -.05), (0, .82, .22)], [.13, .15], "abdomen", SKIN_C, n=8, sides=18, mask=SKIN)
for x in (-.08, .08):  # spinnerets
    s.tube([V(x, .93, 1.68), V(x * 1.2, .95, 1.82), V(x * 1.5, .97, 1.93)], [.07, .055, .025], "abdomen", FUR, n=10, sides=12)


def on(centre, radii, low=-.2):
    def pick(r):
        while True:
            d = unit(r.normal(size=3))
            if d[1] > low:
                break
        rr = V(*radii)
        return centre + d * rr, unit(d / rr)
    return pick


def fur(pick, count, length, bone, paint, lean=(0, 0, .8), r=.0036):
    """Short hair that carries the painted pattern under it."""
    for _ in range(count):
        p, n = pick(rng)
        s.hairs(lambda _r: (p, n), 1, length, bone, paint(p, n), rng, r=r, lean=lean, droop=.5)


def abdo_hair(p, n):
    q = p - AC
    return abdo_col(np.clip(.5 + math.asin(np.clip(q[2] / AR[2], -1, 1)) / math.pi, 0, 1), math.atan2(n[1], n[0]), p) * 1.25


fur(on(AC + V(0, .02, .02), (AR[0] * .99, AR[1] * .99, AR[2] * .99), -.7), 260, .24, "abdomen", abdo_hair, r=.0045)
fur(on(V(0, .86, -.46), (.455, .325, .56), 0), 90, .18, "front", lambda p, n: head_col(.6, math.atan2(n[1], n[0]), p) * 1.2)


def around(a, b, r0, spread=1.0):
    d = unit(b - a)
    x = unit(np.cross(d, V(0, 1, .01)))
    y = np.cross(d, x)

    def pick(r):
        k, an = r.uniform(.04, .98), r.uniform(0, math.tau)
        n = x * math.cos(an) + y * math.sin(an)
        return lerp(a, b, k) + n * r0 * .95, n
    return pick


for side, tag in ((-1, "L"), (1, "R")):
    # Two great front eyes, two above looking up, four small in a row below.
    look_at = unit(V(side * .30, .02, -1))
    e = V(side * .165, .955, -1.085)
    s.blob(e - look_at * .045, (.178, .172, .12), "front", DARK, axis=look_at, sides=28, n=14, mask=TRIM)
    s.blob(e + look_at * .012, (.150, .150, .135), "front", IRIS, axis=look_at, sides=36, n=30, mat=EYE)
    up_at = unit(V(side * .8, .75, -.35))
    q = V(side * .285, 1.165, -.80)
    s.blob(q - up_at * .03, (.125, .125, .09), "front", DARK, axis=up_at, sides=22, n=12, mask=TRIM)
    s.blob(q + up_at * .012, (.102, .102, .095), "front", IRIS, axis=up_at, sides=28, n=24, mat=EYE)
    for x, y, z in ((.062, .775, -1.185), (.185, .782, -1.165)):
        s.blob(V(side * x, y, z), (.046, .046, .046), "front", BLACK, sides=16, n=12, mat=EYE)
    # Heavy brow of stiff cream hair gives it an expression.
    s.tube([e + V(-side * .15, .06, -.05), e + V(-side * .02, .165, -.075), e + V(side * .16, .16, .02)], [.03, .055, .03], "front", lerp(DARK, FUR, .5), n=16, sides=14, mask=FURRY)
    s.hairs(lambda r: (e + V(side * r.uniform(-.13, .15), .17, -.06), V(0, .8, -.5)), 46, .13, "front", CREAM * .9, rng, r=.004, lean=(side * .2, .3, .1), droop=0)
    # Swollen brick-red jaws and long wet fangs.
    j0, j1 = V(side * .13, .74, -1.04), V(side * .145, .36, -1.22)
    rig.bone("jaw" + tag, "front", j0, j1)
    s.tube([j0, V(side * .155, .60, -1.20), V(side * .155, .46, -1.24), j1], [.13, .165, .145, .10], "jaw" + tag,
           lambda u, a, p: lerp(lerp(JAW * .75, RUST * .75, bump(u, .16, .10) * marble(p, 12, .42, .62)), BLACK * 1.6, smooth((u - .36 + .25 * (noise(p * 14) - .5)) / .25)), n=24, sides=28, mask=lambda u, a, p: (.2, .5, .6, .6 * smooth((.80 - u) / .3)))
    s.hairs(on(V(side * .15, .56, -1.17), (.15, .20, .15), -.9), 40, .14, "jaw" + tag, RUST * .9, rng, lean=(0, -.4, -.2))
    rig.bone("fang" + tag, "jaw" + tag, j1, j1 + V(-side * .06, -.22, .06))
    s.tube([j1 + V(0, .03, -.01), j1 + V(side * .02, -.12, -.075), j1 + V(side * .01, -.25, -.06), j1 + V(-side * .02, -.36, .02), j1 + V(-side * .05, -.42, .13)], [.070, .060, .046, .028, .008], "fang" + tag,
           lambda u, an, p: lerp(BLACK * 1.6, BLACK, smooth(u / .4)), n=20, sides=16, cap=1.2, mask=HORN)
    # Feelers with cream clubs.
    a, b, c = V(side * .24, .70, -.98), V(side * .40, .88, -1.38), V(side * .33, .42, -1.68)
    rig.bone("palp" + tag, "front", a, b)
    rig.bone("palpb" + tag, "palp" + tag, b, c)
    s.segment([a, lerp(a, b, .5) + V(0, .02, 0), b], [.075, .085, .072], "palp" + tag, FUR, skin=SKIN_C, sides=18, mask=FURRY)
    s.segment([b, lerp(b, c, .5), lerp(b, c, .96)], [.064, .070, .088], "palpb" + tag, lambda u, an, p: lerp(FUR, CREAM * .8, smooth((u - .5) / .2)), skin=SKIN_C, sides=18, mask=FURRY)
    s.hairs(around(a, b, .08), 16, .11, "palp" + tag, FUR * 1.3, rng, lean=(0, -.2, -.3))
    s.hairs(around(b, c, .075), 18, .11, "palpb" + tag, lerp(FUR, CREAM, .3), rng, lean=(0, -.3, -.2))

feet = [(1.26, -2.06, 1.46), (1.92, -.98, 1.45), (1.96, .55, 1.40), (1.46, 2.12, 1.55)]
hips = [-.86, -.62, -.36, -.12]


def worn(u, an, p):
    """Coat that thins to skin in ragged patches where the legs bend."""
    bare = smooth((abs(u - .5) - .24) / .2) * marble(p, 8, .50, .60)
    return (.10, .10, .05, .75 * (1 - .8 * bare) * (.8 + .4 * noise(p * 6)))


def leg_paint(u, an, p):
    ring = max(bump(u, .30, .07), bump(u, .62, .07)) * smooth((.55 + .3 * noise(p * 12) - abs(math.cos(an)) * .2) / .3)
    c = lerp(lerp(FUR, RUST, .35), DARK, .9 * max(bump(u, .46, .07), bump(u, .84, .10), bump(u, .10, .06)))
    return lerp(c, CREAM, .9 * ring)


for i in range(4):
    fx, fz, high = feet[i]
    for side, tag in ((-1, "L"), (1, "R")):
        hip, foot = V(side * .36, .70, hips[i]), V(side * fx, 0, fz)
        knee = lerp(hip, foot, .40) * V(1, 0, 1) + V(0, high, 0)
        ankle = lerp(hip, foot, .80) * V(1, 0, 1) + V(0, .46, 0)
        name = "leg%s%d" % (tag, i)
        rig.leg(name, "front", hip, knee, ankle, foot, (0.5 if (i + (side > 0)) % 2 else 0.0) + (0, .06, .03, .09)[i])
        out = unit((foot - hip) * V(1, 0, 1))
        s.tube([V(side * .14, .60, hips[i]), V(side * .28, .64, hips[i]), hip + out * .06 + V(0, .03, 0)], [.14, .16, .125], "front", lerp(FUR, DARK, .4), n=12, sides=20, mask=FURRY)
        k1, k2, k3 = lerp(hip, knee, .82), lerp(knee, ankle, .52), lerp(ankle, foot, .55)
        s.segment([hip, lerp(hip, k1, .45) + V(0, .05, 0), k1], [.118, .165, .118], name + "a", leg_paint, skin=SKIN_C, sides=16, n=9, lip=.0, start=.86, mask=worn)
        s.segment([k1 - unit(k1 - hip) * .02, lerp(k1, knee, .6) + V(0, .02, 0), knee], [.112, .125, .10], name + "a", lerp(FUR, DARK, .5), skin=SKIN_C, sides=15, n=6, lip=.0, start=.86, mask=FURRY)
        s.segment([knee, lerp(knee, k2, .5) + out * .02, k2], [.100, .118, .092], name + "b", leg_paint, skin=SKIN_C, sides=15, n=9, lip=.0, start=.86, mask=worn)
        s.segment([k2, lerp(k2, ankle, .5), ankle], [.086, .082, .068], name + "b", leg_paint, skin=SKIN_C, sides=14, n=9, lip=.0, start=.86, mask=worn)
        s.segment([ankle, lerp(ankle, k3, .5), k3], [.064, .056, .048], name + "c", leg_paint, skin=SKIN_C, sides=16, n=8, lip=.0, start=.84, mask=worn)
        s.segment([k3, foot + V(0, .05, 0)], [.046, .036], name + "c", DARK * 1.3, skin=SKIN_C, sides=14, n=6, lip=.0, start=.84, mask=TRIM)
        for q, r0, b, ax, c in ((k1, .116, "a", knee - hip, FUR), (knee, .108, "a", k2 - k1, lerp(FUR, DARK, .5)), (k2, .092, "b", ankle - knee, DARK), (ankle, .068, "b", k3 - k2, DARK)):
            s.blob(q, (r0, r0, r0 * 1.15), name + b, c, axis=unit(ax), sides=14, n=10, mask=FURRY)  # no gaps in the bends
        across = np.cross(out, V(0, 1, 0))
        for c in (-1, 1):
            q = foot + V(0, .05, 0)
            s.tube([q, q + out * .06 + across * c * .03 + V(0, .015, 0), q + out * .12 + across * c * .045 + V(0, -.045, 0)], [.020, .016, .005], name + "c", BLACK * 2, n=6, sides=6, cap=1, mask=HORN)
        for q0, q1, r0, bone, count, size in ((hip, k1, .135, "a", 16, .19), (k1, knee, .105, "a", 7, .18), (knee, k2, .10, "b", 14, .20), (k2, ankle, .075, "b", 16, .20), (ankle, k3, .053, "c", 12, .15), (k3, foot, .036, "c", 10, .09)):
            fur(around(q0, q1, r0), count, size, name + bone,
                lambda p, n, q0=q0, L=np.linalg.norm(q1 - q0): leg_paint(np.linalg.norm(p - q0) / L, math.pi / 2, p) * 1.3,
                lean=tuple(unit(q1 - q0) * .7), r=.0034)
        for q, bone in ((lerp(knee, k2, .5), "b"), (lerp(k2, ankle, .5), "b"), (k3, "c")):  # long stiff spines
            for c in (-1, 1):
                s.spike(q, q + across * c * .17 + out * .07 + V(0, -.02, 0), .011, name + bone, DARK, sides=5)


def face(p, t, open_=0.0, palps=0.0, bare=0.0):
    """open_ swings the jaws forward to bite; bare hangs them down and apart, fangs in profile."""
    w = math.tau * t
    for side, tag in ((-1, "L"), (1, "R")):
        p.turn("jaw" + tag, x=open_ * .55 - bare * .62, y=-side * open_ * .22, z=side * bare * .42)
        p.turn("fang" + tag, x=open_ * .9, y=-side * bare * 1.3, z=side * bare * .55)
        p.turn("palp" + tag, y=-side * bare * .5, x=palps + .10 * math.sin(2 * w + side))
        p.turn("palpb" + tag, x=palps * .5 + .14 * math.sin(3 * w + side * 1.4))


def shift_feet(p, dx=0, dy=0, dz=0):
    for leg in rig.legs:
        p.feet[leg["name"]] = p.feet.get(leg["name"], leg["joints"][3]) + V(dx, dy, dz)


def idle(p, t):
    w = math.tau * t
    p.turn("root", move=(0, .02 * math.sin(w), 0))
    p.turn("abdomen", x=.035 * math.sin(w + 1))
    face(p, t, .05, .05)
    # One front leg tests the ground now and then.
    k = math.sin(math.pi * keys(t, (.5, 0), (.75, 1)))
    p.feet["legL0"] = rig.legs[0]["joints"][3] + V(.05 * k, .30 * k, -.12 * k)


def walk(stride, lift, duty, bob, low=0.0):
    def f(p, t):
        w = math.tau * t
        gait(rig, p, t, stride, lift, duty, lateral=.15)
        p.turn("root", x=.02 * math.sin(2 * w), z=.035 * math.sin(w), move=(.025 * math.sin(w), bob * math.sin(2 * w) - low, 0))
        p.turn("abdomen", x=.03 * math.sin(2 * w + 1), y=.06 * math.sin(w))
        face(p, t, .1, .1)
    return f


def threat(p, t):
    w = math.tau * t
    p.turn("root", x=.34, move=(0, .20 + .02 * math.sin(2 * w), .18))
    face(p, t, .10 + .08 * math.sin(4 * w), .25, 1.0 + .12 * math.sin(4 * w + 1))
    for leg in rig.legs:  # front legs held high
        i = int(leg["name"][-1])
        x = math.copysign(1, leg["joints"][3][0])
        if i == 0:
            p.feet[leg["name"]] = V(x * (1.25 + .05 * math.sin(3 * w)), 2.35 + .12 * math.sin(3 * w + x), -1.55)
        elif i == 1:
            p.feet[leg["name"]] = V(x * 1.95, .95 + .08 * math.sin(3 * w), -1.35)


def windup(p, t):
    k = smooth(t / .5)
    shake = math.sin(t * 70) * smooth((t - .45) / .3)
    p.turn("root", x=.34 * (1 - k) + .10 * k, y=.015 * shake, move=(.012 * shake, .20 * (1 - k) - .40 * k, .18 + .35 * k))
    p.turn("abdomen", x=.25 * k + .02 * shake)
    face(p, t, .10 + .50 * k, .25 * (1 - k), 1 - k)
    for leg in rig.legs:
        i, x = int(leg["name"][-1]), math.copysign(1, leg["joints"][3][0])
        if i < 2:
            up = V(x * 1.25, 2.35, -1.55) if i == 0 else V(x * 1.95, .95, -1.35)
            p.feet[leg["name"]] = lerp(up, leg["joints"][3] + V(0, 0, .35), k)


def pounce(p, t):
    """Leap: lands at t = .62. Forward travel comes from the game."""
    air = min(1, t / .62)
    arc = math.sin(math.pi * air)
    land = smooth((t - .62) / .1) * (1 - smooth((t - .72) / .28))
    push = 1 - smooth(t / .12)
    p.turn("root", x=.10 * push + .38 * math.sin(math.pi * min(1, air * 1.1)) * (1 - air) * 2 - .20 * land, move=(0, -.40 * push + 1.05 * arc - .26 * land, .53 * push - .25 * land))
    p.turn("abdomen", x=.25 * push - .35 * arc)
    face(p, t, 1.25 * smooth(t / .15) * (1 - .8 * smooth((t - .62) / .2)), .5 * arc)
    for leg in rig.legs:
        i, x = int(leg["name"][-1]), math.copysign(1, leg["joints"][3][0])
        reach = V(-x * .35, 1.35, -.45) if i < 2 else V(-x * .45, .55, .55)
        p.feet[leg["name"]] = leg["joints"][3] + reach * arc + V(-x * .30, 0, -.15) * land * (i < 2)


def recover(p, t):
    k = 1 - smooth(t)
    sag = math.sin(math.pi * t)
    p.turn("root", x=.05 * sag, z=.04 * math.sin(t * 14) * k, move=(0, -.24 * sag, 0))
    p.turn("abdomen", x=-.16 * sag)
    face(p, t, .3 * k, -.2 * sag)


def hurt(p, t):
    k = keys(t, (0, 0), (.2, 1), (1, 0))
    p.turn("root", x=.22 * k, y=-.2 * k, z=-.14 * k, move=(0, -.14 * k, .34 * k))
    face(p, t, .9 * k, .8 * k)
    p.feet["legR0"] = rig.legs[1]["joints"][3] + V(-.2 * k, .7 * k, .4 * k)
    p.feet["legL0"] = rig.legs[0]["joints"][3] + V(.2 * k, .5 * k, .4 * k)


def stagger(p, t):
    k = keys(t, (0, 0), (.1, 1), (.8, .8), (1, 0))
    p.turn("root", x=-.10 * k, z=.10 * math.sin(t * 24) * k, move=(0, -.46 * k, .08 * k))
    p.turn("abdomen", x=-.12 * k)
    face(p, t, .5 * k, -.4 * k)
    for leg in rig.legs:
        p.feet[leg["name"]] = leg["joints"][3] * V(1 + .16 * k, 1, 1 + .1 * k)


def death(p, t):
    """Rolls on its back and the legs fold in."""
    hop = math.sin(math.pi * min(1, t / .5))
    roll = smooth(t / .5)
    fold = smooth((t - .35) / .5)
    slump = smooth((t - .45) / .3)
    # Front end propped a little, so the face and its dead eyes clear the soil.
    p.turn("root", x=.16 * slump, z=(math.pi - .34 * slump) * roll, move=(.7 * roll, .55 * hop - .10 * roll, 0))
    p.turn("abdomen", x=-.04 * slump, y=.16 * slump)
    face(p, t, .6 * (1 - fold) - .12 * slump, -.5 * slump, .18 * slump)
    d = p.delta("root")
    turn = d.to_3x3()
    for leg in rig.legs:
        x = math.copysign(1, leg["joints"][3][0])
        i = int(leg["name"][-1])
        rest = np.array(d @ Vector(leg["joints"][3]))
        lively = V(0, .12 * math.sin(t * 40 + i * 2 + x), 0) * (1 - fold) * roll
        p.feet[leg["name"]] = lerp(leg["joints"][3], rest, roll) + lively
        # Curled like a loose hand: knees out, each leg its own height, none through another. One falls open.
        late = smooth((t - .32 - .05 * ((3 * i + 2 * (x > 0)) % 5)) / .42)
        ankle, toe, pole = CURL[leg["name"]]
        p.folds[leg["name"]] = (np.array(d @ Vector(ankle)), np.array(turn @ Vector(toe)), late)
        p.poles[leg["name"]] = lerp(V(0, 1, 0), np.array(turn @ Vector(pole)), late)


# In the body's own frame, belly at -y: ankle, toe direction, knee direction.
CURL = {
    "legL0": (V(-1.30, 0.03, -1.55), V(0.47, 0.54, -0.40), V(-0.96, -0.43, -0.55)),
    "legR0": (V(1.34, 0.16, -1.33), V(-0.29, 0.63, -0.68), V(0.98, -0.66, -0.52)),
    "legL1": (V(-0.75, -0.30, -0.95), V(0.90, 0.40, -0.20), V(-1.00, -0.80, -0.20)),
    "legR1": (V(0.60, -0.45, -0.80), V(-0.80, 0.50, 0.00), V(1.00, -0.70, -0.10)),
    "legL2": (V(-0.52, -0.45, -0.09), V(0.94, 0.30, 0.10), V(-0.97, -0.77, 0.21)),
    "legR2": (V(0.81, -0.20, 0.04), V(-0.73, 0.63, 0.30), V(1.08, -0.62, 0.32)),
    "legL3": (V(-0.83, -0.20, 0.71), V(0.56, 0.51, 0.68), V(-1.06, -0.56, 0.73)),
    "legR3": (V(1.47, 1.69, 1.16), V(0.70, 0.32, 0.60), V(1.21, -0.43, 0.39)),
}

build("spider", s, rig, {
    "idle": (3.2, 1, idle), "walk": (.74, 1, walk(.85, .30, .61, .015)), "run": (.40, 1, walk(1.25, .38, .56, .03, .08)),
    "threat": (1.5, 1, threat), "windup": (.75, 0, windup), "strike": (.55, 0, pounce), "recover": (1.0, 0, recover),
    "hurt": (.4, 0, hurt), "stagger": (1.3, 0, stagger), "death": (1.3, 0, death)}, look=dict(granule=34.0, relief=.008, dark=(.012, .006, .006, 1), warm=(.55, .28, .10, 1), edge=.15, dust=.04))
