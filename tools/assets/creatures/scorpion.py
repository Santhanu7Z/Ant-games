"""Scorpion: aubergine-black armour painted with saffron, marbled ember-red claws,
golden translucent legs and venom bulb, and a tail that stands well over Pip."""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from creature_lib import *

BACK, DEEP, EDGE = rgb("#4a1a22"), rgb("#1c0d18"), rgb("#e08a24")
CLAW, SPOT = rgb("#b23a14"), rgb("#2a0d14")
HONEY, SKIN_C, VENOM = rgb("#d98a22"), rgb("#d9a878"), rgb("#e0801a")
BLACK, HAIR_C = rgb("#0a0505"), rgb("#8a5524")
IRIS = lambda u, a, p: eye_paint(u, a, BLACK * .5, rgb("#2a0a04"), rgb("#d9760c"))
rng = np.random.default_rng(11)
s, rig = Sculpt(), Rig()

rig.bone("root", None, (0, 0.62, 0.2), (0, 0.62, -0.4))
rig.bone("front", "root", (0, 0.62, -0.1), (0, 0.62, -1.2))
rig.bone("belly", "root", (0, 0.62, 0.1), (0, 0.66, 1.2))


def bump(x, at, width):
    return math.exp(-((x - at) / width) ** 2)


def marble(p, scale, lo, hi):
    """Painted blotches with soft edges."""
    n = .65 * noise(p * scale + 3.0) + .35 * noise(p * scale * 2.3 + 8.0)
    return smooth((n - lo) / (hi - lo))


def dome(u, a, p):
    """Dark back; a saffron flash either side of the spine, saffron flanks and rolled edge."""
    top, x = max(0.0, math.sin(a)), abs(math.cos(a))
    c = lerp(BACK, DEEP, top ** .8)
    flash = bump(x, .40, .15) * smooth((u - .22) / .2) * smooth((.80 - u) / .12) * top
    flank = smooth((x - .74) / .12) * smooth((math.sin(a) + .35) / .3)
    rolled = smooth((u - .84) / .08) * smooth((.985 - u) / .03) * .75
    paint = min(1.0, flash * 1.1 + flank * .8 + rolled)
    return lerp(c, EDGE, paint * (1 - .75 * marble(p, 9.0, .42, .60)))


# Pale pleated skin between the back and belly plates, seen along the flank.
s.tube([(0, .58, -.35), (0, .57, .2), (0, .58, .85), (0, .63, 1.35)], [(.50, .21), (.62, .20), (.59, .20), (.30, .17)],
       "belly", SKIN_C * .8, n=30, sides=24, mask=SKIN, power=2.6, warp=lambda u, a: 1 + .018 * math.sin(u * 95))
s.tube([(0, .47, -1.0), (0, .43, -.4), (0, .44, .5), (0, .54, 1.3)], [(.26, .07), (.44, .10), (.46, .10), (.24, .09)], "belly", BACK * .9, n=24, sides=32, power=2.6)


# The shield over the head: brow keels, a centre groove, a notched front lip.
def shield(u, a):
    top, ca = max(0.0, math.sin(a)), math.cos(a)
    k = 1.0
    k -= .13 * top * math.exp(-(ca / .11) ** 2) * (1 - .5 * u)
    k += .15 * bump(abs(ca), .40, .13) * top * smooth((.62 - u) / .5)
    k += .10 * bump(abs(ca), .55, .10) * top * smooth((u - .5) / .3)
    k -= .10 * bump(abs(ca), .78, .10) * top
    k += .05 * bump(u, .97, .02) + .06 * bump(u, .035, .03)
    k -= .05 * bump(u, .68 + .12 * abs(ca), .04) * top
    return k


s.tube([(0, .60, -1.34), (0, .665, -1.02), (0, .71, -.55), (0, .715, -.10)],
       [(.25, .13), (.44, .25), (.575, .30), (.60, .30)], "front", dome, n=28, sides=48, warp=shield, power=2.6, cap=.35)

