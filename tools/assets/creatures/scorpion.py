"""Scorpion: russet armour, ochre legs, a tail that stands over Pip's head."""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from creature_lib import *

SHELL_C, RIDGE, BELLY = rgb("#6b2f1f"), rgb("#b0663a"), rgb("#3d1d16")
LEG, DARK, STING = rgb("#a06a35"), rgb("#2a1613"), rgb("#1d1211")
s, rig = Sculpt(), Rig()

rig.bone("root", None, (0, 0.62, 0.2), (0, 0.62, -0.4))
rig.bone("front", "root", (0, 0.62, -0.1), (0, 0.62, -1.2))
rig.bone("belly", "root", (0, 0.62, 0.1), (0, 0.66, 1.2))


def plate(u, a, p):
    """Lighter worn ridge along each plate's back edge, darker flanks."""
    edge = smooth((u - 0.62) / 0.3)
    top = max(0.0, math.sin(a))
    seam = smooth((.30 - u) / .22)
    return lerp(lerp(lerp(BELLY, SHELL_C, top ** 0.6), RIDGE, edge * top * 0.8), DARK, seam * .75)


# Shield over the head: narrow at the front, two brow ridges, a shallow centre groove.
def shield(u, a):
    k = 1.0
    top = max(0.0, math.sin(a))
    k -= 0.10 * top * math.exp(-(math.cos(a) / 0.16) ** 2)
    k += 0.16 * math.exp(-((abs(math.cos(a)) - 0.45) / 0.2) ** 2) * top * smooth((0.5 - u) / 0.4)
    return k


s.tube([(0, .60, -1.30), (0, .66, -1.0), (0, .70, -.55), (0, .70, -.12)],
       [(.24, .13), (.43, .24), (.56, .29), (.58, .29)], "front", plate, n=16, sides=28, warp=shield, power=2.5)
# Seven overlapping back plates.
widths = [.58, .63, .66, .65, .61, .53, .42]
for i, w in enumerate(widths):
    z = -.17 + i * .215
    y = .70 + .035 * math.sin(i / 6 * math.pi)
    h = .29 - .012 * i
    s.tube([(0, y - .015, z - .06), (0, y, z + .1), (0, y + .012, z + .25)],
           [(w * .90, h * .9), (w, h), (w * .99, h * 1.02)], "belly", plate, n=7, sides=26, cap=.35, power=2.4,
           warp=lambda u, a: 1 + .035 * math.exp(-(math.cos(a) / .1) ** 2) * max(0, math.sin(a)))
# Pale underside pads.
s.blob(V(0, .50, .45), (.42, .13, .85), "belly", BELLY * 1.3, sides=16)

# Tail: five knuckled links and the sting bulb.
tail = [V(0, .70, 1.22), V(0, .88, 1.74), V(0, 1.32, 2.18), V(0, 1.94, 2.33), V(0, 2.58, 2.14), V(0, 3.06, 1.62), V(0, 3.14, 1.05)]
rad = [.32, .295, .28, .27, .26]
for i in range(5):
    a, b = tail[i], tail[i + 1]
    rig.bone("tail%d" % (i + 1), "belly" if i == 0 else "tail%d" % i, a, b)
    d = unit(b - a)
    r = rad[i]
    dark = lerp(SHELL_C, DARK, i / 6)

    def link(u, ang, p, dark=dark):
        return lerp(dark, RIDGE * lerp(1, .55, i / 5), smooth((u - .6) / .3) * .7)
    s.tube([a - d * .06, lerp(a, b, .3), lerp(a, b, .75), b + d * .02], [r * .70, r * .92, r * 1.08, r * .88],
           "tail%d" % (i + 1), link, n=10, sides=16, power=2.7, up=V(0, .3, 1) if i > 1 else None,
           warp=lambda u, an: 1 + .07 * abs(math.sin(an * 2.5)) ** 6)
    for side in (-1, 1):  # paired keel teeth on the outer curve
        out = unit(np.cross(V(1, 0, 0), d))
        base = lerp(a, b, .80) + out * r * .70 + V(side * r * .55, 0, 0)
        s.spike(base, base + out * .20 + d * .10, .07, "tail%d" % (i + 1), DARK, sides=6)
