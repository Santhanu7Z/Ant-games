"""Garden centipede: wet blue-black plates banded in orange, a glowing red head,
yellow legs that ripple in waves, and venom claws folded under the jaw.
The origin is under the first segment; the body trails behind it."""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from creature_lib import *
from creature_lib import _hash

BACK, SHEEN, BAND = rgb("#10222b"), rgb("#1f5a5c"), rgb("#e0611a")
HEAD, LEG, TIP = rgb("#c22d12"), rgb("#f0a21e"), rgb("#7a1610")
SKIN_C, BLACK = rgb("#b98a62"), rgb("#080505")
IRIS = lambda u, a, p: eye_paint(u, a, BLACK * .5, rgb("#120404"), rgb("#a8760e"))
rng = np.random.default_rng(23)
s, rig = Sculpt(), Rig()
COUNT, STEP, HIGH = 17, .335, .40


def bump(x, at, width):
    return math.exp(-((x - at) / width) ** 2)


def marble(p, scale, lo, hi):
    n = .65 * noise(p * scale + 3.0) + .35 * noise(p * scale * 2.3 + 8.0)
    return smooth((n - lo) / (hi - lo))


def girth(i):
    k = i / (COUNT - 1)
    return .47 * (.86 + .22 * math.sin(math.pi * min(1, k * 1.15)) - .22 * k ** 3)


rig.bone("root", None, (0, HIGH, .05), (0, HIGH, -.2))
for i in range(COUNT):
    z = i * STEP
    rig.bone("seg%d" % i, "root" if i == 0 else "seg%d" % (i - 1), (0, HIGH, z), (0, HIGH, z + STEP))


def plate(i):
    def paint(u, a, p):
        top, x = max(0.0, math.sin(a)), abs(math.cos(a))
        c = lerp(BACK, SHEEN, .85 * marble(p, 5, .42, .66) * top)
        c = lerp(c, rgb("#d9b45a"), .75 * marble(p + 9, 13, .60, .66) * top * smooth((x - .30) / .2))   # pale freckles
        c = lerp(c, SHEEN * 1.5, .6 * bump(x, .34, .05) * top)
        band = smooth((u - .70) / .07) * smooth((.985 - u) / .03)
        edge = smooth((x - .80) / .09) * smooth((math.sin(a) + .45) / .3)
        c = lerp(c, BAND, min(1, band + edge) * (1 - .55 * marble(p, 11, .5, .62)))
        return lerp(c, lerp(SKIN_C, BAND, .35) * (1 - .45 * bump(u, .75, .06)), smooth((-.35 - math.sin(a)) / .3))
    return paint


for i in range(COUNT):
    z, w = i * STEP, girth(i)
    h = w * .46
    bone = "seg%d" % i
    long = STEP * (1.0 if i % 2 else 1.08)

    def ridged(u, a, i=i):
        top, ca = max(0.0, math.sin(a)), math.cos(a)
        k = 1 + .045 * bump(u, .92, .05) - .03 * bump(u, .80, .05)
        k -= .07 * bump(abs(ca), .34, .035) * top * smooth((u - .1) / .1)   # twin furrows
        k += .05 * bump(abs(ca), .93, .06) * smooth((.6 - abs(math.sin(a))) / .4)  # rolled side margin
        k -= .022 * bump((u * 7 + i * .3) % 1, .5, .16) * smooth((abs(ca) - .42) / .2) * top   # wrinkles beside the furrows
        return k + .010 * math.sin(a * 17 + i * 2) * bump(u, .5, .4)
    s.blob(V(0, HIGH - .01, z + STEP * .98), (w * .80, h * .82, STEP * .42), bone, SKIN_C * .55, sides=22, n=8, mask=SKIN)
    s.tube([(0, HIGH - .022, z - .075), (0, HIGH + .004, z + STEP * .45), (0, HIGH + .022, z + long)],
           [(w * .86, h * .86), (w * 1.0, h), (w * .97, h * 1.05)], bone, plate(i), n=13, sides=38, cap=.14, power=2.5, warp=ridged, mask=(.05, .9, .6))
    def sternum(u, a, p):
        ca = abs(math.cos(a))
        c = lerp(lerp(BAND, SKIN_C, .55), TIP * .9, .45 * marble(p, 12, .48, .66))
        c = lerp(c, rgb("#e8c27a"), .5 * marble(p + 5, 21, .56, .68))
        return c * (1 - .50 * bump(ca, 0, .09) - .45 * bump(ca, .55, .06) - .55 * smooth((u - .80) / .12) - .35 * bump(u, .06, .06))
    s.tube([(0, HIGH - h * .80, z - .045), (0, HIGH - h * .86, z + STEP * .45), (0, HIGH - h * .93, z + STEP * .86), (0, HIGH - h * .80, z + STEP * .93)],
           [(w * .44, .040), (w * .68, .068), (w * .72, .076), (w * .50, .030)], bone, sternum, n=15, sides=30, power=2.7, cap=.35, mask=(.15, .65, .9),
           warp=lambda u, a: 1 - .09 * bump(abs(math.cos(a)), 0, .10) - .07 * bump(abs(math.cos(a)), .55, .08) - .06 * bump(u, .60, .04) + .025 * math.sin(a * 23) * bump(u, .5, .3))
    for side in (-1, 1):  # side plates that carry the hips
        s.blob(V(side * w * .70, HIGH - h * .66, z + STEP * .45), (w * .17, .060, STEP * .30), bone, TIP * .75, sides=16, n=9, mask=(.3, .7, .85))
    for side in (-1, 1):  # breathing pores
        s.bead(V(side * w * .955, HIGH - .045, z + STEP * .5), V(side, -.1, 0), .030, bone, TIP, mask=HORN)

