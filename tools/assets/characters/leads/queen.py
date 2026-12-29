"""The Leafcutter Queen: old cherry wood polished by many hands, a mantle of living leaves, a crown still in bud."""
import numpy as np
from sculpt import *
from body import Body, spec
from craft import *
from leads.pip import chain_weights


class Queen(Body):
    skin = "chestnut"
    LACE, TWIG, BUD, PETAL = srgb("#b3a588"), srgb("#5d4229"), srgb("#6f8c30"), srgb("#d9a898")
    GREEN, LIME, GOLD, RUST = srgb("#2f5c20"), srgb("#5c7d28"), srgb("#96691c"), srgb("#74331a")
    BLOOM, ring, rubbed = srgb("#c9556a"), srgb("#8a4a2c"), srgb("#b9773f")
    over = {}              # how another colony's queen differs, see leads/queens.py
    style = dict(low="folded", left="relaxed", idle_len=6.0, lean=1, energy=0.35, stride=0.72, tempo=0.80, sway=0.8, bob=0.4, swing=0.35, width=0.018, toe=8,
                 stand={"+hips": (0, 0, 0), "+chest": (3, 0, 0), "+neck": (-2, 0, 0), "+head": (3, 3, 2),
                        "arm_r": (0.42, -0.42, -0.50), "arm_r_f": (0.10, 0.10, -1), "arm_r_n": (0, 1, 0.15), "arm_r_p": (1, -0.5, 0.2), "grip_r": 0.12,
                        "foot_l": (0.045, 0, -0.020), "foot_r": (0.045, 0, 0.020)})

    def __init__(self):
        super().__init__(self.royal(scale=2.17, detail=0.80, torso_tris=17000, head_tris=13000, head_pad=0.09,
            head_y=1.415, head_r=(0.156, 0.150, 0.150), muzzle=(0.0, -0.086, -0.048, 0.094, 0.090, 0.112),
            thorax_y=1.030, thorax_r=(0.150, 0.170, 0.150), waist=0.040, shoulder=(0.128, 1.120, -0.014), shoulder2=(0.112, 0.985, -0.022),
            gaster_c=(0.0, 0.700, 0.200), gaster_r=(0.170, 0.170, 0.430), gaster_tilt=-0.10,
            hip=(0.078, 0.770, -0.020), leg=(0.352, 0.342), arm=(0.206, 0.200), arm2=(0.162, 0.158), hand=0.98, foot=0.96,
            worn="#c98a5a", setae=False,
            plates=dict(arm1=((0, 0.0180), (0.12, 0.0225), (0.38, 0.0250), (0.66, 0.0165), (0.80, 0.0140), (0.88, 0.0210), (0.93, 0.0165), (1, 0.0185)),
                        arm2=((0, 0.0160), (0.08, 0.0205), (0.26, 0.0230), (0.58, 0.0160), (0.84, 0.0135), (0.93, 0.0180), (1, 0.0150)),
                        leg1=((0, 0.0240), (0.10, 0.0340), (0.34, 0.0420), (0.66, 0.0265), (0.82, 0.0185), (0.89, 0.0290), (1, 0.0240)),
                        leg2=((0, 0.0205), (0.07, 0.0260), (0.24, 0.0310), (0.52, 0.0210), (0.80, 0.0160), (1, 0.0165))),
            eye=dict(x=0.070, y=0.000, r=0.116, a=0.060, up=0.043, dn=0.031, slant=0.12, iris="#e08a1c", lid=0.16, scowl=-0.02, socket="#4a1f14", rim_shade=0.55),
            brow=dict(r=0.0080, len=0.046, y=0.070, drop=0.020, tilt=0.004, col="#2a100b"),
            mouth=dict(y=-0.100, w=0.042, curve=0.014, smirk=0.002, lip=0.0052, lip_col="#7c3626"),
            antenna=(0.140, 0.210, 0.180), ant_dir=((0.36, 1, 0.16), (0.90, 0.62, 0.22), (1.0, -0.02, -0.10)), ant_r=0.95,
            shell="#5e2618", face="#743322", dark="#240c08", accent="#8db63a"))
        self._wings()
        self._mantle()
        self._lace()
        self._crown()

    def royal(self, **s):
        for k, v in self.over.items():
            s[k] = dict(s[k], **v) if isinstance(v, dict) and isinstance(s.get(k), dict) else v
        return spec(**s)

    def head_shape(self, d, q, a):
        return d

    # -- sculpt ----------------------------------------------------------
    def chest_sdf(self, grow=0.0):
        ny, head = self.neck_y, self.pos("head")

        def f(p):
            q = p.copy()
            q[:, 0] = np.abs(q[:, 0])
            # The deep domed thorax of a queen who once flew.
            d = ellipsoid(q, vec(0, 1.085, 0.030), vec(0.142, 0.118, 0.146) + grow)
            d = union(d, ellipsoid(q, vec(0.106, 1.118, -0.010), vec(0.044, 0.042, 0.048) + grow), 0.026)
            d = union(d, ellipsoid(q, vec(0, 0.930, 0.000), vec(0.082, 0.128, 0.084) + grow), 0.042)
            return union(d, capsule(p, vec(0, ny - 0.05, 0), head + [0, 0.02, 0], 0.040 + grow, 0.036 + grow), 0.03)
        return f

    def abdomen(self, p):
        """Local frame of the long abdomen: it sweeps back and down, then lifts a little at the tip."""
        g = (p - vec(*self.s["gaster_c"])) @ rot((1, 0, 0), self.s["gaster_tilt"])
        z = np.clip(g[:, 2], 0, None)
        g[:, 1] += 0.42 * z - 0.62 * z ** 2
        return g

    def torso_sdf(self):
        chest = self.chest_sdf()

        def f(p):
            d = chest(p)
            up = p[:, 1] > 1.0
            d = groove(d, np.where(up & (p[:, 2] > 0.02), np.abs(p[:, 0]) - 0.052, 1), 0.005, 0.006)
            d = groove(d, np.where(up, p[:, 2] - 0.030 - 0.10 * np.abs(p[:, 0]), 1), 0.005, 0.006)
            for y in (0.945, 0.905, 0.868):
                d = groove(d, np.where(p[:, 1] < 0.97, p[:, 1] - y - 0.25 * np.abs(p[:, 0]), 1), 0.005, 0.006)
            g = self.abdomen(p)
            front, back = 0.200, 0.560
            t = np.where(g[:, 2] < 0, -g[:, 2] / front, g[:, 2] / back)
            prof = np.clip(1 - np.clip(t, 0, 1) ** 2.3, 0, 1) ** 0.64
            rad = np.hypot(g[:, 0], g[:, 1])
            e = np.where(t < 1, (rad - 0.172 * prof) * 0.72, 9.0)
            e = np.minimum(e, np.linalg.norm(g - [0, 0, back], axis=1))
            e = np.where(g[:, 2] < 0, ellipsoid(g, vec(0, 0, 0), vec(0.166, 0.170, front)), e)
            for k in range(7):
                line = g[:, 2] - (-0.04 + 0.080 * k) + 0.5 * rad ** 2
                e = groove(e, line, 0.0060, 0.0085) - 0.0060 * np.exp(-((line + 0.020) / 0.013) ** 2)
            d = union(d, ellipsoid(p, vec(0, 0.862, 0.040), vec(0.054, 0.030, 0.056)), 0.014)
            return union(d, e, 0.020)
        return f

    def head_sdf(self, carve=True):
        base, c = super().head_sdf(carve), self.head_c

        def f(p):
            q = p - c
            a = np.abs(q * [1, 0, 0]) + q * [0, 1, 1]
            d = base(p)
            # Broad, heart-topped, drawn to a fine chin: the head Juniper's line inherits.
            d = union(d, ellipsoid(a, vec(0.080, 0.062, 0.036), vec(0.104, 0.098, 0.122)), 0.05)
            d = d + 0.020 * np.exp(-(a[:, 0] / 0.036) ** 2) * smooth(0.07, 0.15, q[:, 1]) * smooth(0.02, -0.06, q[:, 2])
            d = union(d, ellipsoid(a, vec(0.092, -0.046, -0.086), vec(0.034, 0.024, 0.034)), 0.030)
            d = union(d, ellipsoid(a, vec(0, -0.164, -0.092), vec(0.030, 0.024, 0.030)), 0.035)
            d = self.head_shape(d, q, a)
            for u, v in CRACKS:
                d = d + 0.0030 * np.exp(-(capsule(q, u, v, 0.0) / 0.0026) ** 2)
            if carve:
                for k in (0.056, 0.000, -0.056):
                    d = groove(d, np.where(q[:, 2] > 0.034, q[:, 1] - k + 0.30 * a[:, 0], 1), 0.0045, 0.0045)
            return d
        return f

    def paint(self, base, top=1.18, bottom=0.72):
        g = super().paint(base, 1.16, 0.70)

        def f(p, n):
            col = g(p, n)
            # Growth rings on the abdomen, rubbed gold where hands have rested.
            h = self.abdomen(p)
            on = (p[:, 1] < 0.90) & (h[:, 2] > -0.19)
            rings = 0.5 + 0.5 * np.sin((h[:, 2] + 0.018 * noise(p, 7, 2)) * 2 * np.pi / 0.020)
            col = mix(col, self.ring, on * smooth(0.55, 0.95, rings) * 0.45)
            rub = on * smooth(0.45, 1.0, n[:, 1]) * smooth(0.0, 0.5, noise(p, 6, 8) + 0.25)
            return mix(col, self.rubbed, rub * 0.40)
        return f

    # -- what she wears --------------------------------------------------
    def _wings(self):
        """Four stubs where her wings broke away after the one flight of her life."""
        for x, y, z, ln, k in ((0.076, 1.158, 0.092, 0.120, 1.0), (0.070, 1.128, 0.140, 0.085, 0.8)):
            def place(u, v, x=x, y=y, z=z, ln=ln, k=k):
                s = u * 2 - 1
                ragged = 1 - 0.22 * np.abs(np.sin(u * 7.3 + k * 5)) - 0.10 * np.abs(np.sin(u * 19))
                r = v * ln * ragged
                w = 0.026 * k + 0.030 * v
                return np.stack([x + r * 0.72, y + r * 0.16 + s * 0.006, z + s * w + r * 0.80 + 0.010 * np.sin(s * 3) * v], 1)

            def dye(uv):
                vein = np.exp(-((np.abs(uv[:, 0] * 2 - 1) - 0.45) / 0.09) ** 2) + np.exp(-((uv[:, 0] * 2 - 1) / 0.08) ** 2)
                return mix(np.tile(srgb("#a8743c"), (len(uv), 1)), srgb("#6b3a1c"), np.clip(vein, 0, 1) * 0.8)
            self.both(sheet(place, 12, 8, 0.0045, dye, HUSK, "chest"))
            self.both(sweep([vec(x - 0.012, y - 0.014, z), vec(x + 0.012, y + 0.010, z + 0.006)], [0.020 * k, 0.014 * k], self.shell * 0.8, self.kind, "chest", sides=10))

    def _mantle(self):
        """Leaf over leaf from shoulder to heel: this year's green above, last year's gold at the hem."""
        f = self.torso_sdf()
        rng = np.random.default_rng(12)
        # Three hanging strips each carry a chain; every leaf is pinned to the strip below it.
        def surface(az, y):
            """Bell that clears the body: radius from the sculpt near the shoulders, then a widening cone."""
            t = np.clip((1.150 - y) / 0.980, 0, 1)
            r = 0.150 + 0.075 * smooth(0, 0.25, t) + 0.235 * t ** 1.3
            back = 0.5 - 0.5 * np.cos(az)
            r = r * (1 + 0.42 * back * smooth(0.25, 0.9, t))
            return np.stack([r * np.sin(az), y, 0.020 - r * np.cos(az)], -1)
        strips = (np.pi * 0.62, np.pi, np.pi * 1.38)
        tops = (0.22, 0.42, 0.62, 0.82)
        chains = []
        for k, az in enumerate(strips):
            mid = surface(np.full(5, az), 1.150 - 0.980 * np.array(tops + (1.0,)))
            names = ["mantle%d_%d" % (k + 1, i + 1) for i in range(4)]
            for i in range(4):
                self.bone(names[i], names[i - 1] if i else "chest", mid[i])
            self.spring(names, mid[-1], stiff=7.0, drag=3.6, weight=7.0, flutter=0.8)
            chains.append((az, chain_weights(["chest"] + names, (0.0,) + tops)))

        def weigh(p):
            az = np.arctan2(p[:, 0], -(p[:, 2] - 0.020)) % (2 * np.pi)
            v = np.clip((1.150 - p[:, 1]) / 0.980, 0, 1)
            near = np.stack([np.exp(-((az - a) / 0.42) ** 2) for a, _ in chains], 1) + 1e-4
            near /= near.sum(1, keepdims=True)
            out, root = [], np.zeros(len(p))
            for j, (_, ch) in enumerate(chains):
                for name, w in ch(v):
                    if name == "chest":
                        root += w * near[:, j]
                    else:
                        out.append((name, w * near[:, j]))
            return out + [("chest", root)]
        rows = 8
        self.cape = []
        for r in range(rows):
            v0 = r / rows * 0.80
            n = 9 + r
            for i in range(n):
                # Open in front; staggered like roof tiles.
                az = 0.80 + (2 * np.pi - 1.60) * (i + 0.5 * (r % 2) + rng.uniform(-0.15, 0.15) + 0.25) / n
                if az > 2 * np.pi - 0.74:
                    continue
                ln, wd = 0.245 + 0.020 * r + rng.uniform(-0.02, 0.03), 0.078 + 0.007 * r
                lift, twist, bite = rng.uniform(0.004, 0.022), rng.uniform(-0.25, 0.25), rng.uniform(0.6, 1.4)
                y0 = 1.158 - 0.980 * v0

                def leafy(u, v, az=az, ln=ln, wd=wd, lift=lift, twist=twist, bite=bite, y0=y0, r=r):
                    s = u * 2 - 1
                    # Pointed oval with a bite-cut lower edge.
                    w = wd * np.sin(np.pi * np.clip(v * 0.84 + 0.10, 0, 1)) ** 0.75
                    cut = 1 - 0.10 * np.abs(np.sin(s * 4.4 * bite)) * smooth(0.75, 1.0, v)
                    y = y0 - ln * v * cut
                    c = surface(np.full(len(u), az), y)
                    rad = np.hypot(c[:, 0], c[:, 2] - 0.020)
                    a2 = az + (s * w + twist * ln * v * 0.5) / np.maximum(rad, 0.12)
                    p = surface(a2, y)
                    o = np.stack([np.sin(a2), np.zeros(len(u)), -np.cos(a2)], 1)
                    # Tiles sit proud at the tip, folded along the midrib.
                    return p + o * (0.012 + 0.004 * r % 0.008 + (0.018 + lift) * v + 0.016 * np.abs(s) * w / wd)[:, None]
                age = np.clip(v0 / 0.80 * 1.05 + rng.uniform(-0.16, 0.16), 0, 1)
                hue = mix(mix(self.GREEN, self.LIME, np.array([smooth(0.0, 0.45, age)]))[0:3].reshape(-1), self.GOLD, np.array([smooth(0.45, 0.80, age)])).reshape(-1)[:3]
                hue = mix(hue, self.RUST, np.array([smooth(0.80, 1.05, age) * 0.7])).reshape(-1)[:3] * rng.uniform(0.85, 1.12)

                def dye(uv, hue=hue, age=age):
                    s, v = uv[:, 0] * 2 - 1, uv[:, 1]
                    rib = np.exp(-(s / 0.07) ** 2)
                    side = np.clip(np.cos((v - 0.35 * np.abs(s)) * 2 * np.pi * 6), 0, 1) ** 8 * 0.6
                    c = np.tile(hue, (len(uv), 1)) * (0.80 + 0.30 * v)[:, None]
                    c = mix(c, hue * 1.5 + 0.03, np.clip(rib + side, 0, 1) * 0.55)
                    return mix(c, srgb("#7a4a22"), smooth(0.80, 1.0, np.abs(s)) * age * 0.5 + smooth(0.93, 1.0, v) * 0.5)
                self.cape.append(sheet(leafy, 9, 11, 0.0045, dye, LEAF, lambda uv, p: weigh(p)))

    def _lace(self):
        """A ruff of pale threads from the fungus gardens her people farm, tied with one green stem."""
        rng, chest = np.random.default_rng(5), self.chest_sdf()
        n = 120
        phi = np.linspace(0, 2 * np.pi, n, endpoint=False)
        d = np.stack([np.sin(phi), np.zeros(n), -np.cos(phi)], 1)
        q = d * 0.32 + [0, 1.196, 0]
        for _ in range(60):
            q = q - d * np.clip(chest(q) - 0.006, -0.02, 0.02)[:, None] * 0.8
        for k in range(n):
            t = np.linspace(0, 1, 8)
            ln = 0.070 * rng.uniform(0.75, 1.15) * (1 + 0.35 * np.cos(phi[k]) ** 2)
            path = q[k] + np.outer(t * ln, d[k]) + np.outer(0.026 * np.sin(t * 2.4) - 0.034 * t ** 2, (0, 1, 0)) + np.outer(0.010 * np.sin(t * 3 + k), np.cross(d[k], (0, 1, 0)))
            self.body.append(sweep(list(path), list(0.0036 * (1 - 0.6 * t)), self.LACE, FUZZ, "chest", sides=5, caps=False))
            self.body.append(blob(path[-1], vec(0.0085, 0.0085, 0.0085) * rng.uniform(0.7, 1.2), self.LACE * 1.05, FUZZ, "chest", 7, 5))
        k = np.append(np.arange(0, n, 4), 0)
        self.body.append(sweep(q[k] + d[k] * 0.006, [0.0095] * len(k), self.BUD * 0.7, LEAF, "chest", sides=8, caps=False))

    def _crown(self):
        """Grown, not made: twigs trained into a ring, new buds, and one blossom that opened this morning."""
        head, c, rng = self.head_sdf(False), self.head_c, np.random.default_rng(3)
        phi = np.linspace(0, 2 * np.pi, 61)
        for s in range(3):
            y = c[1] + 0.118 + 0.018 * np.cos(phi) + 0.014 * np.sin(phi * 3 + s * 2.1)
            d = np.stack([np.sin(phi), np.zeros(61), -np.cos(phi)], 1)
            q = d * 0.32 + np.stack([np.zeros(61), y, np.full(61, c[2] + 0.012)], 1)
            for _ in range(60):
                q = q - d * np.clip(head(q) - 0.010 - 0.006 * np.sin(phi * 3 + s * 2.1 + 1.5), -0.02, 0.02)[:, None] * 0.8
            self.body.append(sweep(q, 0.0085 + 0.0016 * np.sin(phi * 7 + s), self.TWIG * (0.9 + 0.12 * s), WOOD, "head", sides=8, caps=False))
        ring = q
        for i, a in enumerate(np.linspace(0.30, 2 * np.pi - 0.30, 13)):
            j = int(a / (2 * np.pi) * 60)
            o, out = ring[j], vec(np.sin(a), 0, -np.cos(a))
            back = 0.5 - 0.5 * np.cos(a)
            ln = 0.085 + 0.115 * back + rng.uniform(-0.012, 0.012) + (0.03 if i % 2 == 0 else 0)
            d = vec(0, 1, 0) + out * (0.42 + 0.25 * back)
            d /= np.linalg.norm(d)
            side = np.cross(d, out)
            t = np.linspace(0, 1, 7)
            path = o + np.outer(t * ln, d) + np.outer(0.012 * np.sin(t * 5 + i), side)
            self.body.append(sweep(list(path), list(0.0078 - 0.0040 * t), self.TWIG, WOOD, "head", sides=7))
            for u, sgn in ((0.45, 1), (0.72, -1)):
                b = o + d * ln * u
                e = b + side * sgn * 0.020 + d * 0.018
                self.body.append(sweep([b, (b + e) / 2 + d * 0.002, e, e + d * 0.010], [0.0030, 0.0068, 0.0062, 0.0010], self.BUD, LEAF, "head", sides=7))
            tip = path[-1]
            self.body.append(sweep([tip - d * 0.004, tip + d * 0.010, tip + d * 0.024, tip + d * 0.036], [0.0058, 0.0105, 0.0082, 0.0012], self.BUD * 1.1, LEAF, "head", sides=8))
        # The blossom, over her left brow.
        a = 2 * np.pi - 0.62
        j = int(a / (2 * np.pi) * 60)
        n = vec(np.sin(a), 0.55, -np.cos(a))
        n /= np.linalg.norm(n)
        o = ring[j] + n * 0.016
        fr = frame(n, (0, 1, 0))
        for i in range(5):
            w = i * 2 * np.pi / 5

            def petal(u, v, w=w):
                s = u * 2 - 1
                r = 0.010 + 0.056 * v
                b = 0.026 * np.sin(np.pi * np.clip(v * 0.80 + 0.12, 0, 1)) ** 0.7 * (1 - 0.12 * np.exp(-(s / 0.2) ** 2) * (v > 0.9))
                l = np.stack([np.cos(w) * r - np.sin(w) * s * b, 0.022 * v ** 1.6 + 0.006 * s ** 2, np.sin(w) * r + np.cos(w) * s * b], 1)
                return o + l @ fr.T
            self.body.append(sheet(petal, 8, 8, 0.0035, lambda uv: mix(np.tile(self.BLOOM, (len(uv), 1)), self.PETAL, smooth(0.0, 0.5, uv[:, 1])), LEAF, "head"))
        for i in range(9):
            w = i * 2.4
            e = o + fr @ vec(np.cos(w) * 0.013, 0.026, np.sin(w) * 0.013)
            self.body.append(sweep([o, e], [0.0016, 0.0014], self.LACE, FUZZ, "head", sides=4))
            self.body.append(blob(e, vec(0.0042, 0.0042, 0.0042), srgb("#e6a51c"), FUZZ, "head", 6, 4))


CRACKS = [(vec(0.030, 0.120, -0.110), vec(0.052, 0.082, -0.128)), (vec(0.052, 0.082, -0.128), vec(0.046, 0.060, -0.138)), (vec(-0.066, 0.110, -0.100), vec(-0.082, 0.076, -0.112))]
