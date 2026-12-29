"""Vale: cast amber with threads hung inside it; a long mask of a face, a robe of raw silk with a leaf-fold collar."""
import numpy as np
from sculpt import *
from body import Body, spec
from craft import *
from leads.pip import chain_weights

SILK, SILK_D, JADE = srgb("#d9d6c6"), srgb("#938897"), srgb("#176353")
LEAF_G, THREAD, WOOD_D = srgb("#18805b"), srgb("#e4d8b8"), srgb("#4c3018")


class Vale(Body):
    skin = "amber"
    style = dict(weaver=True, low="folded", left="relaxed", idle_len=6.4, lean=1, energy=0.25, stride=0.96, tempo=0.82, sway=1.3, bob=0.3, swing=0.35, width=0.012, toe=4,
                 stand={"+hips": (0.014, 0, 0), "+hips_r": (0, -5, 0), "+chest": (2, 7, 3), "+head": (3, -4, -3),
                        "arm_r": (0.10, -0.24, -0.62), "arm_r_f": (-0.55, 0.50, -0.65), "arm_r_n": (-0.5, 0.35, 0.8), "arm_r_p": (1, -0.7, 0.2), "grip_r": 0.22,
                        "arm_l": (0.10, -0.32, -0.60), "arm_l_f": (-0.60, 0.30, -0.70), "arm_l_n": (-0.4, 0.6, 0.7), "arm_l_p": (1, -0.7, 0.2), "grip_l": 0.28,
                        "foot_l": (0.030, 0, -0.050), "foot_r": (0.030, 0, 0.045), "foot_r_a": (0, -16)})

    def __init__(self):
        super().__init__(spec(scale=1.625, detail=0.91, torso_tris=9000, head_tris=21000, head_pad=0.08, nose=False,
            head_y=1.425, head_r=(0.124, 0.175, 0.150), muzzle=(0.0, -0.105, -0.036, 0.073, 0.092, 0.106),
            thorax_y=1.060, thorax_r=(0.096, 0.150, 0.080), waist=0.026, shoulder=(0.098, 1.130, 0.004), shoulder2=(0.080, 1.020, -0.004),
            gaster_c=(0.0, 0.830, 0.110), gaster_r=(0.094, 0.098, 0.230), gaster_tilt=-0.30,
            hip=(0.056, 0.850, -0.006), leg=(0.402, 0.386), arm=(0.224, 0.220), arm2=(0.180, 0.176), hand=0.96, foot=0.92, toe=(0.030, 0.124),
            worn="#c98a34", setae=False,
            plates=dict(arm1=((0, 0.0150), (0.12, 0.0175), (0.40, 0.0190), (0.72, 0.0135), (0.90, 0.0175), (1, 0.0150)),
                        arm2=((0, 0.0140), (0.08, 0.0165), (0.28, 0.0180), (0.62, 0.0135), (1, 0.0125)),
                        leg1=((0, 0.0195), (0.10, 0.0255), (0.34, 0.0300), (0.68, 0.0195), (0.84, 0.0155), (0.92, 0.0225), (1, 0.0185)),
                        leg2=((0, 0.0165), (0.07, 0.0205), (0.22, 0.0230), (0.52, 0.0165), (0.82, 0.0135), (1, 0.0140))),
            eye=dict(x=0.069, y=0.029, r=0.099, a=0.058, up=0.039, dn=0.033, slant=0.32, lower_arc=0.29, iris="#23463b", white="#d9b878", lid=0.10, scowl=-0.032, cock=0.004, iris_size=0.044, socket="#7a430f", rim_shade=0.50),
            brow=dict(r=0.0048, len=0.046, y=0.068, drop=0.022, tilt=-0.012, col="#6b3a0c"),
            mouth=dict(y=-0.105, w=0.037, curve=0.010, smirk=0.003, lip=0.0043, lip_col="#c05a22"),
            antenna=(0.180, 0.230, 0.200), ant_dir=((0.22, 1, 0.20), (0.50, 0.95, 0.60), (0.60, 0.10, 0.90)), ant_r=0.82,
            shell="#b36a16", face="#c88024", dark="#4a2608", accent="#176353"))
        self._pincers()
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
            d = ellipsoid(q, vec(0, 1.105, 0.002), vec(0.103, 0.085, 0.083) + grow)
            d = union(d, ellipsoid(q, vec(0.084, 1.132, 0.004), vec(0.032, 0.030, 0.036) + grow), 0.022)
            d = union(d, ellipsoid(q, vec(0, 0.980, 0.004), vec(0.049, 0.120, 0.046) + grow), 0.036)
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
            d = union(d, capsule(q, vec(0, 0.060, 0.010), vec(0, 0.087, 0.116), 0.110, 0.043), 0.05)
            d = union(d, ellipsoid(a, vec(0.063, -0.047, -0.086), vec(0.042, 0.036, 0.043)), 0.040)
            d = union(d, ellipsoid(a, vec(0, -0.162, -0.082), vec(0.034, 0.026, 0.030)), 0.040)
            # One clean ridge from brow to mouth; edge of the mask runs behind the cheek.
            d = union(d, capsule(q, vec(0, 0.110, -0.128), vec(0, -0.050, -0.158), 0.007, 0.010), 0.030)
            edge = q[:, 2] + 0.012 - 0.22 * q[:, 1]
            d = d - 0.0055 * smooth(0.004, -0.004, edge)
            # Blend shallow dimples into the mask under the moving lip corners.
            corner = (a[:, 0] - 0.037)**2 + (a[:, 1]+0.097)**2
            d += 0.0018 * np.exp(-corner/0.00020) * smooth(-0.055, -0.10, q[:, 2])
            lower_lip = (q[:, 1] + 0.115 - 3.5 * q[:, 0]**2) / 0.009
            d -= 0.003 * np.exp(-lower_lip**2 - (q[:, 0]/0.033)**4) * smooth(-0.055, -0.10, q[:, 2])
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
                    d = groove(d, np.where(q[:, 2] > 0.02, q[:, 2] - k - 0.30 * q[:, 1], 1), 0.0065, 0.0030)
            return d
        return f

    def paint(self, base, top=1.18, bottom=0.72):
        g, c = super().paint(base, 1.12, 0.80), self.head_c

        def f(p, n):
            col = g(p, n)
            # Poured in swirls: honey against dark syrup.
            swirl = np.sin((p[:, 1] * 9 + p[:, 0] * 4 + 1.6 * noise(p, 5, 3)) * 2.2)
            col = mix(col, srgb("#854407"), smooth(0.35, 0.95, swirl) * 0.50)
            col = mix(col, srgb("#e9a52d"), smooth(-0.5, -0.95, swirl) * 0.45)
            # Weaver's marks: three fine pale lines drawn down from each eye.
            q = np.abs((p - c) * [1, 0, 0]) + (p - c) * [0, 1, 1]
            for u, v in MARKS:
                col = mix(col, srgb("#dcc48a"), np.exp(-(capsule(q, u, v, 0.0) / 0.0036) ** 2) * 0.9)
            # Follow the curved face in projection, independent of cheek depth.
            front = smooth(-0.05, -0.10, q[:, 2])
            for i in range(3):
                v = (-q[:, 1] - 0.022 + 0.004*i) / (0.066 - 0.011*i)
                x = 0.046 + 0.015*i - 0.014*v + 0.003*np.sin(v*5 + i + np.sign(p[:, 0]))
                mark = np.exp(-((q[:, 0]-x)/0.003)**2) * smooth(0, 0.14, v) * smooth(1, 0.7, v)
                col = mix(col, srgb("#ffe5a2"), front * mark * 0.60)
            # Warm contact shade where the paired pincers meet the cheek.
            base = np.linalg.norm((q[:, :2] - [0.057, -0.106])/[0.022, 0.019], axis=1)
            col *= (1 - 0.86 * front * np.exp(-base*base))[:, None]
            # The seed and its tuft sit behind the curved rear surface.
            back = smooth(0.055, 0.115, q[:, 2])
            tuft = np.exp(-((q[:, 0]/0.008)**2 + ((q[:, 1]-0.052)/0.019)**2))
            col = mix(col, srgb("#522912"), tuft*back)
            for angle in np.linspace(0, 1.1, 5):
                stem = capsule(q, vec(0, 0.060, 0), vec(0.050*np.sin(angle), 0.060+0.056*np.cos(angle), 0), 0)
                # Project onto the curved mask, independent of the shell thickness.
                strand = np.sqrt(np.maximum(0, stem*stem - q[:, 2]**2))
                col = mix(col, srgb("#ffe6a7"), np.exp(-(strand/0.003)**2)*back*0.85)
            return col
        return f

    def plated(self, a, b, prof, bone, spines=(), deep=1.12):
        # Store the sculpted local radius in the shell wear channel. Narrow
        # hinges transmit more light than the thick centre of a segment.
        start = len(self.body)
        super().plated(a, b, prof, bone, spines, deep)
        distances, radii = np.array(prof).T
        for plate in self.body[start:start+2]:
            t = (a[1] - plate.v[:, 1]) / (a[1] - b[1])
            plate.wear = np.clip(np.interp(t, distances, radii) / 0.035, 0, 1)

    def _hand(self, w, bone, k):
        start = len(self.body)
        super()._hand(w, bone, k)
        # Slim the phalanges around their own centres without moving the joints.
        for part in self.body[start+2:]:
            rings = part.v.reshape(-1, 9, 3)
            axis = rings[:, :8].mean(axis=1, keepdims=True)
            along = np.linspace(0, 1, len(rings))[:, None, None]
            rings[:] = axis + (rings - axis) * (0.80 - 0.24 * along)
            # Turn the distal pad into the thread, leaving the knuckle seated.
            if part.weights[0][0].startswith("fing2"):
                side = 1 if part.weights[0][0].endswith("_r") else -1
                rings[:, :, 0] -= side * 0.012 * along[:, :, 0]**2
            part.n[:] = grid_normals(part.v, part.f)
            part.rest, part.rest_n = part.v.copy(), part.n.copy()

    def _eye_parts(self):
        super()._eye_parts()
        # Follow the lid curvature all the way out to the raised shell rim.
        e = self.s["eye"]
        t = np.linspace(0.11, 2.84, 46)
        x = e["a"] * np.sign(np.cos(t)) * np.abs(np.cos(t))**0.90
        y = e["up"] * np.sin(t)**0.9 + e["slant"]*x
        z = -np.sqrt((e["r"]+0.006)**2 - x*x - y*y)
        edge = self.eye_c + np.stack([x, y, z], 1) @ self.eye_rot.T
        skin, _ = self.on_head(edge[:, 0], edge[:, 1] - self.head_c[1], 0.003)
        edge[:, 2] = np.minimum(skin[:, 2], edge[:, 2]) - 0.004
        ink = srgb("#301918")
        lid = sweep(edge, np.linspace(0.0044, 0.001, len(t)), ink, HUSK, "lid_u_r", sides=7)
        self.both(lid)
        for i in range(3):
            root = edge[5 + 4*i]
            self.both(sweep([root, root + [0.011, 0.003, -0.012],
                             root + [0.025 - 0.004*i, 0.016 + 0.003*i, -0.024]],
                            [0.0042, 0.0028, 0.0004], ink, HUSK, "lid_u_r", sides=8))

    def _mouth(self):
        super()._mouth()
        # Allow for the chord between the smile and open-mouth morphs
        # crossing the curved cheek. Keep lip and opening together.
        for part in self.mouth:
            part.move(t=(0, 0, -0.0025))

    def _pincers(self):
        # Dark inner cutting edges on translucent honey tips.
        root, _ = self.on_head(np.array([0.057]), np.array([-0.106]), 0.0)
        t = np.linspace(0, 1, 15)
        path = root + np.stack([0.011*t - 0.025*t**3, -0.041*t**1.6, 0.008 - 0.065*t + 0.021*t*t], 1)
        r = np.interp(t, [0, 0.24, 0.63, 1], [0.009, 0.012, 0.008, 0.0005])
        jaw = sweep(path, r, srgb("#893c0e"), GLOSS, "head", sides=16, up=(1, 0, 0))
        jaw.c[:, :3] = mix(jaw.c[:, :3], srgb("#ffbc42"), smooth(0.006, 0.043, root[0, 1] - jaw.v[:, 1]))
        self.both(jaw)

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
            fold = np.sin(line * 2 * np.pi / 0.091 + 0.72 * noise(p, 9, 4))
            pinch = np.exp(-((p[:, 1]-0.976)/0.072)**2)
            tuck = np.sin(np.arctan2(p[:, 0], -p[:, 2])*7 + p[:, 1]*18)
            d = chest(p) - 0.018 - 0.006 * fold - 0.006 * tuck * pinch
            top = p[:, 1] - 1.118 - 0.55 * p[:, 0]
            return np.maximum.reduce([d, top, 0.905 - p[:, 1], -(chest(p) - 0.002)]) * 0.9

        def dye(p, n):
            line = p[:, 1] - 1.0 - 0.62 * p[:, 0]
            k = 0.5 + 0.5 * np.sin(line * 2 * np.pi / 0.091 + 0.72 * noise(p, 9, 4))
            return mix(np.tile(SILK, (len(p), 1)), SILK_D, (1 - k) * 0.6)

        def weights(v):
            up = smooth(wy - 0.03, wy + 0.03, v[:, 1])
            return [("hips", 1 - up), ("chest", up)]
        part = sculpt(bodice, vec(-0.17, 0.89, -0.13), vec(0.17, 1.24, 0.13), 0.0044, 7450, dye, CLOTH, weights, ao=0.02)
        part.suv = np.stack([np.arctan2(part.rest[:, 0], -part.rest[:, 2]) * 0.08, part.rest[:, 1]], 1)
        self.body.append(part)
        phi = np.linspace(0, 2 * np.pi, 46)
        q, _ = self.around(phi, np.full(46, 0.930) + 0.010 * np.sin(phi), 0.020)
        self.body.append(sweep(q, [0.0150] * 46, JADE, CLOTH, "chest", sides=9, caps=False, up=(0, 1, 0), squash=(0.55, 1.4)))
        # A fitted leaf-green sash crosses the silk, edged with spun gold.
        for y, r, color in ((0.952, 0.016, JADE), (0.969, 0.0034, THREAD), (0.913, 0.0034, THREAD)):
            band, _ = self.around(phi, y + 0.010*np.sin(phi), 0.024)
            self.body.append(sweep(band, [r]*len(band), color, CLOTH, "chest", sides=8,
                                   caps=False, up=(0, 1, 0), squash=(0.64, 1.15)))
        self.cape = []
        # Three long panels of different length fall from the sash: a full one on her right, a slip on her left, a train behind.
        for k, (a0, wide, ln, flare, seed) in enumerate(((1.50, 1.12, 0.535, 0.135, 1), (-1.40, 0.88, 0.420, 0.112, 2), (np.pi, 1.96, 0.529, 0.149, 3))):
            rear = k == 2

            def place(s, v, a0=a0, wide=wide, ln=ln, flare=flare, seed=seed, rear=rear):
                az = a0 + s * wide * 0.5 * (1 + 0.12 * v)
                r = 0.086 + 0.040 * smooth(0, 0.2, v) + flare * v ** 1.1
                if not rear:
                    # Open the walking slit over each thigh before the knee rises.
                    r += 0.060 * smooth(0.012, 0.21, v)
                pleat = 0.027 * np.sin(s * 9 + seed + 1.5 * v) * smooth(0.04, 0.5, v)
                y = 0.925 - ln * v + 0.060 * s * v
                if rear:
                    # Rise from the sash over the tip of the upturned abdomen.
                    # Keep the peak above it before the first swinging joint.
                    hood = np.exp(-(s * 1.48)**2)
                    r += (0.255 * smooth(0.0, 0.18, v) + 0.052 * np.exp(-((v-0.19)/0.15)**2)) * hood
                    y += 0.213 * np.sin(np.pi * np.clip(v/0.26, 0, 1)) * hood
                    y += 0.13 * smooth(0.29, 1.0, v) * hood
                    y += v*v * (0.127 * smooth(-0.86, 0.32, s) - 0.020)
                    pleat += 0.020 * np.cos(19*s + 1.8*v) * smooth(0.02, 0.20, v)
                    pleat += 0.034 * np.sin(14*s - v*3.2) * smooth(0.10, 0.45, v)
                rr = r + pleat
                return np.stack([rr * np.sin(az), y, 0.006 - rr * np.cos(az)], 1)
            tops = (0.20, 0.45, 0.72)
            mid = place(np.zeros(4), np.array(tops + (1.0,)))
            names = ["robe%d_%d" % (k + 1, i + 1) for i in range(3)]
            for i in range(3):
                self.bone(names[i], names[i - 1] if i else "hips", mid[i])
            self.spring(names, mid[-1], stiff=6.0, drag=3.4, weight=6.0, flutter=1.8)
            ch = chain_weights(["hips"] + names, (0.0,) + tops)

            def train(s, v, side, rear=rear, place=place):
                # Overlap at the waist, open behind the knees. The silk and
                # its embroidery share the same cut and skinning.
                if not rear:
                    return place(s, v)
                slit = -0.05 + 0.77 * smooth(0.21, 0.72, v)
                x = side * (slit + (1-slit) * (s+1)*0.5)
                p = place(x, v)
                p[:, 2] += side * 0.006 * (1-s) * 0.5
                return p


            def silk(uv, seed=seed):
                s, v = uv[:, 0] * 2 - 1, uv[:, 1]
                c = mix(np.tile(SILK, (len(uv), 1)), SILK_D, smooth(0.2, -0.8, np.sin(s * 9 + seed + 1.5 * v)) * 0.55)
                # Dipped hem: jade climbing the cloth, and a woven border of small leaves.
                c = mix(c, JADE, smooth(0.60, 0.95, v + 0.05 * np.sin(s * 13 + seed)) * 0.85)
                return mix(c, JADE, smooth(0.94, 1.0, v))
            for side in ((1, -1) if rear else (1,)):
                def panel(u, v, side=side):
                    return train(u*2-1, v, side)
                self.cape.append(sheet(panel, 26 if rear else 36, 34, 0.0065, silk, CLOTH,
                                       lambda uv, p, ch=ch: ch(uv[:, 1])))
            # A second, shorter bias-cut layer falls from the same spring chain.
            def cut_length(s, rear=rear, seed=seed):
                length = 0.53 + 0.13*s + 0.034*np.sin(7*s + seed)
                return 0.33 + 0.26*s*s + 0.09*s + 0.035*np.cos(11*s) if rear else length

            def overlay(u, v):
                s = 2*u - 1
                p = place(s, v * cut_length(s))
                normal = p * [1, 0, 1]
                normal /= np.linalg.norm(normal, axis=1, keepdims=True)
                # Gather the upper silk in long tapered pleats which unfurl
                # towards the contrasting rolled border.
                fold = np.sin(17*s + 2*np.sin(3*s + v) - 3.1*v + seed)
                pinch = smooth(0.02, 0.28, v) * (1 - 0.48*v)
                roll = 0.009 * np.exp(-((v - 0.955)/0.043)**2)
                rise = (0.020 if rear else 0.013) * pinch * (1 + fold)
                p[:, 1] += 0.32 * rise
                return p + normal * (0.008 + 0.018*v**2 + rise + roll)[:, None]

            def border(uv):
                u, v = uv.T
                base = mix(np.tile(SILK, (len(u), 1)), JADE, 0.07 + 0.89*smooth(0.42, 0.92, v))
                s = u*2 - 1
                fold = np.sin(17*s + 2*np.sin(3*s + v) - 3.1*v + seed)
                base *= (0.78 + 0.22*fold)[:, None]
                petal = np.sin(19*s + 4*v)**2 + ((v-0.675)/0.102)**2
                base = mix(base, THREAD, 0.84*smooth(0.65, 0.12, petal))
                trim = smooth(0.92, 0.985, v) + 0.55*np.exp(-((v-0.83)/0.022)**2)
                return mix(base, srgb("#d3b878"), trim)

            def drape(uv, p, ch=ch, seed=seed):
                s = 2*uv[:, 0]-1
                return ch(uv[:, 1]*cut_length(s))

            self.cape.append(sheet(overlay, 49 if rear else 33, 24, 0.005, border, CLOTH, drape))
            # Set the rolled piping into the folded layer with matching weights.
            u = np.linspace(0, 1, 82)
            line = overlay(u, np.full_like(u, 0.958))
            piping = sweep(line, [0.004]*len(u), srgb("#b08a4b"), HUSK, names[-1],
                           sides=5, caps=False)
            piping.weights = ch(np.repeat(0.958*cut_length(2*u-1), 6))
            self.cape.append(piping)
            # Running stitches cross the dipped border and move with the last link.
            for side in ((1, -1) if rear else (1,)):
                for centre in np.linspace(-0.94, 0.94, 12):
                    u = np.linspace(-1, 1, 5)
                    seam = train(centre + 0.028*u, 0.905 + u*0.012, side)
                    normal = seam * [1, 0, 1]
                    normal /= np.linalg.norm(normal, axis=1, keepdims=True)
                    seam += normal * (0.010 - 0.011*u*u)[:, None]
                    self.cape.append(sweep(seam, [0.0032]*5, THREAD, CLOTH, names[-1],
                                           sides=5, caps=False))
                # Loose warp threads trail from the hem.
                rng = np.random.default_rng(seed)
                for u in np.linspace(-0.92, 0.92, 11):
                    o = train(np.array([u, u]), np.array([0.96, 1.0]), side)
                    t = np.linspace(0, 1, 6)
                    tail = o[1] + np.outer(t * rng.uniform(0.04, 0.10), (o[1] - o[0]) / np.linalg.norm(o[1] - o[0])) + np.outer(0.008 * np.sin(t * 4 + u * 9), (1, 0, 0.4))
                    self.cape.append(sweep(list(tail), list(0.0026 * (1 - 0.5 * t)), THREAD, CLOTH, names[-1], sides=4, caps=False))

    def _collar(self):
        """Two living leaves folded and stitched, as her people build: high on her right, low on her left."""
        # The folded leaf bases tuck into a silk binding anchored to the chest.
        phi = np.linspace(0, 2*np.pi, 73)
        for i in range(3):
            height = 1.144 + 0.008*i - 0.013*np.cos(phi)
            band, _ = self.around(phi, height, 0.022)
            self.body.append(sweep(band, [0.009]*len(phi), (JADE, THREAD, LEAF_G)[i],
                                   CLOTH, "chest", sides=7, caps=False, up=(0, 1, 0)))
        for az0, az1, h, hue in ((0.35, 3.19, 0.150, LEAF_G), (-0.30, -3.11, 0.085, LEAF_G * 0.85)):
            def fold(u, v, az0=az0, az1=az1, h=h):
                a = az0 + (az1 - az0) * u
                q, d = self.around(a, np.full(len(u), 1.172), 0.012)
                tall = h * np.sin(np.pi * np.clip(u * 0.92 + 0.04, 0, 1)) ** 0.55
                return q + d * (0.003 + 0.095 * v ** 1.2 + 0.028 * np.sin(np.pi * v) * smooth(0.44, 0.83, v))[:, None] + np.outer(tall * v - 0.020, (0, 1, 0)) - np.outer(0.012 * v ** 4, (0, 1, 0))

            def dye(uv, hue=hue):
                s = uv[:, 1]
                vein = np.clip(np.cos((uv[:, 0] * 11 - s * 1.4) * 2 * np.pi), 0, 1) ** 10
                c = np.tile(hue, (len(uv), 1)) * (0.8 + 0.4 * s)[:, None]
                c = mix(c, hue * 1.8 + 0.02, vein * 0.5)
                return mix(c, srgb("#8a6a2a"), smooth(0.93, 1.0, s) * 0.8)
            self.body.append(sheet(fold, 40, 12, 0.0055, dye, LEAF, "chest"))
            # Raised branching ribs follow the leaf surface out from the binding.
            for rib in range(1, 8):
                t = np.linspace(0, 1, 9)
                path = fold(rib/9 + 0.115*t, 0.04 + t*0.87)
                path[:, 1] += 0.003
                self.body.append(sweep(path, 0.0028 - 0.0023*t, srgb("#84b568"),
                                       LEAF, "chest", sides=5, up=(0, 1, 0)))
        # Silk stitches bind the leaves at the nape.
        for a in (np.pi,):
            for i in range(4):
                q, d = self.around(np.array([a - 0.16, a + 0.16]), np.array([1.158 + 0.010 * i, 1.166 + 0.010 * i]), 0.028 + 0.012 * i)
                self.body.append(sweep(list(q), [0.0045, 0.0045], THREAD, CLOTH, "chest", sides=5))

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