s.detail = .8
# Legs: one pair to a segment; the last pair trails as long hooked feelers.
for i in range(COUNT):
    z, w, bone = i * STEP + STEP * .45, girth(i), "seg%d" % i
    last = i == COUNT - 1
    for side, tag in ((-1, "L"), (1, "R")):
        k = i / (COUNT - 1)
        reach = .66 + .12 * math.sin(math.pi * k) + .10 * k
        hip = V(side * w * .80, HIGH - .06, z)
        foot = V(side * (w + reach * (.86 + .28 * _hash(i, side, 3))), 0, z - .16 + .50 * k + .30 * (_hash(i, side, 7) - .5))
        if last:
            foot = V(side * .50, .03, z + 1.35)
        knee = lerp(hip, foot, .42) * V(1, 0, 1) + V(0, (.56 + .12 * _hash(i, side, 5)) if not last else .52, 0)
        ankle = lerp(hip, foot, .80) * V(1, 0, 1) + V(0, .20, 0)
        name = "leg%s%d" % (tag, i)
        # Waves run forward along the body; the two sides are half a step apart.
        rig.leg(name, bone, hip, knee, ankle, foot, (i * .145 + (.5 if side > 0 else 0)) % 1.0)
        fat = 1.35 if last else 1.0

        def paint(u, an, p, last=last):
            c = lerp(LEG, BAND, .50 * max(0, math.sin(an)) + .30 * marble(p, 9, .45, .6))
            c = lerp(c, TIP, .55 * marble(p + 4, 16, .56, .66) + .45 * bump(u, .72, .05))
            return lerp(c, TIP, max(smooth((u - .80) / .12), .8 * bump(u, .06, .06)) if not last else smooth((u - .3) / .5))
        def cuff(q, along, rad, b, tint):
            """A short collar that overlaps the next segment."""
            along = unit(along)
            s.tube([q - along * .050, q - along * .005, q + along * .030], [(rad * .86, rad * .74), (rad * 1.13, rad * .98), (rad * .80, rad * .70)],
                   b, lambda u, an, p: lerp(tint, BLACK * 2, .35 + .65 * smooth((u - .55) / .3)), n=9, sides=13, cap=.2, mask=(.4, .5, .9))
        s.blob(hip, (.080, .072, .080), bone, TIP * .8, sides=12, n=7, mask=SKIN)
        s.segment([hip, lerp(hip, knee, .5) + V(0, .02, 0), knee], [(.082 * fat, .066 * fat), (.078 * fat, .060 * fat), (.050 * fat, .040 * fat)], name + "a", paint, skin=TIP * .8, sides=13, n=5, lip=.06, ridges=(math.pi / 2,), mask=(.25, .9, .45))
        s.segment([knee, lerp(knee, ankle, .4), ankle], [(.056 * fat, .046 * fat), (.047 * fat, .038 * fat), (.031 * fat, .026 * fat)], name + "b", paint, skin=TIP * .8, sides=11, n=5, lip=.06, ridges=(math.pi / 2,), mask=(.25, .9, .45))
        s.tube([ankle, lerp(ankle, foot, .55) + V(side * .02, .02, 0), foot + V(0, .01, 0)], [(.033 * fat, .028 * fat), (.022 * fat, .019 * fat), (.005, .005)], name + "c", lambda u, an, p: lerp(TIP, BLACK * 2, smooth(u * 1.4)), n=11, sides=9, cap=1, mask=(.3, .2, .95))
        cuff(knee, knee - hip, .056 * fat, name + "a", lerp(LEG, TIP, .6))
        cuff(ankle, ankle - knee, .036 * fat, name + "b", lerp(LEG, TIP, .7))
        for q, r0, b in ((knee, .042, "b"), (ankle, .028, "c")):  # soft membrane closes the bends
            s.blob(q, (r0 * fat, r0 * fat, r0 * fat), name + b, lerp(TIP, BLACK, .4), sides=10, n=6, mask=SKIN)
        for a0, b0, rad, b in ((hip, knee, .058, "a"), (knee, ankle, .040, "b"), (ankle, foot, .022, "c")):
            def pick(g, a0=a0, b0=b0, rad=rad * fat):
                q, d = lerp(a0, b0, g.uniform(.15, .95)), unit(b0 - a0)
                n = g.normal(size=3)
                n = unit(n - d * np.dot(n, d))
                return q + n * rad * .8, unit(n + d * .8)
            s.hairs(pick, 9, .055, name + b, lerp(TIP, BAND, .5) * .8, rng, r=.0024, lean=(0, 0, 0), droop=.1)
        d = unit(knee - hip)
        for q, b in ((knee, "b"), (ankle, "c")):
            s.spike(q + V(0, -.02, 0), q + V(side * .05, -.11, .02), .012, name + b, BLACK * 3, sides=5)

