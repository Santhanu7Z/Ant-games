"""The Commander, Pip's father: the same clay and crest grown up, husk armour, a thorn glaive and the yellow scarf while it was whole."""
import numpy as np
from sculpt import *
from body import Body, spec
from craft import *
from leads.pip import YELLOW, TWINE, path_frames, chain_weights

CREAM, HUSK_D, BARK = srgb("#dcc08a"), srgb("#8f6236"), srgb("#4b3426")


class Commander(Body):
    skin = "clay"
    style = dict(hold="staff", left="fist", low="hips", idle_len=4.8, lean=5, energy=0.55, stride=0.97, tempo=0.94, sway=0.7, width=0.030, toe=12,
                 stand={"+hips": (0, -0.012, 0), "+chest": (3, 0, 0), "+head": (-1, 0, 0), "foot_l": (0.065, 0, -0.045), "foot_r": (0.065, 0, 0.040), "foot_r_a": (0, -20)})

    def __init__(self):
        super().__init__(spec(scale=1.875, detail=0.70, torso_tris=9500, head_tris=13500, head_pad=0.12,
            head_y=1.385, head_r=(0.178, 0.150, 0.172), muzzle=(0.0, -0.078, -0.046, 0.118, 0.092, 0.140),
            thorax_y=1.010, thorax_r=(0.156, 0.160, 0.108), waist=0.038, shoulder=(0.150, 1.095, 0.004), shoulder2=(0.112, 0.965, -0.004),
            gaster_c=(0.0, 0.775, 0.110), gaster_r=(0.120, 0.128, 0.250), gaster_tilt=-0.14,
            hip=(0.082, 0.790, -0.010), leg=(0.366, 0.352), arm=(0.206, 0.200), arm2=(0.162, 0.158), hand=1.10, foot=1.08,
            plates=dict(arm1=((0, 0.0220), (0.12, 0.0290), (0.36, 0.0340), (0.66, 0.0230), (0.84, 0.0190), (0.93, 0.0290), (1, 0.0220)),
                        arm2=((0, 0.0195), (0.07, 0.0250), (0.24, 0.0305), (0.55, 0.0235), (1, 0.0185)),
                        leg1=((0, 0.0275), (0.10, 0.0400), (0.36, 0.0510), (0.68, 0.0330), (0.84, 0.0235), (0.93, 0.0370), (1, 0.0290)),
                        leg2=((0, 0.0240), (0.06, 0.0305), (0.20, 0.0370), (0.50, 0.0260), (0.80, 0.0200), (1, 0.0185))),
            eye=dict(x=0.078, y=0.004, r=0.126, a=0.062, up=0.039, dn=0.030, slant=0.16, iris="#e0780f", lid=0.12, scowl=0.04, cock=0.004),
            brow=dict(r=0.0135, len=0.056, y=0.066, drop=0.016, tilt=-0.002, col="#15100f", bristle=True),
            mouth=dict(y=-0.098, w=0.060, curve=0.012, smirk=0.005, lip_col="#5e504c"),
            antenna=(0.150, 0.185, 0.140), ant_dir=((0.42, 1, 0.12), (0.62, 1.0, 0.30), (0.95, -0.05, -0.20)), ant_r=1.12,
            mandible=0.10, claw="#c9ad7c",
            shell="#3b383e", face="#424046", dark="#15100f", accent="#f2ac12"))
        self.hair = self._crest()
        self._scarf()
        self._plate()
        self._pauldrons()
        self._greaves()
        self._glaive()

    # -- sculpt ----------------------------------------------------------
    def core_sdf(self, grow=0.0):
        ny, head = self.neck_y, self.pos("head")

        def f(p):
            q = p.copy()
            q[:, 0] = np.abs(q[:, 0])
            d = ellipsoid(q, vec(0, 1.062, 0.004), vec(0.158, 0.096, 0.102) + grow)
            d = union(d, ellipsoid(q, vec(0.136, 1.096, 0.004), vec(0.050, 0.048, 0.054) + grow), 0.026)
            d = union(d, ellipsoid(q, vec(0.070, 1.064, 0.062), vec(0.078, 0.072, 0.050) + grow), 0.030)
            d = union(d, ellipsoid(q, vec(0, 0.930, 0.006), vec(0.076, 0.116, 0.066) + grow), 0.034)
            return union(d, capsule(p, vec(0, ny - 0.05, 0), head + [0, 0.02, 0], 0.050 + grow, 0.046 + grow), 0.03)
        return f

    def torso_sdf(self):
        core, gc, tilt = self.core_sdf(), vec(*self.s["gaster_c"]), rot((1, 0, 0), self.s["gaster_tilt"])

        def f(p):
            d = core(p)
            for y in (0.900, 0.862):
                d = groove(d, np.where(p[:, 1] < 0.94, p[:, 1] - y - 0.2 * np.abs(p[:, 0]), 1), 0.005, 0.006)
            g = (p - gc) @ tilt
            g[:, 1] -= 1.0 * np.maximum(g[:, 2], 0) ** 2
            t = np.where(g[:, 2] < 0, -g[:, 2] / 0.140, g[:, 2] / 0.300)
            rad = np.hypot(g[:, 0], g[:, 1])
            prof = np.clip(1 - np.clip(t, 0, 1) ** 2.1, 0, 1) ** 0.66
            e = np.where(t < 1, (rad - 0.126 * prof) * 0.85, 9.0)
            e = np.minimum(e, np.linalg.norm(g - [0, 0, 0.300], axis=1))
            e = np.where(g[:, 2] < 0, ellipsoid(g, vec(0, 0, 0), vec(0.122, 0.126, 0.140)), e)
            for z in (0.0, 0.066, 0.132, 0.196):
                line = g[:, 2] - z + 0.9 * rad ** 2
                e = groove(e, line, 0.0055, 0.007) - 0.0055 * np.exp(-((line + 0.016) / 0.011) ** 2)
            d = union(d, ellipsoid(p, vec(0, 0.878, 0.028), vec(0.052, 0.028, 0.054)), 0.014)
            d = union(d, e, 0.02)
            near = np.abs(d) < 0.05
            if near.any():
                d[near] += 0.0040 * (dabs(p[near], 0.060, 5) - 0.5)
            return d
        return f

    def head_sdf(self, carve=True):
        base, c = super().head_sdf(carve), self.head_c

        def f(p):
            q = p - c
            a = q.copy()
            a[:, 0] = np.abs(a[:, 0])
            d = base(p)
            # A leafcutter major: two great lobes of muscle behind the brow, narrowing to a strong jaw.
            d = union(d, ellipsoid(a, vec(0.104, 0.052, 0.050), vec(0.122, 0.112, 0.138)), 0.045)
            d = d + 0.026 * np.exp(-(a[:, 0] / 0.036) ** 2) * smooth(0.06, 0.14, q[:, 1]) * smooth(0.12, -0.02, q[:, 2])
            d = union(d, ellipsoid(a, vec(0.070, -0.120, -0.082), vec(0.052, 0.040, 0.066)), 0.030)
            # The same corner crest and cheek plate Pip has, heavier.
            r1, r2 = vec(0.150, 0.072, -0.090), vec(0.212, 0.112, 0.020)
            crest = np.minimum(capsule(a, r1, r2, 0.0125, 0.0200), capsule(a, r2, vec(0.120, 0.040, 0.180), 0.0200, 0.013))
            d = union(d, crest, 0.022)
            cheek = np.linalg.norm((a - vec(0.158, -0.045, -0.022)) / [1.0, 0.86, 0.95], axis=1) - 0.060
            d = d - 0.0070 * smooth(0.004, -0.004, cheek) * (a[:, 0] > 0.08)
            d = groove(d, np.where(a[:, 0] > 0.08, cheek - 0.002, 1), 0.0040, 0.0045)
            d = union(d, capsule(a, vec(0.026, 0.056, -0.164), vec(0.140, 0.070, -0.092), 0.011, 0.007), 0.026)
            lap = (q[:, 2] - 0.55 * q[:, 1] - 0.060) / 0.058
            step = lap - np.floor(lap)
            on = smooth(0.0, 0.25, lap) * smooth(3.0, 2.8, lap) * (q[:, 1] < 0.09)
            d = d - on * 0.0080 * np.where(step < 0.16, step / 0.16, 1 - 0.85 * (step - 0.16) / 0.84)
            d = groove(d, np.where((q[:, 1] > 0.05) | (q[:, 2] > 0.02), q[:, 0], 1), 0.0050, 0.0050)
            near = np.abs(d) < 0.05
            if near.any():
                face = smooth(-0.05, -0.12, q[near, 2]) * (np.abs(q[near, 1]) < 0.09)
                d[near] += 0.0048 * (dabs(p[near], 0.062, 8) - 0.5) * (1 - 0.75 * face)
            for u, v, w in MARKS:
                d = d + w * np.exp(-(capsule(a if w < 0.004 else q, u, v, 0.0) / 0.0042) ** 2)
            return d
        return f

    def paint(self, base, top=1.18, bottom=0.72):
        g, c = super().paint(base, 1.16, 0.78), self.head_c

        def f(p, n):
            col = g(p, n)
            col = mix(col, srgb("#6a625f"), smooth(0.30, 0.75, noise(p, 9, 7)) * 0.22)
            for u, v, w in MARKS:
                if w > 0.004:
                    col = mix(col, srgb("#857a74"), np.exp(-(capsule(p - c, u, v, 0.0) / 0.0060) ** 2) * 0.85)
            return col
        return f

    def _mandibles(self):
        """Pip's stout pincers, half as big again; the left one lost its point long ago."""
        root = self.on_head(np.array([0.086]), np.array([-0.142]), -0.004)[0][0]
        way = np.array([(0.004, 0.004, 0.016), (0.004, -0.012, -0.012), (-0.004, -0.032, -0.040), (-0.018, -0.050, -0.064)], float)
        for sx, last in ((1, 1.0), (-1, 0.72)):
            t = np.linspace(0, last, 10)
            pts = np.stack([np.interp(t, np.linspace(0, 1, 4), way[:, k]) for k in range(3)], 1)
            rad = np.interp(t, (0, 0.25, 0.55, 0.85, 1), (0.0240, 0.0255, 0.0205, 0.0105, 0.0028))
            if last < 1:
                rad[-1] *= 0.55
            m = vec(sx, 1, 1)
            part = sweep([(root + x) * m for x in pts], list(rad), srgb("#2b2726"), HUSK, "jaw_r" if sx > 0 else "jaw_l", sides=14, up=(1, 0, 0), squash=(1.0, 0.86))
            reach = np.repeat(np.concatenate([[0] * 3, t, [last] * 3]), 15)
            part.c[:, :3] = mix(part.c[:, :3], srgb("#d08e3a"), smooth(0.45, 0.78, reach))
            part.c[:, 3] = 0.8
            self.body.append(part)
        self.both(blob(root + vec(0.003, 0.003, 0.014), vec(0.034, 0.030, 0.025), self.shell * 0.95, self.kind, "head", 18, 11))

    # -- what Pip got from him --------------------------------------------
    def _crest(self):
        """Pip's crest at full growth: a standing plume from brow to nape, chestnut to amber, with a few pale hairs."""
        rng = np.random.default_rng(77)
        f, out, t = self.head_sdf(False), [], np.linspace(0, 1, 11)
        for z in np.linspace(-0.075, 0.170, 13):
            s = (z + 0.075) / 0.245
            half, ln, rise = 0.016 + 0.018 * np.sin(np.pi * s), 0.190 + 0.130 * np.sin(np.pi * min(s * 1.15, 1)), 1.0 - 0.62 * s
            n = 13
            x = np.linspace(-1, 1, n) * half + rng.normal(0, 0.002, n)
            p = np.stack([x, np.full(n, self.head_c[1] + 0.32), self.head_c[2] + z + rng.normal(0, 0.006, n)], 1)
            for _ in range(50):
                p[:, 1] -= np.clip(f(p), -0.02, 0.03) * 0.8
            for k in range(n):
                u = x[k] / half
                long = ln * (1 - 0.22 * abs(u)) * rng.uniform(0.84, 1.10)
                d = vec(0.20 * u + rng.normal(0, 0.04), rise + rng.normal(0, 0.04), 0.50 + 0.35 * s)
                d /= np.linalg.norm(d)
                path = p[k] - d * 0.006 + np.outer(t * long, d) + np.outer(t ** 2 * long, vec(0.04 * u, -0.34 * rise, 0.40))
                thick = rng.uniform(0.0050, 0.0074)
                part = sweep(list(path), list(thick * (1 - t ** 1.9) + 0.0005), srgb("#1b1513"), HUSK, "head", sides=6, caps=False)
                v = part.suv[:, 1] / part.suv[:, 1].max()
                shade = rng.uniform(0.8, 1.25)
                tip = srgb("#d9c9a8") if rng.random() < 0.07 else srgb("#c9771f") * shade
                col = mix(np.tile(srgb("#1b1513"), (len(v), 1)), srgb("#4a2414") * shade, smooth(0.15, 0.60, v))
                part.c[:, :3] = mix(col, tip, smooth(0.62, 1.0, v) * (0.95 if k % 3 == 0 else 0.55))
                part.c[:, 3] = 0.45 + 0.55 * smooth(0.0, 0.35, v)
                out.append(part)
        return out

    def _scarf(self):
        """The yellow scarf before it was torn: one turn at the neck, one long tail from the left shoulder, a finished fringe."""
        yarn, th = 0.0110, np.linspace(0, 2 * np.pi, 64)
        x, z = np.sin(th), np.cos(th)
        p = np.stack([x * 0.112, 1.176 + 0.024 * z + 0.010 * x, z * 0.104 - 0.002], 1)
        o = np.stack([x, np.full(64, 0.20), z], 1)
        o /= np.linalg.norm(o, axis=1, keepdims=True)
        a = np.cross(np.gradient(p, axis=0), o)
        a /= np.linalg.norm(a, axis=1, keepdims=True)
        lump = 1 + 0.08 * np.sin(th * 2) + 0.05 * np.sin(th * 5)
        parts = knit(p, a, o, 0.042 * lump, 0.030 * lump, 7, yarn * 1.2, YELLOW, lambda v: [("chest", np.ones(len(v)))], seed=5, skip=lambda a, v: np.sin(a) < 0.05, fly=16, sides=4)
        pts = [(-0.035, 1.175, 0.128), (-0.060, 1.195, 0.230), (-0.080, 1.110, 0.325), (-0.095, 0.95, 0.380), (-0.105, 0.77, 0.420), (-0.120, 0.58, 0.440), (-0.130, 0.40, 0.440)]
        p, a, o = path_frames(pts, (-0.25, 0.05, 1))
        n, ts = 5, np.linspace(0.24, 0.86, 5)
        names = ["tail1_%d" % (i + 1) for i in range(n)]
        for i in range(n):
            self.bone(names[i], names[i - 1] if i else "chest", p[int(ts[i] * 39)])
        self.spring(names, p[-1], stiff=6.0, drag=3.2, weight=9.0, flutter=6.0)
        weigh = chain_weights(["chest"] + names, np.concatenate([[0.0], ts]))
        wide = 0.050 * (0.85 + 0.20 * smooth(0.1, 0.5, np.linspace(0, 1, 40)))
        parts += knit(p, a, o, wide, np.full(40, 0.0125), 7, yarn * 1.24, YELLOW, weigh, seed=15, fly=14, ragged=0.0, sides=4)
        m = 18
        root = p[-1] + a[-1] * (np.linspace(-1, 1, m) * wide[-1] * 0.95)[:, None]
        parts.append(tassel(root, p[-1] - p[-4], m, 0.062, yarn * 0.66, YELLOW * 1.05, [(names[-1], np.ones(m))], 4))
        self.scarf = parts

    # -- armour ----------------------------------------------------------
    def around(self, phi, y, off):
        f = self.core_sdf()
        d = np.stack([np.sin(phi), np.zeros(len(phi)), -np.cos(phi)], 1)
        q = d * 0.32 + np.stack([np.zeros(len(phi)), y, np.zeros(len(phi))], 1)
        for _ in range(60):
            q = q - d * np.clip(f(q) - off, -0.02, 0.02)[:, None] * 0.8
        return q, d

    def _plate(self):
        """Four lames of bark over the chest and belly, laced with twine, one mended with a stitch."""
        core = self.core_sdf()

        def lames(p):
            front = p[:, 2] - 0.030 + 0.25 * np.abs(p[:, 0])
            y = p[:, 1] + 0.30 * np.abs(p[:, 0])
            d = np.full(len(p), 9.0)
            # Each lame laps over the next, like a pangolin's scales.
            for i, (hi, lo) in enumerate(((1.150, 1.050), (1.066, 0.990), (1.006, 0.934), (0.950, 0.884))):
                t = np.clip((hi - y) / (hi - lo), 0, 1)
                off = 0.010 + 0.017 * t
                shell = np.abs(core(p) - off) - 0.0062
                rag = 0.004 * noise(p * [1, 0.4, 1], 40, i)
                d = np.minimum(d, np.maximum.reduce([shell, y - hi, lo + rag - y, front, np.abs(p[:, 0]) - 0.140 + 0.014 * i]))
            return d * 0.8 - 0.002 + 0.0022 * noise(p * [1, 0.35, 1], 44, 3)

        def col(p, n):
            y = p[:, 1] + 0.30 * np.abs(p[:, 0])
            low = np.minimum.reduce([np.abs(y - e) for e in (1.050, 0.990, 0.934, 0.884)])
            c = mix(np.tile(BARK * 1.5, (len(p), 1)), srgb("#241812"), smooth(0.1, 0.6, noise(p * [1, 0.35, 1], 30, 9)) * 0.7)
            return mix(c, srgb("#a88256"), smooth(0.014, 0.003, low) * 0.75)
        wy = self.waist_y

        def weights(v):
            up = smooth(wy - 0.03, wy + 0.03, v[:, 1])
            return [("hips", 1 - up), ("chest", up)]
        self.body.append(sculpt(lames, vec(-0.21, 0.82, -0.17), vec(0.21, 1.19, 0.06), 0.0048, 10000, col, WOOD, weights, ao=0.02))
        for sx in (1, -1):
            for y in (1.030, 0.968, 0.914):
                q, d = self.around(np.array([0.62 * sx]), np.array([y - 0.03]), 0.034)
                fr = frame(vec(0, 1, 0), d[0])
                k = np.linspace(0, 2 * np.pi, 14)
                self.body.append(rope(q[0] + (np.stack([np.cos(k) * 0.011, np.sin(k) * 0.022, np.zeros(14)], 1)) @ fr.T, 0.0045, TWINE, "chest" if y > wy else "hips", step=0.01))
        phi = np.linspace(0, 2 * np.pi, 50)
        for i, y in enumerate((0.886, 0.866)):
            q, _ = self.around(phi, np.full(50, y) + 0.004 * np.sin(phi * 2 + i), 0.030)
            self.body.append(rope(q, 0.0105, srgb("#8d6a3f"), "hips", seed=i))

    def _pauldrons(self):
        """Three lapped husks on each shoulder; Pip will own one like them."""
        sh, el = self.pos("arm1_r"), self.pos("arm2_r")
        for i, (off, r, bone) in enumerate((((0.020, 0.022, 0), (0.118, 0.086, 0.138), "chest"), ((0.026, -0.044, 0), (0.096, 0.072, 0.116), "arm1_r"), ((0.020, -0.098, 0), (0.078, 0.060, 0.094), "arm1_r"))):
            up = vec(0.60 + 0.16 * i, 0.80 - 0.22 * i, 0)
            self.both(husk(sh + vec(*off), r, frame(up / np.linalg.norm(up), vec(0.80 - 0.25 * i, -0.60 - 0.2 * i, 0)), CREAM * (1 - 0.06 * i), HUSK_D, bone, ridges=9, point=0.10, tris=(2400, 1700, 1300)[i], hollow=False))
        for part in wrap(sh + (el - sh) * 0.78, sh + (el - sh) * 0.88, 0.0260, 0.0260, 3, 0.0055, TWINE, "arm1_r", seed=9):
            self.both(part)

    def _greaves(self):
        for bone, end, r, sz, n in (("arm2_r", "hand_r", 0.012, (0.036, 0.024, 0.086), vec(1, 0, 0)), ("leg2_r", "foot_r", 0.018, (0.044, 0.030, 0.150), vec(0.25, 0, -1))):
            a, b = self.pos(bone), self.pos(end)
            n = n / np.linalg.norm(n)
            self.both(husk(a + (b - a) * 0.44 + n * r, sz, frame(n, (b - a) / np.linalg.norm(b - a)), CREAM * 0.92, HUSK_D, bone, ridges=7, point=0.25, tris=1300, hollow=False))
            for t in (0.22, 0.66):
                for part in wrap(a + (b - a) * (t - 0.02), a + (b - a) * (t + 0.05), 0.0340 if bone[0] == "a" else 0.0400, 0.0320 if bone[0] == "a" else 0.0350, 3, 0.0048, TWINE, bone, seed=6, spill=False):
                    self.both(part)

    def _glaive(self):
        """A rose thorn as long as his forearm, bound to a peeled hazel twig."""
        from costume import stick, in_hand
        y0, y1 = -1.12, 0.56
        parts = [stick([(0.006, y0, 0), (-0.008, -0.5, 0.004), (0.004, 0.1, 0), (0, y1, 0)], [0.022, 0.028, 0.030, 0.027], 2400, srgb("#c49a68"), srgb("#7a5232"), "hand_r", [], knots=[((0.024, -0.36, 0), 0.016), ((-0.022, 0.30, 0), 0.015)], seed=8, step=0.0068)]

        def thorn(p):
            q = p - vec(0, y1 - 0.02, 0)
            t = np.clip(q[:, 1] / 0.40, 0, 1)
            z = q[:, 2] + 0.150 * t ** 2 - 0.018       # sweeps forward to its point
            w, h = 0.020 * (1 - t) ** 0.8 + 0.001, 0.074 * (1 - t) ** 0.75 + 0.002
            d = (np.sqrt((q[:, 0] / w) ** 2 + (z / h) ** 2) - 1) * w * 0.75
            return np.maximum.reduce([d, -q[:, 1], q[:, 1] - 0.40])

        def red(p, n):
            t = np.clip((p[:, 1] - y1) / 0.38, 0, 1)
            c = mix(np.tile(srgb("#7d2a1a"), (len(p), 1)), srgb("#d8b27c"), smooth(0.55, 1.0, t))
            return c * (1 + 0.15 * noise(p * [1, 0.3, 1], 40, 2))[:, None]
        parts.append(sculpt(thorn, vec(-0.05, y1 - 0.04, -0.24), vec(0.05, y1 + 0.40, 0.12), 0.0052, 2200, red, GLOSS, "hand_r", ao=0.02))
        parts += wrap(vec(0, y1 - 0.13, 0), vec(0, y1 + 0.025, 0), 0.0325, 0.0390, 8, 0.0100, TWINE, "hand_r", seed=3)
        parts += wrap(vec(0.002, -0.12, 0), vec(0.004, 0.11, 0), 0.0325, 0.0325, 12, 0.0085, srgb("#6b4a2c"), "hand_r", seed=2, spill=False)
        in_hand(self, parts)


# Crow's feet (both sides, shallow) and one healed cut through his right brow.
MARKS = [(vec(0.142, 0.012, -0.118), vec(0.172, 0.030, -0.078), 0.0026), (vec(0.146, -0.004, -0.114), vec(0.180, -0.002, -0.070), 0.0026), (vec(0.142, -0.020, -0.114), vec(0.170, -0.034, -0.076), 0.0024),
         (vec(0.066, 0.098, -0.150), vec(0.106, 0.030, -0.150), 0.0065)]
