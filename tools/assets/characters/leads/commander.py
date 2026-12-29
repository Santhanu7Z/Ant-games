"""The Commander, Pip's father: the same clay and crest grown up, husk armour, a thorn glaive and the yellow scarf while it was whole."""
import numpy as np
from sculpt import *
from body import Body, spec
from craft import *
from leads.pip import YELLOW, TWINE, path_frames, chain_weights

CREAM, HUSK_D, BARK = srgb("#806040"), srgb("#301819"), srgb("#39281e")


class Commander(Body):
    skin = "commander"
    style = dict(glaive=True, hold="staff", left="fist", low="hips", idle_len=4.8, lean=5, energy=0.55, stride=0.94, tempo=0.94, sway=0.7, width=0.030, toe=12,
                 stand={"+hips": (0, -0.052, 0), "+chest": (5, -9, 0), "+head": (5, 8, -3), "foot_l": (0.141, 0, -0.099), "foot_r": (0.135, 0, 0.105), "foot_r_a": (0, -20)})

    def __init__(self):
        super().__init__(spec(scale=1.875, detail=0.70, torso_tris=9500, head_tris=13500, head_pad=0.12,
            head_y=1.385, head_r=(0.178, 0.150, 0.172), muzzle=(0.0, -0.078, -0.046, 0.118, 0.092, 0.140),
            thorax_y=1.010, thorax_r=(0.156, 0.160, 0.108), waist=0.038, shoulder=(0.150, 1.095, 0.004), shoulder2=(0.112, 0.965, -0.004),
            gaster_c=(0.0, 0.775, 0.110), gaster_r=(0.120, 0.128, 0.250), gaster_tilt=-0.14,
            hip=(0.082, 0.790, -0.010), leg=(0.366, 0.352), arm=(0.206, 0.200), arm2=(0.162, 0.158), hand=1.10, foot=1.08,
            setae=False, worn="#373337", plates=dict(arm1=((0, 0.0220), (0.12, 0.0290), (0.36, 0.0460), (0.66, 0.0360), (0.84, 0.0190), (0.93, 0.0290), (1, 0.0220)),
                        arm2=((0, 0.0195), (0.07, 0.0250), (0.24, 0.0410), (0.55, 0.0325), (1, 0.0185)),
                        leg1=((0, 0.0275), (0.10, 0.0470), (0.36, 0.0720), (0.68, 0.0530), (0.84, 0.0275), (0.93, 0.0300), (1, 0.0235)),
                        leg2=((0, 0.0240), (0.06, 0.0305), (0.20, 0.0460), (0.50, 0.0350), (0.80, 0.0200), (1, 0.0185))),
            eye=dict(x=0.078, y=0.004, r=0.126, a=0.062, up=0.034, dn=0.029, slant=0.26, iris="#e0780f", lid=0.13, scowl=0.07, cock=0.004),
            brow=dict(r=0.018, len=0.056, y=0.052, drop=0.010, tilt=-0.023, col="#30201c", bristle=True),
            mouth=dict(y=-0.098, w=0.060, curve=0.007, smirk=0.006, lip_col="#56413b"),
            antenna=(0.150, 0.185, 0.140), ant_dir=((0.42, 1, 0.12), (0.62, 1.0, 0.30), (0.95, -0.05, -0.20)), ant_r=1.12,
            mandible=0.10, claw="#c9ad7c",
            shell="#28272d", face="#343139", dark="#15100f", accent="#f2ac12"))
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
            d = ellipsoid(q, vec(0, 1.062, 0.004), vec(0.213, 0.122, 0.123) + grow)
            d = union(d, ellipsoid(q, vec(0.136, 1.096, 0.004), vec(0.050, 0.048, 0.054) + grow), 0.026)
            d = union(d, ellipsoid(q, vec(0.070, 1.064, 0.062), vec(0.078, 0.072, 0.050) + grow), 0.030)
            d = union(d, ellipsoid(q, vec(0, 0.930, 0.006), vec(0.122, 0.120, 0.081) + grow), 0.034)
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
                line = g[:, 2] - z + 0.9 * rad ** 2 + 0.010*np.sin(24*g[:, 1] + 7*g[:, 0])
                e = groove(e, line, 0.0045, 0.005) - 0.0045 * np.exp(-((line + 0.016) / 0.011) ** 2)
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
            d = union(d, ellipsoid(a, vec(0.104, 0.052, 0.050), vec(0.134, 0.116, 0.138)), 0.045)
            d = d + 0.026 * np.exp(-(a[:, 0] / 0.036) ** 2) * smooth(0.06, 0.14, q[:, 1]) * smooth(0.12, -0.02, q[:, 2])
            d = union(d, ellipsoid(a, vec(0.070, -0.120, -0.082), vec(0.074, 0.046, 0.072)), 0.030)
            # The same corner crest and cheek plate Pip has, heavier.
            r1, r2 = vec(0.150, 0.072, -0.090), vec(0.212, 0.112, 0.020)
            crest = np.minimum(capsule(a, r1, r2, 0.0125, 0.0200), capsule(a, r2, vec(0.120, 0.040, 0.180), 0.0200, 0.013))
            d = union(d, crest, 0.022)
            cheek = np.linalg.norm((a - vec(0.158, -0.045, -0.022)) / [1.0, 0.86, 0.95], axis=1) - 0.060
            d = d - 0.0060 * smooth(0.036, -0.036, cheek) * (a[:, 0] > 0.08)
            d = union(d, capsule(a, vec(0.026, 0.056, -0.164), vec(0.140, 0.070, -0.092), 0.011, 0.007), 0.026)
            lap = (q[:, 2] - 0.55 * q[:, 1] - 0.060) / 0.058
            step = lap - np.floor(lap)
            on = smooth(0.0, 0.25, lap) * smooth(3.0, 2.8, lap) * (q[:, 1] < 0.09)
            d = d - on * 0.0050 * np.where(step < 0.16, step / 0.16, 1 - 0.85 * (step - 0.16) / 0.84)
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
            # Lighter rubbed margins over the dark overlapping abdomen plates.
            abdomen = (p - vec(*self.s["gaster_c"])) @ rot((1, 0, 0), self.s["gaster_tilt"])
            line = abdomen[:, 2] + 0.010*np.sin(24*abdomen[:, 1] + 7*abdomen[:, 0]) + 0.9*np.sum(abdomen[:, :2]**2, axis=1)
            scuff = np.exp(-((np.mod(line, 0.066)-0.050)/0.008)**2)
            col = mix(col, srgb("#92735c"), scuff*smooth(0, 0.07, abdomen[:, 2])*smooth(0.95, 0.86, p[:, 1])*0.11)
            for u, v, w in MARKS:
                if w > 0.004:
                    col = mix(col, srgb("#857a74"), np.exp(-(capsule(p - c, u, v, 0.0) / 0.0060) ** 2) * 0.85)
            # Project weathered lines onto his curved temples and brow.
            q = p-c
            flat = q.copy()
            flat[:, 2] = 0
            front = smooth(-0.04, -0.105, q[:, 2])
            scar = capsule(flat, vec(0.066, 0.098, 0), vec(0.106, 0.030, 0), 0)
            col = mix(col, srgb("#bc9480"), front*np.exp(-(scar/0.006)**2))
            flat[:, 0] = abs(flat[:, 0])
            for angle in (-1, 0, 1):
                crease = capsule(flat, vec(0.128, 0.010*angle, 0), vec(0.169, 0.030*angle, 0), 0)
                col *= (1 - front*0.59*np.exp(-(crease/0.004)**2))[:, None]
            return col
        return f

    def plated(self, a, b, prof, bone, spines=(), deep=1.12):
        # Round the transition between the muscle and hinge without a hard lip.
        t, r = np.array(prof).T
        u = np.linspace(0, 1, 13)
        radii = np.interp(u, t, r)
        radii[1:-1] = np.convolve(radii, [0.25, 0.50, 0.25], mode="valid")
        super().plated(a, b, list(zip(u, radii)), bone, spines, deep)

    def _hand(self, w, bone, k):
        if bone != "hand":
            super()._hand(w, bone, k)
            return
        # Sculpt around the actual shaft in the closed pose. Invert each
        # phalanx rotation to keep the existing open hand and drive rig.
        self.both(blob(w + vec(0.005, -0.040, 0)*k, vec(0.026, 0.048, 0.050)*k,
                       self.shell, self.kind, "hand_r", 16, 10))
        base = vec(0, -0.078, 0)
        hinge = vec(0, -0.120, 0)
        turn = rot((0, 0, 1), -np.radians(95 * 0.98))
        end = rot((0, 0, 1), -np.radians(200 * 0.98))
        joint = base + turn @ (hinge - base)
        for finger, z in enumerate((-0.038, 0, 0.038)):
            radius = (0.017, 0.019, 0.0155)[finger]
            for distal in (False, True):
                start = 1.39 if distal else -0.32
                stop = (3.02, 3.28, 2.83)[finger] if distal else 1.39
                angle = np.linspace(start, stop, 7)
                arc = np.stack([-0.052 + 0.043*np.cos(angle), -0.080 - 0.043*np.sin(angle),
                                z*(1 + 0.07*np.sin(angle))], axis=1)
                rest = hinge + (arc-joint) @ end if distal else base + (arc-base) @ turn
                widths = radius * (1.0 + 0.12*np.cos(np.linspace(0, 2*np.pi, 7)))
                if distal:
                    widths[-2:] *= [0.90, 0.72]
                part = sweep(w + rest*k, widths*k, self.shell, self.kind,
                             "fing2_r" if distal else "fing1_r", sides=10)
                part.c[:, 3] = 0.73 if distal else 0.94
                part.c[:, :3] *= 1.0 + 0.24 * smooth(0, 0.9, part.n[:, 0])[:, None]
                self.both(part)
            # Burnished knuckle plates, seated into the back of each finger.
            pad = w + vec(0.019, -0.064, z)*k
            self.both(blob(pad, vec(0.012, 0.021, radius*0.88)*k, srgb("#49372e"),
                           HUSK, "hand_r", 10, 6))
        thumb = [vec(-0.010, -0.025, -0.035), vec(-0.019, -0.054, -0.061),
                 vec(-0.024, -0.086, -0.066), vec(-0.036, -0.110, -0.052)]
        self.both(sweep([w + p*k for p in thumb], np.array([0.023, 0.022, 0.018, 0.014])*k,
                        self.shell, self.kind, "thumb_r", sides=10))

    def _mouth(self):
        super()._mouth()
        for part in self.mouth:
            part.move(t=(0, 0, -0.0025))

    def _mandibles(self):
        """Pip's stout pincers, half as big again; the left one lost its point long ago."""
        root = self.on_head(np.array([0.096]), np.array([-0.111]), 0.002)[0][0]
        way = np.array([(0.004, 0.004, 0.016), (0.004, -0.012, -0.012), (0.004, -0.051, -0.067), (-0.042, -0.039, -0.110)], float)
        for sx, last in ((1, 1.0), (-1, 0.72)):
            t = np.linspace(0, last, 10)
            pts = np.stack([np.interp(t, np.linspace(0, 1, 4), way[:, k]) for k in range(3)], 1)
            rad = np.interp(t, (0, 0.25, 0.55, 0.85, 1), (0.028, 0.031, 0.024, 0.013, 0.0018))
            if last < 1:
                rad[-1] *= 0.55
            m = vec(sx, 1, 1)
            part = sweep([(root + x) * m for x in pts], list(rad), srgb("#392423"), HUSK, "jaw_r" if sx > 0 else "jaw_l", sides=14, up=(1, 0, 0), squash=(1.0, 0.86))
            reach = np.repeat(np.concatenate([[0] * 3, t, [last] * 3]), 15)
            part.c[:, :3] = mix(part.c[:, :3], srgb("#e1ae63"), smooth(0.46, 0.94, reach))
            part.c[:, 3] = 0.8
            self.body.append(part)
        self.both(blob(root + vec(0.003, 0.003, 0.014), vec(0.034, 0.028, 0.025), self.shell * 0.85, self.kind, "head", 18, 11))

    # -- what Pip got from him --------------------------------------------
    def _crest(self):
        """Pip's crest at full growth: a standing plume from brow to nape, chestnut to amber, with a few pale hairs."""
        rng = np.random.default_rng(77)
        f, out, t = self.head_sdf(False), [], np.linspace(0, 1, 11)
        for s in np.linspace(0, 1, 13):
            half, ln, rise = 0.038 + 0.037 * np.sin(np.pi * s), 0.234 + 0.150 * np.sin(np.pi * min(s * 1.15, 1)), 1.0 - 0.62 * s
            n = 11
            x = np.linspace(-1, 1, n) * half + rng.normal(0, 0.002, n)
            # A vertical ray at the nape can miss the skull entirely. Bracket
            # the surface along a fan of rays from inside the crown instead.
            angle = -0.54 + 1.93*s + rng.normal(0, 0.025, n)
            axis = np.stack([np.zeros(n), np.cos(angle), np.sin(angle)], 1)
            centre = self.head_c + np.stack([x, np.zeros(n), np.zeros(n)], 1)
            lo, hi = np.zeros(n), np.full(n, 0.31)
            assert np.all(f(centre) < 0) and np.all(f(centre + axis*0.31) > 0)
            for _ in range(16):
                mid = 0.5*(lo+hi)
                inside = f(centre + axis*mid[:, None]) < 0
                lo, hi = np.where(inside, mid, lo), np.where(inside, hi, mid)
            p = centre + axis*lo[:, None]
            assert np.max(np.abs(f(p))) < 0.001
            for k in range(n):
                u = x[k] / half
                long = ln * (1 - 0.22 * abs(u)) * rng.uniform(0.84, 1.10)
                d = vec(0.20 * u + rng.normal(0, 0.04), rise + rng.normal(0, 0.04), 0.32 + 0.84 * s)
                d /= np.linalg.norm(d)
                path = p[k] - d * 0.006 + np.outer(t * long, d) + np.outer(t ** 2 * long, vec(0.04 * u, -0.38 * rise - 0.16 * s, 0.40 + 1.0 * s**2))
                # Gather adjacent hairs and let their tips curl down over the nape.
                lock = round(u * 2.0) / 2.0
                path[:, 0] += (lock-u)*0.08*t + 0.036*np.sin(4*t + lock*3)*t
                path[:, 1] += long * (0.72*t*(1-t) + 0.15*(1-s)*t - 1.10*s*t**3)
                thick = rng.uniform(0.013, 0.016)
                part = sweep(list(path), list(thick * (1 - t ** 1.9) + 0.0005), srgb("#1b1513"), HUSK, "head", sides=6, caps=False)
                v = part.suv[:, 1] / part.suv[:, 1].max()
                shade = rng.uniform(0.8, 1.25)
                tip = srgb("#d9c9a8") if rng.random() < 0.07 else srgb("#df7423") * shade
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
        parts = knit(p, a, o, 0.042 * lump, 0.030 * lump, 7, yarn * 1.2, YELLOW, lambda v: [("chest", np.ones(len(v)))], seed=5, skip=lambda a, v: np.sin(a) < 0.05, fly=12, sides=4)
        pts = [(-0.035, 1.175, 0.128), (-0.060, 1.195, 0.230), (-0.080, 1.110, 0.325), (-0.153, 0.95, 0.380), (-0.234, 0.77, 0.430), (-0.287, 0.61, 0.475), (-0.348, 0.50, 0.483)]
        p, a, o = path_frames(pts, (-0.25, 0.05, 1))
        n, ts = 5, np.linspace(0.24, 0.86, 5)
        names = ["tail1_%d" % (i + 1) for i in range(n)]
        for i in range(n):
            self.bone(names[i], names[i - 1] if i else "chest", p[int(ts[i] * 39)])
        self.spring(names, p[-1], stiff=6.0, drag=3.2, weight=9.0, flutter=6.0)
        weigh = chain_weights(["chest"] + names, np.concatenate([[0.0], ts]))
        wide = 0.050 * (0.91 + 0.13 * np.sin(np.linspace(0, 2.6, 40)) + 0.048 * np.sin(np.linspace(0, 15, 40)))
        parts += knit(p, a, o, wide, np.full(40, 0.0125), 7, yarn * 1.24, YELLOW, weigh, seed=15, fly=28, ragged=0.06, sides=4)
        # Close the intact edge beneath two rows of transverse stitches.
        for j in (-2, -1):
            seam = p[j] + np.outer(np.linspace(-wide[j], wide[j], 9), a[j]) + 0.012*o[j]
            parts.append(sweep(seam, [0.005]*9, YELLOW, YARN, names[-1], sides=6))
        m = 14
        root = p[-1] + a[-1] * (np.linspace(-1, 1, m) * wide[-1] * 0.95)[:, None]
        parts.append(tassel(root, p[-1] - p[-4], m, 0.029, yarn * 0.60, YELLOW * 1.05, [(names[-1], np.ones(m))], 4))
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
                d = np.minimum(d, np.maximum.reduce([shell, y - hi, lo + rag - y, front, np.abs(p[:, 0]) - 0.181 + 0.014 * i]))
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
        self.body.append(sculpt(lames, vec(-0.21, 0.82, -0.184), vec(0.21, 1.19, 0.06), 0.0048, 8500, col, WOOD, weights, ao=0.02))
        # One cord laces the lames together down his left side, crossing at each lap.
        for flip in (1, -1):
            y = np.linspace(1.045, 0.888, 26)
            wob = np.sin(np.linspace(0, 4 * np.pi, 26)) * 0.115 * flip
            q, _ = self.around(-0.52 + wob, y, 0.033 + 0.003 * flip)
            self.body.append(rope(q, 0.0052, TWINE, "chest", step=0.01))
        # Pale bast stitches bridge a crack beside the breastplate lacing.
        for j in range(5):
            h = 1.096 - 0.029*j
            arc = np.linspace(0.18, 0.48, 6) + 0.022*j
            q, d = self.around(arc, np.linspace(h, h-0.013, 6), 0.030)
            q += d*np.array([-0.015, 0.001, 0.006, 0.006, 0.001, -0.015])[:, None]
            self.body.append(sweep(q, [0.0041]*6, CREAM, CLOTH, "chest", sides=6))
        # Crossed bark harness with a loop of twine over the crossing.
        for sign in (-1, 1):
            def strap(u, v, sign=sign):
                arc = np.pi + sign*(u-0.5)*2.81
                return self.around(arc, 1.10 - 0.162*u + 0.053*(v-0.5), 0.019+sign*0.005)[0]
            self.body.append(sheet(strap, 28, 5, 0.011,
                lambda uv: mix(np.tile(BARK*1.55, (len(uv), 1)), TWINE,
                               smooth(0.30, 0.50, abs(uv[:, 1]-0.5))), WOOD, "chest"))
            for u in np.linspace(0.17, 0.79, 6):
                seam = strap(u + np.linspace(-0.012, 0.012, 4), np.linspace(0.20, 0.43, 4))
                seam[:, 2] += [0, 0.013, 0.013, 0]
                self.body.append(sweep(seam, [0.0036]*4, CREAM, CLOTH, "chest", sides=5))
            line = np.linspace(0, 1, 8)
            path = strap(0.43 + 0.14*line, line)
            path[:, 2] += 0.012*np.sin(np.pi*line)
            self.body.append(rope(path, 0.005, CREAM, "chest", plies=2, sides=4))
        phi = np.linspace(0, 2 * np.pi, 50)
        for i, y in enumerate((0.886, 0.866)):
            q, _ = self.around(phi, np.full(50, y) + 0.004 * np.sin(phi * 2 + i), 0.030)
            self.body.append(rope(q, 0.0105, srgb("#8d6a3f"), "hips", seed=i))

    def _pauldrons(self):
        """Three lapped husks on each shoulder; Pip will own one like them."""
        sh, el = self.pos("arm1_r"), self.pos("arm2_r")
        for i, (off, r, bone) in enumerate((((0.067, 0.041, 0), (0.153, 0.091, 0.158), "chest"), ((0.080, -0.042, 0), (0.138, 0.067, 0.146), "arm1_r"), ((0.067, -0.118, 0), (0.115, 0.056, 0.129), "arm1_r"))):
            up = vec(0.60 + 0.16 * i, 0.80 - 0.22 * i, 0)
            self.both(husk(sh + vec(*off), r, frame(up / np.linalg.norm(up), vec(0.80 - 0.25 * i, -0.60 - 0.2 * i, 0)), CREAM * (1.0 - 0.24 * i), HUSK_D, bone, ridges=9, point=0.30, tris=(1700, 1250, 950)[i], hollow=False))
        # Back-swept spurs left on the outer edges of the seed cases.
        for j in range(3):
            root = sh + vec(0.136 - 0.021*j, 0.066 - 0.071*j, -0.046)
            tip = vec(0.122 - 0.018*j, 0.104 - 0.029*j, 0.098)
            spur = sweep([root, root + tip * 0.48 + vec(0, 0.016, 0), root + tip],
                         [0.048, 0.030, 0.002], HUSK_D, HUSK, "chest" if j == 0 else "arm1_r", sides=10)
            spur.c[:, :3] = mix(spur.c[:, :3], srgb("#e5ac59"), smooth(0.018, 0.102, spur.v[:, 0]-root[0]))
            self.both(spur)
        for part in wrap(sh + (el - sh) * 0.78, sh + (el - sh) * 0.88, 0.0190, 0.0190, 3, 0.004, TWINE, "arm1_r", seed=9, spill=False):
            self.both(part)

    def _greaves(self):
        for bone, end, r, sz, n in (("arm2_r", "hand_r", 0.026, (0.042, 0.029, 0.068), vec(1, 0, 0)), ("leg2_r", "foot_r", 0.018, (0.052, 0.041, 0.152), vec(0.25, 0, -1))):
            a, b = self.pos(bone), self.pos(end)
            n = n / np.linalg.norm(n)
            self.both(husk(a + (b - a) * 0.44 + n * r, sz, frame(n, (b - a) / np.linalg.norm(b - a)), CREAM * 0.92, HUSK_D, bone, ridges=7, point=0.25, tris=930, hollow=False))
            for t in (0.24, 0.63):
                for part in wrap(a + (b - a) * (t - 0.02), a + (b - a) * (t + 0.05), 0.038 if bone[0] == "a" else 0.047, 0.036 if bone[0] == "a" else 0.043, 3, 0.0048, TWINE, bone, seed=6, spill=False):
                    self.both(part)

    def _glaive(self):
        """A rose thorn as long as his forearm, bound to a peeled hazel twig."""
        from costume import stick, in_hand
        y0, y1 = -1.12, 0.56
        parts = [stick([(0.006, y0, 0), (-0.018, -0.5, 0.004), (0.004, 0.1, 0), (0, y1, 0)], [0.022, 0.028, 0.030, 0.027], 2400, srgb("#c49a68"), srgb("#7a5232"), "hand_r", [], knots=[((0.021, -0.55, -0.003), 0.021), ((-0.025, -0.83, 0.014), 0.016), ((-0.022, 0.30, 0), 0.015)], seed=8, step=0.0068)]

        def thorn(p):
            q = p - vec(0, y1 - 0.02, 0)
            t = np.clip(q[:, 1] / 0.40, 0, 1)
            z = q[:, 2] + 0.224 * t ** 2 - 0.018       # sweeps forward to its point
            w, h = 0.032 * (1 - t) ** 0.8 + 0.001, 0.117 * (1 - t) ** 0.67 + 0.002
            d = (np.sqrt((q[:, 0] / w) ** 2 + (z / h) ** 2) - 1) * w * 0.75
            return np.maximum.reduce([d, -q[:, 1], q[:, 1] - 0.40])

        def red(p, n):
            t = np.clip((p[:, 1] - y1) / 0.38, 0, 1)
            c = mix(np.tile(srgb("#872d17"), (len(p), 1)), srgb("#d8b27c"), smooth(0.55, 1.0, t))
            ridge = np.exp(-((p[:, 2] + 0.224*t*t - 0.018)/0.008)**2)
            c = mix(c, srgb("#d49565"), 0.56 * ridge)
            c = mix(c, BARK, 0.88 * smooth(0.24, 0, t))
            return c * (1 + 0.29 * noise(p * [1, 0.3, 1], 40, 2))[:, None]
        parts.append(sculpt(thorn, vec(-0.05, y1 - 0.04, -0.24), vec(0.05, y1 + 0.40, 0.158), 0.0052, 2200, red, GLOSS, "hand_r", ao=0.02))
        parts += wrap(vec(0, y1 - 0.13, 0), vec(0, y1 + 0.025, 0), 0.0325, 0.0390, 8, 0.0100, TWINE, "hand_r", seed=3)
        # Stop the bindings at the edges of the fist.
        for start in (-0.126, 0.065):
            t = np.linspace(0, 1, 44)
            angle = 6*np.pi*t
            binding = np.stack([0.003+0.032*np.cos(angle), start+0.054*t+0.002*np.sin(9*t),
                                0.031*np.sin(angle)], 1)
            parts.append(rope(binding, 0.008, srgb("#875029"), "hand_r", plies=2, sides=4, step=0.010))
            parts.append(rope([binding[-1], binding[-1]+[-0.004, -0.013, -0.023],
                               binding[-1]+[-0.009, -0.051, -0.027]], 0.007, TWINE, "hand_r", plies=2))
        in_hand(self, parts)


# Crow's feet (both sides, shallow) and one healed cut through his right brow.
MARKS = [(vec(0.142, 0.012, -0.118), vec(0.172, 0.030, -0.078), 0.0026), (vec(0.146, -0.004, -0.114), vec(0.180, -0.002, -0.070), 0.0026), (vec(0.142, -0.020, -0.114), vec(0.170, -0.034, -0.076), 0.0024),
         (vec(0.066, 0.098, -0.150), vec(0.106, 0.030, -0.150), 0.0065)]
