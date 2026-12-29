"""Pip as a small child, in the scarf his father wore. Seen once, in the opening."""
import numpy as np
from sculpt import *
from body import Body, spec
from craft import *
from leads.pip import YELLOW, path_frames, chain_weights


class Child(Body):
    skin = "clay"
    style = dict(low="folded", left="relaxed", idle_len=4.4, lean=2, head=-4, energy=0.35, stride=0.80, tempo=0.90, bob=0.8, swing=0.5, width=0.012, toe=2, stoop=5,
                 stand={"+chest": (-4, 0, 0), "+head": (7, 5, 3), "foot_l": (0.050, 0, -0.010), "foot_r": (0.050, 0, 0.015), "foot_r_a": (0, 6), "foot_l_a": (0, 6)})

    def __init__(self):
        super().__init__(spec(scale=0.90, detail=0.55, torso_tris=4500, head_tris=9000, head_pad=0.10,
            head_y=0.830, head_r=(0.212, 0.182, 0.196), muzzle=(0.0, -0.080, -0.040, 0.146, 0.088, 0.150),
            thorax_y=0.545, thorax_r=(0.092, 0.098, 0.078), waist=0.034, shoulder=(0.084, 0.590, 0.002), shoulder2=(0.066, 0.518, -0.004),
            gaster_c=(0.0, 0.360, 0.080), gaster_r=(0.118, 0.114, 0.160), gaster_tilt=0.06,
            hip=(0.056, 0.372, -0.008), leg=(0.166, 0.158), arm=(0.112, 0.106), arm2=(0.092, 0.088), hand=0.80, foot=0.78,
            setae=False,
            plates=dict(arm1=((0, 0.0170), (0.35, 0.0205), (0.70, 0.0165), (0.92, 0.0195), (1, 0.0165)), arm2=((0, 0.0155), (0.30, 0.0190), (1, 0.0150)),
                        leg1=((0, 0.0205), (0.35, 0.0290), (0.75, 0.0205), (0.92, 0.0255), (1, 0.0205)), leg2=((0, 0.0190), (0.28, 0.0250), (0.80, 0.0180), (1, 0.0170))),
            eye=dict(x=0.092, y=-0.014, a=0.082, up=0.066, dn=0.049, slant=-0.02, iris="#e0780f", lid=0.02, scowl=-0.04, cock=0.0, iris_size=0.047),
            brow=dict(r=0.0075, len=0.040, y=0.088, drop=0.010, tilt=0.018, col="#15100f"),
            mouth=dict(y=-0.104, w=0.040, curve=-0.004, lip_col="#6a5b57", lip=0.0048),
            antenna=(0.100, 0.090, 0.090), ant_dir=((0.40, 1, 0.06), (0.75, 0.80, 0.10), (0.95, -0.30, -0.20)), ant_r=1.15, claw="#c9ad7c",
            shell="#4c4850", face="#534f57", dark="#1d1718", accent="#f2ac12"))
        self.hair = self._tuft()
        self._scarf()

    def torso_sdf(self):
        gc, tilt, ny, head = vec(*self.s["gaster_c"]), rot((1, 0, 0), self.s["gaster_tilt"]), self.neck_y, self.pos("head")

        def f(p):
            q = p.copy()
            q[:, 0] = np.abs(q[:, 0])
            d = ellipsoid(q, vec(0, 0.558, 0.002), vec(0.094, 0.072, 0.076))
            d = union(d, ellipsoid(q, vec(0, 0.478, 0.004), vec(0.066, 0.072, 0.058)), 0.030)
            d = union(d, capsule(p, vec(0, ny - 0.03, 0), head, 0.040, 0.040), 0.025)
            g = (p - gc) @ tilt
            e = ellipsoid(g, vec(0, 0, 0), vec(0.116, 0.112, 0.124))
            e = union(e, ellipsoid(g, vec(0, 0.012, 0.090), vec(0.070, 0.066, 0.090)), 0.05)
            for z in (0.0, 0.056, 0.108):
                e = groove(e, g[:, 2] - z + 1.2 * (g[:, 0] ** 2 + g[:, 1] ** 2), 0.005, 0.005)
            d = union(d, e, 0.018)
            near = np.abs(d) < 0.05
            if near.any():
                d[near] += 0.0036 * (dabs(p[near], 0.050, 6) - 0.5)
            return d
        return f

    def head_sdf(self, carve=True):
        base, c = super().head_sdf(carve), self.head_c

        def f(p):
            q = p - c
            a = np.abs(q * [1, 0, 0]) + q * [0, 1, 1]
            d = base(p)
            # Round and high-browed; only a hint of the cheek and crest he will grow into.
            d = union(d, ellipsoid(q, vec(0, 0.040, 0.050), vec(0.190, 0.160, 0.180)), 0.05)
            d = union(d, ellipsoid(a, vec(0.128, -0.066, -0.072), vec(0.060, 0.050, 0.066)), 0.035)
            d = union(d, capsule(a, vec(0.158, 0.078, -0.060), vec(0.150, 0.120, 0.030), 0.012, 0.014), 0.030)
            d = groove(d, np.where((q[:, 1] > 0.07) | (q[:, 2] > 0.02), q[:, 0], 1), 0.0045, 0.0035)
            near = np.abs(d) < 0.05
            if near.any():
                face = smooth(-0.05, -0.12, q[near, 2]) * (np.abs(q[near, 1]) < 0.10)
                d[near] += 0.0042 * (dabs(p[near], 0.060, 13) - 0.5) * (1 - 0.8 * face)
            return d
        return f

    def _tuft(self):
        rng, f, t, out = np.random.default_rng(9), self.head_sdf(False), np.linspace(0, 1, 8), []
        for k, (x, z, ln, lean) in enumerate(((0, 0, .120, .10), (.014, .012, .105, .42), (-.013, .010, .100, -.34), (.006, .030, .110, .22), (-.008, .034, .090, -.12), (.018, .040, .080, .55), (-.018, .046, .070, -.50))):
            p = vec(x, self.head_c[1] + 0.32, self.head_c[2] + z - 0.02)
            for _ in range(50):
                p[1] -= np.clip(f(p[None])[0], -0.02, 0.03) * 0.8
            d = vec(lean, 1, 0.25)
            d /= np.linalg.norm(d)
            path = p - d * 0.006 + np.outer(t * ln, d) + np.outer(t ** 2 * ln, vec(0.12 + 0.3 * lean, -0.20, 0.26))
            part = sweep(list(path), list(0.0068 * (1 - t ** 1.9) + 0.0005), srgb("#1b1513"), HUSK, "head", sides=7, caps=False)
            v = part.suv[:, 1] / part.suv[:, 1].max()
            part.c[:, :3] = mix(mix(np.tile(srgb("#1b1513"), (len(v), 1)), srgb("#5a2c18"), smooth(0.1, 0.6, v)), srgb("#d08224"), smooth(0.6, 1.0, v))
            out.append(part)
        return out

    def _scarf(self):
        """Far too big: three heaped turns up to the chin and a tail that drags, torn where it was cut free."""
        yarn, th, parts = 0.0112 * 1.9, np.linspace(0, 2 * np.pi, 64), []
        x, z = np.sin(th), np.cos(th)
        for i, (y, rx, rz, dip) in enumerate(((0.672, 0.108, 0.104, 0.008), (0.628, 0.132, 0.126, 0.022), (0.580, 0.140, 0.132, 0.036))):
            p = np.stack([x * rx, y + dip * z + 0.010 * x * (-1) ** i, z * rz], 1)
            o = np.stack([x, np.full(64, 0.15), z], 1)
            o /= np.linalg.norm(o, axis=1, keepdims=True)
            a = np.cross(np.gradient(p, axis=0), o)
            a /= np.linalg.norm(a, axis=1, keepdims=True)
            parts += knit(p, a, o, np.full(64, 0.042), np.full(64, 0.026), 4, yarn, YELLOW, lambda v: [("chest", np.ones(len(v)))], seed=21 + i, skip=lambda a, v: np.sin(a) < 0.05, fly=14, sides=4)
        pts = [(-0.040, 0.590, 0.125), (-0.070, 0.560, 0.205), (-0.095, 0.40, 0.245), (-0.110, 0.22, 0.270), (-0.120, 0.075, 0.320), (-0.135, 0.028, 0.440), (-0.150, 0.026, 0.600)]
        p, a, o = path_frames(pts, (-0.2, 0.35, 1))
        n, ts = 5, np.linspace(0.20, 0.84, 5)
        names = ["tail1_%d" % (i + 1) for i in range(n)]
        for i in range(n):
            self.bone(names[i], names[i - 1] if i else "chest", p[int(ts[i] * 39)])
        self.spring(names, p[-1], stiff=9.0, drag=4.0, weight=6.0, flutter=0.8)
        weigh = chain_weights(["chest"] + names, np.concatenate([[0.0], ts]))
        parts += knit(p, a, o, np.full(40, 0.058), np.full(40, 0.0150), 5, yarn, YELLOW, weigh, seed=31, fly=26, ragged=0.55, sides=4)
        self.scarf = parts
