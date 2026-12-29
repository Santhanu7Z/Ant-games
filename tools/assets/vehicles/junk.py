"""Finds a person left in the yard, reworked by ants: set 1 shapes.
Space: the mount the part sits on is the origin, y up, -Z forward. Drawn at
1 unit = 1.5 cm (kit.UNIT); the finished models are true size."""
import math
import numpy as np
from kit import V, Part, lin, unit, frames, lengths
import parts as P

TAU = math.tau
CREAM, RUST, TEAL = lin("#f2e3c0"), lin("#c4502f"), lin("#3f8f8a")
ss = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1))


def solid(p, rows, mat, color=(1, 1, 1), closed=True, caps=True, uvscale=(1, 1), vlen=None):
    """A closed skin whose faces point outwards whichever way it was laid."""
    rows = np.asarray(rows, float)
    q = rows
    a, b, c = q[:-1], np.roll(q, -1, 1)[:-1], q[1:]
    out = np.einsum("...i,...i->...", np.cross(b - a, c - a), a - q.mean((0, 1))).sum() < 0
    p.grid(rows, mat, color, closed=closed, uvscale=uvscale, flip=out, vlen=vlen)
    if caps:
        k = np.asarray(color, float)
        p.cap(rows[0], mat, k[0, 0] if k.ndim == 3 else k, flip=not out)
        p.cap(rows[-1], mat, k[-1, 0] if k.ndim == 3 else k, flip=out)


def loop(p, center, e1, e2, h1, up, down, turns=3, r=.020, creep=None, power=3.0, color=(1, 1, 1), tail=True):
    """Twine wound round a joint in the plane (e1, e2): h1 either way along
    e1, `up` and `down` along e2."""
    e1, e2 = unit(np.asarray(e1, float)), unit(np.asarray(e2, float))
    ax = np.cross(e1, e2)
    t = np.linspace(0, turns * TAU, int(turns * 34))
    c, s = np.cos(t), np.sin(t)
    k = (np.abs(c) ** power + np.abs(s) ** power) ** (-1 / power)
    creep = r * 2.0 if creep is None else creep
    path = np.asarray(center, float) + np.outer(k * c * (h1 + r), e1) + np.outer(k * s * (np.where(s > 0, up, down) + r), e2) + np.outer((t / TAU - turns / 2) * creep, ax)
    path += p.rng.normal(0, .0012, path.shape)
    p.cord(path, r, color, 14)
    if tail:
        p.knot(path[0], unit(path[0] - np.asarray(center, float)), ax, r)


# -- plastic spoon ----------------------------------------------------------
SPOON = "#3fa294"
_Z = [-1.36, -1.0, -.75, -.48, -.15, .3, .8, 1.34]
_Y = [.255, .275, .300, .345, .405, .440, .455, .500]
BOWL_C, BOWL_A = .46, .88


def _curve(z, xs, ys):
    """Smooth interpolation (cubic Hermite)."""
    xs, ys = np.array(xs), np.array(ys)
    m = np.gradient(ys, xs)
    i = np.clip(np.searchsorted(xs, z) - 1, 0, len(xs) - 2)
    h = xs[i + 1] - xs[i]
    t = (z - xs[i]) / h
    return (2*t**3-3*t**2+1)*ys[i] + (t**3-2*t**2+t)*h*m[i] + (-2*t**3+3*t**2)*ys[i+1] + (t**3-t**2)*h*m[i+1]


def spoon_half(z):
    s = np.clip(np.abs((z - BOWL_C) / BOWL_A), 0, 1)
    bowl = .655 * np.maximum(1 - s ** 2.25, 0) ** .56 * (1 + .05 * (z - BOWL_C))
    grip = np.interp(z, [-1.36, -.95, -.5, -.2], [.205, .165, .125, .0]) * (z < -.2)
    return (bowl ** 5 + grip ** 5) ** .2


def spoon_top(z, v):
    """Height of the upper face; v is -1..1 across."""
    s = np.clip(np.abs((z - BOWL_C) / BOWL_A), 0, 1)
    depth = .285 * np.maximum(1 - s ** 2.1, 0) ** .75
    y = _curve(z, _Z, _Y) - depth * np.maximum(1 - np.abs(v) ** 2.5, 0) ** .95
    grip = ss(-z, .35, .62)
    y += grip * (.030 * np.exp(-(v / .30) ** 2) + .022 * ss(np.abs(v), .70, .92))
    return y


def spoon_at(x, z):
    return float(spoon_top(np.float64(z), np.clip(x / max(.01, float(spoon_half(np.float64(z)))), -1, 1)))


def spoon(p):
    rng = p.rng
    zs = np.concatenate([np.linspace(-1.36, -.45, 34), np.linspace(-.43, 1.1, 62), BOWL_C + BOWL_A * np.sin(np.linspace(np.arcsin((1.115 - BOWL_C) / BOWL_A), math.pi / 2 - .012, 16))])
    vs = np.sin(np.linspace(-math.pi / 2, math.pi / 2, 31))
    T = .036
    top = np.zeros((len(zs), len(vs), 3))
    bites = [(.05, -1, .05, .06), (.98, 1, .07, .07), (.62, -1, .03, .05), (-.80, 1, .035, .05)]
    jag = np.interp(np.arange(31), [0, 4, 7, 11, 14, 18, 22, 26, 30], [.02, .10, .03, .13, .06, .16, .02, .09, .0])
    for i, z in enumerate(zs):
        w = float(spoon_half(np.float64(z)))
        for j, v in enumerate(vs):
            x = v * w
            for bz, side, deep, wide in bites:   # nibbled out of the rim
                if v * side > .8:
                    x -= side * deep * math.exp(-((z - bz) / wide) ** 2) * (abs(v) - .8) / .2
            zz = z + jag[j] * max(0.0, 1 - (z + 1.36) / .22)
            top[i, j] = V(x, float(spoon_top(np.float64(z), np.float64(v))), zz)
    dz, dv = np.gradient(top, axis=0), np.gradient(top, axis=1)
    n = np.cross(dz, dv)
    n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-9
    n *= np.where(n[..., 1:2] < 0, -1, 1)
    thick = T * (1 - .45 * ss(np.abs(vs), .55, 1))[None, :, None]
    under = top - n * thick
    rows, cols = [], []
    base = lin(SPOON)
    zz = zs[:, None]
    wear = .5 + .5 * np.sin(zz * 9 + vs * 4) * np.sin(vs * 7 - zz * 3)
    for i in range(len(zs)):
        def rim(a, b, out):
            m, r = (a + b) / 2, np.linalg.norm(a - b) * .62
            up = unit(a - b)
            return [m + out * r * math.sin(t) + up * r * math.cos(t) for t in (.75, 1.2, math.pi / 2, 1.95, 2.4)]
        right = rim(top[i, -1], under[i, -1], V(1, .10, 0))
        left = rim(under[i, 0], top[i, 0], V(-1, .10, 0))
        rows.append(np.vstack([top[i], right, under[i, ::-1], left]))
        pale = float(1 - ss(zs[i], -1.36, -1.22)) ** 1.5      # plastic whitens where it snapped
        k = []
        for part, m in ((0, 31), (1, 5), (2, 31), (3, 5)):
            for j in range(m):
                v = abs(vs[j]) if part in (0, 2) else 1.0
                fade = (.30 if part == 0 else .06) + .16 * v ** 6 + .10 * wear[i, j if m == 31 else 0]
                c = base * (1 - fade) + lin("#d5e6d6") * fade
                if part in (1, 3):
                    c = base * .45 + lin("#e2f3e4") * .55
                k.append(c * (1 - pale) + V(.92, .95, .90) * pale)
        cols.append(k)
    solid(p, rows, "spoonplastic", np.array(cols), uvscale=(1, .62), vlen=zs)
    # A mandible-cut slot with thread whipped over it, to stop a crack.
    crack = np.array([V(.02 + .05 * math.sin(k * 7), spoon_at(.02, -.98 + k * .30) + .006, -.98 + k * .30) for k in np.linspace(0, 1, 9)])
    p.tube(crack, [.003, .006, .007, .008, .008, .007, .006, .004, .002], "spoonplastic", V(.95, .97, .93), 5)
    for k in (.2, .42, .64, .85):
        z = -.98 + k * .30
        a = [V(x, spoon_at(x, z) + .014, z + x * .25) for x in np.linspace(-.07, .10, 7)]
        p.cord(a, .0105, (1, 1, 1), 10)


def _outer(z, v):
    """Point, outward normal and lengthwise tangent on the bowl's underside."""
    e = .01
    def at(z, v):
        w = float(spoon_half(np.float64(z)))
        return V(v * w, float(spoon_top(np.float64(z), np.float64(v))), z)
    c, a, b = at(z, v), at(z + e, v), at(z, v + (e if v < 0 else -e))
    t = unit(a - c)
    n = unit(np.cross(t, b - c))
    if n[0] * v < 0:
        n = -n
    return c + n * .034, n, t


