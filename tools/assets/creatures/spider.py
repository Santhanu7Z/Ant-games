"""Wolf spider: bristled, striped, low-slung, with the two great front eyes."""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from creature_lib import *

GREY, PALE, DARK = rgb("#5d4a38"), rgb("#b49a70"), rgb("#2a1f18")
rng = np.random.default_rng(7)
s, rig = Sculpt(), Rig()
rig.bone("root", None, (0, .80, 0), (0, .80, -.5))
rig.bone("front", "root", (0, .80, 0), (0, .80, -1.0))
rig.bone("abdomen", "root", (0, .82, .12), (0, .95, 1.5))


def head_col(u, a, p):
    """Pale stripe down the middle and along each flank."""
    x = abs(p[0])
    stripe = math.exp(-(x / (.05 + .05 * u)) ** 2) + .7 * math.exp(-((x - .36) / .05) ** 2)
    return lerp(DARK * 1.3 if math.sin(a) > -.2 else GREY, PALE, min(1, stripe) * (math.sin(a) > -.3))


def abdo_col(u, a, p):
    """Dark heart mark, then chevrons."""
    x, top = abs(p[0]), math.sin(a)
    if top < -.15:
        return PALE * .55
    base = lerp(GREY, PALE, .35 * noise(p * 9))
    heart = smooth((.13 - x) / .04) * smooth((.42 - u) / .06)
    chev = smooth((math.sin((u * 5.2 - x * 1.5) * math.tau) - .35) / .3) * smooth((u - .4) / .08) * smooth((.45 - x) / .1)
    flank = smooth((x - .40) / .1) * .6
    return lerp(base, DARK, min(1, heart + chev * .9 + flank))


HC, HR = V(0, .80, -.48), (.42, .33, .60)
s.tube([(0, .80, .06), (0, .84, -.15), (0, .87, -.50), (0, .88, -.82), (0, .84, -1.04)][::-1],
       [(.25, .22), (.31, .28), (.43, .32), (.45, .28), (.22, .17)], "front", head_col, n=16, sides=26, power=2.3)
AC, AR = V(0, .92, .86), (.60, .52, .84)
s.blob(AC, AR, "abdomen", abdo_col, n=22, sides=30, warp=lambda u, a: 1.0 + .14 * (u - .45), axis=unit(V(0, .10, 1)))
s.tube([(0, .80, -.05), (0, .82, .20)], [.12, .13], "abdomen", DARK, n=5, sides=12)
for x in (-.07, .07):  # spinnerets
    s.spike(V(x, .92, 1.64), V(x * 1.3, .93, 1.84), .06, "abdomen", DARK, sides=8)


def on(centre, radii, low=-.2):
    def pick(r):
        while True:
            d = unit(r.normal(size=3))
            if d[1] > low:
                break
        rr = V(*radii)
        return centre + d * rr, unit(d / rr)
    return pick


s.fuzz(on(AC + V(0, .02, .02), (AR[0], AR[1], AR[2])), 520, .13, "abdomen", GREY * 1.2, rng)
s.fuzz(on(V(0, .82, -.45), (.44, .33, .56), .1), 170, .09, "front", PALE * .8, rng, r=.006)

BLACK, AMBER = rgb("#070504"), rgb("#b8641a")
for side, tag in ((-1, "L"), (1, "R")):
    # Two huge front eyes, two above, four small in a row below.
    e = V(side * .135, .93, -1.045)
    s.blob(e, (.128, .128, .11), "front", DARK * .7, sides=18, n=10)
    s.blob(e + V(side * .006, .0, -.045), (.112, .112, .085), "front", BLACK, sides=20, n=12, mat=EYE)
    s.blob(e + V(side * .006, .0, -.074), (.080, .080, .062), "front", AMBER, sides=20, n=10, mat=EYE)
    s.blob(e + V(side * .004, .002, -.094), (.050, .050, .048), "front", BLACK, sides=16, n=10, mat=EYE)
    s.blob(V(side * .225, 1.07, -.86), (.078, .078, .078), "front", BLACK, sides=14, n=10, mat=EYE)
    s.blob(V(side * .055, .79, -1.10), (.036, .036, .036), "front", BLACK, sides=10, n=8, mat=EYE)
    s.blob(V(side * .16, .79, -1.075), (.036, .036, .036), "front", BLACK, sides=10, n=8, mat=EYE)
    s.tube([e + V(-side * .10, .075, -.075), e + V(side * .02, .135, -.05), e + V(side * .15, .13, .03)], [.03, .05, .025], "front", DARK * 1.4, n=8, sides=10)
    # Heavy jaws with folding fangs.
    j0, j1 = V(side * .115, .73, -1.02), V(side * .13, .40, -1.17)
    rig.bone("jaw" + tag, "front", j0, j1)
    s.tube([j0, V(side * .135, .57, -1.15), j1], [.115, .135, .095], "jaw" + tag, lambda u, a, p: lerp(GREY * .9, DARK, u), n=10, sides=14)
    s.fuzz(on(V(side * .13, .57, -1.12), (.12, .16, .12), -.9), 40, .08, "jaw" + tag, PALE * .7, rng, r=.006)
    rig.bone("fang" + tag, "jaw" + tag, j1, j1 + V(-side * .06, -.22, .06))
    s.tube([j1 + V(0, .02, 0), j1 + V(side * .02, -.12, -.03), j1 + V(-side * .05, -.25, .05)], [.055, .042, .008], "fang" + tag, BLACK * 2, n=9, sides=10, cap=.3)
    # Feelers.
    a, b, c = V(side * .22, .70, -.98), V(side * .36, .86, -1.36), V(side * .30, .42, -1.62)
    rig.bone("palp" + tag, "front", a, b)
    rig.bone("palpb" + tag, "palp" + tag, b, c)
    s.tube([a, lerp(a, b, .5), b], [.07, .075, .06], "palp" + tag, GREY, n=7, sides=10)
    s.tube([b, lerp(b, c, .5), c], [.055, .06, .075], "palpb" + tag, lambda u, an, p: lerp(GREY, DARK, u), n=8, sides=10)

