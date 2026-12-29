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
    skin = "juniper"
    style = dict(hold="tool", tool_reach=0.82, left="hip", low="hips", idle_len=2.9, lean=8, energy=1.25, stride=0.96, tempo=1.1, width=0.032, sway=1.2,
                 stand={"+hips": (0.022, -0.012, 0.0), "+hips_r": (0, 6, -5), "+chest": (0, -6, 6), "+neck": (0, 2, -2), "+head": (2, 0, 5),
                        "arm_l": (0.37, -0.56, -0.04), "arm_l_f": (-0.77, -0.52, -0.27), "arm_l_n": (-0.32, 0.04, 0.98), "grip_l": 0.15, "arm_l_p": (1.0, 0.28, 0.43), "low_r": (0.45, -0.28, -0.58), "low_r_f": (-0.9, 0.0, -0.4), "low_r_n": (-0.1, 1, 0.1), "low_r_p": (1, -0.4, 0.2),
                        "low_l": (0.16, -0.18, -0.78), "low_l_f": (-0.9, -0.4, 0.1), "low_l_n": (0.1, 0, 1), "low_l_p": (1, 0, 0.6),
                        "foot_r": (0.020, 0, 0.0), "foot_r_a": (0, -8), "foot_l": (0.075, 0, -0.075), "foot_l_a": (0, -30)})

    def __init__(self):
        super().__init__(spec(scale=1.345, detail=0.62, head_tris=20900, head_paint=self._cheek_stain,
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
            eye=dict(x=0.082, y=0.004, r=0.128, a=0.070, up=0.055, dn=0.044, lower_arc=0.32, slant=0.08, iris="#399a68", iris_size=0.043, lid=0.02, scowl=0.0, cock=0.012, socket="#774834", rim_shade=0.78),
            brow=dict(r=0.0070, len=0.054, y=0.078, drop=0.018, tilt=-0.009, col="#462218"),
            mouth=dict(y=-0.098, w=0.046, curve=0.016, smirk=0.004, lip=0.0018, lip_col="#7f4937"),
            antenna=(0.130, 0.165, 0.150), ant_dir=((0.18, 1, 0.25), (0.62, 1.0, 0.42), (1.0, 0.15, -0.10)), ant_r=0.92,
            shell="#78503d", face="#916043", dark="#2a130a", accent="#137f86"))
        # Sink the painted tongue toward the lower lip of the smile.
        uv = self.mouth[0].uv
        uv[:, 1] += 0.18 * (1 - uv[:, 1]**2)
        self._pegs()
        self._wrap_top()
        self.lenses = []
        self._goggles()
        self._freckles()
        self._belt()
        self._tool()
        self._bristles()

    def _bristles(self):
        """Overlapping chestnut setae combed around the goggles and antenna bases."""
        rng = np.random.default_rng(71)

        def lock(points, width, shade):
            # Interpolate the comb guides with a smooth tangent at each bend.
            p = np.array(points)
            tangent = np.gradient(p, axis=0)
            t = np.linspace(0, 1, 21)
            u = t * (len(p) - 1)
            i = np.minimum(u.astype(int), len(p) - 2)
            f = (u - i)[:, None]
            path = p[i] + (p[i + 1] - p[i]) * f**2 * (3 - 2*f)
            path += f * (1-f) * ((1-f) * tangent[i] - f * tangent[i + 1])
            for _ in range(2):
                path[1:-1] = 0.25 * (path[:-2] + 2 * path[1:-1] + path[2:])
            radius = width * (0.92 + 0.10 * np.sin(t * 5)) * (1 - 0.98 * smooth(0.79, 1, t))
            colour = srgb("#642f20") * shade * rng.uniform(0.82, 1.14)
            strand = sweep(self.head_c + path, radius, colour, HUSK, "head", sides=4, caps=False)
            strand.c[:, :3] = mix(strand.c[:, :3], srgb("#d88539"), 0.065 * np.repeat(smooth(0.64, 1, t), 5))
            self.body.append(strand)

        # One continuous combed surface keeps adjacent locks from cutting
        # through each other. UVs follow the flow from the crown to each tip.
        def nape(u, v):
            x = 2 * u - 1
            wave = np.sin(19*x + 1.3*np.sin(7*x) + 0.7*v)
            h = 0.0015 * wave
            z = 0.237 - 0.086*x*x + h
            end = -0.246 + 0.057*x*x + 0.008*np.sin(11*x) + 0.003*wave
            guides = np.array([
                (0.108*x, 0.122-0.026*x*x, -0.071+0*x),
                (0.141*x, 0.215+h-0.057*x*x, -0.009+0*x),
                (0.168*x, 0.189+h-0.065*x*x, 0.119-0.052*x*x),
                (0.19*x+0.019*(1-x*x), 0.079+0.008*wave, z-0.017),
                (0.2*x-0.006*(1-x*x), -0.034+0.012*wave, z),
                (0.186*x-0.018*(1-x*x), -0.151+0.009*wave, z-0.023),
                (0.162*x+0.003*wave, end, z-0.005)])
            tangent = np.gradient(guides, axis=0)
            i = np.minimum((v*6).astype(int), 5)
            j = np.arange(len(x))
            f = (v*6-i)[:, None]
            a, b = guides[i, :, j], guides[i+1, :, j]
            p = a + (b-a)*f*f*(3-2*f)
            return self.head_c + p + f*(1-f)*((1-f)*tangent[i, :, j]-f*tangent[i+1, :, j])

        def tones(uv):
            x = 2*uv[:, 0]-1
            tone = 0.97 + 0.10*np.sin(15*x+1.3*np.sin(7*x))
            return srgb("#743821") * tone[:, None]

        back = sheet(nape, 59, 21, 0.009, tones, HUSK, "head")
        back.suv /= back.suv.max(axis=0)
        self.body.append(back)
        # Shingled locks emerge from the continuous undercoat. Each has its
        # own sweep, crown height and staggered point at the nape.
        groups = [(0.073, 0.081, 0.033, 0.018), (0.195, 0.097, -0.038, 0.036),
                  (0.312, 0.084, 0.043, 0.007), (0.417, 0.110, 0.064, 0.049),
                  (0.554, 0.104, -0.047, 0.026), (0.672, 0.087, -0.071, 0.046),
                  (0.798, 0.110, -0.020, 0.014), (0.922, 0.082, -0.042, 0.031)]
        for index, (centre, width, drift, drop) in enumerate(groups):
            def comb(u, v):
                across = 2*u-1
                root = 0.08 + 0.055 * np.sin(2.4*index)
                sweep_u = centre + drift * np.sin(4.3*v-0.40+index*0.42) * v
                sweep_u += 0.035 * np.sin(5*v+0.41*index) * (1-v)
                taper = 1 - 0.94*smooth(0.54+0.13*np.cos(index*2), 1.04, v)
                track = np.clip(sweep_u + across*width*taper, 0.004, 0.996)
                along = root + (1-root)*v
                strand = nape(track, along)
                arch = (1-across**2) * (0.013 + 0.003*(index % 3))
                lift = smooth(0.06, 0.35, v)
                strand[:, 2] += (0.006 + arch) * lift - 0.021*(1-lift)
                strand[:, 1] -= drop * smooth(0.72, 1, v) + 0.019*(1-lift)
                return strand

            def tint(uv):
                across, along = uv.T
                body = 0.59 + 0.38*np.sin(across*np.pi) + 0.12*np.cos(3.7*index)
                return srgb("#773a26") * (body + 0.16*along)[:, None]

            layer = sheet(comb, 7, 16, 0.004, tint, HUSK, "head")
            layer.suv[:, 0] += centre
            self.body.append(layer)

        for u in np.linspace(0.04, 0.96, 12):
            v = np.linspace(0.75, 1, 7)
            path = nape(np.full_like(v, u), v)
            path[:, 2] += np.linspace(-0.008, 0.012, 7)
            path[:, 1] -= rng.uniform(0.012, 0.038) * ((v-0.75)*4)**2
            self.body.append(sweep(path, np.linspace(0.006, 0.001, 7), srgb("#773820"), HUSK, "head", sides=5, caps=False))

        for side in (-1, 1):
            # Side locks arc under the strap, then turn inward along the cheek.
            for j in range(23):
                u = j / 22
                v = 0.008 * np.sin(15*u)
                lock([(side*0.075, 0.136, -0.022),
                      (side*0.134, 0.152+v, -0.066+0.151*u),
                      (side*(0.180+v), 0.081, -0.080+0.185*u),
                      (side*(0.206+v), -0.038, -0.076+0.218*u),
                      (side*(0.198+v), -0.153, -0.015+0.192*u),
                      (side*(0.142+0.032*u), -0.21-0.058*u+2*v, 0.056+0.104*u)], 0.011, 0.93+25*v)
            # Short swept wisps break up the straight strap above the brows.
            for j in range(9):
                u = j / 8
                lock([(0.024, 0.144, -0.054),
                      (0.023+side*0.036, 0.139+0.013*u, -0.102),
                      (side*0.099, 0.109+0.020*u, -0.110),
                      (side*0.152, 0.075+0.037*u, -0.105),
                      (side*0.177, 0.005+0.066*u, -0.078)], 0.007, 0.82+0.48*u)



    # -- sculpt ----------------------------------------------------------
    @staticmethod
    def _cheek_stain(col, q, n):
        # A wash of rosewood stain under the burnt pinpricks. Keep the figure visible.
        x, y, z = q.T
        flush = np.exp(-((x - 0.097) / 0.049) ** 2 - ((y + 0.060) / 0.032) ** 2)
        return col * (1 + (flush * smooth(-0.04, -0.12, z))[:, None] * vec(0.31, -0.23, -0.03))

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
            d = union(d, ellipsoid(a, vec(0.104, -0.052, -0.098), vec(0.038, 0.034, 0.039)), 0.047)
            d = union(d, ellipsoid(a, vec(0, -0.154, -0.090), vec(0.055, 0.032, 0.046)), 0.060)
            # Planes left by the knife along the jaw.
            d = d + 0.0015 * smooth(0.0, 0.018, a[:, 0] * 0.75 - q[:, 1] * 0.55 - 0.142 + 0.2 * q[:, 2])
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
            # Curving bands of heartwood around the cheek and hinge planes.
            x, y, z = p.T
            figure = x + 0.033 * np.sin(y * 18 + z * 11) + 0.015 * np.sin(z * 27 - y * 9)
            grain = np.sin(figure * 136 + 0.8 * np.sin(figure * 52)) + 0.45 * np.sin(figure * 260)
            col = g(p, n) * (1 + 0.079 * grain[:, None])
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

    def _antenna_points(self):
        # Set the stems outside the sight lines of the raised goggles.
        points = super()._antenna_points()
        points[0] += vec(0.043, -0.034, 0.015)
        points[1] += vec(0.057, -0.018, 0.0)
        return points

    def plated(self, a, b, prof, bone, spines=(), deep=1.12):
        super().plated(a, b, prof, bone, spines, deep)
        # The grain runs along the shaft, winding around the turned collars.
        for part in self.body[-2:]:
            angle = np.arctan2(part.n[:, 2], part.n[:, 0])
            phase = angle * 6 + 0.75 * np.sin(part.v[:, 1] * 33)
            part.c[:, :3] *= (1 + 0.19 * np.cos(phase))[:, None]
        if bone == "arm2_r":
            rng = np.random.default_rng(71)
            t, r = np.array(prof).T
            for u, phi in rng.uniform([0.2, -2.8], [0.83, 1.1], (32, 2)):
                n = vec(np.cos(phi), 0, np.sin(phi))
                o = a + (b - a) * u + n * np.interp(u, t, r)
                self.both(sweep([o, o + vec(0.001, 0.006, -0.001)], [0.0021, 0.001], PALE, WOOD, bone, sides=4))

    def _hand(self, w, bone, k):
        # Keep the fitted drill grip. Sculpt a continuous free palm and webbing
        # so the thumb and three fingers can flex without detached knuckles.
        first = len(self.body)
        super()._hand(w, bone, k)
        if bone != "hand":
            return
        self.body[first:] = [p for p in self.body[first:] if p.weights[0][0].endswith("_r")]
        root = self.pos("hand_l")

        def form(p):
            q = (p - root) / k
            d = ellipsoid(q, vec(0, -0.044, 0), vec(0.029, 0.050, 0.052))
            d = union(d, capsule(q, vec(0, 0, 0), vec(0, -0.038, 0), 0.017, 0.024), 0.01)
            for i in (-1, 0, 1):
                a = vec(0, -0.067, i*0.032)
                b = vec(0.003, -0.115, i*0.039)
                c = vec(0.014 + 0.006*i, -0.158 + 0.011*i*i + 0.004*i, i*0.045)
                digit = union(capsule(q, a, b, 0.0185, 0.016), capsule(q, b, c, 0.016, 0.0145), 0.004)
                d = union(d, digit, 0.009)
            a, b, c = vec(0.005, -0.026, -0.029), vec(0.023, -0.055, -0.067), vec(0.037, -0.086, -0.078)
            thumb = union(capsule(q, a, b, 0.022, 0.017), capsule(q, b, c, 0.017, 0.015), 0.006)
            return k * union(d, thumb, 0.012)

        def joints(p):
            x, y, z = ((p-root)/k).T
            thumb = smooth(0.045, 0.066, -z + 0.34*x) * smooth(0.022, 0.052, -y)
            curl = (1-thumb) * smooth(0.063, 0.092, -y)
            tip = smooth(0.110, 0.132, -y)
            return [("hand_l", 1-thumb-curl), ("thumb_l", thumb),
                    ("fing1_l", curl*(1-tip)), ("fing2_l", curl*tip)]

        self.body.append(sculpt(form, root - [0.06, 0.19, 0.11], root + [0.08, 0.03, 0.08],
                                0.004, 2000, self.paint(self.shell), self.kind, joints, ao=0.022))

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
        # Five curled brass shavings riveted to the V, with a polished teal centre.
        clasp = p[np.argmin(y)] + vec(0, -0.004, -0.012)
        for a in np.arange(5) * (2 * np.pi / 5):
            axis = vec(np.sin(a), np.cos(a), 0)
            petal = blob(vec(0, 0, 0), vec(0.008, 0.013, 0.004), BRASS, METAL, "chest", 10, 5)
            self.body.append(petal.move(frame(axis), clasp + axis * 0.014))
        self.body.append(blob(clasp - vec(0, 0, 0.005), vec(0.011, 0.011, 0.008), srgb("#27ae98"), GLOSS, "chest"))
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
        for k, (dx, ln, seed) in enumerate(((-0.184, 0.40, 1), (0.184, 0.245, 2))):
            pts = [knot, knot + vec(dx * 0.52, 0.065, 0.115), knot + vec(dx, 0.018, 0.184), knot + vec(dx * 1.25, -ln * 0.40, 0.224), knot + vec(dx * (1.55 if k else 1.10), -ln, 0.195 if k else 0.315)]
            t = np.linspace(0, 1, 5)
            tt = np.linspace(0, 1, 22)
            path = np.stack([np.interp(tt, t, [p[i] for p in pts]) for i in range(3)], 1)
            for _ in range(4):
                path[1:-1] = (path[:-2] + 2 * path[1:-1] + path[2:]) / 4
            names = ["sash%d_%d" % (k + 1, i + 1) for i in range(3)]
            at = (0.25, 0.50, 0.75)
            for i in range(3):
                self.bone(names[i], names[i - 1] if i else "chest", path[int(at[i] * 21)])
            self.spring(names, path[-1], stiff=17.0, drag=5.0, weight=3.0, flutter=2.0)

            def place(u, v, path=path, seed=seed):
                i = v * 21
                c = np.stack([np.interp(i, np.arange(22), path[:, j]) for j in range(3)], 1)
                half = 0.018 + 0.030 * smooth(0, 0.5, v)
                s = u * 2 - 1
                twist = (0.78 if seed == 1 else -1.13) * v ** 1.6
                c[:, 0] += s * half * np.cos(twist)
                c[:, 2] += s * half * np.sin(twist)
                c[:, 2] += 0.012 * np.sin(s * 3 + v * 6 + seed) + 0.006 * np.sin(v * 13)
                c[:, 1] -= 0.030 * s * v ** 6 * (1 if seed == 1 else -1)
                return c

            def weigh(uv, pts_, names=names):
                rest, out = np.ones(len(uv)), []
                for i in (2, 1, 0):
                    width = 0.21 if i == 0 else 0.12
                    w = smooth(at[i] - width, at[i] + width, uv[:, 1]) * rest
                    out.append((names[i], w))
                    rest = rest - w
                return out + [("chest", rest)]
            def hem(uv):
                edge = np.abs(uv[:, 0] - 0.5)
                return mix(np.tile(TEAL, (len(uv), 1)), TEAL_D, smooth(0.37, 0.48, edge))

            self.body.append(sheet(place, 15, 30, 0.010, hem, CLOTH, weigh))
            # Individual linen stitches ride the same spring blend as the cloth.
            for edge in (0.07, 0.93):
                for mid in np.linspace(0.46, 0.965, 12):
                    along = mid + np.array([-0.015, 0, 0.015])
                    face = place(np.full(3, edge), along)
                    angle = (0.78 if seed == 1 else -1.13) * along**1.6
                    out = np.stack([-np.sin(angle), np.zeros(3), np.cos(angle)], 1)
                    face += out * np.array([0.001, 0.007, 0.001])[:, None]
                    stitch = sweep(face, [0.0021, 0.0029, 0.0021], CREAM, CLOTH, names[-1], sides=4, caps=False)
                    stitch.weights = weigh(np.stack([np.full(15, edge), np.repeat(along, 5)], 1), stitch.v)
                    self.body.append(stitch)
            # Strands start inside the hem and share the last spring joint.
            for j, u in enumerate(np.linspace(0.05, 0.95, 10)):
                h = place(np.full(2, u), np.array([0.974, 1.0]))
                end = h[1] + vec(0.005 * np.sin(j), -0.022 - 0.007 * np.cos(j * 4), 0.008 * np.cos(j))
                self.body.append(sweep([*h, end], [0.0042, 0.0037, 0.0013], CREAM if j % 4 == 0 else TEAL, CLOTH, names[-1], sides=5))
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
            o = q[0] + n * 0.021 + vec(0, 0, -0.038)
            r = 0.050
            # Leather cup, wire rim with a twisted join, domed lens.
            self.body.append(sweep([o - n * 0.052, o - n * 0.008, o + n * 0.006], [r * 1.02, r * 1.05, r * 0.96], HIDE * 0.8, CLOTH, "head", sides=22, caps=False))
            self.body.append(torus(o + n * 0.006, n, r, 0.0056, BRASS, METAL, "head", sides=9, n=26, wave=lambda t: 0.018 * np.sin(t * 5 + sx)))
            # Domed resin with a polished bevel.
            basis = frame(n, (0, 1, 0))
            self.body.append(torus(o + n * 0.007, n, r * 0.87, 0.0038, srgb("#598382"), GLOSS, "head", sides=8, n=36))
            lens = blob(vec(0, 0, 0), vec(0.043, 0.014, 0.043), srgb("#355e68"), GLOSS, "head", 28, 10)
            self.lenses.append(lens.move(basis, o + n * 0.006))
            arc = np.linspace(1.22, 2.52, 13)
            reflection = o + n * 0.016 + 0.033 * (np.outer(np.cos(arc), basis[:, 0]) + np.outer(np.sin(arc), basis[:, 2]))
            self.body.append(sweep(reflection, 0.0006 + 0.0036 * np.sin(np.linspace(0, np.pi, len(arc))), srgb("#bce5df"), GLOSS, "head", sides=6))
            self.body.append(sweep([o + n * 0.006 + vec(0.050 * sx, 0.004, 0.004), o + vec(0.066 * sx, 0.004, 0.012)], [0.0085, 0.0070], BRASS, METAL, "head", sides=7))
        a, b = (self.on_head(np.array([x]), np.array([0.146]), 0.036, head)[0][0] + vec(0, 0, -0.038) for x in (-0.020, 0.020))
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
        parts.append(sculpt(bead, vec(-0.08, 0.12, -0.08), vec(0.08, 0.21, 0.08), 0.006, 900, srgb("#a3301a"), GLOSS, "hand_r", ao=0))
        parts += wrap(vec(0, -0.115, 0), vec(0, -0.080, 0), 0.0165, 0.0170, 4, 0.0055, BRASS, "hand_r", seed=1, spill=False)
        parts += wrap(vec(0, 0.205, 0), vec(0, 0.228, 0), 0.0145, 0.0145, 3, 0.0050, TEAL, "hand_r", seed=2)
        parts += wrap(vec(0, -0.050, 0), vec(0, 0.075, 0), 0.0185, 0.0185, 10, 0.0068, HIDE, "hand_r", seed=3, spill=False)
        in_hand(self, parts)


FRECKLES = [(0.060, -0.056, 0.0050), (0.078, -0.066, 0.0062), (0.096, -0.058, 0.0052), (0.070, -0.080, 0.0045), (0.090, -0.079, 0.0055), (0.050, -0.070, 0.0040), (0.108, -0.070, 0.0042)]