def axle(p, z, half, r=.056):
    """Crossbar on the wheel centres, with a peg outside each wheel."""
    p.twig(V(-half, 0, z), V(half, 0, z), r, .006, .92, 16, 0, None, .8)
    p.twig(V(half - .06, 0, z), V(half + .13, .002, z), r * .62, .002, .95, 12, 0, None, .6)
    p.twig(V(-half + .06, 0, z), V(-half - .13, .002, z), r * .62, .002, .95, 12, 0, None, .6)
    for s in (-1, 1):
        p.twig(V(s * (half + .105), -.075, z + .004), V(s * (half + .110), .080, z - .006), .015, 0, .8, 9)


def block(p, c, size, tint="#d9b07a", mat="matchwood", soft=.18, rough=.010):
    """Whittled chock with softened, uneven edges."""
    hx, hy, hz = np.asarray(size, float) / 2
    rows = []
    for t, k in ((-1, .80), (-.93, .95), (-.5, 1), (0, 1.0), (.5, 1), (.93, .95), (1, .80)):
        a = np.arange(24) / 24 * TAU
        q = (np.abs(np.cos(a)) ** 7 + np.abs(np.sin(a)) ** 7) ** (-1 / 7)
        j = 1 + p.rng.normal(0, rough, 24)
        rows.append(np.stack([c[0] + hx * k * q * np.cos(a) * j, c[1] + hy * k * q * np.sin(a) * j, np.full(24, c[2] + hz * t)], 1))
    solid(p, rows, mat, lin(tint), uvscale=(2, 1))


def bored(p, c, half, wide=.036):
    """A hole melted through the bowl for a lashing: a dark slot with the
    raised, whitened lip that hot plastic leaves. half: length across X."""
    a = np.linspace(0, TAU, 41)[:-1]
    e = .55
    ring = lambda k, lift: np.array([V(c[0] + np.sign(math.cos(t)) * abs(math.cos(t)) ** e * (half + k), 0, c[2] + np.sign(math.sin(t)) * abs(math.sin(t)) ** .8 * (wide + k)) for t in a])
    def lay(k, lift):
        q = ring(k, lift)
        for v in q:
            v[1] = spoon_at(v[0], v[2]) + lift
        return q
    solid(p, [lay(-.010, .003), lay(0, .017), lay(.012, .024), lay(.026, .016), lay(.036, -.004)], "spoonplastic", np.array([[lin("#9ccfc2")] * 40, [lin("#e2f1e6")] * 40, [lin("#e2f1e6")] * 40, [lin("#a4d3c6")] * 40, [lin(SPOON)] * 40]), caps=False)
    m = lay(-.004, .006)
    p.cap(m, "spoonplastic", lin("#0f2320"))
    p.cap(m, "spoonplastic", lin("#0f2320"), flip=True)


def fit_spoon_rear(p):
    z = .78
    axle(p, z, .70, .062)
    for s in (-1, 1):
        x = s * .30
        y = spoon_at(x, z)
        block(p, V(x, .055 + (y - .10) / 2, z), V(.17, y - .06, .20))
        for k in (-.055, 0, .055):
            top = spoon_at(x + k, z)
            loop(p, V(x + k, 0, z), V(0, 0, 1), V(0, 1, 0), .105, top + .008, .062, 1.0, .0195, 0, 3.4, tail=k == .055 and s > 0)
        for dz in (-.125, .125):
            bored(p, V(x, 0, z + dz), .098)
    for s in (-1, 1):   # struts to the rim
        a, b = V(s * .56, .03, z), _outer(z - .20, s * .93)[0] + V(s * .02, 0, 0)
        p.twig(a, b, .030, .01, .85, 10)
        loop(p, V(s * .56, .01, z), V(0, 0, 1), V(0, 1, 0), .062, .066, .062, 2.5, .015, tail=False)


def fit_spoon_front(p):
    z = -1.04
    axle(p, z, .44, .052)
    y = spoon_at(0, z)
    block(p, V(0, .035 + (y - .05) / 2, z), V(.20, y - .075, .17))
    for d in (1, -1):
        loop(p, V(0, 0, z), V(1, 0, d * .75), V(0, 1, 0), .20, y + .030, .056, 2.6, .0195, .040, 3.2, tail=d > 0)


def fit_spoon_middle(p):
    z = -.20
    axle(p, z, .60, .054)
    y = spoon_at(0, z)
    block(p, V(0, .04 + (y - .06) / 2, z), V(.30, y - .08, .18))
    for x in (-.10, .10):
        loop(p, V(x, 0, z), V(0, 0, 1), V(0, 1, 0), .10, spoon_at(x, z) + .008, .056, 2.6, .0195, tail=x > 0)
        for dz in (-.12, .12):
            bored(p, V(x, 0, z + dz), .075)


def fit_tail(p):
    """Fork behind the bed for one wheel as big as a bottle cap. Origin: the
    hub. The bed's back end is 1.2 drawn units in front of it."""
    for s in (-1, 1):
        p.twig(V(s * .52, .30, -1.62), V(s * .34, -.01, .13), .066, .035 * s, .85, 15, 1)
        p.twig(V(s * .36, -.02, -1.45), V(s * .33, .05, -.35), .042, .02, .85, 11)
        loop(p, V(s * .345, 0, 0), V(0, 0, 1), V(0, 1, 0), .062, .062, .062, 3.5, .0165, tail=s > 0)
        p.lash(V(s * .385, .06, -.42), V(0, 1, 0), V(1, 0, 0), .10, .075, 3, .0165, tail=False)
    p.twig(V(-.72, .20, -1.28), V(.72, .21, -1.28), .058, .008, .9, 13)
    for s in (-1, 1):
        p.cross_lash(V(s * .475, .225, -1.28), V(0, 1, 0), V(1, 0, 0), V(0, 0, 1), .16, .10, .0185, 3)
    p.twig(V(-.42, 0, 0), V(.42, .002, 0), .046, .002, .95, 12)


def fit_spoon_nose(p):
    for s in (-1, 1):
        p.twig(V(s * .115, .175, -.92), V(s * .175, -.02, -1.74), .042, .022 * s, .82, 13)
    p.twig(V(-.25, 0, -1.66), V(.25, 0, -1.66), .030, .002, .95, 11)
    p.twig(V(-.20, .185, -1.18), V(.20, .175, -1.18), .036, .006, .9, 11)
    for s in (-1, 1):
        loop(p, V(s * .172, 0, -1.665), V(0, 0, 1), V(0, 1, 0), .046, .046, .046, 3, .0145, tail=False)
    loop(p, V(0, .20, -1.02), V(1, 0, 0), V(0, 1, 0), .185, .105, .065, 4, .019)
    loop(p, V(0, .20, -1.19), V(1, 0, 0), V(0, 1, 0), .200, .095, .065, 3, .019, tail=False)


def tiller(p):
    """Whittled bar on a bent post. Origin: the middle of the bar, between
    the driver's fists; it turns about Y with the steering."""
    p.twig(V(.01, -.27, -.24), V(0, -.010, -.002), .022, .018, .85, 11)
    p.twig(V(-.250, 0, .010), V(.255, 0, .008), .0175, .010, .95, 11, 0, None, .7, paint=[(.05, .30, "#c4502f"), (.70, .95, "#c4502f")])
    p.cross_lash(V(0, -.005, 0), V(0, 0, 1), V(1, 0, 0), V(0, 1, 0), .036, .030, .0085, 3)
    p.lash(V(.006, -.20, -.18), V(1, 0, 0), V(0, 1, 0), .034, .040, 3, .009, tail=False)


def grab(p):
    """Hand hold beside the seat: a bent peg lashed to the deck with a fat
    cord grip. Origin: the middle of the grip, inside a closed fist. Made for
    the right hand; the left one is mirrored."""
    p.twig(V(.050, -.150, .030), V(-.004, .062, -.012), .020, .012, .9, 11)
    p.twig(V(.050, -.135, -.075), V(.012, -.030, -.008), .013, .006, .8, 9)
    a = np.linspace(0, TAU * 6, 110)
    k = np.linspace(-.036, .036, 110)
    p.cord(np.stack([.024 * np.cos(a) - k * .25, k, .024 * np.sin(a) - k * .2], 1), .0072, (1, 1, 1), 6)
    p.lash(V(.030, -.085, .018), V(1, 0, 0), V(0, 0, 1), .026, .030, 3, .0075, tail=False)


def footrest(p):
    """Peg bar under the driver's soles. Origin: its upper side."""
    p.twig(V(-.25, -.028, 0), V(.25, -.026, 0), .026, .004, .92, 11)
    for s in (-1, 1):
        p.twig(V(s * .19, -.17, .03), V(s * .185, -.008, -.005), .022, .002, .9, 10)
        p.lash(V(s * .187, -.028, 0), V(1, 0, 0), V(0, 1, 0), .034, .034, 2, .0085, tail=False)