# Head: a broad glossy shield, wide-set eye clusters, beaded feelers, venom claws.
NECK = V(0, HIGH + .01, -.04)
rig.bone("head", "seg0", NECK, NECK + V(0, 0, -.6))


def skull(u, a):
    top, ca = max(0.0, math.sin(a)), math.cos(a)
    k = 1 - .10 * bump(ca, 0, .08) * top * smooth((.75 - u) / .3)
    k += .10 * bump(abs(ca), .62, .14) * bump(u, .30, .16) * top     # brows
    k -= .06 * bump(u, .62 + .1 * abs(ca), .04) * top
    k += .05 * bump(u, .95, .04)
    at = V(math.cos(a) * 5.0, math.sin(a) * 5.0, u * 11)
    k -= .075 * smooth((noise(at) - .56) / .12) * top           # pits
    return k + .018 * (noise(at * 2.6 + 4) - .5) * 2 * top      # worn grain


def head_paint(u, a, p):
    top = max(0.0, math.sin(a))
    c = lerp(HEAD, TIP * .8, .85 * marble(p, 6, .42, .60) * top)
    c = lerp(c, BACK * 1.2, .75 * smooth((.62 - abs(math.cos(a)) - .3 * noise(p * 7)) / .25) * top * smooth((.80 - u) / .3))  # the back's blue-black runs onto the shield
    c = lerp(c, rgb("#d9b45a"), .6 * marble(p + 9, 15, .62, .68) * top)
    c = lerp(c, BAND, .8 * bump(u, .95, .05) + .55 * bump(abs(math.cos(a)), 1, .16))
    c = lerp(c, TIP * .45, .7 * marble(p + 2, 19, .58, .68) * top)   # scars and pits
    return lerp(c, BLACK * 2, .55 * bump(abs(math.cos(a)), 0, .07) * top)


def head_paint_at(side):
    def paint(u, a, p):
        c = lerp(HEAD * .8, TIP * .7, .8 * marble(p, 7, .42, .6))
        return lerp(c, BAND, .8 * bump(abs(math.cos(a)), 1, .10) * smooth((u - .25) / .3) * (1 - .5 * marble(p, 14, .5, .62)))
    return paint