# Seven overlapping back plates with rolled lips and three beaded keels.
widths = [.60, .655, .685, .675, .63, .55, .44]
for i, w in enumerate(widths):
    z, y, h = -.16 + i * .215, .705 + .035 * math.sin(i / 6 * math.pi), .30 - .012 * i

    def lipped(u, a, i=i):
        top, ca = max(0.0, math.sin(a)), math.cos(a)
        return (1 + .035 * bump(u, .93, .05) - .02 * bump(u, .84, .04) + .045 * bump(ca, 0, .07) * top
                + .03 * bump(abs(ca), .52, .06) * top * smooth((u - .3) / .3) + .012 * math.sin(a * 23 + i) * bump(u, .95, .05))
    s.tube([(0, y - .035, z - .07), (0, y - .005, z + .08), (0, y + .02, z + .245)],
           [(w * .90, h * .88), (w * .985, h * .98), (w * 1.01, h * 1.05)], "belly", dome, n=11, sides=38, cap=.10, power=2.4, warp=lipped)
    for k in range(5):  # keel beads
        for x in (-.52, 0, .52):
            u = .30 + k * .15
            a = math.acos(x * .98)
            kk = (abs(x) ** 2.4 + math.sin(a) ** 2.4) ** (-1 / 2.4)
            yy = lerp(y - .02, y + .02, u) + h * (.95 + .10 * u) * math.sin(a) * kk
            s.bead(V(x * w * kk * (.93 + .08 * u), yy + .012, z - .07 + u * .315), V(x * .5, 1, .2), .012 + .009 * u, "belly", lerp(DEEP, EDGE, .30 + .2 * u), sides=5)
    for side in (-1, 1):  # saw-toothed plate corners
        q = V(side * w * .985, y - .03, z + .22)
        s.spike(q - V(side * .05, 0, .05), q + V(side * .055, -.02, .075), .045, "belly", EDGE * .7, sides=8)
# Granules across the shield.
for _ in range(150):
    x, z = rng.uniform(-.40, .40), rng.uniform(-1.08, -.16)
    w = lerp(.43, .59, (z + 1.05) / .9)
    if abs(x) < .06 or abs(x) > w * .8:
        continue
    a = math.acos(np.clip(x / w, -1, 1))
    kk = (abs(math.cos(a)) ** 2.6 + math.sin(a) ** 2.6) ** (-1 / 2.6)
    u = (z + 1.40) / 1.33
    hh = lerp(.25, .30, (z + 1.05) / .9)
    s.bead(V(x * kk, lerp(.655, .715, (z + 1.05) / .9) + hh * math.sin(a) * kk * shield(u, a) + .004, z), V(x * .8, 1, 0), rng.uniform(.007, .017), "front", lerp(DEEP, EDGE, rng.uniform(.15, .5)), sides=5)


def around(a, b, r0, low=-1.0):
    """Random point on a limb, for hairs."""
    def pick(r):
        d = unit(b - a)
        x = unit(np.cross(d, V(.01, 1, .02)))
        while True:
            an = r.uniform(0, math.tau)
            n = x * math.cos(an) + np.cross(d, x) * math.sin(an)
            if n[1] > low:
                return lerp(a, b, r.uniform(.12, .92)) + n * r0 * .95, n
    return pick


# Tail: five keeled links joined by pale skin, then the venom bulb.
tail = [V(0, .70, 1.24), V(0, .88, 1.74), V(0, 1.32, 2.18), V(0, 1.94, 2.33), V(0, 2.58, 2.14), V(0, 3.06, 1.62), V(0, 3.14, 1.05)]
rad = [.315, .285, .27, .26, .25]
KEELS = (.45, 1.15, math.pi - 1.15, math.pi - .45, -.5, math.pi + .5)
for i in range(5):
    a, b = tail[i], tail[i + 1]
    bone, d, r = "tail%d" % (i + 1), unit(b - a), rad[i]
    rig.bone(bone, "belly" if i == 0 else "tail%d" % i, a, b)
    up = unit(np.cross(d, V(1, 0, 0))) * -1  # outer curve

    def link(u, an, p, i=i):
        c = lerp(BACK, DEEP, .45 + i * .08 + .25 * max(0, math.sin(an)))
        band = smooth((u - .70) / .1) * smooth((.97 - u) / .03) + .8 * bump(abs(math.cos(an)), 1, .25) * smooth((.8 - u) / .2)
        return lerp(c, EDGE, min(1, band) * (1 - .7 * marble(p, 8.0, .45, .60)))
    s.blob(b + d * .01, (r * .74, r * .74, r * .55), bone, SKIN_C * .75, axis=d, sides=26, n=14, mask=SKIN, warp=lambda u, an: 1 + .025 * math.sin(u * 60))
    s.segment([a - d * .03, lerp(a, b, .35) + up * r * .05, lerp(a, b, .7) + up * r * .06, b + d * .015], [r * .82, r * .90, r * 1.03, r * .98],
              bone, link, skin=SKIN_C * .45, n=9, sides=26, power=2.7, up=up, ridges=KEELS, ridge=.10, start=.72, lip=.07, mask=PLATE)
    side_v = V(1, 0, 0)
    for g in KEELS[:4]:
        for k in range(8):
            u = .20 + k * .092
            q = lerp(a, b, u) + up * r * .05
            n = side_v * math.cos(g) + up * math.sin(g)
            s.bead(q + n * r * (1.10 + .05 * u) * 1.0, n + d * .4, .015 + .017 * u, bone, lerp(DEEP, EDGE, .25 + .3 * u), sides=5)
        q = lerp(a, b, .93) + n * r * 1.10
        s.spike(q - d * .05, q + n * .07 + d * .085, .035, bone, DEEP * 1.5, sides=8)
    s.hairs(around(a, b, r), 34, .19, bone, HAIR_C, rng, lean=(0, 0, 0))
