"""Onyx: black-lacquered hardwood chipped to pale timber; an anvil head, carved collar, bark shield, a nail for a hammer."""
import numpy as np
from sculpt import *
from body import Body, spec
from craft import *

LACQUER, PALE, PALE_D = srgb("#1b1719"), srgb("#d6b078"), srgb("#8a6238")
BARK, STEEL, CORD = srgb("#5a4130"), srgb("#7f8488"), srgb("#a89468")


def slab(p, c, half, r):
    """A box with rounded edges."""
    q = np.abs(p - c) - (np.asarray(half) - r)
    return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - r


def braid(u, v, turns):
    """Depth 0..1 of a two-strand interlace along u, for v from -1 to 1."""
    a = 2 * np.pi * turns * u
    s1, s2 = 0.52 * np.sin(a), -0.52 * np.sin(a)
    over = np.cos(a) > 0
    d1, d2 = np.abs(v - s1), np.abs(v - s2)
    top, low = np.where(over, d1, d2), np.where(over, d2, d1)
    return np.where(top < 0.34, smooth(0.34, 0.16, top), smooth(0.24, 0.10, low) * (top > 0.40))


class Onyx(Body):
    skin = "lacquer"
    style = dict(hold="staff", left="fist", low="hips", salute=True, idle_len=5.6, lean=4, energy=0.45, stride=0.92, tempo=0.82, sway=1.90, bob=1.45, swing=0.6, width=0.066, toe=18,
                 stand={"+hips": (0, -0.010, 0), "+chest": (2, 0, 0), "+head": (-2, 0, 0), "foot_l": (0.085, 0, -0.030), "foot_r": (0.085, 0, 0.025), "foot_r_a": (0, -20)})

    def __init__(self):
        super().__init__(spec(scale=2.10, detail=0.85, head_pad=0.09, torso_tris=16000, head_tris=15800, nose=False,
            head_y=1.300, head_r=(0.158, 0.128, 0.150), muzzle=(0.0, -0.075, -0.040, 0.140, 0.080, 0.128),
            thorax_y=0.970, thorax_r=(0.190, 0.180, 0.140), waist=0.055, shoulder=(0.196, 1.050, 0.004), shoulder2=(0.158, 0.905, -0.006),
            gaster_c=(0.0, 0.690, 0.120), gaster_r=(0.170, 0.165, 0.230), gaster_tilt=0.10,
            hip=(0.104, 0.700, -0.006), leg=(0.320, 0.305), arm=(0.198, 0.190), arm2=(0.150, 0.145), hand=1.42, foot=1.42, toe=(0.044, 0.104),
            worn="#c79a62", setae=False,
            plates=dict(arm1=((0, 0.0300), (0.10, 0.0400), (0.36, 0.0480), (0.66, 0.0350), (0.82, 0.0300), (0.91, 0.0430), (1, 0.0330)),
                        arm2=((0, 0.0300), (0.08, 0.0390), (0.30, 0.0490), (0.62, 0.0420), (0.86, 0.0340), (0.93, 0.0400), (1, 0.0300)),
                        leg1=((0, 0.0400), (0.10, 0.0560), (0.36, 0.0700), (0.68, 0.0500), (0.82, 0.0400), (0.91, 0.0580), (1, 0.0440)),
                        leg2=((0, 0.0380), (0.08, 0.0500), (0.30, 0.0590), (0.60, 0.0480), (0.84, 0.0380), (0.93, 0.0460), (1, 0.0360))),
            eye=dict(x=0.074, y=0.004, r=0.090, a=0.043, up=0.029, dn=0.025, slant=0.025, iris="#d99a3e", white="#efe0c0", lid=0.025, scowl=0.0),
            brow=dict(r=0.0135, len=0.046, y=0.060, drop=0.004, tilt=0.003, col="#0f0c0d"),
            mandible=0.10,
            mouth=dict(y=-0.081, w=0.065, curve=0.013, lip=0.0055),
            antenna=(0.090, 0.110, 0.120), ant_dir=((0.58, 1, 0.10), (1.0, 0.75, 0.10), (0.58, -0.25, -0.65)), ant_r=1.35,
            shell="#383337", face="#504044", dark="#0e0b0c", accent="#d6b078"))
        self._collar()
        self._shoulders()
        self._shield()
        self._belt()
        self._nail()

    # -- sculpt ----------------------------------------------------------
    def chest_sdf(self, grow=0.0):
        ny, head = self.neck_y, self.pos("head")

        def f(p):
            q = p.copy()
            q[:, 0] = np.abs(q[:, 0])
            # A chest like a cask: broad, flat in front, hardly narrowing.
            d = slab(q, vec(0, 1.000, 0.004), vec(0.196, 0.120, 0.128) + grow, 0.075)
            d = union(d, ellipsoid(q, vec(0.080, 1.010, -0.082), vec(0.096, 0.080, 0.056) + grow), 0.020)
            d = union(d, ellipsoid(q, vec(0, 0.870, 0.004), vec(0.128, 0.110, 0.104) + grow), 0.040)
            d = union(d, ellipsoid(q, vec(0.070, 1.075, 0.070), vec(0.120, 0.070, 0.070) + grow), 0.030)
            return union(d, capsule(p, vec(0, ny - 0.06, 0), head + [0, 0.02, 0], 0.084 + grow, 0.078 + grow), 0.03)
        return f

    def torso_sdf(self):
        chest, gc, tilt = self.chest_sdf(), vec(*self.s["gaster_c"]), rot((1, 0, 0), self.s["gaster_tilt"])
        r = vec(*self.s["gaster_r"])

        def f(p):
            ax = np.abs(p[:, 0])
            d = chest(p)
            front = p[:, 2] < 0
            d = groove(d, np.where(front & (p[:, 1] > 0.93), ax, 1), 0.0055, 0.007)
            for y in (0.935, 0.878, 0.826):
                d = groove(d, np.where(p[:, 1] < 0.96, p[:, 1] - y - 0.12 * ax, 1), 0.0060, 0.008)
            g = (p - gc) @ tilt
            e = ellipsoid(g, vec(0, 0, 0), r)
            e = union(e, slab(g, vec(0, 0.010, -0.030), vec(0.150, 0.120, 0.120), 0.080), 0.03)
            for z in (-0.020, 0.062, 0.130, 0.184):
                line = g[:, 2] - z
                e = groove(e, line, 0.0065, 0.009)
                e = e - 0.0075 * np.exp(-((line + 0.018) / 0.013) ** 2)
            return union(d, e, 0.020)
        return f

    def head_sdf(self, carve=True):
        base, c = super().head_sdf(carve), self.head_c

        def f(p):
            q = p - c
            a = q.copy()
            a[:, 0] = np.abs(a[:, 0])
            d = base(p)
            # The anvil: a flat square top that overhangs, a waist at the eyes, a broad square jaw.
            # Continuous arched brow with a swept-back bevel at the temples.
            brow = a.copy()
            brow[:, 1] += 0.48 * a[:, 0] ** 2
            brow[:, 2] -= 0.74 * a[:, 0] ** 2
            d = union(d, slab(brow, vec(0, 0.088, 0.012), vec(0.176, 0.050, 0.154), 0.045), 0.024)
            d = union(d, slab(a, vec(0, -0.088, -0.012), vec(0.156, 0.056, 0.146), 0.040), 0.030)
            d = union(d, slab(a, vec(0, 0.000, 0.060), vec(0.142, 0.110, 0.110), 0.050), 0.030)
            # Brow shelf over small deep eyes.
            d = union(d, capsule(a, vec(0.020, 0.060, -0.143), vec(0.146, 0.058, -0.118), 0.020, 0.018), 0.016)
            if carve:
                l = (a + c - self.eye_c) @ self.eye_rot
                e = self.s["eye"]
                v = l[:, 1] - e["slant"] * l[:, 0]
                hole = (np.sqrt((l[:, 0] / e["a"]) ** 2 + (v / np.where(v > 0, e["up"], e["dn"])) ** 2) - 1) * e["dn"] * 0.95
                d = cut(d, np.maximum(hole, l[:, 2] + e["r"] * 0.45), 0.007)
                d = groove(d, np.where(a[:, 0] > 0.10, q[:, 1] + 0.036, 1), 0.0050, 0.006)
                d = groove(d, np.where(q[:, 2] > 0.0, q[:, 2] - 0.070, 1), 0.0060, 0.007)
            return d
        return f

    def paint(self, base, top=1.18, bottom=0.72):
        g = super().paint(base, 1.10, 0.80)
        fs = [self.torso_sdf(), self.head_sdf(False)]
        split = self.head_c[1] - 0.17

        def edge(f, p, n, h=0.013):
            """How sharply the surface falls away on every side: high on corners, nil on flats and in hollows."""
            t1 = np.cross(n, np.where(np.abs(n[:, 1:2]) < 0.9, [[0.0, 1.0, 0.0]], [[1.0, 0.0, 0.0]]))
            t1 /= np.maximum(np.linalg.norm(t1, axis=1, keepdims=True), 1e-6)
            t2 = np.cross(n, t1)
            return sum(np.clip(f(p + t * k * h), 0, h) for t in (t1, t2) for k in (1, -1)) / 4

        def f(p, n):
            col = g(p, n)
            # Lacquer wears through only on hard edges, in broken chips with a brown halo.
            e = np.where(p[:, 1] > split, edge(fs[1], p, n), edge(fs[0], p, n)) + 0.0016 * noise(p, 34, 4) + 0.0010 * noise(p, 90, 7)
            # The face is kept oiled: no wear round the eyes, where it would read as a mask.
            q = np.abs(p - self.head_c) * [1, 0, 0] + (p - self.head_c) * [0, 1, 1]
            e = e * smooth(0.075, 0.125, np.linalg.norm((q - [0.060, 0.000, -0.150]) / [1.25, 0.80, 1.0], axis=1))
            # Pale timber showing through at the exposed outer corners.
            corner = smooth(0.121, 0.165, q[:, 0]) * smooth(0.054, 0.103, q[:, 1])
            e += corner * (0.002 + 0.006 * noise(p, 47, 5))
            col = mix(col, PALE_D * 0.55, smooth(0.0024, 0.0036, e) * 0.7)
            return mix(col, PALE * (0.85 + 0.15 * noise(p, (14, 60, 14), 2))[:, None], smooth(0.0036, 0.0044, e) * 0.85)
        return f

    # -- parts -----------------------------------------------------------
    def _mandibles(self):
        """Blunt timber-cutting blocks at the corners of the jaw, square-ended and clear of the mouth."""
        c = self.head_c
        o = c + vec(0.112, -0.112, -0.130)
        fr = rot((0, 1, 0), 0.30) @ rot((1, 0, 0), -0.42)

        def f(p):
            q = (p - o) @ fr
            t = np.clip(-q[:, 2] / 0.105, -0.3, 1)
            # Thick at the root, ground to a chisel edge below, leaning in towards each other.
            q[:, 0] += 0.020 * np.clip(t, 0, 1) ** 2
            d = slab(q, vec(0, 0, -0.045), vec(0.034, 0.040, 0.072), 0.018) + 0.012 * np.clip(t, 0, 1)
            d = np.maximum(d, (q[:, 1] * 0.75 - q[:, 2] * 0.66 - 0.066) * 0.95)
            # Three broad teeth filed into the inner edge.
            return d + 0.006 * np.clip(np.cos(q[:, 2] * 2 * np.pi / 0.036), 0, 1) * smooth(-0.005, -0.022, q[:, 0]) * smooth(0.3, 0.5, t)

        def col(p, n):
            t = -((p - o) @ fr)[:, 2]
            return mix(np.tile(srgb("#49332a"), (len(p), 1)), PALE_D, smooth(0.070, 0.125, t + 0.010 * noise(p, 30, 1)))
        self.both(sculpt(f, o - 0.15, o + 0.13, 0.0050, 1500, col, HUSK, "jaw_r", ao=0.03))

    def carved(self, p, n, cut_):
        grain = 1 + 0.10 * noise(p, (12, 50, 12), 5) + 0.05 * noise(p, 60, 1)
        return mix(PALE * grain[:, None], PALE_D * 0.75, np.clip(cut_, 0, 1) * 0.75)

    def _collar(self):
        """A yoke of pale limewood, knotwork cut all the way round: one unbroken line for one unbroken colony."""
        c = vec(0, 1.118, 0.004)
        rx, rz = 0.202, 0.160

        def at(p):
            q = p - c
            phi = np.arctan2(q[:, 0] / rx, -q[:, 2] / rz)
            rad = np.sqrt((q[:, 0] / rx) ** 2 + (q[:, 2] / rz) ** 2)
            dip = 0.030 * np.cos(phi)
            # u across the band (it slopes outwards and down), w through its thickness.
            r, y = (rad - 1) * 0.180, q[:, 1] + dip
            return phi, r * 0.80 - y * 0.60, r * 0.60 + y * 0.80
        half = 0.052

        def f(p):
            phi, u, w = at(p)
            d = np.maximum(np.abs(u) - half, np.abs(w) - 0.018)
            k = braid(phi / (2 * np.pi), u / (half * 0.80), 8)
            # The strands stand in a sunk field between two plain rims.
            field = smooth(half * 0.86, half * 0.76, np.abs(u)) * smooth(-0.004, 0.006, w)
            return (d + 0.0090 * field * (1 - k)) * 0.75 - 0.005

        def col(p, n):
            phi, u, w = at(p)
            k = braid(phi / (2 * np.pi), u / (half * 0.80), 8)
            return self.carved(p, n, (1 - k) * ((w > 0) & (np.abs(u) < half * 0.80)))
        self.body.append(sculpt(f, c - [0.29, 0.13, 0.25], c + [0.29, 0.13, 0.25], 0.0044, 15000, col, WOOD, "chest", ao=0.02))

    def _shoulders(self):
        """Two lapped plates on each shoulder, each with the ring mark of his nest cut in."""
        sh = self.pos("arm1_r")
        for i, (at, r, bone) in enumerate(((vec(0.020, 0.018, 0), vec(0.094, 0.082, 0.098), "chest"), (vec(0.030, -0.050, 0), vec(0.078, 0.070, 0.086), "arm1_r"))):
            o = sh + at
            axis = vec(0.80, 0.60 - 0.45 * i, 0)
            axis /= np.linalg.norm(axis)

            def ring(p, o=o, axis=axis, r=r):
                q = (p - o) / r
                q /= np.maximum(np.linalg.norm(q, axis=1, keepdims=True), 1e-6)
                a = np.arccos(np.clip(q @ axis, -1, 1))
                return a, np.maximum(np.exp(-((a - 0.34) / 0.055) ** 2), np.maximum(np.exp(-((a - 0.60) / 0.050) ** 2), np.exp(-(a / 0.09) ** 2)))

            def f(p, o=o, r=r, i=i, ring=ring):
                a, k = ring(p)
                d = np.abs(ellipsoid(p, o, r)) - 0.0150
                rim = 0.0060 * np.exp(-((a - 1.18) / 0.09) ** 2)
                return np.maximum(d - rim + 0.0080 * k * (ellipsoid(p, o, r) > 0), (a - 1.30) * 0.075) * 0.85

            def col(p, n, ring=ring):
                return self.carved(p, n, ring(p)[1])
            self.both(sculpt(f, o - r * 1.25, o + r * 1.25, 0.0046, 4200, col, WOOD, bone, ao=0.03))
        # Trenails hold them to the shell.
        for z in (-0.052, 0.052):
            a = sh + vec(0.050, 0.082, z)
            self.both(sweep([a - [0.02, 0.024, 0], a, a + [0.008, 0.010, 0]], [0.0110, 0.0115, 0.0090], PALE_D, WOOD, "chest", sides=9))

    def _shield(self):
        """A tower of oak bark carried on his back: curved, thick, bound at the rim, bitten along one edge."""
        o, fr = vec(0, 1.005, 0.308), rot((1, 0, 0), -0.36)
        w, h = 0.215, 0.300

        def shape(p):
            q = (p - o) @ fr
            y = q[:, 1] - 0.03 * np.cos(q[:, 0] * 7)
            edge = ((np.abs(q[:, 0]) / w) ** 4 + (np.abs(y) / h) ** 5) ** 0.21
            return q, edge

        def f(p):
            q, edge = shape(p)
            z = q[:, 2] + 1.15 * q[:, 0] ** 2
            # Long plates of bark with deep fissures between them.
            # Fissures wander, meet and part, leaving long diamonds, as on an old oak.
            w1 = q[:, 0] + 0.020 * np.sin(q[:, 1] * 19 + 1.0) + 0.030 * noise(p * [1, 0.45, 1], 8, 2)
            w2 = q[:, 0] - 0.012 * np.sin(q[:, 1] * 11 + q[:, 0] * 24) + 0.075 * noise(p * [1, 0.65, 1], 8, 9)
            f1, f2 = np.abs(np.sin(w1 * np.pi / 0.098)), np.abs(np.sin(w2 * np.pi / 0.118 + 1.1))
            lift = np.minimum(smooth(0.02, 0.60, f1), smooth(0.0, 0.42, f2))
            back = -z - 0.012
            face = z - 0.012 - (0.026 + 0.016 * noise(p, 10, 4)) * lift - 0.005 * noise(p, 26, 3) - 0.003 * noise(p, 60, 5)
            return np.maximum.reduce([back, face, (edge - 1 + 0.064 * noise(p, 14, 6) + 0.033 * noise(p, 36, 2)) * 0.2]) * 0.75

        def col(p, n):
            q, edge = shape(p)
            z = q[:, 2] + 1.15 * q[:, 0] ** 2
            k = smooth(0.012, 0.044, z)
            c = mix(np.tile(srgb("#2c1d15"), (len(p), 1)), BARK * 2.05, k)
            c = mix(c, PALE_D, 0.5 * smooth(0.2, 0.8, np.abs(n[:, 0])) * k)
            moss = smooth(0.15, 0.45, noise(p, 8, 11) + 0.4 * n[:, 1]) * smooth(0.02, 0.03, z)
            c = mix(c, srgb("#6f7f3c"), moss * 0.55)
            return mix(c, PALE * 0.8, smooth(0.2, -0.4, (n @ fr)[:, 2]) * 0.8)
        self.body.append(sculpt(f, o - [0.27, 0.36, 0.13], o + [0.27, 0.38, 0.10], 0.0056, 14000, col, WOOD, "chest", ao=0.03))
        # Cord laced through the rim, top and foot.
        for sy in (1, -1):
            # Turn the ends through the bark around the shoulders of the shield.
            x = np.linspace(-0.164, 0.164, 32)
            depth = 0.042 - 1.15 * x ** 2 - 0.074 * smooth(0.137, 0.164, np.abs(x))
            pts = np.stack([x, sy * h * 0.70 + 0.03 * np.cos(x * 7), depth], 1) @ fr.T + o
            self.body.append(rope(pts, 0.0100, CORD, "chest", seed=3 + sy))
        # The rings of his nest, carved into a pale boss in the middle.
        b = o + fr @ vec(0, 0.030, 0.048)

        def boss(p):
            q = (p - b) @ fr
            r = np.hypot(q[:, 0], q[:, 1])
            d = np.maximum(r - 0.072, np.abs(q[:, 2]) - 0.014 + 0.05 * r * r / 0.072)
            return (d + 0.0065 * np.clip(np.cos(r * 2 * np.pi / 0.027), 0, 1) * (q[:, 2] > 0)) * 0.85 - 0.003

        def tone(p, n):
            q = (p - b) @ fr
            return self.carved(p, n, smooth(0.3, 0.9, np.cos(np.hypot(q[:, 0], q[:, 1]) * 2 * np.pi / 0.027)) * (q[:, 2] > 0))
        self.body.append(sculpt(boss, b - 0.10, b + 0.10, 0.0045, 2200, tone, WOOD, "chest", ao=0.02))
        # Two straps over the shoulders.
        chest = self.chest_sdf()
        for sx in (1, -1):
            a = np.linspace(-0.2, np.pi + 0.1, 22)
            pts = []
            for t in a:
                d = vec(0, np.sin(t), -np.cos(t))
                p = vec(0.105 * sx, 1.0, 0.0) + d * 0.32
                for _ in range(60):
                    p = p - d * np.clip(chest(p[None])[0] - 0.012, -0.02, 0.02) * 0.8
                pts.append(p)
            self.body.append(sweep(pts, [0.0160] * 22, srgb("#5a3a22"), CLOTH, "chest", sides=8, squash=(1.0, 0.45), up=(1, 0, 0)))

    def _belt(self):
        """A broad girdle of split cane with three pegs for pinning beams."""
        chest = self.chest_sdf()
        phi = np.linspace(0, 2 * np.pi, 48)
        d = np.stack([np.sin(phi), np.zeros(48), -np.cos(phi)], 1)
        for y, r in ((0.838, 0.0150), (0.812, 0.0150)):
            q = d * 0.30 + [0, y, 0]
            for _ in range(60):
                q = q - d * np.clip(chest(q) - 0.012, -0.02, 0.02)[:, None] * 0.8
            self.body.append(rope(q, r, CORD * (0.9 if y > 0.82 else 0.75), "hips", seed=int(y * 100)))
        for a in (0.85, 1.15, 1.45):
            o = vec(0.150 * np.sin(a), 0.825, -0.128 * np.cos(a))
            self.body.append(sweep([o + [0, 0.045, 0], o + [0, 0.035, 0], o - [0, 0.050, 0], o - [0, 0.100, 0]], [0.0110, 0.0150, 0.0135, 0.0040], PALE * (0.8 + 0.12 * a), WOOD, "hips", sides=9))

    def _nail(self):
        """A bent brad, carried head up: the head is the hammer."""
        from costume import in_hand
        y0, y1 = -1.09, 0.46
        t = np.linspace(0, 1, 22)
        bend = lambda y: 0.022 * np.sin((y - y0) / (y1 - y0) * np.pi)
        y = y0 + (y1 - y0) * t
        rust = lambda part: part.c.__setitem__((slice(None), slice(0, 3)), mix(part.c[:, :3], srgb("#7a4526"), smooth(0.0, 0.45, noise(part.v, 11, 3) + 0.15) * 0.75))
        shaft = sweep(np.stack([bend(y), y, np.zeros(22)], 1), list(np.interp(t, (0, 0.03, 0.10, 1), (0.003, 0.020, 0.034, 0.034))), STEEL, METAL, "hand_r", sides=14)
        rust(shaft)

        def head(p):
            q = p - vec(0, y1, 0)
            r = np.hypot(q[:, 0], q[:, 2])
            d = np.maximum(r - 0.098, np.abs(q[:, 1] - 0.016) - 0.018)
            d = union(d, np.maximum(r - 0.036 - 0.55 * np.maximum(q[:, 1] + 0.075, 0), np.abs(q[:, 1] + 0.035) - 0.045), 0.010)
            # Struck so often that the rim has mushroomed; a cross-hatch still shows on top.
            hatch = np.maximum(np.cos(q[:, 0] * 2 * np.pi / 0.026), np.cos(q[:, 2] * 2 * np.pi / 0.026))
            return (d + 0.0030 * smooth(0.8, 1.0, hatch) * (q[:, 1] > 0.02) - 0.006 * noise(p, 20, 6) * smooth(0.06, 0.10, r)) * 0.85 - 0.004
        cap = sculpt(head, vec(-0.13, y1 - 0.10, -0.13), vec(0.13, y1 + 0.06, 0.13), 0.0055, 2600, STEEL, METAL, "hand_r", ao=0.02)
        rust(cap)
        parts = [shaft, cap] + wrap(vec(bend(-0.17), -0.17, 0), vec(bend(0.17), 0.17, 0), 0.029, 0.030, 17, 0.0118, srgb("#856646"), "hand_r", seed=2, spill=False)
        parts += wrap(vec(bend(0.30), 0.30, 0), vec(bend(0.36), 0.36, 0), 0.034, 0.034, 4, 0.0100, CORD, "hand_r", seed=5, spill=False)
        in_hand(self, parts, offset=(-0.017, 0.021, 0))