s.detail = 1.5
s.blob(NECK + V(0, -.01, -.02), (.33, .16, .20), "head", SKIN_C * .5, sides=22, n=10, mask=SKIN)
s.tube([(0, HIGH + .01, -.80), (0, HIGH + .045, -.62), (0, HIGH + .06, -.36), (0, HIGH + .045, -.08)],
       [(.20, .095), (.375, .165), (.44, .205), (.37, .185)], "head", head_paint, n=40, sides=64, cap=.45, power=2.4, warp=skull, mask=(.10, 1.25, .25))
s.tube([(0, HIGH - .11, -.70), (0, HIGH - .13, -.40), (0, HIGH - .12, -.10)], [(.20, .06), (.30, .09), (.30, .09)], "head", BAND * .7, n=10, sides=22, mask=LIMB)

for side, tag in ((-1, "L"), (1, "R")):
    look_at = unit(V(side * .50, .24, -.95))
    e = V(side * .325, HIGH + .185, -.585)
    s.blob(e - look_at * .035, (.158, .150, .11), "head", TIP * .7, axis=look_at, sides=22, n=12, mask=(0, .1, .9))
    s.blob(e + look_at * .010, (.134, .134, .126), "head", IRIS, axis=look_at, sides=30, n=24, mat=EYE)
    # The brow swells out of the head shield as one worn plate over the eye.
    ridge = [V(side * .25, HIGH + .12, -.12), V(side * .305, HIGH + .255, -.38), V(side * .325, HIGH + .315, -.59), V(side * .22, HIGH + .215, -.78)]
    s.tube(ridge, [(.10, .06), (.155, .085), (.165, .070), (.12, .035)], "head", head_paint_at(side), n=24, sides=30, power=2.5, up=V(-side * .55, 1, 0), cap=.35,
           warp=lambda u, a, side=side: 1 + .05 * bump(abs(math.cos(a)), 1, .1) - .12 * bump(noise(V(math.cos(a) * 2.4 + side * 5, math.sin(a) * 2.4, u * 8)), .74, .1), mask=(0, 1.4, .25))
    lids, look_n = np.cross(look_at, V(0, 1, 0)), np.linspace(math.pi * .95, math.pi * 2.05, 6)
    s.tube([e + look_at * (.055 - .10 * abs(math.cos(w)) ** 6) + lids * .137 * math.cos(w) + V(0, .130 * math.sin(w), 0) for w in look_n], [.005, .022, .028, .028, .022, .005], "head", TIP * .6, n=16, sides=10, mask=(.5, .1, 1))
    for k, (dx, dy, dz) in enumerate(((.020, -.125, -.115), (.085, -.125, -.040), (.120, -.085, .070))):
        q = e + V(side * dx, dy, dz)
        s.blob(q, (.036, .036, .036), "head", BLACK * .6, sides=14, n=10, mat=EYE)
        out = unit(V(side * .8, -.15, -.6))
        ax = unit(np.cross(out, V(0, 1, 0)))
        ay = np.cross(ax, out)
        s.tube([q + ax * .043 * math.cos(v) + ay * .043 * math.sin(v) - out * .004 for v in np.linspace(0, math.tau, 9)], [.017] * 9, "head", TIP * .6, n=20, sides=8, mask=(.4, .3, .9))
    # Feelers: eleven beads tapering in a long forward sweep, on three bones.
    # A wide V from between the eyes, opening at once so the face stays clear.
    path = [V(side * .11, HIGH + .09, -.76), V(side * .34, HIGH + .50, -.92), V(side * .82, HIGH + .68, -1.42), V(side * 1.18, HIGH + .42, -2.05), V(side * 1.36, HIGH + .12, -2.55)]
    marks = [0, .30, .62, 1.0]
    for j in range(3):
        rig.bone("feel%s%d" % (tag, j), "head" if j == 0 else "feel%s%d" % (tag, j - 1), catmull(path, marks[j]), catmull(path, marks[j + 1]))
    for k in range(16):
        u0, u1 = k / 16, (k + 1) / 16
        j = 0 if u0 < .30 else 1 if u0 < .62 else 2
        r = .064 * (1 - .74 * u0) * (.90 + .22 * _hash(k, 2, 5))
        s.segment([catmull(path, u0), catmull(path, (u0 + u1) / 2), catmull(path, min(1, u1 + .018))], [r * .8, r, r * 1.05], "feel%s%d" % (tag, j),
                  lerp(lerp(TIP * .55, HEAD, smooth(u0 / .35)), LEG, .9 * smooth((u0 - .35) / .6)), skin=lerp(TIP, BAND, u0) * .6, sides=10, n=2, small=True, lip=.06, start=.97, mask=(.4, .3, .85))
        a, b = catmull(path, u0), catmull(path, u1)
        s.hairs(lambda g: (lerp(a, b, g.uniform()) , unit(g.normal(size=3))), 5, .07, "feel%s%d" % (tag, j), BAND, rng, lean=(0, 0, 0))
    # Venom claws: swollen root, long black hook closing under the mouth.
    root, tip = V(side * .27, HIGH - .13, -.34), V(side * .08, HIGH - .19, -1.02)
    rig.bone("claw" + tag, "head", root, tip)
    s.tube([root, V(side * .40, HIGH - .13, -.58), V(side * .37, HIGH - .15, -.82), V(side * .22, HIGH - .18, -.97), V(side * .05, HIGH - .20, -1.04)],
           [(.13, .11), (.145, .12), (.095, .085), (.052, .050), (.010, .010)], "claw" + tag,
           lambda u, an, p: lerp(lerp(HEAD, BAND, .4 * bump(u, .3, .15)), BLACK * 1.5, smooth((u - .42) / .2)), n=26, sides=22, cap=.8, mask=(.25, .1, 1.0))


