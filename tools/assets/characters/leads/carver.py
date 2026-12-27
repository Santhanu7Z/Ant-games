"""Juniper's father, a carpenter of the tree: her chestnut gone dark with age, an apron from the same teal cloth."""
import numpy as np
from sculpt import *
from body import Body, spec
from craft import *

TEAL, CREAM, HIDE, PALE = srgb("#1f6670"), srgb("#cdb992"), srgb("#5a3822"), srgb("#c79b62")


class Carver(Body):
    skin = "chestnut"
    style = dict(low="hips", left="relaxed", idle_len=4.6, lean=4, stoop=7, energy=0.5, stride=0.94, tempo=0.9, width=0.028, toe=16,
                 stand={"+hips": (0, -0.010, 0), "+chest": (-5, 0, 0), "+head": (6, 0, 2), "foot_l": (0.065, 0, -0.030), "foot_r": (0.065, 0, 0.025), "foot_r_a": (0, -18)})

    def __init__(self):
        super().__init__(spec(scale=1.41, detail=0.62, torso_tris=8000, head_tris=10000,
            head_y=1.340, head_r=(0.166, 0.150, 0.160), muzzle=(0.0, -0.080, -0.050, 0.126, 0.090, 0.130),
            thorax_y=0.985, thorax_r=(0.140, 0.155, 0.104), waist=0.036, shoulder=(0.134, 1.055, 0.004), shoulder2=(0.106, 0.940, -0.004),
            gaster_c=(0.0, 0.730, 0.110), gaster_r=(0.140, 0.140, 0.240), gaster_tilt=-0.04,
            hip=(0.078, 0.755, -0.008), leg=(0.345, 0.338), arm=(0.196, 0.190), arm2=(0.155, 0.150), hand=1.20, foot=1.04,
            worn="#a87a4c", setae=False,
            plates=dict(arm1=((0, 0.0210), (0.12, 0.0265), (0.38, 0.0305), (0.66, 0.0215), (0.80, 0.0180), (0.89, 0.0265), (1, 0.0215)),
                        arm2=((0, 0.0190), (0.08, 0.0240), (0.28, 0.0290), (0.60, 0.0215), (0.92, 0.0195), (1, 0.0175)),
                        leg1=((0, 0.0260), (0.10, 0.0360), (0.34, 0.0450), (0.66, 0.0300), (0.82, 0.0220), (0.90, 0.0335), (1, 0.0270)),
                        leg2=((0, 0.0230), (0.07, 0.0290), (0.24, 0.0345), (0.52, 0.0245), (0.80, 0.0190), (1, 0.0180))),
            eye=dict(x=0.074, y=0.004, r=0.120, a=0.058, up=0.040, dn=0.031, slant=0.02, iris="#4c8f55", lid=0.14, scowl=-0.04, socket="#43230f", rim_shade=0.60),
            brow=dict(r=0.0130, len=0.052, y=0.066, drop=0.018, tilt=0.008, col="#a59a88", bristle=True),
            mouth=dict(y=-0.094, w=0.056, curve=0.016, lip=0.0050, lip_col="#6a3c22"),
            antenna=(0.130, 0.150, 0.140), ant_dir=((0.36, 1, 0.20), (0.75, 0.85, 0.35), (1.0, -0.15, -0.05)), ant_r=1.05,
            shell="#603820", face="#74472a", dark="#24100a", accent="#137f86"))
        self._apron()
        self._bits()

    def chest_sdf(self, grow=0.0):
        ny, head = self.neck_y, self.pos("head")

        def f(p):
            q = p.copy()
            q[:, 0] = np.abs(q[:, 0])
            d = ellipsoid(q, vec(0, 1.025, 0.002), vec(0.138, 0.094, 0.096) + grow)
            d = union(d, ellipsoid(q, vec(0.116, 1.056, 0.004), vec(0.046, 0.044, 0.050) + grow), 0.026)
            d = union(d, ellipsoid(q, vec(0, 0.895, -0.004), vec(0.094, 0.112, 0.088) + grow), 0.036)
            return union(d, capsule(p, vec(0, ny - 0.05, 0), head + [0, 0.02, 0], 0.048 + grow, 0.044 + grow), 0.028)
        return f

    def torso_sdf(self):
        chest, gc, tilt = self.chest_sdf(), vec(*self.s["gaster_c"]), rot((1, 0, 0), self.s["gaster_tilt"])

        def f(p):
            g = (p - gc) @ tilt
            e = ellipsoid(g, vec(0, 0, 0), vec(0.138, 0.138, 0.140))
            e = union(e, ellipsoid(g, vec(0, 0.010, 0.120), vec(0.092, 0.092, 0.124)), 0.06)
            for z in (0.012, 0.086, 0.150, 0.200):
                e = groove(e, g[:, 2] - z, 0.0060, 0.0080) - 0.0050 * np.exp(-((g[:, 2] - z - 0.018) / 0.010) ** 2)
            d = groove(chest(p), np.where(p[:, 2] > 0, p[:, 0], 1), 0.005, 0.006)
            return union(union(d, ellipsoid(p, vec(0, 0.845, 0.030), vec(0.050, 0.026, 0.050)), 0.012), e, 0.018)
        return f

    def head_sdf(self, carve=True):
        base, c = super().head_sdf(carve), self.head_c

        def f(p):
            q = p - c
            a = np.abs(q * [1, 0, 0]) + q * [0, 1, 1]
            d = base(p)
            # A square, open carpenter's face: flat crown, broad cheeks, a wide chin.
            d = union(d, ellipsoid(a, vec(0.062, 0.050, 0.030), vec(0.112, 0.100, 0.130)), 0.05)
            d = union(d, ellipsoid(a, vec(0.082, -0.092, -0.066), vec(0.070, 0.052, 0.078)), 0.035)
            d = union(d, ellipsoid(a, vec(0.116, -0.028, -0.090), vec(0.036, 0.028, 0.036)), 0.030)
            # Laugh lines cut either side of the mouth, and whittled bands behind.
            d = d + 0.0042 * np.exp(-(capsule(a, vec(0.070, -0.052, -0.150), vec(0.096, -0.112, -0.128), 0.0) / 0.0046) ** 2)
            d = d + 0.0030 * np.exp(-(capsule(a, vec(0.132, 0.006, -0.110), vec(0.160, 0.020, -0.066), 0.0) / 0.0040) ** 2)
            if carve:
                for k in (0.050, -0.012, -0.070):
                    d = groove(d, np.where(q[:, 2] > 0.030, q[:, 1] - k + 0.26 * a[:, 0], 1), 0.0045, 0.0045)
            return d
        return f

    def _apron(self):
        """Bib and skirt in one piece, hung from a hide strap; sawdust-pale where he wipes his hands."""
        chest = self.chest_sdf()
        wy = self.waist_y

        def place(u, v):
            s, y = u * 2 - 1, 1.080 - 0.520 * v
            half = np.interp(v, (0, 0.30, 0.42, 0.55, 1), (0.36, 0.48, 1.02, 1.28, 1.34))
            phi = s * half
            d = np.stack([np.sin(phi), np.zeros(len(u)), -np.cos(phi)], 1)
            q = d * 0.32 + np.stack([np.zeros(len(u)), np.maximum(y, 0.845), np.zeros(len(u))], 1)
            for _ in range(60):
                q = q - d * np.clip(chest(q) - 0.012, -0.02, 0.02)[:, None] * 0.8
            # Below the belt it falls free, over the thighs, in shallow folds.
            fall = np.clip((0.845 - y) / 0.285, 0, 1)
            q = q + d * (0.050 * fall ** 0.8 + 0.010 * np.sin(s * 8 + 1) * fall)[:, None]
            q[:, 1] = y - 0.012 * s ** 2 * fall
            return q
        names = ["apron1", "apron2"]
        mid = place(np.full(3, 0.5), np.array([0.46, 0.74, 1.0]))
        self.bone(names[0], "hips", mid[0])
        self.bone(names[1], names[0], mid[1])
        self.spring(names, mid[2], stiff=9.0, drag=4.0, weight=6.0, flutter=0.6)

        def weigh(uv, p):
            up = smooth(wy - 0.03, wy + 0.03, p[:, 1])
            b, a = smooth(0.62, 0.86, uv[:, 1]), smooth(0.42, 0.56, uv[:, 1])
            return [("chest", up), ("hips", (1 - up) * (1 - a)), (names[0], (1 - up) * a * (1 - b)), (names[1], (1 - up) * a * b)]

        def dye(uv):
            hem = np.maximum.reduce([smooth(0.945, 0.960, uv[:, 1]), smooth(0.030, 0.015, uv[:, 1]), smooth(0.93, 0.95, np.abs(uv[:, 0] * 2 - 1))])
            dust = np.exp(-(((uv[:, 0] * 2 - 1) / 0.6) ** 2 + ((uv[:, 1] - 0.62) / 0.10) ** 2)) * 0.30
            return mix(mix(np.tile(TEAL, (len(uv), 1)), PALE, dust), CREAM, hem)
        self.body.append(sheet(place, 34, 34, 0.009, dye, CLOTH, weigh))
        phi = np.linspace(0, 2 * np.pi, 46)
        d = np.stack([np.sin(phi), np.zeros(46), -np.cos(phi)], 1)
        q = d * 0.32 + [0, 0.864, 0]
        for _ in range(60):
            q = q - d * np.clip(chest(q) - 0.022, -0.02, 0.02)[:, None] * 0.8
        self.body.append(sweep(q, [0.0125] * 46, HIDE, CLOTH, "chest", sides=8, caps=False, up=(0, 1, 0), squash=(0.5, 1.3)))
        for sx in (1, -1):
            t = np.linspace(0, 1, 16)
            pts = np.stack([sx * (0.044 + 0.035 * np.sin(np.pi * t)), 1.078 + 0.115 * np.sin(np.pi * t) ** 0.8, -0.100 + 0.190 * t], 1)
            for _ in range(20):
                k = chest(pts) - 0.012
                g = gradient(chest, pts)
                pts = pts - g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-6) * np.clip(k, -0.02, 0.02)[:, None] * 0.7
            self.body.append(sweep(pts, [0.0110] * 16, HIDE, CLOTH, "chest", sides=8, up=(1, 0, 0), squash=(1.2, 0.5)))

    def _bits(self):
        # Rolled sleeves: two soft turns of cream cloth above the elbow.
        a, b = self.pos("arm1_r"), self.pos("arm2_r")
        for t, r in ((0.50, 0.0330), (0.60, 0.0345)):
            c = a + (b - a) * t
            k = np.linspace(0, 2 * np.pi, 22)
            self.both(sweep(np.stack([c[0] + np.cos(k) * r * 0.86, np.full(22, c[1]) + 0.003 * np.sin(k * 2), c[2] + np.sin(k) * r], 1), 0.0125 * (1 + 0.08 * np.sin(k * 5)), CREAM, CLOTH, "arm1_r", sides=9, caps=False))
        # A stub of pencil lead behind his right antenna.
        o = self.head_c + vec(0.112, 0.128, 0.010)
        d = vec(0.25, 0.28, -0.92)
        d /= np.linalg.norm(d)
        self.body.append(sweep([o - d * 0.085, o + d * 0.055, o + d * 0.090], [0.0150, 0.0150, 0.0030], srgb("#3a3c42"), METAL, "head", sides=8))


