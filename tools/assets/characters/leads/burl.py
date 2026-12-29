"""Sergeant Burl: a knotted lump of swirling walnut, a broom of a moustache, and a shoulder plate too big for him."""
import numpy as np
from sculpt import *
from body import Body, spec
from craft import *

WALNUT, WAL_D, HONEY = srgb("#7a4c28"), srgb("#3e2212"), srgb("#a87038")
CANE, BIRCH, BIRCH_D = srgb("#b8925a"), srgb("#cfc1a4"), srgb("#5a4632")
PALE, PALE_D, BRASS = srgb("#b99a6e"), srgb("#7a5a38"), srgb("#b8903e")
KNOTS = [vec(0.120, 0.080, -0.110), vec(-0.150, 0.010, 0.060), vec(0.030, 0.130, 0.090)]


class Burl(Body):
    skin = "walnut"
    style = dict(low="hips", left="relaxed", idle_len=4.6, lean=3, energy=0.6, stride=0.84, tempo=0.90, sway=1.9, bob=0.9, swing=0.8, width=0.055, toe=22,
                 stand={"+hips": (0, -0.030, 0), "+chest": (-4, 0, 0), "+head": (6, -4, 3),
                        "arm_r": (0.42, -0.30, -0.46), "arm_r_f": (-0.80, 0.35, -0.40), "arm_r_n": (0.2, 0.4, 1), "arm_r_p": (1, -0.4, 0.4), "grip_r": 0.55,
                        "arm_l": (0.42, -0.30, -0.46), "arm_l_f": (-0.80, 0.35, -0.40), "arm_l_n": (0.2, 0.4, 1), "arm_l_p": (1, -0.4, 0.4), "grip_l": 0.55,
                        "foot_r": (0.080, 0, 0.0), "foot_r_a": (0, -24), "foot_l": (0.080, 0, 0.0), "foot_l_a": (0, -24)})

    def __init__(self):
        super().__init__(spec(scale=1.965, detail=0.66, torso_tris=11000, head_tris=13000, head_pad=0.10, nose=True,
            head_y=1.205, head_r=(0.184, 0.172, 0.180), muzzle=(0.0, -0.066, -0.050, 0.126, 0.100, 0.138),
            thorax_y=0.900, thorax_r=(0.200, 0.180, 0.150), waist=0.060, shoulder=(0.190, 0.990, 0.004), shoulder2=(0.166, 0.860, -0.004),
            gaster_c=(0.0, 0.640, 0.160), gaster_r=(0.170, 0.166, 0.230), gaster_tilt=-0.18,
            hip=(0.104, 0.620, -0.004), leg=(0.274, 0.262), arm=(0.206, 0.196), arm2=(0.160, 0.154), hand=1.28, foot=1.26,
            worn="#c08a50", setae=False,
            plates=dict(arm1=((0, 0.0270), (0.12, 0.0360), (0.40, 0.0430), (0.70, 0.0300), (0.85, 0.0240), (0.94, 0.0340), (1, 0.0280)),
                        arm2=((0, 0.0240), (0.08, 0.0320), (0.30, 0.0400), (0.62, 0.0310), (1, 0.0245)),
                        leg1=((0, 0.0370), (0.10, 0.0540), (0.36, 0.0660), (0.70, 0.0430), (0.86, 0.0320), (0.94, 0.0460), (1, 0.0370)),
                        leg2=((0, 0.0310), (0.08, 0.0400), (0.28, 0.0480), (0.58, 0.0350), (0.84, 0.0270), (1, 0.0270))),
            eye=dict(x=0.090, y=0.018, r=0.120, a=0.052, up=0.041, dn=0.033, slant=-0.06, iris="#9a7a3a", lid=0.14, scowl=-0.04, cock=0.018, iris_size=0.048, socket="#4a2a14", rim_shade=0.60),
            brow=dict(r=0.0140, len=0.052, y=0.074, drop=0.020, tilt=0.008, col="#241409", bristle=True),
            mouth=dict(y=-0.110, w=0.050, curve=0.006, smirk=0.003, lip=0.0056, lip_col="#8a5a34"),
            antenna=(0.095, 0.125, 0.120), ant_dir=((0.50, 1, 0.15), (0.85, 0.80, 0.30), (0.90, 0.05, 0.10)), ant_r=1.22,
            shell="#6b4021", face="#83532c", dark="#2c180c", accent="#b8903e"))
        self.hair = self._moustache()
        self._cap()
        self._harness()
        self._plate()

    def chest_sdf(self, grow=0.0):
        ny, head = self.neck_y, self.pos("head")

        def f(p):
            q = p.copy()
            q[:, 0] = np.abs(q[:, 0])
            # A barrel, widest below the ribs.
            d = ellipsoid(q, vec(0, 0.958, 0.002), vec(0.190, 0.116, 0.142) + grow)
            d = union(d, ellipsoid(q, vec(0, 0.820, -0.006), vec(0.182, 0.150, 0.150) + grow), 0.05)
            d = union(d, ellipsoid(q, vec(0.172, 0.992, 0.004), vec(0.060, 0.056, 0.064) + grow), 0.030)
            return union(d, capsule(p, vec(0, ny - 0.05, 0), head + [0, 0.02, 0], 0.085 + grow, 0.080 + grow), 0.030)
        return f

    def torso_sdf(self):
        chest, gc, tilt = self.chest_sdf(), vec(*self.s["gaster_c"]), rot((1, 0, 0), self.s["gaster_tilt"])

        def f(p):
            d = chest(p)
            # The growth over his left shoulder: a cauliflower of knots.
            o = vec(-0.150, 1.040, 0.050)
            lump = ellipsoid(p, o, vec(0.084, 0.072, 0.084)) - 0.013 * np.cos(40 * p[:, 0]) * np.cos(38 * p[:, 1] + 1) * np.cos(41 * p[:, 2])
            d = union(d, lump, 0.030)
            for y in (0.790, 0.742):
                d = groove(d, np.where(p[:, 1] < 0.85, p[:, 1] - y + 0.12 * np.abs(p[:, 0]), 1), 0.0060, 0.008)
            g = (p - gc) @ tilt
            e = ellipsoid(g, vec(0, 0, 0.02), vec(0.168, 0.160, 0.215))
            for z in (-0.040, 0.034, 0.106, 0.166):
                e = groove(e, g[:, 2] - z, 0.0070, 0.0080) - 0.0055 * np.exp(-((g[:, 2] - z - 0.018) / 0.012) ** 2)
            e = e - 0.010 * np.exp(-(np.linalg.norm(g - vec(0.110, 0.080, 0.070), axis=1) / 0.040) ** 2)
            return union(d, e, 0.020)
        return f

    def head_sdf(self, carve=True):
        base, c = super().head_sdf(carve), self.head_c

        def f(p):
            q = p - c
            a = np.abs(q * [1, 0, 0]) + q * [0, 1, 1]
            d = base(p)
            # A mallet: round, blunt in front, with a bulb of a nose for the moustache to hang from.
            d = union(d, ellipsoid(a, vec(0.108, -0.050, -0.092), vec(0.056, 0.046, 0.056)), 0.036)
            d = union(d, ellipsoid(q, vec(0, -0.024, -0.182), vec(0.042, 0.032, 0.032)), 0.020)
            d = union(d, ellipsoid(q, vec(0, -0.150, -0.110), vec(0.066, 0.036, 0.056)), 0.030)
            d = union(d, capsule(a, vec(0.034, 0.066, -0.164), vec(0.140, 0.060, -0.112), 0.012, 0.009), 0.026)
            for k in KNOTS:
                r = np.linalg.norm(q - k, axis=1)
                d = d - 0.012 * np.exp(-(r / 0.030) ** 2) + 0.0030 * np.exp(-((r - 0.024) / 0.005) ** 2)
            return groove(d, q[:, 2] - 0.056 + 0.20 * q[:, 1], 0.0055, 0.007)
        return f

    def paint(self, base, top=1.18, bottom=0.72):
        g, c = super().paint(base, 1.12, 0.70), self.head_c

        def f(p, n):
            col = g(p, n)
            # Burl figure: grain that eddies round every knot.
            w = p + 0.060 * np.stack([noise(p, 7, 1), noise(p, 7, 2), noise(p, 7, 3)], 1)
            ring = np.linalg.norm(w - np.round(w / 0.16) * 0.16, axis=1)
            k = 0.5 + 0.5 * np.cos(ring * 2 * np.pi / 0.0145)
            col = mix(col, WAL_D, k * 0.42 * smooth(0.10, 0.03, ring))
            col = mix(col, HONEY, smooth(0.2, 0.9, noise(p, 9, 8)) * 0.40)
            col = mix(col, WAL_D * 0.8, smooth(0.014, 0.006, ring) * 0.8)
            for o in KNOTS:
                r = np.linalg.norm(p - c - o, axis=1)
                col = mix(col, WAL_D, (0.5 + 0.5 * np.cos(r * 2 * np.pi / 0.011)) * smooth(0.040, 0.020, r) * 0.7)
            return col
        return f

    def _moustache(self):
        """A stiff broom of setae rooted under the nose, brushed down and out, hiding the top lip."""
        rng, f, t, out = np.random.default_rng(6), self.head_sdf(False), np.linspace(0, 1, 7), []
        for row in range(5):
            for i in range(27):
                u = (i / 26) * 2 - 1
                p = vec(u * 0.076 + rng.normal(0, 0.0015), self.head_c[1] - 0.058 - 0.0060 * row - 0.012 * u * u, self.head_c[2] - 0.42)
                for _ in range(60):
                    p[2] += np.clip(f(p[None])[0], -0.02, 0.03) * 0.8
                ln = (0.052 + 0.018 * abs(u)) * rng.uniform(0.88, 1.10) * (1 - 0.07 * row)
                d = vec(u * 0.95 + rng.normal(0, 0.05), -0.62 + 0.10 * abs(u), -0.62 + 0.09 * row)
                d /= np.linalg.norm(d)
                path = p - d * 0.006 + np.outer(t * ln, d) + np.outer(t ** 2 * ln, vec(u * 0.20, -0.22, 0.22))
                part = sweep(list(path), list(rng.uniform(0.0042, 0.0056) * (1 - 0.75 * t ** 2.2) + 0.0002), srgb("#2a170b"), HUSK, "head", sides=6)
                v = part.suv[:, 1] / part.suv[:, 1].max()
                part.c[:, :3] = mix(np.tile(srgb("#2a170b"), (len(v), 1)), srgb("#8a5a30") * rng.uniform(0.7, 1.3), smooth(0.45, 1.0, v) * 0.8)
                part.c[:, 3] = 0.45 + 0.55 * smooth(0, 0.4, v)
                out.append(part)
        return out

    def _mandibles(self):
        """Short round-nosed gouges; the left one lost its tip years ago."""
        c = self.head_c
        for side, bone in ((1, "jaw_r"), (-1, "jaw_l")):
            o = c + vec(0.104 * side, -0.112, -0.118)
            m = np.array([side, 1, 1])
            pts = [o, o + vec(0.012, -0.020, -0.034) * m, o + vec(0.004, -0.034, -0.066) * m, o + vec(-0.018, -0.040, -0.090) * m]
            rad = [0.0300, 0.0290, 0.0215, 0.0100]
            if side < 0:
                pts, rad = pts[:3], [0.0300, 0.0290, 0.0200]
            part = sweep(pts, rad, WAL_D * 1.2, self.kind, bone, sides=14)
            v = part.suv[:, 1] / part.suv[:, 1].max()
            part.c[:, :3] = mix(part.c[:, :3], srgb("#c49a60") if side > 0 else srgb("#8a6238"), smooth(0.66, 0.94, v))
            self.body.append(part)

    # -- kit -------------------------------------------------------------
    def around(self, phi, y, off):
        f = self.chest_sdf()
        d = np.stack([np.sin(phi), np.zeros(len(phi)), -np.cos(phi)], 1)
        q = d * 0.40 + np.stack([np.zeros(len(phi)), y, np.zeros(len(phi))], 1)
        for _ in range(70):
            q = q - d * np.clip(f(q) - off, -0.02, 0.02)[:, None] * 0.8
        return q, d

    def _cap(self):
        """A forage cap folded from birch bark, three notches cut in the brim for his rank."""
        c = self.head_c
        o, fr = c + vec(0.030, 0.146, 0.026), rot((0, 0, 1), -0.16) @ rot((1, 0, 0), 0.10)

        def f(p):
            q = p.copy()
            t = np.clip((q[:, 1] + 0.02) / 0.11, 0, 1)
            w = 0.142 * (1 - 0.72 * t ** 1.5)
            r = np.sqrt((q[:, 0] / w) ** 2 + (q[:, 2] / 0.176) ** 2)
            d = np.maximum((r - 1) * 0.10, np.abs(q[:, 1] - 0.040) - 0.062)
            fold = np.maximum((np.sqrt((q[:, 0] / 0.156) ** 2 + (q[:, 2] / 0.190) ** 2) - 1) * 0.13, np.abs(q[:, 1] - 0.002) - 0.030)
            for k in (-0.38, -0.14, 0.10):
                a = np.arctan2(q[:, 0], -q[:, 2]) - 0.55 - k
                fold = np.maximum(fold, 0.0085 - np.abs(a) * 0.17 - 0.35 * np.clip(0.006 - q[:, 1], 0, 1) if False else np.where(q[:, 2] < 0, 0.0085 - np.abs(a) * 0.17 - np.clip(0.004 - q[:, 1], 0, 1), -1))
            d = np.minimum(d, fold)
            for s in (1, -1):
                h = (c + vec(s * self.s["head_r"][0] * 0.30 + 0.004 * s, 0.17, -0.02) - o) @ fr
                d = np.maximum(d, 0.026 - np.linalg.norm((q - h)[:, [0, 2]], axis=1))
            return d * 0.8

        def bark(p, n):
            a = np.arctan2(p[:, 0], p[:, 2])
            col = np.tile(BIRCH, (len(p), 1)) * (1 + 0.10 * noise(p, 20, 3))[:, None]
            dash = smooth(0.55, 0.75, noise(np.stack([a * 0.16, p[:, 1], a * 0], 1), (22, 150, 1), 4))
            col = mix(col, BIRCH_D, dash * 0.85)
            return mix(col, srgb("#b8845a"), smooth(0.4, 0.8, noise(p, 9, 6)) * 0.45)
        self.body.append(sculpt(f, vec(-0.20, -0.05, -0.22), vec(0.20, 0.13, 0.22), 0.0062, 4200, bark, WOOD, "head", ao=0.02).move(fr, o))

    def _harness(self):
        """Split cane braces over both shoulders, a cane girdle and a brass washer for a belt plate."""
        for sx in (1, -1):
            for off in (-0.013, 0.013):
                pts = []
                for t in np.linspace(-0.55, np.pi + 0.45, 26):
                    d = vec(0, np.sin(t), -np.cos(t))
                    p = vec((0.108 + off) * sx, 0.900, 0.0) + d * 0.40
                    for _ in range(70):
                        p = p - d * np.clip(self._cf(p[None])[0] - 0.013, -0.02, 0.02) * 0.8
                    pts.append(p)
                self.body.append(sweep(pts, [0.0140] * 26, CANE * (1.0 if off > 0 else 0.86), WOOD, "chest", sides=8, squash=(1.0, 0.50), up=(1, 0, 0)))
            q, _ = self.around(np.array([sx * 0.62 - 0.14, sx * 0.62 + 0.14]), np.array([0.935, 0.935]), 0.026)
            self.body.append(rope([q[0], (q[0] + q[1]) / 2 + [0, 0, -0.004], q[1]], 0.0100, srgb("#6b4a2a"), "chest", plies=3))
        phi = np.linspace(0, 2 * np.pi, 54)
        for k, y in enumerate((0.752, 0.726, 0.700)):
            q, _ = self.around(phi, np.full(54, y), 0.014)
            self.body.append(sweep(q, [0.0140] * 54, CANE * (0.8 + 0.1 * k), WOOD, "hips", sides=8, caps=False, up=(0, 1, 0)))
        q, d = self.around(np.array([0.0]), np.array([0.726]), 0.034)
        t = np.linspace(0, 2 * np.pi, 40)
        ring = q[0] + np.stack([np.cos(t) * 0.043, np.sin(t) * 0.043, np.zeros(40)], 1)
        self.body.append(sweep(ring, [0.0160] * 40, BRASS, METAL, "hips", sides=10, caps=False, up=(0, 0, 1), squash=(1.2, 0.42)))
        for a in (0.0, np.pi):
            m = q[0] + vec(np.cos(a) * 0.043, 0, 0)
            self.body.append(rope([m + vec(0, 0.030, 0.012), m + vec(0, 0.012, -0.013), m + vec(0, -0.012, -0.013), m + vec(0, -0.030, 0.012)], 0.0072, srgb("#6b4a2a"), "hips", plies=2))
        # A carpenter's pencil of thorn, a peg and a folded order tucked in the girdle.
        q, d = self.around(np.array([0.72, 0.95, -0.80]), np.array([0.735, 0.730, 0.735]), 0.034)
        self.body.append(sweep([q[0] + [0, 0.052, 0], q[0], q[0] - [0, 0.080, 0], q[0] - [0, 0.112, 0]], [0.0090, 0.0100, 0.0090, 0.0008], srgb("#a8502a"), GLOSS, "hips", sides=8))
        self.body.append(sweep([q[1] + [0, 0.040, 0], q[1] - [0, 0.070, 0]], [0.0135, 0.0100], PALE, WOOD, "hips", sides=9))

    def _cf(self, p):
        if not hasattr(self, "_c"):
            self._c = self.chest_sdf()
        return self._c(p)

    def _plate(self):
        """Onyx's shoulder plate, growth rings and all: still built for a bigger ant, tied on with extra cord."""
        sh = self.pos("arm1_r")
        o, d = sh + vec(0.026, 0.024, 0.0), vec(0.62, 0.78, 0.0)
        d /= np.linalg.norm(d)
        fr = frame(d, (0, 0, 1))

        def ringed(q):
            return np.hypot(q[:, 0], q[:, 2])

        def f(p):
            q = (p - o) @ fr
            r = ringed(q)
            dome = q[:, 1] - 0.052 + 1.9 * r ** 2 + 0.0055 * np.clip(np.cos(r * 2 * np.pi / 0.026), 0, 1)
            d_ = np.maximum(np.maximum(dome, -(q[:, 1] - 0.022 + 1.9 * r ** 2)), r - 0.150 + 0.008 * np.cos(np.arctan2(q[:, 0], q[:, 2]) * 8))
            split = np.where(q[:, 2] < -0.05, np.abs(q[:, 0] - 0.02 + 0.10 * q[:, 2]) - 0.004, 1)
            return np.maximum(d_, -split) * 0.75

        def col(p, n):
            r = ringed((p - o) @ fr)
            c = np.tile(PALE, (len(p), 1)) * (1 + 0.10 * noise(p, (12, 50, 12), 5) + 0.05 * noise(p, 60, 1))[:, None]
            c = mix(c, PALE_D * 0.75, smooth(0.2, 0.9, np.cos(r * 2 * np.pi / 0.026)) * 0.75)
            return mix(c, srgb("#2c2527"), smooth(0.128, 0.140, r) * 0.8)
        self.body.append(sculpt(f, o - 0.20, o + 0.20, 0.0062, 5200, col, WOOD, "chest", ao=0.03))
        for z in (0.080, -0.080):
            e = o + fr @ vec(0.100, 0.020, z)
            u = o + fr @ vec(-0.130, 0.012, z)
            q, _ = self.around(np.array([0.9 if z < 0 else 2.2]), np.array([0.90]), 0.012)
            self.body.append(rope([u, u + vec(-0.030, -0.010, 0), vec(0.070, 1.055, z * 1.2)], 0.0095, srgb("#8a6e48"), "chest", plies=3))
            self.body.append(rope([e, (e + q[0]) / 2 + vec(0.020, 0, 0), q[0]], 0.0095, srgb("#8a6e48"), "chest", plies=3))