# -- pencil mast ------------------------------------------------------------
def hexrod(p, y0, y1, r, tint, gnaw=(), bare="#e0b57c", mat="pencil", axis=1, sides=30, step=.022, twist=.0):
    """Hexagonal pencil along +Y with worn edges and tooth-marked dents."""
    ys = np.arange(y0, y1 + step / 2, step)
    a = np.arange(sides) / sides * TAU
    six = np.cos(math.pi / 6) / np.cos((a + twist) % (TAU / 6) - TAU / 12)
    six = np.minimum(six, .985)
    c0, c1 = lin(tint), lin(bare)
    rows, cols = [], []
    for y in ys:
        k = np.ones(sides) * r * six
        chew = np.zeros(sides)
        for g, amount in gnaw:
            for t in range(7):
                gy, ga = g + .035 * math.sin(t * 2.4 + g), t * TAU / 7 + g * 5
                d = np.hypot((y - gy) / .030, ((a - ga + math.pi) % TAU - math.pi) / .34)
                hit = np.clip(1.15 - d, 0, 1)
                chew = np.maximum(chew, hit)
                k -= amount * r * ss(hit, 0, .8)
        edge = ss(six, .95, .985) * .55 * (.5 + .5 * np.sin(y * 31 + a * 3))
        m = np.clip(chew * 1.6 + edge, 0, 1)[:, None]
        rows.append(np.stack([k * np.cos(a), np.full(sides, y), k * np.sin(a)], 1))
        cols.append(c0 * (1 - m) + c1 * m)
    solid(p, rows, mat, np.array(cols), uvscale=(1, 1), vlen=ys)


def ferrule(p, y, r, eraser=True):
    prof = [(0, 1.0), (.012, 1.10), (.03, 1.12), (.045, 1.05), (.060, 1.12), (.075, 1.05), (.090, 1.12), (.12, 1.10), (.15, 1.10), (.155, 1.0)]
    ring = lambda yy, rr, n=28: np.stack([rr * np.cos(np.arange(n) / n * TAU), np.full(n, yy), rr * np.sin(np.arange(n) / n * TAU)], 1)
    prof = [(0, 1.0), (.012, 1.10), (.03, 1.12), (.042, 1.12), (.050, 1.03), (.060, 1.03), (.068, 1.12), (.088, 1.12), (.096, 1.03), (.106, 1.03), (.114, 1.12), (.14, 1.11), (.15, 1.10), (.155, 1.0)]
    rows = [ring(y + a, r * b, 60) for a, b in prof]
    t = np.arange(60) / 60 * TAU
    for q, (h, b) in zip(rows, prof):
        q *= 1 - ((.10 * np.exp(-((t - 1.2) / .30) ** 2) + .07 * np.exp(-((t - 3.9) / .22) ** 2)) * math.exp(-((h - .09) / .06) ** 2))[:, None] * V(1, 0, 1)
    tones = [lin("#e2bd6c") * (1.12 if b > 1.08 else .50) * (.9 + .15 * np.sin(t * 3 + h * 40))[:, None] for h, b in prof]
    solid(p, rows, "ferrule", np.array(tones))
    if eraser:
        rows = [ring(y + .14 + h, r * k, 90) for h, k in ((0, .98), (.03, 1.0), (.06, .995), (.085, .975), (.105, .94), (.120, .88), (.130, .80), (.137, .66), (.140, .45), (.141, .20), (.141, .01))]
        t = np.arange(90) / 90 * TAU
        for i, q in enumerate(rows):          # rubbed down more on one side
            q *= 1 + (.016 * np.sin(t * 3 + i * .5) + .010 * np.sin(t * 7 - i))[:, None] * V(1, 0, 1)
            q[:, 1] -= max(0, i - 2) * .0065 * (.5 + .5 * np.cos(t - 1.1)) * np.linalg.norm(q[:, [0, 2]], axis=1) / r
        tones = [lin("#d98b80") * (1 - w * .75 * np.clip(.55 + .6 * np.sin(t * 2 + 1) * np.sin(t * 5), 0, 1))[:, None] for w in (.2, .2, .25, .3, .38, .45, .45, .40, .25, .10, .0)]
        solid(p, rows, "rubber", np.array(tones))
        for _ in range(9):                    # crumbs it has shed
            a, k = p.rng.uniform(0, TAU), p.rng.uniform(.3, 1.02)
            s = p.rng.uniform(.004, .008)
            p.blob(V(math.cos(a) * r * k, y + .14 + .141 - .02 * k - .10 * max(0, k - .93) * 10 * p.rng.random(), math.sin(a) * r * k), V(s * 1.6, s * .8, s), "rubber", lin("#b06a64") * p.rng.uniform(.5, 1.0), 7, 5, .2)


def mix3(a, b, t):
    return a * (1 - t) + b * t


def stub(p, y0, y1, tip, r, paint, bites):
    """Sharpened hexagonal pencil along +Y: flat lacquered sides ending in the
    scallops a sharpener leaves, bare cedar, a graphite point."""
    n = 300
    a = np.arange(n) / n * TAU
    hexa = r * np.minimum(np.cos(math.pi / 6) / np.cos(a % (TAU / 6) - TAU / 12), .994)
    slope = r / (tip - y1)
    cone = lambda y: np.maximum((tip - y) * slope, .007)
    edge = tip - hexa / slope + .004 * np.sin(a * 17) + .003 * np.sin(a * 31 + 1)
    red = lin(paint) * .84
    def bitten(yy):
        k, bare = hexa.copy(), np.zeros(n)
        for by, ba, deep in bites:
            d = np.hypot((yy - by) / .020, ((a - ba + math.pi) % TAU - math.pi) / .17)
            k -= deep * r * np.clip(1.1 - d, 0, 1) ** .7
            bare = np.maximum(bare, ss(1.0 - d, .0, .16))
        return k, bare
    rows, cols = [], []
    corner = ss(np.cos(a * 6 + math.pi), .90, 1.0)
    rubs = [(p.rng.integers(6) * TAU / 6 + TAU / 12, p.rng.uniform(y0, y1), .015 + .20 * p.rng.random() ** 2, .04 + .15 * p.rng.random() ** 1.5) for _ in range(22)]
    rubs += [(p.rng.uniform(0, TAU), p.rng.uniform(y0 + .1, y1), p.rng.uniform(.10, .30), p.rng.uniform(.012, .022)) for _ in range(16)]      # long scratches
    dings = [(p.rng.uniform(0, TAU), p.rng.uniform(y0, y1 * .98), p.rng.uniform(.012, .034), p.rng.uniform(.06, .16)) for _ in range(20)]
    for t in np.linspace(0, 1, 430):
        yy = y0 + (edge - y0) * t
        k, bare = bitten(yy)
        rub, grey, lip = ss(corner + .55 * np.sin(yy * 9 + a * 2) + .30 * np.sin(yy * 31 + a * 5) + .18 * np.sin(yy * 97 - a * 11), 1.30, 1.38), np.zeros(n), np.zeros(n)
        for ra, ry, ly, la in rubs:       # corners knocked back to the wood, each a different size
            d = ((yy - ry) / ly) ** 2 + (((a - ra + math.pi) % TAU - math.pi) / la) ** 2 + .30 * np.sin(yy * (38 + 20 * la) + a * 9 + ra * 7) + .22 * np.sin(yy * 113 - a * 15 + ry * 40) + .10 * np.sin(a * 61 + yy * 37 + ra * 11)
            rub = np.maximum(rub, ss(1.0 - d, 0, .03))
            lip = np.maximum(lip, ss(1.0 - d, -.30, -.04))
        for ra, ry, ly, la in dings:
            d = np.hypot((yy - ry) / ly, ((a - ra + math.pi) % TAU - math.pi) / la)
            k = k - r * .045 * ss(1.0 - d, 0, .45)
            grey = np.maximum(grey, np.clip(1.2 - d, 0, 1))
        k = k - .004 * rub
        side = np.array([1.06, .80, .97, 1.10, .84, .94])[(a / (TAU / 6)).astype(int) % 6]      # six flat sides, each its own tone
        worn = side[:, None] * (.90 + .10 * np.sin(yy * 7 + a * 2) * np.sin(a * 5 - yy * 3) - .02 * grey)[:, None]
        m = np.clip(np.maximum(bare, rub), 0, 1)[:, None]
        k = np.where(yy > edge - .004, k - .003, k)      # lacquer has a thickness
        rows.append(np.stack([k * np.cos(a), yy, k * np.sin(a)], 1))
        grain = (.80 + .20 * np.sin(a * 58 + 1.4 * np.sin(yy * 5)) * np.sin(a * 23 + yy * 2) - .10 * np.sin(a * 131 + yy * 3))[:, None]
        cols.append(mix3(red * worn, lin("#f3dfb4"), .22 * np.clip(lip - rub, 0, 1)[:, None] * (rub[:, None] < .5)) * (1 - m) + lin("#e6ad62") * grain * m)
    solid(p, rows, "pencil", np.array(cols), vlen=np.linspace(0, 1.6, 430), caps=False)
    lead = tip - .20
    rows, cols = [], []
    for t in np.linspace(0, 1, 26):
        yy = edge - .012 + (lead - edge + .012) * t
        k = np.minimum(cone(yy), hexa - .005) * (1 + .010 * np.sin(a * 9 + yy * 26))
        rows.append(np.stack([k * np.cos(a), yy, k * np.sin(a)], 1))
        cols.append(np.repeat((lin("#e8c28a") * (1 - .10 * ss(t, .8, 1)))[None], n, 0))
    solid(p, rows, "cedar", np.array(cols), uvscale=(3, .7), caps=False)
    ys = np.linspace(lead, tip - .03, 9)
    solid(p, [np.stack([cone(q) * np.cos(a), np.full(n, q), cone(q) * np.sin(a)], 1) for q in ys], "graphite", lin("#34323a"))
    # Maker's stamp in worn foil on one flat side: figures and a star.
    for ang in (TAU / 12, TAU / 12 * 5, TAU / 12 * 9):       # so that it reads whichever way it rolls
        _stamp(p, r, y0, y1, ang)


