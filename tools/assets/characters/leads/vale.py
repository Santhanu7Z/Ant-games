"""Vale: cast amber with threads hung inside it; a long mask of a face, a robe of raw silk with a leaf-fold collar."""
import numpy as np
from sculpt import *
from body import Body, spec
from craft import *
from leads.pip import chain_weights

SILK, SILK_D, JADE = srgb("#cdbb95"), srgb("#8d7b58"), srgb("#3d6a55")
LEAF_G, THREAD, WOOD_D = srgb("#4f7a35"), srgb("#e4d8b8"), srgb("#4c3018")


class Vale(Body):
    skin = "amber"
    style = dict(low="folded", left="relaxed", idle_len=6.4, lean=1, energy=0.25, stride=0.96, tempo=0.82, sway=1.3, bob=0.3, swing=0.35, width=0.012, toe=4,
                 stand={"+hips": (0.014, 0, 0), "+hips_r": (0, -5, 0), "+chest": (2, 7, 3), "+head": (3, -4, -3),
                        "arm_r": (0.10, -0.24, -0.62), "arm_r_f": (-0.55, 0.50, -0.65), "arm_r_n": (-0.5, 0.35, 0.8), "arm_r_p": (1, -0.7, 0.2), "grip_r": 0.22,
                        "arm_l": (0.10, -0.32, -0.60), "arm_l_f": (-0.60, 0.30, -0.70), "arm_l_n": (-0.4, 0.6, 0.7), "arm_l_p": (1, -0.7, 0.2), "grip_l": 0.28,
                        "foot_l": (0.030, 0, -0.050), "foot_r": (0.030, 0, 0.045), "foot_r_a": (0, -16)})

    def __init__(self):
        super().__init__(spec(scale=1.625, detail=0.70, torso_tris=9000, head_tris=12000, head_pad=0.08, nose=False,
            head_y=1.425, head_r=(0.124, 0.175, 0.150), muzzle=(0.0, -0.110, -0.036, 0.070, 0.105, 0.106),
            thorax_y=1.060, thorax_r=(0.096, 0.150, 0.080), waist=0.026, shoulder=(0.098, 1.130, 0.004), shoulder2=(0.080, 1.020, -0.004),
            gaster_c=(0.0, 0.830, 0.110), gaster_r=(0.094, 0.098, 0.230), gaster_tilt=-0.30,
            hip=(0.056, 0.850, -0.006), leg=(0.402, 0.386), arm=(0.224, 0.220), arm2=(0.180, 0.176), hand=0.96, foot=0.92, toe=(0.030, 0.124),
            worn="#c98a34", setae=False,
            plates=dict(arm1=((0, 0.0150), (0.12, 0.0175), (0.40, 0.0190), (0.72, 0.0135), (0.90, 0.0175), (1, 0.0150)),
                        arm2=((0, 0.0140), (0.08, 0.0165), (0.28, 0.0180), (0.62, 0.0135), (1, 0.0125)),
                        leg1=((0, 0.0195), (0.10, 0.0255), (0.34, 0.0300), (0.68, 0.0195), (0.84, 0.0155), (0.92, 0.0225), (1, 0.0185)),
                        leg2=((0, 0.0165), (0.07, 0.0205), (0.22, 0.0230), (0.52, 0.0165), (0.82, 0.0135), (1, 0.0140))),
            eye=dict(x=0.061, y=0.030, r=0.120, a=0.062, up=0.036, dn=0.031, slant=0.46, iris="#3a2412", white="#d9b878", lid=0.10, scowl=0.02, iris_size=0.050, socket="#7a430f", rim_shade=0.50),
            brow=dict(r=0.0058, len=0.044, y=0.070, drop=0.012, tilt=-0.020, col="#6b3a0c"),
            mouth=dict(y=-0.124, w=0.030, curve=0.004, smirk=0.003, lip=0.0042, lip_col="#8f4d14"),
            antenna=(0.180, 0.230, 0.200), ant_dir=((0.22, 1, 0.20), (0.50, 0.95, 0.60), (0.60, 0.10, 0.90)), ant_r=0.82,
            shell="#7c420c", face="#8f5012", dark="#4a2608", accent="#3d6a55"))
        self._seed()
        self._robe()
        self._collar()
        self._shuttle()

    # -- sculpt ----------------------------------------------------------
    def chest_sdf(self, grow=0.0):
        ny, head = self.neck_y, self.pos("head")

        def f(p):
            q = p.copy()
            q[:, 0] = np.abs(q[:, 0])
            d = ellipsoid(q, vec(0, 1.105, 0.002), vec(0.098, 0.080, 0.074) + grow)
            d = union(d, ellipsoid(q, vec(0.084, 1.132, 0.004), vec(0.032, 0.030, 0.036) + grow), 0.022)
            d = union(d, ellipsoid(q, vec(0, 0.980, 0.004), vec(0.052, 0.120, 0.050) + grow), 0.036)
            return union(d, capsule(p, vec(0, ny - 0.05, 0), head + [0, 0.02, 0], 0.030 + grow, 0.028 + grow), 0.028)
        return f

    def torso_sdf(self):
        chest, gc, tilt = self.chest_sdf(), vec(*self.s["gaster_c"]), rot((1, 0, 0), self.s["gaster_tilt"])

        def f(p):
            g = (p - gc) @ tilt
            g[:, 1] -= 1.4 * np.maximum(g[:, 2], 0) ** 2
            t = np.where(g[:, 2] < 0, -g[:, 2] / 0.110, g[:, 2] / 0.300)
            rad = np.hypot(g[:, 0], g[:, 1])
            e = np.where(t < 1, (rad - 0.096 * np.clip(1 - np.clip(t, 0, 1) ** 1.9, 0, 1) ** 0.72) * 0.80, 9.0)
            e = np.minimum(e, np.linalg.norm(g - [0, 0, 0.300], axis=1))
            e = np.where(g[:, 2] < 0, ellipsoid(g, vec(0, 0, 0), vec(0.094, 0.096, 0.110)), e)
            for z in (0.010, 0.076, 0.142, 0.206):
                e = groove(e, g[:, 2] - z, 0.0055, 0.0060) - 0.0050 * np.exp(-((g[:, 2] - z - 0.016) / 0.010) ** 2)
            return union(union(chest(p), ellipsoid(p, vec(0, 0.912, 0.024), vec(0.034, 0.026, 0.038)), 0.012), e, 0.016)
        return f

    def head_sdf(self, carve=True):
        base, c = super().head_sdf(carve), self.head_c

        def f(p):
            q = p - c
            a = np.abs(q * [1, 0, 0]) + q * [0, 1, 1]
            d = base(p)
            # A mask: tall smooth brow, long flat cheeks, a narrow chin; the skull is drawn back into a teardrop.
            d = union(d, capsule(q, vec(0, 0.060, 0.010), vec(0, 0.120, 0.170), 0.120, 0.034), 0.05)
            d = union(d, ellipsoid(a, vec(0.066, -0.052, -0.080), vec(0.036, 0.026, 0.040)), 0.040)
            d = union(d, ellipsoid(a, vec(0, -0.196, -0.082), vec(0.026, 0.030, 0.030)), 0.040)
            # One clean ridge from brow to mouth; edge of the mask runs behind the cheek.
            d = union(d, capsule(q, vec(0, 0.110, -0.128), vec(0, -0.050, -0.158), 0.007, 0.010), 0.030)
            edge = q[:, 2] + 0.012 - 0.22 * q[:, 1]
            d = d - 0.0055 * smooth(0.004, -0.004, edge)
            if carve:
                # Open the eyes again: the mask was laid over the sockets.
                e = self.s["eye"]
                l = (a + c - self.eye_c) @ self.eye_rot
                v = l[:, 1] - e["slant"] * l[:, 0]
                rim = ((np.abs(l[:, 0]) / e["a"]) ** 2.3 + (np.abs(v) / np.where(v > 0, e["up"], e["dn"])) ** 2.1) ** (1 / 2.2)
                hole = (rim - 1) * e["dn"] * 0.95
                d = d - 0.005 * np.exp(-((hole - 0.012) / 0.012) ** 2) * (l[:, 2] < 0)
                d = cut(d, np.maximum(hole, l[:, 2] + e["r"] * 0.45), 0.006)
                for k in (0.050, 0.092, 0.134):
                    d = groove(d, np.where(q[:, 2] > 0.02, q[:, 2] - k - 0.30 * q[:, 1], 1), 0.0045, 0.0045)
            return d
        return f

    def paint(self, base, top=1.18, bottom=0.72):
        g, c = super().paint(base, 1.12, 0.80), self.head_c

        def f(p, n):
            col = g(p, n)
            # Poured in swirls: honey against dark syrup.
            swirl = np.sin((p[:, 1] * 9 + p[:, 0] * 4 + 1.6 * noise(p, 5, 3)) * 2.2)
            col = mix(col, srgb("#4a2206"), smooth(0.35, 0.95, swirl) * 0.50)
            col = mix(col, srgb("#b87a22"), smooth(-0.5, -0.95, swirl) * 0.45)
            # Weaver's marks: three fine pale lines drawn down from each eye.
            q = np.abs((p - c) * [1, 0, 0]) + (p - c) * [0, 1, 1]
            for u, v in MARKS:
                col = mix(col, srgb("#dcc48a"), np.exp(-(capsule(q, u, v, 0.0) / 0.0036) ** 2) * 0.9)
            return col
        return f

    def _seed(self):
        """A dandelion seed caught in her throat when she was cast, seen through the amber as a dark star."""
        o = vec(0, 1.075, -0.079)
        self.body.append(sweep([o + [0, -0.022, 0.004], o, o + [0, 0.022, 0.004]], [0.0016, 0.0052, 0.0018], WOOD_D, GLOSS, "chest", sides=7))

    # -- silk ------------------------------------------------------------
    def around(self, phi, y, off):
        f = self.chest_sdf()
        d = np.stack([np.sin(phi), np.zeros(len(phi)), -np.cos(phi)], 1)
        q = d * 0.26 + np.stack([np.zeros(len(phi)), y, np.zeros(len(phi))], 1)
        for _ in range(60):
            q = q - d * np.clip(f(q) - off, -0.02, 0.02)[:, None] * 0.8
        return q, d

    def _robe(self):
        chest, wy = self.chest_sdf(), self.waist_y

        def bodice(p):
            # Wound from right shoulder to left hip, bare at her left shoulder; folds follow the winding.
            line = p[:, 1] - 1.0 - 0.62 * p[:, 0]
            fold = np.sin(line * 2 * np.pi / 0.034 + 1.2 * noise(p, 9, 4))
            d = chest(p) - 0.0125 - 0.0032 * fold
            top = p[:, 1] - 1.118 - 0.55 * p[:, 0]
            return np.maximum.reduce([d, top, 0.905 - p[:, 1], -(chest(p) - 0.002)]) * 0.9

        def dye(p, n):
            line = p[:, 1] - 1.0 - 0.62 * p[:, 0]
            k = 0.5 + 0.5 * np.sin(line * 2 * np.pi / 0.034 + 1.2 * noise(p, 9, 4))
            return mix(np.tile(SILK, (len(p), 1)), SILK_D, (1 - k) * 0.6)

        def weights(v):
            up = smooth(wy - 0.03, wy + 0.03, v[:, 1])
            return [("hips", 1 - up), ("chest", up)]
        part = sculpt(bodice, vec(-0.17, 0.89, -0.13), vec(0.17, 1.24, 0.13), 0.0044, 8000, dye, CLOTH, weights, ao=0.02)
        part.suv = np.stack([np.arctan2(part.rest[:, 0], -part.rest[:, 2]) * 0.08, part.rest[:, 1]], 1)
        self.body.append(part)
        phi = np.linspace(0, 2 * np.pi, 46)
        q, _ = self.around(phi, np.full(46, 0.930) + 0.010 * np.sin(phi), 0.020)
        self.body.append(sweep(q, [0.0150] * 46, JADE, CLOTH, "chest", sides=9, caps=False, up=(0, 1, 0), squash=(0.55, 1.4)))
        self.cape = []
        # Three long panels of different length fall from the sash: a full one on her right, a slip on her left, a train behind.
        for k, (a0, wide, ln, flare, seed) in enumerate(((1.20, 1.60, 0.640, 0.095, 1), (-0.72, 0.70, 0.420, 0.060, 2), (np.pi, 2.50, 0.820, 0.170, 3))):
            rear = k == 2

            def place(s, v, a0=a0, wide=wide, ln=ln, flare=flare, seed=seed, rear=rear):
                az = a0 + s * wide * 0.5 * (1 + 0.12 * v)
                r = 0.086 + 0.040 * smooth(0, 0.2, v) + flare * v ** 1.1
                if rear:
                    r = r + 0.235 * smooth(0.0, 0.30, v) * np.exp(-(s * 1.15) ** 2)      # over the abdomen
                pleat = 0.013 * np.sin(s * 9 + seed + 1.5 * v) * smooth(0.04, 0.5, v)
                y = 0.925 - ln * v + 0.060 * s * v * (1 if k < 2 else 0.4) + (0.050 * np.sin(np.pi * np.clip(v / 0.40, 0, 1)) * np.exp(-(s * 1.6) ** 2) if rear else 0)
                rr = r + pleat
                return np.stack([rr * np.sin(az), y, 0.006 - rr * np.cos(az)], 1)
            tops = (0.20, 0.45, 0.72)
            mid = place(np.zeros(4), np.array(tops + (1.0,)))
            names = ["robe%d_%d" % (k + 1, i + 1) for i in range(3)]
            for i in range(3):
                self.bone(names[i], names[i - 1] if i else "hips", mid[i])
            self.spring(names, mid[-1], stiff=6.0, drag=3.4, weight=6.0, flutter=1.8)
            ch = chain_weights(["hips"] + names, (0.0,) + tops)

            def panel(u, v, place=place):
                return place(u * 2 - 1, v)

            def silk(uv, seed=seed):
                s, v = uv[:, 0] * 2 - 1, uv[:, 1]
                c = mix(np.tile(SILK, (len(uv), 1)), SILK_D, smooth(0.2, -0.8, np.sin(s * 9 + seed + 1.5 * v)) * 0.55)
                # Dipped hem: jade climbing the cloth, and a woven border of small leaves.
                c = mix(c, JADE, smooth(0.60, 0.95, v + 0.05 * np.sin(s * 13 + seed)) * 0.85)
                leaf = (np.abs(((s * 6) % 1) - 0.5) < 0.30 * np.sin(np.pi * np.clip((v - 0.885) / 0.055, 0, 1)))
                return mix(c, THREAD, leaf * 0.85)
            self.cape.append(sheet(panel, 40, 34, 0.0045, silk, CLOTH, lambda uv, p, ch=ch: ch(uv[:, 1])))
            # Loose warp threads trail from the hem.
            rng = np.random.default_rng(seed)
            for u in np.linspace(-0.92, 0.92, 11):
                o = place(np.array([u, u]), np.array([0.96, 1.0]))
                t = np.linspace(0, 1, 6)
                tail = o[1] + np.outer(t * rng.uniform(0.04, 0.10), (o[1] - o[0]) / np.linalg.norm(o[1] - o[0])) + np.outer(0.008 * np.sin(t * 4 + u * 9), (1, 0, 0.4))
                self.cape.append(sweep(list(tail), list(0.0026 * (1 - 0.5 * t)), THREAD, CLOTH, names[-1], sides=4, caps=False))

    def _collar(self):
        """Two living leaves folded and stitched, as her people build: high on her right, low on her left."""
        for az0, az1, h, hue in ((0.35, 3.05, 0.150, LEAF_G), (-0.30, -2.70, 0.085, LEAF_G * 0.85)):
            def fold(u, v, az0=az0, az1=az1, h=h):
                a = az0 + (az1 - az0) * u
                q, d = self.around(a, np.full(len(u), 1.172), 0.012)
                tall = h * np.sin(np.pi * np.clip(u * 0.92 + 0.04, 0, 1)) ** 0.55
                return q + d * (0.018 + 0.080 * v ** 1.2 + 0.030 * np.sin(np.pi * v) * (v > 0.6))[:, None] + np.outer(tall * v - 0.020, (0, 1, 0)) - np.outer(0.022 * v ** 4, (0, 1, 0))

            def dye(uv, hue=hue):
                s = uv[:, 1]
                vein = np.clip(np.cos((uv[:, 0] * 11 - s * 1.4) * 2 * np.pi), 0, 1) ** 10
                c = np.tile(hue, (len(uv), 1)) * (0.8 + 0.4 * s)[:, None]
                c = mix(c, hue * 1.8 + 0.02, vein * 0.5)
                return mix(c, srgb("#8a6a2a"), smooth(0.93, 1.0, s) * 0.8)
            self.body.append(sheet(fold, 40, 12, 0.0055, dye, LEAF, "chest"))
        # Silk stitches hold the two leaves in front and behind.
        for a in (3.35,):
            for i in range(4):
                q, d = self.around(np.array([a - 0.16, a + 0.16]), np.array([1.158 + 0.010 * i, 1.166 + 0.010 * i]), 0.024 + 0.010 * i * 0.5)
                self.body.append(sweep(list(q), [0.0036, 0.0036], THREAD, CLOTH, "chest", sides=5))

    def _shuttle(self):
        """Tools of a weaver at the sash: a thorn needle, a bobbin of silk, a knotted map-string with a bead for each colony."""
        q, d = self.around(np.array([-1.05, -1.45, 0.62]), np.array([0.925, 0.925, 0.925]), 0.036)
        o = q[0]
        self.body.append(sweep([o + [0, 0.030, 0], o, o - [0, 0.080, 0], o - [0, 0.150, 0]], [0.0040, 0.0062, 0.0048, 0.0008], WOOD_D, GLOSS, "hips", sides=8))
        o = q[1] - [0, 0.050, 0]
        self.body.append(sweep([o + [0, 0.040, 0], o + [0, 0.030, 0], o - [0, 0.030, 0], o - [0, 0.040, 0]], [0.0165, 0.0170, 0.0170, 0.0165], srgb("#9a6a3a"), WOOD, "hips", sides=12))
        t = np.linspace(0, 1, 120)
        self.body.append(sweep(o + np.stack([np.cos(t * 2 * np.pi * 9) * 0.0215, 0.026 - 0.052 * t, np.sin(t * 2 * np.pi * 9) * 0.0215], 1), [0.0032] * 120, THREAD, CLOTH, "hips", sides=5))
        o = q[2]
        t = np.linspace(0, 1, 20)
        line = o + np.stack([0.012 * np.sin(t * 5), -0.170 * t, -0.010 * np.sin(t * 3)], 1)
        self.body.append(sweep(line, [0.0030] * 20, THREAD, CLOTH, "hips", sides=5))
        for i, col in enumerate(("#5c7d28", "#a33a1c", "#c99a5a", "#d8c48c", "#3fae86")):
            self.body.append(blob(line[4 + i * 3], vec(0.0095, 0.0080, 0.0095), srgb(col), GLOSS, "hips", 10, 7))


MARKS = [(vec(0.050, -0.022, -0.146), vec(0.040, -0.086, -0.130)), (vec(0.066, -0.020, -0.138), vec(0.057, -0.070, -0.122)), (vec(0.082, -0.014, -0.124), vec(0.074, -0.052, -0.110))]
