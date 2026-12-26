"""Course furniture: python tools/assets/vehicles/build_track.py [id ...]
Drawn at 1 unit = 1.5 cm like everything from kit.py."""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
from kit import V, Part, lin, reset, unit
from build_parts import finish, simple
import junk as J
import parts as P

TAU = math.tau


def hung_cloth(p, x0, x1, y, drop, colour, sag=.10, nu=46, nv=12, z=0.0):
    """Cloth tied along its top edge: scallops between ties, folds below."""
    f = lambda u, v: V(x0 + (x1 - x0) * u, y - sag * math.sin(u * math.pi) - .035 * abs(math.sin(u * math.pi * 7)) - drop * v * (1 + .05 * math.sin(u * 23)),
                       z + (.05 * math.sin(u * 31 + v * 2) + .035 * math.sin(u * 14 + 1)) * (.25 + v))
    U, W = np.linspace(0, 1, nu), np.linspace(0, 1, nv)
    rows = np.array([[f(u, v) for u in U] for v in W])
    c = lin(colour)
    cols = np.array([[c * (1 - .22 * v * (.5 + .5 * math.sin(u * 40))) for u in U] for v in W])
    p.grid(rows, "cloth", cols, closed=False, uvscale=(3, .8))
    for v in (0, 1):
        p.tube([f(u, v) for u in np.linspace(0, 1, 60)], .016, "cloth", c * .85, 6)
    return f


def daub(p, f, cu, cv, r, su, sv, colour, lift=.012, r0=0.0, n=26, wob=.05):
    for side in (-1, 1):
        rows = [[f(cu + (r0 + (r * (1 + wob * math.sin(a * 5 + cu * 40)) - r0) * k) * math.cos(a) / su, cv + (r0 + (r - r0) * k) * math.sin(a) / sv) + V(0, 0, side * lift) for a in np.linspace(0, TAU, n)] for k in np.linspace(0, 1, 3)]
        p.grid(rows, "cloth", lin(colour), closed=False)


def arch(p):
    p.detail = .5
    X, H = 3.15, 3.95
    for s in (-1, 1):
        # Two crossed sticks a side, one leaning in: a tripod with the brace.
        p.twig(V(s * (X + .12), -.30, .05), V(s * (X - .10), H + .45, -.04), .165, .06, .78, 22, 1, paint=[(.50, .535, "#f2e3c0"), (.55, .62, "#c4502f"), (.635, .665, "#f2e3c0")])
        p.twig(V(s * (X + .62), -.25, -.42), V(s * (X - .02), H - .55, .06), .110, .07, .75, 17)
        p.twig(V(s * (X + .42), -.25, .62), V(s * (X + .0), H - 1.15, -.02), .100, .05, .75, 16)
        p.lash(V(s * (X - .02), H - .72, .02), V(1, 0, 0), V(0, 0, 1), .34, .34, 6, .030)
        p.lash(V(s * (X + .02), H - 1.30, .02), V(1, 0, 0), V(0, 0, 1), .34, .34, 5, .030, tail=False)
        # Diagonal brace to the beam.
        p.twig(V(s * (X - .02), H - 1.05, .10), V(s * (X - 1.25), H + .10, .10), .085, .03, .85, 15)
        p.cross_lash(V(s * (X - .08), H + .02, .0), V(0, 0, 1), V(1, 0, 0), V(0, 1, 0), .30, .26, .030, 4)
        p.lash(V(s * (X - 1.18), H + .04, .04), V(0, 1, 0), V(0, 0, 1), .22, .22, 4, .026, tail=s > 0)
        # Feet wedged with stones.
        for i in range(6):
            a = i / 6 * TAU + s
            r = p.rng.uniform(.13, .24)
            p.blob(V(s * (X + .14) + math.cos(a) * .36, .04, .05 + math.sin(a) * .36), V(r, r * .75, r * .9), "stone", V(1, .96, .88) * p.rng.uniform(.7, 1.1), 16, 11, .10)
    # Two beams, one spliced from shorter sticks, running past the posts.
    p.twig(V(-X - .55, H + .02, -.10), V(.35, H + .10, -.11), .125, .05, .85, 19, 1)
    p.twig(V(-.35, H - .06, -.10), V(X + .62, H + .06, -.12), .130, .05, .85, 19, 1)
    p.lash(V(-.12, H + .02, -.10), V(0, 1, 0), V(0, 0, 1), .28, .22, 7, .028)
    p.lash(V(.16, H + .02, -.10), V(0, 1, 0), V(0, 0, 1), .28, .22, 5, .028, tail=False)
    # Banner, tied on with separate loops.
    f = hung_cloth(p, -2.05, 2.05, H - .22, .86, "#f0dfb8", .09)
    w, h = 4.10, .86
    for i in range(12):
        u = (i + .5) / 12
        q = np.linspace(0, TAU * 1.3, 24)
        c = f(u, 0)
        p.cord(c + np.stack([(q / TAU - .6) * .03, .11 + .17 * np.cos(q), -.05 + .16 * np.sin(q)], 1), .016, (1, 1, 1), 8)
    daub(p, f, .5, .50, .30, w, h, "#c4502f", r0=.205)
    daub(p, f, .5, .50, .055, w, h, "#c4502f")
    for i in range(4):          # button holes: the emblem is a wheel
        a = i / 4 * TAU + .78
        daub(p, f, .5 + .115 * math.cos(a) / w, .5 + .115 * math.sin(a) / h, .034, w, h, "#3f8f8a", n=12)
    for s in (-1, 1):
        for i in range(5):
            daub(p, f, .5 + s * (.145 + i * .068), .5 + .10 * (-1) ** i, .085 - .008 * i, w, h, ("#3f8f8a", "#c4502f")[i % 2], n=14, wob=.12)
    # A maple key on each post, set to spin in the wind.
    for s in (-1, 1):
        q = Part(60 + s)
        P.samara(q, V(0, 0, 0), V(s * .8, .55, .1), V(0, 0, 1), 1.30, .42)
        P.samara(q, V(0, 0, 0), V(-s * .8, .55, -.1), V(0, 0, 1), 1.30, .42, .92)
        for v, fa, u, m, c in q.chunks:
            p.chunks.append((v + V(s * (X - .10), H + .50, -.04), fa + p.n, u, m, c))
        p.n += q.n