def _stamp(p, r, y0, y1, ang):
    flat = r * math.cos(math.pi / 6) + .0005
    out, across = V(math.cos(ang), 0, math.sin(ang)), V(math.sin(ang), 0, -math.cos(ang))
    foil = lin("#5a2f14")
    def stroke(pts, w=.011):
        pts = np.array(pts, float)              # one ribbon, mitred where it turns
        way = np.diff(pts, axis=0)
        way /= np.linalg.norm(way, axis=1, keepdims=True)
        rows = []
        for k, (x, z) in enumerate(pts):
            a, b = way[max(k - 1, 0)], way[min(k, len(way) - 1)]
            n = a + b
            n = np.array([-n[1], n[0]]) / np.linalg.norm(n)
            n = n * w / max(n @ [-b[1], b[0]], .5)
            rows.append([out * flat + across * (z + s * n[1]) + V(0, x + s * n[0], 0) for s in (-1, 1)])
        p.grid(rows, "foil", foil, closed=False)
    m = y0 + (y1 - y0) * .22
    bowl = [(m + .044 - .040 * math.cos(t), -.012 - .038 * math.sin(t)) for t in np.linspace(.15, 3.5, 22)]
    stroke(bowl + [(m + .004, .046)])
    stroke([(m - .006, .046), (m + .094, .046)])
    stroke([(m + .15, -.05), (m + .15, .05)]); stroke([(m + .24, -.05), (m + .24, .05)]); stroke([(m + .162, 0), (m + .228, 0)])
    for i in range(3):
        stroke([(m + .34 + i * .04, -.03), (m + .34 + i * .04, .03)], .007)
    for z in (-.075, .075):
        stroke([(m - .12, z), (m + .52, z)], .004)


def pencil_mast(p):
    """Pencil stub, 7 mm thick and 3.5 cm long, stood on its rubber: things
    are tied to the sharpened end, which is .15 cm thick at the top mount."""
    r = .233
    ferrule_down(p, .22, r)
    rng = np.random.default_rng(9)
    bites = [(y + rng.normal(0, .012), k * TAU / 6 + TAU / 12 + rng.normal(0, .12), rng.uniform(.07, .13)) for y, k in ((.98, .1), (1.06, .5), (.99, .95), (1.10, 1.3), (1.02, 1.8), (.90, 3.4), (1.0, 3.8), (.93, 4.3))]
    stub(p, .20, 1.38, 2.22, r, "#e2a21f", bites)
    for i in range(3):
        t = i / 3 * TAU + .5
        d = V(math.cos(t), 0, math.sin(t))
        p.twig(d * .275 + V(0, -.04, 0), d * .240 + V(0, .30, 0), .034, .010, .8, 12)
    p.lash(V(0, .20, 0), V(1, 0, 0), V(0, 0, 1), .285, .285, 3, .020)


def ferrule_down(p, y, r):
    """Ferrule and rubber under a pencil, upside down."""
    q = Part(77)
    ferrule(q, 0, r)
    p.absorb(q, V(0, y, 0), V(1, -1, -1))


def cocktail_stick(p):
    """A party stick, 2.2 mm thick: machine-turned pale birch with a lacquer
    band, a needle point and a frill of curled cellophane. Broken to 6 cm and
    footed in a lashed block with stays."""
    H = 3.02
    fine = [(-.06, .001), (-.06, .060)] + [(y, .073) for y in np.linspace(0, 2.50, 70)] + [(2.50 + .52 * t, .073 * (1 - t) ** .85 + .004) for t in np.linspace(.03, 1, 18)] + [(H + .004, .001)]
    n = 22
    a = np.arange(n) / n * TAU
    red, teal, cream = lin("#c8362a"), lin("#2f8f8a"), lin("#f6ead0")
    # Each colour is its own skin: the engine's simplified distant versions
    # keep skin edges but smear colours painted across one.
    def turned(ys, tone):
        yy, rr = np.array([q[0] for q in fine]), np.array([q[1] for q in fine])
        rows = [np.stack([r * np.cos(a), np.full(n, y), r * np.sin(a)], 1) for y, r in ((y, np.interp(y, yy, rr)) for y in ys)]
        cols = np.array([[tone * (.96 + .05 * math.sin(j * 2.3) + .03 * math.sin(j * 5.1 + y * 1.5)) for j in range(n)] for y in ys])
        solid(p, rows, "turned", cols, vlen=np.array(ys), caps=False)
    birch, y = lin("#f0d6a4"), -.06
    for y0, y1, paint in ((.84, 1.10, red), (1.14, 1.18, red), (1.22, 1.44, teal), (1.48, 1.52, red), (2.36, 2.50, red)):
        turned(np.linspace(y, y0, 8), birch)
        turned(np.linspace(y0, y1, 5), paint)
        y = y1
    turned(np.concatenate([[2.50], [q[0] for q in fine if q[0] > 2.505]]), birch)
    # Frill: strips cut in film, curled over a blade, held by a thread collar.
    for i in range(32):
        t = i * 2.39996
        d, w = V(math.cos(t), 0, math.sin(t)), V(-math.sin(t), 0, math.cos(t))
        L, lift = p.rng.uniform(.20, .38), p.rng.uniform(.10, 1.1)
        y0, turn = 2.64 + .05 * (i % 3), p.rng.uniform(1.2, 5.5) * (1 if i % 2 else -1)
        tone = (lin("#e0402f"), lin("#f2b233"), lin("#e0402f"), lin("#f7e2bd"))[i % 4]
        strip = []
        for k in np.linspace(0, 1, 13):
            th = k * p.rng.uniform(3.6, 3.62) + .1
            out = .05 + L * (.62 * k + .10 * math.sin(th * 1.6))
            up = L * (lift * math.sin(k * 2.2) * .9 - .55 * k * k) + .04 * math.cos(th * 2.2) * k
            tw = k * turn
            strip.append([V(0, y0 + up, 0) + d * out + (w * math.cos(tw) + V(0, 1, 0) * math.sin(tw)) * h * .036 * (1 - .45 * k) for h in (-1, 0, 1)])
        p.grid(strip, "frill", tone, closed=False, uvscale=(.1, .4))
    p.lash(V(0, 2.665, 0), V(1, 0, 0), V(0, 0, 1), .072, .072, 4, .013, tail=False)
    block(p, V(0, .05, 0), V(.30, .20, .28))
    for s, z in ((-1, .20), (1, .17), (0, -.30)):
        p.twig(V(s * .24, -.02, z), V(s * .045, .66, z * .25), .030, .010 * (s or 1), .8, 11)
    p.lash(V(0, .56, 0), V(1, 0, 0), V(0, 0, 1), .125, .125, 5, .017)
    p.lash(V(0, .22, 0), V(1, 0, 0), V(0, 0, 1), .20, .20, 3, .017, tail=False)


# -- plastic wrap sail ------------------------------------------------------
def sail_point(u, v, w=.70, h=1.02, deep=.34, seed=0.0, fine=True):
    """u -1..1 across, v 0 (yard) .. 1 (foot). Bellies towards -Z."""
    half = w * (1 - .16 * v) * (1 - .07 * math.sin(v * math.pi))
    belly = deep * (math.sin(min(1, v * .93 + .05) * math.pi) ** .72) * max(0.0, math.cos(u * math.pi / 2)) ** .62
    x, y, z = u * half, -h * v - .05 * (1 - u * u) * v, -belly
    if fine:
        pull = 0.0
        for cx, cy in ((-1, 0), (1, 0), (-1, 1), (1, 1)):    # creases run in from the corners
            dx, dy = (u - cx) * .7, v - cy
            d = math.hypot(dx, dy)
            ang = math.atan2(dy, dx)
            pull += .020 * math.sin(ang * 19 + cx * 2 + cy + seed) * math.exp(-d * 2.1) * min(1, d * 5)
        crumple = .010 * math.sin(u * 23 + math.sin(v * 9) * 2) * math.sin(v * 17 + u * 5) + .006 * math.sin(u * 41 + v * 33) + .016 * abs(math.sin(u * 5.3 + v * 7.1 + 1.0)) ** 9
        pleat = .034 * math.cos(u * math.pi * 10 / .97) * math.exp(-v * 3.2) * min(1, v * 9)
        z += pull * 1.8 + crumple + pleat
        y += .02 * math.sin(u * 7 + 1) * v ** 4
    return V(x, y, z)