a, b = tail[5], tail[6]
rig.bone("sting", "tail5", a, b)
s.blob(lerp(a, b, .45), (.28, .28, .37), "sting", lambda u, an, p: lerp(DARK, rgb("#7c2f1c"), .5 + .4 * math.sin(an)), axis=unit(b - a), sides=18, n=12)
s.tube([lerp(a, b, .85), b + V(0, .04, -.14), b + V(0, -.06, -.36), b + V(0, -.32, -.50), b + V(0, -.60, -.47)],
       [.15, .12, .09, .06, .024], "sting", STING, n=16, sides=12, cap=2.0)

# Pincers.
for side, tag in ((-1, "L"), (1, "R")):
    sh, el, wr = V(side * .30, .60, -1.12), V(side * .92, .74, -1.42), V(side * .98, .62, -1.98)
    end = V(side * .74, .56, -2.86)
    rig.bone("arm" + tag, "front", sh, el)
    rig.bone("fore" + tag, "arm" + tag, el, wr)
    rig.bone("claw" + tag, "fore" + tag, wr, end)
    s.tube([sh, lerp(sh, el, .5) + V(0, .04, 0), el], [.13, .155, .145], "arm" + tag, plate, n=8, sides=14)
    s.blob(el, (.15, .15, .15), "fore" + tag, DARK * 1.6, sides=12, n=8)
    s.tube([el, lerp(el, wr, .5) + V(side * .05, .03, 0), wr], [.13, .19, .13], "fore" + tag, plate, n=9, sides=16)
    mid = V(side * .95, .62, -2.24)

    def palm(u, an, p):
        return lerp(SHELL_C * 1.1, DARK, smooth((u - .55) / .45) * .8) * (1 + .35 * max(0, math.sin(an)) ** 3)
    s.tube([wr, V(side * 1.0, .63, -2.12), V(side * .98, .63, -2.38), V(side * .90, .61, -2.55)],
           [.11, (.25, .22), (.27, .23), (.17, .15)], "claw" + tag, palm, n=12, sides=20, power=2.3)
    # Fixed outer finger and a hinged inner one, both curved with teeth.
    fo = [V(side * 1.05, .61, -2.45), V(side * 1.12, .60, -2.72), V(side * 1.02, .58, -2.98), V(side * .82, .57, -3.12)]
    s.tube(fo, [.125, .105, .07, .008], "claw" + tag, palm, n=12, sides=12, cap=.3)
    hinge = V(side * .82, .61, -2.46)
    fi = [hinge, V(side * .73, .60, -2.70), V(side * .72, .58, -2.92), V(side * .80, .57, -3.06)]
    rig.bone("finger" + tag, "claw" + tag, hinge, fi[3])
    s.tube(fi, [.11, .085, .06, .008], "finger" + tag, DARK * 1.7, n=12, sides=12, cap=.4)
    for k in range(4):
        q = catmull(fo, .25 + k * .17)
        s.spike(q + V(-side * .05, 0, 0), q + V(-side * .13, 0, -.01), .03, "claw" + tag, STING * 2, sides=5)
    # Small jaws under the face.
    rig.bone("jaw" + tag, "front", V(side * .12, .54, -1.28), V(side * .10, .46, -1.58))
    s.tube([V(side * .13, .56, -1.22), V(side * .14, .52, -1.44), V(side * .07, .45, -1.60)], [.12, .10, .01], "jaw" + tag, DARK * 1.8, n=9, sides=12)
    # Eyes: one big pair tucked under brow plates, two little ones outside.
    e = V(side * .19, .80, -1.10)
    s.blob(e, (.115, .115, .11), "front", rgb("#0c0807"), sides=16, n=10, mat=EYE)
    s.blob(e + V(side * .012, .01, -.045), (.086, .086, .07), "front", rgb("#e08a1e"), sides=16, n=10, mat=EYE)
    s.blob(e + V(side * .012, .012, -.108), (.026, .068, .02), "front", rgb("#080505"), sides=12, n=8, mat=EYE)
    s.tube([e + V(-side * .13, .035, -.09), e + V(0, .105, -.05), e + V(side * .13, .115, .06)], [.035, .062, .03], "front", SHELL_C * .8, n=9, sides=10)
    s.blob(V(side * .335, .69, -1.09), (.036, .036, .036), "front", rgb("#0c0807"), sides=10, n=8, mat=EYE)

