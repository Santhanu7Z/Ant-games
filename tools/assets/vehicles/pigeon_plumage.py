"""The pigeon's wings and tail, laid feather by feather. Used by pigeon.py.

The source model's flat cards are read only for where the quills grow, which
way they point and which bones carry them. Everything visible is laid anew in
ordered rows: quills shingled like slats so they cannot cut through each other,
then rows of coverts above and below that close the gap to the leading edge.
Lengths are in the rig's own units, about one metre to the unit.
"""
import math
import numpy as np

QUILLS = 27


def lin(text):
    out = []
    for i in (1, 3, 5):
        c = int(text[i:i + 2], 16) / 255
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return np.array(out)


BLUE, PALE, SLATE, BAR = lin("#6b7587"), lin("#969fae"), lin("#3a4152"), lin("#15161c")
LINING, SMOKE, EDGE = lin("#b9bdc4"), lin("#6d747f"), lin("#a9adb5")


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    t = np.clip(np.asarray(t, float), 0, 1)
    return a + (b - a) * (t[..., None] if t.ndim else t)


def unit(v):
    return v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-12)


class Coat:
    """Collects feathers into the arrays of one mesh part."""
    KEYS = ("pos", "nor", "idx", "colour", "uv", "uv2", "j", "w")

    def __init__(self, seed):
        self.out = {k: [] for k in self.KEYS}
        self.count = 0
        self.rng = np.random.default_rng(seed)

    def feather(self, root, tip, up, lead, wide, w_root, w_tip, colour, pale=0.0, finger=0.0, curl=.05, camber=.04,
                tilt=.2, blunt=2.4, rows=15, cols=7, splits=0, sweep=None, deep=1.0):
        """lead: which way the leading edge lies; tilt lifts that edge.
        colour(t, x): t from root to tip, x from -1 to 1 at the leading edge."""
        axis = tip - root
        length = np.linalg.norm(axis)
        axis = axis / length
        up = unit(up - axis * (up @ axis))
        side = np.cross(axis, up)
        side = side * (np.sign(side @ lead) or 1.0)
        side, up = side * math.cos(tilt) + up * math.sin(tilt), up * math.cos(tilt) - side * math.sin(tilt)
        t = 1 - (1 - np.linspace(0, 1, rows)) ** 1.5              # rows gather at the tip, where it is round
        x = np.linspace(-1, 1, cols)
        T, X = np.meshgrid(t, x, indexing="ij")
        half = (.45 + .55 * step(0.0, .30, T)) * np.clip(1 - np.clip((T - .72) / .28, 0, 1) ** blunt, 0, 1) ** (1 / blunt)
        half = half * (1 - finger * step(.40, .66, T) * np.where(X > 0, 1.3, .75))
        for _ in range(splits):                                   # barbs that have come unzipped
            at, one, cut = self.rng.uniform(.45, .92), self.rng.choice((-1, 1)), self.rng.uniform(.18, .42)
            near = np.argmin(abs(t - at))
            half[near] *= np.where(X[near] * one > .4, 1 - cut, 1.0)
        off = X * half
        p = (root + axis * (length * T)[..., None] + side * (off * wide * .5)[..., None]
             - up * (curl * length * T ** 2 + camber * wide * off ** 2)[..., None])
        if sweep is not None:
            p = p + sweep * (length * T ** 2)[..., None]
        n = unit(np.cross(np.gradient(p, axis=1), np.gradient(p, axis=0)))
        flip = n[rows // 2, cols // 2] @ up < 0
        n = -n if flip else n
        n[-1] = n[-2]
        a = (np.arange(rows - 1)[:, None] * cols + np.arange(cols - 1)[None, :]).ravel()
        tris = np.stack([a, a + 1, a + cols + 1, a, a + cols + 1, a + cols], 1)
        if flip:
            tris = tris[:, ::-1]
        m = rows * cols
        tt, xx = T.ravel(), X.ravel()
        # Shade where the neighbour lies on it, and at the root under the row in front.
        shade = (.62 + .38 * step(.25, .95, np.abs(xx))) * (.66 + .34 * step(.10, .55, tt)) + .10 * np.exp(-(xx / .12) ** 2) * (1 - tt)
        shade = 1 + (shade - 1) * deep
        weight = w_root[None] * (1 - tt[:, None]) + w_tip[None] * tt[:, None]
        four = np.argsort(-weight, 1)[:, :4]
        w = np.take_along_axis(weight, four, 1)
        put = self.out
        put["pos"].append(p.reshape(-1, 3))
        put["nor"].append(n.reshape(-1, 3))
        put["idx"].append(tris.ravel() + self.count)
        put["colour"].append(np.c_[np.clip(colour(tt, xx) * shade[:, None], 0, 1), np.zeros(m)])
        grain = min(1.0, length / .11)                            # barbs are the same size on every feather
        put["uv"].append(np.c_[.5 + xx * .48, 1 - grain + tt * grain])
        put["uv2"].append(np.c_[np.zeros(m), np.full(m, pale)])
        put["j"].append(four)
        put["w"].append(w / w.sum(1, keepdims=True))
        self.count += m


def spread(array, joints):
    """Four-bone weights as full rows."""
    full = np.zeros((len(array["w"]), joints))
    np.add.at(full, (np.arange(len(full))[:, None], array["j"]), array["w"])
    return full


class Curve:
    """Values known at a few places, smoothed, read anywhere (and a little beyond)."""

    def __init__(self, at, values, soft=1.2):
        at, values = np.asarray(at, float), np.asarray(values, float)
        order = np.argsort(at)
        self.at, values = at[order], values[order]
        k = np.exp(-((np.arange(len(at))[:, None] - np.arange(len(at))[None]) / soft) ** 2)
        line = np.c_[self.at, np.ones(len(at))]
        fit = np.linalg.lstsq(line, values, rcond=None)[0]        # smooth what is left after a straight line
        rest = values - line @ fit
        self.values = line @ fit + (k / k.sum(1, keepdims=True)) @ rest

    def __call__(self, s):
        s = float(s)
        i = int(np.clip(np.searchsorted(self.at, s) - 1, 0, len(self.at) - 2))
        f = (s - self.at[i]) / (self.at[i + 1] - self.at[i])
        return self.values[i] * (1 - f) + self.values[i + 1] * f


def wing(coat, cards, skin, skin_w, side):
    """One wing. cards: the old quills (root, tip, up, w); side: +1 or -1 in x."""
    rng = coat.rng
    cards = sorted((c for c in cards if c["root"][0] * side > 0 and c["out0"] > .048 and c["long0"] > (.0835 if c["out0"] < .18 else .112)),
                   key=lambda c: c["tip"][0] * side + c["root"][0] * side)
    at = np.linspace(0, 1, len(cards))
    root, tip, up = (Curve(at, [c[k] for c in cards]) for k in ("root", "tip", "up"))
    weight = Curve(at, [c["w"] for c in cards], 1.8)
    load = lambda s: np.clip(weight(np.clip(s, 0, 1)), 0, None)
    lead = lambda s: unit(tip(s + .03) - tip(s - .03))            # outward, toward the leading edge
    ahead = np.array([side * .35, .1, -.9])

    first = len(coat.out["pos"])
    # Quills. Ten primaries fan from the hand, then the secondaries, then tertials against the flank.
    for s in np.linspace(-.035, 1, QUILLS + 1):
        r, e = root(s), tip(s)
        outer = float(step(.60, .92, s))
        e = r + (e - r) * (1.0 + .16 * outer + .10 * (1 - step(-.15, .02, s))) * rng.uniform(.965, 1.03)
        tone = rng.uniform(.92, 1.08)
        close = float(step(.06, .24, s))                          # the innermost are plain grey, like the back
        dark, near_tip = (.30 + .70 * float(step(.42, .75, s))) * close, .9 * close
        coat.feather(r, e, up(s), lead(s), .031 - .004 * outer, load(s), load(s),
                     lambda t, x: mix(mix(PALE, BLUE, .5), mix(SLATE, BAR, .5), np.clip(dark * .8 * step(.15, .6, t) + step(.70, .86, t) * near_tip, 0, 1)) * tone,
                     .30 if s > .16 else -2.0, finger=.24 * outer, curl=.05 + .03 * outer, tilt=.21, blunt=2.0 + .6 * (1 - outer), rows=21, cols=9,
                     splits=int(rng.integers(0, 3)), sweep=np.array([0.0, 0.0, -.04 * outer]))

    # The arm between the leading edge and the quills, read off the skin.
    hand = np.abs(skin[:, 0]).max()
    squeeze = (hand - .033) / .2345                              # how far the wing has been shortened
    place = lambda x: .033 + (x - .033) * squeeze
    reach = np.linspace(place(.046), place(.250), 22)
    front, back = [], []
    for x in reach:
        m = np.where(np.abs(skin[:, 0] * side - x) < .010 * squeeze)[0]
        q = skin[m] @ np.array([side * -.35, 0.0, .94])
        front.append(skin[m[np.argsort(-q)[:4]]].mean(0))
        back.append(skin[m[np.argsort(q)[:4]]].mean(0))
    a01 = np.linspace(0, 1, len(reach))
    front, back = Curve(a01, front, 1.6), Curve(a01, back, 1.6)
    # Which quill lies behind each place on the arm: past the wrist they fan from one point.
    behind = lambda a: float(np.interp(a, [0, .706, 1.0], [-.10, .66, 1.0]))

    def cover(rows_of, over):
        """Rows of coverts, from the quills forward, so that each lies on the one behind."""
        layers = len(rows_of)
        for k, (c, long, wide, gap, paint, pale) in enumerate(rows_of):
            count = int(round(.262 * squeeze / gap))
            inner = -int(count * .08) if over < 0 else 0          # under the wing the rows run on in to the flank
            row = np.arange(inner, count + 1)
            humps = []
            for i in row:
                a = (i + .5 * (k % 2)) / count
                base, n = front(a) * (1 - c) + back(a) * c, unit(up(behind(a))) * over
                near = np.argsort(((skin - base) ** 2).sum(1))[:10]
                humps.append(((skin[near] - base) @ n).max())
            humps = Curve(row, np.array(humps)[:, None], 5.0)
            laid = np.concatenate(coat.out["pos"][first:])
            plan = []
            for i in row:
                a = np.clip((i + .5 * (k % 2)) / count + rng.uniform(-.1, .1) / count, -.01 + inner / count, 1.0)
                s = behind(a)
                n = unit(up(s)) * over
                base = front(a) * (1 - c) + back(a) * c
                along = unit(tip(s) - root(s))
                along = unit(along - n * (along @ n))
                along = unit(along + np.cross(n, along) * rng.normal(0, .07))
                r = base + n * (max(humps(i)[0], 0) + .0006)
                e = base + along * long * rng.uniform(.90, 1.14) * (1 - (.42 if long > .03 else .72) * step(.72, 1.0, a)) * (1 - .30 * (1 - step(-.10, .10, a)) * (over < 0))
                # How far must each end rise to clear what is already there?
                lift = -1.0
                for t in (.3, .5, .7, .85, 1.0):
                    q = r + (e - r) * t
                    d = laid - q
                    h = d @ n
                    over_it = (np.linalg.norm(d - h[:, None] * n, axis=1) < .0045) & (np.abs(h) < .008)
                    if over_it.any():
                        lift = max(lift, (np.quantile(h[over_it], .95) + .0008) / t)
                plan.append((a, s, n, base, r, e, lift if lift > -1 else .002))
            rise = np.minimum(np.array([q[-1] for q in plan]), .012)                # neighbours rise together, so the row stays a row
            rise = np.maximum(np.maximum(rise, np.r_[rise[1:], rise[-1]]), np.r_[rise[0], rise[:-1]])
            if long < .015:                                      # the marginals lie tight round the edge
                rise = np.minimum(rise, .0008)
            rise = Curve(row, rise[:, None], 3.0)
            for i, (a, s, n, base, r, e, _) in zip(row, plan):
                if a > .86 and c < .45 or over > 0 and (c < .7 and a > .82 or c < .9 and a > .86 or a > .92):                          # past the wrist the edge lies clean
                    continue
                e = e + n * rise(i)[0]
                near = np.argsort(((skin - base) ** 2).sum(1))[:10]
                w0 = skin_w[near].mean(0)
                w1 = w0 * (1 - .75 * c) + load(s) * .75 * c
                lay = lead(s) if over > 0 else -lead(s)
                coat.feather(r, e, n, lay, wide * rng.uniform(.80, 1.02) , w0, w1, paint(a, rng.uniform(.90, 1.08)), pale if over > 0 else -.9 * (1 - float(step(.02, .36, a))), curl=.0, camber=.05,
                             tilt=.14, blunt=1.75, rows=17, cols=9, splits=int(rng.random() < .35))

    def upper(bar, light):
        def paint(a, tone):
            keep = bar * float(1 - step(.62, .74, a))
            return lambda t, x: mix(mix(PALE, BLUE, .25 + light * float(step(.5, 1, a))) * tone, mix(BAR, SLATE, .55), keep * step(.58, .68, t) * (1 - step(.94, .985, t)))
        return paint

    def lower(smoke):
        grey = lambda a: 1 - float(step(-.02, .46, a + .06 * math.sin(a * 97)))            # by the flank they take the body's colour
        return lambda a, tone: (lambda t, x: mix(mix(mix(LINING, mix(BLUE, PALE, .55), .85 * grey(a)), SMOKE, smoke + .25 * float(step(.7, 1, a))), EDGE, step(.86, .98, t) * .7) * tone)

    #        chord  long  wide  gap    paint
    cover([(1.00, .060, .021, .0085, upper(1.0, .5), .7), (.78, .046, .019, .0085, upper(0, .45), .8), (.58, .036, .018, .0085, upper(1.0, .4), .8),
           (.40, .029, .016, .0080, upper(0, .35), .9), (.22, .024, .014, .0075, upper(0, .3), .9), (.05, .021, .013, .0044, upper(0, .3), .9), (-.02, .013, .010, .0034, upper(0, .3), .9)], 1.0)
    cover([(1.00, .046, .021, .0085, lower(.60), 0.0), (.74, .042, .019, .0085, lower(.34), 0.0), (.50, .034, .017, .0085, lower(.16), 0.0),
           (.28, .027, .015, .0080, lower(.06), 0.0), (.07, .021, .013, .0044, lower(0), 0.0), (.02, .013, .010, .0034, lower(0), 0.0)], -1.0)

    # The front edge is rounded over with small scales: five rows, from under the wing to on top of it.
    for lane, angle in enumerate((-1.45, 1.25, -.75, .65, 0.0)):
        for a in np.linspace(-.02, .93, 86) + .0055 * (lane % 2):
            near_body = 1 - float(step(.0, .30, a))              # fades into the shoulder, small and grey
            end = float(step(.70, .93, a))                       # and dies away into the hand
            base, ahead_of = front(a), unit(front(a) - back(a))
            out = unit(front(a + .02) - front(a - .02))
            ahead_of = unit(ahead_of - out * (ahead_of @ out))
            top = unit(up(behind(a)))
            top = unit(top - out * (top @ out) - ahead_of * (top @ ahead_of))
            face = ahead_of * math.cos(angle) + top * math.sin(angle)
            near = np.argsort(((skin - base) ** 2).sum(1))[:14]
            r = base + face * (max(((skin[near] - base) @ face).max(), 0) + .0003)
            tone, long = rng.uniform(.88, 1.04), .0120 * rng.uniform(.85, 1.15) * (1 - .45 * near_body) * (1 - .55 * end)
            onto = np.argsort(((skin - r - out * long) ** 2).sum(1))[:10]
            tuck = back(a) - front(a)
            tip_at = r + out * long + unit(tuck) * long * .22 * abs(math.sin(angle))
            coat.feather(r, tip_at, face, top, .0105 * (1 - .40 * near_body) * (1 - .40 * end), skin_w[near[:10]].mean(0), skin_w[onto].mean(0),
                         lambda t, x: mix(mix(mix(PALE, BLUE, .12), mix(BLUE, PALE, .5), near_body), SMOKE, .35 * end) * tone,
                         -.4 - .5 * near_body, curl=.03, camber=.10, tilt=0.0, blunt=1.7, rows=9, cols=7)


def tail(coat, cards):
    """Twelve feathers in a fan, the middle pair on top, each with its own dark band."""
    cards = sorted(cards, key=lambda c: c["tip"][0])
    at = np.linspace(-1, 1, len(cards))
    tip, weight = Curve(at, [c["tip"] for c in cards], 2.0), Curve(at, [c["w"] for c in cards], 2.0)
    root = np.mean([c["root"] for c in cards], 0) * np.array([0.0, 1, 1])
    long = np.quantile([np.linalg.norm(c["tip"] - root) for c in cards], .7) * 1.12
    # One flat fan, each feather laid a little above the last, so none can cut its neighbour.
    middle = unit(tip(0.0) - root) * np.array([0.0, 1, 1])
    n = unit(np.cross(middle, np.array([1.0, 0, 0])))
    n = n * (np.sign(n[1]) or 1.0)
    fan = max(math.atan2(abs(unit(tip(s) - root)[0]), unit(tip(s) - root) @ unit(middle)) for s in (-1.0, 1.0))
    for rank, k in enumerate(sorted(range(12), key=lambda k: (-abs(k - 5.5), k))):
        s = (k - 5.5) / 5.5
        w = np.clip(weight(s), 0, None)
        way = unit(middle) * math.cos(fan * s) + np.array([1.0, 0, 0]) * math.sin(fan * s)
        rise = n * (.0015 * rank - .010)
        r = root + np.array([s * .012, 0.0, 0.0]) + rise
        e = r + way * long * (1 - .06 * s * s) * coat.rng.uniform(.965, 1.015)
        band, tone = coat.rng.uniform(-.018, .018), coat.rng.uniform(.88, 1.10)
        coat.feather(r, e, n, np.array([-np.sign(s), 0.0, 0]), .034, w, w,
                     lambda t, x: mix(mix(BLUE, PALE, .25) * tone, BAR, step(.745 + band, .80 + band, t + .035 * x * x + .008 * np.sin(x * 9 + rank * 2.1)) * (1 - .6 * step(.965, .985, t))),
                     .12, curl=.03, camber=.0, tilt=0.0, blunt=2.1, rows=64, cols=11, deep=1.35)