def film(p, w=.95, h=1.40, deep=.80, nu=70, nv=50):
    U, W = np.linspace(-1, 1, nu), np.linspace(0, 1, nv)
    rows = np.array([[sail_point(u, v, w, h, deep) for u in U] for v in W])
    p.grid(rows, "wrap", (1, 1, 1), closed=False, uvscale=(1, 1))
    f = lambda u, v, lift=0.0: sail_point(u, v, w, h, deep) + V(0, 0, lift)
    # The torn edge has rolled itself into a cord.
    for a, b in (((-1, 0), (-1, 1)), ((-1, 1), (1, 1)), ((1, 1), (1, 0))):
        q = [f(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t) for t in np.linspace(0, 1, 34)]
        p.tube(q, .009 + .004 * np.sin(np.arange(34) * 2.3), "wrap", (1, 1, 1), 5, (.3, 2))
    # Hem: the edge folded back on itself and pricked down with thread.
    H = .050
    for along, fixed, inner in (("v", -1, 1), ("v", 1, -1), ("u", 1, -1)):
        strip = []
        for t in np.linspace(0, 1, 44):
            line = []
            for k in (0, .5, 1):
                u, v = (fixed + inner * k * H / w * 2.0, t) if along == "v" else (-1 + 2 * t, 1 - k * H / h * 2.0)
                line.append(f(u, v, .010 + .006 * math.sin(t * 60 + k * 4) * k))
            strip.append(line)
        p.grid(strip, "wrap", (1, 1, 1), closed=False, uvscale=(.05, .9), uvoffset=(.02, .02))
        for t in np.arange(.05, .97, .072) + p.rng.normal(0, .006, 13):
            u, v = (fixed + inner * H / w * 1.5, t) if along == "v" else (-1 + 2 * t, 1 - H / h * 1.5)
            u2, v2 = (u, v + .018) if along == "v" else (u + .030, v)
            p.tube([f(u, v, .014), f((u + u2) / 2, (v + v2) / 2, .024), f(u2, v2, .014)], .0055, "thread", V(1.1, 1, .85), 5)
    # A mended tear: a square of leaf sewn over it.
    patch = [[f(.55 + a * .13 + b * .03, .74 + b * .085, -.012) for a in np.linspace(-1, 1, 6)] for b in np.linspace(-1, 1, 6)]
    p.grid(patch, "leaf", lin("#ffffff"), closed=False, uvscale=(.4, .4))
    for a in np.linspace(-.9, .9, 5):
        for q0, q1 in (((a, -1.25), (a, -.72)), ((a, .72), (a, 1.25)), ((-1.2, a), (-.75, a)), ((.75, a), (1.2, a))):
            g = lambda q: f(.55 + q[0] * .13 + q[1] * .03, .74 + q[1] * .085, -.019)
            p.tube([g(q0), (g(q0) + g(q1)) / 2 - V(0, 0, .006), g(q1)], .0062, "thread", RUST * 1.2, 5)


def sail_rig(p, w=.95, mast=.078):
    """Yard lashed across the mast head. Origin: top of the mast."""
    p.twig(V(-w - .12, -.16, -mast - .04), V(w + .14, -.14, -mast - .05), .050, .026, .80, 14, 1, paint=[(.05, .09, "#f2e3c0"), (.90, .95, "#c4502f")])
    for d in (1, -1):
        loop(p, V(0, -.15, -mast * .5), V(d, .55, 0), V(0, 0, 1), mast + .03, mast * 1.5, mast * .5 + .10, 2.4, .020, .042, 3.4, tail=d > 0)


def sail_cloth(p, w=.95, h=1.40, deep=.80):
    film(p, w, h, deep)
    for u in np.linspace(-.97, .97, 11):
        c = sail_point(u, 0, w, h, deep)
        t = np.linspace(0, TAU * 1.4, 26)
        q = c + np.stack([(t / TAU - .7) * .024, .018 + .056 * np.cos(t), .056 * np.sin(t)], 1)
        p.cord(q, .0115, (1, 1, 1), 8)


def sail_sheets(p, w=.95, h=1.40, deep=.80, reach=V(-.16, -1.08, 1.14)):
    """Lines from the lower corners to the hull. Only there while it is set."""
    for s in (-1, 1):
        c = sail_point(s, 1, w, h, deep)
        t = np.linspace(0, 1, 40)
        end = reach * V(s, 1, 1)
        q = c + np.outer(t, end) + np.outer(np.sin(t * math.pi), V(0, -.07, 0))
        p.cord(q, .0150, (1, 1, 1), 10)
        p.knot(c, V(s, -.4, 0), V(0, 0, 1), .0150)
        a = np.linspace(0, TAU * 2.2, 40)     # made fast with a couple of turns
        p.cord(c + end + np.stack([.045 * np.cos(a), (a / TAU - 1) * .028, .045 * np.sin(a)], 1), .0150, (1, 1, 1), 8)


# -- rubber band drive ------------------------------------------------------
def ribbon(p, path, half, thick, mat, color, normal_to=None):
    """Flat band along a path; its face looks away from `normal_to`."""
    path = np.asarray(path, float)
    T = np.gradient(path, axis=0)
    T /= np.linalg.norm(T, axis=1, keepdims=True) + 1e-9
    rows = []
    for i, c in enumerate(path):
        n = unit(c - (normal_to[i] if normal_to is not None else V(0, -9, 0)))
        n = unit(n - T[i] * (n @ T[i]))
        s = np.cross(T[i], n)
        rows.append([c + s * a * half + n * b * thick for a, b in ((-1, -.6), (-.8, -1), (.8, -1), (1, -.6), (1, .6), (.8, 1), (-.8, 1), (-1, .6))])
    solid(p, rows, mat, color, uvscale=(1, 1), vlen=lengths(path))


BAND = lin("#b8412f")


def band_frame(p):
    """The band runs back from the stub, away from whoever sits in front. The
    stub lies low between the rails, so the driver shows over it from behind."""
    Z = lambda z: .14 - .72 * z
    for s in (-1, 1):
        p.twig(V(s * .27, .015, Z(-.42)), V(s * .28, .02, Z(.36)), .042, .008, .92, 13)
        p.twig(V(s * .275, .0, Z(.17)), V(s * .285, .235, Z(.15)), .044, .010, .9, 13, paint=[(.80, .90, "#f2e3c0")])
        p.twig(V(s * .275, .02, Z(-.12)), V(s * .285, .14, Z(.13)), .030, .008, .85, 10)
        p.lash(V(s * .275, .03, Z(.165)), V(0, 1, 0), V(0, 0, 1), .10, .10, 3, .017, tail=s > 0)
        p.lash(V(s * .282, .165, Z(.145)), V(1, 0, 0), V(0, 0, 1), .10, .12, 3, .016, tail=False)
    p.twig(V(-.34, .055, Z(-.36)), V(.34, .05, Z(-.35)), .046, .006, .92, 13)
    p.twig(V(-.32, .015, Z(.30)), V(.32, .02, Z(.31)), .036, .006, .92, 12)
    for s in (-1, 1):
        p.lash(V(s * .272, .035, Z(-.355)), V(1, 0, 1), V(0, 1, 0), .09, .09, 3, .016, tail=False)
    # The band itself, twisted tight between hook and stub.
    for k in (0, math.pi):
        t = np.linspace(0, 1, 70)
        r = .030 + .035 * np.abs(2 * t - 1) ** 3
        c = np.outer(1 - t, V(0, .075, Z(-.36))) + np.outer(t, V(0, .13, Z(.10)))
        d = unit(V(0, .09, -.33))
        u, w = V(1, 0, 0), np.cross(d, V(1, 0, 0))
        q = c + np.outer(np.cos(t * TAU * 4.5 + k) * r, u) + np.outer(np.sin(t * TAU * 4.5 + k) * r, w)
        ribbon(p, q, .020, .008, "rubber", BAND * (1.05 if k else .92), c)
    a = np.linspace(-.6, math.pi + 1.2, 18)
    ribbon(p, np.stack([np.zeros(18), .055 + .064 * np.sin(a), Z(-.355) + .064 * np.cos(a)], 1), .024, .008, "rubber", BAND, np.tile(V(0, .055, Z(-.355)), (18, 1)))


def band_stub(p):
    """Turning part, axis X: pencil stub, wound band, matchstick crank."""
    q = type(p)(3)
    hexrod(q, -.40, .36, .180, "#2f7a4c", [(-.30, .10), (.26, .08)], sides=180, step=.009)
    for y0, y1, tint in ((-.405, -.400, "#e6bd84"), (-.36, -.335, "#e8c45a"), (-.325, -.315, "#e8c45a")):      # sawn end, gold bands
        hexrod(q, y0, y1 + .001, .182 if y0 > -.4 else .176, tint, step=(y1 - y0) / 2, sides=84)
    solid(q, [np.stack([k * np.cos(np.arange(20) / 20 * TAU), np.full(20, y), k * np.sin(np.arange(20) / 20 * TAU)], 1) for y, k in ((-.40, .05), (-.425, .045))], "graphite", lin("#2c2a30"))
    ferrule(q, .35, .180, False)
    for v, f, uv, m, c in q.chunks:
        p.chunks.append((np.stack([v[:, 1], -v[:, 0], v[:, 2]], 1), f + p.n, uv, m, c))
    p.n += q.n
    for lay, (off, w) in enumerate(((-.03, .16), (.02, .10))):
        t = np.linspace(0, 1, 150)
        a = t * TAU * (5.5 - lay * 2)
        rr = .186 + lay * .018 + .004 * np.sin(a * 2.3)
        path = np.stack([off + (t * 2 - 1) * w, rr * np.cos(a), rr * np.sin(a)], 1)
        ribbon(p, path, .022, .008, "rubber", BAND * (1.0 + .12 * lay), np.stack([path[:, 0], np.zeros(150), np.zeros(150)], 1))
    P.match(p, V(-.47, -.04, 0), V(-.48, .34, .02), .050)      # on the outer side, clear of the driver
    p.lash(V(-.46, 0, 0), V(0, 1, 0), V(0, 0, 1), .10, .10, 2, .014, tail=False)