# Eight legs, alternating tetrapod with a slight front-to-back lag.
hips = [(-.98, -1.62), (-.72, -.92), (-.42, .02), (-.14, .98)]
for i, (hz, fz) in enumerate(hips):
    for side, tag in ((-1, "L"), (1, "R")):
        reach = (1.42, 1.62, 1.68, 1.58)[i]
        hip = V(side * .42, .56, hz)
        foot = V(side * reach, 0, fz)
        knee = lerp(hip, foot, .46) * V(1, 0, 1) + V(0, 1.02 + .05 * i, 0)
        ankle = lerp(hip, foot, .84) * V(1, 0, 1) + V(0, .27, 0)
        name = "leg%s%d" % (tag, i)
        rig.leg(name, "front" if i < 2 else "root", hip, knee, ankle, foot, (0.5 if (i + (side > 0)) % 2 else 0.0) + i * .05)
        band = lambda u, an, p: lerp(LEG * (.75 + .25 * math.sin(an)), DARK * 1.6, smooth((abs(u - .5) - .22) / .28))
        s.tube([hip, lerp(hip, knee, .5) + V(0, .03, 0), knee], [.10, .125, .085], name + "a", band, n=9, sides=12)
        s.blob(knee, (.088, .088, .088), name + "b", DARK * 2, sides=10, n=8)
        s.tube([knee, lerp(knee, ankle, .4), ankle], [.075, .085, .05], name + "b", band, n=9, sides=12)
        s.tube([ankle, lerp(ankle, foot, .5) + V(side * .02, .02, 0), foot + V(0, .02, 0)], [.05, .042, .012], name + "c", LEG * .6, n=7, sides=8)
        for k in (.35, .6, .85):
            q = lerp(knee, ankle, k)
            s.spike(q, q + V(side * .10, .02, .03 * (i - 1.5)), .02, name + "b", DARK, sides=4)


# --- animation ---
def carry(p, t, tail=0.0, claws=0.0, open_=0.0):
    """Shared upper-body attitude."""
    for i in range(1, 6):
        p.turn("tail%d" % i, x=tail / 5)
    for side, tag in ((-1, "L"), (1, "R")):
        p.turn("arm" + tag, x=claws * .55, y=-side * open_ * .35)
        p.turn("claw" + tag, x=-claws * .15)
        p.turn("finger" + tag, y=side * open_ * .55)


# Tail attitudes, base to tip: cocked back, then thrown over the head.
COCKED = (.30, .22, .20, .15, .10, -.55)
LASH = (-1.12, -.20, -.02, .16, .22, .30)


def tail_mix(p, cocked, lash):
    for i in range(6):
        p.turn("tail%d" % (i + 1) if i < 5 else "sting", x=COCKED[i] * cocked + LASH[i] * lash)


def idle(p, t):
    w = math.tau * t
    p.turn("root", move=(0, .018 * math.sin(w), 0))
    carry(p, t, tail=.07 * math.sin(w + .6), claws=.06 * math.sin(w), open_=.25 + .2 * math.sin(w * 2))
    p.turn("sting", x=.10 * math.sin(w * 2))
    for side, tag in ((-1, "L"), (1, "R")):
        p.turn("jaw" + tag, y=side * .15 * math.sin(w * 4 + side))