a, b = tail[5], tail[6]
rig.bone("sting", "tail5", a, b)
d = unit(b - a)
s.tube([lerp(a, b, .02), lerp(a, b, .25), lerp(a, b, .55), lerp(a, b, .85), b + V(0, .03, -.02)], [.13, .265, .295, .20, .13], "sting",
       lambda u, an, p: lerp(VENOM, DEEP * 2, .30 * max(0, math.sin(an * 3)) ** 4 + .75 * smooth((u - .72) / .25)), n=30, sides=36, mask=(.62, .45, .75), cap=.4)
s.tube([lerp(a, b, .84), b + V(0, .04, -.14), b + V(0, -.05, -.36), b + V(0, -.32, -.50), b + V(0, -.62, -.47)],
       [.155, .125, .092, .058, .020], "sting", lambda u, an, p: lerp(BACK, BLACK, smooth(u / .35)), n=30, sides=22, cap=2.2, mask=HORN)
s.hairs(around(lerp(a, b, .2), lerp(a, b, .8), .27), 40, .20, "sting", HAIR_C, rng, lean=(0, 0, 0))

# Pincers: keeled arms, swollen rough hands, black toothed fingers.
for side, tag in ((-1, "L"), (1, "R")):
    sh, el, wr = V(side * .30, .60, -1.12), V(side * .92, .74, -1.42), V(side * .98, .62, -1.98)
    rig.bone("arm" + tag, "front", sh, el)
    rig.bone("fore" + tag, "arm" + tag, el, wr)
    rig.bone("claw" + tag, "fore" + tag, wr, V(side * .74, .56, -3.0))
    arm_c = lambda u, an, p: lerp(lerp(CLAW, EDGE, .3 + .4 * max(0, -math.sin(an))), SPOT, max(.85 * marble(p, 6.0, .48, .58), .8 * bump(u, 1, .12)))
    s.blob(sh, (.15, .15, .15), "arm" + tag, SKIN_C * .8, sides=20, n=12, mask=SKIN)
    s.segment([sh, lerp(sh, el, .5) + V(0, .05, 0), el], [.145, .165, .175], "arm" + tag, arm_c, skin=CLAW * .35, sides=24, power=2.8, ridges=(.8, 2.3, -.7), ridge=.17, mask=PLATE)
    s.blob(el, (.145, .145, .145), "arm" + tag, SKIN_C * .75, sides=20, n=12, mask=SKIN)
    s.segment([el, lerp(el, wr, .45) + V(side * .06, .04, 0), wr], [.16, .205, .15], "fore" + tag, arm_c, skin=CLAW * .35, sides=24, power=2.6, ridges=(.8, 2.3, -.7), ridge=.17, mask=PLATE)
    s.blob(wr, (.12, .12, .12), "fore" + tag, SKIN_C * .75, sides=20, n=12, mask=SKIN)

    PALM = [wr + V(0, 0, -.01), V(side * 1.01, .635, -2.13), V(side * 1.02, .64, -2.42), V(side * .97, .62, -2.70)]

    def palm(u, an, p):
        c = lerp(CLAW, EDGE, .45 * max(0, -math.sin(an)) + .35 * bump(u, .12, .12))
        c = lerp(c, SPOT, .88 * marble(p, 6.0, .47, .57))
        return lerp(c, BLACK, .8 * smooth((u - .80) / .2))

    def knuckle(u, an):
        return 1 + .075 * sum(bump(math.remainder(an - g, math.tau), 0, .13) for g in (.35, 1.05, 1.75, 2.5, -.5, 3.7)) * smooth(u / .15) * smooth((1 - u) / .2)
    s.tube(PALM,
           [(.13, .12), (.27, .205), (.30, .225), (.23, .165)], "claw" + tag, palm, n=26, sides=36, power=2.25, warp=knuckle, cap=.4)
    for g in (.35, 1.05, 1.75, 2.5):  # beaded knuckle rows
        for k in range(9):
            u = .16 + k * .085
            c = catmull(PALM, u)
            rr = catmull([V(.13, .12), V(.27, .205), V(.30, .225), V(.23, .165)], u)
            n = V(-math.cos(g), math.sin(g), 0)
            kk = (abs(n[0]) ** 2.25 + abs(n[1]) ** 2.25) ** (-1 / 2.25)
            s.bead(c + n * V(rr[0], rr[1], 0) * kk * 1.065, n, rng.uniform(.012, .021), "claw" + tag, lerp(CLAW, SPOT, .5), sides=5)
    finger = lambda u, an, p: lerp(lerp(CLAW, SPOT, .6 * marble(p, 6.0, .47, .57)), BLACK * 1.5, smooth((u - .08) / .35))
    fluted = lambda u, an: 1 + .07 * (bump(math.remainder(an - .6, math.tau), 0, .2) + bump(math.remainder(an - 2.5, math.tau), 0, .2)) * (1 - u)
    fo = [V(side * 1.10, .62, -2.52), V(side * 1.21, .605, -2.88), V(side * 1.12, .585, -3.22), V(side * .88, .57, -3.42)]
    s.tube(fo, [.155, .115, .078, .022], "claw" + tag, finger, n=18, sides=16, cap=1.6, mask=(.05, .35, .8), warp=fluted)
    hinge = V(side * .86, .62, -2.60)
    fi = [hinge, V(side * .74, .605, -2.88), V(side * .73, .585, -3.16), V(side * .86, .57, -3.36)]
    rig.bone("finger" + tag, "claw" + tag, hinge, fi[3])
    s.blob(hinge, (.12, .12, .11), "claw" + tag, SKIN_C * .5, sides=18, n=10, mask=SKIN)
    s.tube(fi, [.135, .095, .066, .020], "finger" + tag, finger, n=18, sides=16, cap=1.6, mask=(.05, .35, .8), warp=fluted)
    for k in range(9):
        for curve, bone, dx in ((fo, "claw" + tag, -side), (fi, "finger" + tag, side)):
            u = .22 + k * .08
            q, r = catmull(curve, u), float(catmull([V(.155), V(.115), V(.078), V(.022)] if curve is fo else [V(.135), V(.095), V(.066), V(.02)], u)[0])
            big = 1.5 if k in (1, 4) else 1.0
            s.bead(q + V(dx * r * .9, 0, 0), V(dx, 0, -.2), .019 * big, bone, BLACK * 3, mask=HORN, sides=5)
    s.hairs(around(wr, V(side * .97, .62, -2.6), .27), 60, .20, "claw" + tag, HAIR_C, rng, lean=(0, 0, -.2))
    s.hairs(around(V(side * 1.16, .6, -2.7), fo[2], .10), 24, .15, "claw" + tag, HAIR_C, rng, lean=(0, 0, -.2))
    s.hairs(around(el, wr, .19), 26, .16, "fore" + tag, HAIR_C, rng, lean=(0, 0, -.2))
    s.hairs(around(sh, el, .16), 20, .14, "arm" + tag, HAIR_C, rng, lean=(0, 0, -.2))
    # Jaws: swollen, pale at the root, black pointed tips.
    rig.bone("jaw" + tag, "front", V(side * .12, .54, -1.28), V(side * .10, .46, -1.58))
    s.tube([V(side * .13, .57, -1.20), V(side * .155, .54, -1.42), V(side * .125, .49, -1.54), V(side * .06, .45, -1.68)], [.125, .13, .085, .016], "jaw" + tag,
           lambda u, an, p: lerp(HONEY * .8, BLACK, smooth((u - .45) / .25)), n=26, sides=26, cap=1.5, mask=(.35, .2, .8))
    s.tube([V(side * .20, .52, -1.42), V(side * .205, .475, -1.56), V(side * .13, .44, -1.66)], [.062, .046, .012], "jaw" + tag, BLACK * 2, n=18, sides=16, cap=1.5, mask=HORN)
    s.hairs(around(V(side * .14, .53, -1.35), V(side * .13, .49, -1.55), .11, -2), 30, .12, "jaw" + tag, HAIR_C, rng, lean=(0, -.2, -.5))
    # Eyes: a big wet pair under heavy brows, and a cluster of three at each corner.
    e, look_at = V(side * .215, .90, -1.02), unit(V(side * .62, .22, -1.0))
    s.blob(e - look_at * .05, (.180, .165, .16), "front", lerp(DEEP, BACK, .5), axis=look_at, sides=32, n=18)
    s.blob(e + look_at * .018, (.142, .142, .142), "front", IRIS, axis=look_at, sides=36, n=30, mat=EYE)
    lid = [e + V(-side * .17, .015, -.10), e + V(side * -.03, .105, -.115) + look_at * .03, e + V(side * .13, .135, -.01), e + V(side * .17, .04, .12)]
    s.tube(lid, [.040, .066, .064, .035], "front", lambda u, an, p: lerp(DEEP * 1.3, EDGE, .7 * bump(u, .5, .3) * max(0, math.sin(an))), n=28, sides=18)
    s.tube([e + V(-side * .13, -.10, -.09) + look_at * .02, e + V(side * .03, -.150, -.06) + look_at * .03, e + V(side * .16, -.09, .05)], [.026, .042, .028], "front", DEEP * 1.4, n=20, sides=14)
    for k in range(3):
        q = V(side * (.335 + k * .040), .690 - .040 * (k == 1), -1.175 + k * .085)
        s.blob(q + V(0, -.012, .014), (.054, .050, .054), "front", DEEP, sides=16, n=10)
        s.blob(q + V(side * .012, .006, -.014), (.041, .041, .041), "front", BLACK * .6, sides=20, n=14, mat=EYE)