# -- wheels, coin, clip -----------------------------------------------------
def toy_wheel(p, r=.27, w=.24):
    """Tyre from a lost toy car on a sun-faded hub. Axis X, face +X."""
    n = 20
    def tread(th, i):
        return 1 - (.055 * ss(np.cos(th * n + (math.pi if i in (8, 9, 10) else 0)), .15, .45) if 5 <= i <= 13 else 0)
    h = w / 2
    prof = [(-h * .80, r * .60), (-h * .96, r * .66), (-h * 1.0, r * .78), (-h * .95, r * .89), (-h * .82, r * .965), (-h * .70, r * .992), (-h * .45, r), (-h * .16, r), (-h * .12, r), (0, r), (h * .12, r), (h * .16, r), (h * .45, r),
            (h * .70, r * .992), (h * .82, r * .965), (h * .95, r * .89), (h * 1.0, r * .78), (h * .96, r * .66), (h * .80, r * .60)]
    p.lathe(prof, "rubber", color=lin("#3b3836"), sides=n * 8, radial=tread, tile=.5)
    p.soil((0, 0, 0), r * .90, r * 1.03, "#7a5536")
    hub = lin("#e7a93a")
    p.lathe([(-h * .78, .001), (-h * .78, r * .62), (h * .60, r * .64), (h * .84, r * .64), (h * .86, r * .56), (h * .70, r * .52), (h * .60, r * .46), (h * .58, r * .30), (h * .72, r * .24), (h * .90, r * .20), (h * .92, .001)], "plastic", color=hub, sides=40, tile=.5)
    for i in range(5):
        a = i / 5 * TAU
        d = V(0, math.cos(a), math.sin(a))
        M = np.stack([V(1, 0, 0), d, np.cross(V(1, 0, 0), d)], 1)
        p.blob(V(h * .62, 0, 0) + d * r * .40, V(.030, r * .17, r * .062), "plastic", hub * 1.06, 10, 6, axes=M)
    p.lash(V(h * .80, 0, 0), V(0, 1, 0), V(0, 0, 1), .055, .055, 2, .012, tail=False)


def coin(p, r=.633, w=.10):
    h = w / 2
    prof = [(-h, .001), (-h * .80, r * .90), (-h * 1.05, r * .92), (-h * 1.05, r * .975), (-h * .7, r), (h * .7, r), (h * 1.05, r * .975), (h * 1.05, r * .92), (h * .78, r * .90), (h * .74, .001)]
    c = lin("#e79a62") * 1.15
    p.lathe(prof, "penny", color=c, sides=96, tile=.5)
    # Struck with a sunflower inside a beaded ring: one face, its relief crisp,
    # bright where thumbs have rubbed it and brown where they never reach.
    a, q = np.linspace(0, TAU, 721), np.linspace(.004, .915, 230)
    A, Q = np.meshgrid(a, q)

    def petals(count, r0, r1, turn, fat):
        t = np.clip((Q - r0) / (r1 - r0), 0, 1)
        wide = fat * np.sin(math.pi * np.clip(t, .001, 1) ** .72) ** .8 / count * math.pi
        off = np.abs((A * count / TAU + turn + .5) % 1 - .5) * TAU / count
        d = off / np.maximum(wide, 1e-4)
        inside = ((Q > r0) & (Q < r1)) * ss(1 - d, 0, .16)
        return inside * (1 - .30 * d ** 2) * (1 - .35 * np.exp(-(d / .10) ** 2))
    rise = np.maximum(.55 * petals(16, .26, .74, .5, 1.0), .85 * petals(16, .24, .64, 0, .92))
    seeds = ss(np.cos(A * 21 + Q * 70) * np.cos(A * 13 - Q * 80), -.1, .5)
    heart = 1 - ss(Q, .265, .285)
    rise = rise * (1 - heart) + heart * (.70 + .35 * seeds) * (1 - .5 * (Q / .28) ** 2 * 0)
    bead = ss(1 - np.hypot((Q - .83) / .030, ((A * 48 / TAU + .5) % 1 - .5) * TAU / 48 * .83 / .030), 0, .5)
    rise = np.maximum(rise, np.maximum(bead * .8, .6 * ss(1 - np.abs(Q - .775) / .010, 0, .5)))
    rub = .5 + .5 * np.sin(A * 2 + Q * 5) * np.sin(A * 3 - 1)
    tone = np.clip(rise ** .8 * (.80 + .25 * rub), 0, 1)[..., None]
    paint = lin("#4a2413") * (1 - tone) + lin("#f0a873") * tone
    x = h * .74 + .022 * rise + .010 * Q ** 2
    for side in (1, -1):
        p.grid(np.stack([x * side, np.cos(A) * Q * r, np.sin(A) * Q * r * side], -1)[:, ::-1], "penny", paint[:, ::-1], closed=False, uvscale=(1, 1))
    # Green in the corners where the rain sits.
    for v, f, u, m, k in p.chunks:
        d = np.linalg.norm(v[:, 1:], axis=1) / r
        t = np.clip(np.sin(v[:, 1] * 13 + 1) * np.sin(v[:, 2] * 11 + 2) * 1.4 - .45, 0, 1) * ss(d, .70, .95) * .35
        p.chunks[[q[0] is v for q in p.chunks].index(True)] = (v, f, u, m, np.asarray(k) * (1 - t[:, None]) + lin("#5f9a86") * t[:, None])


def coin_strap(p, r=.633):
    """Thread that ties the coin to its hub."""
    for a in (.4, .4 + math.pi / 2):
        d = V(0, math.cos(a), math.sin(a))
        loop(p, V(.012, 0, 0), d, V(1, 0, 0), r, .075, .085, 2.0, .019, .036, 8.0, tail=a < 1)


def wire(p, pts, r=.020, n=60, mat="tin", color="#c9ced2"):
    pts = np.asarray(pts, float)
    for _ in range(3):       # Chaikin: soft bends
        a, b = pts[:-1] * .75 + pts[1:] * .25, pts[:-1] * .25 + pts[1:] * .75
        pts = np.vstack([pts[:1], np.stack([a, b], 1).reshape(-1, 3), pts[-1:]])
    L = lengths(pts)
    q = np.linspace(0, L[-1], n)
    pts = np.stack([np.interp(q, L, pts[:, i]) for i in range(3)], 1)
    p.tube(pts, r, mat, lin(color), 10, (1, 2))
    return pts


def clip_runner(p):
    """Paperclip bent into a ski. Origin: the axle; +X is outboard."""
    x0, x1, y = .01, .13, -.222
    wire(p, [V(x0, .02, -.06), V(x0, -.05, -.09), V(x0, y, -.20), V(x0, y, -.44), V(x0, y + .05, -.60), V(x0, y + .20, -.66), V((x0 + x1) / 2, y + .27, -.655), V(x1, y + .20, -.66), V(x1, y + .05, -.60),
             V(x1, y, -.44), V(x1, y, .30), V(x1, y + .05, .44), V((x0 + x1) / 2, y + .09, .47), V(x0, y + .05, .44), V(x0, y, .30), V(x0, y, .16), V(x0, -.05, .09), V(x0, .02, .05)], .020, 130)
    p.twig(V(-.08, 0, 0), V(.22, .004, 0), .034, .002, .9, 11)
    for x in (.0, .15):
        loop(p, V(x, 0, 0), V(0, 0, 1), V(0, 1, 0), .070, .040, .040, 3, .014, tail=x > .1)
    loop(p, V(.07, y, -.10), V(1, 0, 0), V(0, 1, 0), .080, .022, .022, 3, .013, tail=False)
    loop(p, V(.07, y, .18), V(1, 0, 0), V(0, 1, 0), .080, .022, .022, 3, .013, tail=False)


def clip_outrigger(p):
    """Origin: under the side mount at axle height; +X outboard."""
    for z in (-.055, .055):
        wire(p, [V(-.16, .30, z), V(.02, .33, z), V(.20, .25, z), V(.40, .06, z * .8), V(.56, 0, z * .5), V(.70, 0, z * .3)], .019, 50)
    wire(p, [V(.70, 0, -.016), V(.74, 0, 0), V(.70, 0, .016)], .019, 10)
    p.twig(V(.12, .295, -.16), V(.12, .285, .16), .030, .004, .9, 10)
    for x, y in ((.12, .285), (.34, .115), (.57, 0)):
        loop(p, V(x, y, 0), V(0, 0, 1), V(0, 1, 0), .075, .034, .034, 3, .014, tail=x < .2)


