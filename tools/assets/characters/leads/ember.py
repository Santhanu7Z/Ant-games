"""Ember: beaten copper and scorched iron plates over a body of glowing coal."""
import numpy as np
from sculpt import *
from body import Body, spec
from craft import *
from leads.pip import chain_weights

COAL, IRON, SOOT = srgb("#ff640d"), srgb("#3a3230"), srgb("#1c1412")
STEEL, COPPER = srgb("#454554"), srgb("#b85c2c")
GAP = 0.0062


class Ember(Body):
    skin = "copper"
    style = dict(hold="staff", match_grip=0.46, left="fist", low="behind", idle_len=5.2, lean=3, energy=0.35, stride=1.02, sway=0.3, bob=0.55, swing=0.43, width=0.028, toe=10, chin=-3,
                 stand={"+hips": (0.016, -0.006, 0.0), "+hips_r": (0, 6, -3), "+chest": (3, 0, 0), "+head": (-3, 0, 0), "foot_l": (0.055, 0, -0.030), "foot_r": (0.055, 0, 0.030), "foot_r_a": (0, -22)})

    def __init__(self):
        super().__init__(spec(scale=1.80, detail=0.88, head_tris=18500, torso_tris=14500, head_pad=0.13, nose=False,
            head_y=1.345, head_r=(0.150, 0.132, 0.180), muzzle=(0.0, -0.066, -0.060, 0.094, 0.070, 0.128),
            thorax_y=1.000, thorax_r=(0.150, 0.160, 0.105), waist=0.030, shoulder=(0.142, 1.080, 0.004), shoulder2=(0.104, 0.950, -0.004),
            gaster_c=(0.0, 0.790, 0.120), gaster_r=(0.112, 0.118, 0.260), gaster_tilt=-0.42,
            hip=(0.074, 0.780, -0.010), leg=(0.362, 0.348), arm=(0.205, 0.200), arm2=(0.165, 0.160), hand=1.0, foot=0.98,
            # Lean iron over coal: hard swells, pinched hinges, a flared lip where one plate laps the next.
            worn="#432422",
            plates=dict(arm1=((0, 0.0180), (0.12, 0.0245), (0.38, 0.0285), (0.68, 0.0185), (0.84, 0.0150), (0.92, 0.0245), (1, 0.0170)),
                        arm2=((0, 0.0150), (0.08, 0.0215), (0.26, 0.0265), (0.58, 0.0195), (0.90, 0.0165), (1, 0.0150)),
                        leg1=((0, 0.0235), (0.10, 0.0420), (0.23, 0.0500), (0.34, 0.0520), (0.44, 0.0490), (0.55, 0.040), (0.68, 0.0275), (0.84, 0.0190), (0.88, 0.0280), (0.92, 0.0320), (0.96, 0.030), (1, 0.0200)),
                        leg2=((0, 0.0190), (0.07, 0.0275), (0.22, 0.0320), (0.30, 0.0310), (0.52, 0.0225), (0.82, 0.0170), (1, 0.0160))),
            limbs=dict(arm1=(0.0230, 0.0270, 0.0235, 0.0185, 0.0190), arm2=(0.0190, 0.0275, 0.0260, 0.0180, 0.0165),
                       leg1=(0.0270, 0.0370, 0.0340, 0.0230, 0.0220), leg2=(0.0210, 0.0320, 0.0270, 0.0175, 0.0165)),
            eye=dict(x=0.078, y=0.008, r=0.112, a=0.060, up=0.038, dn=0.029, slant=0.34, iris="#ff7a10", white="#f2d6a8", lid=0.10, scowl=0.15),
            brow=dict(r=0.0076, len=0.042, y=0.070, drop=0.014, tilt=-0.012, col="#1c1412"),
            mouth=dict(y=-0.084, w=0.054, curve=-0.009, snarl=True, lip=0.0050),
            mandible=0.10,
            antenna=(0.120, 0.170, 0.150), ant_dir=((0.42, 1, 0.45), (0.70, 0.55, 1.0), (0.80, -0.25, 0.75)), ant_r=0.90,
            shell="#5e1815", face="#943724", dark="#1c1412", accent="#ff640d"))
        # The eye the fire took: pale, unlit.
        self.eyes[1].c[:, :3] = srgb("#b9b4a6")
        self.eyes[1].c[:, 3] = 0.25  # Clouded cornea, still on the left side.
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
            d = ellipsoid(q, vec(0, 1.055, 0.004), vec(0.137, 0.090, 0.098))
            # One angular breastplate with a ridge down the middle, like the bow of a ship.
            keel = np.maximum(-p[:, 2] - 0.098 + 0.42 * q[:, 0] + 0.55 * np.maximum(p[:, 1] - 1.060, 0) + 0.45 * np.maximum(1.020 - p[:, 1], 0), np.maximum(q[:, 0] - 0.128, np.abs(p[:, 1] - 1.045) - 0.085))
            d = union(d, np.maximum(keel, p[:, 2] - 0.0) * 0.8, 0.012)
            d = union(d, ellipsoid(q, vec(0, 0.920, 0.006), vec(0.060, 0.115, 0.056)), 0.034)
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
        """Roll the edges into a shallow channel above the coal lining."""
        bevel = np.exp(-(line / (gap * 1.5)) ** 2)
        return d + min(depth, 0.0095) * bevel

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
            # Shallow overlapping planishing blows sit between the rolled rims.
            field = noise(p * [1.0, 1.2, 0.5], 39, 29)
            d += 0.004 * field * smooth(-0.045, -0.085, p[:, 2]) * smooth(0.89, 0.97, p[:, 1])
            # Press a central ridge and a pair of offset impact dents into the copper.
            front_plate = smooth(-0.025, -0.070, p[:, 2]) * smooth(0.904, 0.94, p[:, 1])
            d -= front_plate * 0.006 * np.exp(-(ax / 0.014)**2)
            for x, y, r in ((0.068, 1.038, 0.020), (-0.050, 0.972, 0.012)):
                d += front_plate * 0.007 * np.exp(-(((p[:, 0]-x)/r)**2 + ((p[:, 1]-y)/r)**2))
            g = self.curl(p, gc, tilt)
            low = p[:, 1] < 0.99
            for z in (0.022, 0.098, 0.170, 0.232):
                rag = 0.006 * np.sin(np.arctan2(g[:, 0], g[:, 1]) * 5 + z * 40)
                d = self.split(d, np.where(low & (np.hypot(g[:, 0], g[:, 1]) < 0.16) & (g[:, 2] > -0.02), g[:, 2] - z + rag, 1), 0.0068)
                d = d - np.where(low, 0.0050 * np.exp(-((g[:, 2] - z + 0.016) / 0.010) ** 2), 0)
            return d + 0.0011 * noise(p, 38, 3)
        return f

    def _eye_parts(self):
        super()._eye_parts()
        # A swept outer lid echoes the thorns above the temples.
        e = self.s["eye"]
        for i, angle in enumerate((0.19, 0.43, 0.66)):
            x = e["a"] * 0.985 * np.cos(angle)**0.90
            y = e["up"] * 1.02 * np.sin(angle)**0.90 + e["slant"] * x
            z = -np.sqrt((e["r"] + 0.005)**2 - x*x - y*y)
            root = self.eye_rot @ vec(x, y, z) + self.eye_c
            reach = 0.030 - 0.005 * i
            pts = [root, root + vec(reach * 0.48, 0.004, -0.005),
                   root + vec(reach, 0.016 + i * 0.002, -0.009)]
            self.both(sweep(pts, [0.005, 0.0038, 0.0005], SOOT, HUSK, "head", sides=8))

    def _hand(self, w, bone, k):
        # Preserve the grip rig. Taper each phalanx into a dark joint and
        # sweep the outer fingers inward around the cord winding.
        start = len(self.body)
        super()._hand(w, bone, k)
        for i in range(3):
            for j in range(2):
                for side in range(2):
                    part = self.body[start + 2 + 4*i + 2*j + side]
                    local = (part.v * [1 - 2*side, 1, 1] - w) / k
                    rings = local.reshape(-1, 9, 3)
                    axis = rings[:, :8].mean(axis=1, keepdims=True)
                    u = np.linspace(0, 1, len(rings))[:, None]
                    rings[:] = axis + (rings - axis) * (0.84 + 0.12*np.sin(np.pi*u))[:, :, None]
                    rings[:, :, 2] += (1-i) * (0.002 + 0.006 * (j+u))
                    rings[:, :, 0] -= (0.003 + 0.002*i) * (j+u)**2 * 0.45
                    part.v[:] = (w + local * k) * [1 - 2*side, 1, 1]
                    part.n[:] = grid_normals(part.v, part.f)
                    part.rest, part.rest_n = part.v.copy(), part.n.copy()
                    # Occlude the creases and catch light along the knuckles.
                    part.c[:, 3] = np.repeat(0.51 + 0.48 * np.sin(np.pi*u), 9)
                    crest = np.repeat(np.sin(np.pi*u)**2, 9)
                    part.c[:, :3] = mix(np.tile(srgb("#32161a"), (len(crest), 1)),
                                        srgb("#973f2a"), crest * (0.94 - 0.20*j) * (0.78 + 0.22 * part.n[:, 1]))

    def plated(self, a, b, prof, bone, spines=(), deep=1.12):
        first = len(self.body)
        super().plated(a, b, prof, bone, spines, deep)
        # Reserve a separate wear band for the limb shells. The shader uses
        # the longitudinal coordinate to cut two hot lines below each lip.
        for part in self.body[first:first + 2]:
            t = (a[1] - part.v[:, 1]) / (a[1] - b[1])
            part.wear = 0.12 + 0.30 * np.clip(t, 0, 1)
            soot = smooth(-0.55, 0.50, noise(part.v, 21, 4))
            part.c[:, :3] = mix(part.c[:, :3], srgb("#26191e"), 0.38 + 0.56 * soot)

    def _torso(self):
        super()._torso()
        # Bake exposed copper and dark patina around the cut plate lips.
        part = self.body[-1]
        p = part.v
        mask = smooth(0.86, 0.91, p[:, 1]) * smooth(1.16, 1.11, p[:, 1])
        proud = smooth(0.27, 0.95, part.c[:, 3])
        hammer = noise(p, 36, 5)
        rubbed = smooth(0.10, 0.62, np.abs(part.n[:, 1]) + 0.18 * hammer)
        patina = mix(np.tile(srgb("#441b19"), (len(p), 1)), COPPER, proud)
        plate = mix(patina, srgb("#ea9a55"), rubbed * proud * 0.77)
        part.c[:, :3] = mix(part.c[:, :3], plate, mask)
        # Signed distance to the rolled chevrons, for edge wear in the shader.
        x, y = np.abs(p[:, 0]), p[:, 1]
        lines = np.stack([y - 1.062 - 0.55*x, y - 0.985 - 0.35*x,
                          y - 0.945 - 0.30*x, y - 0.908 - 0.18*x])
        part.suv[:, 0] = np.min(np.abs(lines), axis=0) + np.maximum(p[:, 2], 0)
        part.suv[:, 1] = p[:, 0]
        part.wear = (mask > 0.5).astype(float)

    def _jaw_root(self):
        # Seat the hinge just inside the cheek, below the widest expression.
        return self.on_head(np.array([0.087]), np.array([-0.096]), -0.004)[0][0]

    def _mandibles(self):
        root = self._jaw_root()
        t = np.linspace(0, 1, 14)
        # Project forward first, then turn the cutting edge down and slightly in.
        pts = root + np.stack([0.012 * t - 0.019 * t**3,
                               0.005 - 0.017 * t - 0.032 * t**2,
                               0.015 - 0.096 * t + 0.023 * t**2], 1)
        radius = np.interp(t, (0, 0.22, 0.50, 0.76, 1), (0.019, 0.022, 0.019, 0.011, 0.0016))
        jaw = sweep(list(pts), list(radius), IRON, HUSK, "jaw_r", sides=18, up=(1, 0, 0), squash=(1.0, 0.84))
        wear = smooth(0.023, 0.055, root[2] - jaw.v[:, 2])
        jaw.c[:, :3] = mix(jaw.c[:, :3], srgb("#c46830"), wear)
        self.both(jaw)
        self.both(blob(root + vec(0.003, 0.004, 0.012), vec(0.026, 0.024, 0.022),
                       self.shell, self.kind, "head", 18, 11))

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
            d = union(d, capsule(a, vec(0.128, -0.018, -0.080), vec(0.087, -0.100, -0.128), 0.020, 0.012), 0.020)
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
                d = self.split(d, np.where(q[:, 1] > 0.02, ax - 0.052 - 0.10 * (q[:, 2] + 0.15), 1), 0.0040, 0.005)
                d = self.split(d, np.maximum(np.abs(q[:, 1] + 0.052 - 0.30 * (ax - 0.10)), 0.085 - ax), 0.0045)
                d = self.split(d, np.maximum(np.abs(q[:, 2] - 0.062 + 0.25 * q[:, 1]), 0.06 - ax), 0.0050)
            # Behind, the helm is lapped plates under a hard keel.
            behind = smooth(0.055, 0.085, q[:, 2])
            lap = (0.115 - q[:, 1] - 0.55 * np.hypot(ax, 0.025)) / 0.058
            step = lap - np.floor(lap)
            d = d - behind * 0.0100 * np.where(step < 0.14, step / 0.14, 1 - 0.9 * (step - 0.14) / 0.86) * smooth(-0.1, 0.2, lap) * smooth(4.6, 4.2, lap)
            d = d - behind * 0.0110 * np.exp(-(ax / 0.021) ** 2) * smooth(-0.13, -0.03, q[:, 1])
            # Melted ruin over her left eye.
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
            col = mix(col, IRON, char * 0.59)
            burn = np.exp(-(np.linalg.norm((p - c - BURN) / [0.060, 0.080, 0.08], axis=1)) ** 2)
            return mix(col, srgb("#341d20"), burn * 0.96)
        return f

    # -- fire ------------------------------------------------------------
    def _coal(self):
        """The body under the plates."""
        core, wy, ny = self.core_sdf(), self.waist_y, self.neck_y

        def weights(v):
            up, nk = smooth(wy - 0.035, wy + 0.02, v[:, 1]), smooth(ny - 0.02, ny + 0.03, v[:, 1])
            return [("hips", 1 - up), ("chest", up * (1 - nk)), ("neck", up * nk)]

        def heat(p, n):
            k = np.clip(0.36 + 0.65 * noise(p, 14, 4) + 0.20 * noise(p, 52, 6), 0.07, 0.72)
            return COAL * [1, 1, 1] * k[:, None]
        self.body.append(sculpt(lambda p: core(p) + 0.0070, vec(-0.18, 0.60, -0.14), vec(0.18, 1.26, 0.52), 0.0100, 2200, heat, RESIN, weights, ao=0))
        h, c = self.head_core(True), self.head_c
        self.body.append(sculpt(lambda p: h(p) + 0.0085, c - 0.25, c + [0.25, 0.25, 0.32], 0.0100, 1800, heat, RESIN, "head", ao=0))
        # Joints burn openly.
        for b, r in (("arm1_r", 0.0265), ("arm2_r", 0.0205), ("low2_r", 0.0175), ("leg2_r", 0.0230), ("hand_r", 0.0165), ("foot_r", 0.0185)):
            self.both(blob(self.pos(b), vec(r, r, r), COAL * 0.42, RESIN, b, 12, 8))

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
            self.body.append(sweep([o - d * 0.006, o + d * 0.012], [0.0245, 0.0215], STEEL * 0.6, METAL, "head", sides=14))
            if x:
                m = vec(-1, 1, 1)
                self.body.append(sweep([(o - d * 0.006) * m, (o + d * 0.012) * m], [0.0245, 0.0215], STEEL * 0.6, METAL, "head", sides=14))

    # -- armour ----------------------------------------------------------
    def cap_plate(self, centre, normal, up, size, bend, bone, seed, tris=1800):
        """A piece torn from a crown bottle cap: enamel outside, crimped skirt, chipped to steel."""
        fr = frame(up, normal)
        o = np.asarray(centre, float)
        w, h = size

        def f(p):
            q = (p - o) @ fr
            # Long guards wrap around the bone with almost no lengthwise bow.
            long_guard = h > 1.45 * w
            bow = 0.024 if long_guard else 0.6
            bulge = bend * (q[:, 0] ** 2 + bow * q[:, 1] ** 2)
            skirt = smooth(-0.30 * h, -h, q[:, 1])
            # Press a fan of bottle-cap flutes across the rolled skirt.
            ridges = np.cos(q[:, 0] * 2 * np.pi / 0.032 + seed)
            crimp = (0.005 if long_guard else 0.017) * ridges * skirt
            dent = 0.0009 * noise(p, 43, seed + 1)
            strike = ((q[:, 0]/w - 0.32*np.sin(seed))**2 + (q[:, 1]/h - 0.12)**2)
            dent += 0.0075 * np.exp(-strike / 0.057)
            edge = ((np.abs(q[:, 0]) / w) ** 3.2 + (np.abs(q[:, 1]) / h) ** 3.2) ** (1 / 3.2)
            d = np.abs(q[:, 2] + bulge - crimp + dent - 0.004 * np.exp(-((edge-0.85)/0.09)**2)) - 0.0053
            tear = 0.026 * noise(p, 22, seed)
            return np.maximum(d * 0.85, (edge - 1 + tear) * min(w, h) * 0.8) - 0.0015

        def colour(p, n):
            q = (p - o) @ fr
            edge = np.maximum(np.abs(q[:, 0]) / w, np.abs(q[:, 1]) / h)
            # Fire-blackened iron under a burnished brass rolled rim, chipped at the crimps.
            pits = noise(p, 48, seed + 3)
            rim = smooth(0.78, 0.88, edge + 0.05 * pits)
            bare = smooth(0.27, 0.54, pits) * smooth(0.45, 0.80, edge)
            iron = mix(np.tile(srgb("#180f0c"), (len(p), 1)), srgb("#473729"),
                       smooth(-0.90, 0.94, 0.32 * pits + 0.46 * n[:, 1]))
            valley = smooth(-0.2, -0.8, q[:, 1]/h) * smooth(0.2, -0.8, np.cos(q[:, 0] * 2 * np.pi / 0.032 + seed))
            iron *= (1 - valley * 0.68)[:, None]
            rim *= 1 - valley * 0.8
            return mix(mix(iron, srgb("#b37139"), rim), srgb("#b1a798"), bare)
        r = max(w, h) * 1.35
        guard = sculpt(f, o - r, o + r, 0.0038, tris, colour, METAL, bone, ao=0.02)
        q = (guard.v - o) @ fr
        edge = ((np.abs(q[:, 0])/w)**3.2 + (np.abs(q[:, 1])/h)**3.2)**(1/3.2)
        guard.suv[:, 0] = (1.08 - edge) * min(w, h)
        guard.suv[:, 1] = q[:, 0] + q[:, 1] * 0.65
        guard.wear[:] = 0.8
        return guard

    def _armour(self):
        sh = self.pos("arm1_r")
        for i, (dy, k) in enumerate(((0.030, 1.0), (-0.032, 0.84), (-0.088, 0.68))):
            n = vec(0.86, 0.50 - 0.22 * i, 0.0)
            part = self.cap_plate(sh + vec(0.034 - 0.004 * i, dy, 0.0), n, vec(-0.50 + 0.22 * i, 0.86, 0), (0.085 * k, 0.060 * k), 5.5, "chest" if i == 0 else "arm1_r", i + 2)
            self.both(part)
            if i == 0:
                # Rivets follow the rolled edge of the outer cap.
                rim = frame(vec(-0.50, 0.86, 0), n)
                for x in (-0.065, -0.028, 0.025, 0.065):
                    z = -5.5 * (x*x + 0.6 * 0.029**2) + 0.008
                    stud = sh + vec(0.034, dy, 0) + rim @ vec(x, -0.029, z)
                    self.both(blob(stud, vec(0.0085, 0.0085, 0.0085), srgb("#d99645"), METAL, "chest", 8, 5))
                # A thorn bolted through the top plate.
                a = sh + vec(0.045, 0.060, 0.0)
                self.both(sweep([a, a + [0.030, 0.045, 0.012], a + [0.072, 0.093, 0.044]], [0.0165, 0.0115, 0.0012], SOOT * 1.4, GLOSS, "chest", sides=8))
        # Follow the breastplate seam with a raised hammered copper lip.
        x = np.linspace(0, 0.119, 21)
        y = 0.999 + 0.35 * x
        points = np.stack([x, y, np.full_like(x, -0.17)], 1)
        shell = self.torso_sdf()
        for _ in range(18):
            points[:, 2] += np.clip(shell(points), -0.01, 0.02) * 0.82
        self.both(sweep(points, [0.005] * len(x), srgb("#c78543"), METAL, "chest", sides=7))
        # Rivets hammered through the ends of the two outer chevrons.
        for x, y in ((0.081, 1.049), (0.059, 0.985)):
            stud = vec(x, y, -0.16)
            for _ in range(16):
                stud[2] += np.clip(shell(stud[None])[0], -0.01, 0.02) * 0.82
            self.both(blob(stud, vec(0.0075, 0.0075, 0.006), srgb("#722e18"), METAL, "chest", 9, 6))
        # A chased flame on the breastplate echoes the three central crown thorns.
        # Fit each tongue to the curved surface before raising its central keel.
        for side in (-1, 0, 1):
            t = np.linspace(0, 1, 9)
            x = side * (0.004 + 0.026*t + 0.005*np.sin(t*np.pi))
            y = 1.006 + (0.045 if side else 0.052) * t
            line = np.stack([x, y, np.full_like(t, -0.15)], 1)
            for _ in range(15):
                line[:, 2] += np.clip(shell(line), -0.01, 0.018) * 0.85
            line[:, 2] -= 0.003
            widths = 0.001 + (0.006 if side else 0.009) * np.sin(np.pi*t)**0.8
            self.body.append(sweep(line, widths, srgb("#e49a47"), METAL, "chest",
                                   sides=7, squash=(1.0, 0.72), caps=False))
        # Greaves and vambraces, tied on with wire.
        for bone, end, r, w in (("arm2_r", "hand_r", 0.0335, 0.034), ("leg2_r", "foot_r", 0.0390, 0.038)):
            a, b = self.pos(bone), self.pos(end)
            sz = -1 if bone[0] == "l" else 0
            nrm = vec(0, 0, -1) if sz else vec(1, 0, 0)
            self.both(self.cap_plate(a + (b - a) * 0.46 + nrm * r, nrm, vec(0, 1, 0), (w, np.linalg.norm(b - a) * 0.29), 14.0, bone, 7, 990))
            if sz:
                # Overlap the top of the greave without binding the thigh.
                knee = a + nrm * 0.033 + vec(0, -0.009, 0)
                self.both(self.cap_plate(knee, nrm, vec(0, 1, 0),
                                         (0.044, 0.058), 12.0, bone, 9, 610))
            for t in (0.28, 0.68):
                for part in wrap(a + (b - a) * (t - 0.01), a + (b - a) * (t + 0.02), 0.0310, 0.0310, 2, 0.0036, STEEL * 0.6, bone, seed=4, spill=False):
                    self.both(part)
        # Overlapping flared hip guards carry the shoulder crimp down to the belt.
        for i in range(2):
            centre = vec(0.114 + 0.043 * i, 0.817 - 0.063 * i, -0.008)
            panel = self.cap_plate(centre, vec(0.76, 0.38, -0.48),
                                   vec(-0.35, 0.93, 0.15), (0.071, 0.057), 6.0,
                                   "hips", 12 + i, 790)
            self.both(panel)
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
        """Scorched rags in two long tails either side of the sting, hung with trophies."""
        panels = {}
        for sx in (1, -1):
            def place(s, v, sx=sx):
                r = 0.135 + 0.10 * smooth(0, 0.3, v) + 0.13 * v
                # Flare over the chest plate while keeping the top sewn to the collar.
                r += 0.050 * smooth(0.0, 0.12, v) * (1 - smooth(0.32, 0.56, v))
                az = 0.98 - 0.28 * v
                w = 0.166 * (0.75 + 0.25 * smooth(0, 0.3, v)) * (1 - 0.35 * v ** 3)
                ang = az + s * w / np.maximum(r, 0.1)
                y = 1.105 - 0.045 * v ** 0.6 - 0.760 * v ** 1.15 + 0.030 * s * v
                rr = r + 0.031 * np.sin(s * 8 + v * 4 + sx) * smooth(0.05, 0.4, v)
                rr += 0.012 * np.cos(s * 16 - v * 6) * np.exp(-((v-0.23)/0.19)**2)
                return np.stack([sx * rr * np.sin(ang), y, rr * np.cos(ang) * 0.95], 1)
            panels[sx] = place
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
                base = mix(np.tile(srgb("#833124"), (len(uv), 1)), SOOT, k * 0.90)
                hem = smooth(0.42, 0.48, np.abs(uv[:, 0] - 0.5))
                return mix(base, srgb("#3a1916"), hem)
            self.body.append(sheet(cloth, 26, 26, 0.009, dye, CLOTH, lambda uv, p, ch=ch: ch(uv[:, 1])))
            # Running stitches follow the same chain weights as the torn fabric.
            for u in (0.04, 0.96):
                v = np.linspace(0.10, 0.93, 19)
                rows = v[:, None] + np.array([-0.014, -0.008, 0.008, 0.014])
                pts = cloth(np.full(rows.size, u), rows.ravel()).reshape(-1, 4, 3)
                out = pts[:, :, [0, 2]]
                out /= np.linalg.norm(out, axis=2, keepdims=True)
                pts[:, :, [0, 2]] += out * np.array([0, 0.008, 0.008, 0])[None, :, None]
                self.body.append(strands(pts, [0.002, 0.0035, 0.0035, 0.002],
                                         np.tile(vec(0, 1, 0), (len(v), 1)),
                                         np.tile(srgb("#955a32"), (len(v), 1)), ch(v)))
        # Trophies along the collar: a leafcutter's leaf, a carpenter's chip, weaver silk, a sliver of tin.
        phi = np.linspace(0.55, 2 * np.pi - 0.55, 40)
        p = np.stack([0.150 * np.sin(phi), 1.112 + 0.020 * np.cos(phi), 0.004 - 0.112 * np.cos(phi)], 1)
        self.body.append(rope(p, 0.0120, srgb("#5a4030"), "chest", seed=2))
        for i, (a, kind, col) in enumerate(((2.05, "leaf", "#5d7a2c"), (2.50, "chip", "#c79a62"), (2.95, "silk", "#d9c9a0"), (3.35, "tin", "#3fae86"), (3.80, "leaf", "#8a6a2a"), (4.20, "chip", "#b98a55"))):
            # Pin the scraps to the first moving fold rather than the rigid thorax.
            sx = 1 if a < np.pi else -1
            bone = "mantle1_1" if sx > 0 else "mantle2_1"
            u = (0.46, -0.16, -0.76, -0.72, -0.09, 0.52)[i]
            o = panels[sx](np.array([u]), np.array([0.145]))[0]
            out = vec(o[0], 0, o[2])
            out /= np.linalg.norm(out)
            side = vec(-out[2], 0, out[0])
            ln = (0.150, 0.110, 0.190, 0.100, 0.130, 0.120)[i]
            wd = (0.052, 0.023, 0.022, 0.041, 0.048, 0.020)[i]

            def tag(u, v, o=o, out=out, side=side, ln=ln, wd=wd, kind=kind):
                w = wd * (np.sin(np.pi * np.clip(v * 0.92 + 0.06, 0, 1)) ** 0.7 if kind == "leaf" else 1.0)
                curl = smooth(0.62, 1.0, v)
                torn = (0.008 * np.sin(13*u + i) + 0.011 * np.sin(6*u)) * curl
                if kind == "chip":
                    torn += (0.062 * u - 0.026) * curl
                elif kind == "tin":
                    torn = 0.036 * np.abs(u - 0.5) * curl
                elif kind == "silk":
                    torn += 0.042 * np.abs(np.sin(10*u)) * curl
                else:
                    w *= 1 - 0.86 * curl
                return o + np.outer((u * 2 - 1) * w + 0.019 * curl * sx, side) + np.outer(-ln * v + torn, (0, 1, 0)) + np.outer(0.028 + 0.089 * v + 0.024 * curl + 0.010 * np.sin(v * 9 + i) + 0.015 * np.sin(u * np.pi) + 0.012 * np.sin(9 * u + 5 * v), out)
            # Each captured scrap hangs from a wire loop and a peened brass stud.
            loop = [o + out * r + vec(0, y, 0) for r, y in ((0, 0), (0.018, 0.027), (0.035, 0.016), (0.045, -0.014))]
            self.body.append(sweep(loop, [0.010] * 4, srgb("#bc7839"), YARN, bone, sides=7))
            self.body.append(blob(loop[-1], vec(0.012, 0.012, 0.012), srgb("#c99148"), METAL, bone, 9, 6))
            # Press a midrib into each leaf and bind the base of each trophy.
            if kind == "leaf":
                line = tag(np.full(9, 0.5), np.linspace(0.05, 0.94, 9)) + out * 0.005
                self.body.append(sweep(line, np.linspace(0.004, 0.001, 9), srgb("#d0a95c"), WOOD, bone, sides=5))
            for v in (0.16, 0.23):
                line = tag(np.linspace(0, 1, 7), np.full(7, v)) + out * 0.006
                self.body.append(sweep(line, [0.0038] * 7, srgb("#60331f"), YARN, bone, sides=5))
            # Short frayed tie ends sit under each rivet.
            for direction in (-1, 1):
                end = loop[-1] + side * direction * 0.015 + out * 0.022
                tuft = [loop[-1], end, end + vec(0, -0.028, 0) + side * direction * 0.012]
                self.body.append(sweep(tuft, [0.005, 0.004, 0.001], srgb("#955930"), YARN, bone, sides=5))
            self.body.append(sheet(tag, 6, 8, 0.024 if kind == "chip" else 0.018, lambda uv: srgb(col) * (0.12 + 0.46 * smooth(0.18, 0.53, uv[:, 1]))[:, None], dict(leaf=LEAF, chip=WOOD, silk=CLOTH, tin=METAL)[kind], bone))

    def _sting(self):
        gc, tilt = vec(*self.s["gaster_c"]), rot((1, 0, 0), self.s["gaster_tilt"])
        at = lambda z, y=0.0: gc + tilt @ vec(-0.385 * smooth(0.308, 0.535, z), y + 1.5 * z * z, z)
        pts = [at(0.300), at(0.345), at(0.400, 0.010), at(0.455, 0.035), at(0.490, 0.075)]
        part = sweep(pts, [0.0290, 0.0220, 0.0140, 0.0080, 0.0010], srgb("#432633"), METAL, "hips", sides=10)
        t = smooth(0.05, 0.31, -part.v[:, 0])
        part.c[:, :3] = mix(part.c[:, :3], srgb("#18141a"), t)
        self.body.append(part)
        # A flared ferrule seats the sting in the final abdominal segment.
        self.body.append(sweep([at(0.287), at(0.303), at(0.313), at(0.322), at(0.329)],
                               [0.032, 0.041, 0.034, 0.035, 0.026],
                               srgb("#8d4928"), METAL, "hips", sides=12, caps=False))
        for z in (0.375, 0.425):
            for sx in (1, -1):
                a = at(z, 0.012)
                self.body.append(sweep([a, a + tilt @ vec(0.022 * sx, 0.004, -0.010), a + tilt @ vec(0.040 * sx, 0.006, -0.040)], [0.0105, 0.0078, 0.0014], srgb("#432633"), METAL, "hips", sides=6))
        self.body.append(blob(at(0.306), vec(0.031, 0.031, 0.024), COAL, RESIN, "hips", 14, 8))

    def _match(self):
        """Her standard: half a kitchen match, still burning inside its head."""
        from costume import in_hand
        y0, y1, r = -1.08, 0.50, 0.056
        light, char = srgb("#99603c"), SOOT * 1.3

        def shaft(p):
            t = np.clip((p[:, 1] - 0.05) / 0.45, 0, 1)
            rr = 0.007 + 0.014 * smooth(0.075, 0.22, np.abs(p[:, 1])) - 0.005 * t
            q = np.abs(p[:, [0, 2]]) - rr[:, None]
            d = np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - 0.010
            d = d + 0.0035 * noise(p * [1, 0.12, 1], 60, 1) + 0.006 * t * noise(p, 34, 2)
            snap = y0 + 0.05 * np.sin(p[:, 0] * 60) + 0.6 * p[:, 2] + 0.03 * noise(p * [1, 0.1, 1], 90, 3)
            split = 0.005 - np.abs(p[:, 0] - 0.008 + 0.009*np.sin(13*p[:, 1]))
            d = np.maximum(d, np.minimum(split, y0 + 0.17 - p[:, 1]))
            return np.maximum.reduce([d, p[:, 1] - y1, snap - p[:, 1]]) * 0.85

        def tint(p, n):
            k = smooth(0.065, 0.305, p[:, 1] + 0.085 * noise(p * [1, 0.18, 1], 48, 1))
            grain = noise(p * [1, 0.04, 1], 115, 5)
            fibres = light * np.clip(0.85 + grain[:, None], 0.31, 1.25)
            return mix(fibres, char, k)
        parts = [sculpt(shaft, vec(-0.08, y0 - 0.10, -0.08), vec(0.08, y1 + 0.02, 0.08), 0.0050, 2980, tint, WOOD, "hand_r", ao=0.02)]
        o = vec(0, y1 + 0.055, 0)
        lump = lambda p: ellipsoid(p, o, vec(0.082, 0.118, 0.082)) + 0.009 * noise(p, 15, 3)

        # A continuous ash shell with sunken hot veins. Avoid thin cutouts
        # whose triangles fold over the molten core during simplification.
        def fissure(p):
            field = noise(p, 16, 8) + 0.10 * noise(p, 51, 2)
            hot = smooth(0.072, 0.008, np.abs(field))
            return hot * smooth(-0.112, -0.03, p[:, 1] - o[1])

        def crust(p):
            return lump(p) + 0.009 * noise(p, 55, 3) + 0.008 * fissure(p)

        def ash(p, n):
            powder = smooth(-0.22, 0.43, noise(p, 31, 9) + 0.22 * n[:, 1])
            return mix(np.tile(srgb("#211616"), (len(p), 1)), srgb("#805241"), powder)

        head = sculpt(crust, o - 0.16, o + 0.16, 0.004, 4120, ash, HUSK, "hand_r", ao=0.01)
        head.wear = fissure(head.v)
        parts.append(head)
        # Keep the centre bare so the grip closes directly on the match.
        for sign in (-1, 1):
            parts += wrap(vec(0, sign*0.068, 0), vec(0, sign*0.142, 0),
                          0.022, 0.025, 5, 0.008, srgb("#5c3824"),
                          "hand_r", seed=3 + sign, spill=False)
        # Loose bast fibres above and below the grip.
        for i in range(13):
            a = i * 2.4
            out = vec(np.sin(a), 0, np.cos(a))
            root = out * 0.036 + vec(0, (-1)**i * (0.115 + 0.010*np.sin(i)), 0)
            tip = root + out * 0.019 + vec(0.008, 0.028*(-1)**i, 0.005)
            parts.append(sweep([root, (root+tip)*0.5 + out*0.006, tip],
                               [0.0026, 0.0017, 0.0003], srgb("#b68550"), YARN,
                               "hand_r", sides=5, caps=False))
        self.light = dict(bone="hand_r", color="#ff6a20", energy=0.28, range=2.2, at=o)
        in_hand(self, parts, offset=(0, 0.017, 0))


BURN = vec(-0.085, 0.020, -0.130)
SCARS = [(vec(-0.045, 0.085, -0.170), vec(-0.110, -0.075, -0.130), 0.0080), (vec(-0.078, 0.088, -0.150), vec(-0.128, -0.050, -0.105), 0.0065), (vec(-0.030, -0.040, -0.190), vec(-0.110, 0.000, -0.140), 0.0050)]