# Eight legs, alternating tetrapod with a slight front-to-back lag.
hips = [(-.98, -1.62), (-.72, -.92), (-.42, .02), (-.14, .98)]
for i, (hz, fz) in enumerate(hips):
    for side, tag in ((-1, "L"), (1, "R")):
        reach = (1.42, 1.62, 1.68, 1.58)[i]
        hip, foot = V(side * .42, .54, hz), V(side * reach, 0, fz)
        knee = lerp(hip, foot, .46) * V(1, 0, 1) + V(0, 1.02 + .05 * i, 0)
        ankle = lerp(hip, foot, .84) * V(1, 0, 1) + V(0, .27, 0)
        name = "leg%s%d" % (tag, i)
        rig.leg(name, "front" if i < 2 else "root", hip, knee, ankle, foot, (0.5 if (i + (side > 0)) % 2 else 0.0) + i * .05)

        def shin(u, an, p):
            return lerp(HONEY, SPOT, min(1, .85 * smooth((u - .74) / .12) + .8 * marble(p, 7.0, .52, .62) * max(0, math.sin(an) + .3)))
        body = "front" if i < 2 else "root"
        s.tube([V(side * .18, .46, hz + .02), lerp(V(side * .18, .46, hz), hip, .6) + V(0, -.03, 0), hip + V(side * .03, .02, 0)], [.13, .15, .10], body, lerp(HONEY, BACK, .5), n=18, sides=22, mask=LIMB)
        k1 = lerp(hip, knee, .20)
        s.segment([hip - (knee - hip) * .02, k1], [.095, .105], name + "a", shin, skin=HONEY * .4, n=4, sides=14, lip=.10)
        s.segment([k1, lerp(hip, knee, .62) + V(0, .035, 0), knee], [(.088, .115), (.098, .135), (.092, .105)], name + "a", shin, skin=HONEY * .4, sides=15, power=2.4, ridges=(1.0, 2.1, -1.57), ridge=.10)
        s.blob(knee, (.062, .062, .062), name + "a", HONEY * .35, sides=10, n=8, mask=SKIN)
        k2 = lerp(knee, ankle, .40)
        s.segment([knee, lerp(knee, k2, .5) + V(side * .012, .015, 0), k2], [(.085, .098), (.088, .105), (.078, .085)], name + "b", shin, skin=HONEY * .4, sides=14, power=2.3, ridges=(1.0, 2.1), ridge=.09)
        s.segment([k2 - unit(k2 - knee) * .01, lerp(k2, ankle, .5), ankle], [.070, .066, .058], name + "b", shin, skin=HONEY * .4, sides=12)
        s.blob(ankle, (.036, .036, .036), name + "b", HONEY * .35, sides=10, n=8, mask=SKIN)
        toe = lerp(ankle, foot, .55)
        s.segment([ankle, toe], [.050, .043], name + "c", shin, skin=HONEY * .4, n=4, sides=10)
        s.segment([toe, foot + V(0, .045, 0)], [.040, .033], name + "c", lambda u, an, p: lerp(HONEY, DEEP, .4 + .4 * u), skin=HONEY * .4, n=4, sides=9)
        out = unit((foot - hip) * V(1, 0, 1))
        across = np.cross(out, V(0, 1, 0))
        for c in (-1, 1):  # paired feet claws
            q = foot + V(0, .05, 0)
            s.tube([q, q + out * .07 + across * c * .03 + V(0, .012, 0), q + out * .125 + across * c * .05 + V(0, -.045, 0)], [.021, .017, .005], name + "c", BLACK * 2, n=6, sides=6, cap=1, mask=HORN)
        for q0, q1, r, bone, count, size in ((k1, knee, .11, name + "a", 16, .13), (knee, k2, .09, name + "b", 14, .13), (k2, ankle, .06, name + "b", 18, .14), (ankle, foot, .042, name + "c", 22, .09)):
            s.hairs(around(q0, q1, r), count, size, bone, HAIR_C, rng, lean=out * .3)
        for q in (k2, ankle):  # stout spurs at the joints
            s.spike(q + V(0, -.03, 0), q + out * .05 + V(side * .02, -.15, 0), .017, name + ("b" if q is k2 else "c"), DEEP, sides=8)