# -- tin lid ----------------------------------------------------------------
def tin_lid(p):
    """Opened sardine tin lid: bead round the edge, front rolled on its key."""
    hx, z0, z1, y = .66, -.98, 1.20, .070
    gold, bare = lin("#cfa860"), lin("#c5cacb")
    def ring(k, lift, z_front=z0):
        a = np.arange(96) / 96 * TAU
        q = (np.abs(np.cos(a)) ** 5 + np.abs(np.sin(a)) ** 5) ** (-1 / 5)
        x, z = np.cos(a) * q * hx * k, np.sin(a) * q
        z = (z0 + z1) / 2 + z * (z1 - z0) / 2 * (1 - (1 - k) * .6)
        dent = .012 * np.sin(x * 6 + z * 4) * np.sin(z * 5 - x * 3) * k
        return np.stack([x, np.full(96, y + lift) + dent, z], 1)
    levels = [(.001, .012), (.35, .012), (.62, .012), (.80, .012), (.84, .030), (.90, .030), (.94, .006), (.97, .012), (1.0, .050), (1.02, .060), (1.035, .045), (1.03, .010), (1.0, -.012), (.80, -.012), (.40, -.012), (.001, -.012)]
    rows = [ring(k, l) for k, l in levels]
    cols = []
    for i, r in enumerate(rows):
        t = ss(np.sin(r[:, 0] * 9 + 2) * np.sin(r[:, 2] * 7), .35, .75)[:, None] * .7 + (.8 if i in (8, 9, 10) else 0)
        t = np.clip(t, 0, 1)
        cols.append((gold if i < 11 else bare) * (1 - t) + bare * t)
    p.grid(rows, "tin", np.array(cols), uvscale=(3, 1), flip=_flip(rows))
    # Rolled strip and key.
    a = np.linspace(0, TAU * 2.6, 90)
    r = .155 - .032 * a / TAU
    c = V(0, y + .150, z0 - .02)
    path = np.stack([np.zeros(90), c[1] - r * np.cos(a), c[2] - r * np.sin(a)], 1)
    path = np.vstack([[0, y + .004, z0 + .16], [0, y - .002, z0 + .06], path])
    sheet = np.array([[q + V(x, .006 * math.sin(x * 9 + i * .2), 0) for x in np.linspace(-.50, .50, 14)] for i, q in enumerate(path)])
    nrm = np.gradient(path, axis=0)
    nrm = np.stack([np.zeros(len(path)), -nrm[:, 2], nrm[:, 1]], 1)
    nrm /= np.linalg.norm(nrm, axis=1, keepdims=True)
    lap = np.concatenate([sheet, (sheet + nrm[:, None] * .010)[:, ::-1]], 1)
    k = np.array([[gold] * 14 + [bare] * 14] * len(path))
    solid(p, lap, "brass", k, uvscale=(2, 3))
    wire(p, [V(-.60, c[1], c[2]), V(.62, c[1], c[2])], .026, 12, "steel", "#b9bcbc")
    wire(p, [V(.60, c[1], c[2]), V(.70, c[1], c[2]), V(.72, c[1] + .12, c[2]), V(.72, c[1] + .20, c[2] - .08), V(.72, c[1] + .12, c[2] - .17), V(.72, c[1] - .02, c[2] - .13), V(.70, c[1], c[2])], .022, 46, "steel", "#b9bcbc")
    # A seat mat of woven leaf strips.
    for i in range(6):
        x = -.27 + i * .108
        q = [V(x + .006 * math.sin(i), y + .030 + .010 * math.cos(z * 29 + i * math.pi), .25 + z) for z in np.linspace(-.32, .32, 26)]
        ribbon(p, q, .046, .005, "leaf", lin("#fff4c8") * (.8 + .12 * (i % 3)))
        z = -.02 + i * .108
        q = [V(x, y + .030 + .010 * math.cos(x * 29 + i * math.pi + math.pi), z) for x in np.linspace(-.33, .33, 26)]
        ribbon(p, q, .046, .005, "leaf", lin("#e8d890") * (.8 + .12 * ((i + 1) % 3)))


def _flip(rows):
    q = np.asarray(rows)
    a, b, c = q[:-1], np.roll(q, -1, 1)[:-1], q[1:]
    return np.einsum("...i,...i->...", np.cross(b - a, c - a), a - q.mean((0, 1))).sum() < 0


def fit_lid(p, z):
    axle(p, z, .72, .058)
    for s in (-1, 1):
        x = s * .46
        for k in (-.04, 0, .04):
            loop(p, V(x + k, 0, z), V(0, 0, 1), V(0, 1, 0), .085, .095, .058, 1.0, .0185, 0, 3.4, tail=k == .04 and s > 0)


def fit_middle(p):
    axle(p, 0, .755, .054)
    for s in (-1, 1):
        p.lash(V(s * .42, .05, 0), V(0, 1, 0), V(0, 0, 1), .13, .09, 4, .019, tail=s < 0)


# -- feather, brick, motor, coats -------------------------------------------
def feather(p, length=1.0, lean=.30):
    """Blue barred wing feather, vane split in places."""
    shaft = lambda t: V(.05 * math.sin(t * 2.2), t * length, lean * max(t, 0) ** 1.7)
    p.tube([shaft(t) for t in np.linspace(-.02, 1, 22)], np.linspace(.017, .004, 22), "feather", lin("#efe2c4"), 7)
    n = 74
    blue, deep, pale = lin("#4f9fce"), lin("#16202e"), lin("#e9eef0")
    for side in (-1, 1):
        wide = .20 if side > 0 else .13
        drops, drop = [], 0.0
        for i in range(n + 1):
            drop = .035 * (1.5 if i == 43 else 1) if i in (19, 43, 58) else drop * .80
            drops.append(drop)
        width = lambda t: wide * math.sin(min(1, (t - .17) * 1.35) * math.pi * .56) ** .55 * (1 - ss(t, .84, 1.02) * .75)
        for i in range(n):
            t0 = .20 + .80 * i / n
            t1 = .20 + .80 * (i + 1.0) / n
            # Neighbours share their edge except where the vane has split.
            d1 = drops[i] * .80 if i + 1 in (19, 43, 58) else drops[i + 1]
            rows, cols, tone = ([], [], []), ([], [], []), p.rng.uniform(.90, 1.08)
            for k in np.linspace(0, 1, 7):
                # Three rows a barb, the middle one raised, so each catches light.
                for j, (t, drop) in enumerate(((t1, d1), ((t0 + t1) / 2, (drops[i] + d1) / 2), (t0, drops[i]))):
                    W = width(t)
                    sweep = .34 * k ** 1.3 * W / wide * .5
                    c = shaft(min(1.0, t))
                    rows[j].append(c + V(side * W * k * (1 + (.03 if j == 1 else 0)), sweep * .62 - drop * k, .035 * math.sin(k * 2.4) + .012 * math.sin(k * 6 + t * 20) + sweep * .25 - (.0022 if j == 1 else 0)))
                    bar = ss(math.sin((t - k * .035 * side) * 62), .10, .50)
                    q = (blue * (1 - bar) + deep * bar) if side > 0 else (deep * .8 + pale * .1) * (1 - .5 * bar) + pale * .25 * bar
                    q = q * (1 - ss(k, .80, 1) * .45) + pale * ss(k, .80, 1) * .45
                    young = ss(t, .24, .32)
                    cols[j].append((pale * (1 - young) + q * young) * tone * (1.10 if j == 1 else .92))
            p.grid(rows, "feather", np.array(cols), closed=False)
    for i in range(14):     # down at the base
        a, h = i * 2.4, p.rng.uniform(.10, .20)
        d = V(math.cos(a), .35, math.sin(a))
        p.tube([shaft(h), shaft(h) + d * .05, shaft(h) + d * .10 + V(0, .02, 0)], [.004, .003, .001], "feather", lin("#f3ecdc"), 4, ends=False)
    p.twig(V(-.10, -.02, 0), V(.10, .0, 0), .030, .002, .9, 10)
    p.lash(V(0, .035, .003), V(1, 0, 0), V(0, 0, 1), .06, .06, 4, .014)


