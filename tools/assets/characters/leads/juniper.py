"""Juniper: carved, oiled chestnut with pegged joints; teal wrap, resin goggles, a belt of drills."""
import numpy as np
from sculpt import *
from body import Body, spec
from craft import *

TEAL, TEAL_D, HIDE = srgb("#1c6f78"), srgb("#124e58"), srgb("#6b3f22")
CREAM, BRASS, STEEL = srgb("#d8c49a"), srgb("#c08a34"), srgb("#8e9496")
PALE = srgb("#d3a468")


def torus(centre, normal, r, thick, colour, kind, bone, sides=8, n=30, wave=None):
    fr = frame(np.asarray(normal, float) / np.linalg.norm(normal), (0.1, 0.2, 1))
    t = np.linspace(0, 2 * np.pi, n + 1)
    rr = r * (1 + (wave(t) if wave else 0))
    p = np.asarray(centre, float) + np.outer(np.cos(t) * rr, fr[:, 0]) + np.outer(np.sin(t) * rr, fr[:, 2])
    return sweep(p, [thick] * (n + 1), colour, kind, bone, sides=sides, caps=False, up=fr[:, 1])


class Juniper(Body):
    skin = "chestnut"
    style = dict(hold="tool", left="hip", low="hips", idle_len=2.9, lean=7, energy=1.25, stride=0.96, tempo=1.1, width=0.012, sway=1.2,
                 stand={"+hips": (0.022, -0.012, 0.0), "+hips_r": (0, 6, -5), "+chest": (0, -6, 6), "+neck": (0, 2, -2), "+head": (2, 0, 5),
                        "low_r": (0.10, -0.42, -0.62), "low_r_f": (-0.9, 0.0, -0.4), "low_r_n": (-0.1, 1, 0.1), "low_r_p": (1, -0.4, 0.2),
                        "low_l": (0.06, -0.62, 0.46), "low_l_f": (-0.9, -0.4, 0.1), "low_l_n": (0.1, 0, 1), "low_l_p": (1, 0, 0.6),
                        "foot_r": (0.020, 0, 0.0), "foot_r_a": (0, -8), "foot_l": (0.075, 0, -0.075), "foot_l_a": (0, -30)})

    def __init__(self):
        super().__init__(spec(scale=1.345, detail=0.62,
            head_y=1.315, head_r=(0.180, 0.158, 0.172), muzzle=(0.0, -0.085, -0.050, 0.092, 0.100, 0.118),
            thorax_y=0.965, thorax_r=(0.108, 0.150, 0.088), waist=0.030, shoulder=(0.106, 1.040, 0.004), shoulder2=(0.086, 0.930, -0.004),
            gaster_c=(0.0, 0.712, 0.130), gaster_r=(0.108, 0.112, 0.240), gaster_tilt=-0.12,
            hip=(0.066, 0.745, -0.004), leg=(0.342, 0.333), arm=(0.190, 0.186), arm2=(0.150, 0.150), hand=0.98, foot=0.92,
            # Turned spindles: a swell, a bead and a cove at every hinge.
            worn="#c08a52", setae=False,
            plates=dict(arm1=((0, 0.0165), (0.12, 0.0205), (0.38, 0.0225), (0.66, 0.0150), (0.80, 0.0128), (0.88, 0.0195), (0.93, 0.0150), (1, 0.0175)),
                        arm2=((0, 0.0150), (0.08, 0.0190), (0.26, 0.0215), (0.58, 0.0150), (0.84, 0.0125), (0.93, 0.0165), (1, 0.0145)),
                        leg1=((0, 0.0215), (0.10, 0.0300), (0.34, 0.0375), (0.66, 0.0235), (0.82, 0.0165), (0.89, 0.0265), (0.94, 0.0200), (1, 0.0235)),
                        leg2=((0, 0.0195), (0.07, 0.0240), (0.24, 0.0290), (0.52, 0.0195), (0.80, 0.0150), (1, 0.0160))),
            limbs=dict(arm1=(0.0190, 0.0200, 0.0180, 0.0175, 0.0190), arm2=(0.0190, 0.0215, 0.0190, 0.0155, 0.0150),
                       leg1=(0.0250, 0.0310, 0.0290, 0.0225, 0.0225), leg2=(0.0215, 0.0265, 0.0225, 0.0165, 0.0165)),
            eye=dict(x=0.082, y=0.004, r=0.128, a=0.070, up=0.055, dn=0.040, slant=0.13, iris="#3f9a57", lid=0.02, scowl=0.0, cock=0.012, socket="#5e3218", rim_shade=0.62),
            brow=dict(r=0.0095, len=0.052, y=0.076, drop=0.020, tilt=0.004, col="#3a1a0c"),
            mouth=dict(y=-0.098, w=0.046, curve=0.014, smirk=0.005, lip=0.0050, lip_col="#8a5030"),
            antenna=(0.130, 0.165, 0.150), ant_dir=((0.18, 1, 0.25), (0.62, 1.0, 0.42), (1.0, 0.15, -0.10)), ant_r=0.92,
            shell="#7d4c2a", face="#94602f", dark="#2a130a", accent="#137f86"))
        self._pegs()
        self._wrap_top()
        self._goggles()
        self._freckles()
        self._belt()
        self._tool()

    # -- sculpt ----------------------------------------------------------
    def chest_sdf(self, grow=0.0):
        ny, head = self.neck_y, self.pos("head")

        def f(p):
            q = p.copy()
            q[:, 0] = np.abs(q[:, 0])
            d = ellipsoid(q, vec(0, 1.010, 0.002), vec(0.108, 0.086, 0.080) + grow)
            d = union(d, ellipsoid(q, vec(0.090, 1.040, 0.004), vec(0.036, 0.036, 0.040) + grow), 0.024)
            d = union(d, ellipsoid(q, vec(0, 0.885, 0.006), vec(0.058, 0.105, 0.054) + grow), 0.036)
            return union(d, capsule(p, vec(0, ny - 0.05, 0), head + [0, 0.02, 0], 0.034 + grow, 0.030 + grow), 0.028)
        return f

    def torso_sdf(self):
        s = self.s
        gc, tilt = vec(*s["gaster_c"]), rot((1, 0, 0), s["gaster_tilt"])
        chest = self.chest_sdf()

        def f(p):
            d = chest(p)
            # A slender spindle, turned on a lathe: beads, coves and a fine finial.
            g = (p - gc) @ tilt
            g[:, 1] -= 0.8 * np.maximum(g[:, 2], 0) ** 2
            front, back = 0.120, 0.300
            t = np.where(g[:, 2] < 0, -g[:, 2] / front, g[:, 2] / back)
            prof = np.clip(1 - np.clip(t, 0, 1) ** 2.0, 0, 1) ** 0.62
            rad = np.hypot(g[:, 0], g[:, 1])
            e = np.where(t < 1, (rad - 0.112 * prof) * 0.85, 9.0)
            e = np.minimum(e, np.linalg.norm(g - [0, 0, back], axis=1))
            e = np.where(g[:, 2] < 0, ellipsoid(g, vec(0, 0, 0), vec(0.1085, 0.112, front)), e)
            e = union(e, np.linalg.norm(g - [0, 0, back - 0.004], axis=1) - 0.020, 0.012)
            for z in (0.030, 0.108, 0.180, 0.236):
                e = groove(e, g[:, 2] - z, 0.0060, 0.0085)
                e = e - 0.0060 * np.exp(-((g[:, 2] - z - 0.020) / 0.009) ** 2)
            d = union(d, ellipsoid(p, vec(0, 0.826, 0.030), vec(0.040, 0.024, 0.044)), 0.012)
            return union(d, e, 0.016)
        return f

    def head_sdf(self, carve=True):
        base = super().head_sdf(carve)
        c = self.head_c

        def f(p):
            q = p - c
            a = q.copy()
            a[:, 0] = np.abs(a[:, 0])
            d = base(p)
            # Heart: two lobes on the crown, high cheekbones, a neat pointed chin.
            d = union(d, ellipsoid(a, vec(0.070, 0.070, 0.030), vec(0.098, 0.098, 0.120)), 0.05)
            # The heart shows from the front only; behind, the lobes close into one smooth burr.
            d = union(d, ellipsoid(a, vec(0, 0.062, 0.062), vec(0.128, 0.112, 0.122)), 0.05)
            d = d + 0.022 * np.exp(-(a[:, 0] / 0.040) ** 2) * smooth(0.07, 0.15, q[:, 1]) * smooth(0.02, -0.06, q[:, 2])
            d = union(d, ellipsoid(a, vec(0.104, -0.052, -0.098), vec(0.036, 0.024, 0.036)), 0.030)
            d = union(d, ellipsoid(a, vec(0, -0.166, -0.100), vec(0.030, 0.024, 0.030)), 0.035)
            # Planes left by the knife along the jaw.
            d = d + 0.0035 * smooth(0.0, 0.006, a[:, 0] * 0.75 - q[:, 1] * 0.55 - 0.142 + 0.2 * q[:, 2])
            if carve:
                # Whittled bands that sweep back to a twist, like a turned knob.
                for k in (0.050, -0.010, -0.066):
                    seam = np.where(q[:, 2] > 0.030, q[:, 1] - k + 0.30 * a[:, 0] - 0.10 * q[:, 2], 1)
                    d = groove(d, seam, 0.0045, 0.0045)
            return d
        return f

    def paint(self, base, top=1.18, bottom=0.72):
        g = super().paint(base, 1.14, 0.72)

        def f(p, n):
            col = g(p, n)
            return col
        return f

    # -- costume ---------------------------------------------------------
    def around(self, f, phi, y, off, centre=(0, 0, 0), start=0.40):
        d = np.stack([np.sin(phi), np.zeros(len(phi)), -np.cos(phi)], 1)
        o = np.stack([np.full(len(phi), centre[0]), y, np.full(len(phi), centre[2])], 1)
        r = np.full(len(phi), start)
        for _ in range(70):
            r -= np.clip(f(o + d * r[:, None]) - off, -0.02, 0.02) * 0.8
        return o + d * r[:, None], d

    def _pegs(self):
        """Pale dowels through every hinge, cut flush but never quite."""
        for bone, r, w in (("arm2_r", 0.0085, 0.0225), ("low2_r", 0.0075, 0.0190), ("leg2_r", 0.0105, 0.0265), ("leg1_r", 0.0110, 0.0330)):
            c = self.pos(bone)
            self.both(sweep([c - [w, 0, 0], c - [w * 0.5, 0, 0], c + [w * 0.5, 0, 0], c + [w, 0, 0]], [r, r * 1.05, r * 1.05, r], PALE, self.kind, bone, sides=9))

    def _wrap_top(self):
        chest = self.chest_sdf()

        def cloth(p):
            q = p.copy()
            # Folds radiate from the waist knot at her left side.
            a = np.arctan2(p[:, 1] - 0.86, p[:, 0] + 0.10)
            fold = np.sin(a * 17 + 1.6 * np.sin(p[:, 1] * 24)) * smooth(0.02, 0.09, np.hypot(p[:, 0] + 0.10, p[:, 1] - 0.86))
            d = chest(q) - 0.0150 - 0.0036 * fold * (p[:, 2] < 0.02)
            # The upper panel crosses over from her right shoulder.
            over = (p[:, 1] - 0.985) + 0.95 * p[:, 0]
            d = d - np.where(p[:, 2] < 0.01, 0.0075 * smooth(-0.003, 0.003, -over), 0)
            d = groove(d, np.where(p[:, 2] < 0.01, over, 1), 0.004, 0.004)
            # Open V at the neck, straight hem at the waist.
            vee = np.where(p[:, 2] < 0, 0.046 + 0.55 * (1.085 - p[:, 1]) * -1, 0.054)
            neck = 1.074 - 0.30 * np.maximum(-p[:, 2], 0) * smooth(0.09, 0.0, np.abs(p[:, 0])) * 2.2
            hem = 0.846 + 0.010 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 3)
            return np.maximum.reduce([d, p[:, 1] - neck, hem - p[:, 1], -(chest(q) - 0.002)])
        wy = self.waist_y

        def weights(v):
            up = smooth(wy - 0.03, wy + 0.03, v[:, 1])
            return [("hips", 1 - up), ("chest", up)]

        def dye(p, n):
            k = 1 + 0.10 * noise(p, 16, 2) + 0.22 * smooth(0.90, 1.05, p[:, 1])
            return TEAL * k[:, None]
        top = sculpt(cloth, vec(-0.17, 0.83, -0.13), vec(0.17, 1.10, 0.13), 0.0048, 7000, dye, CLOTH, weights, ao=0.02)
        top.suv = np.stack([np.arctan2(top.rest[:, 0], -top.rest[:, 2]) * 0.10, top.rest[:, 1]], 1)
        self.body.append(top)
        # A rolled collar in the paler lining, following the V.
        phi = np.linspace(-0.28, 2 * np.pi - 0.42, 46)
        y = 1.066 - 0.085 * np.exp(-((np.minimum(phi, 2 * np.pi - phi)) / 0.55) ** 2)
        p, _ = self.around(chest, phi, y, 0.021)
        self.body.append(sweep(p, 0.0125 * (1 + 0.10 * np.sin(phi * 5)), CREAM, CLOTH, "chest", sides=9, squash=(1.0, 0.8)))
        # Sleeves pushed up and tied: a gathered puff with a cord round it.
        sh, el = self.pos("arm1_r"), self.pos("arm2_r")

        def puff(p):
            q = p - sh
            t = -q[:, 1]
            a = np.arctan2(q[:, 2], q[:, 0])
            r = 0.020 + 0.036 * np.exp(-((t - 0.030) / 0.044) ** 2) + 0.012 * smooth(0.082, 0.105, t)
            r = r * (1 + 0.085 * np.sin(a * 9 + 14 * t) * smooth(-0.02, 0.03, t))
            d = (np.hypot(q[:, 0], q[:, 2]) - r) * 0.8
            return np.maximum.reduce([d, -(t + 0.034), t - 0.112])
        sleeve = sculpt(puff, sh - [0.08, 0.13, 0.08], sh + [0.08, 0.05, 0.08], 0.0055, 1500, dye, CLOTH, "arm1_r", ao=0.02)
        sleeve.suv = np.stack([np.arctan2(sleeve.rest[:, 2] - sh[2], sleeve.rest[:, 0] - sh[0]) * 0.05, sleeve.rest[:, 1]], 1)
        self.both(sleeve)
        for part in wrap(sh + [0, -0.078, 0], sh + [0, -0.090, 0], 0.030, 0.030, 2, 0.0050, CREAM, "arm1_r", seed=2):
            self.both(part)
        # Broad sash, knotted at the back, two ends that swing.
        phi = np.linspace(0, 2 * np.pi, 44)
        for i, (yy, off) in enumerate(((0.862, 0.024), (0.840, 0.026))):
            p, _ = self.around(chest, phi, yy + 0.010 * np.sin(phi + i), off)
            self.body.append(sweep(p, [0.0135] * 44, TEAL_D, CLOTH, "chest" if i == 0 else "hips", sides=8, caps=False, squash=(0.55, 1.15) if False else None))
        knot = vec(0.0, 0.862, 0.098)
        self.body.append(sculpt(lambda p: ellipsoid(p, knot, vec(0.030, 0.024, 0.022)) + 0.003 * np.sin((p[:, 0] + p[:, 1]) * 150), knot - 0.05, knot + 0.05, 0.0055, 500, TEAL_D, CLOTH, "chest", ao=0.02))
        for k, (dx, ln, seed) in enumerate(((-0.095, 0.40, 1), (0.115, 0.33, 2))):
            pts = [knot, knot + vec(dx * 0.35, 0.020, 0.040), knot + vec(dx, -0.05, 0.090), knot + vec(dx * 1.5, -ln * 0.55, 0.120), knot + vec(dx * 1.8, -ln, 0.130)]
            t = np.linspace(0, 1, 5)
            tt = np.linspace(0, 1, 22)
            path = np.stack([np.interp(tt, t, [p[i] for p in pts]) for i in range(3)], 1)
            for _ in range(4):
                path[1:-1] = (path[:-2] + 2 * path[1:-1] + path[2:]) / 4
            names = ["sash%d_%d" % (k + 1, i + 1) for i in range(3)]
            at = (0.25, 0.50, 0.75)
            for i in range(3):
                self.bone(names[i], names[i - 1] if i else "chest", path[int(at[i] * 21)])
            self.spring(names, path[-1], stiff=4.0, drag=2.4, weight=7.0, flutter=4.0)

            def place(u, v, path=path, seed=seed):
                i = v * 21
                c = np.stack([np.interp(i, np.arange(22), path[:, j]) for j in range(3)], 1)
                half = 0.018 + 0.030 * smooth(0, 0.5, v)
                s = u * 2 - 1
                c[:, 0] += s * half
                c[:, 2] += 0.012 * np.sin(s * 3 + v * 6 + seed) + 0.006 * np.sin(v * 13)
                c[:, 1] -= 0.030 * s * v ** 6 * (1 if seed == 1 else -1)
                return c

            def weigh(uv, pts_, names=names):
                rest, out = np.ones(len(uv)), []
                for i in (2, 1, 0):
                    w = smooth(at[i] - 0.12, at[i] + 0.12, uv[:, 1]) * rest
                    out.append((names[i], w))
                    rest = rest - w
                return out + [("chest", rest)]
            self.body.append(sheet(place, 9, 22, 0.007, lambda uv: mix(np.tile(TEAL, (len(uv), 1)), CREAM, smooth(0.90, 0.915, uv[:, 1]) * smooth(0.965, 0.95, uv[:, 1])), CLOTH, weigh))
        # Bound ankles.
        for side in ("_r", "_l"):
            a, b = self.pos("leg2" + side), self.pos("foot" + side)
            self.body += wrap(a + (b - a) * 0.76, a + (b - a) * 0.95, 0.0180, 0.0175, 5, 0.0055, TEAL, "leg2" + side, seed=3)

    def _freckles(self):
        """Small dots burnt into each cheek with a hot needle."""
        for x, y, r in FRECKLES:
            p, n = self.on_head(np.array([x]), np.array([y]), -r * 0.10)
            self.both(blob(vec(0, 0, 0), vec(r, r * 0.22, r * 0.92), self.dark * 1.8, GLOSS, "head", 8, 4).move(frame(n[0], (0, 1, 0)), p[0]))

    def _goggles(self):
        """Two lenses of clear resin in hammered wire, pushed up on the brow; a hide strap holds them."""
        head = self.head_sdf(False)
        c = self.head_c
        phi = np.linspace(0, 2 * np.pi, 60)
        y = c[1] + 0.090 - 0.035 * np.cos(phi + np.pi) * 1.0
        y = c[1] + 0.062 + 0.062 * np.cos(phi)
        p, d = self.around(head, phi, y, 0.0065, centre=c)
        nor = gradient(head, p)
        nor /= np.linalg.norm(nor, axis=1, keepdims=True)
        tan = np.gradient(p, axis=0)
        across = np.cross(tan, nor)
        across /= np.linalg.norm(across, axis=1, keepdims=True)

        def strap(u, v):
            i = u * 59
            g = lambda a: np.stack([np.interp(i, np.arange(60), a[:, k]) for k in range(3)], 1)
            return g(p) + g(across) * ((v - 0.5) * 0.036)[:, None]
        self.body.append(sheet(strap, 60, 4, 0.008, HIDE, CLOTH, "head"))
        for sx in (1, -1):
            x = 0.066 * sx
            q, n = self.on_head(np.array([x]), np.array([0.146]), 0.0, head)
            n = n[0] * 0.75 + vec(0.10 * sx, 0.10, -0.40)
            n /= np.linalg.norm(n)
            o = q[0] + n * 0.016
            r = 0.050
            # Leather cup, wire rim with a twisted join, domed lens.
            self.body.append(sweep([o - n * 0.026, o - n * 0.008, o + n * 0.006], [r * 1.02, r * 1.05, r * 0.96], HIDE * 0.8, CLOTH, "head", sides=22, caps=False))
            self.body.append(torus(o + n * 0.006, n, r, 0.0085, BRASS, METAL, "head", sides=9, n=26, wave=lambda t: 0.018 * np.sin(t * 5 + sx)))
            lens = blob(vec(0, 0, 0), vec(r * 0.97, 0.022, r * 0.97), srgb("#5f8f92"), GLOSS, "head", 20, 8)
            self.body.append(lens.move(frame(n, (0, 1, 0)), o + n * 0.002))
            self.body.append(sweep([o + n * 0.006 + vec(0.050 * sx, 0.004, 0.004), o + vec(0.066 * sx, 0.004, 0.012)], [0.0085, 0.0070], BRASS, METAL, "head", sides=7))
        a, b = (self.on_head(np.array([x]), np.array([0.146]), 0.030, head)[0][0] for x in (-0.020, 0.020))
        self.body += wrap(a, b, 0.004, 0.004, 5, 0.0045, STEEL, "head", spill=False)
        # The mended antenna, splinted with teal thread.
        a, b = self.pos("ant2_l"), self.pos("ant3_l")
        self.body += wrap(a + (b - a) * 0.22, a + (b - a) * 0.60, 0.0098, 0.0098, 8, 0.0050, TEAL * 1.25, "ant2_l", seed=7)
        sp = np.cross(b - a, (0, 0, 1))
        sp = sp / np.linalg.norm(sp) * 0.013
        self.body.append(sweep([a + (b - a) * 0.10 + sp, a + (b - a) * 0.74 + sp], [0.0050, 0.0042], PALE, WOOD, "ant2_l", sides=6))

    def _belt(self):
        """Hide tool belt slung on the hips: thorn drills, a coil spring, a steel washer."""
        body = self.torso_sdf()
        phi = np.linspace(0, 2 * np.pi, 48)
        front = np.cos(phi)
        p = np.stack([0.112 * np.sin(phi), 0.795 - 0.030 * np.sin(phi + 0.4), 0.018 - 0.098 * front], 1)
        d = np.stack([np.sin(phi), np.zeros(48), -np.cos(phi)], 1)

        def strap(u, v):
            i = u * 47
            g = lambda a: np.stack([np.interp(i, np.arange(48), a[:, k]) for k in range(3)], 1)
            return g(p) + np.stack([np.zeros(len(u)), (v - 0.5) * 0.034, np.zeros(len(u))], 1)
        self.body.append(sheet(strap, 48, 4, 0.010, HIDE, CLOTH, "hips"))
        self.body.append(torus(p[0] + d[0] * 0.010, d[0], 0.024, 0.0050, BRASS, METAL, "hips", sides=7, n=18))
        # Three thorn drills in loops on her right hip, each a different size.
        for i, (a, ln) in enumerate(((1.05, 0.150), (1.45, 0.185), (1.85, 0.130))):
            j = int(a / (2 * np.pi) * 47)
            o = p[j] + d[j] * 0.020
            dn = vec(d[j][0] * 0.14, -1, d[j][2] * 0.14)
            self.body.append(sweep([o + dn * ln * x for x in (-0.05, 0.10, 0.45, 0.80, 1.0)], [0.0105, 0.0115, 0.0090, 0.0050, 0.0012], srgb(("#7a2d1c", "#40251a", "#8c5a2c")[i]), GLOSS, "hips", sides=9))
            self.body.append(sweep([o - dn * 0.075, o - dn * 0.055, o - dn * 0.012], [0.0125, 0.0145, 0.0115], PALE * (0.9, 1.0, 0.8)[i], WOOD, "hips", sides=9))
            self.body += wrap(o - dn * 0.004, o + dn * 0.022, 0.0115, 0.0115, 3, 0.0042, (TEAL, CREAM, BRASS)[i], "hips", seed=i, spill=False)
        # A pen-sized spring and an M2.5 washer hang at her left hip.
        j = int(5.0 / (2 * np.pi) * 47)
        o = p[j] + d[j] * 0.030
        t = np.linspace(0, 1, 90)
        coil = o + np.stack([np.cos(t * 7 * 2 * np.pi) * 0.030, -0.020 - 0.115 * t, np.sin(t * 7 * 2 * np.pi) * 0.030], 1)
        self.body.append(sweep(coil, [0.0056] * 90, STEEL, METAL, "hips", sides=6))
        j = int(4.35 / (2 * np.pi) * 47)
        o, n = p[j] + d[j] * 0.022 + vec(0, -0.085, 0), d[j]
        fr = frame(n, (0, 1, 0))

        def ring(q):
            l = (q - o) @ fr
            r = np.hypot(l[:, 0], l[:, 2])
            return np.maximum(np.maximum(r - 0.078, 0.036 - r), np.abs(l[:, 1]) - 0.0075) - 0.0025 + 0.0008 * noise(q, 40, 1)
        self.body.append(sculpt(ring, o - 0.10, o + 0.10, 0.0055, 1000, STEEL, METAL, "hips", ao=0.02))
        self.body.append(rope([p[j] + d[j] * 0.012 + vec(-0.010, 0.012, 0), o + n * 0.012 + vec(0, 0.056, 0), o + vec(0, 0.030, 0), o - n * 0.010 + vec(0, 0.056, 0), p[j] + vec(0.010, 0.012, 0)], 0.0055, CREAM, "hips"))

    def _tool(self):
        """A pump drill in one hand: thorn bit, twig shaft, a glass seed bead for a flywheel."""
        from costume import in_hand
        parts = [sweep([(0, -0.10, 0), (0.002, 0.02, 0.001), (0.0, 0.16, 0), (0.003, 0.235, 0)], [0.0165, 0.0180, 0.0165, 0.0140], srgb("#8a5a34"), WOOD, "hand_r", sides=10),
                 sweep([(0, -0.10, 0), (0, -0.16, 0), (0, -0.265, 0)], [0.0150, 0.0110, 0.0015], srgb("#40251a"), GLOSS, "hand_r", sides=9)]

        def bead(p):
            q = p - vec(0, 0.165, 0)
            r = np.hypot(q[:, 0], q[:, 2])
            return np.sqrt((r - 0.034) ** 2 + (q[:, 1] * 0.95) ** 2) - 0.031
        parts.append(sculpt(bead, vec(-0.08, 0.12, -0.08), vec(0.08, 0.21, 0.08), 0.006, 900, srgb("#c8452a"), GLOSS, "hand_r", ao=0))
        parts += wrap(vec(0, -0.115, 0), vec(0, -0.080, 0), 0.0165, 0.0170, 4, 0.0055, BRASS, "hand_r", seed=1, spill=False)
        parts += wrap(vec(0, 0.205, 0), vec(0, 0.228, 0), 0.0145, 0.0145, 3, 0.0050, TEAL, "hand_r", seed=2)
        parts += wrap(vec(0, -0.050, 0), vec(0, 0.075, 0), 0.0185, 0.0185, 10, 0.0068, HIDE, "hand_r", seed=3, spill=False)
        in_hand(self, parts)


FRECKLES = [(0.060, -0.056, 0.0050), (0.078, -0.066, 0.0062), (0.096, -0.058, 0.0052), (0.070, -0.080, 0.0045), (0.090, -0.079, 0.0055), (0.050, -0.070, 0.0040), (0.108, -0.070, 0.0042)]