# --- animation ---
SEGS = ["seg%d" % i for i in range(COUNT)]


def ripple(p, t, amount, waves=1.6):
    """Side-to-side swim of the body. Yaw is relative, so each joint takes a share."""
    w = math.tau * t
    for i, b in enumerate(SEGS):
        p.turn(b, y=amount * (math.sin(w - i * waves * math.tau / COUNT) - (math.sin(w - (i - 1) * waves * math.tau / COUNT) if i else 0)))


def follow(p):
    """Feet go round with their own plate: they bunch inside a bend and fan outside."""
    for leg in rig.legs:
        at = p.feet.get(leg["name"], leg["joints"][3])
        moved = np.array(p.delta(leg["parent"]) @ Vector(at))
        p.feet[leg["name"]] = V(moved[0], at[1], moved[2])


def head_pose(p, t, claws=0.0, feel=0.0, x=0.0, sweep=1.0, drop=0.0, spread=0.0):
    """drop hangs the open claws below the mouth, so their hooks show from the front."""
    w = math.tau * t
    p.turn("head", x=x, y=.05 * math.sin(w) * sweep)
    for side, tag in ((-1, "L"), (1, "R")):
        p.turn("claw" + tag, y=-side * (claws * .75) * (1 - .45 * drop), x=-.95 * drop, z=side * .35 * drop)
        p.turn("feel%s0" % tag, x=feel + .10 * math.sin(w + side) * sweep, y=-side * spread + .16 * math.sin(w * 1.0 + side * 1.3) * sweep)
        p.turn("feel%s1" % tag, x=.12 * math.sin(w * 2 + side) * sweep, y=.10 * math.sin(w * 2 + side) * sweep)
        p.turn("feel%s2" % tag, x=.16 * math.sin(w * 2 + side - .9) * sweep)


def rear(p, heights):
    """Lift the front of the body: heights[i] is the pitch (radians) of segment i,
    pivoting at its back edge so the ground line stays put. Children of the root
    are chained tailward, so the pose is set in world space."""
    joint = len(heights)
    m = Matrix.Identity(4)
    base = p.delta("root")
    out = {}
    for i in range(joint - 1, -1, -1):
        pivot = V(0, HIGH, (i + 1) * STEP)
        step = heights[i] - (heights[i + 1] if i + 1 < joint else 0)
        m = m @ translate(pivot) @ rotate(x=step) @ translate(-pivot)
        out[i] = m.copy()
    return out