def toy_block(p, size=(.62, .30, .56)):
    """Wooden toy block: painted faces worn through at the corners."""
    hx, hy, hz = np.asarray(size) / 2
    c = V(0, hy, 0)
    n = 15
    s = np.linspace(-1, 1, n)
    for axis, colour in ((0, "#d65a3a"), (1, "#e8b445"), (2, "#3f86a8")):
        for sign in (-1, 1):
            rows, cols = [], []
            for a in s:
                r, k = [], []
                for b in s:
                    q = np.zeros(3)
                    q[axis], q[(axis + 1) % 3], q[(axis + 2) % 3] = sign, a, b
                    m = np.sort(np.abs(q))
                    e = ss(m[1], .80, 1.0)
                    q = q * V(hx, hy, hz)
                    # round the edges: pull towards an inner box
                    inner = np.clip(q, -V(hx, hy, hz) + .035, V(hx, hy, hz) - .035)
                    q = inner + unit(q - inner) * .035
                    r.append(q + c)
                    worn = np.clip(e * 1.5 + .5 * math.sin(a * 9 + b * 4 + axis) * e, 0, 1)
                    k.append(lin(colour) * (1 - worn) + lin("#e2bb84") * worn)
                rows.append(r)
                cols.append(k)
            q = np.array(rows)
            f = np.cross(q[0, 1] - q[0, 0], q[1, 0] - q[0, 0])[axis] * sign < 0
            p.grid(rows, "paint", np.array(cols), closed=False, uvscale=(.8, .8), flip=f)
    # A star on each long side, pressed in and painted cream.
    for sign in (-1, 1):
        rows = []
        for k in (0.02, .9, 1.0):
            rows.append([V(sign * (hx + .004 - .003 * k), hy + math.cos(i / 10 * TAU) * k * (.105 if i % 2 == 0 else .046), math.sin(i / 10 * TAU) * k * (.105 if i % 2 == 0 else .046)) for i in range(10)])
        q = np.array(rows)
        p.grid(rows, "paint", CREAM, flip=np.cross(q[1, 1] - q[1, 0], q[2, 0] - q[1, 0])[0] * sign < 0)
    for x in (-.17, .17):
        loop(p, V(x, hy, 0), V(0, 0, 1), V(0, 1, 0), hz, hy, hy, 2, .019, .040, 9.0, tail=x > 0)


def gear(p, c, r, w, teeth, color, axis=0, phase=0.0, mat="tin"):
    a = np.arange(teeth * 6) / (teeth * 6) * TAU
    k = 1 + .13 * ss(np.cos(a * teeth + phase), -.25, .35)
    order = [axis, (axis + 1) % 3, (axis + 2) % 3]
    rows = []
    for x, rr, t in ((-w, .20, 0), (-w, .80, 0), (-w * .9, .88, 1), (w * .9, .88, 1), (w, .80, 0), (w * .6, .72, 0), (w * .6, .34, 0), (w * 1.3, .30, 0), (w * 1.3, .10, 0)):
        q = np.zeros((len(a), 3))
        g = r * rr * (k if t else 1)
        q[:, order[0]], q[:, order[1]], q[:, order[2]] = x, g * np.cos(a), g * np.sin(a)
        rows.append(q + c)
    solid(p, rows, mat, color, uvscale=(2, .4))


def motor_body(p):
    """Clockwork from a lost toy: two plates, a mainspring and a train."""
    red, brass = lin("#cf4a34"), lin("#d6a94f")
    def plate(x, colour):
        rows = []
        for dx, k in ((-.012, .96), (-.012, 1.0), (.012, 1.0), (.012, .96)):
            a = np.arange(40) / 40 * TAU
            q = (np.abs(np.cos(a)) ** 6 + np.abs(np.sin(a)) ** 6) ** (-1 / 6)
            rows.append(np.stack([np.full(40, x + dx), .235 + .215 * k * q * np.sin(a), .33 * k * q * np.cos(a)], 1))
        solid(p, rows, "housing", np.array([[(1.0, 1.0, 1.0)] * 40, [(.42, .38, .36)] * 40, [(.42, .38, .36)] * 40, [(1.0, 1.0, 1.0)] * 40]), uvscale=(2, .3))
    plate(-.20, red)
    plate(.20, red)
    for y, z in ((.06, -.27), (.06, .27), (.40, -.27), (.40, .27)):
        p.tube([V(-.225, y, z), V(.225, y, z)], .022, "tin", brass, 10)
        for s in (-1, 1):
            p.blob(V(s * .225, y, z), V(.016, .034, .034), "tin", brass * 1.1, 12, 6)
    t = np.linspace(0, TAU * 6, 170)      # mainspring
    r = .045 + .105 * (t / t[-1]) ** .8
    ribbon(p, np.stack([np.full(170, -.05), .25 + r * np.cos(t), .13 + r * np.sin(t)], 1), .075, .004, "tin", lin("#9fb0b8"), np.tile(V(-.05, .25, .13), (170, 1)))
    gear(p, V(.09, .25, .13), .165, .016, 22, brass)
    gear(p, V(.12, .20, -.075), .085, .016, 12, brass * .85, phase=1)
    gear(p, V(.05, .27, -.16), .11, .014, 16, brass * 1.1, phase=2)
    # Outside: a drive band down to the axle.
    p.twig(V(-.30, .02, .22), V(.30, .015, .23), .040, .004, .92, 12)
    p.twig(V(-.30, .015, -.23), V(.30, .02, -.22), .040, .004, .92, 12)
    for s in (-1, 1):
        for z in (-.225, .225):
            # Many thin turns pulled tight round post, plate and pole, and a small sunk knot.
            p.lash(V(s * .252, .035, z), V(0, 0, 1), V(0, 1, 0), .075, .075, 6, .0085, tail=False)
            p.knot(V(s * .252, .035, z) + V(0, 0, np.sign(z) * .060), V(0, 0, np.sign(z)), V(1, 0, 0), .0085, length=.045)


def _flip_ring(rows):
    q = np.asarray(rows)
    n = np.cross(q[0, 1] - q[0, 0], q[1, 0] - q[0, 0])
    return n @ (q[0, 0] - q[0].mean(0)) < 0


def motor_key(p):
    """Butterfly key stamped from brass sheet, axis X: flat faces, bevelled edges."""
    brass = lin("#d9ab4c")
    p.tube([V(-.10, 0, 0), V(.12, 0, 0)], .024, "brass", brass, 14)
    p.lathe([(.05, .001), (.05, .034), (.054, .040), (.086, .040), (.09, .034), (.09, .001)], "brass", color=brass, sides=28)
    b = (np.arange(8) + .5) / 8 * TAU          # an eight-sided section: two flats, two edges, four bevels
    wide, thick = .019 * np.sign(np.cos(b)) * np.where(np.abs(np.cos(b)) > .7, 1, .82), .0095 * np.sign(np.sin(b)) * np.where(np.abs(np.sin(b)) > .7, 1, .45)
    for s in (-1, 1):
        rows, shade = [], []
        for a in np.arange(97) / 96 * TAU:    # one closed ring, so there is no seam
            out = unit(V(math.cos(a) * .072, math.sin(a) * .055, 0))
            mid = V(.15, s * .085, 0) + V(.055 * math.cos(a), .072 * math.sin(a), 0)
            rows.append(mid + np.outer(wide, out) + np.outer(thick, V(0, 0, 1)))
            grip = .5 + .5 * math.sin(a * 3 + s)      # thumbs keep some of it bright
            shade.append(np.tile(brass * (.72 + .38 * grip), (8, 1)))
        p.grid(np.array(rows), "brass", np.array(shade), uvscale=(1, 3), flip=_flip_ring(rows))
    p.blob(V(.135, 0, 0), V(.030, .026, .0105), "brass", brass, 16, 8)


def honey_coat(p):
    """Honey round a wheel of radius .34 and width .13."""
    a = np.arange(80) / 80 * TAU
    rows = []
    for t in np.linspace(0, TAU, 13)[:-1]:
        fat = .030 + .016 * np.sin(a * 3 + 1) + .012 * np.sin(a * 7)
        rr = .345 + fat * (.4 + np.cos(t)) + .010 * np.sin(a * 11 + t)
        rows.append(np.stack([np.sin(t) * (.075 + fat * .4), rr * np.cos(a), rr * np.sin(a)], 1))
    rows.append(rows[0])
    p.grid(rows, "honey", (1, 1, 1), flip=_flip(rows))
    for i in range(5):
        t = i * 1.31 + .4
        p.blob(V(.085, math.cos(t) * .30, math.sin(t) * .30), V(.022, .045 + .01 * i % .03, .032), "nectar", (1, 1, 1), 12, 8)


def burr(p, c=(0, 0, 0), r=.13, spines=95, keep=None):
    c = np.asarray(c, float)
    p.blob(c, V(r, r, r) * .72, "samara", lin("#8a6a35"), 16, 12, .08)
    for i in range(spines):
        y = 1 - 2 * (i + .5) / spines
        a = i * 2.39996
        d = V(math.sqrt(1 - y * y) * math.cos(a), y, math.sqrt(1 - y * y) * math.sin(a))
        if keep is not None and d @ keep < -.1:
            continue
        s = unit(np.cross(d, V(.3, 1, .2)))
        L = r * p.rng.uniform(.85, 1.05)
        q = [c + d * r * .6, c + d * (r * .6 + L * .5) + s * L * .05, c + d * (r * .6 + L * .85) + s * L * .12, c + d * (r * .6 + L * .92) + s * L * .28, c + d * (r * .6 + L * .80) + s * L * .36]
        p.tube(q, [r * .075, r * .06, r * .045, r * .035, r * .012], "samara", lin("#c39a4e") * p.rng.uniform(.8, 1.2), 5, ends=False)


def rubber_band(p):
    a = np.linspace(0, TAU, 90)
    r = .34 + .05 * np.sin(a * 2 + .5) + .025 * np.sin(a * 3)
    q = np.stack([r * np.cos(a), .035 + .030 * np.maximum(0, np.sin(a * 2 + 1)), r * .82 * np.sin(a)], 1)
    ribbon(p, q, .034, .010, "rubber", BAND, np.stack([q[:, 0] * .5, q[:, 1], q[:, 2] * .5], 1))