feet = [(1.22, -2.02, 1.42), (1.88, -.95, 1.45), (1.92, .55, 1.40), (1.42, 2.10, 1.55)]
hips = [-.86, -.62, -.36, -.12]
for i in range(4):
    fx, fz, high = feet[i]
    for side, tag in ((-1, "L"), (1, "R")):
        hip, foot = V(side * .34, .70, hips[i]), V(side * fx, 0, fz)
        knee = lerp(hip, foot, .40) * V(1, 0, 1) + V(0, high, 0)
        ankle = lerp(hip, foot, .80) * V(1, 0, 1) + V(0, .46, 0)
        name = "leg%s%d" % (tag, i)
        rig.leg(name, "front", hip, knee, ankle, foot, (0.5 if (i + (side > 0)) % 2 else 0.0) + (0, .06, .03, .09)[i])
        bands = lambda u, an, p: lerp(GREY * 1.15, DARK, smooth((math.sin(u * 13) - .1) / .5) * .85)
        s.tube([hip, lerp(hip, knee, .45) + V(0, .03, 0), knee], [.115, .135, .085], name + "a", bands, n=14, sides=12)
        s.tube([knee, lerp(knee, ankle, .35), ankle], [.088, .092, .058], name + "b", bands, n=14, sides=12)
        s.tube([ankle, lerp(ankle, foot, .5), foot + V(0, .025, 0)], [.056, .042, .024], name + "c", lambda u, an, p: lerp(GREY, DARK, u), n=9, sides=10)

        def along(a, b, r0):
            def pick(r):
                k, an = r.uniform(.05, .95), r.uniform(0, math.tau)
                d = unit(b - a)
                x = unit(np.cross(d, V(0, 1, .01)))
                n = x * math.cos(an) + np.cross(d, x) * math.sin(an)
                return lerp(a, b, k) + n * r0, n
            return pick
        s.fuzz(along(hip, knee, .11), 34, .11, name + "a", GREY, rng, r=.007)
        s.fuzz(along(knee, ankle, .078), 36, .12, name + "b", GREY, rng, r=.007)
        s.fuzz(along(ankle, foot, .035), 14, .08, name + "c", GREY * .8, rng, r=.006)
        s.spike(foot + V(0, .05, 0), foot + V(side * .03, 0, -.06), .02, name + "c", BLACK * 2, sides=4)


def face(p, t, open_=0.0, palps=0.0):
    w = math.tau * t
    for side, tag in ((-1, "L"), (1, "R")):
        p.turn("jaw" + tag, x=open_ * .55, y=-side * open_ * .22)
        p.turn("fang" + tag, x=open_ * .9)
        p.turn("palp" + tag, x=palps + .10 * math.sin(2 * w + side))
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
    p.turn("root", x=.42, move=(0, .20 + .02 * math.sin(2 * w), .18))
    face(p, t, 1.0 + .1 * math.sin(4 * w), .7)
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
    p.turn("root", x=.42 * (1 - k) + .10 * k, y=.015 * shake, move=(.012 * shake, .20 * (1 - k) - .40 * k, .18 + .35 * k))
    p.turn("abdomen", x=.25 * k + .02 * shake)
    face(p, t, 1.0 - .4 * k, .7 * (1 - k))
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
    p.turn("root", z=math.pi * roll, move=(.7 * roll, .55 * hop - .28 * roll, 0))
    face(p, t, .6 * (1 - fold), 0)
    d = p.delta("root")
    for leg in rig.legs:
        x = math.copysign(1, leg["joints"][3][0])
        i = int(leg["name"][-1])
        rest = np.array(d @ Vector(leg["joints"][3]))
        curl = np.array(d @ Vector(V(x * .30, -.35 - .06 * i, -.62 + .30 * i)))
        lively = V(0, .12 * math.sin(t * 40 + i * 2 + x), 0) * (1 - fold) * roll
        p.feet[leg["name"]] = lerp(lerp(leg["joints"][3], rest, roll), curl, fold) + lively


build("spider", s, rig, {
    "idle": (3.2, 1, idle), "walk": (.74, 1, walk(.85, .30, .61, .015)), "run": (.40, 1, walk(1.25, .38, .56, .03, .08)),
    "threat": (1.5, 1, threat), "windup": (.75, 0, windup), "strike": (.55, 0, pounce), "recover": (1.0, 0, recover),
    "hurt": (.4, 0, hurt), "stagger": (1.3, 0, stagger), "death": (1.3, 0, death)})