def lift_front(p, heights, slide=0.0):
    """Apply rear() and leave the rest of the body where it was."""
    lifted = rear(p, heights)
    base = translate((0, 0, slide)) @ p.delta("root")
    for i in range(COUNT):
        own = p.local.get("seg%d" % i, (np.zeros(3), np.zeros(3)))[0]
        yaw = translate(V(0, HIGH, i * STEP)) @ rotate(*own) @ translate(V(0, -HIGH, -i * STEP))
        p.world["seg%d" % i] = base @ (lifted.get(i, Matrix.Identity(4))) @ yaw
    for leg in rig.legs:  # raised legs hang and reach forward
        i = int(leg["name"][4:])
        if i < len(heights):
            d = p.world["seg%d" % i]
            free = np.array(d @ Vector(leg["joints"][3] * V(.82, 1, 1) + V(0, -.02, -.16)))
            k = min(1.0, max(heights) * 3 * (1 - i / len(heights)) + .0)
            p.feet[leg["name"]] = lerp(p.feet.get(leg["name"], leg["joints"][3] + V(0, 0, slide)), free, smooth(k))
        elif slide:
            p.feet[leg["name"]] = leg["joints"][3] + V(0, 0, slide * .6)


def idle(p, t):
    w = math.tau * t
    ripple(p, t, .42, waves=1.7)
    # Front plates held off the ground, watching; the S behind them stays.
    chained = [p.delta(b).copy() for b in SEGS]
    for i, up in rear(p, (.34, .26, .16, .07)).items():
        p.world[SEGS[i]] = up @ chained[i]
    for leg in rig.legs:
        i = int(leg["name"][4:])
        if i < 4:
            held = np.array(p.world[SEGS[i]] @ Vector(leg["joints"][3] * V(.85, 1, 1) + V(0, -.02, -.12)))
            p.feet[leg["name"]] = held
    p.turn("root", move=(0, .012 * math.sin(w), 0))
    head_pose(p, t, claws=.62 + .06 * math.sin(2 * w), feel=.06, spread=.16, drop=.55)
    for leg in rig.legs:  # a wave of small steps runs down the body
        i = int(leg["name"][4:])
        if i < 4:
            continue
        beat = w - i * .85 + (math.pi * .5 if leg["name"][3] == "L" else 0)
        p.feet[leg["name"]] = leg["joints"][3] + V(0, .10 * max(0, math.cos(beat)) ** 2, .13 * math.sin(beat))
        at = p.feet[leg["name"]]
        moved = np.array(p.delta(leg["parent"]) @ Vector(at))
        p.feet[leg["name"]] = V(moved[0], at[1], moved[2])


def walk(stride, lift, duty, sway, claws):
    def f(p, t):
        gait(rig, p, t, stride, lift, duty, lateral=.25)
        w = math.tau * t
        p.turn("root", move=(0, .012 * math.sin(2 * w), 0))
        ripple(p, t, sway, waves=1.7)
        follow(p)
        head_pose(p, t, claws=claws, feel=.0, spread=.12)
    return f


RISE = (1.14, 1.10, .94, .72, .50, .28, .10)
COIL = (1.22, 1.10, .86, .58, .32, .12, .02)
THROW = (-.42, -.20, .22, .48, .46, .28, .10)  # arches up and drives the head down


def threat(p, t):
    w = math.tau * t
    ripple(p, t, .13, waves=1.0)
    lift_front(p, [h * (1 + .05 * math.sin(w)) for h in RISE])
    head_pose(p, t, claws=1.3 + .2 * math.sin(3 * w), feel=.25, x=-1.32, drop=1)


def windup(p, t):
    k = smooth(t / .55)
    shake = .03 * math.sin(t * 70) * smooth((t - .5) / .3)
    lift_front(p, [lerp(a, b, k) + shake for a, b in zip(RISE, COIL)], slide=.30 * k)
    head_pose(p, t, claws=.95 + .45 * k, feel=.25 + .5 * k, x=-1.16 - .16 * k, sweep=1 - k, drop=1 - .6 * k)


def strike(p, t):
    hit = keys(t, (0, 0), (.24, 1), (.55, 1), (1, .8))
    for i in range(6, COUNT):  # the body behind bunches into bends as it drives forward
        p.turn("seg%d" % i, y=.17 * math.cos((i - 6) * .95) * hit)
    lift_front(p, [lerp(a, b, hit) for a, b in zip(COIL, THROW)], slide=lerp(.30, -.55, hit))
    head_pose(p, t, claws=keys(t, (0, 1.4), (.26, 1.5), (.42, -.25), (1, -.1)), feel=lerp(.75, 1.15, hit), x=lerp(-1.32, .28, hit), sweep=0, drop=.4 * (1 - hit))