# Sparse hairs along the plate edges.
for i, w in enumerate(widths):
    def rim(r, i=i, w=w):
        a = r.uniform(.15, math.pi - .15)
        kk = (abs(math.cos(a)) ** 2.4 + math.sin(a) ** 2.4) ** (-1 / 2.4)
        return V(math.cos(a) * w * kk, .72 + (.31 - .012 * i) * math.sin(a) * kk, .07 + i * .215), V(math.cos(a), math.sin(a), .8)
    s.hairs(rim, 22, .10, "belly", HAIR_C, rng, lean=(0, 0, .5))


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
LASH = (-1.20, -.22, -.02, .20, .26, .22)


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
    carry(p, t, tail=.10 + .06 * math.sin(w), claws=.42, open_=1.35 + .25 * math.sin(w * 3))
    p.turn("sting", x=-.3 + .12 * math.sin(w * 2))


def windup(p, t):
    k = smooth(t / .55)
    shake = .02 * math.sin(t * 60) * smooth((t - .5) / .3)
    p.turn("root", x=.20 * (1 - k) - .10 * k, z=shake, move=(0, .12 * (1 - k) - .10 * k, .1 + .42 * k))
    tail_mix(p, k, 0)
    carry(p, t, tail=.10 * (1 - k), claws=.42 + .3 * k, open_=1.35 + .2 * k)
    p.turn("sting", x=-.3 * (1 - k))