def pole(p):
    p.twig(V(0, -.35, 0), V(.05, 3.50, .02), .085, .06, .72, 14, 1, paint=[(.88, .91, "#f2e3c0"), (.92, .955, "#c4502f")])
    p.lash(V(.045, 3.34, .02), V(1, 0, 0), V(0, 0, 1), .10, .10, 5, .020)
    for i in range(5):
        a, r = i / 5 * TAU, p.rng.uniform(.10, .19)
        p.blob(V(math.cos(a) * .21, .05, math.sin(a) * .21), V(r, r * .75, r), "stone", V(1, .96, .88) * p.rng.uniform(.7, 1.1), 14, 9, .1)


def pennant(p):
    """Torn cloth triangle hanging from y = 0, .52 wide and .66 deep in cm."""
    W, H = .52 / 1.5, .66 / 1.5
    f = lambda s, t: V((s - .5) * W * (1 - t * .96), -H * t, .035 * math.sin(s * 3.1 + t * 2) * t + .010 * math.sin(t * 9))
    rows = [[f(s, t) for s in np.linspace(0, 1, 7)] for t in np.linspace(0, 1, 9)]
    cols = np.array([[V(1, 1, 1) * (1 - .18 * t) * (.9 + .1 * math.sin(s * 9 + t * 7)) for s in np.linspace(0, 1, 7)] for t in np.linspace(0, 1, 9)])
    p.grid(rows, "cloth", cols, closed=False, uvscale=(.3, .4))
    for s in (0, 1):
        p.tube([f(s, t) for t in np.linspace(0, 1, 8)], .007, "cloth", V(.8, .8, .8), 4, ends=False)
    p.tube([f(s, 0) + V(0, .006, 0) for s in np.linspace(0, 1, 5)], .022, "cloth", V(.82, .82, .82), 6)


def pennon(p):
    """Racing colours on a splinter tied to the hull: 2.6 cm tall."""
    p.twig(V(0, -.18, 0), V(.03, 1.55, .03), .020, .02, .7, 9)
    f = lambda s, t: V(.03 + .04 * math.sin(s * 5) * s, 1.50 - .17 * t * (1 - s * .75) - .10 * s * s - .06 * s, .03 + .62 * s + .02 * math.sin(t * 5 + s * 8))
    rows = [[f(s, t) for s in np.linspace(0, 1, 18)] for t in np.linspace(-1, 1, 9)]
    cols = np.array([[V(1, 1, 1) * (.88 + .12 * math.sin(s * 14 + t * 3)) for s in np.linspace(0, 1, 18)] for t in np.linspace(-1, 1, 9)])
    p.grid(rows, "cloth", cols, closed=False, uvscale=(.5, .3))
    for t in (-.8, .05, .85):
        c = f(0, t)
        a = np.linspace(0, TAU * 1.5, 20)
        p.cord(c + np.stack([.030 * np.cos(a), (a / TAU - .7) * .02, .030 * np.sin(a)], 1), .008, (1, 1, 1), 6)
    p.lash(V(0, .02, 0), V(1, 0, 0), V(0, 0, 1), .040, .040, 4, .012, tail=False)


