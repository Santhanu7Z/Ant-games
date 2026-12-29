"""Moss: russet felt, broad and low; side whiskers, a cloak and cowl of living moss, an acorn pack."""
import numpy as np
from sculpt import *
from body import Body, spec
from craft import *

GREEN, DEEP, YOUNG, GOLD = srgb("#4d6a24"), srgb("#2c4018"), srgb("#8fae3a"), srgb("#a8a040")
HIDE, HIDE_D, ACORN, CUP = srgb("#7a4a28"), srgb("#4a2a16"), srgb("#a8662c"), srgb("#6a4526")
RUST, SEED = srgb("#5c2210"), srgb("#d2a95a")


class Moss(Body):
    skin = "scout"
    style = dict(scout=True, low="folded", left="relaxed", idle_len=4.4, lean=6, energy=0.65, stride=0.84, tempo=0.88, sway=1.7, bob=0.8, width=0.040, toe=12, stoop=3,
                 stand={"+hips": (-0.012, -0.034, 0), "+hips_r": (0, 5, 3), "+chest": (3, -6, -2), "+head": (-2, 6, -5),
                        "arm_r": (0.34, -0.66, -0.20), "arm_r_f": (-0.10, -0.90, -0.45), "arm_l": (0.40, -0.62, -0.24), "arm_l_f": (-0.20, -0.80, -0.60),
                        "low_r": (-0.02, -0.22, -0.74), "low_l": (0.03, -0.52, -0.64),
                        "low_r_f": (-0.82, -0.26, -0.28), "low_l_f": (-0.70, 0.20, -0.41),
                        "grip_r": 0.45, "grip_l": 0.50, "foot_r": (0.064, 0, 0.057), "foot_l": (0.054, 0, -0.032), "foot_r_a": (0, -14)})

    def __init__(self):
        super().__init__(spec(scale=1.500, detail=0.62, torso_tris=9000, head_tris=12000, head_pad=0.10, nose=True,
            head_y=1.255, head_r=(0.241, 0.145, 0.186), muzzle=(0.0, -0.052, -0.046, 0.176, 0.098, 0.158),
            thorax_y=0.930, thorax_r=(0.150, 0.150, 0.118), waist=0.040, shoulder=(0.146, 0.990, 0.004), shoulder2=(0.122, 0.880, -0.004),
            gaster_c=(0.0, 0.690, 0.135), gaster_r=(0.150, 0.146, 0.230), gaster_tilt=-0.18,
            hip=(0.088, 0.690, -0.006), leg=(0.312, 0.300), arm=(0.206, 0.198), arm2=(0.158, 0.154), hand=1.26, foot=1.20,
            worn="#a96339", setae=False,
            plates=dict(arm1=((0, 0.0230), (0.12, 0.0310), (0.38, 0.0370), (0.68, 0.0250), (0.84, 0.0200), (0.93, 0.0300), (1, 0.0250)),
                        arm2=((0, 0.0195), (0.08, 0.0250), (0.28, 0.0380), (0.60, 0.0270), (1, 0.0200)),
                        leg1=((0, 0.0310), (0.10, 0.0460), (0.34, 0.0680), (0.68, 0.0490), (0.84, 0.0370), (0.93, 0.0390), (1, 0.0310)),
                        leg2=((0, 0.0260), (0.07, 0.0390), (0.24, 0.0520), (0.55, 0.0390), (0.82, 0.0220), (1, 0.0220))),
            eye=dict(x=0.098, y=0.006, r=0.132, a=0.068, up=0.047, dn=0.035, slant=-0.03, iris="#8a9c3e", lid=0.22, scowl=-0.02, iris_size=0.052, socket="#6a2c14", rim_shade=0.60),
            brow=dict(r=0.012, len=0.056, y=0.061, drop=0.018, tilt=0.010, col="#5c2210", bristle=True),
            mouth=dict(y=-0.076, w=0.070, curve=0.017, smirk=0.010, lip=0.0045, lip_col="#7a3d22"),
            antenna=(0.105, 0.140, 0.140), ant_dir=((0.42, 1, 0.10), (0.85, 0.75, 0.30), (0.90, -0.25, 0.10)), ant_r=1.10,
            shell="#74381e", face="#924b28", dark="#4a2012", accent="#8fae3a"))
        # Short, worn cutters flank his smile. They ride the cheek shell
        # so the existing facial and seating skeleton stays unchanged.
        root = self.on_head(np.array([0.097]), np.array([-0.089]), 0.001)[0][0]
        path = [root + vec(*offset) for offset in ((0, 0, 0.010), (0.004, -0.012, -0.016),
                (0.0, -0.026, -0.039), (-0.012, -0.035, -0.052), (-0.028, -0.036, -0.059))]
        jaw = sweep(path, [0.021, 0.022, 0.015, 0.009, 0.002], srgb("#512513"), HUSK, "head", sides=12)
        jaw.c[:, :3] = mix(jaw.c[:, :3], srgb("#d19556"), smooth(0.030, 0.062, root[2]-jaw.v[:, 2]))
        self.both(jaw)
        self.both(blob(root + vec(0, 0.003, 0.010), vec(0.027, 0.025, 0.019),
                       self.shell * 1.13, SHELL, "head", 12, 7))
        self._nap()
        self.whiskers = self._whiskers() + self._forelock()
        self.cape = []
        self._cowl()
        self._cloak()
        self._pack()
        self._kit()

    # -- sculpt ----------------------------------------------------------
    def chest_sdf(self, grow=0.0):
        ny, head = self.neck_y, self.pos("head")

        def f(p):
            q = p.copy()
            q[:, 0] = np.abs(q[:, 0])
            d = ellipsoid(q, vec(0, 0.965, 0.002), vec(0.150, 0.092, 0.112) + grow)
            d = union(d, ellipsoid(q, vec(0.130, 0.992, 0.004), vec(0.052, 0.050, 0.056) + grow), 0.028)
            d = union(d, ellipsoid(q, vec(0, 0.835, -0.006), vec(0.116, 0.108, 0.092) + grow), 0.045)
            return union(d, capsule(p, vec(0, ny - 0.05, 0), head + [0, 0.02, 0], 0.050 + grow, 0.046 + grow), 0.030)
        return f

    def torso_sdf(self):
        chest, gc, tilt = self.chest_sdf(), vec(*self.s["gaster_c"]), rot((1, 0, 0), self.s["gaster_tilt"])

        def f(p):
            d = chest(p)
            for y in (0.880, 0.838, 0.796):
                d = groove(d, np.where(p[:, 1] < 0.92, p[:, 1] - y + 0.22 * np.abs(p[:, 0]), 1), 0.0055, 0.007)
            d = groove(d, np.where((p[:, 2] < 0) & (p[:, 1] > 0.88), np.abs(p[:, 0]), 1), 0.0060, 0.009)
            g = (p - gc) @ tilt
            e = ellipsoid(g, vec(0, 0, 0.02), vec(0.146, 0.140, 0.215))
            for z in (-0.060, 0.010, 0.080, 0.146):
                e = groove(e, g[:, 2] - z, 0.0065, 0.0070) - 0.0050 * np.exp(-((g[:, 2] - z - 0.017) / 0.011) ** 2)
            return union(union(d, ellipsoid(p, vec(0, 0.745, 0.030), vec(0.058, 0.040, 0.054)), 0.018), e, 0.018)
        return f

    def head_sdf(self, carve=True):
        base, c = super().head_sdf(carve), self.head_c

        def f(p):
            q = p - c
            a = np.abs(q * [1, 0, 0]) + q * [0, 1, 1]
            d = base(p)
            # Flat crown, full jowls, a heavy ridge over the eyes: a bulldog's kindness.
            d = -union(-d, -(q[:, 1] - 0.155), 0.020)
            d = union(d, ellipsoid(a, vec(0.142, -0.056, -0.066), vec(0.066, 0.056, 0.076)), 0.040)
            d = union(d, capsule(a, vec(0.036, 0.062, -0.166), vec(0.156, 0.052, -0.108), 0.012, 0.009), 0.030)
            d = groove(d, np.where(q[:, 1] > 0.05, np.abs(q[:, 0]), 1), 0.0030, 0.006)
            d = groove(d, q[:, 2] - 0.050 + 0.25 * q[:, 1], 0.0050, 0.006)
            # A boxer's nick out of the crown, long healed.
            return cut(d, capsule(q, vec(-0.150, 0.150, -0.080), vec(-0.110, 0.110, -0.150), 0.016, 0.012), 0.010)
        return f

    def _drop(self, f, p, axis=1, sign=-1, n=60):
        for _ in range(n):
            p[:, axis] += sign * np.clip(f(p), -0.02, 0.03) * 0.8
        return p

    def plated(self, a, b, prof, bone, spines=(), deep=1.12):
        if bone.startswith("leg"):
            # Round the knee and shin while retaining a narrow hinge.
            t, r = np.array(prof).T
            u = np.linspace(0, 1, 13)
            radii = np.interp(u, t, r)
            radii[1:-1] = np.convolve(radii, [0.25, 0.50, 0.25], mode="valid")
            prof = list(zip(u, radii))
        super().plated(a, b, prof, bone, spines, deep)

    def _nap(self):
        """A few short, bent fibres along each cheek catch the rim light."""
        rng = np.random.default_rng(174)
        count = 106
        x = rng.uniform(0.054, 0.170, count)
        y = rng.uniform(-0.094, -0.051, count)
        p, n = self.on_head(x, y, -0.001)
        d = n + rng.normal(0, 0.48, n.shape) + [0.32, -0.62, 0]
        d /= np.linalg.norm(d, axis=1, keepdims=True)
        tip = p + d*rng.uniform(0.003, 0.008, (count, 1))
        paths = np.stack([p, (p+tip)*0.5 + n*0.002, tip], axis=1)
        colour = mix(np.tile(self.shell, (count, 1)), srgb("#df8941"), rng.uniform(0.06, 0.37, count))
        nap = strands(paths, [0.0013, 0.0010, 0.00012], n, colour, [("head", np.ones(count))], 3)
        nap.kind = SHELL
        self.both(nap)

    def _forelock(self):
        """Wind-combed russet locks under the living hood, swept off the eyes."""
        rng = np.random.default_rng(37)
        locks = []
        t = np.linspace(0, 1, 8)
        # Root in the front slope of the skull, ahead of both antennae.
        for row in range(4):
            # Stagger the roots in small fans, with shell visible between them.
            groups = np.repeat([-0.89, -0.52, -0.27, 0.04, 0.34, 0.66, 0.90], [2, 3, 3, 4, 3, 2, 2])
            if row == 3:
                groups = np.linspace(-1, 1, 15)
            u = groups + rng.uniform(-0.082, 0.082, len(groups))
            x = 0.174*u
            y = 0.119 + 0.005*row - 0.031*u**2 + rng.uniform(-0.006, 0.006, len(u))
            roots, normals = self.on_head(x, y, -0.008)
            for v, root, normal in zip(u, roots, normals):
                sweep_side = 0.73 + 0.44*np.sin(12*v) - 1.25*v
                length = rng.uniform(0.88, 1.10)
                lift = (0.091 + 0.015*row) * (1 - 0.74*v*v)
                arc = np.outer(t, vec(0.060*sweep_side, lift, -0.046))
                arc += np.outer(t*t, vec(-0.015*v, -0.040 - 0.024*v*v, 0.033))
                arc += np.outer(np.sin(t*np.pi), normal*0.016)
                path = root + arc*length
                radius = rng.uniform(0.0056, 0.0096) * (1 - t**1.48) + 0.0007
                radius *= (0.17 + 0.83*smooth(0.0, 0.31, t)) * (0.57 if row == 3 else 1.0)
                part = sweep(path, radius, RUST, HUSK, "head", sides=5, caps=False)
                h = part.suv[:, 1] / part.suv[:, 1].max()
                dye = srgb("#913f1c") * rng.uniform(0.75, 1.18)
                part.c[:, :3] = mix(part.c[:, :3], dye, smooth(0.18, 0.96, h))
                part.c[:, 3] = 0.46 + 0.54*smooth(0.04, 0.65, h)
                locks.append(part)
                if row == 1 and abs(v) < 0.6:
                    # Fine satellite setae share a root but splay at the tips.
                    tip = vec(0.008*np.cos(v*17), 0.011*np.sin(v*13), -0.013)
                    fine = path + np.outer(t, tip) + np.outer(np.sin(np.pi*t), normal*0.009)
                    locks.append(sweep(fine, radius*0.48, dye*0.78, HUSK, "head", sides=4, caps=False))
        return locks

    def _whiskers(self):
        """Thick russet setae from the cheek to the jaw, combed down and out, with threads of moss caught in them."""
        rng, f, t, out = np.random.default_rng(12), self.head_sdf(False), np.linspace(0, 1, 8), []
        for side in (1, -1):
            for row in range(6):
                s = row / 5
                for k in range(8):
                    u = k / 7
                    y = 0.012 - 0.112 * s + rng.normal(0, 0.003)
                    z = -0.098 + 0.012 * s + 0.070 * u - 0.030 * s * (1 - u) + rng.normal(0, 0.003)
                    p = np.array([[side * 0.42, self.head_c[1] + y, self.head_c[2] + z]])
                    p = self._drop(f, p, 0, -side)[0]
                    ln = (0.036 + 0.058 * np.sin(np.pi * (0.18 + 0.62 * s))) * rng.uniform(0.54, 1.24)
                    d = vec(side * (0.80 - 0.30 * s), -0.62 - 0.25 * s, 0.16 - 0.30 * (1 - u))
                    d /= np.linalg.norm(d)
                    path = p - d * 0.006 + np.outer(t * ln, d) + np.outer(t ** 2 * ln, vec(-side * (0.24 + 0.37*s + 0.19*np.cos(k*4)), -0.38, -0.28))
                    part = sweep(list(path), list(rng.uniform(0.0055, 0.0091) * (1 - t ** 1.7) * (0.35 + 0.65*smooth(0, 0.30, t)) + 0.0005), RUST, HUSK, "head", sides=5, caps=False)
                    v = part.suv[:, 1] / part.suv[:, 1].max()
                    part.c[:, :3] = mix(np.tile(RUST, (len(v), 1)), srgb("#aa5226") * rng.uniform(0.8, 1.2), smooth(0.25, 1.0, v) * 0.85)
                    part.c[:, 3] = 0.5 + 0.5 * smooth(0, 0.35, v)
                    out.append(part)
            for k in range(4):
                p = self._drop(f, np.array([[side * 0.42, self.head_c[1] - 0.02 - 0.021 * k, self.head_c[2] - 0.075 + 0.010 * (k % 3)]]), 0, -side)[0]
                out.append(self._sprig(p + vec(side * 0.029, -0.022, -0.024), vec(side * 0.4, -1, rng.uniform(-0.3, 0.3)), 0.046, rng, "head"))
        return out

    # -- moss ------------------------------------------------------------
    def _sprig(self, o, d, ln, rng, bone):
        """One stem of feather moss."""
        d = d / np.linalg.norm(d)
        x = np.cross(d, rng.normal(0, 1, 3))
        x /= np.linalg.norm(x)
        paths = [np.stack([o + d * ln * k for k in (0, 0.35, 0.7, 1.0)])]
        for i in range(8):
            s = (i + 1) / 10
            w = x * (1 if i % 2 else -1) * ln * 0.42 * (1 - 0.6 * s)
            b = o + d * ln * s
            paths.append(np.stack([b, b + w * 0.4 + d * ln * 0.07, b + w * 0.8 + d * ln * 0.13, b + w + d * ln * 0.16]))
        part = strands(np.stack(paths), np.array([1.0, 0.9, 0.65, 0.15]) * ln * 0.050, np.tile(np.cross(d, x), (9, 1)), np.tile(mix(GREEN, YOUNG, rng.uniform(0.3, 0.9)), (9, 1)), [(bone, np.ones(9))], 4)
        part.kind = FUZZ
        return part

    def _fleece(self, part, fn, count, seed, bone, length=0.026):
        """Clothe a moss surface in short leafy shoots, longer and lighter on the cushions."""
        rng = np.random.default_rng(seed)
        tri = part.v[part.f]
        area = np.linalg.norm(np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]), axis=1)
        # Grow the shoots on the exposed face of the moss. The inner
        # lining lies against shell and needs no inward-pointing stems.
        centres = tri.mean(axis=1)
        outward = gradient(fn, centres)
        radial = centres - (self.head_c if isinstance(bone, str) else vec(0, 0.91, 0))
        area[np.sum(radial * outward, axis=1) < 0] = 0
        # Bare channels between cushions frame the longer yellow tips.
        patch = noise(centres, 10, seed)
        area *= 0.22 + smooth(-0.25, 0.35, patch)
        pick = rng.choice(len(area), count, p=area / area.sum())
        w = rng.dirichlet((1, 1, 1), count)
        o = (tri[pick] * w[:, :, None]).sum(1)
        n = gradient(fn, o)
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        d = n + rng.normal(0, 0.45, (count, 3)) + [0, -0.35, 0]
        d /= np.linalg.norm(d, axis=1, keepdims=True)
        k = 0.5 + 0.5 * noise(o, 16, 3)
        ln = (length * rng.uniform(0.6, 1.25, count) * (0.6 + 0.7 * np.clip(k, 0, 1)))[:, None]
        path = np.stack([o - n * 0.004, o + d * ln * 0.55, o + d * ln + np.outer(ln[:, 0], (0, -0.22, 0))], 1)
        col = mix(mix(np.tile(DEEP, (count, 1)), GREEN, np.clip(k * 1.6, 0, 1)), YOUNG, smooth(0.55, 1.0, k) * rng.uniform(0.2, 1.0, count))
        col = mix(col, GOLD, smooth(0.25, 0.54, patch[pick]) * rng.uniform(0.2, 0.72, count))
        s = strands(path, np.array([1.1, 1.3, 0.12]) * 0.0044, d[:, [2, 0, 1]], col, [(bone, np.ones(count))] if isinstance(bone, str) else bone(o), 3)
        s.kind = FUZZ
        v = np.tile(np.repeat(np.linspace(0, 1, 3), 4), count)
        s.c[:, 3] = 0.45 + 0.55 * v
        s.c[:, :3] *= (0.75 + 0.45 * v)[:, None]
        return s

    def _tint(self, p, n):
        k = np.clip(0.5 + 0.5 * noise(p, 16, 3), 0, 1)
        cushion = mix(np.tile(DEEP, (len(p), 1)), GREEN, k)
        contact = np.linalg.norm((p - [0, 0.90, 0.478]) / [0.20, 0.23, 0.21], axis=1)
        return cushion * (0.48 + 0.52*smooth(0.62, 1.12, contact))[:, None]

    def _cowl(self):
        """The cowl frames his temples and meets the swept locks above his brow."""
        skull, c = self.head_sdf(False), self.head_c

        def f(p):
            q = p - c
            cushions = 0.023 * noise(p, 12, 3) + 0.006 * noise(p, 34, 7)
            d = skull(p) - 0.040 - cushions
            d = union(d, ellipsoid(q, vec(0, -0.030, 0.130), vec(0.180, 0.150, 0.110)), 0.050) - cushions * 0.3
            # Draw the rim forward over the crown, keeping the lower cheeks open.
            front = -(q[:, 2] + 0.063 * smooth(0.024, 0.138, q[:, 1]) - 0.022 - 0.30 * np.maximum(-q[:, 1], 0) + 0.06 * np.cos(np.arctan2(q[:, 0], q[:, 1] + 0.05) * 1.0) * 0.6 - 0.012 * noise(p, 26, 5))
            d = np.maximum(np.maximum(d, front), -(skull(p) - 0.006))
            return np.maximum(d, -0.205 - q[:, 1]) * 0.8
        lo, hi = c + vec(-0.34, -0.23, -0.15), c + vec(0.34, 0.26, 0.32)
        part = sculpt(f, lo, hi, 0.0085, 3450, self._tint, FUZZ, "head", ao=0.03)
        self.body += [part, self._fleece(part, f, 662, 5, "head")]
        # Two sprouts grow from it, each with a bead of dew.
        for x, z, h, lean in ((0.120, 0.075, 0.100, 0.5), (0.165, 0.110, 0.064, 0.9), (-0.140, 0.095, 0.050, -0.8)):
            o = self._drop(f, np.array([[x, c[1] + 0.35, c[2] + z]]))[0]
            t = np.linspace(0, 1, 7)
            stem = o + np.outer(t * h, (lean * 0.35, 1, 0.1)) + np.outer(t ** 2 * h * 0.3, (lean, 0, 0))
            self.body.append(sweep(list(stem), list(0.0050 - 0.0018 * t), srgb("#b7c96a"), GLOSS, "head", sides=7))
            for s in (1, -1):
                def leaf(u, v, tip=stem[-1], s=s, h=h):
                    w = 0.021 * np.sin(np.pi * np.clip(v * 0.94 + 0.03, 0, 1)) ** 0.7 * (0.6 + 4 * h)
                    L = 0.052 * (0.6 + 4 * h)
                    return tip + np.stack([s * v * L, 0.018 * np.sin(v * 2.4) + 0.004 * (u * 2 - 1) ** 2 * 4, (u * 2 - 1) * w], 1)
                self.body.append(sheet(leaf, 6, 8, 0.0035, lambda uv: mix(np.tile(YOUNG, (len(uv), 1)), srgb("#c6dc78"), np.exp(-((uv[:, 0] - 0.5) / 0.06) ** 2)), LEAF, "head"))
            self.body.append(blob(stem[-1] + vec(0.012, 0.018, -0.006), (0.0085,) * 3, srgb("#cfe8e0"), GLOSS, "head", 12, 8))

    def _cloak(self):
        """A slab of living moss peeled off a stone and thrown round his shoulders, open in front, ragged below."""
        chest, wy = self.chest_sdf(), self.waist_y

        def f(p):
            back = smooth(-0.10, 0.10, p[:, 2])
            cushions = 0.020 * noise(p, 9, 4) + 0.006 * noise(p, 32, 9)
            drop = np.maximum(1.00 - p[:, 1], 0)
            q = p.copy()
            q[:, 0] /= 1 + 0.95 * drop
            # Curve the hanging back over the abdomen, then turn the hem
            # down so the acorn sits proud of the deepest fold.
            flare = 1 + 1.37 * smooth(0.99, 0.78, p[:, 1])
            q[:, 2] /= 1 + (flare - 1) * back
            q[:, 1] = np.maximum(q[:, 1], 0.955)      # below the shoulders it hangs instead of hugging the ribs
            d = np.abs(chest(q) - 0.075) - 0.013 - cushions
            opening = np.where(p[:, 2] < 0.02, 0.060 + 0.34 * np.maximum(1.03 - p[:, 1], 0) - np.abs(p[:, 0]) - 0.010 * noise(p, 24, 6), -1)
            hem = 0.790 - 0.168 * back + 0.030 * np.sin(37*p[:, 0] + 7*p[:, 2]) * back + 0.040 * noise(p * [1, 0, 1], 11, 8) + 0.016 * noise(p * [1, 0, 1], 30, 2)
            return np.maximum.reduce([d, hem - p[:, 1], p[:, 1] - 1.080 - 0.05 * back, opening]) * 0.62

        def weights(v):
            low = smooth(wy + 0.06, wy - 0.08, v[:, 1]) * 0.46
            return [("chest", 1 - low), ("hips", low)]
        part = sculpt(f, vec(-0.40, 0.50, -0.24), vec(0.40, 1.16, 0.56), 0.0095, 6250, self._tint, FUZZ, weights, ao=0.04)
        self.body += [part, self._fleece(part, f, 1180, 8, weights, 0.029)]
        # Fruiting stalks and a few tiny red-capped lichens on the shoulders.
        rng = np.random.default_rng(4)
        for i in range(11):
            a = rng.uniform(-2.2, 2.2)
            o = self._drop(f, np.array([[0.15 * np.sin(a), 1.25, 0.02 + 0.10 * np.cos(a)]]))[0]
            if o[1] < 0.9:
                continue
            h = rng.uniform(0.035, 0.065)
            tip = o + vec(rng.normal(0, 0.012), h, rng.normal(0, 0.012))
            red = i % 4 == 0
            self.body.append(sweep([o, (o + tip) / 2 + vec(0.003, 0, 0), tip], [0.0022, 0.0018, 0.0018], srgb("#a9b98a") if red else srgb("#9a4a24"), LEAF, "chest", sides=5))
            self.body.append(blob(tip, (0.0075, 0.0060, 0.0075) if red else (0.0045, 0.0080, 0.0045), srgb("#b8321c") if red else srgb("#a8742c"), GLOSS, "chest", 9, 6))

    def _pack(self):
        """An acorn, hollowed and strapped on his back; the cup is the lid."""
        o, fr = vec(0, 0.902, 0.478), rot((1, 0, 0), 0.16)

        def nut(p):
            q = p / [0.128, 0.165, 0.116]
            d = (np.linalg.norm(q, axis=1) - 1) * 0.112
            return union(d, capsule(p, vec(0, -0.155, 0), vec(0, -0.186, 0), 0.012, 0.003), 0.016) - 0.0005 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 34)

        def skin(p, n):
            a = np.arctan2(p[:, 0], p[:, 2])
            c = mix(np.tile(ACORN, (len(p), 1)), srgb("#6e3a16"), 0.35 + 0.11 * np.sin(a * 13 + 4 * noise(p, (13, 6, 13), 2)))
            c = mix(c, srgb("#d8a868"), smooth(0.25, 0.55, noise(p, (50, 16, 50), 5)) * 0.44)
            return mix(c, srgb("#d9b98a"), smooth(-0.11, -0.16, p[:, 1]) * 0.6)
        shell = sculpt(nut, vec(-0.15, -0.21, -0.14), vec(0.15, 0.19, 0.14), 0.0075, 2400, skin, HUSK, "chest", ao=0.02).move(fr, o)
        # Sample the pack grain in character space after mounting the acorn.
        shell.rest, shell.rest_n = shell.v.copy(), shell.n.copy()
        self.body.append(shell)

        def cup(p):
            q = p - vec(0, 0.062, 0)
            d = np.maximum((np.linalg.norm(q / [0.146, 0.112, 0.134], axis=1) - 1) * 0.112, -q[:, 1] - 0.008)
            a = np.arctan2(q[:, 0], q[:, 2])
            row = q[:, 1] / 0.028
            k = np.floor(row)
            u = (a * 18 / (2 * np.pi) + 0.5 * (k % 2)) % 1 - 0.5
            s = row - k
            return d - 0.013 * (1 - s**1.6) * np.clip(1 - (np.abs(u) * 2) ** 2.4 * 0.8, 0, 1)

        def bark(p, n):
            return mix(np.tile(CUP, (len(p), 1)), srgb("#a07a4a"), smooth(0.0, 0.8, noise(p, 60, 3)) * 0.6 + 0.2 * smooth(0, 1, n[:, 1]))
        self.body.append(sculpt(cup, vec(-0.17, 0.03, -0.16), vec(0.17, 0.20, 0.16), 0.0062, 3950, bark, WOOD, "chest", ao=0.02).move(fr, o))
        top = o + fr @ vec(0, 0.168, 0)
        self.body.append(sweep([top, top + vec(0.006, 0.030, 0.008), top + vec(0.022, 0.056, 0.010)], [0.0165, 0.0125, 0.0150], srgb("#6e4a28"), WOOD, "chest", sides=9))
        # Straps, and a coil of rope hung from the cup.
        for x in (0.078, -0.078):
            self.body.append(rope([o + vec(x, 0.060, -0.10), vec(x * 1.22, 1.030, 0.232), vec(x * 1.25, 1.085, 0.075), vec(x * 1.42, 1.062, -0.035), vec(x * 1.32, 0.960, -0.150), vec(x * 1.22, 0.860, -0.142)], 0.0110, HIDE, "chest", plies=3))
        t = np.linspace(0, 2 * np.pi * 4, 90)
        hang = o + vec(0.142, -0.010, 0.082)
        coil = hang + np.stack([0.010 * np.sin(t * 0.7) + 0.0065 * t / 8, 0.066 * np.cos(t) * (1 + 0.03 * np.sin(t * 0.31)), 0.056 * np.sin(t)], 1)
        coil = hang + (coil-hang) @ rot((0, 1, 0), -0.92).T
        tie = [o+vec(0.105, 0.087, 0.058), hang+vec(-0.021, 0.067, 0.009),
               hang+vec(0.005, 0.032, 0.022), hang+vec(0.027, 0.046, 0.018), coil[0]]
        self.body.append(rope(tie, 0.010, HIDE_D, "chest", plies=2, step=0.013))
        knot = hang + vec(0.011, 0.052, 0.018)
        self.body.append(blob(knot, (0.020, 0.015, 0.017), HIDE, CLOTH, "chest", 10, 6))
        self.body.append(rope([knot, knot + vec(0.019, -0.028, 0.011),
                               knot + vec(0.012, -0.061, 0.024)], 0.006, HIDE, "chest", plies=2))
        self.body.append(rope(coil, 0.0085, srgb("#c4a468"), "chest", plies=3, step=0.012))

    def _kit(self):
        """Grass seeds for a bandolier, a belt, wrapped knuckles from the boxing ring."""
        chest = self.chest_sdf()
        t = np.linspace(0, 1, 40)
        # Cast radially from inside the torso. Parallel rays at the narrow
        # waist can miss the shell and send the strap through the pack.
        angle = -1.02 + 2.10*t
        radial = np.stack([np.sin(angle), np.zeros_like(t), -np.cos(angle)], 1)
        centre = np.stack([np.zeros_like(t), 1.030 - 0.215*t, np.zeros_like(t)], 1)
        lo, hi = np.zeros_like(t), np.full_like(t, 0.32)
        for _ in range(18):
            mid = (lo + hi) * 0.5
            inside = chest(centre + radial*mid[:, None]) < 0.018
            lo, hi = np.where(inside, mid, lo), np.where(inside, hi, mid)
        line = centre + radial*hi[:, None]
        assert np.max(np.abs(chest(line) - 0.018)) < 0.001, "Bandolier missed torso"
        self.body.append(sweep(list(line), [0.0190] * 40, HIDE_D, CLOTH, "chest", sides=9, up=(0, 0, 1), squash=(1.3, 0.42)))
        for i in range(9):
            p = line[4 + i * 4]
            d = vec(0.32 + 0.12*(i % 3), 0.81 + 0.09*np.sin(i), -0.09)
            t = np.linspace(-1, 1, 7)
            grain = p + np.outer(t*(0.034 + 0.009*np.sin(i*2)), d)
            grain[:, 2] -= 0.014 + 0.006*(1-t*t)
            width = (0.013 + 0.002*np.cos(i*3)) * (1 - 0.20*t) * (1 - 0.94*t*t)**0.62
            kernel = sweep(grain, width, SEED*(0.55 + 0.09*(i % 3)), HUSK, "chest", sides=8)
            kernel.c[:, :3] *= (0.72 + 0.35*abs(kernel.n[:, 0]))[:, None]
            # A dark longitudinal furrow and worn margins on each husk.
            along = (kernel.v - p) @ d
            cross = (kernel.v - p) @ vec(d[1], -d[0], 0)
            groove = np.exp(-((cross - 0.002*np.sin(95*along+i))/0.0038)**2)
            kernel.c[:, :3] *= (1 - 0.67*groove)[:, None]
            kernel.c[:, 3] = 0.64 + 0.36*smooth(-0.019, 0.018, along)
            self.body.append(kernel)
            self.body.append(sweep([p + vec(-0.017, 0.006, -0.012), p + vec(0, 0, -0.040), p + vec(0.017, -0.006, -0.012)], [0.0036] * 3, HIDE, CLOTH, "chest", sides=6))
        phi = np.linspace(0, 2 * np.pi, 50)
        ring = np.stack([np.sin(phi) * 0.3, np.full(50, 0.792), -np.cos(phi) * 0.3], 1)
        d = np.stack([np.sin(phi), np.zeros(50), -np.cos(phi)], 1)
        for _ in range(70):
            ring = ring - d * np.clip(chest(ring) - 0.012, -0.02, 0.03)[:, None] * 0.8
        self.body.append(rope(ring, 0.0135, HIDE, "hips", plies=3))
        for side in ("_r", "_l"):
            a, b = self.pos("arm2" + side), self.pos("hand" + side)
            self.body += wrap(a + (b - a) * 0.50, a + (b - a) * 0.99, 0.0315, 0.0245, 8, 0.0075, srgb("#b89f74"), "arm2" + side, seed=3 if side == "_r" else 8)
            a, b = self.pos("leg2" + side), self.pos("foot" + side)
            self.body += wrap(a + (b - a) * 0.62, a + (b - a) * 0.97, 0.0380, 0.0260, 6, 0.0082, srgb("#8a7a4a"), "leg2" + side, seed=6 if side == "_r" else 4)