def recover(p, t):
    k = 1 - smooth(t)
    sag = math.sin(math.pi * t)
    for i in range(6, COUNT):
        p.turn("seg%d" % i, y=.136 * math.cos((i - 6) * .95) * k)
    ripple(p, t, .06 * sag)
    lift_front(p, [h * k for h in THROW], slide=-.37 * k)
    head_pose(p, t, claws=.35 * sag, feel=.95 * k - .15 * sag, x=.24 * k - .14 * sag, sweep=1 - k)


def hurt(p, t):
    k = keys(t, (0, 0), (.2, 1), (1, 0))
    for i in range(5):
        p.turn("seg%d" % i, y=(.16 if i % 2 else -.16) * k)
    lift_front(p, [h * .55 * k for h in RISE], slide=.35 * k)
    head_pose(p, t, claws=1.1 * k, feel=.6 * k, x=-.25 * k)


def stagger(p, t):
    k = keys(t, (0, 0), (.1, 1), (.8, .8), (1, 0))
    p.turn("root", move=(0, -.14 * k, 0), z=.10 * k * math.sin(t * 20))
    ripple(p, t * 2, .14 * k)
    head_pose(p, t, claws=.7 * k, feel=-.25 * k, x=-.12 * k)


def death(p, t):
    """Coils on its side, legs folding in a wave from the head back."""
    k = smooth(t / .75)
    p.turn("root", move=(.1 * k, .10 * math.sin(math.pi * min(1, t / .4)), 0))
    coil = p.delta("root")
    for i in range(COUNT):  # curl flat on the ground while every plate rolls onto its side
        at = V(0, HIGH, i * STEP)
        coil = coil @ translate(at) @ rotate(y=(.10 + .013 * i) * smooth((t - i * .018) / .6)) @ translate(-at)
        roll = (1.75 + 1.0 * max(0, 1 - i / 9)) * smooth((t - i * .02) / .5)   # the front shows its belly
        p.world["seg%d" % i] = coil @ translate(at + V(0, -.05 * smooth(t) + (.20 + .08 * max(0, 1 - i / 9)) * k, 0)) @ rotate(z=roll) @ translate(-at)
    head_pose(p, t, claws=.8 * (1 - k), feel=-.3 * k, x=-.3 * k, sweep=1 - k)
    p.turn("feelR1", x=-.35 * k, y=.45 * k)  # slack, bent
    p.turn("feelR2", x=.30 * k, y=-.5 * k)
    p.turn("feelL2", y=.55 * k)
    p.turn("feelL0", y=-.19 * k)  # the lower feeler lies along the ground
    p.turn("feelL1", y=-.10 * k)
    for leg in rig.legs:
        i, x = int(leg["name"][4:]), 1 if leg["name"][3] == "R" else -1
        f = smooth((t - .25 - i * .02) / .3) * (.25 if (i * 3 + (x > 0)) % 7 == 3 else .75 + .25 * _hash(i, x, 5))   # some stay limp
        d = p.delta("seg%d" % i)
        hip = leg["joints"][0]
        rigid = np.array(d @ Vector(leg["joints"][3]))
        p.feet[leg["name"]] = lerp(leg["joints"][3], rigid, k)
        turn, vary = d.to_3x3(), _hash(i, x, 11)
        ankle = np.array(d @ Vector(V(x * (.20 + .22 * vary), hip[1] - .24 - .10 * vary, hip[2] + .10 + .12 * vary)))
        p.folds[leg["name"]] = (ankle, np.array(turn @ Vector(V(-x, .1 + .5 * vary, .3))), f)
        p.poles[leg["name"]] = lerp(V(0, 1, 0), np.array(turn @ Vector(V(x * (.15 + .35 * vary), -.25 + .2 * vary, 1.0))), f)


build("centipede", s, rig, {
    "idle": (3.0, 1, idle), "walk": (.80, 1, walk(.44, .13, .60, .52, .15)), "run": (.36, 1, walk(.62, .16, .56, .55, .5)),
    "threat": (1.6, 1, threat), "windup": (.7, 0, windup), "strike": (.5, 0, strike), "recover": (1.1, 0, recover),
    "hurt": (.4, 0, hurt), "stagger": (1.3, 0, stagger), "death": (1.6, 0, death)},
      look=dict(granule=22.0, relief=.019, dark=(.006, .008, .012, 1), warm=(.75, .22, .04, 1), edge=.25, dust=.03))