def pebbles():
    objs = []
    for i, (sq, tone, bump) in enumerate(((.80, "#d9cbb4", .09), (.66, "#a98d74", .13), (.92, "#8e8a86", .07), (.72, "#c79a72", .11))):
        p = Part(70 + i)
        p.blob(V(0, 0, 0), V(1, sq, .86) / 1.5, "stone", lin(tone), 22, 15, bump, (3, 2))
        objs.append(p.object(f"pebble{i}"))
    finish("track_pebbles", objs, None, strength=0.0)


def kerb(p):
    """A match snapped off short and driven in, 1.5 cm showing."""
    P.match(p, V(0, -.35, 0), V(.02, .92, .01), .067)


def nectar(p):
    petal = [[V(x * .62 * (1 - .75 * abs(z) ** 2.2), .02 + .10 * x * x + .05 * z * z + .012 * math.sin(z * 9 + x * 4), z * .70) for x in np.linspace(-1, 1, 14)] for z in np.linspace(-.98, .98, 20)]
    c = np.array([[lin("#f3b9c0") * (1 - .3 * abs(z)) + lin("#fff3e2") * .3 * abs(z) for x in np.linspace(-1, 1, 14)] for z in np.linspace(-.98, .98, 20)])
    p.grid(petal, "cloth", c, closed=False, uvscale=(.4, .4))
    ring = lambda y, r, n=36: np.stack([r * np.cos(np.arange(n) / n * TAU) * (1 + .03 * np.sin(3 * np.arange(n) / n * TAU)), np.full(n, y), r * np.sin(np.arange(n) / n * TAU)], 1)
    J.solid(p, [ring(y, r) for y, r in ((.03, .30), (.05, .345), (.12, .365), (.22, .345), (.32, .285), (.39, .20), (.43, .10), (.44, .01))], "nectar")
    p.blob(V(.42, .10, .20), V(.09, .07, .09), "nectar", (1, 1, 1), 14, 9)
    p.blob(V(-.30, .08, -.42), V(.06, .05, .06), "nectar", (1, 1, 1), 12, 8)


def gum(p):
    p.blob(V(0, .06, 0), V(.60, .20, .52), "gum", (1, 1, 1), 40, 22, .10)
    p.blob(V(.30, .10, -.20), V(.30, .19, .26), "gum", V(1.05, 1, 1), 26, 14, .10)
    p.blob(V(-.32, .06, .28), V(.26, .13, .24), "gum", V(.95, .95, .95), 24, 14, .10)
    for i in range(7):       # pulled strings
        a = i * 1.9
        s, e = V(math.cos(a) * .42, .08, math.sin(a) * .36), V(math.cos(a + .3) * .92, .01, math.sin(a + .3) * .84)
        q = [s + (e - s) * t + V(0, .10 * math.sin(t * math.pi), 0) for t in np.linspace(0, 1, 9)]
        p.tube(q, .035 - .022 * np.sin(np.linspace(0, 1, 9) * math.pi) , "gum", (1, 1, 1), 7)


BUILD = {
    "pennon": lambda: simple("pennon", 57, pennon, None, strength=.4),
    "arch": lambda: simple("track_arch", 51, arch, 0.0), "pole": lambda: simple("track_pole", 52, pole, 0.0),
    "pennant": lambda: simple("track_pennant", 53, pennant, None, strength=0.0), "pebbles": pebbles,
    "kerb": lambda: simple("track_kerb", 54, kerb, 0.0), "nectar": lambda: simple("track_nectar", 55, nectar, 0.0, strength=.5), "gum": lambda: simple("track_gum", 56, gum, 0.0),
}

if __name__ == "__main__":
    reset()
    for id in sys.argv[1:] or BUILD:
        BUILD[id]()
        print("BUILT", id, flush=True)
