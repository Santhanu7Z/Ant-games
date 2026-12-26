"""Ember: beaten copper and scorched iron plates over a body of glowing coal."""
import numpy as np
from sculpt import *
from body import Body, spec
from craft import *
from leads.pip import chain_weights

COAL, IRON, SOOT = srgb("#ff4208"), srgb("#3a3230"), srgb("#1c1412")
ENAMEL, STEEL, RAG = srgb("#8e1410"), srgb("#8a8078"), srgb("#4a1712")
GAP = 0.0062


class Ember(Body):
    skin = "copper"
    style = dict(hold="staff", left="fist", low="behind", idle_len=5.2, lean=3, energy=0.35, stride=1.02, sway=0.3, bob=0.55, swing=0.6, width=0.020, toe=10, chin=-3,
                 stand={"+hips": (0, -0.006, 0.0), "+chest": (3, 0, 0), "+head": (-3, 0, 0), "foot_l": (0.055, 0, -0.030), "foot_r": (0.055, 0, 0.030), "foot_r_a": (0, -22)})

    def __init__(self):
        super().__init__(spec(scale=1.80, detail=0.70, head_pad=0.13, nose=False,
            head_y=1.345, head_r=(0.150, 0.132, 0.180), muzzle=(0.0, -0.066, -0.060, 0.104, 0.074, 0.128),
            thorax_y=1.000, thorax_r=(0.150, 0.160, 0.105), waist=0.030, shoulder=(0.142, 1.080, 0.004), shoulder2=(0.104, 0.950, -0.004),
            gaster_c=(0.0, 0.790, 0.120), gaster_r=(0.112, 0.118, 0.260), gaster_tilt=-0.42,
            hip=(0.074, 0.780, -0.010), leg=(0.362, 0.348), arm=(0.205, 0.200), arm2=(0.165, 0.160), hand=1.0, foot=0.98,
            # Lean iron over coal: hard swells, pinched hinges, a flared lip where one plate laps the next.
            worn="#b0673c",
            plates=dict(arm1=((0, 0.0180), (0.12, 0.0245), (0.38, 0.0285), (0.68, 0.0185), (0.84, 0.0150), (0.92, 0.0245), (1, 0.0170)),
                        arm2=((0, 0.0150), (0.08, 0.0215), (0.26, 0.0265), (0.58, 0.0195), (0.90, 0.0165), (1, 0.0150)),
                        leg1=((0, 0.0235), (0.10, 0.0350), (0.34, 0.0450), (0.68, 0.0275), (0.84, 0.0190), (0.92, 0.0320), (1, 0.0200)),
                        leg2=((0, 0.0190), (0.07, 0.0275), (0.22, 0.0320), (0.52, 0.0225), (0.82, 0.0170), (1, 0.0160))),
            limbs=dict(arm1=(0.0230, 0.0270, 0.0235, 0.0185, 0.0190), arm2=(0.0190, 0.0275, 0.0260, 0.0180, 0.0165),
                       leg1=(0.0270, 0.0370, 0.0340, 0.0230, 0.0220), leg2=(0.0210, 0.0320, 0.0270, 0.0175, 0.0165)),
            eye=dict(x=0.078, y=0.008, r=0.112, a=0.060, up=0.034, dn=0.027, slant=0.40, iris="#ff7a10", white="#f2d6a8", lid=0.16, scowl=0.20),
            brow=dict(r=0.0105, len=0.056, y=0.074, drop=0.006, tilt=-0.016, col="#1c1412"),
            mouth=dict(y=-0.084, w=0.052, curve=-0.012, lip=0.0042),
            mandible=0.150, mandible_open=0.55, mandible_col="#2a211f",
            antenna=(0.120, 0.170, 0.150), ant_dir=((0.42, 1, 0.45), (0.70, 0.55, 1.0), (0.80, -0.25, 0.75)), ant_r=0.90,
            shell="#8c3a1e", face="#9a4322", dark="#1c1412", accent="#ff4208"))
        # The eye the fire took: pale, unlit.
        self.eyes[1].c[:, :3] = srgb("#b9b4a6")
        self._coal()
        self._crown()
        self._armour()
        self._mantle()
        self._sting()
        self._match()

    # -- sculpt ----------------------------------------------------------
    def core_sdf(self):
        s = self.s
        gc, tilt = vec(*s["gaster_c"]), rot((1, 0, 0), s["gaster_tilt"])
        ny, head = self.neck_y, self.pos("head")

        def f(p):
            q = p.copy()
            q[:, 0] = np.abs(q[:, 0])
            # A wedge: great shoulders over a waist like a wasp.
            d = ellipsoid(q, vec(0, 1.055, 0.004), vec(0.146, 0.088, 0.092))
            # One angular breastplate with a ridge down the middle, like the bow of a ship.
            keel = np.maximum(-p[:, 2] - 0.098 + 0.42 * q[:, 0] + 0.55 * np.maximum(p[:, 1] - 1.060, 0) + 0.45 * np.maximum(1.020 - p[:, 1], 0), np.maximum(q[:, 0] - 0.128, np.abs(p[:, 1] - 1.045) - 0.085))
            d = union(d, np.maximum(keel, p[:, 2] - 0.0) * 0.8, 0.012)
            d = union(d, ellipsoid(q, vec(0, 0.920, 0.006), vec(0.070, 0.115, 0.058)), 0.034)
            d = union(d, capsule(p, vec(0, ny - 0.05, 0), head + [0, 0.02, 0], 0.042, 0.036), 0.03)
            g = self.curl(p, gc, tilt)
            front, back = 0.130, 0.330
            t = np.where(g[:, 2] < 0, -g[:, 2] / front, g[:, 2] / back)
            prof = np.clip(1 - np.clip(t, 0, 1) ** 1.8, 0, 1) ** 0.70
            e = np.where(t < 1, (np.hypot(g[:, 0], g[:, 1]) - 0.118 * prof) * 0.82, 9.0)
            e = np.minimum(e, np.linalg.norm(g - [0, 0, back], axis=1))
            e = np.where(g[:, 2] < 0, ellipsoid(g, vec(0, 0, 0), vec(0.112, 0.118, front)), e)
            d = union(d, ellipsoid(p, vec(0, 0.852, 0.030), vec(0.044, 0.028, 0.048)), 0.012)
            return union(d, e, 0.016)
        return f

    @staticmethod
    def curl(p, gc, tilt):
        g = (p - gc) @ tilt
        g[:, 1] -= 1.5 * np.maximum(g[:, 2], 0) ** 2
        return g

    @staticmethod
    def split(d, line, gap=GAP, depth=0.017):
        """Open a gap between plates, deep enough to show the fire."""
        return np.maximum(d, np.minimum(gap - np.abs(line), d + depth))

    def torso_sdf(self):
        core = self.core_sdf()
        gc, tilt = vec(*self.s["gaster_c"]), rot((1, 0, 0), self.s["gaster_tilt"])

        def f(p):
            ax = np.abs(p[:, 0])
            d = core(p)
            front = p[:, 2] < 0.0
            up = p[:, 1] > 0.86
            d = self.split(d, np.where(front & up, p[:, 1] - 0.985 - 0.35 * ax, 1))
            d = self.split(d, np.where(front & (p[:, 1] > 1.0), p[:, 1] - 1.062 - 0.55 * ax, 1), 0.0040)
            for y in (0.945, 0.908):
                d = self.split(d, np.where(up, p[:, 1] - y - 0.30 * ax * (1 if y > 0.92 else 0.6), 1), 0.0048)
            d = self.split(d, np.where(~front & up, p[:, 1] - 1.030 + 0.50 * ax, 1))
            g = self.curl(p, gc, tilt)
            low = p[:, 1] < 0.99
            for z in (0.022, 0.098, 0.170, 0.232):
                rag = 0.006 * np.sin(np.arctan2(g[:, 0], g[:, 1]) * 5 + z * 40)
                d = self.split(d, np.where(low & (np.hypot(g[:, 0], g[:, 1]) < 0.16) & (g[:, 2] > -0.02), g[:, 2] - z + rag, 1), 0.0068)
                d = d - np.where(low, 0.0050 * np.exp(-((g[:, 2] - z + 0.016) / 0.010) ** 2), 0)
            return d + 0.0014 * noise(p, 26, 3)
        return f

    def head_core(self, carve):
        base = super().head_sdf(carve)
        c = self.head_c

        def f(p):
            q = p - c
            a = q.copy()
            a[:, 0] = np.abs(a[:, 0])
            d = base(p)
            # A helm of a head: swept wedge, hard cheek flanges, a keel along the crown.
            d = union(d, ellipsoid(a, vec(0, 0.028, 0.110), vec(0.112, 0.098, 0.170)), 0.05)
            d = union(d, capsule(a, vec(0.026, 0.052, -0.170), vec(0.140, 0.092, -0.070), 0.013, 0.008), 0.014)
            d = union(d, capsule(a, vec(0.128, -0.018, -0.080), vec(0.096, -0.104, -0.128), 0.020, 0.012), 0.020)
            keel = capsule(q, vec(0, 0.110, -0.090), vec(0, 0.112, 0.120), 0.010, 0.014)
            return union(d, keel, 0.022)
        return f

    def head_sdf(self, carve=True):
        core = self.head_core(carve)
        c = self.head_c

        def f(p):
            q = p - c
            ax = np.abs(q[:, 0])
            d = core(p)
            if carve:
                d = self.split(d, np.where(q[:, 1] > 0.02, ax - 0.052 - 0.10 * (q[:, 2] + 0.15), 1), 0.0040)
                d = self.split(d, np.maximum(np.abs(q[:, 1] + 0.052 - 0.30 * (ax - 0.10)), 0.085 - ax), 0.0045)
                d = self.split(d, np.maximum(np.abs(q[:, 2] - 0.062 + 0.25 * q[:, 1]), 0.06 - ax), 0.0050)
            # Behind, the helm is lapped plates under a hard keel.
            behind = smooth(0.055, 0.085, q[:, 2])
            lap = (0.115 - q[:, 1] - 0.55 * ax) / 0.058
            step = lap - np.floor(lap)
            d = d - behind * 0.0100 * np.where(step < 0.14, step / 0.14, 1 - 0.9 * (step - 0.14) / 0.86) * smooth(-0.1, 0.2, lap) * smooth(4.6, 4.2, lap)
            d = d - behind * 0.0170 * np.exp(-(ax / 0.016) ** 2) * smooth(-0.13, -0.03, q[:, 1])
            # Melted ruin over his left eye.
            for u, v, w in SCARS:
                d = d + w * np.exp(-(capsule(q, u, v, 0.0) / 0.0060) ** 2)
            burn = np.exp(-(np.linalg.norm((q - BURN) / [0.060, 0.075, 0.07], axis=1)) ** 2)
            return d + 0.0050 * noise(p, 46, 9) * burn
        return f

    def paint(self, base, top=1.18, bottom=0.72):
        g = super().paint(base, 1.12, 0.62)
        c = self.head_c

        def f(p, n):
            col = g(p, n)
            # Fire-blackened from below, bright where hands and weapons rub.
            char = smooth(-0.35, 0.45, noise(p, 7, 5) - 0.5 * n[:, 1])
            col = mix(col, IRON, char * 0.92)
            burn = np.exp(-(np.linalg.norm((p - c - BURN) / [0.060, 0.080, 0.08], axis=1)) ** 2)
            return mix(col, srgb("#5b2a22"), burn * 0.85)
        return f

    # -- fire ------------------------------------------------------------
    def _coal(self):
        """The body under the plates."""
        core, wy, ny = self.core_sdf(), self.waist_y, self.neck_y

        def weights(v):
            up, nk = smooth(wy - 0.035, wy + 0.02, v[:, 1]), smooth(ny - 0.02, ny + 0.03, v[:, 1])
            return [("hips", 1 - up), ("chest", up * (1 - nk)), ("neck", up * nk)]

        def heat(p, n):
            k = 0.62 + 0.45 * noise(p, 18, 4)
            return COAL * [1, 1, 1] * k[:, None]
        self.body.append(sculpt(lambda p: core(p) + 0.0085, vec(-0.18, 0.60, -0.14), vec(0.18, 1.26, 0.52), 0.0100, 3000, heat, RESIN, weights, ao=0))
        h, c = self.head_core(True), self.head_c
        self.body.append(sculpt(lambda p: h(p) + 0.0085, c - 0.25, c + [0.25, 0.25, 0.32], 0.0100, 2400, heat, RESIN, "head", ao=0))
        # Joints burn openly.
        for b, r in (("arm1_r", 0.0265), ("arm2_r", 0.0205), ("low2_r", 0.0175), ("leg2_r", 0.0230), ("hand_r", 0.0165), ("foot_r", 0.0185)):
            self.both(blob(self.pos(b), vec(r, r, r), COAL * 0.8, RESIN, b, 12, 8))

    def _crown(self):
        """Swept thorns, longest at the back, driven through the helm."""
        head, c = self.head_core(False), self.head_c
        for x, z, ln, back in ((0.0, 0.030, 0.300, 0.85), (0.040, -0.055, 0.190, 0.75), (0.066, 0.045, 0.285, 0.95), (0.098, -0.030, 0.185, 0.90), (0.108, 0.080, 0.235, 1.25)):
            o = c + vec(x, 0.30, z)
            for _ in range(60):
                o[1] -= np.clip(head(o[None])[0], -0.02, 0.03) * 0.8
            d = vec(x * 4.2, 1.0, back)
            d /= np.linalg.norm(d)
            pts = [o - d * 0.03 + vec(0, 0, 0)] + [o + d * ln * t + vec(0, 0.09 * ln * 4 * t * t * 0.5, 0) - vec(x * 0.9, 0, 0) * t * t for t in (0.08, 0.35, 0.7, 1.0)]
            part = sweep(pts, [0.0200, 0.0185, 0.0135, 0.0070, 0.0012], IRON * 0.8, GLOSS, "head", sides=9)
            t = np.clip((part.v - o) @ d / ln, 0, 1)
            part.c[:, :3] = mix(np.tile(srgb("#7d2310"), (len(t), 1)), SOOT, smooth(0.05, 0.7, t))
            self.body += [part, part.mirrored(lambda b: b)] if x else [part]
            self.body.append(sweep([o - d * 0.006, o + d * 0.012], [0.0245, 0.0215], STEEL * 0.6, METAL, "head", sides=10))
            if x:
                m = vec(-1, 1, 1)
                self.body.append(sweep([(o - d * 0.006) * m, (o + d * 0.012) * m], [0.0245, 0.0215], STEEL * 0.6, METAL, "head", sides=10))

    # -- armour ----------------------------------------------------------
    def cap_plate(self, centre, normal, up, size, bend, bone, seed, tris=1100):
        """A piece torn from a crown bottle cap: enamel outside, crimped skirt, chipped to steel."""
        fr = frame(up, normal)
        o = np.asarray(centre, float)
        w, h = size

        def f(p):
            q = (p - o) @ fr
            bulge = bend * (q[:, 0] ** 2 + 0.6 * q[:, 1] ** 2)
            skirt = smooth(-0.30 * h, -h, q[:, 1])
            crimp = 0.011 * np.sin(q[:, 0] * 2 * np.pi / 0.105 + seed) * skirt
            d = np.abs(q[:, 2] + bulge - crimp) - 0.0042
            edge = ((np.abs(q[:, 0]) / w) ** 3.2 + (np.abs(q[:, 1]) / h) ** 3.2) ** (1 / 3.2)
            tear = 0.05 * noise(p, 22, seed)
            return np.maximum(d * 0.85, (edge - 1 + tear) * min(w, h) * 0.8) - 0.0015

        def colour(p, n):
            q = (p - o) @ fr
            edge = np.maximum(np.abs(q[:, 0]) / w, np.abs(q[:, 1]) / h)
            chip = smooth(0.15, 0.32, noise(p, 24, seed + 3) * 0.6 + smooth(0.70, 1.0, edge) * 0.75 - 0.15)
            inside = smooth(0.1, -0.2, n @ fr[:, 2])
            band = np.abs(q[:, 1] - 0.10 * h) < 0.055 * h
            col = mix(np.tile(ENAMEL, (len(p), 1)), srgb("#c9b48a"), band * 0.8)
            col = mix(col, STEEL * 0.75, np.maximum(chip, inside))
            return mix(col, SOOT, smooth(0.2, 0.7, noise(p, 9, seed)) * 0.5)
        r = max(w, h) * 1.35
        return sculpt(f, o - r, o + r, 0.0055, tris, colour, METAL, bone, ao=0.02)

    def _armour(self):
        sh = self.pos("arm1_r")
        for i, (dy, k) in enumerate(((0.030, 1.0), (-0.032, 0.84), (-0.088, 0.68))):
            n = vec(0.86, 0.50 - 0.22 * i, 0.0)
            part = self.cap_plate(sh + vec(0.034 - 0.004 * i, dy, 0.0), n, vec(-0.50 + 0.22 * i, 0.86, 0), (0.098 * k, 0.066 * k), 5.5, "chest" if i == 0 else "arm1_r", i + 2)
            self.both(part)
            if i == 0:
                # A thorn bolted through the top plate.
                a = sh + vec(0.045, 0.066, 0.0)
                self.both(sweep([a, a + [0.030, 0.045, 0.012], a + [0.044, 0.115, 0.036]], [0.0165, 0.0115, 0.0012], SOOT * 1.4, GLOSS, "chest", sides=8))
        # Greaves and vambraces, tied on with wire.
        for bone, end, r, w in (("arm2_r", "hand_r", 0.0285, 0.040), ("leg2_r", "foot_r", 0.0300, 0.044)):
            a, b = self.pos(bone), self.pos(end)
            sz = -1 if bone[0] == "l" else 0
            nrm = vec(0, 0, -1) if sz else vec(1, 0, 0)
            self.both(self.cap_plate(a + (b - a) * 0.46 + nrm * r, nrm, vec(0, 1, 0), (w, np.linalg.norm(b - a) * 0.30), 13.0, bone, 7, 900))
            for t in (0.28, 0.68):
                for part in wrap(a + (b - a) * (t - 0.01), a + (b - a) * (t + 0.02), 0.0290, 0.0290, 2, 0.0036, STEEL * 0.6, bone, seed=4, spill=False):
                    self.both(part)
        # Belt of struck match heads on wire.
        phi = np.linspace(0, 2 * np.pi, 40)
        p = np.stack([0.098 * np.sin(phi), 0.868 - 0.022 * np.cos(phi), 0.012 - 0.084 * np.cos(phi)], 1)
        self.body.append(sweep(p, [0.0070] * 40, STEEL * 0.5, METAL, "hips", sides=7, caps=False))
        rng = np.random.default_rng(3)
        for a in np.linspace(-1.1, 1.1, 6):
            o = vec(0.104 * np.sin(a), 0.845 - 0.022 * np.cos(a), 0.012 - 0.096 * np.cos(a))

            def char(q, o=o):
                return ellipsoid(q, o, vec(0.021, 0.030, 0.021)) + 0.0045 * noise(q, 70, 2) + 0.003 * noise(q, 30, 5)
            self.body.append(sculpt(char, o - 0.04, o + 0.04, 0.0055, 260, SOOT * 1.6, HUSK, "hips", ao=0.01))
            self.body.append(sweep([o - [0, 0.024, 0], o - [0.002, 0.055 + rng.uniform(0, 0.02), 0]], [0.0125, 0.0105], srgb("#6d4a2a") * 0.7, WOOD, "hips", sides=6))

    def _mantle(self):
        """Scorched rags in two long tails either side of the sting, hung with what he has taken."""
        for sx in (1, -1):
            def place(s, v, sx=sx):
                r = 0.135 + 0.10 * smooth(0, 0.3, v) + 0.13 * v
                az = 0.98 - 0.28 * v
                w = 0.150 * (0.75 + 0.25 * smooth(0, 0.3, v)) * (1 - 0.35 * v ** 3)
                ang = az + s * w / np.maximum(r, 0.1)
                y = 1.105 - 0.045 * v ** 0.6 - 0.760 * v ** 1.15 + 0.030 * s * v
                rr = r + 0.014 * np.sin(s * 7 + v * 5 + sx) * smooth(0.05, 0.4, v)
                return np.stack([sx * rr * np.sin(ang), y, rr * np.cos(ang) * 0.95], 1)
            tops = (0.15, 0.36, 0.58, 0.80)
            mid = place(np.zeros(5), np.array(tops + (1.0,)))
            names = ["mantle%d_%d" % (1 if sx > 0 else 2, i + 1) for i in range(4)]
            for i in range(4):
                self.bone(names[i], names[i - 1] if i else "chest", mid[i])
            self.spring(names, mid[-1], stiff=4.0, drag=3.2, weight=9.0, flutter=1.2)
            ch = chain_weights(["chest"] + names, (0.0,) + tops)

            def cloth(u, v, sx=sx):
                # Torn hem: each strip burns away at a different length.
                s = u * 2 - 1
                cut = 1 - 0.20 * np.abs(np.sin(u * 9.0 + sx)) - 0.10 * np.abs(np.sin(u * 23.0))
                return place(s, v * cut)

            def dye(uv):
                k = smooth(0.55, 1.0, uv[:, 1])
                return mix(np.tile(RAG, (len(uv), 1)), SOOT, k * 0.9)
            self.body.append(sheet(cloth, 26, 26, 0.009, dye, CLOTH, lambda uv, p, ch=ch: ch(uv[:, 1])))
        # Trophies along the collar: a leafcutter's leaf, a carpenter's chip, weaver silk, a sliver of tin.
        phi = np.linspace(0.55, 2 * np.pi - 0.55, 40)
        p = np.stack([0.150 * np.sin(phi), 1.112 + 0.020 * np.cos(phi), 0.004 - 0.112 * np.cos(phi)], 1)
        self.body.append(rope(p, 0.0120, srgb("#5a4030"), "chest", seed=2))
        for i, (a, kind, col) in enumerate(((2.05, "leaf", "#5d7a2c"), (2.50, "chip", "#c79a62"), (2.95, "silk", "#d9c9a0"), (3.35, "tin", "#3fae86"), (3.80, "leaf", "#8a6a2a"), (4.20, "chip", "#b98a55"))):
            o = vec(0.156 * np.sin(a), 1.100 + 0.020 * np.cos(a), 0.004 - 0.120 * np.cos(a))
            out = vec(np.sin(a), 0, -np.cos(a))
            side = vec(np.cos(a), 0, np.sin(a))
            ln = (0.150, 0.110, 0.190, 0.100, 0.130, 0.120)[i]
            wd = (0.034, 0.022, 0.016, 0.026, 0.030, 0.020)[i]

            def tag(u, v, o=o, out=out, side=side, ln=ln, wd=wd, kind=kind):
                w = wd * (np.sin(np.pi * np.clip(v * 0.92 + 0.06, 0, 1)) ** 0.7 if kind == "leaf" else 1.0)
                return o + np.outer((u * 2 - 1) * w, side) + np.outer(-ln * v, (0, 1, 0)) + np.outer(0.016 + 0.05 * v + 0.004 * np.sin(v * 9 + i), out)
            self.body.append(sheet(tag, 5, 8, 0.012 if kind == "chip" else 0.005, srgb(col), dict(leaf=LEAF, chip=WOOD, silk=CLOTH, tin=METAL)[kind], "chest"))

    def _sting(self):
        gc, tilt = vec(*self.s["gaster_c"]), rot((1, 0, 0), self.s["gaster_tilt"])
        at = lambda z, y=0.0: gc + tilt @ vec(0, y + 1.5 * z * z, z)
        pts = [at(0.300), at(0.345), at(0.400, 0.010), at(0.455, 0.035), at(0.490, 0.075)]
        part = sweep(pts, [0.0290, 0.0220, 0.0140, 0.0080, 0.0010], SOOT * 1.5, GLOSS, "hips", sides=10)
        self.body.append(part)
        for z in (0.375, 0.425):
            for sx in (1, -1):
                a = at(z, 0.012)
                self.body.append(sweep([a, a + tilt @ vec(0.022 * sx, 0.004, -0.010), a + tilt @ vec(0.040 * sx, 0.006, -0.040)], [0.0085, 0.0058, 0.0008], SOOT * 1.5, GLOSS, "hips", sides=6))
        self.body.append(blob(at(0.306), vec(0.031, 0.031, 0.024), COAL, RESIN, "hips", 14, 8))

    def _match(self):
        """His standard: half a kitchen match, still burning inside its head."""
        from costume import in_hand
        y0, y1, r = -1.08, 0.50, 0.056
        light, char = srgb("#b98a55"), SOOT * 1.3

        def shaft(p):
            t = np.clip((p[:, 1] - 0.05) / 0.45, 0, 1)
            rr = 0.040 * (1 - 0.22 * t)
            q = np.abs(p[:, [0, 2]]) - rr[:, None]
            d = np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - 0.010
            d = d + 0.0035 * noise(p * [1, 0.12, 1], 60, 1) + 0.006 * t * noise(p, 34, 2)
            snap = y0 + 0.05 * np.sin(p[:, 0] * 60) + 0.6 * p[:, 2] + 0.03 * noise(p * [1, 0.1, 1], 90, 3)
            return np.maximum.reduce([d, p[:, 1] - y1, snap - p[:, 1]]) * 0.85

        def tint(p, n):
            k = smooth(-0.10, 0.18, p[:, 1] + 0.05 * noise(p, 20, 1))
            return mix(np.tile(light, (len(p), 1)), char, k)
        parts = [sculpt(shaft, vec(-0.08, y0 - 0.10, -0.08), vec(0.08, y1 + 0.02, 0.08), 0.0090, 3000, tint, WOOD, "hand_r", ao=0.02)]
        o = vec(0, y1 + 0.055, 0)
        lump = lambda p: ellipsoid(p, o, vec(0.082, 0.118, 0.082)) + 0.010 * noise(p, 16, 3)

        def crust(p):
            v = noise(p, 15, 8)
            return np.maximum(lump(p) + 0.003 * noise(p, 60, 1), (0.055 - np.abs(v) + 0.03 * noise(p, 40, 2)) * 0.05)
        parts.append(sculpt(crust, o - 0.16, o + 0.16, 0.0062, 5200, SOOT * 1.5, HUSK, "hand_r", ao=0.02))
        parts.append(sculpt(lambda p: lump(p) + 0.011, o - 0.15, o + 0.15, 0.010, 900, COAL, RESIN, "hand_r", ao=0))
        parts += wrap(vec(0, -0.13, 0), vec(0, 0.13, 0), 0.0600, 0.0600, 9, 0.0100, srgb("#4a1712"), "hand_r", seed=2)
        self.light = dict(bone="hand_r", color="#ff6a20", energy=0.45, range=2.2, at=o)
        in_hand(self, parts)


BURN = vec(-0.085, 0.020, -0.130)
SCARS = [(vec(-0.045, 0.085, -0.170), vec(-0.110, -0.075, -0.130), 0.0080), (vec(-0.078, 0.088, -0.150), vec(-0.128, -0.050, -0.105), 0.0065), (vec(-0.030, -0.040, -0.190), vec(-0.110, 0.000, -0.140), 0.0050)]