def strike(p, t):
    hit = keys(t, (0, 0), (.22, 1), (.5, 1), (1, .55))
    k = 1 - hit
    p.turn("root", x=-.10 - .16 * hit, move=(0, -.10 * k + .16 * hit, .52 * k - .75 * hit))
    tail_mix(p, k, hit)
    carry(p, t, claws=lerp(.72, .10, hit), open_=lerp(1.55, .3, hit))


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
    p.turn("tail1", x=.29 * k)  # the lash drops flat and curls round on the ground
    for i in range(1, 6):
        p.turn("tail%d" % i, z=.30 * k)
    p.turn("sting", x=.10 * k)
    for leg in rig.legs:  # legs curl in
        p.feet[leg["name"]] = leg["joints"][3] * V(1 - .38 * k, 1, 1 - .3 * k) + V(0, .02 * k, 0)


build("scorpion", s, rig, {
    "idle": (3.0, 1, idle), "walk": (.80, 1, walk(.80, .26, .62, .015)), "run": (.44, 1, walk(1.15, .34, .55, .03, -.05, .4)),
    "threat": (1.6, 1, threat), "windup": (.8, 0, windup), "strike": (.55, 0, strike), "recover": (1.1, 0, recover),
    "hurt": (.4, 0, hurt), "stagger": (1.4, 0, stagger), "death": (1.5, 0, death)}, look=dict(granule=24.0, relief=.014))
