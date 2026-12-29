"""Elder Thistle: weathered bone shell mended with gold, a beard like thistledown, a robe of dried petals, one arm gone."""
import numpy as np
from sculpt import *
from body import Body, spec
from craft import *
from leads.pip import chain_weights

GOLD, DOWN, DRIED = srgb("#e0a63a"), srgb("#cfc6b2"), srgb("#b9a27c")
PLUM, TAN, SAGE, CORD = srgb("#7d5a6c"), srgb("#a88a5c"), srgb("#7d8262"), srgb("#8a6e48")
GONE = {"arm1_l", "arm2_l", "hand_l", "fing1_l", "fing2_l", "thumb_l"}


class Thistle(Body):
    skin = "bone"
    style = dict(thistle=True, hold="staff", low="folded", left="relaxed", idle_len=6.0, stoop=17, lean=5, energy=0.25, stride=0.66, tempo=0.72, sway=0.7, bob=0.5, width=0.020, toe=16,
                 stand={"grip_r": 0.73, "low_r": (0.22, 0.14, -0.76), "low_l": (0.10, -0.10, -0.86),
                        "low_r_f": (-0.67, -0.17, -0.72), "low_l_f": (-0.64, 0.45, -0.54), "low_l_n": (-0.14, 0.89, 0.36),
                        "low_r_p": (1, 0.15, 0.2), "low_l_p": (1, 0.15, 0.2),
                        "+head": (1, 0, 3), "foot_r": (0.030, 0, 0.030), "foot_r_a": (0, -14)})

    def __init__(self):
        super().__init__(spec(scale=1.375, detail=0.66, torso_tris=8000, head_tris=13000, head_pad=0.10, nose=True,
            head_y=1.335, head_r=(0.166, 0.158, 0.168), muzzle=(0.0, -0.076, -0.048, 0.104, 0.094, 0.126),
            thorax_y=0.985, thorax_r=(0.106, 0.146, 0.086), waist=0.028, shoulder=(0.104, 1.055, 0.004), shoulder2=(0.084, 0.950, -0.004),
            gaster_c=(0.0, 0.745, 0.115), gaster_r=(0.108, 0.108, 0.220), gaster_tilt=-0.20,
            hip=(0.060, 0.765, -0.006), leg=(0.352, 0.340), arm=(0.196, 0.194), arm2=(0.154, 0.150), hand=1.02, foot=0.98,
            worn="#d8c8a4", setae=False,
            plates=dict(arm1=((0, 0.0150), (0.12, 0.0175), (0.36, 0.0180), (0.70, 0.0125), (0.86, 0.0135), (0.94, 0.0225), (1, 0.0180)),
                        arm2=((0, 0.0150), (0.08, 0.0180), (0.28, 0.0185), (0.62, 0.0130), (1, 0.0130)),
                        leg1=((0, 0.0195), (0.10, 0.0255), (0.36, 0.0335), (0.70, 0.0230), (0.86, 0.0210), (0.94, 0.0225), (1, 0.0170)),
                        leg2=((0, 0.0185), (0.07, 0.0195), (0.24, 0.0310), (0.55, 0.0205), (0.82, 0.0145), (1, 0.0150))),
            eye=dict(x=0.074, y=0.002, r=0.120, a=0.058, up=0.036, dn=0.029, slant=-0.12, iris="#9fb4b8", white="#ddd6c4", lid=0.10, scowl=-0.08, iris_size=0.042, socket="#6b5338", rim_shade=0.38),
            brow=dict(r=0.0100, len=0.050, y=0.064, drop=0.026, tilt=0.012, col="#cfc6b2", bristle=True),
            mouth=dict(y=-0.092, w=0.044, curve=0.012, smirk=0.003, lip=0.0039, lip_col="#916750"),
            antenna=(0.150, 0.210, 0.200), ant_dir=((0.40, 1, -0.05), (0.78, 0.50, 0.31), (0.24, -0.95, 0.22)), ant_r=0.80,
            shell="#97805c", face="#a88f68", dark="#5a4730", accent="#e0a63a"))
        # He lost the left upper arm long ago.
        self.body = [p for p in self.body if not {b for b, _ in p.weights} <= GONE]
        # Leave the sign of the eye channel intact for left/right gaze.
        for eye in self.eyes:
            eye.c[:, 3] = 0.125 + 0.75 * eye.c[:, 3]
        self.hair = self._beard()
        self._stump()
        self._robe()
        self._hat()
        self._staff()

    # -- sculpt ----------------------------------------------------------
    def chest_sdf(self, grow=0.0):
        ny, head = self.neck_y, self.pos("head")

        def f(p):
            q = p.copy()
            q[:, 0] = np.abs(q[:, 0])
            d = ellipsoid(q, vec(0, 1.028, 0.002), vec(0.106, 0.082, 0.080) + grow)
            d = union(d, ellipsoid(q, vec(0.088, 1.056, 0.004), vec(0.034, 0.034, 0.038) + grow), 0.022)
            d = union(d, ellipsoid(q, vec(0, 0.900, 0.004), vec(0.060, 0.115, 0.056) + grow), 0.034)
            return union(d, capsule(p, vec(0, ny - 0.05, 0), head + [0, 0.02, 0], 0.032 + grow, 0.030 + grow), 0.026)
        return f

    def torso_sdf(self):
        chest, gc, tilt = self.chest_sdf(), vec(*self.s["gaster_c"]), rot((1, 0, 0), self.s["gaster_tilt"])

        def f(p):
            g = (p - gc) @ tilt
            e = ellipsoid(g, vec(0, 0, 0.02), vec(0.104, 0.104, 0.205))
            for z in (-0.040, 0.026, 0.092, 0.150):
                e = groove(e, g[:, 2] - z, 0.0060, 0.0065) - 0.0045 * np.exp(-((g[:, 2] - z - 0.015) / 0.010) ** 2)
            return union(union(chest(p), ellipsoid(p, vec(0, 0.832, 0.024), vec(0.036, 0.026, 0.038)), 0.012), e, 0.015)
        return f

    def cracks(self, p):
        """Distance-like field to a branching net of old cracks, on the brow, the left cheek and the abdomen."""
        q = p - self.head_c
        d = np.full(len(p), 9.0)
        for path in CRACKS:
            for u, v in zip(path[:-1], path[1:]):
                d = np.minimum(d, capsule(q, u, v, 0.0) + 0.0025 * noise(p, 70, 5))
        # Trace the repairs on the curved shell in projection.
        for side, path in ((1, [(0.04,0.15), (0.025,0.074), (0.065,0.038), (0.056,-0.01), (0.081,-0.023), (0.075,-0.048), (0.102,-0.083)]),
                           (1, [(0.056,-0.01), (0.014,-0.025), (0.010,-0.052)]),
                           (1, [(0.065,0.038), (0.107,0.042), (0.146,0.010)]),
                           (-1, [(-0.157,-0.05), (-0.114,-0.04), (-0.092,-0.064), (-0.075,-0.061)]),
                           (-1, [(0.012,0.122), (0.035,0.079), (0.008,0.056), (0.025,0.034)])):
            flat = q.copy()
            flat[:, 0] += 0.003*np.sin(156*q[:, 1] + q[:, 0]*72)
            flat[:, 2] = np.minimum(0, side*q[:, 2]-0.042)
            for u, v in zip(path, path[1:]):
                d = np.minimum(d, capsule(flat, vec(*u, 0), vec(*v, 0), 0))
        g = p - vec(*self.s["gaster_c"])
        w = np.abs(noise(g, 11, 6)) / 11 + 0.02 * smooth(0.02, -0.02, g[:, 2])
        return np.minimum(d, np.where(p[:, 1] < 0.88, w * 0.8 + 0.0008, 9.0))

    def head_sdf(self, carve=True):
        base, c = super().head_sdf(carve), self.head_c

        def f(p):
            q = p - c
            a = np.abs(q * [1, 0, 0]) + q * [0, 1, 1]
            d = base(p)
            # Age: hollow temples, high soft cheekbones, bags under the eyes, a long gentle chin.
            d = union(d, ellipsoid(a, vec(0.098, -0.040, -0.104), vec(0.042, 0.030, 0.040)), 0.030)
            d = union(d, ellipsoid(a, vec(0, -0.142, -0.088), vec(0.040, 0.038, 0.046)), 0.036)
            d = union(d, capsule(a, vec(0.030, 0.056, -0.152), vec(0.120, 0.034, -0.110), 0.009, 0.007), 0.022)
            for k in (0.0, 0.014):
                d = groove(d, np.where((q[:, 2] < -0.05) & (a[:, 0] < 0.075) & (q[:, 1] > 0.06), q[:, 1] - 0.094 - k + 1.6 * a[:, 0] ** 2, 1), 0.0030, 0.0035)
            for u, v in ((vec(0.040, -0.062, -0.160), vec(0.068, -0.104, -0.126)), (vec(0.126, -0.004, -0.108), vec(0.152, 0.016, -0.074)), (vec(0.128, -0.016, -0.106), vec(0.156, -0.020, -0.066))):
                d = groove(d, capsule(a, u, v, 0.0) - 0.0005, 0.0030, 0.0040)
            d += 0.0024 * noise(q, 23, 4) * smooth(0, 0.12, q[:, 2])
            w = self.cracks(p)
            return d + 0.0030 * np.exp(-(w / 0.0045) ** 2)
        return f

    def paint(self, base, top=1.18, bottom=0.72):
        g = super().paint(base, 1.14, 0.80)

        def f(p, n):
            col = g(p, n)
            col = mix(col, srgb("#c9b48a"), smooth(0.2, 0.9, noise(p, 6, 2)) * 0.45)
            w = self.cracks(p)
            col = mix(col, srgb("#4a3822"), smooth(0.012, 0.004, w) * 0.6)
            return mix(col, GOLD, smooth(0.0064, 0.0018, w))
        return f

    def _hand(self, w, bone, k):
        first = len(self.body)
        super()._hand(w, bone, k)
        # Slight knuckle swell, then taper into the bound staff.
        # Flatten the palm into the wrap and narrow it at the wrist.
        for part in self.body[first:first+2]:
            offset = part.v[:, 1] - w[1]
            side = 1 if part.weights[0][0].endswith("_r") else -1
            part.v[:, 0] = side*w[0] + (part.v[:, 0]-side*w[0])*0.83
            part.v[:, 2] *= 0.75 + 0.25*smooth(-0.014, -0.061, offset)
            part.n = grid_normals(part.v, part.f)
            part.rest, part.rest_n = part.v.copy(), part.n.copy()
        for part in self.body[first+2:]:
            name = part.weights[0][0]
            if not name.startswith(("fing", "thumb")):
                continue
            rings = part.v.reshape(-1, 9, 3)
            centre = rings[:, :8].mean(axis=1, keepdims=True)
            t = np.linspace(0, 1, len(rings))[:, None, None]
            scale = 0.93 + 0.12*np.cos(5.5*t)
            if name.startswith("fing2"):
                scale -= 0.29*t**2
            if name.startswith("thumb"):
                centre[:, :, 1] -= 0.016 * t[:, :, 0]
                centre[:, :, 2] += 0.018 * t[:, :, 0]**2
            rings[:] = centre + (rings-centre)*scale
            part.n = grid_normals(part.v, part.f)
            part.rest, part.rest_n = part.v.copy(), part.n.copy()

    def _beard(self):
        """Long fine setae from under the chin and jaw, white as thistledown, thinning to nothing."""
        rng, f, t, out = np.random.default_rng(21), self.head_sdf(False), np.linspace(0, 1, 11), []
        for i in range(130):
            a = rng.uniform(-1, 1)
            row = rng.random()
            p = vec(a * 0.082, self.head_c[1] - 0.32, self.head_c[2] - 0.120 + 0.050 * row + 0.050 * a * a)
            for _ in range(60):
                p[1] += np.clip(f(p[None])[0], -0.02, 0.03) * 0.8
            ln = (0.250 - 0.130 * abs(a) ** 1.4) * rng.uniform(0.70, 1.10)
            d = vec(a * 0.30, -0.85, -0.52 + 0.35 * row)
            d /= np.linalg.norm(d)
            # Locks share a bend at the root and separate into fine curls.
            phase = a * 8 + row * 2
            curl = t*t * rng.uniform(0.007, 0.026)
            angle = phase + t * rng.uniform(5.0, 10.0)
            wave = np.stack([curl*np.sin(angle), 0.004*t*np.cos(angle), curl*np.cos(angle)], 1)
            path = p - d * 0.006 + np.outer(t * ln, d) + np.outer(t ** 2 * ln, vec(-a * 0.42, -0.10, 0.10)) + wave
            part = sweep(list(path), list(rng.uniform(0.0019, 0.0051) * (1 - t ** 1.3) + 0.00028), DOWN, HUSK, "head", sides=5, caps=False)
            v = part.suv[:, 1] / part.suv[:, 1].max()
            part.c[:, :3] = mix(np.tile(srgb("#8f8068"), (len(v), 1)), DOWN * rng.uniform(0.62, 1.13), smooth(0.0, 0.45, v))
            part.c[:, 3] = 0.45 + 0.55 * smooth(0, 0.4, v)
            out.append(part)
        # Eyebrows droop past the corners of his eyes.
        for side in (1, -1):
            for i in range(16):
                x = 0.064 + 0.062 * i / 15
                p = vec(side * x, self.head_c[1] + 0.066 - 0.022 * (i / 15) ** 2, self.head_c[2] - 0.40)
                for _ in range(60):
                    p[2] += np.clip(f(p[None])[0], -0.02, 0.03) * 0.8
                ln = 0.040 + 0.042 * i / 15
                tt = np.linspace(0, 1, 6)
                path = p + np.outer(tt * ln, vec(side * 0.80, 0.10, -0.42)) + np.outer(tt ** 2 * ln, vec(side * 0.05, -0.85, 0.05))
                out.append(sweep(list(path), list(0.0036 * (1 - tt ** 1.6) + 0.0004), DOWN * rng.uniform(0.85, 1.1), HUSK, "brow_r" if side > 0 else "brow_l", sides=5, caps=False))
        return out

    def _stump(self):
        """The empty socket, capped long ago with a disc of birch and bound."""
        o = self.pos("arm1_l") + vec(-0.022, 0.004, 0)
        d = vec(-1, 0.05, 0)
        self.body.append(sweep([o - d * 0.018, o + d * 0.004, o + d * 0.012], [0.0300, 0.0290, 0.0180], srgb("#cdb894"), WOOD, "chest", sides=16))
        self.body.append(sweep([o + d * 0.010, o + d * 0.016], [0.0075, 0.0060], GOLD, METAL, "chest", sides=10))

    # -- clothes ---------------------------------------------------------
    def around(self, phi, y, off):
        f = self.chest_sdf()
        d = np.stack([np.sin(phi), np.zeros(len(phi)), -np.cos(phi)], 1)
        q = d * 0.28 + np.stack([np.zeros(len(phi)), y, np.zeros(len(phi))], 1)
        for _ in range(60):
            q = q - d * np.clip(f(q) - off, -0.02, 0.02)[:, None] * 0.8
        return q, d

    def _robe(self):
        """Dried petals laid in tiers from shoulder to shin, no two alike, tied with a cord; thistledown at the neck."""
        rng = np.random.default_rng(9)
        self.cape = []
        n_ch = 6
        for i in range(n_ch):
            a = 2 * np.pi * (i + 0.5) / n_ch
            at = lambda y, r: vec(r * np.sin(a), y, 0.010 - r * np.cos(a))
            back = 0.5 - 0.5 * np.cos(a)
            for j, (y, r) in enumerate(((0.800, 0.130 + 0.05 * back), (0.590, 0.175 + 0.07 * back), (0.380, 0.200 + 0.08 * back))):
                self.bone("robe%d_%d" % (i + 1, j + 1), "robe%d_%d" % (i + 1, j) if j else "hips", at(y, r))
            self.spring(["robe%d_%d" % (i + 1, j + 1) for j in range(3)], at(0.170, 0.215 + 0.08 * back), stiff=7.0, drag=3.6, weight=7.0, flutter=1.0)

        def weigh(p):
            a = (np.arctan2(p[:, 0], 0.010 - p[:, 2]) / (2 * np.pi)) % 1.0 * n_ch - 0.5
            i0 = np.floor(a).astype(int)
            fr = a - i0
            y = p[:, 1]
            up = smooth(0.86, 0.95, y)
            low = [smooth(0.86, 0.72, y), smooth(0.66, 0.50, y), smooth(0.45, 0.30, y)]
            W = {"chest": up, "hips": (1 - up) * (1 - low[0])}
            for i in range(n_ch):
                ring = np.where(i0 % n_ch == i, 1 - fr, 0) + np.where((i0 + 1) % n_ch == i, fr, 0)
                W["robe%d_1" % (i + 1)] = (1 - up) * ring * low[0] * (1 - low[1])
                W["robe%d_2" % (i + 1)] = (1 - up) * ring * low[0] * low[1] * (1 - low[2])
                W["robe%d_3" % (i + 1)] = (1 - up) * ring * low[0] * low[1] * low[2]
            return list(W.items())

        def part_front(a, y):
            # Shape a continuous opening on both layers, from belt to hem.
            az = (a + np.pi) % (2*np.pi) - np.pi
            clearance = 0.96 * smooth(0.89, 0.71, y)
            return az + np.sign(az)*clearance * np.maximum(0, 1 - abs(az)/1.75)

        def girth(a, y):
            """Radius of the robe at an angle and height; belled out over the abdomen behind."""
            back = 0.5 - 0.5 * np.cos(a)
            r = np.interp(y, (0.15, 0.40, 0.62, 0.80, 0.90, 0.98, 1.08), (0.225, 0.205, 0.180, 0.135, 0.092, 0.108, 0.104))
            # Bell out the front panels over the forward knee during a stride.
            r += 0.042 * smooth(0.52, 0.89, np.cos(a)) * smooth(0.874, 0.72, y)
            # Carry the train over the tip of the abdomen before it falls.
            r += 0.093 * back**8 * np.exp(-((y - 0.785)/0.081)**2)
            return r + back ** 2.2 * 0.175 * np.exp(-((y - 0.66) / 0.17) ** 2) + back ** 2 * 0.075 * smooth(0.70, 0.40, y)
        cols = [DRIED, TAN, PLUM, SAGE, srgb("#c4b08a"), srgb("#94705e")]
        # (rows from the hem upwards so the upper tier overlaps) top, length, petals, width, lift
        for row, (y0, ln, count, wide, lift) in enumerate(((0.48, 0.151, 13, 0.78, 0.000), (0.640, 0.267, 13, 0.76, 0.012), (0.790, 0.290, 12, 0.80, 0.022), (0.905, 0.250, 11, 0.86, 0.030))):
            for k in range(count):
                a0 = 2 * np.pi * (k + 0.5 * (row % 2)) / count + rng.normal(0, 0.04)
                if abs((a0 + np.pi) % (2 * np.pi) - np.pi) < 0.40:
                    continue                                     # the robe parts in front so his feet show
                L, W, tw = ln * rng.uniform(0.88, 1.12), wide * rng.uniform(0.9, 1.1), rng.normal(0, 0.05)
                hue, s0 = cols[rng.integers(len(cols))] * rng.uniform(0.85, 1.1), rng.integers(99)

                def petal(u, v, a0=a0, y0=y0, L=L, W=W, tw=tw, lift=lift, s0=s0):
                    s = u * 2 - 1
                    half = 0.5 * W * np.sin(np.pi * np.clip(0.18 + 0.70 * v, 0, 1)) ** 0.6
                    a = a0 + s * half + tw * v
                    y = y0 - L * v + (0.060 * s**2 + 0.047*s*np.sin(s0) + 0.014*np.sin(13*s+s0)) * v**3 + 0.004 * np.sin(s * 7 + s0)
                    a = part_front(a, y)
                    r = girth(a, y) + lift + 0.012 + 0.012 * np.cos(s * np.pi / 2) + (0.035 + 0.027*np.sin(s0)) * v ** 4 + 0.0040 * np.sin(s * 9 + s0) * v
                    return np.stack([r * np.sin(a), y, 0.010 - r * np.cos(a)], 1)

                def dye(uv, hue=hue, s0=s0):
                    s, v = uv[:, 0] * 2 - 1, uv[:, 1]
                    vein = np.exp(-((np.abs(np.sin(s * 8 + 0.4 * np.sin(v * 5 + s0)))) / 0.20) ** 2)
                    c = np.tile(hue, (len(uv), 1)) * (0.34 + 0.71 * v)[:, None]
                    c = mix(c, hue * 0.55, vein * 0.45)
                    c = mix(c, srgb("#6a4a30"), smooth(0.86, 1.0, v + 0.05 * np.sin(s * 11 + s0)) * 0.7)
                    return mix(c, srgb("#6a4a30"), smooth(0.86, 1.0, np.abs(s)) * 0.35)
                self.cape.append(sheet(petal, 10, 10, 0.0045, dye, LEAF, lambda uv, p: weigh(p)))
        # Under-robe of plain cloth closes the gaps between petals.
        def under(u, v):
            a = 0.24 + (2 * np.pi - 0.48) * u
            y = 0.95 - 0.55 * v
            a = part_front(a, y)
            r = girth(a, y) - 0.002 + 0.006 * np.sin(a * 17) * v
            return np.stack([r * np.sin(a), y, 0.010 - r * np.cos(a)], 1)
        self.cape.append(sheet(under, 52, 17, 0.0040, lambda uv: np.tile(srgb("#5a4a38"), (len(uv), 1)), CLOTH, lambda uv, p: weigh(p)))
        # Overlapping sash across the gathered tops of the back petals.
        def sash(u, v):
            a = u*2*np.pi
            y = 0.912 - 0.119*v + 0.009*np.sin(3*a + v)
            r = girth(a, y) + 0.042 + 0.005*np.sin(15*v + a)
            return np.stack([r*np.sin(a), y, 0.010-r*np.cos(a)], 1)
        self.cape.append(sheet(sash, 46, 8, 0.005, lambda uv: mix(np.tile(PLUM, (len(uv), 1)),
                               TAN, smooth(0.33, 0.48, abs(uv[:, 1]-0.5))), CLOTH, lambda uv, p: weigh(p)))
        # A broad, pleated bract bridges the waist and the upturned abdomen.
        # Curve outwards above its apex before the tip drops over the train.
        def bract(u, v):
            s = u*2 - 1
            a = np.pi + s*(0.79 - 0.25*v + 0.095*np.sin(np.pi*v))
            lift = np.sin(np.pi*v)
            y = 0.925 - 0.258*v + 0.076*lift + 0.068*s*s*v*v
            r = girth(a, y) + 0.062 + 0.053*lift*(1-s*s)
            r += 0.024*np.cos(15*s + 2*v)*lift
            return np.stack([r*np.sin(a), y, 0.010-r*np.cos(a)], 1)

        def bract_dye(uv):
            s, v = uv[:, 0]*2-1, uv[:, 1]
            rib = np.exp(-((np.abs(s)-0.03)/0.045)**2)
            c = mix(np.tile(PLUM*0.72, (len(v), 1)), TAN, smooth(0.25, 0.94, v))
            fold = (0.78 + 0.20*np.cos(8*s + 2*v)) * smooth(0, 0.6, v)
            c *= (0.55 + 0.6*fold)[:, None]
            edge = smooth(0.80, 0.98, v + 0.06*np.sin(13*s))
            return mix(c, DRIED, 0.63*np.maximum(rib, edge))

        for side in (-1, 1, 0):
            def flap(u, v, side=side):
                s = u*2-1
                x = 0.57*side + s*(0.40 + 0.10*np.sin(np.pi*v))
                p = bract(0.5+0.5*x, v*(1-0.12*abs(side)-0.09*s*s))
                p[:, 1] += (1-abs(side))*0.021*np.sin(v*np.pi)
                p[:, 2] += (1-abs(side))*0.023*v + 0.009*s*s*v
                return p
            self.cape.append(sheet(flap, 12, 16, 0.006, bract_dye, LEAF, lambda uv, p: weigh(p)))

        # The seed husk hangs from the front knot above the parted skirt.
        def apron(u, v):
            s = u*2 - 1
            w = 0.098 + 0.025*np.sin(np.pi*v) - 0.068*v**3
            y = 0.875 - 0.245*v + 0.098*s*s*v*v
            reach = 0.162 + 0.145*smooth(0, 0.45, v) + 0.038*np.sin(v*np.pi)
            return np.stack([s*w, y, -reach + 0.030*s*s - 0.010*np.cos(8*s+v)], 1)
        self.cape.append(sheet(apron, 15, 17, 0.005, bract_dye, LEAF, lambda uv, p: weigh(p)))
        # Two folded front petals travel with the thighs beneath the sprung skirt.
        # Anchor their tops at the sash so they overlap as his feet pass.
        for side, thigh in ((1, "leg1_r"), (-1, "leg1_l")):
            def facing(u, v, side=side):
                s = u*2-1
                width = 0.105 + 0.027*np.sin(np.pi*v) - 0.052*v**4
                x = side*(0.068 + 0.050*v + s*width)
                y = 0.864 - (0.464 + side*0.020)*v + 0.050*v*v*s*s
                z = -0.152 - 0.048*np.sin(np.pi*v) + 0.065*s*v + 0.021*np.sin(7*s+v)
                return np.stack([x, y, z], 1)
            def attached(uv, p, thigh=thigh):
                leg = smooth(0.06, 0.48, uv[:, 1])
                return [("hips", 1-leg), (thigh, leg)]
            self.cape.append(sheet(facing, 10, 15, 0.005, bract_dye, LEAF, attached))
        # Shoulder tier over a wrapped yoke.
        chest = self.chest_sdf()

        def yoke(p):
            d = np.abs(chest(p) - 0.012) - 0.006 - 0.0025 * np.sin(p[:, 1] * 260 + 2 * p[:, 0] * 30)
            return np.maximum.reduce([d, p[:, 1] - 1.100, 0.880 - p[:, 1]]) * 0.8
        self.body.append(sculpt(yoke, vec(-0.17, 0.87, -0.13), vec(0.17, 1.12, 0.13), 0.0050, 4000, srgb("#6a5842"), CLOTH, "chest", ao=0.02))
        for k in range(12):
            a0 = 2 * np.pi * k / 12 + 0.13
            hue, s0 = cols[(k * 5) % 6] * rng.uniform(0.9, 1.1), k
            wide, ln = 0.80, 0.150 * rng.uniform(0.9, 1.15)

            def cap(u, v, a0=a0, ln=ln, s0=s0):
                s = u * 2 - 1
                a = a0 + s * 0.40 * np.sin(np.pi * np.clip(0.22 + 0.66 * v, 0, 1)) ** 0.6
                q, d = self.around(a, 1.098 - ln * v, 0.022)
                return q + d * (0.010 + 0.018 * v ** 2 + 0.006 * np.cos(s * 1.5) + (k % 2) * 0.005)[:, None] if False else q + d * (0.010 + 0.018 * v ** 2 + 0.006 * np.cos(s * 1.5) + (s0 % 2) * 0.006)[:, None]
            self.body.append(sheet(cap, 11, 10, 0.0045, lambda uv, hue=hue: mix(np.tile(hue, (len(uv), 1)) * (0.75 + 0.35 * uv[:, 1:2]), srgb("#6a4a30"), smooth(0.86, 1.0, uv[:, 1]) * 0.7), LEAF, "chest"))
        # Thistledown ruff.
        n = 420
        phi = rng.uniform(0, 2 * np.pi, n)
        q, d = self.around(phi, 1.098 + rng.normal(0, 0.006, n), 0.016)
        dirs = d * rng.uniform(0.5, 1.1, n)[:, None] + np.outer(rng.uniform(-0.3, 0.9, n), (0, 1, 0)) + rng.normal(0, 0.25, (n, 3))
        dirs /= np.linalg.norm(dirs, axis=1, keepdims=True)
        ln = rng.uniform(0.030, 0.058, n)[:, None]
        paths = np.stack([q, q + dirs * ln * 0.55, q + dirs * ln + np.outer(ln[:, 0], (0, -0.15, 0))], 1)
        ruff = strands(paths, np.array([1.0, 0.8, 0.15]) * 0.0024, dirs[:, [2, 0, 1]], np.outer(rng.uniform(0.75, 1.05, n), srgb("#b8ad96")), [("chest", np.ones(n))], 3)
        ruff.kind = HUSK
        self.body.append(ruff)
        phi = np.linspace(0, 2 * np.pi, 60)
        r = girth(phi, np.full(60, 0.880)) + 0.044
        self.body.append(rope(np.stack([r * np.sin(phi), 0.878 + 0.006 * np.sin(phi * 2), 0.010 - r * np.cos(phi)], 1), 0.0110, CORD, "chest", plies=3))
        for x, ln in ((0.030, 0.17), (0.046, 0.22)):
            o = vec(x, 0.872, -(girth(np.array([0.3]), np.array([0.88]))[0] + 0.044))
            self.body.append(rope([o, o + vec(0.004, -ln * 0.4, -0.034), o + vec(0.010, -ln, -0.052)], 0.0085, CORD, "hips", plies=3))
            self.body.append(tassel(np.tile(o + vec(0.010, -ln, -0.052), (14, 1)), vec(0, -1, 0), 14, 0.040, 0.0040, CORD, [("hips", np.ones(14))], seed=int(ln * 100)))

    def _hat(self):
        """An acorn cup worn as a hat, brim chipped, a dry thistle head tucked in its band."""
        c, skull = self.head_c, self.head_sdf(False)
        o, fr = c + vec(0, 0.098, 0.028), rot((1, 0, 0), 0.20) @ rot((0, 0, 1), 0.07)

        def cup(p):
            d = np.maximum((np.linalg.norm(p / [0.205, 0.128, 0.200], axis=1) - 1) * 0.128, -p[:, 1] - 0.006)
            d = np.maximum(d, -(np.linalg.norm(p / [0.180, 0.104, 0.175], axis=1) - 1) * 0.104)
            a = np.arctan2(p[:, 0], p[:, 2])
            row = (p[:, 1] + 0.006) / 0.0205
            k = np.floor(row)
            u = (a * 30 / (2 * np.pi) + 0.5 * (k % 2)) % 1 - 0.5
            d = d - 0.0085 * (1 - (row - k)) * np.clip(1 - (np.abs(u) * 2) ** 2.4 * 0.8, 0, 1) * (np.linalg.norm(p / [0.195, 0.118, 0.190], axis=1) > 1)
            chip = np.linalg.norm(p - vec(0.150, -0.010, -0.130), axis=1) - 0.030
            d = np.maximum(d, -chip)
            # Holes for the antennae.
            for s in (1, -1):
                h = c + vec(s * self.s["head_r"][0] * 0.30, 0.16, -0.03)
                q = (h - o) @ fr
                d = np.maximum(d, 0.024 - np.linalg.norm((p - q)[:, [0, 2]], axis=1))
            return d

        def bark(p, n):
            col = mix(np.tile(srgb("#7a5a38"), (len(p), 1)), srgb("#b8966a"), smooth(0.0, 0.8, noise(p, 60, 3)) * 0.6)
            return mix(col, srgb("#74804a"), smooth(0.35, 0.7, noise(p, 14, 5)) * 0.6)
        self.body.append(sculpt(cup, vec(-0.24, -0.03, -0.24), vec(0.24, 0.16, 0.24), 0.0068, 7000, bark, HUSK, "head", ao=0.02).move(fr, o))
        top = o + fr @ vec(0, 0.122, 0)
        self.body.append(sweep([top, top + vec(0.004, 0.034, 0.010), top + vec(-0.012, 0.066, 0.022)], [0.0165, 0.0115, 0.0140], srgb("#6e4a28"), WOOD, "head", sides=9))
        # Thistle: a scaled bulb with a brush of faded purple.
        b, d = o + fr @ vec(-0.196, 0.030, -0.030), vec(-0.55, 0.80, -0.20)
        d /= np.linalg.norm(d)
        self.body.append(sweep([b - d * 0.030, b, b + d * 0.018, b + d * 0.036], [0.006, 0.0230, 0.0240, 0.0150], srgb("#7a7a48"), HUSK, "head", sides=12))
        rng = np.random.default_rng(2)
        n = 90
        out = d + rng.normal(0, 0.30, (n, 3))
        out /= np.linalg.norm(out, axis=1, keepdims=True)
        r0 = b + d * 0.032 + rng.normal(0, 0.006, (n, 3))
        ln = rng.uniform(0.034, 0.054, n)[:, None]
        brush = strands(np.stack([r0, r0 + out * ln * 0.6, r0 + out * ln], 1), np.array([1.0, 0.9, 0.3]) * 0.0024, out[:, [1, 2, 0]], np.outer(rng.uniform(0.8, 1.3, n), srgb("#8a5a9a")), [("head", np.ones(n))], 3)
        brush.kind = HUSK
        self.body.append(brush)

    def _staff(self):
        """A tall bleached twig; from its crook hangs the white petal under which five queens made peace."""
        from costume import stick, in_hand
        pale = srgb("#b7a68a")
        y0, y1 = -0.99, 0.62
        parts = [stick([(0.010, y0, 0), (-0.012, -0.45, 0.006), (0.006, 0.05, 0), (-0.004, 0.40, 0.004), (0.020, y1, 0), (0.090, y1 + 0.080, -0.010), (0.170, y1 + 0.060, -0.020), (0.196, y1 - 0.010, -0.024)],
                       [0.018, 0.023, 0.024, 0.022, 0.020, 0.017, 0.013, 0.007], 3200, pale, srgb("#7d6a50"), "hand_r", [], knots=[((0.020, -0.30, 0), 0.013), ((-0.018, 0.22, 0), 0.012)], seed=5, step=0.0068)]
        hang = vec(0.194, y1 + 0.006, -0.024)
        knot = hang - [0, 0.075, 0]
        parts.append(rope([hang, (hang + knot) / 2 + vec(0.004, 0, 0.002), knot], 0.0048, srgb("#c9b68c"), "hand_r", step=0.010))

        def petal(u, v):
            s = u * 2 - 1
            w = 0.088 * np.sin(np.pi * np.clip(0.06 + 0.86 * v, 0, 1)) ** 0.75
            return knot + np.stack([s * w, -0.250 * v + 0.012 * s ** 2 * v - 0.014 * np.exp(-(s / 0.16) ** 2) * v ** 8 * -1, 0.030 * np.sin(v * 3.0) + 0.030 * s ** 2 - 0.004 * np.sin(s * 10)], 1)

        def white(uv):
            s, v = uv[:, 0] * 2 - 1, uv[:, 1]
            vein = np.exp(-(np.abs(np.sin(s * 9 * (1 - 0.3 * v))) / 0.18) ** 2)
            c = mix(np.tile(srgb("#e6dfcf"), (len(uv), 1)), srgb("#bfb49a"), vein * 0.4)
            c = mix(c, srgb("#c9c07a"), smooth(0.25, 0.0, v) * 0.6)
            # Five prints, one for each queen, pressed along the middle.
            for k in range(5):
                c = mix(c, srgb("#8a6a4a"), smooth(0.050, 0.035, np.hypot(s * 0.5 - 0.10 * np.sin(k * 2.2), (v - 0.30 - 0.12 * k) * 1.4)) * 0.75)
            return c
        parts.append(sheet(petal, 21, 25, 0.0050, white, LEAF, "hand_r"))
        parts += wrap(vec(-0.004, -0.10, 0.003), vec(0.004, 0.09, 0), 0.0265, 0.0260, 11, 0.0075, CORD, "hand_r", seed=4, spill=False)
        parts += wrap(vec(0.018, y1 - 0.05, 0.0), vec(0.030, y1 + 0.02, 0), 0.0220, 0.0210, 5, 0.0065, GOLD * 0.8, "hand_r", seed=7, spill=False)
        # Bend the crook away from the drooping antenna above his fist.
        for part in parts:
            y = part.v[:, 1]
            t = np.clip((y - 0.10)/0.32, 0, 1)
            part.v[:, 0] += 0.245 * t*t*(3-2*t)
            part.n[:, 1] -= part.n[:, 0] * (6*0.245/0.32) * t*(1-t)
            part.n /= np.maximum(np.linalg.norm(part.n, axis=1, keepdims=True), 1e-8)
        in_hand(self, parts)


CRACKS = [[vec(0.020, 0.150, -0.060), vec(0.034, 0.108, -0.128), vec(0.020, 0.078, -0.150), vec(0.038, 0.052, -0.156)], [vec(0.034, 0.108, -0.128), vec(0.072, 0.092, -0.118), vec(0.110, 0.074, -0.090)],
          [vec(-0.150, 0.010, -0.060), vec(-0.128, -0.036, -0.100), vec(-0.098, -0.052, -0.128), vec(-0.095, -0.080, -0.120)], [vec(-0.128, -0.036, -0.100), vec(-0.130, -0.076, -0.070)]]