def walk(stride, lift, duty, bob, lean=0.0, claws=.15):
    def f(p, t):
        w = math.tau * t
        gait(rig, p, t, stride, lift, duty)
        p.turn("root", x=lean + .012 * math.sin(2 * w), z=.03 * math.sin(w), move=(.03 * math.sin(w), bob * math.sin(2 * w) - .02, 0))
        p.turn("belly", y=.05 * math.sin(w))
        carry(p, t, tail=-.12 + .06 * math.sin(2 * w), claws=claws + .06 * math.sin(2 * w + 1), open_=.4)
        for i in range(1, 6):
            p.turn("tail%d" % i, z=.028 * math.sin(w - i * .5))
    return f


def threat(p, t):
    w = math.tau * t
    p.turn("root", x=.20, move=(0, .12 + .015 * math.sin(w * 2), .1))
    carry(p, t, tail=.10 + .06 * math.sin(w), claws=.85, open_=1.0 + .25 * math.sin(w * 3))
    p.turn("sting", x=-.3 + .12 * math.sin(w * 2))


def windup(p, t):
    k = smooth(t / .55)
    shake = .02 * math.sin(t * 60) * smooth((t - .5) / .3)
    p.turn("root", x=.20 * (1 - k) - .10 * k, z=shake, move=(0, .12 * (1 - k) - .10 * k, .1 + .42 * k))
    tail_mix(p, k, 0)
    carry(p, t, tail=.10 * (1 - k), claws=.85 + .15 * k, open_=1.0 + .3 * k)
    p.turn("sting", x=-.3 * (1 - k))


def strike(p, t):
    hit = keys(t, (0, 0), (.22, 1), (.5, 1), (1, .55))
    k = 1 - hit
    p.turn("root", x=-.10 - .16 * hit, move=(0, -.10 * k + .16 * hit, .52 * k - .75 * hit))
    tail_mix(p, k, hit)
    carry(p, t, claws=lerp(1.0, .15, hit), open_=lerp(1.3, .3, hit))


def recover(p, t):
    k = 1 - smooth(t)
    sag = math.sin(math.pi * t)
    p.turn("root", x=-.19 * k - .06 * sag, move=(0, .045 * k - .16 * sag, -.18 * k))
    tail_mix(p, .45 * k, .55 * k)
    carry(p, t, tail=-.45 * sag, claws=.55 * k - .25 * sag, open_=.75 * k)


def hurt(p, t):
    k = keys(t, (0, 0), (.2, 1), (1, 0))
    p.turn("root", x=.24 * k, y=.16 * k, z=.10 * k, move=(0, .05 * k, .34 * k))
    carry(p, t, tail=.6 * k, claws=.6 * k, open_=1.2 * k)


def stagger(p, t):
    k = keys(t, (0, 0), (.12, 1), (.8, .8), (1, 0))
    w = math.sin(t * 22) * k
    p.turn("root", x=-.12 * k, z=.09 * w, move=(0, -.24 * k, .1 * k))
    carry(p, t, tail=.7 * k + .2 * w, claws=-.35 * k, open_=.6 * k)


def death(p, t):
    k = keys(t, (0, 0), (.35, .35), (.55, .3), (1, 1))
    jolt = math.sin(math.pi * min(1, t / .35))
    p.turn("root", x=.35 * jolt * (1 - t), z=.10 * k, move=(0, .10 * jolt - .42 * k, .2 * k))
    carry(p, t, tail=.6 * jolt + 1.25 * k, claws=.6 * jolt - .3 * k, open_=.8 * jolt)
    for i in range(1, 6):
        p.turn("tail%d" % i, z=.16 * k)
    for leg in rig.legs:  # legs curl in
        p.feet[leg["name"]] = leg["joints"][3] * V(1 - .38 * k, 1, 1 - .3 * k) + V(0, .02 * k, 0)


build("scorpion", s, rig, {
    "idle": (3.0, 1, idle), "walk": (.80, 1, walk(.80, .26, .62, .015)), "run": (.44, 1, walk(1.15, .34, .55, .03, -.05, .4)),
    "threat": (1.6, 1, threat), "windup": (.8, 0, windup), "strike": (.55, 0, strike), "recover": (1.1, 0, recover),
    "hurt": (.4, 0, hurt), "stagger": (1.4, 0, stagger), "death": (1.5, 0, death)})
